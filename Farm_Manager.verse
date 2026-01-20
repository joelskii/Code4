using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Random }
using { /Verse.org/Simulation }
using { /Verse.org/Assets}
using { /UnrealEngine.com/Temporary/UI}
using { /Fortnite.com/UI}
using { /Verse.org/Colors}
using { /Fortnite.com/Characters}
 
# ====================================================================================================
# TOWER DEFENSE FARM SYSTEM WITH PERSISTENCE
# ====================================================================================================
# This device works as a farm to collect specific resources that regenerate over time.
# Integrated with the tower defense economy and persistence systems.


 
# ====================================================================================================
# PERSISTENCE CLASSES
# ====================================================================================================
 
# Persistable crop state data
crop_state_data := class<final><persistable>:
    CropIndex : int = 0
    IsGrown : logic = false
    IsPlaced : logic = false
    TimeRemaining : float = 0.0
    LastWateredEpoch : float = 0.0
    LastOnlineEpoch : float = 0.0
    IsDead : logic = false
    CropTypeIndex : int = -1  # ✅ ADD THIS
    WasInFinalSpot : logic = false
    PlacedSpotIndex : int = -1  # ✅ ADDED
    HeldAmount : float = 0.0    # ✅ ADDED

MakeCropStateData<constructor>(OldData : crop_state_data)<transacts> := crop_state_data:
    CropIndex := OldData.CropIndex
    IsGrown := OldData.IsGrown
    IsPlaced := OldData.IsPlaced
    TimeRemaining := OldData.TimeRemaining
    LastWateredEpoch := OldData.LastWateredEpoch
    LastOnlineEpoch := OldData.LastOnlineEpoch
    IsDead := OldData.IsDead
    PlacedSpotIndex := OldData.PlacedSpotIndex  # ✅ ADDED
    HeldAmount := OldData.HeldAmount  # ✅ ADDED
    CropTypeIndex := OldData.CropTypeIndex  # ✅ ADD THIS
    WasInFinalSpot := OldData.WasInFinalSpot  # ✅ ADD THIS
 
# Persistable farm player data
farm_player_data := class<final><persistable>:
    PlayerID : int = 0
    CropStates : []crop_state_data = array{}
 
MakeFarmPlayerData<constructor>(OldData : farm_player_data)<transacts> := farm_player_data:
    PlayerID := OldData.PlayerID
    CropStates := OldData.CropStates
 
# Player class tracking for farm access
farm_class_assignment := class<final><persistable>:
    PlayerID : int = 0
    ClassIndex : int = -1

MakeFarmClassAssignment<constructor>(OldData : farm_class_assignment)<transacts> := farm_class_assignment:
    PlayerID := OldData.PlayerID
    ClassIndex := OldData.ClassIndex

var FarmClassAssignments : weak_map(player, farm_class_assignment) = map{}
 
# ====================================================================================================
# CURRENCY INTEGRATION
# ====================================================================================================
 
# Crop currency reward (integrates with economy_manager)
crop_currency_reward := class<concrete>:
    @editable
    CurrencyName : string = "Gold"
    @editable
    Amount : int = 10
    @editable
    CollectionChance : float = 1.0
    @editable
    ShowPopup : logic = true
 
# Crop currency cost (for placement)
crop_currency_cost := class<concrete>:
    @editable
    CurrencyName : string = "Gold"
    @editable
    Amount : int = 5

    # Time duration struct
time_duration := struct<concrete>:
    @editable
    Days : int = 0
    @editable
    Hours : int = 0
    @editable
    Minutes : int = 0
    @editable
    Seconds : int = 0

# Helper to convert to total seconds
DurationToSeconds(Duration : time_duration) : float =
    (Duration.Days * 86400.0) + (Duration.Hours * 3600.0) + (Duration.Minutes * 60.0) + (Duration.Seconds * 1.0)

# Water resource system
water_resource := class<concrete>:
    @editable
    WaterPercentageHUD : hud_message_device = hud_message_device{}
    
    @editable
    WaterFillButton : button_device = button_device{}
    
    @editable
    TimeToFillWater : time_duration = time_duration{Seconds := 30}
    
    @editable
    WaterCapacity : int = 100
    
    @editable
    WaterPerUse : int = 10
    
    @editable
    FillingWaterText : string = "Filling water..."
    
    @editable
    WaterFullText : string = "Water pail is full!"
    
    @editable
    NotEnoughWaterText : string = "Not enough water! Fill the pail first."

    @editable
    WaterFillSuccessVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    WaterFillSuccessVFXDuration : float = 2.0  # How long VFX stays visible

    @editable
    WaterFillSuccessVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 200.0}  # Offset from button location

    @editable
    WaterFillSuccessAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    WaterFillSuccessAccolade : accolades_device = accolades_device{}

    # Class selector handler for farm
farm_class_selector_handler := class:
    Index : int
    Manager : TD_Farm_Manager
    
    HandleClassSwitched(Agent:agent):void =
        Manager.OnFarmClassSwitch(Agent, Index)

# Player config for farm
farm_player_config := class<concrete>:
    @editable
    Selector : class_and_team_selector_device = class_and_team_selector_device{}

    # Display settings for crop info
crop_display_setting := class<concrete>:
    @editable
    ShowCropInfo : logic = true
    
    @editable
    DisplayPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    DisplayOffset : vector3 = vector3{Z := 200.0}
    
    @editable
    InfoLines : []crop_info_line = array{}
    
    @editable
    TextSettings : Text_Banner = Text_Banner{}

# What to show on each line
crop_info_line := class<concrete>:
    @editable
    Line : type{_X : int where _X >= 1, _X <= 3} = 1
    
    @editable
    Prefix : string = ""
    
    @editable
    Suffix : string = ""
    
    @editable
    Show : crop_info_type = crop_info_type.Nothing

# Options for what to display
crop_info_type := enum:
    Nothing
    CropName
    CropType
    GrowthProgress
    TimeRemaining
    WaterStatus
    IncomePerSecond


# Crop placement spot (similar to defense_placement_spot)
crop_placement_spot := class<concrete>:
    @editable
    PlacementButton : button_device = button_device{}
    @editable
    Location : transform = transform{}
    @editable
    RotationOffset : float = 0.0
    @editable
    ClaimIncomeTrigger : trigger_device = trigger_device{}  # ✅ NEW - like steal game
    @editable
    FinalSpotIncomeDisplayProp : creative_prop = creative_prop{}  # ✅ ONLY THIS - pre-placed
    @editable
    CollectTrigger : trigger_device = trigger_device{}  # ✅ NEW
    @editable
    CollectButton : button_device = button_device{}  # ✅ NEW
    var IsOccupied : logic = false
    var PlacedCrop : ?TD_Crop = false
    var HeldAmount : float = 0.0  # ✅ NEW - track income like steal game

