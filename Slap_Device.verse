using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Simulation }



CustomHand := class<concrete>():
    @editable HandCinematic : cinematic_sequence_device = cinematic_sequence_device{}
    @editable HandVFX : visual_effect_powerup_device = visual_effect_powerup_device{}
    var IsAssigned : logic = false
    var IsInUse : logic = false  # ADD THIS - currently being shown to a player
    var HandID : int = -1  # ADD THIS 
    var CurrentOwner : ?player = false

Custom_Hand_Player := class():
    Player : player
    var CurrentHand : ?CustomHand = false
    var IsVFXActive : logic = false

SlapController := class(creative_device):
    DebugDraw : debug_draw = debug_draw{}
    @editable CustomHands : []CustomHand = array{}
    var PlayerHandsMap : [player]Custom_Hand_Player = map{}
    @editable InputTriggerDevice : input_trigger_device = input_trigger_device{}
    @editable PlayerisSlapperTrigger : trigger_device = trigger_device{}
    @editable PushPlayerMovementModulator : movement_modulator_device = movement_modulator_device{}
    @editable AllPlayerSpawners : []player_spawner_device = array{}
    @editable
    ClearVFXTrigger : trigger_device = trigger_device{}  # ADD THIS

    # Runs when the device is started in a running game
    OnBegin<override>()<suspends>:void=
        for(Index -> Hand : CustomHands):
            set Hand.IsAssigned = false
            set Hand.IsInUse = false
            Print("Reset hand {Index}")

        for(Player : GetPlayspace().GetPlayers()):
            Initialize(Player)
        GetPlayspace().PlayerAddedEvent().Subscribe(Initialize)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        #InputTriggerDevice.PressedEvent.Subscribe(OnInputPressed)

            # ADD THIS:
        for(Spawner : AllPlayerSpawners):
            Spawner.SpawnedEvent.Subscribe(OnPlayerSpawned)

    OnPlayerSpawned(Agent : agent) : void=
        if(CHP := PlayerHandsMap[Agent]):
            # Only reapply VFX if it was active before respawn
            if(CHP.IsVFXActive = true):
                if(Hand := CHP.CurrentHand?):
                    Hand.HandVFX.Pickup(Agent)

    OnPlayerRemoved(Player : player) : void=
        if(CHP := PlayerHandsMap[Player]):
            if(Hand := CHP.CurrentHand?):
                set Hand.IsAssigned = false
                set Hand.IsInUse = false
                set Hand.CurrentOwner = false  # ADD THIS
            if(NewMap := PlayerHandsMap.WithRemovedKey(Player)?):
                set PlayerHandsMap = NewMap

    Initialize<public>(Player : player) : void=
        Print("Initialize called for player")
        
        # Synchronize access to prevent race condition
        for(Index -> CH : CustomHands):
            # Check AND set in one atomic operation
            if(CH.IsAssigned = false):
                set CH.IsAssigned = true  # SET IMMEDIATELY before any other checks
                
                # Now try to assign to player
                if(set PlayerHandsMap[Player] = Custom_Hand_Player{Player := Player, CurrentHand := option{CH}}):
                    Print("SUCCESS: Assigned hand {Index} to player")
                    return
                else:
                    # Failed, rollback
                    set CH.IsAssigned = false
        
        Print("ERROR: No available hands for player")
    
    ShowHandVFX<public>(Player : player, ShouldShow : logic) : void=
        if(CHP := PlayerHandsMap[Player]):
            if(PlayerHand := CHP.CurrentHand?):
                if(ShouldShow = true):
                    # Check if this hand is being used by someone else
                    if(Owner := PlayerHand.CurrentOwner?):
                        if(Owner <> Player):
                            Print("ERROR: Hand owned by different player!")
                            return
                    
                    # Clear VFX first to prevent conflicts
                    ClearVFXTrigger.Trigger(Player)
                    
                    # Now assign to this player
                    set PlayerHand.CurrentOwner = option{Player}
                    set PlayerHand.IsInUse = true
                    PlayerHand.HandVFX.Pickup(Player)
                    set CHP.IsVFXActive = true
                else:
                    # Clear ownership when deactivating
                    set PlayerHand.CurrentOwner = false
                    set PlayerHand.IsInUse = false
                    ClearVFXTrigger.Trigger(Player)
                    set CHP.IsVFXActive = false

    OnInputPressed(Agent : agent) : void=
        if(CHP := PlayerHandsMap[Agent]):
            if(CurrentHand := CHP.CurrentHand?):
                CurrentHand.HandCinematic.Play()
                spawn{HandleSlapFunction(CHP.Player)}

    HandleSlapFunction(Player : player)<suspends> : void=
        Sleep(0.5)
        if(FC := Player.GetFortCharacter[]):
            PlayerPos := FC.GetTransform().Translation
            PlayerRot := FC.GetViewRotation()
            PlayerForward := PlayerRot.GetLocalForward()
            Dimensions := vector3{X := 200.0, Y:= 300.0, Z:= 300.0}
            CenterPoint := (PlayerForward * (0.5 * Dimensions.X)) + PlayerPos
            NewExtent := vector3{X := (100.0), Y:= 300.0, Z:= 300.0}
            DebugDraw.DrawBox(CenterPoint , PlayerRot , ?Extent := NewExtent , ?Duration := 0.5)

            
            for(OtherPlayer : GetPlayspace().GetPlayers()):
                if(not OtherPlayer = Player):
                    if(OtherFC := OtherPlayer.GetFortCharacter[]):
                        OtherPos := OtherFC.GetTransform().Translation
                        IsPlayerInBox := IsInBox(OtherPos, CenterPoint , NewExtent)
                        if(IsPlayerInBox?):
                            PlayerisSlapperTrigger.Trigger(OtherPlayer)
                            NewRotation := GetRotationToLocation1(PlayerPos, OtherPos)
                            PushPlayerMovementModulator.TeleportTo[PushPlayerMovementModulator.GetTransform().Translation , NewRotation] or Print("Teleport Failed")
                            PushPlayerMovementModulator.Activate(OtherPlayer)



    GetRotationToLocation1(RotatedLocation : vector3 , LocationToRotateTo : vector3) : rotation=
        if(LookDirection := (LocationToRotateTo - RotatedLocation).MakeUnitVector[]):
            Yaw := RadiansToDegrees(ArcTan(LookDirection.Y, LookDirection.X))
            Pitch := 0.0
            Roll := 0.0
            NewRotation := MakeRotationFromYawPitchRollDegrees(Yaw, Pitch, Roll)
            return NewRotation
        return rotation{}

    IsInBox(Point : vector3, Center : vector3 , Extent : vector3) : logic=
        if:
            Point.X >= Center.X - Extent.X and Point.X <= Center.X + Extent.X
            Point.Y >= Center.Y - Extent.Y and Point.Y <= Center.Y + Extent.Y
            Point.Z >= Center.Z - Extent.Z and Point.Z <= Center.Z + Extent.Z
        then:
            return true
        return false

    EquipHandForPlayer(Player : player, SlotNumber : int) : void=
        if(SlotNumber >= 0 and SlotNumber < CustomHands.Length):
            if(Hand := CustomHands[SlotNumber]):
                if(CHP := PlayerHandsMap[Player]):
                    # Clear old hand if it exists
                    if(OldHand := CHP.CurrentHand?):
                        set OldHand.IsAssigned = false
                    
                    # Assign new hand
                    set CHP.CurrentHand = option{Hand}
                    set Hand.IsAssigned = true
                    Hand.HandVFX.Pickup(Player)
                    set CHP.IsVFXActive = true  # ADD THIS
    
    UnequipHandForPlayer(Player : player) : void=
        if(CHP := PlayerHandsMap[Player]):
            if(OldHand := CHP.CurrentHand?):
                set OldHand.IsAssigned = false
                set CHP.CurrentHand = false
                set CHP.IsVFXActive = false  # ADD THIS
















