using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /Fortnite.com/Characters }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Game }

Custom_Weapon := class<concrete>():
    @editable Conditional : conditional_button_device = conditional_button_device{}
    @editable VFX1 : visual_effect_powerup_device = visual_effect_powerup_device{}
    @editable VFX2 : visual_effect_powerup_device = visual_effect_powerup_device{}
    @editable DamageAmplifiers : damage_amplifier_powerup_device = damage_amplifier_powerup_device{}
    
    # NEW: Freeze gun options
    @editable EnableFreeze : logic = false
    @editable FreezeGunProp : ?creative_prop_asset = false
    @editable FreezeGunSound : audio_player_device = audio_player_device{}
    @editable FreezeGunHUD : hud_message_device = hud_message_device{}
    @editable PropZOffset : float = 0.0
    @editable FreezeDuration : float = 3.0
    
    var Identifier : int = 0
    
    Equip(Agent:agent) : void=
        VFX1.Pickup(Agent)
        VFX2.Pickup(Agent)
        DamageAmplifiers.Pickup(Agent)
    
    # NEW: Freeze effect method
    ApplyFreezeEffect(TargetAgent : agent)<suspends> : void =
        if:
            EnableFreeze
            TargetFC := TargetAgent.GetFortCharacter[]
        then:
            sync:
                block:
                    FreezeGunSound.Play(TargetAgent)
                    FreezeGunHUD.Show(TargetAgent)
                    TargetFC.PutInStasis(stasis_args{})
                    Sleep(FreezeDuration)
                    TargetFC.ReleaseFromStasis()
                block:
                    if(Asset := FreezeGunProp?, NewProp := SpawnProp(Asset, TargetFC.GetTransform().Translation + vector3{Z:=PropZOffset}, TargetFC.GetTransform().Rotation)(0)?):
                        Sleep(FreezeDuration)
                        NewProp.Dispose()

Custom_WeaponC := class():
    Player : player
    var CustomWepDevice : CustomWeapon_Manager = CustomWeapon_Manager{}
    var AllWeapons : []Custom_Weapon = array{}
    var ClearTrigger : trigger_device = trigger_device{}
    var ClearTrigger2 : trigger_device = trigger_device{}
    var CurrentWeapon : ?Custom_Weapon = false
    var InputTrigger : input_trigger_device = input_trigger_device{}
    var DamageAmplifiers : damage_amplifier_powerup_device = damage_amplifier_powerup_device{}
    
    Initiate() : void=
        spawn:
            CheckWeapons()
    
    CheckWeapons()<suspends> : void=
        race:
            block:
                loop:
                    Sleep(0.6)
                    LeavingPlayer := CustomWepDevice.GetPlayspace().PlayerRemovedEvent().Await()
                    if(LeavingPlayer = Player):
                        Cleanup()
                        break
            block:
                loop:
                    Sleep(0.6)
                    var IsWeaponFound : logic = false
                    for(Wep : AllWeapons, IsWeaponFound = false):
                        if(Wep.Conditional.IsHoldingItem[Player]):
                            set IsWeaponFound = true
                            Wep.Equip(Player)
                    
                    if(IsWeaponFound = false):
                        ClearTrigger.Trigger(Player)
                        ClearTrigger2.Trigger(Player)
                        DamageAmplifiers.Despawn()
    
    Cleanup() : void=
        ClearTrigger.Trigger(Player)
        ClearTrigger2.Trigger(Player)
        DamageAmplifiers.Despawn()

CustomWeapon_Manager := class(creative_device):
    var PlayersMap : [player]Custom_WeaponC = map{}  
    @editable AllWeapons : []Custom_Weapon = array{}
    @editable ClearTrigger : trigger_device = trigger_device{}
    @editable ClearTrigger2 : trigger_device = trigger_device{}
    
    OnBegin<override>()<suspends>:void=
        # Subscribe to damage events for ALL players globally
        for(Player : GetPlayspace().GetPlayers()):
            InitializeDamageEvents(Player)
            Initialize(Player)
        
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
    
    # NEW: Subscribe to damage events for each player
    InitializeDamageEvents(Agent : agent) : void =
        if(FC := Agent.GetFortCharacter[]):
            FC.DamagedEvent().Subscribe(OnPlayerDamaged)
            FC.DamagedShieldEvent().Subscribe(OnPlayerDamaged)
    
    # NEW: Global damage handler - FIXED
    OnPlayerDamaged(DamageResult : damage_result) : void =
        Print("Damage detected in manager!")
        
        if:
            Instigator := DamageResult.Instigator?
            InstigatorAgent := Instigator.GetInstigatorAgent[]
            Target := fort_character[DamageResult.Target]
            TargetAgent := Target.GetAgent[]
            not TargetAgent = InstigatorAgent
            InstigatorPlayer := player[InstigatorAgent]
            CP := PlayersMap[InstigatorPlayer]
        then:
            Print("Checking weapons...")
            # Check which weapon the instigator is holding
            for(Wep : AllWeapons):
                if:
                    Wep.Conditional.IsHoldingItem[InstigatorAgent]
                    Wep.EnableFreeze
                then:
                    Print("Found weapon with freeze - activating!")
                    spawn{Wep.ApplyFreezeEffect(TargetAgent)}
    
    OnPlayerAdded(Player : player) : void =
        InitializeDamageEvents(Player)
        Initialize(Player)
    
    Initialize(Player : player) : void=
        if (not PlayersMap[Player]):
            if (set PlayersMap[Player] = Custom_WeaponC{
                Player := Player
                CustomWepDevice := Self
                AllWeapons := AllWeapons
                ClearTrigger := ClearTrigger
                ClearTrigger2 := ClearTrigger2
            }):
                if (CP := PlayersMap[Player]):
                    CP.Initiate()
    
    OnPlayerRemoved(RemovedPlayer : player) : void =
        if (PlayerData := PlayersMap[RemovedPlayer]):
            PlayerData.DamageAmplifiers.Despawn()
            var NewMap : [player]Custom_WeaponC = map{}
            for (Player -> Data : PlayersMap):
                if (Player <> RemovedPlayer):
                    if (set NewMap[Player] = Data) {}
            set PlayersMap = NewMap
            Print("Cleaned up data for removed player")