# ✅ UPDATED - Handler for collecting crops from final spots (TRIGGER - accepts ?agent)
final_spot_collect_trigger_handler := class:
    Manager : TD_Farm_Manager
    Spot : crop_placement_spot
    
    OnTriggered(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            if (Crop := Spot.PlacedCrop?):
                spawn{Manager.CollectCropFromFinalSpot(Agent, Crop, Spot)}

# ✅ NEW - Handler for collect button (BUTTON - accepts agent)
final_spot_collect_button_handler := class:
    Manager : TD_Farm_Manager
    Spot : crop_placement_spot
    
    OnInteracted(Agent : agent) : void =
        if (Crop := Spot.PlacedCrop?):
            spawn{Manager.CollectCropFromFinalSpot(Agent, Crop, Spot)}
# ✅ UPDATED - Selling zone that sells crops when player enters
selling_zone := class(creative_device):
    @editable
    ZoneMutator : mutator_zone_device = mutator_zone_device{}
    
    @editable
    FarmManager : ?TD_Farm_Manager = false
    
    @editable
    EconomyManager : ?economy_manager = false
    
    OnBegin<override>()<suspends>:void =
        ZoneMutator.AgentEntersEvent.Subscribe(OnPlayerEntered)
    
    OnPlayerEntered(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            spawn{SellCarriedCrop(Agent, P)}

    FollowPlayerWithVFX(VFXProp : creative_prop, Agent : agent, Duration : float, Offset : vector3)<suspends> : void =
        StartTime := GetSecondsSinceEpoch()
        
        loop:
            CurrentTime := GetSecondsSinceEpoch()
            if (CurrentTime - StartTime >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewVFXPos := PlayerTransform.Translation + Offset
                VFXProp.MoveTo(NewVFXPos, PlayerTransform.Rotation, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()
    
    SellCarriedCrop(Agent : agent, Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return
        
        if (Manager := FarmManager?, EconManager := EconomyManager?):
            # Find carried crop for this agent
            var FoundCrop : ?TD_Crop = false
            var FoundProp : ?creative_prop = false
            var FoundIndex : int = -1
            
            for (idx -> Carried : Manager.CarriedCrops):
                if (Carried.CarryingAgent = Agent):
                    set FoundCrop = option{Carried.CropProp}
                    set FoundProp = option{Carried.Prop}
                    set FoundIndex = idx
            
            if (Crop := FoundCrop?, Prop := FoundProp?, CropType := Crop.TheCropType?):
                # Give currency
                EconManager.AddCurrency(Player, "Gold", CropType.SellPrice)
                Print("💰 SOLD CROP FOR ${CropType.SellPrice}")
                CropType.SellCropAudioPlayer.Play(Agent)
                CropType.SellCropAccolade.Award(Agent)

                # ✅ SPAWN VFX ON PLAYER WHEN SELLING
                if (Character := Agent.GetFortCharacter[]):
                    PlayerTransform := Character.GetTransform()
                    VFXPos := PlayerTransform.Translation + CropType.SellCropVFXOffset
                    VFXResult := SpawnProp(CropType.SellCropVFXAsset, VFXPos, PlayerTransform.Rotation)
                    
                    if (VFXProp := VFXResult(0)?):
                        VFXProp.Show()
                        spawn{FollowPlayerWithVFX(VFXProp, Agent, CropType.SellCropVFXDuration, CropType.SellCropVFXOffset)}
                
                # ✅ NEW - DISPOSE DISPLAY PROP FROM CARRIED CROP
                if (DP := Crop.CurrentDisplayProp?):
                    if (DP.IsValid[]):
                        DP.Hide()
                        DP.Dispose()
                set Crop.CurrentDisplayProp = false
                
                # ✅ NEW - DISPOSE FINAL SPOT DISPLAY PROP IF IT EXISTS
                if (FinalDP := Crop.CurrentFinalSpotDisplayProp?):
                    if (FinalDP.IsValid[]):
                        FinalDP.Hide()
                        FinalDP.Dispose()
                set Crop.CurrentFinalSpotDisplayProp = false
                
                # Remove from carried list
                if (FoundIndex >= 0):
                    var NewList : []carried_crop = array{}
                    for (idx -> Carried : Manager.CarriedCrops):
                        if (idx <> FoundIndex):
                            set NewList += array{Carried}
                    set Manager.CarriedCrops = NewList
                
                # Dispose prop
                if (Prop.IsValid[]):
                    Prop.Hide()
                    Prop.Dispose()
                
                # ✅ RESET CROP STATE FOR PERSISTENCE
                set Crop.PlacedInFinalSpot = false
                set Crop.CurrentCropProp = false
                set Crop.CurrentFinalSpotDisplayProp = false
                set Crop.IsPlaced = false
                set Crop.IsGrown = false
                set Crop.TheCropType = false
                
                # ✅ SAVE IMMEDIATELY
                if (Manager.SaveCropsOnCollection?):
                    spawn{Manager.SavePlayerFarmStateDelayed(Player)}

# Handler for placement buttons
crop_placement_button_handler := class:
    Manager : TD_Farm_Manager
    Agent : agent
    SpotIndex : int
    MyCropSet : TD_CropSet  # ✅ ADD THIS LINE
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            spawn{Manager.PlaceCropAtSpot(Agent, SpotIndex, MyCropSet)}

# Carried crop (like carried_defender)
carried_crop := struct:
    Prop : creative_prop
    CropProp : TD_Crop
    CarryingAgent : agent

FinalSpotDisplaySetting := class<concrete>:
    @editable
    ShowIncomeDisplay : logic = true
    
    @editable
    DisplayPropAsset : creative_prop_asset = DefaultCreativePropAsset  # ✅ NEED THIS

    @editable
    DisplayOffset : vector3 = vector3{Z := 200.0}  # ✅ ADD THIS
    
    @editable
    InfoLines : []crop_info_line = array{}
    
    @editable
    TextSettings : Text_Banner = Text_Banner{}

    @editable OverrideWithName : logic = false
    
    # ✅ ADD THESE - material instances
    var MaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
 

    # ====================================================================================================
# SEED SELECTION UI CONFIG - NEW
# ====================================================================================================

seed_selection_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 400.0}
    @editable
    QuestionText : string = "Choose Your Seed"
    @editable
    ButtonTextSize : float = 24.0
    @editable
    ExitButtonText : string = "Exit"

# ====================================================================================================
# SEED SELECTION BUTTON HANDLER - NEW
# ====================================================================================================

seed_selection_button_handler := class:
    Manager : TD_Farm_Manager
    Agent : agent
    SelectedRarity : string
    
    OnButtonClicked(Msg:widget_message) : void =
        if (Player := player[Msg.Player], Agent = agent[Player]):
            spawn{Manager.OnSeedSelected(Agent, SelectedRarity)}

# ====================================================================================================
# TOOLTIP MESSAGES
# ====================================================================================================
 
TT_FM_Device_CropSets<localizes>:message = "An array of different collections of crops."
TT_FM_Device_CropTypes<localizes>:message = "An array of different types/presets of crops."
TT_FM_Device_ResetCropsTrigger<localizes>:message = "A trigger device that will reset all crops when triggered."
TT_FM_Device_AddPlayerTrigger<localizes>:message = "A trigger device that will add a player to the farm when triggered allowing them to collect from it."
TT_FM_Device_EconomyManager<localizes>:message = "Reference to the economy manager for currency rewards."
 
# ====================================================================================================
# MAIN FARM MANAGER
# ====================================================================================================
 
TD_Farm_Manager := class(creative_device):
    var GlobalCropIdx : int = 0 
    
    @editable{ToolTip := TT_FM_Device_EconomyManager} 
    EconomyManager : ?economy_manager = false

    @editable  # ✅ ADD THIS
    PersistenceManager : ?Base_TD_Persistence_Manager = false
    
    @editable{ToolTip := TT_FM_Device_CropSets} 
    CropSets : []TD_CropSet = array{}       
    
    @editable{ToolTip := TT_FM_Device_ResetCropsTrigger} 
    ResetCropsTrigger : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_Device_AddPlayerTrigger} 
    AddPlayerTrigger : ?trigger_device = false
    
    @editable
    SaveCropsOnCollection : logic = true
    
    @editable
    LoadCropsOnPlayerJoin : logic = true
    
    @editable
    PlayerConfigs : []farm_player_config = array{}

    @editable
    FinalSpotDisplaySettings : ?FinalSpotDisplaySetting = false

    @editable
    CropDisplaySettings : ?crop_display_setting = false  # ✅ ADD THIS

    @editable
    SeedSelectionUIConfig : seed_selection_ui_config = seed_selection_ui_config{}  # ✅ NEW

    @editable
    OfflineIncomeMultiplier : float = 0.5  # 50% of normal income while offline

    var SeedSelectionUICanvas : [agent]?canvas = map{}  # ✅ NEW - track UI per agent
    var WaitingForSeedSelection : [agent]logic = map{}  # ✅ NEW - track if waiting for selection


    var FarmAddedPlayers : []player = array{}
    var PlayerCropData : [player][]crop_state_data = map{}
    var PlayerClassIndex : [player]int = map{}  # NEW - track each player's class
    var CurrentPlantingCrop : [agent]?TD_Crop = map{}
    var PlayerLastOnlineTimes : [player]float = map{}

    StringToMessage<localizes>(InString : string) : message = "{InString}"
 
    OnBegin<override>()<suspends>:void=
        Sleep(1.0)

        Print("=== SUBSCRIBING TO EVENTS ===")
        ResetCropsTrigger.TriggeredEvent.Subscribe(ResetAllCrops)
        if (AddTrigger := AddPlayerTrigger?):
            AddTrigger.TriggeredEvent.Subscribe(AddPlayerToFarm)
        
        # Initialize crop sets
        for (CS : CropSets):              
            set CS.FarmManager = option{Self}
            CS.InitializeCrops()
            CS.EnableTrigger.TriggeredEvent.Subscribe(CS.EnableSet)

        HideAllIncomeDisplays()
        
         # Setup player persistence
        Print("Subscribing to PlayerAddedEvent")
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        Print("Subscribing to PlayerRemovedEvent")
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

            # ✅ ADD THIS - Initialize all players already in the game (auto-assigned)
        Print("🌾 Initializing existing players...")
        for(Player : GetPlayspace().GetPlayers()):
            if(Player.IsActive[]):
                Print("🌾 INITIALIZING EXISTING PLAYER:")
                OnPlayerAdded(Player)
            
 
    OnPlayerAdded(Player : player) : void =
        if (not Player.IsActive[]):
            return
        
        # ✅ INITIALIZE LAST ONLINE TIME
        CurrentTime := GetSecondsSinceEpoch()
        if (set PlayerLastOnlineTimes[Player] = CurrentTime) {}
        
        # ✅ INITIALIZE PERSISTENCE
        if (PersistMgr := PersistenceManager?):
            PersistMgr.InitializePlayer(Player)

    OnPlayerRemoved(Player : player) : void =
        Print("!!! ONPLAYERREMOVED CALLED !!!")
        
        # ✅ SAVE LAST ONLINE TIME
        CurrentTime := GetSecondsSinceEpoch()
        if (set PlayerLastOnlineTimes[Player] = CurrentTime) {}
        
        Print("PLAYER REMOVED - Saving crops for player")
        spawn{CleanupPlayer(Player)}

    CleanupPlayer(Player : player)<suspends> : void =
        Print("!!! CLEANUP PLAYER !!!")
        
        # Save crops first
        SavePlayerFarmState(Player)
        
        # Remove from farm added players list
        var NewList : []player = array{}
        for (Existing : FarmAddedPlayers):
            if (Existing <> Player):
                set NewList += array{Existing}
        set FarmAddedPlayers = NewList
        
        Print("!!! CLEANUP COMPLETE !!!")
        
 
    InitializePlayerFarm(Player : player) : void =
        if (not Player.IsActive[]):
            return
        
        Print("🌾 INITIALIZEPLAYERFARM CALLED FOR PLAYER")
        
        # ✅ INITIALIZE PLACEMENT SPOTS
        if (Agent := agent[Player]):
            Print("🌾 Agent found for player")
            for (CropSet : CropSets):
                CurrentCropSet := CropSet  # ← Copy it
                Print("🌾 Processing CropSet with {CurrentCropSet.CropPlacementSpots.Length} spots")
                for (SpotIdx := 0..CurrentCropSet.CropPlacementSpots.Length-1):
                    if (Spot := CurrentCropSet.CropPlacementSpots[SpotIdx]):
                        Handler := crop_placement_button_handler{
                            Manager := Self,
                            Agent := Agent,
                            SpotIndex := SpotIdx,
                            MyCropSet := CurrentCropSet  # ← Use the copy
                        }
                        Spot.PlacementButton.InteractedWithEvent.Subscribe(Handler.OnInteracted)
                        Print("🌾 Subscribed to placement button {SpotIdx}")
                        spawn{EnablePlacementButtonDelayed(Spot)}
                        
                        # ✅ SUBSCRIBE TO INCOME COLLECTION TRIGGER
                        Spot.ClaimIncomeTrigger.TriggeredEvent.Subscribe(CollectCropIncome)

                        # ✅ NEW - SUBSCRIBE TO COLLECT BUTTON FOR PICKING UP
                        TriggerHandler := final_spot_collect_trigger_handler{
                            Manager := Self,
                            Spot := Spot
                        }
                        ButtonHandler := final_spot_collect_button_handler{
                            Manager := Self,
                            Spot := Spot
                        }
                        Spot.CollectTrigger.TriggeredEvent.Subscribe(TriggerHandler.OnTriggered)
                        Spot.CollectButton.InteractedWithEvent.Subscribe(ButtonHandler.OnInteracted)
                        Spot.CollectButton.Disable()

                        # ✅ NEW - Update button text with sell price
                        if (PlacedCrop := Spot.PlacedCrop?):
                            if (CropType := PlacedCrop.TheCropType?):
                                Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${CropType.SellPrice}"))
        
            # ✅ INITIALIZE INCOME DISPLAY PROP MATERIALS (Pre-placed, never move)
            for (CropSet : CropSets):
                for (Spot : CropSet.CropPlacementSpots):
                    if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)

        else:
            Print("🌾 NO AGENT FOUND FOR PLAYER")

    FollowPlayerWithVFX(VFXProp : creative_prop, Agent : agent, Duration : float, Offset : vector3)<suspends> : void =
        StartTime := GetSecondsSinceEpoch()
        
        loop:
            CurrentTime := GetSecondsSinceEpoch()
            if (CurrentTime - StartTime >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewVFXPos := PlayerTransform.Translation + Offset
                VFXProp.MoveTo(NewVFXPos, PlayerTransform.Rotation, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()

    CollectCropFromFinalSpot(Agent : agent, Crop : TD_Crop, Spot : crop_placement_spot)<suspends> : void =
        var P : ?player = false
        if (CheckPlayer := player[Agent]):
            if (not CheckPlayer.IsActive[]):
                return
            set P = option{CheckPlayer}
        
        Print(">>> COLLECTING CROP FROM FINAL SPOT")
    
        # ✅ PLAY PICK UP FROM FINAL SPOT AUDIO AND AWARD ACCOLADE
        if (CropType := Crop.TheCropType?):
            CropType.PickUpAudioPlayer.Play(Agent)
            CropType.PickUpAccolade.Award(Agent)
        
        if (CropType := Crop.TheCropType?, PlayerToReward := P?):
            # ✅ NEW - GIVE ANY ACCUMULATED INCOME WHEN PICKING UP
            if (Manager := Crop.FarmManager?, EconManager := Manager.EconomyManager?):
                if (Spot.HeldAmount > 0.0):
                    for (Reward : CropType.IncomePerSecond):
                        if (AmountInt := Floor[Spot.HeldAmount]):
                            EconManager.AddCurrency(PlayerToReward, Reward.CurrencyName, AmountInt)
                            Print(">>> Gave {AmountInt} {Reward.CurrencyName} when picking up crop")
            
            # ✅ STOP INCOME GENERATION
            Crop.CancelEvent.Signal()
            
            # ✅ HIDE AND DISPOSE CURRENT PROPS
            if (CP := Crop.CurrentCropProp?):
                if (CP.IsValid[]):
                    CP.Hide()
                    CP.Dispose()
            set Crop.CurrentCropProp = false
            
            if (DP := Crop.CurrentFinalSpotDisplayProp?):
                if (DP.IsValid[]):
                    DP.Hide()
                    DP.Dispose()
            set Crop.CurrentFinalSpotDisplayProp = false
            
            # ✅ RESET SPOT (INCLUDING INCOME AMOUNT)
            set Spot.IsOccupied = false
            set Spot.PlacedCrop = false
            set Spot.HeldAmount = 0.0  # ✅ CRITICAL - RESET INCOME TO 0
            Spot.PlacementButton.Enable()
            Spot.CollectButton.Disable()
            
            # ✅ CLEAR INCOME DISPLAY
            MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
            Spot.FinalSpotIncomeDisplayProp.Hide()
            
            # ✅ SPAWN PROP TO CARRY
            FixedTransform := FixTransform1(Spot.Location)
            SpawnResult := SpawnProp(CropType.GrowingPropAsset, FixedTransform.Translation, FixedTransform.Rotation)

            if (Prop := SpawnResult(0)?):
                Prop.Show()
                
                # ✅ ADD TO CARRIED LIST
                if (Manager := Crop.FarmManager?):
                    NewCarried := carried_crop{Prop := Prop, CropProp := Crop, CarryingAgent := Agent}
                    set Manager.CarriedCrops += array{NewCarried}
                    
                    # ✅ RESET CROP STATE
                    set Crop.PlacedInFinalSpot = false
                    set Crop.PlacedSpotIndex = -1
                    set Crop.PlacingAgent = false
                    
                    # ✅ FOLLOW PLAYER
                    spawn{Manager.FollowPlayerWithCrop(Prop, Agent)}
                    
                    # ✅ SAVE STATE
                    if (Manager.SaveCropsOnCollection?, PlayerToSave := P?):
                        spawn{Manager.SavePlayerFarmStateDelayed(PlayerToSave)}
                    
                    Print(">>> ✅ Crop picked up and ready to move to another final spot")

    EnablePlacementButtonDelayed(Spot : crop_placement_spot)<suspends> : void =
        Sleep(0.2)
        Print("🌾 EnablePlacementButtonDelayed - IsOccupied: {if (Spot.IsOccupied?) then "YES" else "NO"}")
        if (not Spot.IsOccupied?):
            Print("🌾 ENABLING BUTTON")
            Spot.PlacementButton.Enable()
        else:
            Print("🌾 SPOT IS OCCUPIED - NOT ENABLING")

    SavePlayerFarmState(Player : player) : void =
        Print("=== SAVE FARM STATE CALLED ===")
        if (not Player.IsActive[]):
            return
        var CropStates : []crop_state_data = array{}
        CurrentEpoch := GetSecondsSinceEpoch()
        
        Print("=== SAVING CROPS ===")
        
        for (CropSet : CropSets):
            for (Crop : CropSet.Crops):
                # ✅ SKIP CROPS BEING CARRIED
                var IsBeingCarried : logic = false
                for (Carried : CarriedCrops):
                    if (Carried.CropProp.CropIdx = Crop.CropIdx):
                        set IsBeingCarried = true
                
                if (IsBeingCarried?):
                    Print("SKIP: Crop {Crop.CropIdx} is being carried")
                
                # ✅ ADD THIS FLAG
                var ShouldSaveGrowing : logic = true
                
                var HasFinalSpotCrop : logic = false
                var HasGrowingCrop : logic = false
                
                if (PlacedSpot := Crop.PlacedInFinalSpot?):
                    set HasFinalSpotCrop = true
                
                if (Crop.IsPlaced? or Crop.IsGrown?):
                    if (not HasFinalSpotCrop?):
                        set HasGrowingCrop = true
                    else if (Crop.TheCropTypeIndex <> Crop.FinalSpotCropTypeIndex):
                        set HasGrowingCrop = true
                
                # Save final spot state
                if (HasFinalSpotCrop?):
                    if (PlacedSpot := Crop.PlacedInFinalSpot?):
                        FinalState := crop_state_data{
                            CropIndex := Crop.CropIdx
                            IsGrown := true
                            IsPlaced := true
                            TimeRemaining := 0.0
                            LastWateredEpoch := CurrentEpoch
                            LastOnlineEpoch := CurrentEpoch
                            IsDead := false
                            CropTypeIndex := Crop.FinalSpotCropTypeIndex
                            WasInFinalSpot := true
                            PlacedSpotIndex := Crop.PlacedSpotIndex
                            HeldAmount := PlacedSpot.HeldAmount
                        }
                        set CropStates += array{FinalState}
                        Print("SAVE FINAL: CropIdx={Crop.CropIdx}, TypeIdx={Crop.FinalSpotCropTypeIndex}, SpotIdx={Crop.PlacedSpotIndex}, HeldAmount={PlacedSpot.HeldAmount}")
                        
                        # ✅ ADD THIS - Don't save growing location if crop is at final spot
                        set ShouldSaveGrowing = false
                
                # Save growing location state (only if NOT at final spot AND has valid type)
                if (ShouldSaveGrowing?, HasGrowingCrop?, Crop.TheCropTypeIndex >= 0):
                    # ✅ ADD THIS CHECK - Only save if crop is actually still at growing location
                    if (not Crop.PlacedInFinalSpot?):
                        GrowingState := crop_state_data{
                            CropIndex := Crop.CropIdx
                            IsGrown := Crop.IsGrown
                            IsPlaced := Crop.IsPlaced
                            TimeRemaining := 0.0
                            LastWateredEpoch := Crop.LastWateredTime
                            LastOnlineEpoch := CurrentEpoch
                            IsDead := Crop.IsDead
                            CropTypeIndex := Crop.TheCropTypeIndex
                            WasInFinalSpot := false
                            PlacedSpotIndex := -1
                            HeldAmount := 0.0
                        }
                        set CropStates += array{GrowingState}
                        Print("SAVE GROWING: CropIdx={Crop.CropIdx}, IsPlaced={if (Crop.IsPlaced?) then "true" else "false"}, IsGrown={if (Crop.IsGrown?) then "true" else "false"}, TypeIdx={Crop.TheCropTypeIndex}")
        Print("Total crops saving: {CropStates.Length}")
        
        if (PersistMgr := PersistenceManager?):
            PersistMgr.SaveCropStates(Player, CropStates)
            Print("Saved to persistence manager")

    # ✅ ADD THIS NEW METHOD RIGHT HERE
    SavePlayerFarmStateDelayed(Player : player)<suspends> : void =
        if (not Player.IsActive[]):
            return
        Sleep(0.5)
        SavePlayerFarmState(Player)

    ShowSeedSelectionUI(Agent:agent, CropSet:TD_CropSet, CropBeingPlanted:TD_Crop)<suspends>:void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (PlayerUI := GetPlayerUI[P]):
                UIConfig := SeedSelectionUIConfig
                
                # Question text
                QuestionBlock := text_block{
                    DefaultText := StringToMessage(UIConfig.QuestionText),
                    DefaultTextColor := NamedColors.White,
                    DefaultTextSize := 28.0
                }
                
                # Collect unique rarities
                var UniqueRarities : []string = array{}
                for (CropType : CropSet.SharedCropPool):
                    if (not CropType.IsSpecificSeed?):
                        if (not UniqueRarities.Find[CropType.SeedRarity]):
                            set UniqueRarities += array{CropType.SeedRarity}
                
                var SeedButtons : []widget = array{}
                
                # Create button for each RARITY
                for (RarityIdx := 0..UniqueRarities.Length - 1):
                    if (Rarity := UniqueRarities[RarityIdx]):
                        # Get seed count for this rarity
                        var SeedCount : int = 0
                        if (EconManager := EconomyManager?):
                            SeedName := "{Rarity} Seed"
                            set SeedCount = EconManager.GetCurrencyAmount(P, SeedName)
                        
                        # Add button for this rarity
                        ButtonText := "{Rarity} ({SeedCount})"
                        SeedBtn := button_loud{DefaultText := StringToMessage(ButtonText)}
                        
                        BtnHandler := seed_selection_button_handler{
                            Manager := Self,
                            Agent := Agent,
                            SelectedRarity := Rarity  # Use rarity string
                        }
                        SeedBtn.OnClick().Subscribe(BtnHandler.OnButtonClicked)
                        
                        set SeedButtons += array{SeedBtn}
                
                # Create button stack for seeds only
                var ButtonSlots : []stack_box_slot = array{}
                for (Btn : SeedButtons):
                    set ButtonSlots += array{stack_box_slot{
                        Widget := Btn,
                        Padding := margin{Bottom := 10.0}
                    }}
                
                ButtonStack := stack_box{
                    Orientation := orientation.Vertical,
                    Slots := ButtonSlots
                }
                
                # Exit button (separate)
                ExitBtn := button_loud{DefaultText := StringToMessage(UIConfig.ExitButtonText)}
                ExitBtn.OnClick().Subscribe(OnSeedSelectionExitPressed)
                
                # Background
                Background := texture_block{
                    DefaultImage := UIConfig.BackgroundTexture,
                    DefaultDesiredSize := UIConfig.BackgroundSize
                }
                
                # Main panel with exit at bottom
                MainPanel := overlay{
                    Slots := array{
                        overlay_slot{Widget := Background},
                        overlay_slot{
                            Widget := QuestionBlock,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Top,
                            Padding := margin{Top := 40.0}
                        },
                        overlay_slot{
                            Widget := ButtonStack,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Center
                        },
                        overlay_slot{
                            Widget := ExitBtn,
                            HorizontalAlignment := horizontal_alignment.Center,
                            VerticalAlignment := vertical_alignment.Bottom,
                            Padding := margin{Bottom := 20.0}
                        }
                    }
                }
                
                UICanvas := canvas{
                    Slots := array{
                        canvas_slot{
                            Widget := MainPanel, 
                            Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.5}, Maximum := vector2{X:=0.5, Y:=0.5}},
                            Alignment := vector2{X := 0.5, Y := 0.5},
                            SizeToContent := true
                        }
                    }
                }

                PlayerUI.AddWidget(UICanvas, player_ui_slot{InputMode := ui_input_mode.All})
                if (set CurrentPlantingCrop[Agent] = option{CropBeingPlanted}) {}
                if (set SeedSelectionUICanvas[Agent] = option{UICanvas}) {}
                if (set WaitingForSeedSelection[Agent] = true) {}

    # ✅ NEW FUNCTION - Hide seed selection UI
    HideSeedSelectionUI(Agent:agent):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (PlayerUI := GetPlayerUI[P]):
                if (UI := SeedSelectionUICanvas[Agent]?):
                    PlayerUI.RemoveWidget(UI)
                if (set SeedSelectionUICanvas[Agent] = false) {}
                if (set WaitingForSeedSelection[Agent] = false) {}

    OnSeedSelected(Agent:agent, SelectedRarity:string)<suspends>:void =
        Print(">>> OnSeedSelected called - SelectedRarity: {SelectedRarity}")
        
        if (P := player[Agent]):
            if (not P.IsActive[]):
                Print(">>> Player not active")
                return
            if (EconManager := EconomyManager?):
                Print(">>> EconManager found")
                if (Crop := CurrentPlantingCrop[Agent]?):
                    Print(">>> Found stored crop: {Crop.CropIdx}")
                    if (CropSet := Crop.MyCropSet?):
                        Print(">>> Found CropSet")
                        
                        # ✅ BUILD POOL OF ALL CROPS WITH THIS RARITY
                        var RarityCrops : []TD_CropType = array{}
                        for (CropType : CropSet.SharedCropPool):
                            if (CropType.SeedRarity = SelectedRarity):
                                set RarityCrops += array{CropType}
                        
                        # ✅ RANDOMLY PICK FROM POOL
                        if (RarityCrops.Length > 0):
                            RandomIdx := GetRandomInt(0, RarityCrops.Length - 1)
                            if (SelectedCropType := RarityCrops[RandomIdx]):
                                SeedName := "{SelectedRarity} Seed"
                                SeedCount := EconManager.GetCurrencyAmount(P, SeedName)
                                
                                if (SeedCount > 0):
                                    EconManager.AddCurrency(P, SeedName, -1)
                                    set Crop.TheCropType = option{SelectedCropType}
                                    HideSeedSelectionUI(Agent)
                                    spawn{Crop.PlantSelectedCrop(Agent, SelectedCropType)}
                                else:
                                    Print(">>> No seeds available!")
                        else:
                            Print(">>> No crop types found with rarity {SelectedRarity}")
                    else:
                        Print(">>> CropSet not found")
                else:
                    Print(">>> No stored crop found for agent")
            else:
                Print(">>> EconManager not found")

    OnSeedSelectionExitPressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Agent := agent[Player]):
                HideSeedSelectionUI(Agent)

    CollectCropIncome(MAgent : ?agent) : void =
        if (Agent := MAgent?, P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (EconManager := EconomyManager?):
                for (CropSet : CropSets):
                    for (Spot : CropSet.CropPlacementSpots):
                        if (PlacedCrop := Spot.PlacedCrop?):
                            if (Spot.HeldAmount > 0.0, CropType := PlacedCrop.TheCropType?):
                                # Give currency
                                for (Reward : CropType.IncomePerSecond):
                                    if (AmountInt := Floor[Spot.HeldAmount]):
                                        EconManager.AddCurrency(P, Reward.CurrencyName, AmountInt)
                                            if (CropType.IncomePerSecond.Length > 0):
                                                CropType.CollectIncomeAudioPlayer.Play(Agent)
                                                CropType.CollectIncomeAccolade.Award(Agent)

                                                # ✅ SPAWN VFX ON PLAYER WHEN COLLECTING INCOME
                                                if (Character := Agent.GetFortCharacter[]):
                                                    PlayerTransform := Character.GetTransform()
                                                    VFXPos := PlayerTransform.Translation + CropType.CollectIncomeVFXOffset
                                                    VFXResult := SpawnProp(CropType.CollectIncomeVFXAsset, VFXPos, PlayerTransform.Rotation)
                                                    
                                                    if (VFXProp := VFXResult(0)?):
                                                        VFXProp.Show()
                                                        spawn{FollowPlayerWithVFX(VFXProp, Agent, CropType.CollectIncomeVFXDuration, CropType.CollectIncomeVFXOffset)}
                                
                                # ✅ RESET INCOME AMOUNT (line 1) TO 0, NOT "Collect" (line 2)
                                set Spot.HeldAmount = 0.0
                                if (Manager := PlacedCrop.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
                                    AssignParameters2(PlacedCrop.IncomeMaterialInstance01, "$0", FinalDisplaySettings.TextSettings, 1)
                                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(PlacedCrop.IncomeMaterialInstance01, ?Index := 2)

    OnFarmClassSwitch(Agent:agent, ClassIndex:int):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (set PlayerClassIndex[P] = ClassIndex) {}
            Print("Player assigned to farm class {ClassIndex}")
        
            # ✅ Load crops AFTER class assignment
            if (LoadCropsOnPlayerJoin?):
                LoadPlayerFarmState(P)
            
            # ✅ CREATE WATER UI FOR THIS PLAYER
            for (CropSet : CropSets):
                if (CropSet.RequiresWatering?):
                    spawn{CropSet.CreateWaterUI(P)}

            # ✅ INITIALIZE FARM NOW (after class assigned)
            InitializePlayerFarm(P)
 
    LoadPlayerFarmState(Player : player) : void =
        if (not Player.IsActive[]):
            return
        if (PersistMgr := PersistenceManager?):
            CropStates := PersistMgr.LoadCropStates(Player)
            Print("=== LOADING CROPS ===")
            Print("Total crops loading: {CropStates.Length}")
            
            # ✅ ADD STAGGER
            var DelayIndex : int = 0
            for (CropState : CropStates):
                Print("LOAD: CropIdx={CropState.CropIndex}, IsPlaced={if (CropState.IsPlaced?) then "true" else "false"}, IsGrown={if (CropState.IsGrown?) then "true" else "false"}, IsFinal={if (CropState.WasInFinalSpot?) then "true" else "false"}, TypeIdx={CropState.CropTypeIndex}")
                spawn{RestoreCropDelayed(CropState, Player, DelayIndex)}  # ✅ PASS DELAY INDEX
                set DelayIndex += 1
    
    # ✅ ADD THIS NEW FUNCTION
    RestoreCropDelayed(CropState : crop_state_data, LoadingPlayer : player, DelayIndex : int)<suspends> : void =
        Sleep(DelayIndex * 0.2)  # ✅ 0.2 second stagger per crop
        spawn{RestoreCrop(CropState, LoadingPlayer)}

    var CarriedCrops : []carried_crop = array{}

    HideAllIncomeDisplays() : void =
        for (CropSet : CropSets):
            for (Spot : CropSet.CropPlacementSpots):
                if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                    # Apply blank materials to avoid any flicker/placeholder text
                    MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 2)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 0)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                    Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                    Spot.FinalSpotIncomeDisplayProp.Hide()

    PlaceCropAtSpot(Agent:agent, SpotIdx:int, TargetCropSet:TD_CropSet)<suspends>:void =
        Print("DEBUG: PlaceCropAtSpot called - SpotIdx: {SpotIdx}")
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
    
        var CarriedCrop : ?carried_crop = false
        for (Carried : CarriedCrops):
            if (Carried.CarryingAgent = Agent):
                set CarriedCrop = option{Carried}
    
        if (not CarriedCrop?):
            Print("DEBUG: NO CARRIED CROP FOUND - returning early")
            return
    
        Print("DEBUG: Carried crop found")
    
        if (CC := CarriedCrop?):
            Print("DEBUG: Checking crop properties...")
            
            if (CropType := CC.CropProp.TheCropType?):
                CropTypeName := CropType.CropName
                Print("DEBUG: ✓ TheCropType IS SET - {CropTypeName}")
            else:
                Print("DEBUG: ✗ TheCropType IS FALSE/NOT SET")
            
            Print("DEBUG: Looking for valid CropSet and placement spot...")
            if (SpotIdx >= 0, SpotIdx < TargetCropSet.CropPlacementSpots.Length):
                if (Spot := TargetCropSet.CropPlacementSpots[SpotIdx]):
                    Print("DEBUG: ✓ Found valid CropSet - SpotIdx {SpotIdx} in range")
                        Print("DEBUG: ✓ Found placement spot at index {SpotIdx}")
                        
                        var NewCarriedList : []carried_crop = array{}
                        for (Carried : CarriedCrops):
                            if (Carried.Prop.GetTransform().Translation <> CC.Prop.GetTransform().Translation):
                                set NewCarriedList += array{Carried}
                        set CarriedCrops = NewCarriedList

                        Print("DEBUG: ✓ Removed crop from CarriedCrops - new count: {NewCarriedList.Length}")

                        # ✅ ADD THIS - DISPOSE OLD GROWING DISPLAY PROP
                        if (OldDispProp := CC.CropProp.CurrentDisplayProp?):
                            if (OldDispProp.IsValid[]):
                                OldDispProp.Dispose()
                        set CC.CropProp.CurrentDisplayProp = false

                        # ✅ HIDE THE PROP BUT DON'T DISPOSE YET
                        CC.Prop.Hide()
                        Sleep(0.5)

                        FixedTransform := FixTransform1(Spot.Location)
                        FixedTransformWithScale := transform{
                            Translation := FixedTransform.Translation,
                            Rotation := FixedTransform.Rotation,
                            Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}
                        }

                        CC.Prop.Show()
                        if (CC.Prop.TeleportTo[FixedTransformWithScale]):
                            set Spot.IsOccupied = true
                            set Spot.PlacedCrop = option{CC.CropProp}
                            if (CropType := CC.CropProp.TheCropType?):
                                Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${CropType.SellPrice}"))
                                Spot.CollectButton.Enable()
                            Spot.PlacementButton.Disable()
                            set CC.CropProp.PlacedInFinalSpot = option{Spot}
                            set CC.CropProp.PlacedSpotIndex = SpotIdx  # ← Make sure this runs
                            Print("DEBUG: ✓ PlacedSpotIndex set to {ToString(SpotIdx)} for crop {ToString(CC.CropProp.CropIdx)}")
                            set CC.CropProp.FinalSpotCropTypeIndex = CC.CropProp.TheCropTypeIndex
                            set CC.CropProp.CurrentCropProp = option{CC.Prop}  # ← Keep the prop reference
                            set CC.CropProp.PlacingAgent = option{Agent}  # Add this in PlaceCropAtSpot
                            #set CC.CropProp.IsPlaced = false
                            #set CC.CropProp.IsGrown = false


                            # ✅ ADD THIS - DISABLE WATERING IMMEDIATELY
                            CC.CropProp.WateringButton.Disable()
                            if (CropSet1 := CC.CropProp.MyCropSet?):
                                CropSet1.CriticalHUD.Hide()
                                CropSet1.CriticalTimer.Reset()

                                CC.CropProp.HideCriticalForPlacer()
                            if (CropSet1 := CC.CropProp.MyCropSet?):
                                CropSet1.CriticalTimer.Reset()
                            if (Crit := CC.CropProp.CurrentCriticalProp?):
                                if (Crit.IsValid[]):
                                    Crit.Hide()
                                    Crit.Dispose()
                            set CC.CropProp.CurrentCriticalProp = false

                            # ✅ DISABLE COLLECT AT ORIGINAL LOCATION
                            CC.CropProp.CollectDevices.TriggerToCollect.Disable()
                            CC.CropProp.CollectDevices.ButtonToCollect.Disable()

                            # ✅ DISPOSE DISPLAY PROP FROM GROWING LOCATION
                            if (DispProp := CC.CropProp.CurrentDisplayProp?):
                                if (DispProp.IsValid[]):
                                    DispProp.Dispose()
                            set CC.CropProp.CurrentDisplayProp = false



                             # ✅ CANCEL GROWING TASKS - they're still running!
                            CC.CropProp.CancelEvent.Signal()
    
                            if (Manager := CC.CropProp.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, CropType := CC.CropProp.TheCropType?):
                                Print("DEBUG: ALL CONDITIONS MET - Setting up income and static displays")
                                if (FinalDisplaySettings.ShowIncomeDisplay?):
                                    Print("DEBUG: ShowIncomeDisplay is TRUE")
                                    
                                    # ✅ UPDATE INCOME DISPLAY (pre-placed prop)
                                    if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance01, "0", FinalDisplaySettings.TextSettings, 1)
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                                        AssignParameters2(CC.CropProp.IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
                                        
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance01, ?Index := 2)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance02, ?Index := 0)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(CC.CropProp.IncomeMaterialInstance03, ?Index := 4)
                                        
                                        MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                                        Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                                        
                                        Spot.FinalSpotIncomeDisplayProp.Show()
                                        Print("DEBUG: Income display updated and shown")
    
                                    Print("DEBUG: Attempting to spawn static display prop")
                                    FixedSpotTransform := FixTransform1(Spot.Location)
                                    Print("DEBUG: FixedSpotTransform.Translation = {FixedSpotTransform.Translation}")
                                    
                                    DisplayPos := FixedSpotTransform.Translation + FinalDisplaySettings.DisplayOffset
                                    DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                                    Print("DEBUG: DisplayPos = {DisplayPos}")
                                    
                                    DisplayResult := SpawnProp(FinalDisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                                    
                                    if (DispProp := DisplayResult(0)?):
                                        Print("DEBUG: ✓ Static display prop spawned")
                                        set CC.CropProp.CurrentFinalSpotDisplayProp = option{DispProp}
                                        Print("DEBUG: ✓ Stored prop reference")
                                        
                                        Print("DEBUG: Prop initial location = {DispProp.GetTransform().Translation}")
                                        
                                        # ✅ TRY SHOWING IT FIRST BEFORE TELEPORT
                                        DispProp.Show()
                                        Print("DEBUG: ✓ Prop shown (before teleport)")
                                        
                                        FinalTransform := transform{
                                            Translation := DisplayPos,
                                            Rotation := DisplayRot,
                                            Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                                        }
                                        
                                        if (DispProp.TeleportTo[FinalTransform]):
                                            Print("DEBUG: ✓ Teleported to {DisplayPos}")
                                        else:
                                            Print("DEBUG: ✗ Teleport failed")
                                        
                                        Print("DEBUG: Prop location after teleport = {DispProp.GetTransform().Translation}")
                                        if (DispProp.IsValid[]):
                                            Print("DEBUG: ✓ Prop is valid")
                                        else:
                                            Print("DEBUG: ✗ Prop is NOT valid")
                                        
                                        # ✅ SET MATERIALS
                                        CC.CropProp.UpdateFinalSpotStaticInfo(DispProp)
                                        Print("DEBUG: ✓ Materials set")
                                    else:
                                        Print("DEBUG: ✗ Failed to spawn static display prop")


                                    # Hide critical prop if it exists
                                    if (CP := CC.CropProp.CurrentCriticalProp?):
                                        CP.Hide()
                                        CP.Dispose()
                                    set CC.CropProp.CurrentCriticalProp = false
                                    
                                    spawn{CC.CropProp.GenerateIncomeAtFinalSpot(Agent)}
                                    if (CropType1 := CC.CropProp.TheCropType?):
                                        CropType1.PlaceInFinalSpotAudioPlayer.Play(Agent)
                                        CropType1.PlaceInFinalSpotAccolade.Award(Agent)

                                        # ✅ SPAWN VFX PROP AT FINAL SPOT
                                    if (CropType1 := CC.CropProp.TheCropType?):
                                        VFXPos := FixedSpotTransform.Translation + vector3{Z := 100.0}  # Adjust height as needed
                                        VFXResult := SpawnProp(CropType.PlaceInFinalSpotVFXAsset, VFXPos, FixedSpotTransform.Rotation)
                                        
                                        if (VFXProp := VFXResult(0)?):
                                            VFXProp.Show()
                                            spawn{DestroyVFXAfterDelay(VFXProp, CropType.PlaceInFinalSpotVFXDuration)}
                                    spawn{CC.CropProp.RefreshIncomeDisplay()}
                                    

                                    # ✅ ADD THIS - SAVE IMMEDIATELY AFTER PLACEMENT
                                    if (P := player[Agent]):
                                        if (Manager.SaveCropsOnCollection?):
                                            spawn{Manager.SavePlayerFarmStateDelayed(P)}
                            else:
                                Print("DEBUG: FAILED - One condition is false")

                                # ✅ RESET STATE SO NEW CROP CAN BE PLANTED AT GROWING LOCATION
                            #set CC.CropProp.IsPlaced = false
                            #set CC.CropProp.IsGrown = false
                            set CC.CropProp.CurrentWaterAmount = 0.0


                            # ✅ RE-ENABLE PLACEMENT BUTTON AT ORIGINAL LOCATION
                            if (PDevs := CC.CropProp.PlacementDevices?):
                                PDevs.TriggerToPlace.Enable()
                                PDevs.ButtonToPlace.Enable()
                                PDevs.ButtonToPlace.SetInteractionText(CC.CropProp.StringToMessage("Plant Your Seed"))

    DestroyVFXAfterDelay(VFXProp : creative_prop, Duration : float)<suspends> : void =
        Sleep(Duration)
        if (VFXProp.IsValid[]):
            VFXProp.Hide()
            VFXProp.Dispose()

    FollowPlayerWithCrop(Prop:creative_prop, Agent:agent)<suspends>:void =
        if (Character := Agent.GetFortCharacter[]):
            # Check player is active before using character
            if (P := player[Agent]):
                if (not P.IsActive[]):  # ← ADD THIS
                    return
        loop:
            var StillCarried : logic = false
            for (Carried : CarriedCrops):
                if (Carried.Prop.IsValid[], Prop.IsValid[]):
                    if (Carried.Prop.GetTransform().Translation = Prop.GetTransform().Translation, Carried.CarryingAgent = Agent):
                        set StillCarried = true
            
            if (StillCarried = false):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                PlayerTransform := Character.GetTransform()
                NewPropPosition := PlayerTransform.Translation + vector3{X := 100.0, Y := 0.0, Z := 50.0}
                NewTransform := transform{
                    Translation := NewPropPosition,
                    Rotation := PlayerTransform.Rotation,
                    Scale := Prop.GetTransform().Scale
                }
                MoveResult := Prop.MoveTo(NewTransform, 0.1)
                if (MoveResult = move_to_result.DestinationReached):
                    Sleep(0.0)
                else:
                    break
            else:
                break

    RestoreCrop(CropState : crop_state_data, LoadingPlayer : player)<suspends> : void =
        Print("=== RESTORE CROP START ===")
        Print("CropIndex: {CropState.CropIndex}, IsPlaced: {if (CropState.IsPlaced?) then "true" else "false"}, IsGrown: {if (CropState.IsGrown?) then "true" else "false"}")
        
        if:
            Crops := GetCropByIndex[CropState.CropIndex]
            Crop := Crops[0]
        then:
            set Crop.IsDead = CropState.IsDead
            
            if (CropTypeIdx := CropState.CropTypeIndex, CropTypeIdx >= 0):
                if (CropSet := Crop.MyCropSet?):
                    if (CropTypeIdx < CropSet.SharedCropPool.Length):
                        if (CropType := CropSet.SharedCropPool[CropTypeIdx]):
                            set Crop.TheCropType = option{CropType}
                            set Crop.TheCropTypeIndex = CropTypeIdx
                            Print("DEBUG: Restored CropType: {CropType.CropName}")
                        else:
                            return
                    else:
                        return
                else:
                    return
            else:
                return
            
            if (CropSet := Crop.MyCropSet?):
                if (CropSet.RequiresWatering?):
                    CurrentEpoch := GetSecondsSinceEpoch()
                    TimeSinceWater := CurrentEpoch - CropState.LastWateredEpoch
                    TimeUntilDeathSec := DurationToSeconds(CropSet.TimeUntilDeath)
                    CriticalTimeSec := DurationToSeconds(CropSet.CriticalTime)
                    
                    if (TimeSinceWater >= TimeUntilDeathSec - CriticalTimeSec):
                        set Crop.LastWateredTime = CurrentEpoch - (TimeUntilDeathSec - CriticalTimeSec)
                    else:
                        set Crop.LastWateredTime = CropState.LastWateredEpoch
                
                if (CropState.IsDead?):
                    if (PlacementDevs := Crop.PlacementDevices?):
                        PlacementDevs.TriggerToPlace.Enable()
                        PlacementDevs.ButtonToPlace.Enable()
                        PlacementDevs.ButtonToPlace.SetInteractionText(Crop.StringToMessage("Plant Your Seed"))
                    return
                
                # ✅ CHECK IF PLACED FIRST (could still be growing)
                if (not CropState.IsPlaced? and not CropState.WasInFinalSpot?):
                    return
                
                if (CropType := Crop.TheCropType?):
                    if (CropState.WasInFinalSpot?):
                        # ✅ FINAL SPOT CROPS - Restore to saved spot index
                        if (SavedSpotIdx := CropState.PlacedSpotIndex, SavedSpotIdx >= 0, SavedSpotIdx < CropSet.CropPlacementSpots.Length):
                            if (TargetSpot := CropSet.CropPlacementSpots[SavedSpotIdx]):
                                if (not TargetSpot.IsOccupied?):
                                    Print("DEBUG: RESTORING TO SAVED FINAL SPOT INDEX {SavedSpotIdx}")
                                    spawn{RestoreCropAtFinalSpot(Crop, TargetSpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch)}
                                else:
                                    Print("DEBUG: SAVED SPOT {SavedSpotIdx} IS OCCUPIED - Finding first empty spot")
                                    MaybeEmptySpot := GetFirstEmptyFinalSpot()
                                    if (EmptySpot := MaybeEmptySpot?):
                                        spawn{RestoreCropAtFinalSpot(Crop, EmptySpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch)}
                                    else:
                                        Print("DEBUG: NO EMPTY FINAL SPOTS - Cannot restore")
                            else:
                                Print("DEBUG: INVALID SPOT AT INDEX {SavedSpotIdx}")
                        else:
                            Print("DEBUG: INVALID SAVED SPOT INDEX {CropState.PlacedSpotIndex} - Finding first empty")
                            MaybeEmptySpot := GetFirstEmptyFinalSpot()
                            if (EmptySpot := MaybeEmptySpot?):
                                spawn{RestoreCropAtFinalSpot(Crop, EmptySpot, CropType, CropSet, LoadingPlayer, CropState.HeldAmount, CropState.LastOnlineEpoch)}
                    else:
                        # ✅ GROWING LOCATION CROPS
                        Print("DEBUG: RESTORING TO GROWING LOCATION")
                        spawn{RestoreCropAtGrowingLocation(Crop, CropType, CropSet)}
    
    GetFirstEmptyFinalSpot() : ?crop_placement_spot =
        for (CropSet : CropSets):
            for (Spot : CropSet.CropPlacementSpots):
                if (not Spot.IsOccupied?):
                    return option{Spot}
        return false
    
    FindSpotIndexInCropSet(Spot : crop_placement_spot, CropSet : TD_CropSet) : int =
        SpotLocation := Spot.Location.Translation
        for (idx -> CheckSpot : CropSet.CropPlacementSpots):
            CheckLocation := CheckSpot.Location.Translation
            if (Distance(SpotLocation, CheckLocation) < 1.0):
                return idx
        return -1

    RestoreCropAtFinalSpot(Crop : TD_Crop, Spot : crop_placement_spot, CropType : TD_CropType, CropSet : TD_CropSet, LoadingPlayer : player, SavedHeldAmount : float, LastOnlineEpoch : float)<suspends> : void =
        Print(">>> RESTORING TO FINAL SPOT")
        
        set Spot.IsOccupied = true
        set Spot.PlacedCrop = option{Crop}
        
        # Calculate offline income
        if (Manager := Crop.FarmManager?):
            CurrentTime := GetSecondsSinceEpoch()
            TimeDifference := CurrentTime - LastOnlineEpoch
            
            var OfflineIncome : float = 0.0
            for (Reward : CropType.IncomePerSecond):
                set OfflineIncome += (Reward.Amount * TimeDifference * Manager.OfflineIncomeMultiplier)
            
            set Spot.HeldAmount = SavedHeldAmount + OfflineIncome
            Print(">>> Offline income calculated: {OfflineIncome} over {TimeDifference} seconds (Total: {Spot.HeldAmount})")
        else:
            set Spot.HeldAmount = SavedHeldAmount
        
        Spot.PlacementButton.Disable()
        
        set Crop.PlacedInFinalSpot = option{Spot}
        set Crop.PlacedSpotIndex = FindSpotIndexInCropSet(Spot, CropSet)
        
        set Crop.PlacingAgent = false
        
        if (PlacementDevs := Crop.PlacementDevices?):
            PlacementDevs.TriggerToPlace.Enable()
            PlacementDevs.ButtonToPlace.Enable()
            PlacementDevs.ButtonToPlace.SetInteractionText(Crop.StringToMessage("Plant Your Seed"))
        
        Crop.CollectDevices.TriggerToCollect.Disable()
        Crop.CollectDevices.ButtonToCollect.Disable()
        Crop.CancelEvent.Signal()
        Crop.HideCriticalForPlacer()
        
        FixedSpotTransform := FixTransform1(Spot.Location)
        
        if (Manager := Crop.FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
            # Spawn crop prop
            IdleResult := SpawnProp(CropType.GrowingPropAsset, FixedSpotTransform.Translation, FixedSpotTransform.Rotation)
            if (IdleProp := IdleResult(0)?):
                set Crop.CurrentCropProp = option{IdleProp}
                IdleProp.Show()
            
            set Crop.CurrentReadyProp = false
            
            # Spawn static display prop
            DisplayPos := FixedSpotTransform.Translation + FinalDisplaySettings.DisplayOffset
            DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
            DisplayResult := SpawnProp(FinalDisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
            
            if (DispProp := DisplayResult(0)?):
                set Crop.CurrentFinalSpotDisplayProp = option{DispProp}
                FinalDispTransform := transform{
                    Translation := DisplayPos,
                    Rotation := DisplayRot,
                    Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                }
                if (DispProp.TeleportTo[FinalDispTransform]) {}
                DispProp.Show()
                Crop.UpdateFinalSpotStaticInfo(DispProp)
                Print(">>> Display prop materials SET")
            
            # ✅ Setup income display on pre-placed prop with saved amount
            if (Spot.FinalSpotIncomeDisplayProp.IsValid[]):
                Print(">>> Setting up pre-placed income display prop with amount: {Spot.HeldAmount}")
                
                # Show the current held amount (saved + offline income)
                if (HeldInt := Int[Spot.HeldAmount]):
                    AssignParameters2(Crop.IncomeMaterialInstance01, "${HeldInt}", FinalDisplaySettings.TextSettings, 1)
                else:
                    AssignParameters2(Crop.IncomeMaterialInstance01, "$0", FinalDisplaySettings.TextSettings, 1)
                
                AssignParameters2(Crop.IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                AssignParameters2(Crop.IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
    
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance01, ?Index := 2)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance02, ?Index := 0)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(Crop.IncomeMaterialInstance03, ?Index := 4)
                
                MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                Spot.FinalSpotIncomeDisplayProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
    
                Spot.FinalSpotIncomeDisplayProp.Show()
                Print(">>> Income display prop shown with offline earnings")
    
            # ✅ ENABLE COLLECT BUTTON
            Spot.CollectButton.SetInteractionText(StringToMessage("Pick Up - Can Sell For ${CropType.SellPrice}"))
            Spot.CollectButton.Enable()
    
            # Start generating income (will continue from offline amount)
            if (LoadingPlayer.IsActive[]):
                if (Agent := agent[LoadingPlayer]):
                    set Crop.PlacingAgent = option{Agent}
                    set Crop.PlacingPlayer = option{LoadingPlayer}
                    Print(">>> Starting income generation - Starting with offline income: {Spot.HeldAmount}")
                    spawn{Crop.GenerateIncomeAtFinalSpot(Agent)}
                    spawn{Crop.RefreshIncomeDisplay()}
    
    RestoreCropAtGrowingLocation(Crop : TD_Crop, CropType : TD_CropType, CropSet : TD_CropSet)<suspends> : void =
        Print(">>> RESTORING TO GROWING LOCATION")
        
        set Crop.IsPlaced = true
        set Crop.IsGrown = false
        set Crop.TheCropType = option{CropType}
        set Crop.CurrentWaterAmount = 100.0
        set Crop.LastWateredTime = GetSecondsSinceEpoch()
        set Crop.GrowthStartTime = GetSecondsSinceEpoch()
        
        FixedTransform := FixTransform1(Crop.Location)
        
        GrowResult := SpawnProp(CropType.GrowingPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
        if (GrowProp := GrowResult(0)?):
            set Crop.CurrentCropProp = option{GrowProp}
            GrowProp.Show()
            Print(">>> Growing prop spawned")
        
        set Crop.CurrentReadyProp = false
        
        Crop.CollectDevices.TriggerToCollect.Disable()
        Crop.CollectDevices.ButtonToCollect.Disable()
        
        if (PlacementDevs := Crop.PlacementDevices?):
            PlacementDevs.TriggerToPlace.Disable()
            PlacementDevs.ButtonToPlace.Disable()
        
        if (Manager := Crop.FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            if (DisplaySettings.ShowCropInfo?):
                DisplayPos := FixedTransform.Translation + DisplaySettings.DisplayOffset
                DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                DisplayResult := SpawnProp(DisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                
                if (DispProp := DisplayResult(0)?):
                    set Crop.CurrentDisplayProp = option{DispProp}
                    FinalDispTransform := transform{
                        Translation := DisplayPos,
                        Rotation := DisplayRot,
                        Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}
                    }
                    if (DispProp.TeleportTo[FinalDispTransform]) {}
                    DispProp.Show()
                    
                    # ✅ FIRST LOOP - SET ALL TEXT
                    for (InfoLine : DisplaySettings.InfoLines):
                        var LineText : string = ""
                        
                        if (InfoLine.Show = crop_info_type.CropName):
                            set LineText = CropType.CropName
                        else if (InfoLine.Show = crop_info_type.GrowthProgress):
                            set LineText = "Restoring..."
                        else if (InfoLine.Show = crop_info_type.WaterStatus):
                            set LineText = "100%"
                        else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                            if (CropType.IncomePerSecond.Length > 0):
                                if (FirstReward := CropType.IncomePerSecond[0]):
                                    set LineText = "{FirstReward.Amount}/s"
                        
                        FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
                        
                        if (InfoLine.Line = 1):
                            AssignParameters(Crop.MaterialInstance01, FinalText, DisplaySettings.TextSettings, 1)
                        else if (InfoLine.Line = 2):
                            AssignParameters(Crop.MaterialInstance02, FinalText, DisplaySettings.TextSettings, 2)
                        else if (InfoLine.Line = 3):
                            AssignParameters(Crop.MaterialInstance03, FinalText, DisplaySettings.TextSettings, 3)
                    
                    # ✅ SECOND LOOP - ONLY OVERRIDE THE CROP NAME LINE
                    for (InfoLine : DisplaySettings.InfoLines):
                        if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                            if (InfoLine.Line = 1):
                                set Crop.MaterialInstance01.Override_With_Name_Array = CropType.NameArrayIndex * 1.0
                            else if (InfoLine.Line = 2):
                                set Crop.MaterialInstance02.Override_With_Name_Array = 1.0
                                set Crop.MaterialInstance02.Name_Index = CropType.NameArrayIndex * 1.0
                            else if (InfoLine.Line = 3):
                                set Crop.MaterialInstance03.Override_With_Name_Array = CropType.NameArrayIndex * 1.0
                    
                    MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
                    DispProp.SetMaterial(Crop.MaterialInstance01, ?Index := 2)
                    DispProp.SetMaterial(Crop.MaterialInstance02, ?Index := 0)
                    DispProp.SetMaterial(Crop.MaterialInstance03, ?Index := 4)
                    DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                    DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                    
                    Print(">>> Display prop set up with materials")
        
        spawn{Crop.HandleGrowAnimation()}
        spawn{Crop.HandleCropTimer()}
        spawn{Crop.UpdateDisplayInfo()}
        spawn{Crop.FollowCropWithDisplay()}
        
        Print(">>> Crop fully restored at growing location")
                            

    GetCropByIndex(Idx : int)<decides><transacts> : []TD_Crop =
        for:
            CS : CropSets
            C : CS.Crops
            C.CropIdx = Idx
        do:
            C
 
    AddPlayerToFarm(MAgent : ?agent) : void =
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (not FarmAddedPlayers.Find[Player]):
                set FarmAddedPlayers += array{Player}
    
    ResetAllCrops(MAgent : ?agent) : void =
        for (CS : CropSets):
            spawn{CS.ResetCrops()}
        set FarmAddedPlayers = array{}

        HideAllIncomeDisplays()
        
        # ✅ CLEAR PERSISTENCE FOR ALL PLAYERS
        for (Player : GetPlayspace().GetPlayers()):
            if (PersistMgr := PersistenceManager?):
                PersistMgr.ClearAllCropStates(Player)
 
# ====================================================================================================
# CROP CLASS
# ====================================================================================================
 
TT_FM_Crop_CollectDevices<localizes>:message = "Controls how crops are able to be collected."
TT_FM_Crop_CropProp<localizes>:message = "The actual prop of the crop that will grow."
TT_FM_Crop_CropReadyProp<localizes>:message = "A prop that will appear when the crop is ready to be collected."
TT_FM_Crop_PlacementDevices<localizes>:message = "If enabled, the crop must be placed before it grows. Introduces different options for how a crop is placed."
TT_FM_Crop_OverrideCropType<localizes>:message = "If set, this crop will use the crop type with this name instead of the one assigned by the crop set."
 
TD_Crop := class<concrete>:
    var CropIdx : int = 0
    var FarmManager : ?TD_Farm_Manager = false
    var TheCropType : ?TD_CropType = false
    var TheCropTypeIndex : int = -1  # ✅ ADD THIS - track which type
    var PlacedSpotIndex : int = -1  # ✅ ADD THIS - track which spot
    var FinalSpotCropTypeIndex : int = -1  # ✅ ADDED - tracks type at final spot
    var IsGrown : logic = false
    var IsPlaced : logic = false
    var GrowthStartTime : float = 0.0
    var LastWateredTime : float = 0.0
    var IsDead : logic = false
    var MyCropSet : ?TD_CropSet = false
    var CurrentCropProp : ?creative_prop = false
    var CurrentReadyProp : ?creative_prop = false
    var CurrentDisplayProp : ?creative_prop = false
    var FinalSpotMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var FinalSpotMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var FinalSpotMaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var CurrentFinalSpotDisplayProp : ?creative_prop = false
    var PlacedInFinalSpot : ?crop_placement_spot = false
    var CurrentCriticalProp : ?creative_prop = false  # ✅ NEW - for critical prop
    var PlacingAgent : ?agent = false
    var CurrentWaterAmount : float = 0.0  # ✅ ADD THIS
    var PlacingPlayer : ?player = false
    

    
    
    # ✅ ONLY ONE MATERIAL FOR INCOME TEXT UPDATES
    var IncomeMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    var IncomeMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    var IncomeMaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2 = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters2{}
    
    CropPlacedEvent : event() = event(){}
    CancelEvent : event() = event(){}
    
    MaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    MaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    MaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}

    @editable OverrideWithName : logic = false
    
    @editable
    Location : transform = transform{}

    @editable
    WateringButton : button_device = button_device{}
    
    @editable
    CollectDevices : TD_CollectDevice = TD_CollectDevice{}
    
    @editable
    PlacementDevices : ?TD_PlacementDevice = false
    
    StringToMessage<localizes>(InString : string) : message = "{InString}"

    var CurrentFinalSpotIncomeProp : ?creative_prop = false  # ✅ NEW - separate income display

    # Add these methods to TD_Crop
    ShowCriticalForPlacer() : void =
        if (CropSet := MyCropSet?):
            if (P := PlacingPlayer?):
                CropSet.CriticalHUD.Show(P)
                CropSet.CriticalTimer.Start()

    HideCriticalForPlacer() : void =
        if (CropSet := MyCropSet?):
            if (P := PlacingPlayer?):
                CropSet.CriticalHUD.Hide(P)
                CropSet.CriticalTimer.Reset()

    OnWateringButtonPressed(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        if (CropSet := MyCropSet?):
            CropSet.OnWateringButtonPressed(Agent, Self)  # ✅ PASS THE CROP (Self)

    SetInitialIncomeDisplay()<suspends> : void =
        if (Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, Spot := PlacedInFinalSpot?):
            var LineText : string = "0"
            if (CropType := TheCropType?):
                if (CropType.IncomePerSecond.Length > 0):
                    if (FirstReward := CropType.IncomePerSecond[0]):
                        set LineText = "0"
            
            # ✅ SET INITIAL TEXT IMMEDIATELY
            AssignParameters2(IncomeMaterialInstance01, LineText, FinalDisplaySettings.TextSettings, 1)
            Spot.FinalSpotIncomeDisplayProp.SetMaterial(IncomeMaterialInstance01, ?Index := 2)

    UpdateFinalSpotStaticInfo(DispProp : creative_prop) : void =
        if (CropType := TheCropType?, Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?):
            for (InfoLine : FinalDisplaySettings.InfoLines):
                var LineText : string = ""
                
                if (InfoLine.Show = crop_info_type.CropName):
                    set LineText = CropType.CropName
                else if (InfoLine.Show = crop_info_type.CropType):
                    set LineText = CropType.SeedRarity
                else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstReward := CropType.IncomePerSecond[0]):
                            set LineText = "{FirstReward.Amount}/s"
                
                FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
                if (InfoLine.Line = 1):
                    AssignParameters(FinalSpotMaterialInstance01, FinalText, FinalDisplaySettings.TextSettings, 1)
                    # ✅ ONLY override if THIS line is showing the crop name
                    if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                        set FinalSpotMaterialInstance01.Override_With_Name_Array = CropType.NameArrayIndex * 1.0
                else if (InfoLine.Line = 2):
                    AssignParameters(FinalSpotMaterialInstance02, FinalText, FinalDisplaySettings.TextSettings, 2)
                    # ✅ ONLY override if THIS line is showing the crop name
                    if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                        set FinalSpotMaterialInstance02.Override_With_Name_Array = CropType.NameArrayIndex * 1.0
                else if (InfoLine.Line = 3):
                    AssignParameters(FinalSpotMaterialInstance03, FinalText, FinalDisplaySettings.TextSettings, 3)
                    # ✅ ONLY override if THIS line is showing the crop name
                    if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                        set FinalSpotMaterialInstance03.Override_With_Name_Array = CropType.NameArrayIndex * 1.0
            
            MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
            DispProp.SetMaterial(FinalSpotMaterialInstance01, ?Index := 2)
            DispProp.SetMaterial(FinalSpotMaterialInstance02, ?Index := 0)
            DispProp.SetMaterial(FinalSpotMaterialInstance03, ?Index := 4)
            DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
            DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)

    FollowCropWithReadyProp()<suspends> : void =
        ReadyRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
        loop:
            if (RP := CurrentReadyProp?):
                if (not RP.IsValid[]):
                    break
                if (CP := CurrentCropProp?):
                    if (not CP.IsValid[]):
                        break
                    RP.MoveTo(CP.GetTransform().Translation + vector3{Z := 300.0}, ReadyRot, 0.1)
                else:
                    break
            else:
                break
            Sleep(0.1)

    FollowCropWithCriticalProp()<suspends> : void =
        CriticalRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
        loop:
            if (CP := CurrentCriticalProp?):
                if (not CP.IsValid[]):
                    break
                if (CropProp := CurrentCropProp?):
                    if (not CropProp.IsValid[]):
                        break
                    CP.MoveTo(CropProp.GetTransform().Translation + vector3{Z := 375.0}, CriticalRot, 0.1)
                else:
                    break
            else:
                break
            Sleep(0.1)
    
    # In RefreshIncomeDisplay() - REWRITE to start immediately
    

    RefreshIncomeDisplayDelayed()<suspends> : void =
        Sleep(0.1)
        spawn{RefreshIncomeDisplay()}

    RefreshIncomeDisplay()<suspends> : void =
        if (Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, Spot := PlacedInFinalSpot?):
            DispProp := Spot.FinalSpotIncomeDisplayProp
            
            if (not DispProp.IsValid[]):
                return
            
            loop:
                # ✅ ADD THIS CHECK - EXIT WHEN CROP IS COLLECTED
                if (not PlacedInFinalSpot?):
                    break
                
                if (not DispProp.IsValid[]):
                    break
                
                var LineText : string = "0"  # ← Default to "0"
                if (CropType := TheCropType?):
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstReward := CropType.IncomePerSecond[0]):
                                if (HeldInt := Int[Spot.HeldAmount]):
                                    set LineText = "{HeldInt}"
                                else:
                                    set LineText = "0"
                
                AssignParameters2(IncomeMaterialInstance01, "${LineText}", FinalDisplaySettings.TextSettings, 1)
                AssignParameters2(IncomeMaterialInstance02, "Collect", FinalDisplaySettings.TextSettings, 2)
                AssignParameters2(IncomeMaterialInstance03, "", FinalDisplaySettings.TextSettings, 3)
        
                DispProp.SetMaterial(IncomeMaterialInstance01, ?Index := 2)
                DispProp.SetMaterial(IncomeMaterialInstance02, ?Index := 0)
                DispProp.SetMaterial(IncomeMaterialInstance03, ?Index := 4)
                
                Sleep(0.1)
        
                                

    GenerateIncomeAtFinalSpot(Agent:agent)<suspends>:void =
        if (CropType := TheCropType?, Manager := FarmManager?, Spot := PlacedInFinalSpot?):
            spawn{RefreshIncomeDisplay()}  # ✅ MOVE HERE - only spawn once
            
            loop:
                Sleep(1.0)
                
                for (Reward : CropType.IncomePerSecond):
                    set Spot.HeldAmount += (Reward.Amount * 1.0)

    UpdateFinalSpotDisplayInfo()<suspends>:void =
        if (DispProp := CurrentFinalSpotDisplayProp?, CropType := TheCropType?, Manager := FarmManager?, FinalDisplaySettings := Manager.FinalSpotDisplaySettings?, Spot := PlacedInFinalSpot?):
            if (not DispProp.IsValid[]):
                return
            
            for (InfoLine : FinalDisplaySettings.InfoLines):
                var LineText : string = ""
                
                if (InfoLine.Show = crop_info_type.CropName):
                    set LineText = CropType.CropName
                else if (InfoLine.Show = crop_info_type.CropType):
                    set LineText = CropType.CropName
                else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                    if (CropType.IncomePerSecond.Length > 0):
                        if (FirstReward := CropType.IncomePerSecond[0]):
                            set LineText = "{FirstReward.Amount}/s"
                
                FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
                
                if (InfoLine.Line = 1):
                    AssignParameters(FinalSpotMaterialInstance01, FinalText, FinalDisplaySettings.TextSettings, 1)
                else if (InfoLine.Line = 2):
                    AssignParameters(FinalSpotMaterialInstance02, FinalText, FinalDisplaySettings.TextSettings, 2)
                    if (OverrideWithName?):
                        set FinalSpotMaterialInstance02.Override_With_Name_Array = 1.0
                else if (InfoLine.Line = 3):
                    AssignParameters(FinalSpotMaterialInstance03, FinalText, FinalDisplaySettings.TextSettings, 3)
                

    # ✅ NEW - Watering function
    WaterCrop(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        if (not IsDead?):
            if (CropSet := MyCropSet?):
                set CurrentWaterAmount += 10.0
                if (CurrentWaterAmount > 100.0):
                    set CurrentWaterAmount = 100.0
    
                HideCriticalForPlacer()
    
                if (IsGrown?):
                    CollectDevices.TriggerToCollect.Enable()
                    CollectDevices.ButtonToCollect.Enable()
                    CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage("Collect Crop"))
    
                if (CritProp := CurrentCriticalProp?):
                    if (CritProp.IsValid[]):
                        CritProp.Hide()
                        CritProp.Dispose()
                    set CurrentCriticalProp = false

    InitializeCrop() : void =
        CollectDevices.TriggerToCollect.TriggeredEvent.Subscribe(CollectCrop)
        CollectDevices.ButtonToCollect.InteractedWithEvent.Subscribe(CollectCropButton)
        CollectDevices.TriggerToCollect.Disable()
        CollectDevices.ButtonToCollect.Disable()
        
        if (PlacementDevs := PlacementDevices?):
            PlacementDevs.TriggerToPlace.Disable()
            PlacementDevs.ButtonToPlace.Disable()
            PlacementDevs.TriggerToPlace.TriggeredEvent.Subscribe(PlaceCropTrigger)
            PlacementDevs.ButtonToPlace.InteractedWithEvent.Subscribe(PlaceCrop)

                # ✅ SUBSCRIBE TO WATER FILL AND WATERING BUTTONS
        if (CropSet := MyCropSet?):
            if (CropSet.RequiresWatering?):
                WateringButton.InteractedWithEvent.Subscribe(OnWateringButtonPressed)
                WateringButton.Disable()
                WateringButton.SetInteractionText(StringToMessage("Water Crop"))
 
    PlaceCropTrigger(MAgent : ?agent) : void = 
        if (Agent := MAgent?):
            PlaceCrop(Agent)

    PlaceCrop(Agent : agent) : void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            if:
                not IsGrown?
                not IsPlaced?
                Manager := FarmManager?
                EconManager := Manager.EconomyManager?
                CropSet := MyCropSet?
            then:
                if (not PlacedInFinalSpot?):  # ← Only do this if NOT at final spot
                    CancelEvent.Signal()
                    set CurrentWaterAmount = 0.0
                    set IsGrown = false
                    set IsPlaced = false
                    set TheCropType = false


                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
                
                # Check if player is authorized AND matches crop's class requirement
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # Check class index match
                if (IsAuthorized?):
                    if (CropSet.RequiredClassIndex >= 0):
                        if (PlayerClass := Manager.PlayerClassIndex[Player]):
                            if (PlayerClass <> CropSet.RequiredClassIndex):
                                set IsAuthorized = false
                
                if (IsAuthorized?):
                    # ✅ SHOW SEED SELECTION UI INSTEAD OF AUTO-PLANT
                    spawn{Manager.ShowSeedSelectionUI(Agent, CropSet, Self)}
 
    AutoSelectAndPlantCrop(Agent : agent, EconManager : economy_manager, CropSet : TD_CropSet)<suspends> : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            if (Manager:= FarmManager?):
                var SelectedCropType : ?TD_CropType = false
                
                # ✅ PRIORITY 1: Check for specific seeds first
                for (CropType : CropSet.SharedCropPool):
                    if (CropType.IsSpecificSeed?):
                        SeedName := "{CropType.CropName} Seed"
                        SeedCount := EconManager.GetCurrencyAmount(P, SeedName)
                        if (SeedCount > 0):
                            set SelectedCropType = option{CropType}
                            # Deduct seed
                            EconManager.AddCurrency(P, SeedName, -1)
                
                # ✅ PRIORITY 2: If no specific seed, try rarity seeds
                if (not SelectedCropType?):
                    var AvailableRarities : []string = array{}
                    
                    # Collect all rarity seeds player has
                    for (CropType : CropSet.SharedCropPool):
                        if (not CropType.IsSpecificSeed?):
                            SeedName := "{CropType.SeedRarity} Seed"
                            SeedCount := EconManager.GetCurrencyAmount(P, SeedName)
                            if (SeedCount > 0):
                                if (not AvailableRarities.Find[CropType.SeedRarity]):
                                    set AvailableRarities += array{CropType.SeedRarity}
                    
                    if (AvailableRarities.Length > 0):
                        RandomRarityIdx := GetRandomInt(0, AvailableRarities.Length - 1)
                        if (ChosenRarity := AvailableRarities[RandomRarityIdx]):
                            # Build pool of crops with this rarity
                            var RarityCrops : []TD_CropType = array{}
                            for (CropType : CropSet.SharedCropPool):
                                if (CropType.SeedRarity = ChosenRarity, not CropType.IsSpecificSeed?):
                                    set RarityCrops += array{CropType}
                            
                            # Pick random crop from rarity pool
                            if (RarityCrops.Length > 0):
                                RandomCropIdx := GetRandomInt(0, RarityCrops.Length - 1)
                                set SelectedCropType = option{RarityCrops[RandomCropIdx]}
                                
                                # Deduct seed
                                SeedName := "{ChosenRarity} Seed"
                                EconManager.AddCurrency(P, SeedName, -1)
                
                # ✅ Plant the selected crop, or show error if none found
                if (SelectedType := SelectedCropType?):
                    Sleep(0.1)
                    spawn{PlantSelectedCrop(Agent, SelectedType)}
                else:
                    Print("No seeds available to plant!")

    PlantSelectedCrop(Agent : agent, SelectedCropType : TD_CropType)<suspends> : void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):
                return
        if:
            Manager := FarmManager?
            Player := player[Agent]
            EconManager := Manager.EconomyManager?
            PlacementSettings := SelectedCropType.RequirePlacement?
            PlacementDevs := PlacementDevices?
            CropSet := MyCropSet?
        then:
            # Check if player can afford placement cost
            var CanAfford : logic = true
            if (PlacementSettings.PlacementCost.Length > 0):
                for (Cost : PlacementSettings.PlacementCost):
                    Amount := EconManager.GetCurrencyAmount(Player, Cost.CurrencyName)
                    if (Amount < Cost.Amount):
                        set CanAfford = false
            
            if (CanAfford?):
                # Spend currency
                for (Cost : PlacementSettings.PlacementCost):
                    EconManager.AddCurrency(Player, Cost.CurrencyName, -Cost.Amount)
                
                # ✅ SET THE CROP TYPE AND INDEX
                set TheCropType = option{SelectedCropType}
                set PlacingAgent = option{Agent}

                if (P := player[Agent]):
                    if (P.IsActive[]):
                        set PlacingPlayer = option{P}
                
                # Find and store the type index
                for (TypeIdx -> CT : CropSet.SharedCropPool):
                    if (CT.CropName = SelectedCropType.CropName):
                        set TheCropTypeIndex = TypeIdx
                
                PlacementSettings.CropPlacedTrigger.Trigger(Agent)
                PlacementDevs.TriggerToPlace.Disable()
                PlacementDevs.ButtonToPlace.Disable()
                
                if (NewText := PlacementSettings.SetButtonCollectText?):
                    CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage(NewText))
                
                set IsPlaced = true
                # ✅ PLAY PLANT AUDIO AND AWARD ACCOLADE
                if (CropType := TheCropType?):
                    CropType.PlantAudioPlayer.Play(Agent)
                    CropType.PlantAccolade.Award(Agent)
                CropPlacedEvent.Signal()

                    # ✅ SAVE IMMEDIATELY WHEN PLANTED
                if (Manager.SaveCropsOnCollection?):
                    spawn{Manager.SavePlayerFarmStateDelayed(Player)}
                
                # ✅ SPAWN THE CROP PROP
                spawn{SpawnCropProp()}
 
    SpawnCropProp()<suspends> : void =
        if (CropType := TheCropType?, Manager := FarmManager?):
            FixedTransform := FixTransform1(Location)
            
            SmallTransform := transform{
                Translation := FixedTransform.Translation,
                Rotation := FixedTransform.Rotation,
                Scale := vector3{X := 0.01, Y := 0.01, Z := 0.01}
            }
            
            GrowResult := SpawnProp(CropType.GrowingPropAsset, SmallTransform.Translation, SmallTransform.Rotation)
            if (GrowProp := GrowResult(0)?):
                set CurrentCropProp = option{GrowProp}
                if (GrowProp.TeleportTo[SmallTransform]) {}
                Sleep(0.05)
                GrowProp.Show()
    
                set CurrentWaterAmount = 100.0
                set IsDead = false
    
                if (CropSet := MyCropSet?):
                    if (CropSet.RequiresWatering?):
                        WateringButton.Enable()
                        WateringButton.SetInteractionText(StringToMessage("Water Crop"))
                    
                if (DisplaySettings := Manager.CropDisplaySettings?):
                    if (DisplaySettings.ShowCropInfo?):
                        DisplayPos := FixedTransform.Translation + DisplaySettings.DisplayOffset
                        DisplayRot := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
                        DisplayResult := SpawnProp(DisplaySettings.DisplayPropAsset, DisplayPos, DisplayRot)
                        if (DispProp := DisplayResult(0)?):
                            set CurrentDisplayProp = option{DispProp}
                            DispProp.Hide()
                            if (DispProp.TeleportTo[transform{Translation := DisplayPos, Rotation := DisplayRot, Scale := vector3{X := 2.0, Y := 2.0, Z := 2.0}}]) {}
                            
                            # ✅ FIND WHICH LINE SHOWS CROP NAME AND ONLY UPDATE THAT ONE
                            for (InfoLine : DisplaySettings.InfoLines):
                                var LineText : string = ""
                                
                                if (InfoLine.Show = crop_info_type.CropName):
                                    set LineText = CropType.CropName
                                else if (InfoLine.Show = crop_info_type.GrowthProgress):
                                    set LineText = "Growing..."
                                else if (InfoLine.Show = crop_info_type.WaterStatus):
                                    set LineText = "100%"
                                else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                                    if (CropType.IncomePerSecond.Length > 0):
                                        if (FirstReward := CropType.IncomePerSecond[0]):
                                            set LineText = "{FirstReward.Amount}/s"
                                
                                FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
                                
                                if (InfoLine.Line = 1):
                                    AssignParameters(MaterialInstance01, FinalText, DisplaySettings.TextSettings, 1)
                                else if (InfoLine.Line = 2):
                                    AssignParameters(MaterialInstance02, FinalText, DisplaySettings.TextSettings, 2)
                                else if (InfoLine.Line = 3):
                                    AssignParameters(MaterialInstance03, FinalText, DisplaySettings.TextSettings, 3)
                            
                            # ✅ NOW FIND THE CROP NAME LINE AND OVERRIDE ONLY THAT MATERIAL
                            for (InfoLine : DisplaySettings.InfoLines):
                                if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                                    if (InfoLine.Line = 1):
                                        set MaterialInstance01.Override_With_Name_Array = 1.0
                                        set MaterialInstance01.Name_Index = CropType.NameArrayIndex * 1.0
                                    else if (InfoLine.Line = 2):
                                        set MaterialInstance02.Override_With_Name_Array = 1.0
                                        set MaterialInstance02.Name_Index = CropType.NameArrayIndex * 1.0
                                    else if (InfoLine.Line = 3):
                                        set MaterialInstance03.Override_With_Name_Array = 1.0
                                        set MaterialInstance03.Name_Index = CropType.NameArrayIndex * 1.0
    
                            MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    
                            DispProp.SetMaterial(MaterialInstance01, ?Index := 2)
                            DispProp.SetMaterial(MaterialInstance02, ?Index := 0)
                            DispProp.SetMaterial(MaterialInstance03, ?Index := 4)
                            DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 1)
                            DispProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
    
                            DispProp.Show()
                            set LastWateredTime = GetSecondsSinceEpoch()
                            spawn{UpdateDisplayInfo()}
                            spawn{FollowCropWithDisplay()}
                
                spawn{HandleGrowAnimation()}
                spawn{HandleCropTimer()}
 
    EnableCrop()<suspends> : void =
        if (PlacementDevs := PlacementDevices?):
            Sleep(0.1)
            PlacementDevs.TriggerToPlace.Enable()
            PlacementDevs.ButtonToPlace.Enable()
            
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    CropPlacedEvent.Await()
 
    HandleCropTimer()<suspends> : void =
        set GrowthStartTime = GetSecondsSinceEpoch()
        set LastWateredTime = GetSecondsSinceEpoch()
        
        if (CropSet := MyCropSet?, CropType := TheCropType?):
            # ✅ CHECK FOR OVERRIDES FIRST
            GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.GrowTime)
            
            TimeUntilDeathSec := if (Override := CropType.OverrideTimeUntilDeath?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.TimeUntilDeath)
            
            CriticalTimeSec := if (Override := CropType.OverrideCriticalTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.CriticalTime)
            
            # ✅ START WATERING LOOP IMMEDIATELY (in parallel)
            if (CropSet.RequiresWatering?):
                spawn{WateringLoop(CropSet, CropType, TimeUntilDeathSec, CriticalTimeSec)}
            
            # ✅ GROW TIMER (runs in parallel with watering)
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    Sleep(GrowTimeSeconds)
            
            # ✅ CROP GREW
            if (not IsDead?):
                FixedTransform := FixTransform1(Location)
                ReadyPos := FixedTransform.Translation + vector3{Z := 150.0}
                ReadyResult := SpawnProp(CropType.ReadyPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
                if (ReadyProp := ReadyResult(0)?):
                    set CurrentReadyProp = option{ReadyProp}
                    ReadyProp.Show()
                    spawn{FollowCropWithReadyProp()}
                set IsGrown = true
    
    
    WateringLoop(CropSet:TD_CropSet, CropType:TD_CropType, TimeUntilDeathSec:float, CriticalTimeSec:float)<suspends>:void =
        loop:
            if (PlacedInFinalSpot?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                break
    
            if (IsDead?):
                HideCriticalForPlacer()
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false
                break
    
            DrainPerSecond := 100.0 / TimeUntilDeathSec
            set CurrentWaterAmount -= DrainPerSecond
            if (CurrentWaterAmount < 0.0):
                set CurrentWaterAmount = 0.0
    
            TimeRemaining := (CurrentWaterAmount / 100.0) * TimeUntilDeathSec
    
            if (CurrentWaterAmount <= 0.0):
                # DEATH: mark dead and fully clean up critical UI/prop
                set IsDead = true
                HideCriticalForPlacer()

                # dispose growing/ready/display
                if (CP := CurrentCropProp?):
                    CP.Hide()
                    CP.Dispose()
                if (RP := CurrentReadyProp?):
                    RP.Hide()
                    RP.Dispose()
                if (DP := CurrentDisplayProp?):
                    DP.Dispose()

                set CurrentCropProp = false
                set CurrentReadyProp = false
                set CurrentDisplayProp = false

                # ensure CRITICAL PROP IS REMOVED ON DEATH
                if (Crit := CurrentCriticalProp?):
                    if (Crit.IsValid[]):
                        Crit.Hide()
                        Crit.Dispose()
                set CurrentCriticalProp = false

                # reset interactions so plot can be replanted
                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
                set IsPlaced = false
                set TheCropType = false
                WateringButton.Disable()

                if (PlacementDevs := PlacementDevices?):
                    PlacementDevs.TriggerToPlace.Enable()
                    PlacementDevs.ButtonToPlace.Enable()
                    PlacementDevs.ButtonToPlace.SetInteractionText(StringToMessage("Plant Your Seed"))

                spawn{EnableCrop()}
                break
    
            else if (TimeRemaining <= CriticalTimeSec):
                # CRITICAL STATE
                ShowCriticalForPlacer()
    
                if (not PlacedInFinalSpot?):
                    WateringButton.Enable()
                    WateringButton.SetInteractionText(StringToMessage("WATER NOW! Critical!"))
                CollectDevices.TriggerToCollect.Disable()
                CollectDevices.ButtonToCollect.Disable()
    
                if (not CurrentCriticalProp?):
                    FixedCriticalTransform := FixTransform1(Location)
                    CriticalResult := SpawnProp(CropType.CriticalPropAsset, FixedCriticalTransform.Translation, FixedCriticalTransform.Rotation)
                    if (CriticalProp := CriticalResult(0)?):
                        set CurrentCriticalProp = option{CriticalProp}
                        CriticalProp.Show()
                        spawn{FollowCropWithCriticalProp()}
    
            else:
                # SAFE STATE
                HideCriticalForPlacer()
    
                if (CurrentCriticalProp?):
                    if (CritProp := CurrentCriticalProp?):
                        CritProp.Hide()
                        CritProp.Dispose()
                    set CurrentCriticalProp = false
    
                if (IsGrown?):
                    var IsBeingCarried : logic = false
                    if (Manager := FarmManager?):
                        for (Carried : Manager.CarriedCrops):
                            if (Carried.CropProp.CropIdx = Self.CropIdx):
                                set IsBeingCarried = true
    
                    if (not IsBeingCarried?):
                        CollectDevices.TriggerToCollect.Enable()
                        CollectDevices.ButtonToCollect.Enable()
                        CollectDevices.ButtonToCollect.SetInteractionText(StringToMessage("Collect Crop"))
    
                    WateringButton.Disable()
                else:
                    WateringButton.Enable()
                    WateringButton.SetInteractionText(StringToMessage("Water Crop"))
                    CollectDevices.TriggerToCollect.Disable()
                    CollectDevices.ButtonToCollect.Disable()
    
            Sleep(1.0)
 
    HandleGrowAnimation()<suspends> : void =
        if (CropSet := MyCropSet?, CropType := TheCropType?):
            GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                DurationToSeconds(Override)
            else:
                DurationToSeconds(CropSet.GrowTime)
            
            race:
                block:
                    CancelEvent.Await()
                    return
                block:
                    if (SmoothAnim := CropType.AnimationType.SmoothAnimation?):
                        FixedTransform := FixTransform1(Location)
                        MinTransform := AddTransforms(FixedTransform, SmoothAnim.CropMinPosition)
                        GrownTransform := AddTransforms(FixedTransform, SmoothAnim.CropMaxPosition)
                        
                        if (CP := CurrentCropProp?):
                            if (CP.TeleportTo[MinTransform]) {}
                            CP.ACMoveTo(GrownTransform.Translation, GrownTransform.Rotation, GrownTransform.Scale, GrowTimeSeconds, CustomInterpTypes.InterpLinear)
                    else if (StepAnim := CropType.AnimationType.StepAnimation?):
                        FixedTransform := FixTransform1(Location)
                        TimeForEachStep := GrowTimeSeconds / ((StepAnim.CropSteps.Length - 1) * 1.0)
                        
                        if (CP := CurrentCropProp?):
                            for (idx -> Step : StepAnim.CropSteps):
                                if (idx = 0):
                                    MinTransform := AddTransforms(FixedTransform, Step)
                                    if (CP.TeleportTo[MinTransform]) {}
                                else:
                                    Sleep(TimeForEachStep)
                                    NewTransform := AddTransforms(FixedTransform, Step)
                                    if (StepAnim.AnimateBetweenSteps?):
                                        spawn{CP.ACMoveTo(NewTransform.Translation, NewTransform.Rotation, NewTransform.Scale, 0.2, CustomInterpTypes.InterpLinear)}
                                    else:
                                        if (CP.TeleportTo[NewTransform]) {}

    UpdateDisplayInfo()<suspends> : void =
        loop:
            if (not CurrentDisplayProp?):
                break
            
            if (DispProp := CurrentDisplayProp?, CropType := TheCropType?, Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
                for (InfoLine : DisplaySettings.InfoLines):
                    var LineText : string = ""
                    
                    if (InfoLine.Show = crop_info_type.CropName):
                        set LineText = CropType.CropName
                    
                    else if (InfoLine.Show = crop_info_type.GrowthProgress):
                        set LineText = if (IsGrown?) then "Ready!" else "Growing..."
                    
                    else if (InfoLine.Show = crop_info_type.TimeRemaining):
                        if (CropSet := MyCropSet?):
                            GrowTimeSeconds := if (Override := CropType.OverrideGrowTime?):
                                DurationToSeconds(Override)
                            else:
                                DurationToSeconds(CropSet.GrowTime)
                            TimeRemaining := GrowTimeSeconds - (GetSecondsSinceEpoch() - GrowthStartTime)
                            if (TimeRemainingInt := Int[Clamp(TimeRemaining, 0.0, GrowTimeSeconds)]):
                                set LineText = "{TimeRemainingInt}s"
                    
                    else if (InfoLine.Show = crop_info_type.WaterStatus):
                        if (CropSet := MyCropSet?, CropSet.RequiresWatering?):
                            if (WaterPercent := Int[Clamp(CurrentWaterAmount, 0.0, 100.0)]):
                                set LineText = if (IsDead?) then "0%" else "{WaterPercent}%"
                            else:
                                set LineText = "0%"
                        else:
                            set LineText = "N/A"
                    
                    else if (InfoLine.Show = crop_info_type.IncomePerSecond):
                        if (CropType.IncomePerSecond.Length > 0, FirstReward := CropType.IncomePerSecond[0]):
                            set LineText = "{FirstReward.Amount}/s"
                        else:
                            set LineText = "0/s"
                    
                    FinalText := "{InfoLine.Prefix}{LineText}{InfoLine.Suffix}"
                    
                    if (InfoLine.Line = 1):
                        AssignParameters(MaterialInstance01, FinalText, DisplaySettings.TextSettings, 1)
                    else if (InfoLine.Line = 2):
                        AssignParameters(MaterialInstance02, FinalText, DisplaySettings.TextSettings, 2)
                        if (InfoLine.Show = crop_info_type.CropName, CropType.OverrideWithName?):
                            set MaterialInstance02.Override_With_Name_Array = 1.0
                            set MaterialInstance02.Name_Index = CropType.NameArrayIndex * 1.0
                    else if (InfoLine.Line = 3):
                        AssignParameters(MaterialInstance03, FinalText, DisplaySettings.TextSettings, 3)
            
            Sleep(0.1)
            
    FollowCropWithDisplay()<suspends> : void =
        if (Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            # ✅ KEEP 180° ROTATION
            DisplayRotation := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
            loop:
                if (DispProp := CurrentDisplayProp?):
                    if (not DispProp.IsValid[]):
                        break
                    if (CP := CurrentCropProp?):
                        # ✅ CHECK IF CROP IS STILL VALID
                        if (not CP.IsValid[]):
                            break
                        DispProp.MoveTo(CP.GetTransform().Translation + DisplaySettings.DisplayOffset, DisplayRotation, 0.1)
                        Sleep(0.1)
                    else:
                        # ✅ CROP WAS COLLECTED, STOP FOLLOWING
                        break
                else:
                    break
 
    CollectCropButton(Agent : agent) : void = 
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
        CollectCrop(option{Agent})
    
    CollectCrop(MAgent : ?agent) : void =    
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):
                return
            if:
                IsGrown = true
                Manager := FarmManager?
                EconManager := Manager.EconomyManager?
                CropType := TheCropType?
            then:
                # Check if player is authorized AND matches crop's class requirement
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # Check class index match
                if (IsAuthorized?, CropSet := MyCropSet?):
                    if (CropSet.RequiredClassIndex >= 0):
                        if (PlayerClass := Manager.PlayerClassIndex[Player]):
                            if (PlayerClass <> CropSet.RequiredClassIndex):
                                set IsAuthorized = false
                
                if (IsAuthorized?):
                    CropType.CropCollectedTrigger.Trigger(Agent)
                    CropType.PickUpAudioPlayer.Play(Agent)
                    CropType.PickUpAccolade.Award(Agent)
    
                    HideCriticalForPlacer()
                    
                    # ✅ DISABLE BUTTONS IMMEDIATELY
                    CollectDevices.TriggerToCollect.Disable()
                    CollectDevices.ButtonToCollect.Disable()
                    
                    # ✅ STOP THE WATERING LOOP
                    CancelEvent.Signal()
    
                    # Give currency rewards
                    for (Reward : CropType.CropGainCurrency):
                        if (GetRandomFloat(0.0, 1.0) <= Reward.CollectionChance):
                            EconManager.AddCurrency(Player, Reward.CurrencyName, Reward.Amount)
        
                    # ✅ HIDE READY PROP WHEN COLLECTED
                    if (RP := CurrentReadyProp?):
                        RP.Hide()
                        RP.Dispose()
        
                    # ✅ RE-ENABLE PLACEMENT SPOT BUTTON (if at final spot)
                    if (Spot := PlacedInFinalSpot?):
                        set Spot.IsOccupied = false
                        set Spot.PlacedCrop = false
                        Spot.PlacementButton.Enable()
    
                        # ✅ RESET FINAL SPOT STATE
                        set PlacedInFinalSpot = false
                        set PlacedSpotIndex = -1
    
                    # ✅ DISABLE WATERING - Crop is being carried, not at growing location
                    #WateringButton.Disable()
                    
                    # ✅ HIDE CRITICAL PROP IF IT EXISTS
                    if (CritProp := CurrentCriticalProp?):
                        if (CritProp.IsValid[]):
                            CritProp.Hide()
                            CritProp.Dispose()
                    set CurrentCriticalProp = false
    
        
                    # ✅ PICK UP THE CROP
                    if (CP := CurrentCropProp?):
                        if (CropTypeRef := Self.TheCropType?):
                            # ✅ DISABLE WATERING BUTTON FIRST - BEFORE ADDING TO CARRIED
                            WateringButton.Disable()
                            
                            NewCarried := carried_crop{Prop := CP, CropProp := Self, CarryingAgent := Agent}
                            set Manager.CarriedCrops += array{NewCarried}
                            Print("DEBUG: Crop added to carry - TheCropType: {CropTypeRef.CropName}")
                            set CurrentCropProp = false

                            # ✅ DISABLE COLLECT BUTTONS IMMEDIATELY WHEN PICKED UP
                            CollectDevices.TriggerToCollect.Disable()
                            CollectDevices.ButtonToCollect.Disable()

                            spawn{Manager.FollowPlayerWithCrop(CP, Agent)}
    
                            # ✅ RE-ENABLE INITIAL PLANTING BUTTON AT GROWING LOCATION
                            if (PlacementDevs := PlacementDevices?):
                                PlacementDevs.TriggerToPlace.Enable()
                                PlacementDevs.ButtonToPlace.Enable()
                                PlacementDevs.ButtonToPlace.SetInteractionText(StringToMessage("Plant Your Seed"))
                            
                            # ✅ RESET GROWING STATE FLAGS
                            set IsPlaced = false
                            set IsGrown = false
    
                    # ✅ SAVE CROP STATE AFTER COLLECTION
                    if (Manager.SaveCropsOnCollection?):
                        spawn{Manager.SavePlayerFarmStateDelayed(Player)}


    FollowCarriedCropWithDisplay(CropProp:creative_prop, DisplayProp:creative_prop)<suspends>:void =
        if (Manager := FarmManager?, DisplaySettings := Manager.CropDisplaySettings?):
            DisplayRotation := MakeRotation(vector3{X := 0.0, Y := 0.0, Z := 1.0}, DegreesToRadians(180.0))
            loop:
                if (not DisplayProp.IsValid[] or not CropProp.IsValid[]):
                    break
                
                DisplayProp.MoveTo(CropProp.GetTransform().Translation + DisplaySettings.DisplayOffset, DisplayRotation, 0.1)
                Sleep(0.1)
 
    ResetTheCrop()<suspends> : void =
        # Hide and dispose all props
        if (RP := CurrentReadyProp?):
            if (RP.IsValid[]):
                RP.Hide()
                RP.Dispose()
        
        if (CP := CurrentCropProp?):
            if (CP.IsValid[]):
                CP.Hide()
                CP.Dispose()
        
        if (CritProp := CurrentCriticalProp?):
            if (CritProp.IsValid[]):
                CritProp.Hide()
                CritProp.Dispose()
        
        if (DP := CurrentDisplayProp?):
            if (DP.IsValid[]):
                DP.Dispose()
        
        # ✅ DISABLE WATERING BUTTON AND CRITICAL UI
        WateringButton.Disable()
        if (CropSet := MyCropSet?):
            CropSet.CriticalHUD.Hide()
        
        # Reset all prop references
        set CurrentCropProp = false
        set CurrentReadyProp = false
        set CurrentCriticalProp = false
        set CurrentDisplayProp = false
        set IsGrown = false
        set IsPlaced = false
        set TheCropType = false
        
        
        spawn{EnableCrop()}
 
# ====================================================================================================
# CROP SET CLASS
# ====================================================================================================
 
TT_FM_CropSet_CropName<localizes>:message = "The name of the crop type assigned to this set."
TT_FM_CropSet_Crops<localizes>:message = "An array of crops."
TT_FM_CropSet_EnableTrigger<localizes>:message = "A trigger device which enables/start the growth of the crops."
 
TD_CropSet := class<concrete>:          
    var FarmManager : ?TD_Farm_Manager = false  
    var CurrentWaterLevel : int = 0
    var IsFillingWater : logic = false
    var WaterUIWidgets : [player]color_block = map{}
    var WaterTextWidgets : [player]text_block = map{}

    @editable{ToolTip := TT_FM_CropSet_Crops} 
    Crops : []TD_Crop = array{}            
    
    @editable{ToolTip := TT_FM_CropSet_EnableTrigger} 
    EnableTrigger : trigger_device = trigger_device{}

    @editable
    CropPlacementSpots : []crop_placement_spot = array{}
    
    # WATERING MECHANICS
    @editable
    RequiresWatering : logic = false
    
    @editable
    TimeUntilDeath : time_duration = time_duration{Days := 1}
    
    @editable
    CriticalTime : time_duration = time_duration{Hours := 1}
    
    @editable
    GrowTime : time_duration = time_duration{Hours := 2}
    
    
    @editable
    CriticalTimer : timer_device = timer_device{}
    
    @editable
    CriticalHUD : hud_message_device = hud_message_device{}
    
    @editable
    WaterResource : water_resource = water_resource{}

    @editable
    WateringCostCurrency : string = "Gold"  # ✅ WHICH RESOURCE TO COST
    
    @editable
    WateringCostPerFill : int = 10  # ✅ HOW MUCH IT COSTS
    
    @editable
    WaterFillAmountPerPress : int = 10  # ✅ HOW MUCH WATER PER PRESS

    @editable
    RequiredClassIndex : int = -1  # -1 = any class, 0+ = specific class only

    @editable
    AllowAnyCropType : logic = false  # NEW - if true, any crop type can be placed here
    
    @editable
    SharedCropPool : []TD_CropType = array{}  # NEW - pool of crop types that can be placed anywhere

    StringToMessage<localizes>(InString : string) : message = "{InString}"

    InitializeCrops() : void =     
        if (Manager := FarmManager?):
            for (C : Crops):
                set C.CropIdx = Manager.GlobalCropIdx
                set C.FarmManager = option{Manager}
                set C.MyCropSet = option{Self}
                C.InitializeCrop()
                set Manager.GlobalCropIdx += 1
                
                # Enable placement buttons at start
                if (PlacementDevs := C.PlacementDevices?):
                    PlacementDevs.TriggerToPlace.Enable()
                    PlacementDevs.ButtonToPlace.Enable()
                    PlacementDevs.ButtonToPlace.SetInteractionText(Manager.StringToMessage("Plant Your Seed"))
        


    CreateWaterUI(Player:player)<suspends>:void =
        # ✅ INITIALIZE WATER STATUS DISPLAY
        if (CurrentWaterLevel = 0):
            set CurrentWaterLevel = 0
        else:
            PercentVal := (CurrentWaterLevel * 100.0) / (WaterResource.WaterCapacity * 1.0)
            if (PercentInt := Int[PercentVal]):
                Print("Initial water percent: {PercentInt}%")
        if (PlayerUI := GetPlayerUI[Player]):
            # Background bar
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black, 
                DefaultDesiredSize := vector2{X := 200.0, Y := 30.0}
            }
            
            # Water bar (blue)
            var WaterBarWidth : float = 190.0
            if (WaterResource.WaterCapacity > 0):
                set WaterBarWidth = 190.0 * Clamp((CurrentWaterLevel * 1.0) / (WaterResource.WaterCapacity * 1.0), 0.0, 1.0)
    
            WaterBar := color_block{
                DefaultColor := NamedColors.Blue, 
                DefaultDesiredSize := vector2{X := WaterBarWidth, Y := 20.0}
            }
            
            # Store reference
            if (set WaterUIWidgets[Player] = WaterBar) {}
            
            # Water text
            WaterText := text_block{
                DefaultText := StringToMessage("Water: {CurrentWaterLevel}%"), 
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 18.0
            }
            
            # Store reference
            if (set WaterTextWidgets[Player] = WaterText) {}
            
            # Overlay bars
            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := WaterBar
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := WaterText
            
            # ✅ ADD ICON ABOVE BAR
            WaterIcon := texture_block{
                DefaultImage := UIStuff.WateringBucket,  # ✅ CHANGE THIS TO YOUR WATER ICON TEXTURE
                DefaultDesiredSize := vector2{X := 60.0, Y := 60.0}
            }
    
            # Stack icon above bar
            WaterStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 5.0}
                        Widget := WaterIcon
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay
    
            # ✅ CANVAS - RIGHT SIDE WITH PROPER ANCHORS (FIXED)
            WaterCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        # ✅ RIGHT SIDE ANCHORS - Both Min and Max at (1.0, 0.5)
                        Anchors := anchors{Minimum := vector2{X := 1.0, Y := 0.5}, Maximum := vector2{X := 1.0, Y := 0.5}}
                        # ✅ NEGATIVE LEFT MARGIN TO PULL FROM RIGHT EDGE
                        Offsets := margin{Left := -35.0, Top := 0.0, Right := -20.0, Bottom := 0.0}
                        # ✅ ALIGN TO RIGHT (1.0 = right side)
                        Alignment := vector2{X := 1.0, Y := 0.5}
                        SizeToContent := true
                        Widget := WaterStack

            PlayerUI.AddWidget(WaterCanvas) 

            WaterResource.WaterFillButton.InteractedWithEvent.Subscribe(OnFillWaterPressed)
            WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Fill Water ({WateringCostPerFill} {WateringCostCurrency})"))
    
    OnWateringButtonPressed(Agent : agent, CropToWater : TD_Crop) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (Manager := FarmManager?, EconManager := Manager.EconomyManager?):
                CurrentAmount := EconManager.GetCurrencyAmount(P, WateringCostCurrency)
                
                if (CurrentAmount < WateringCostPerFill):
                    CropToWater.WateringButton.SetInteractionText(StringToMessage("Need {WateringCostPerFill} {WateringCostCurrency}!"))
                    return
                
                EconManager.AddCurrency(P, WateringCostCurrency, -WateringCostPerFill)
                
                set CurrentWaterLevel -= WaterFillAmountPerPress
                if (CurrentWaterLevel < 0):
                    set CurrentWaterLevel = 0
                
                spawn{UpdateWaterUI()}
                
                CropToWater.WateringButton.SetInteractionText(StringToMessage("Water Crop ({WateringCostPerFill} {WateringCostCurrency})"))
                
                # ✅ ONLY WATER THIS SPECIFIC CROP
                if (not CropToWater.IsDead?):
                    CropToWater.WaterCrop(Agent)
    
    OnFillWaterPressed(Agent : agent) : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
        Print("FILL WATER PRESSED - Current Level: {CurrentWaterLevel}")
        if (CurrentWaterLevel >= WaterResource.WaterCapacity):
            WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))
            return
        
        if (Manager := FarmManager?, EconManager := Manager.EconomyManager?, P := player[Agent]):
            CurrentAmount := EconManager.GetCurrencyAmount(P, WateringCostCurrency)
            
            if (CurrentAmount < WateringCostPerFill):
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Need {WateringCostPerFill}!"))
                return
            
            EconManager.AddCurrency(P, WateringCostCurrency, -WateringCostPerFill)
            
            set CurrentWaterLevel += WaterFillAmountPerPress
            if (CurrentWaterLevel > WaterResource.WaterCapacity):
                set CurrentWaterLevel = WaterResource.WaterCapacity
            
            spawn{UpdateWaterUI()}

            # ✅ SPAWN VFX PROP AT WATER FILL BUTTON
            if (Manager1 := FarmManager?):
                # Get button location
                ButtonTransform := WaterResource.WaterFillButton.GetTransform()
                VFXPos := ButtonTransform.Translation + WaterResource.WaterFillSuccessVFXOffset
                VFXResult := SpawnProp(WaterResource.WaterFillSuccessVFXAsset, VFXPos, ButtonTransform.Rotation)
                
                if (VFXProp := VFXResult(0)?):
                    VFXProp.Show()
                    spawn{Manager1.DestroyVFXAfterDelay(VFXProp, WaterResource.WaterFillSuccessVFXDuration)}

                    # ✅ PLAY WATER FILL AUDIO AND AWARD ACCOLADE
                    WaterResource.WaterFillSuccessAudioPlayer.Play(Agent)
                    WaterResource.WaterFillSuccessAccolade.Award(Agent)
            
            # ✅ ADD THIS - Reset to normal text if not full
            if (CurrentWaterLevel >= WaterResource.WaterCapacity):
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))
            else:
                WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Fill Water ({WateringCostPerFill} {WateringCostCurrency})"))

    FillWaterAsync()<suspends> : void =
        Print("FILL WATER ASYNC STARTED")
        set IsFillingWater = true
        WaterResource.WaterFillButton.Disable()
        
        FillTime := DurationToSeconds(WaterResource.TimeToFillWater)
        StartLevel := CurrentWaterLevel
        TargetLevel := WaterResource.WaterCapacity
        
        # ✅ SMOOTH FILL - Update every 0.1 seconds
        var Elapsed : float = 0.0
        UpdateInterval := 0.1
        
        loop:
            if (Elapsed >= FillTime):
                break
            
            # Calculate current water level based on progress
            Progress := Elapsed / FillTime
            CalculatedLevel := StartLevel * 1.0 + ((TargetLevel - StartLevel) * 1.0 * Progress)
            if (FlooredLevel := Floor[CalculatedLevel]):
                set CurrentWaterLevel = FlooredLevel
            
            spawn{UpdateWaterUI()}
            
            Sleep(UpdateInterval)
            set Elapsed += UpdateInterval
        
        # Ensure we hit 100%
        set CurrentWaterLevel = WaterResource.WaterCapacity
        spawn{UpdateWaterUI()}
        set IsFillingWater = false
        
        WaterResource.WaterFillButton.Enable()
        WaterResource.WaterFillButton.SetInteractionText(StringToMessage("Water is Full!"))


    UpdateWaterUI()<suspends>:void =
        for (P -> WaterBar : WaterUIWidgets):
            var WaterBarWidth : float = 190.0
            if (WaterResource.WaterCapacity > 0):
                set WaterBarWidth = 190.0 * Clamp((CurrentWaterLevel * 1.0) / (WaterResource.WaterCapacity * 1.0), 0.0, 1.0)
            WaterBar.SetDesiredSize(vector2{X := WaterBarWidth, Y := 20.0})
        
        for (P -> WaterText : WaterTextWidgets):
            WaterText.SetText(StringToMessage("Water: {CurrentWaterLevel}%"))

    UpdateWaterDisplay() : void =
        # UI will update automatically via state changes
        # This method is now unused but kept for compatibility
        return

    EnableSet(MAgent : ?agent) : void =             
        if (Agent := MAgent?, Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Manager := FarmManager?):
                var IsAuthorized : logic = true
                if (Manager.AddPlayerTrigger?):
                    set IsAuthorized = if (Manager.FarmAddedPlayers.Find[Player]) then true else false
                
                # NEW - Check class index match
                if (IsAuthorized?, RequiredClassIndex >= 0):
                    if (PlayerClass := Manager.PlayerClassIndex[Player]):
                        if (PlayerClass <> RequiredClassIndex):
                            set IsAuthorized = false
                
                if (IsAuthorized?):
                    for (C : Crops):
                        spawn{C.EnableCrop()}
    
    ResetCrops()<suspends> : void =
        set CurrentWaterLevel = 0
        UpdateWaterDisplay()
        
        for (C : Crops):
            C.CancelEvent.Signal()
            Sleep(0.1)
            
            # ✅ DISPOSE DYNAMICALLY SPAWNED PROPS
            if (RP := C.CurrentReadyProp?):
                if (RP.IsValid[]):
                    RP.Hide()
                    RP.Dispose()
            
            if (CP := C.CurrentCropProp?):
                if (CP.IsValid[]):
                    CP.Hide()
                    CP.Dispose()
            
            if (DP := C.CurrentDisplayProp?):
                if (DP.IsValid[]):
                    DP.Dispose()
            
            # ✅ RESET ALL CROP STATE
            set C.CurrentCropProp = false
            set C.CurrentReadyProp = false
            set C.CurrentDisplayProp = false
            set C.IsGrown = false
            set C.IsPlaced = false
            set C.IsDead = false
            set C.TheCropType = false
            
            # ✅ DISABLE INTERACTION DEVICES
            C.CollectDevices.TriggerToCollect.Disable()
            C.CollectDevices.ButtonToCollect.Disable()
            
            if (PlacementDevs := C.PlacementDevices?):
                PlacementDevs.TriggerToPlace.Disable()
                PlacementDevs.ButtonToPlace.Disable()
        
        for (C : Crops):
            C.WateringButton.Disable()
 
# ====================================================================================================
# CROP TYPE CLASS
# ====================================================================================================
 
TT_FM_CropType_CropName<localizes>:message = "The name of this crop type."
TT_FM_CropType_CropGainCurrency<localizes>:message = "The currency gained from this crop type."
TT_FM_CropType_AnimationType<localizes>:message = "The animation type used for this crop."
TT_FM_CropType_RequirePlacement<localizes>:message = "Whether this crop requires placement. Adds different options for how a crop is placed."
TT_FM_CropType_CropCollectedTrigger<localizes>:message = "A trigger device that will trigger whenever this crop is collected."
TT_FM_CropType_CropGrowTime<localizes>:message = "The time it takes for this crop to grow."
 
TD_CropType := class<concrete>:
    @editable{ToolTip := TT_FM_CropType_CropName} 
    CropName : string = ""
    
    @editable
    GrowingPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    ReadyPropAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    CriticalPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable{ToolTip := TT_FM_CropType_CropGainCurrency} 
    CropGainCurrency : []crop_currency_reward = array{}
    
    @editable{ToolTip := TT_FM_CropType_AnimationType} 
    AnimationType : TD_CropAnimationTypes = TD_CropAnimationTypes{}
    
    @editable{ToolTip := TT_FM_CropType_RequirePlacement} 
    RequirePlacement : ?TD_RequirePlacementSetting = false
    
    @editable{ToolTip := TT_FM_CropType_CropCollectedTrigger} 
    CropCollectedTrigger : trigger_device = trigger_device{}
    
    @editable
    OverrideGrowTime : ?time_duration = false

    @editable
    OverrideTimeUntilDeath : ?time_duration = false

    @editable
    OverrideCriticalTime : ?time_duration = false

    @editable
    IncomePerSecond : []crop_currency_reward = array{}  # ✅ NEW - income when placed in final spot

    @editable
    IsSpecificSeed : logic = false  # ✅ If true, seed name matches crop name exactly

    @editable  
    SeedRarity : string = "Common"  # ✅ What rarity tier this belongs to

    @editable
    OverrideWithName : logic = false  # ✅ NEW - enable name override
    
    @editable
    NameArrayIndex : int = 0  # ✅ NEW - which name array slot (0, 1, 2, etc)

    @editable
    SellPrice : int = 0  # ✅ NEW - how much this crop sells for

    @editable
    PlantAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PickUpAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PlaceInFinalSpotAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    SellCropAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    CollectIncomeAudioPlayer : audio_player_device = audio_player_device{}

    @editable
    PlantAccolade : accolades_device = accolades_device{}

    @editable
    PickUpAccolade : accolades_device = accolades_device{}

    @editable
    PlaceInFinalSpotAccolade : accolades_device = accolades_device{}

    @editable
    SellCropAccolade : accolades_device = accolades_device{}

    @editable
    CollectIncomeAccolade : accolades_device = accolades_device{}

    @editable
    PlaceInFinalSpotVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    PlaceInFinalSpotVFXDuration : float = 2.0  # How long VFX stays visible

    @editable
    SellCropVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    SellCropVFXDuration : float = 2.0

    @editable
    SellCropVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # Offset from player

    @editable
    CollectIncomeVFXAsset : creative_prop_asset = DefaultCreativePropAsset

    @editable
    CollectIncomeVFXDuration : float = 2.0

    @editable
    CollectIncomeVFXOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # Offset from player
 
# ====================================================================================================
# PLACEMENT SETTINGS
# ====================================================================================================
 
TT_FM_RPS_PlacementCost<localizes>:message = "The cost to place this crop."
TT_FM_RPS_WhenPlacingPropIs<localizes>:message = "How the prop should display when waiting to be placed."
TT_FM_RPS_CropPlacedTrigger<localizes>:message = "A trigger device that will trigger whenever this crop is placed."
TT_FM_RPS_SetButtonCollectText<localizes>:message = "If using a button to place and collect, this text will be added to the button when the crop is ready to be collected."
TT_FM_RPS_SetButtonPlaceText<localizes>:message = "If using a button to place and collect, this text will be added to the button when the crop is ready to be placed."
 
TD_RequirePlacementSetting := class<concrete>:
    @editable{ToolTip := TT_FM_RPS_PlacementCost} 
    PlacementCost : []crop_currency_cost = array{}
    
    @editable{ToolTip := TT_FM_RPS_WhenPlacingPropIs} 
    WhenPlacingPropIs : TD_PropPlaceType = TD_PropPlaceType.Hidden
    
    @editable{ToolTip := TT_FM_RPS_CropPlacedTrigger} 
    CropPlacedTrigger : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_RPS_SetButtonCollectText} 
    SetButtonCollectText : ?string = false
    
    @editable{ToolTip := TT_FM_RPS_SetButtonPlaceText} 
    SetButtonPlaceText : ?string = false
 
TD_PropPlaceType := enum:
    Hidden
    InitialPosition
    AnimationStartPosition
 
# ====================================================================================================
# ANIMATION TYPES
# ====================================================================================================
 
TT_FM_CAT_SmoothAnimation<localizes>:message = "If enabled, the crop will use a linear smooth animation to grow."
TT_FM_CAT_StepAnimation<localizes>:message = "If enabled, the crop will use a step animation to grow where it grows one step at a time."
 
TD_CropAnimationTypes := class<concrete>:
    @editable{ToolTip := TT_FM_CAT_SmoothAnimation} 
    SmoothAnimation : ?TD_CropSmoothAnimation = false
    
    @editable{ToolTip := TT_FM_CAT_StepAnimation} 
    StepAnimation : ?TD_CropStepAnimation = false
 
TT_FM_CSA_CropMinPosition<localizes>:message = "The minimum/smallest position of the crop relative to its initial transform."
TT_FM_CSA_CropMaxPosition<localizes>:message = "The largest/final position of the crop relative to its initial transform."
 
TD_CropSmoothAnimation := class<concrete>:
    @editable{ToolTip := TT_FM_CSA_CropMinPosition} 
    CropMinPosition : transform = transform{}
    
    @editable{ToolTip := TT_FM_CSA_CropMaxPosition} 
    CropMaxPosition : transform = transform{}
 
TT_FM_CSA_CropSteps<localizes>:message = "An array of different steps the crop will take to grow relative to its initial transform."
TT_FM_CSA_AnimateBetweenSteps<localizes>:message = "If enabled, the crop will animate between each step. If disabled, the crop will teleport to each step."
 
TD_CropStepAnimation := class<concrete>:
    @editable{ToolTip := TT_FM_CSA_CropSteps} 
    CropSteps : []transform = array{}
    
    @editable{ToolTip := TT_FM_CSA_AnimateBetweenSteps} 
    AnimateBetweenSteps : logic = false
 
# ====================================================================================================
# DEVICE CLASSES
# ====================================================================================================
 
TT_FM_CD_TriggerToCollect<localizes>:message = "A trigger device that will collect the crop when triggered."
TT_FM_CD_ButtonToCollect<localizes>:message = "A button device that will collect the crop when interacted with."
 
TD_CollectDevice := class<concrete>:
    @editable{ToolTip := TT_FM_CD_TriggerToCollect} 
    TriggerToCollect : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_CD_ButtonToCollect} 
    ButtonToCollect : button_device = button_device{}
 
TT_FM_PD_TriggerToPlace<localizes>:message = "A trigger device that will place the crop when triggered."
TT_FM_PD_ButtonToPlace<localizes>:message = "A button device that will place the crop when interacted with."
 
TD_PlacementDevice := class<concrete>:
    @editable{ToolTip := TT_FM_PD_TriggerToPlace} 
    TriggerToPlace : trigger_device = trigger_device{}
    
    @editable{ToolTip := TT_FM_PD_ButtonToPlace} 
    ButtonToPlace : button_device = button_device{}

    
 
# ====================================================================================================
# HELPER FUNCTIONS
# ====================================================================================================
 
FixTransform1(InTransform : transform) : transform =
    return transform{
        Translation := vector3{
            X := InTransform.Translation.X,
            Y := -InTransform.Translation.Y,   # flip Y coordinate
            Z := InTransform.Translation.Z
        },
        Rotation := InTransform.Rotation,
        Scale := InTransform.Scale
    }
