using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Devices/CreativeAnimation }
using { /Fortnite.com/Devices/CreativeAnimation/InterpolationTypes }
using { /Verse.org/Assets}
using { /Verse.org/Colors}
using { SimulatorAssets }
using { /Fortnite.com/Characters}
using { /Fortnite.com/UI}
using { /UnrealEngine.com/Temporary/UI}
using { /Verse.org/Simulation/Tags }
using { /Verse.org/Random}
using { /Fortnite.com/AI}
using { /Fortnite.com/Animation/PlayAnimation}
using { /Fortnite.com/Game}
using { /Verse.org/Concurrency}


SimulatorAssets<public> := module:
    HealthBar<public> := module:

material_settings := struct:
    HealthBarMaterial : material
    MaterialIndex : int = 0
    BarColor : color = NamedColors.Red

Damagable_Damage_Number_VFX_Settings := class<concrete>():
    @editable
    VFXProp : creative_prop_asset = DefaultCreativePropAsset
    @editable
    Duration : float = 1.5
    @editable
    CameraOffset : float = -125.0
    @editable
    StartOffset : vector3 = vector3{Z:= 180.0}
    @editable
    FinalOffset : vector3 = vector3{Z:= 200.0}

round_config := class<concrete>:
    @editable
    RoundNumber : int = 1
    @editable
    EnemySpawnInterval : float = 5.0
    @editable
    EnemiesPerWave : int = 5
    @editable
    WaveCount : int = 3  # How many mini-waves in this round
    @editable
    AllowedRarities : []string = array{}
    @editable
    OnRoundCompleteDevice : trigger_device = trigger_device{}  # Fires when round won
    @editable
    OnRoundFailDevice : trigger_device = trigger_device{}  # Fires when king dies
    @editable
    IsLastRound : logic = false  # ✅ NEW - mark this as the final round
    @editable
    ContinueToInfiniteMode : logic = false  # ✅ NEW - if true, this round loops infinitely with increasing difficulty
    @editable
    InfiniteModeDifficultyMultiplier : float = 1.2  # ✅ NEW - how much harder each loop gets

king_death_config := class<concrete>:
    @editable
    DeathProp : creative_prop_asset = DefaultCreativePropAsset  # Skull/gravestone
    @editable
    DeathPropDuration : float = 5.0  # How long it shows
    @editable
    DeathAnimationProp : creative_prop_asset = DefaultCreativePropAsset  # ✅ SEPARATE PROP FOR ANIMATION
    @editable
    DeathAnimationDuration : float = 2.0  # ✅ How long animation shows
    @editable
    DeathAnimationOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}  # ✅ Offset from king
    @editable
    DeathPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

    # King Route Selection UI Config
king_route_selection_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 400.0}
    @editable
    QuestionText : string = "Choose Your King Route"
    @editable
    ButtonTextSize : float = 24.0

# King Route - Contains independent progression for each route type
king_route := class<concrete>:
    @editable
    RouteName : string = "King"  # Display name (e.g., "King", "Queen", "Dragon")
    @editable
    RouteRebirths : []rebirth_config = array{}  # Independent rebirth progression for this route
    @editable
    InitialKing : king_character = king_character{}  # Starting king for this route

# Handler for route selection buttons
route_selection_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    RouteIndex : int
    
    OnButtonClicked(Msg:widget_message) : void =
        if (Player := player[Msg.Player], Agent = agent[Player]):
            spawn{Controller.OnRouteSelected(Agent, RouteIndex)}

# Handler for route switch triggers
route_switch_trigger_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            spawn{Controller.ShowRouteSelectionUI(Agent, true)}

CustomEvent := class<concrete>():
    var TDController : tower_defense_controller = tower_defense_controller{}
    @editable EventName : string = ""
    @editable StartEventTrigger : trigger_device = trigger_device{}
    @editable EventDurationTimer : timer_device = timer_device{}
    @editable BoostRarities : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable BoostVariants : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable OnlyAllowCertainRarities : ?[]string = false
    @editable OnlyAllowCertainDefenders : ?[]string = false
    @editable OnlyAllowCertainEnemies : ?[]string = false
    @editable OnlyAllowCertainVariants : ?[]string = false
    @editable PropsToHide : []creative_prop = array{}
    @editable PropsToShow : []creative_prop = array{}

    StartEvent(MAgent : ?agent) : void = spawn{HandleEvent()}
    HandleEvent()<suspends> : void =
        EventDurationTimer.Start()
        set TDController.CurrentEvent = option{Self}
        for(Prop : PropsToHide){Prop.Hide()}
        for(Prop : PropsToShow){Prop.Show()}
        EventDurationTimer.SuccessEvent.Await()
        set TDController.CurrentEvent = false
        for(Prop : PropsToHide){Prop.Show()}
        for(Prop : PropsToShow){Prop.Hide()}

CustomVariant := class<concrete>():
    @editable Name : string = ""
    @editable Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable DamageMultiplier : float = 1.0
    @editable HealthMultiplier : float = 1.0
    @editable IncomeMultiplier : float = 1.0
    @editable DisplayColor : color = color{}

CustomRarity := class<concrete><unique>():
    @editable Name : string = ""
    @editable Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable DisplayColor : color = color{}

# Add this class definition
HPDisplaySettings := class<concrete>:
    @editable
    HealthBarMaterialIndex : int = 0
    @editable
    Prop : creative_prop_asset = DefaultCreativePropAsset
    @editable
    ZOffset : int = 100
    @editable
    PropRotation : rotation = rotation{}
    @editable
    PropScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}
    MaterialIndex : int = 0
    BarColor : color = NamedColors.Red

king_character := class<concrete>:
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    Location : transform = transform{}
    @editable
    RotationOffset : float = 0.0 
    @editable
    MaxHealth : float = 500.0
    @editable
    CharacterName : string = "King"
    @editable
    AttackTransforms : []transform = array{} 
    @editable
    Variants : []king_variant = array{}  # ✅ ADD THIS LINE
    @editable
    EnableHealthBar : logic = true  # ✅ NEW: Enable HP bar above king
    @editable
    HealthBarSettings : HPDisplaySettings = HPDisplaySettings{}  # ✅ NEW
    @editable
    KingNPCSpawner : npc_spawner_device = npc_spawner_device{}

king_variant := class<concrete>:
    @editable
    VariantName : string = "King"
    @editable
    Level : int = 1
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    MaxHealthMultiplier : float = 1.0  # Multiply base king health
    @editable
    PropScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}

rebirth_config := class<concrete>:
    @editable
    RebirthLevel : int = 0  # 0 = starting level
    @editable
    RebirthName : string = "Rebirth 0"
    @editable
    DefenderPurchaseLimits : []int = array{}  # One limit per defender type (same order as Defenders array)
    @editable
    KingVariant : king_variant = king_variant{}
    @editable
    RebirthTrigger : trigger_device = trigger_device{}  # Trigger to activate this rebirth
    @editable
    RebirthCost : float = 0.0  # Optional: future currency cost
    @editable
    CannotRebirthDuringGameMessage : hud_message_device = hud_message_device{}
    @editable
    RebirthPropAssets : []creative_prop_asset = array{}  # ✅ CHANGED: Assets instead of props
    @editable
    RebirthPropTransforms : []transform = array{}  # ✅ NEW: One transform per asset
    


# Custom types for your props
defending_prop := class<concrete>:
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    InitialRotationOffset : float = 180.0
    @editable
    PurchaseTrigger : trigger_device = trigger_device{}
    @editable
    ProjectileAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    Damage : float = 10.0
    @editable
    Range : float = 1000.0
    @editable
    FireRate : float = 1.0
    @editable
    MaxHealth : float = 100.0
    @editable
    ProjectileSpawnOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 100.0}
    @editable
    ProjectileSpeed : float = 2000.0
    @editable
    ProjectileHitVFX : creative_prop_asset = DefaultCreativePropAsset
    @editable
    VFXDuration : float = 0.5  # How long VFX stays visible
    @editable
    ShootSound : audio_player_device = audio_player_device{}
    @editable
    HitSound : audio_player_device = audio_player_device{}
    @editable
    AttackAnimationProp : creative_prop_asset = DefaultCreativePropAsset  # ✅ PROP NOT DEVICE
    @editable
    AttackAnimationDuration : float = 0.5  # ✅ How long to show it
    @editable
    AttackAnimationOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}  # ✅ Offset from defender
    @editable
    UpgradeVariants : []defender_variant = array{}  # Array of upgrade variants
    @editable
    UpgradeCost : float = 100.0  # Base cost to upgrade
    @editable
    UpgradeCostMultiplier : float = 1.5  # Cost multiplier per level
    @editable
    AttackType : attack_type = attack_type.NormalProjectile  # ✅ NEW
    @editable
    FreezeEffect : ?freeze_effect_config = false  # ✅ NEW - optional freeze
    @editable
    LightningConfig : ?lightning_config = false  # ✅ NEW - optional lightning settings
    @editable
    DamageNumberSettings : ?Damagable_Damage_Number_VFX_Settings = false
    @editable
    PurchaseCost : int = 100  # ✅ NEW - base cost in currency
    @editable
    CurrencyType : string = "Gold"  # ✅ NEW - which currency to use

    @editable
    HasSecondaryProp : logic = false  # ✅ Toggle for defenders that need extra props
    
    @editable
    SecondaryPropAsset : creative_prop_asset = DefaultCreativePropAsset  # ✅ The base/extra prop
    
    @editable
    SecondaryPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := -50.0}  # ✅ Offset from main prop (negative Z = below)
    
    @editable
    SecondaryPropRotationOffset : float = 0.0  # ✅ Optional rotation difference

    @editable
    MainPropPlacementOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

    # ✅ ADD THESE NEW FIELDS AT THE END:
    @editable
    InvisibleNPCSpawner : npc_spawner_device = npc_spawner_device{}  # ✅ NEW - spawns the actual defender NPC
    
    @editable
    DefenderNPCTeam : int = 1  # ✅ NEW - what team the defender is on (so enemies attack it)

    # Attack type enum
attack_type := enum:
    NormalProjectile
    LightningStrike
    None

# Freeze effect config
freeze_effect_config := class<concrete>:
    @editable
    FreezeDuration : float = 2.0  # How long enemy is slowed
    @editable
    SpeedMultiplier : float = 0.3  # 0.3 = 30% speed (70% slow)
    @editable
    FreezeVFX : creative_prop_asset = DefaultCreativePropAsset  # Ice particles on enemy
    @editable
    VFXDuration : float = 2.0

# Lightning config
lightning_config := class<concrete>:
    @editable
    SpawnVFXAtDefender : creative_prop_asset = DefaultCreativePropAsset  # Flash at tower
    @editable
    VFXDuration : float = 0.3
    @editable
    SkyHeight : float = 2000.0  # How high above target lightning spawns
    @editable
    LightningSpeed : float = 5000.0  # Falls faster than normal projectile

defender_variant := class<concrete>:
    @editable
    VariantName : string = ""
    @editable
    Level : int = 1
    @editable
    DamageMultiplier : float = 1.0
    @editable
    RangeMultiplier : float = 1.0
    @editable
    FireRateMultiplier : float = 1.0  # Lower is faster
    @editable
    HealthMultiplier : float = 1.0
    @editable
    PropAsset : creative_prop_asset = DefaultCreativePropAsset  # Visual for this variant
    @editable
    AttackAnimationProp : creative_prop_asset = DefaultCreativePropAsset
    @editable

    @editable
    UseCustomMainPropOffset : logic = false  # If false, use base defender's offset
    
    @editable
    MainPropPlacementOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := 0.0}

    UseCustomSecondaryProp : logic = false  # If false, use base defender's secondary prop
    
    @editable
    SecondaryPropAsset : creative_prop_asset = DefaultCreativePropAsset
    
    @editable
    SecondaryPropOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := -50.0}
    
    @editable
    SecondaryPropRotationOffset : float = 0.0

VariantNPCSpawner := class<concrete>():
    @editable VariantName : string = ""
    @editable NPCSpawner : npc_spawner_device = npc_spawner_device{}
    @editable WalkAnimation : ?animation_sequence = false
    @editable AttackAnimation : ?animation_sequence = false

enemy_type := class<concrete>:
    @editable
    NPCDefinition : npc_spawner_device = npc_spawner_device{}
    @editable
    WalkAnimation : ?animation_sequence = false  # ADD: Optional walk anim
    @editable
    AttackAnimation : ?animation_sequence = false  # ADD: Optional attack anim
    @editable
    InitialRotationOffset : float = 180.0
    @editable
    Damage : float = 10.0
    @editable
    Range : float = 150.0
    @editable
    MaxHealth : float = 40.0
    @editable 
    AttackInterval : float = 1.0
    @editable
    MovementSpeed : float = 300.0
    @editable
    StopDistance : float = 100.0
    @editable
    EnableHealthBar : logic = false  # ADD THIS
    @editable
    HealthBarSettings : HPDisplaySettings = HPDisplaySettings{}
    @editable
    AttackSound : audio_player_device = audio_player_device{}
    @editable
    HitSound : audio_player_device = audio_player_device{}
    @editable
    DefeatedSound : audio_player_device = audio_player_device{}
    @editable Rarity : string = "Common"
    @editable RequireEvent : ?string = false
    @editable VariantNPCSpawners : []VariantNPCSpawner = array{}
    @editable
    DamageNumberSettings : ?Damagable_Damage_Number_VFX_Settings = false
    @editable
    EnemyNPCTeam : int = 2

class_selector_handler := class:
    Index : int
    Controller : tower_defense_controller
    
    HandleClassSwitched(Agent:agent):void =
        if (Cfg := Controller.PlayerConfigs[Index]):
            Controller.OnClassSwitch(Agent, Cfg, Index)  # ✅ Pass index

# Per-player configuration
player_config := class<concrete>:
    @editable
    Selector : class_and_team_selector_device = class_and_team_selector_device{}
    @editable
    StartWavesTrigger : trigger_device = trigger_device{} 
    @editable
    PauseButton : button_device = button_device{}
    @editable
    StopButton : button_device = button_device{}
    Mutator : mutator_zone_device = mutator_zone_device{}
    @editable
    Manipulator : prop_manipulator_device = prop_manipulator_device{}
    @editable
    DefensePlacementSpots : []defense_placement_spot = array{}
    @editable
    EnemySpawnTransforms : []transform = array{}
    @editable
    Defenders : []defending_prop = array{}
    @editable
    Attackers : []enemy_type = array{}
    @editable
    KingRoutes : []king_route = array{}  # ✅ NEW - Array of available routes
    @editable
    RouteSwitchTrigger : trigger_device = trigger_device{}  # ✅ NEW - Trigger to switch routes
    @editable
    RouteSelectionUIConfig : king_route_selection_ui_config = king_route_selection_ui_config{}  # ✅ NEW
    @editable
    CannotSwitchDuringGameMessage : hud_message_device = hud_message_device{}  # ✅ NEW
    @editable
    Rounds : []round_config = array{}
    @editable
    KingDeathConfig : king_death_config = king_death_config{}
    @editable
    WinTrigger : trigger_device = trigger_device{}  # ✅ Fires when player beats all rounds
    @editable
    ContinueUIConfig : continue_ui_config = continue_ui_config{}
    @editable AutoAssignClass : logic = true
    @editable KingBillboard : billboard_device = billboard_device{}
    @editable ConfigTeleporter : teleporter_device = teleporter_device{}
    @editable
    FarmManager : ?TD_Farm_Manager = false
    @editable
    JoinPlotPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable
    JoinPlotPropTransform : transform = transform{}
    @editable
    CannotPlaceDuringRoundMessage : hud_message_device = hud_message_device{}  # ✅ NEW
    @editable
    CannotStartDuringRoundMessage : hud_message_device = hud_message_device{}  # ✅ NEW
    @editable
    CanOnlyPauseStopDuringRoundMessage : hud_message_device = hud_message_device{}  # ✅ NEW
    @editable
    EnemyPathWaypoints : []transform = array{}  # ✅ Enemies walk through these points to reach king
    @editable
    GameStatusBillboard : billboard_device = billboard_device{}

    var CurrentRound : int = 0
    var RoundInProgress : logic = false
    var RoundUI : ?canvas = false  # Round display
    var RoundText : ?text_block = false
    var CurrentJoinPlotProp : ?creative_prop = false
    var IsOccupied : logic = false
    var OccupiedByAgent : ?agent = false

# Struct types for tracking props and their health
defense_unit := struct:
    Prop : creative_prop
    Health : float
    DefenderTypeIndex : int
    CurrentVariantLevel : int
    MaybeVariant : ?CustomVariant
    SecondaryProp : ?creative_prop

enemy_state := enum{ Walking, Attacking, Dead }
    
enemy_unit := struct:
    ID : int
    Agent : agent
    Health : float
    AttackerIndex : int
    IsAttacking : logic
    HealthBarProp : ?creative_prop
    IsDead : logic
    ScaledDamage : float
    MaybeVariant : ?CustomVariant
    FrozenUntil : float = 0.0  # ✅ NEW - tracks freeze time
    CurrentSpeedMultiplier : float = 1.0  # ✅ NEW - tracks speed reduction

    
    
player_state := class<concrete>:
    Config : player_config = player_config{}
    var Defenses : []defense_unit = array{}
    var Enemies : []enemy_unit = array{}
    var HPTrackerRunning : [int]logic = map{}
    var KingHealth : float = 500.0
    var KingHealthBar : ?color_block = false
    var KingHealthText : ?text_block = false
    var KingUIContainer : ?widget = false
    var CurrentRound : int = 0  
    var RoundInProgress : logic = false  
    var RoundUI : ?canvas = false  
    var RoundText : ?text_block = false  
    var SavedDefenderPlacements : [int]tuple(int, int) = map{}
    var DefenderLastFireTime : [int]float = map{}
    var EnemyRemovalLock : logic = false
    var DefenderRemovalLock : logic = false
    var GameRunning : logic = false 
    var GamePaused : logic = false
    var PausedAtRound : int = 0
    var PausedAtWave : int = 0
    var RoundLoopCount : int = 0
    var CurrentRebirthLevel : int = 0
    var DefenderPurchaseCounts : [int]int = map{}
    var CurrentKingProp : ?creative_prop = false
    var CurrentKingMaxHealth : float = 500.0
    var ContinueUICanvas : ?canvas = false
    var WaitingForContinueChoice : logic = false
    var SelectedKingRoute : int = -1
    var KingRouteProgress : [int]int = map{}
    var RouteSelectionUICanvas : ?canvas = false
    var WaitingForRouteSelection : logic = false
    var CurrentRebirthProps : []creative_prop = array{}
    var KingHealthBarProp : ?creative_prop = false  # ✅ NEW: HP bar above king



defense_placement_spot := class<concrete>:
    @editable
    PlacementButton : button_device = button_device{}  # Button to place defender here
    @editable
    UpgradeButton : button_device = button_device{}    # Button to upgrade (shows after placement)
    @editable
    Location : transform = transform{}  # Where the defender goes
    @editable
    RotationOffset : float = 0.0  # CHANGED
    var IsOccupied : logic = false
    var PlacedDefender : ?defense_unit = false
    var PlacedDefenderArrayIndex : int = -1  # ADD THIS - track actual index in State.Defenses

    var CurrentUpgradeCost : float = 0.0

    # NEW: Attack positions for this defender
    @editable
    AttackTransforms : []transform = array{}

continue_ui_config := class<concrete>:
    @editable
    BackgroundTexture : texture = UIStuff.Random
    @editable
    BackgroundSize : vector2 = vector2{X := 600.0, Y := 300.0}
    @editable
    QuestionText : string = "Do you want to continue?"
    @editable
    ContinueButtonText : string = "Continue"
    @editable
    StopButtonText : string = "Stop"

carried_defender := struct:
    Prop : creative_prop
    DefenderIndex : int  # Which defender type this is
    CarryingAgent : agent

upgrade_defender_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    SpotIndex : int
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            spawn{Controller.UpgradeDefender(Agent, SpotIndex)}

purchase_defender_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    DefenderIndex : int
    Config : player_config
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            if (State := Controller.States[Agent]):
                # ✅ BLOCK IF GAME IS RUNNING
                if (State.GameRunning = true):
                    Config.CannotPlaceDuringRoundMessage.Show(Agent)
                    return
                
                if (DefenderIndex >= 0, DefenderIndex < Config.Defenders.Length):
                    if (Def := Config.Defenders[DefenderIndex]):
                        if (Character := TriggeringAgent.GetFortCharacter[]):
                            SpawnPos := Character.GetTransform().Translation
                            FixedTransform := Controller.FixTransform(transform{Translation := SpawnPos, Rotation := rotation{}, Scale := vector3{X:=1.0, Y:=1.0, Z:=1.0}})
                            DefRot := MakeRotation(Axis := vector3{X := 0.0, Y := 0.0, Z := 1.0}, AngleRadians := DegreesToRadians(Def.InitialRotationOffset))
                            Result := SpawnProp(Def.PropAsset, FixedTransform.Translation, DefRot)
                            if (SpawnedProp := Result(0)?):
                                NewCarried := carried_defender{Prop := SpawnedProp, DefenderIndex := DefenderIndex, CarryingAgent := TriggeringAgent}
                                set Controller.CarriedDefenders += array{NewCarried}
                                spawn{Controller.FollowPlayerWithDefender(SpawnedProp, TriggeringAgent)}

placement_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    SpotIndex : int
    Config : player_config
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            # ✅ BLOCK IF GAME IS RUNNING
            if (State := Controller.States[Agent]):
                if (State.GameRunning = true):
                    Config.CannotPlaceDuringRoundMessage.Show(Agent)
                    return
            
            if (Spot := Config.DefensePlacementSpots[SpotIndex]):
                var CarriedDefender : ?carried_defender = false
                for (Carried : Controller.CarriedDefenders):
                    if (Carried.CarryingAgent = Agent):
                        set CarriedDefender = option{Carried}
                
                if (CD := CarriedDefender?):
                    spawn{Controller.PlaceDefenderAtSpot(Agent, CD, Spot, SpotIndex)}

rebirth_trigger_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    RebirthIndex : int
    
    OnTriggered(MAgent : ?agent) : void =
        if (TriggeringAgent := MAgent?, TriggeringAgent = Agent):
            spawn{Controller.HandleRebirth(Agent, RebirthIndex)}

pause_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            Controller.HandlePauseToggle(Agent)

stop_button_handler := class:
    Controller : tower_defense_controller
    Agent : agent
    
    OnInteracted(InteractingAgent : agent) : void =
        if (InteractingAgent = Agent):
            Controller.HandleStopGame(Agent)

custom_target_info := struct:
    Target : agent
    HasLineOfSight : logic
    Attitude : logic

tower_defense_enemy_behavior := class(npc_behavior):
    var Controller : tower_defense_controller = tower_defense_controller{}
    var EnemyID : int = 0
    var OwnerAgent : ?agent = false
    ReadyEvent : event() = event(){}

    OnBegin<override>()<suspends>:void =
        ReadyEvent.Await()
        
        if:
            NAgent := GetAgent[]
            Owner := OwnerAgent?
            State := Controller.States[Owner]
            Character := NAgent.GetFortCharacter[]
            Nav := Character.GetNavigatable[]
        then:
            # ✅ WALK THROUGH WAYPOINTS TO REACH KING
            for (Waypoint : State.Config.EnemyPathWaypoints):
                FixedWaypoint := Controller.FixTransform(Waypoint)
                NavTarget := MakeNavigationTarget(FixedWaypoint.Translation)
                Nav.NavigateTo(NavTarget, ?ReachRadius := 100.0)
                Sleep(0.5)
            
            # ✅ NAVIGATE TO KING POSITION
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.KingRoutes.Length):
                if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                    KingPos := Controller.FixTransform(Route.InitialKing.Location).Translation
                    FinalTarget := MakeNavigationTarget(KingPos)
                    Nav.NavigateTo(FinalTarget, ?ReachRadius := 150.0)
                    
                    # ✅ ATTACK KING LOOP
                    Controller.AttackKing(NAgent, EnemyID, Owner)
    
        
# Main device
tower_defense_controller := class(creative_device):
    @editable
    PlayerConfigs : []player_config = array{}
    @editable
    CarryOffset : vector3 = vector3{X := 100.0, Y := 0.0, Z := 50.0}  # NEW: for carrying
    @editable Rarities : []CustomRarity = array{}
    @editable Variants : []CustomVariant = array{CustomVariant{Name := "None"}}
    @editable AllEvents : []CustomEvent = array{}
    @editable
    EconomyManager : economy_manager = economy_manager{}
    @editable
    TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}
    @editable AutoAssignPlot : logic = false

    var CurrentEvent : ?CustomEvent = false

    var States : [agent]player_state = map{}
    var PlayerToAgent : [player]agent = map{}
    var CarriedDefenders : []carried_defender = array{}  # NEW: track carried props
         
    OnBegin<override>()<suspends>:void =
        GetSimulationElapsedTime()
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerJoined)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerLeft)
        InitializeEvents()
    
        # ✅ SPAWN JOIN PLOT PROPS FOR ALL CONFIGS AT START
        for(Idx := 0..Self.PlayerConfigs.Length-1):
            if (Cfg := Self.PlayerConfigs[Idx]):
                SpawnJoinPlotProp(Cfg)
        
        Players := GetPlayspace().GetPlayers()
        for (Idx := 0..Self.PlayerConfigs.Length-1):
            if (Cfg := Self.PlayerConfigs[Idx]):
                Handler := class_selector_handler{Index := Idx, Controller := Self}
                Cfg.Selector.ClassSwitchedEvent.Subscribe(Handler.HandleClassSwitched)
                Cfg.StartWavesTrigger.TriggeredEvent.Subscribe(Self.HandleStartWaves)


                # ✅ PLAYER JOINED EVENT

            # ✅ PLAYER JOINED - Immediately call init + assign
    var InitializedPlayers : []player = array{}
    OnPlayerJoined(Player : player) : void =
        Print("PLAYER JOINED")
        # ✅ SKIP IF ALREADY INITIALIZED
        if (InitializedPlayers.Find[Player]):
            Print("Player already initialized, skipping")
            return
        
        set InitializedPlayers += array{Player}
        # ✅ REMOVED AUTO-ASSIGNMENT - Players must click Join Plot prop
        Print("Player joined but not auto-assigned (waiting for Join Plot interaction)")

    SpawnJoinPlotProp(Cfg:player_config):void =
        # Dispose old prop if it exists
        if (OldProp := Cfg.CurrentJoinPlotProp?):
            if (OldProp.IsValid[]):
                OldProp.Dispose()
        
        # Spawn new prop
        FixedTransform := FixTransform(Cfg.JoinPlotPropTransform)
        
        Result := SpawnProp(Cfg.JoinPlotPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
        if (NewProp := Result(0)?):
            NewProp.Show()
            set Cfg.CurrentJoinPlotProp = option{NewProp}
            Print("🔥 SPAWNED JOIN PLOT PROP - STORED")
        else:
            Print("🔥 FAILED TO SPAWN JOIN PLOT PROP!")

    InitializeAndAssignPlayer(InAgent : agent)<suspends> : void=
        Sleep(0.1)
        if (P := player[InAgent], not P.IsActive[]): 
            return
        
        var FoundConfig : ?player_config = false
        var FoundIndex : int = -1
        
        # If global AutoAssignPlot is enabled, pick first available config
        if (AutoAssignPlot?):
            for(idx := 0..PlayerConfigs.Length-1):
                if (PCfg := PlayerConfigs[idx], not FoundConfig?):
                    set FoundConfig = option{PCfg}
                    set FoundIndex = idx  # ✅ Track index here
        else:
            # Otherwise check for configs with AutoAssignClass enabled
            for(idx := 0..PlayerConfigs.Length-1):
                if (PCfg := PlayerConfigs[idx], not FoundConfig?):
                    if(PCfg.AutoAssignClass?):
                        set FoundConfig = option{PCfg}
                        set FoundIndex = idx  # ✅ Track index here
        
        # Assign to config if found
        if (SelectedConfig := FoundConfig?):
            OnClassSwitch(InAgent, SelectedConfig, FoundIndex)  # ✅ Pass index
        else:
            Print("⚠️ NO CONFIG AVAILABLE FOR AUTO-ASSIGN")

    OnPlayerLeft(Player:player):void =
        if (not Player.IsActive[]): 
            return
        Print("PLAYER LEFT: CLEANING UP")
        if (Agent := PlayerToAgent[Player]):
            Print("FOUND AGENT FOR LEAVING PLAYER")
            if (State := States[Agent]):
                # Dispose all defender props
                for (Def : State.Defenses):
                    if (Def.Prop.IsValid[]):
                        Def.Prop.Dispose()
                    if (SecondaryProp := Def.SecondaryProp?):
                        if (SecondaryProp.IsValid[]):
                            SecondaryProp.Dispose()
                    
                # Kill all enemy NPCs  
                for (Enemy : State.Enemies):
                    if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                        if (Dmg := damageable[EnemyChar]):
                            Dmg.Damage(99999.0)
                    if (HPBar := Enemy.HealthBarProp?):
                        HPBar.Dispose()
                
                # ✅ CLEANUP PLACEMENT SPOTS
                for (Spot : State.Config.DefensePlacementSpots):
                    CleanupPlacementSpot(Spot)
                
                # ✅ CLEANUP REBIRTH PROPS
                for (Prop : State.CurrentRebirthProps):
                    if (Prop.IsValid[]):
                        Prop.Dispose()
                
                # ✅ CLEANUP KING HP BAR
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Dispose()
                
                # Clean up carried defenders for this player
                var NewCarriedList : []carried_defender = array{}
                for (Carried : CarriedDefenders):
                    if (Carried.CarryingAgent <> Agent):
                        set NewCarriedList += array{Carried}
                    else:
                        if (Carried.Prop.IsValid[]):
                            Carried.Prop.Dispose()
                set CarriedDefenders = NewCarriedList
    
                # Remove UI
                if (UI := State.KingUIContainer?):
                    if (PlayerUI := GetPlayerUI[Player]):
                        PlayerUI.RemoveWidget(UI)
                if (RoundUI := State.RoundUI?):
                    if (PlayerUI := GetPlayerUI[Player]):
                        PlayerUI.RemoveWidget(RoundUI)
    
                # ✅ CLEAR BILLBOARD WHEN PLAYER LEAVES
                State.Config.KingBillboard.SetText(StringToMessage("Empty"))
    
                # Remove from States map
                var NewStates : [agent]player_state = map{}
                for (Key -> Value : States):
                    if (Key <> Agent):
                        if (set NewStates[Key] = Value) {}
                set States = NewStates

                # ✅ RE-SPAWN JOIN PLOT PROP FOR THAT CONFIG
                if (OldState := States[Agent]):
                    # ✅ MARK CONFIG AS NO LONGER OCCUPIED
                    set OldState.Config.IsOccupied = false
                    set OldState.Config.OccupiedByAgent = false
                    
                    # ✅ ENABLE THE SELECTOR AGAIN
                    OldState.Config.Selector.Enable()
                    Print("🔥 SELECTOR RE-ENABLED")
                    
                    SpawnJoinPlotProp(OldState.Config)
            
                # Remove from PlayerToAgent map   
                var NewPlayerToAgent : [player]agent = map{}
                for (Key -> Value : PlayerToAgent):
                    if (Key <> Player):
                        if (set NewPlayerToAgent[Key] = Value) {}
                set PlayerToAgent = NewPlayerToAgent
                
                Print("PLAYER CLEANUP COMPLETE")

    MakeUsernameMessage<localizes>(Plr : player) : message =
        "{Plr}"
    
    UpdateConfigBillboard(Cfg : player_config, Agent : agent) : void =
        if (P := player[Agent], P.IsActive[]):
            Cfg.KingBillboard.SetText(MakeUsernameMessage(P))
        else:
            Cfg.KingBillboard.SetText(StringToMessage("Empty"))

    DelayedTeleport(Agent : agent, Cfg : player_config)<suspends> : void =
        Sleep(0.3)
        Cfg.ConfigTeleporter.Teleport(Agent)

    InitializeEvents() : void =
        for(Event : AllEvents):
            set Event.TDController = Self
            Event.StartEventTrigger.TriggeredEvent.Subscribe(Event.StartEvent)

    ReturnRarity(RarityName : string) : ?CustomRarity =
        for(Rarity : Rarities):
            if(Rarity.Name = RarityName):
                return option{Rarity}
        return false

    CleanupPlacementSpot(Spot:defense_placement_spot):void =
        # Reset spot state
        set Spot.IsOccupied = false
        set Spot.PlacedDefender = false
        set Spot.PlacedDefenderArrayIndex = -1
        set Spot.CurrentUpgradeCost = 0.0
        
        # Reset buttons
        Spot.PlacementButton.Enable()
        Spot.UpgradeButton.Disable()

    SelectEnemyType(Cfg : player_config) : ?tuple(int, ?CustomVariant) =
        Print("⚠️ RARITIES ARRAY LENGTH: {Rarities.Length}")
        # Build an enemy pool and a parallel index pool that maps back to the original Cfg.Attackers indices
        var EnemyPool : []enemy_type = Cfg.Attackers
        var EnemyIndexPool : []int = array{}
        for (Idx := 0..Cfg.Attackers.Length - 1):
            set EnemyIndexPool += array{Idx}
        
        # If an event restricts enemies, filter both the enemies and the index mapping together
        if(CE := CurrentEvent?):
            if(AllowedEnemies := CE.OnlyAllowCertainEnemies?):
                var FilteredEnemies : []enemy_type = array{}
                var FilteredIndices : []int = array{}
                for (Idx := 0..Cfg.Attackers.Length - 1):
                    if (AllowedEnemies.Find["{Idx}"]):
                        if (Atk := Cfg.Attackers[Idx]):
                            set FilteredEnemies += array{Atk}
                            set FilteredIndices += array{Idx}
                if(FilteredEnemies.Length > 0):
                    set EnemyPool = FilteredEnemies
                    set EnemyIndexPool = FilteredIndices
                else:
                    return false
        
        # Pick rarity from the current pool
        MaybeRarity := GetRarity(EnemyPool)
        if (SelectedRarity := MaybeRarity?):
            var AvailableOriginalIdxs: []int = array{}
            
            for (PoolIdx := 0..EnemyPool.Length - 1):
                if (Enemy := EnemyPool[PoolIdx]):
                    if (Enemy.Rarity = SelectedRarity.Name):
                        if (RequiredEvent := Enemy.RequireEvent?):
                            if (TheCurrentEvent := CurrentEvent?, TheCurrentEvent.EventName = RequiredEvent):
                                if (OriginalIdx := EnemyIndexPool[PoolIdx]):
                                    set AvailableOriginalIdxs += array{OriginalIdx}
                        else:
                            if (OriginalIdx := EnemyIndexPool[PoolIdx]):
                                set AvailableOriginalIdxs += array{OriginalIdx}
            
            if (AvailableOriginalIdxs.Length > 0):
                RandomIndex := GetRandomInt(0, AvailableOriginalIdxs.Length - 1)
                if (SelectedOriginalIdx := AvailableOriginalIdxs[RandomIndex]):
                    MaybeVariant := GetVariant()
                    return option{ (SelectedOriginalIdx, MaybeVariant) }
        
        return false
        

    GetRarity(EnemyPool : []enemy_type) : ?CustomRarity =
        # Build list of rarities from enemy pool
        var RarityPoolFromEnemies : []CustomRarity = array{}
        for(Enemy : EnemyPool):
            MaybeR := ReturnRarity(Enemy.Rarity)
            if(R := MaybeR?, not RarityPoolFromEnemies.Find[R]):
                set RarityPoolFromEnemies += array{R}
        
        if(RarityPoolFromEnemies.Length <= 0):
            return false
        
        var RarityPool : []CustomRarity = RarityPoolFromEnemies
        
                # ✅ FILTER BY EVENT OR ROUND CONFIG
        if(CE := CurrentEvent?):
            # Event is active - use event's allowed rarities
            if(OnlyRar := CE.OnlyAllowCertainRarities?):
                var Tmp : []CustomRarity = array{}
                for(R : RarityPoolFromEnemies):
                    if(OnlyRar.Find[R.Name]):
                        set Tmp += array{R}
                if(Tmp.Length <= 0):
                    return false
                set RarityPool = Tmp
        else:
            # No event - filter by round config's AllowedRarities
            var CurrentRoundIndex : int = 0
            for(AgentKey -> State : States):
                set CurrentRoundIndex = State.CurrentRound
            
            # Get the round config and check AllowedRarities
            for(AgentKey -> State : States):
                if(CurrentRoundIndex >= 0, CurrentRoundIndex < State.Config.Rounds.Length):
                    if(RoundCfg := State.Config.Rounds[CurrentRoundIndex]):
                        if(RoundCfg.AllowedRarities.Length > 0):
                            # Filter to only allowed rarities for this round
                            var FilteredByRound : []CustomRarity = array{}
                            for(R : RarityPoolFromEnemies):
                                if(RoundCfg.AllowedRarities.Find[R.Name]):
                                    set FilteredByRound += array{R}
                            
                            if(FilteredByRound.Length > 0):
                                set RarityPool = FilteredByRound
                            else:
                                return false  # No matching rarities for this round
        
        # ✅ CALCULATE WEIGHTED CHANCES (with optional boost)
        var EffChances : []float = array{}
        var Total : float = 0.0
        var BoostOn : logic = false
        var BoostThreshold : float = 0.0
        
        if(CE := CurrentEvent?):
            if(BR := CE.BoostRarities?):
                set BoostOn = true
                set BoostThreshold = BR
        
        for(R : RarityPool):
            var W : float = R.Chance
            if(BoostOn?):
                if(W >= BoostThreshold):
                    set W *= 1.25
                else:
                    set W *= 0.85
            if(W < 0.0):
                set W = 0.0
            set EffChances += array{W}
            set Total += W
        
        if(Total <= 0.0):
            return false
        
        # ✅ WEIGHTED RANDOM SELECTION
        Pick := GetRandomFloat(0.0, Total)
        var Run : float = 0.0
        for(idx -> W : EffChances):
            set Run += W
            if(Pick <= Run):
                return option{RarityPool[idx]}
        
        return option{RarityPool[RarityPool.Length - 1]}

    GetVariant() : ?CustomVariant =
        var VariantPool : []CustomVariant = Variants
        if(ACurrentEvent := CurrentEvent?):
            if(NewVariantList := ACurrentEvent.OnlyAllowCertainVariants?):
                set VariantPool = array{}
                for(Vari : Variants):
                    if(NewVariantList.Find[Vari.Name]):
                        set VariantPool += array{Vari}
                if(VariantPool.Length <= 0):
                    set VariantPool = Variants
        var Weights : []float = array{}
        var TotalWeight : float = 0.0
        var HasBoost : logic = false
        var BoostThreshold : float = 0.0
        if(ACurrentEvent := CurrentEvent?):
            if(BV := ACurrentEvent.BoostVariants?):
                set HasBoost = true
                set BoostThreshold = BV
        for(V : VariantPool):
            var Base : float = V.Chance
            if(HasBoost?):
                if(Base >= BoostThreshold):
                    set Base *= 1.25
                else:
                    set Base *= 0.85
            if(Base < 0.0):
                set Base = 0.0
            set Weights += array{Base}
            set TotalWeight += Base
        if(TotalWeight <= 0.0):
            RandomIndex := GetRandomInt(0, VariantPool.Length - 1)
            return option{VariantPool[RandomIndex]}
        Pick := GetRandomFloat(0.0, TotalWeight)
        var Running : float = 0.0
        for(idx -> W : Weights):
            set Running += W
            if(Pick <= Running):
                if(VariantPool[idx].Name = "None"):
                    return false
                else:
                    return option{VariantPool[idx]}
        return option{VariantPool[0]}

    ShowRouteSelectionUI(Agent:agent, IsSwitching:logic)<suspends>:void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            Cfg := State.Config
            UIConfig := Cfg.RouteSelectionUIConfig
            
            if (IsSwitching?, State.GameRunning = true):
                Cfg.CannotSwitchDuringGameMessage.Show(Agent)
                return
            
            QuestionBlock := text_block{
                DefaultText := StringToMessage(UIConfig.QuestionText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 28.0
            }
            
            var RouteButtons : []widget = array{}
            for (RouteIdx := 0..Cfg.KingRoutes.Length - 1):
                if (Route := Cfg.KingRoutes[RouteIdx]):
                    RouteBtn := button_loud{DefaultText := StringToMessage(Route.RouteName)}
                    
                    BtnHandler := route_selection_button_handler{
                        Controller := Self,
                        Agent := Agent,
                        RouteIndex := RouteIdx
                    }
                    RouteBtn.OnClick().Subscribe(BtnHandler.OnButtonClicked)
                    
                    set RouteButtons += array{RouteBtn}
            
            var ButtonSlots : []stack_box_slot = array{}
            for (Btn : RouteButtons):
                set ButtonSlots += array{stack_box_slot{
                    Widget := Btn,
                    Padding := margin{Bottom := 10.0}
                }}
            
            ButtonStack := stack_box{
                Orientation := orientation.Vertical,
                Slots := ButtonSlots
            }
            
            Background := texture_block{
                DefaultImage := UIConfig.BackgroundTexture,
                DefaultDesiredSize := UIConfig.BackgroundSize
            }
            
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
                    }
                }
            }
            
            UICanvas := canvas{
                Slots := array{
                    canvas_slot{
                        Widget := MainPanel, Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.5}, Maximum := vector2{X:=0.5, Y:=0.5}},
                        Alignment := vector2{X := 0.5, Y := 0.5},
                        SizeToContent := true
                    }
                }
            }

            PlayerUI.AddWidget(UICanvas, player_ui_slot{InputMode := ui_input_mode.All})
            set State.RouteSelectionUICanvas = option{UICanvas}
            set State.WaitingForRouteSelection = true

    HideRouteSelectionUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            if (UI := State.RouteSelectionUICanvas?):
                PlayerUI.RemoveWidget(UI)
                set State.RouteSelectionUICanvas = false
                set State.WaitingForRouteSelection = false   

    OnRouteSelected(Agent:agent, RouteIndex:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            Print("ROUTE {RouteIndex} SELECTED")
            
            HideRouteSelectionUI(Agent)
            
            var IsSwitching : logic = false
            if (State.SelectedKingRoute >= 0):
                set IsSwitching = true
                
                if (set State.KingRouteProgress[State.SelectedKingRoute] = State.CurrentRebirthLevel) {}
                Print("SAVED ROUTE {State.SelectedKingRoute} PROGRESS: REBIRTH {State.CurrentRebirthLevel}")
                # ADD THESE LINES AFTER: if (set State.KingRouteProgress[State.SelectedKingRoute] = State.CurrentRebirthLevel) {}
                if (P := player[Agent]):
                    TDPersistenceManager.UpdateKingRouteProgress(P, State.SelectedKingRoute, State.CurrentRebirthLevel)
            
            set State.SelectedKingRoute = RouteIndex
                # ADD THIS LINE AFTER: set State.SelectedKingRoute = RouteIndex
            if (P := player[Agent]):
                TDPersistenceManager.UpdateSelectedKingRoute(P, RouteIndex)
            
            var LoadedRebirthLevel : int = 0
            if (SavedProgress := State.KingRouteProgress[RouteIndex]):
                set LoadedRebirthLevel = SavedProgress
            set State.CurrentRebirthLevel = LoadedRebirthLevel
            Print("LOADED ROUTE {RouteIndex} PROGRESS: REBIRTH {LoadedRebirthLevel}")

            # ADD THESE LINES AFTER: set State.CurrentRebirthLevel = LoadedRebirthLevel
            if (P := player[Agent]):
                TDPersistenceManager.UpdateKingRouteProgress(P, RouteIndex, LoadedRebirthLevel)
            
            if (RouteIndex >= 0, RouteIndex < Cfg.KingRoutes.Length):
                if (Route := Cfg.KingRoutes[RouteIndex]):
                    # ✅ SHRINK OLD UI IF SWITCHING
                    if (IsSwitching?):
                        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
                            if (OldUI := State.KingUIContainer?):
                                spawn{ShrinkUIOut(PlayerUI, OldUI, 0.3)}
                                Sleep(0.3)
                            set State.KingUIContainer = false
                            set State.KingHealthBar = false
                            set State.KingHealthText = false
                    
                    SpawnKingForRoute(Agent, Route)

                    if (LoadedRebirthLevel >= 0, LoadedRebirthLevel < Route.RouteRebirths.Length):
                        if (StartingRebirth := Route.RouteRebirths[LoadedRebirthLevel]):
                            for (PropIdx := 0..StartingRebirth.RebirthPropAssets.Length - 1):
                                if (PropAsset := StartingRebirth.RebirthPropAssets[PropIdx]):
                                    var PropTransform : transform = transform{}
                                    if (PropIdx < StartingRebirth.RebirthPropTransforms.Length):
                                        if (SavedTransform := StartingRebirth.RebirthPropTransforms[PropIdx]):
                                            set PropTransform = FixTransform(SavedTransform)
                                    
                                    PropResult := SpawnProp(PropAsset, PropTransform.Translation, PropTransform.Rotation)
                                    if (NewProp := PropResult(0)?):
                                        NewProp.Show()
                                        set State.CurrentRebirthProps += array{NewProp}
                    
                    if (IsSwitching?):
                        # ✅ ADD NEW UI WITH GROW ANIMATION
                        Sleep(0.1)
                        AddKingUIWithAnimation(Agent, Route.InitialKing.CharacterName, State.KingHealth, State.CurrentKingMaxHealth)
                        RespawnDefenders(Agent)

    SpawnKingForRoute(Agent:agent, Route:king_route)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            Print("SPAWNING KING FOR ROUTE")
            
            if (OldKing := State.CurrentKingProp?):
                Print("DISPOSING OLD KING")
                if (OldKing.IsValid[]):
                    AnimateDefenderScale(OldKing, 1.0, 0.0, 0.5)
                    Sleep(0.5)
                    OldKing.Dispose()
            
            var CurrentKingVariant : king_variant = king_variant{}
            var BaseHealth : float = Route.InitialKing.MaxHealth
            var KingPropAsset : creative_prop_asset = Route.InitialKing.PropAsset
            var KingScale : vector3 = vector3{X:=1.0, Y:=1.0, Z:=1.0}
            
            Print("REBIRTH LEVEL: {State.CurrentRebirthLevel}")
            if (State.CurrentRebirthLevel > 0):
                if (State.CurrentRebirthLevel <= Route.RouteRebirths.Length):
                    if (RebirthCfg := Route.RouteRebirths[State.CurrentRebirthLevel - 1]):
                        Print("USING REBIRTH VARIANT")
                        set CurrentKingVariant = RebirthCfg.KingVariant
                        set BaseHealth = Route.InitialKing.MaxHealth * CurrentKingVariant.MaxHealthMultiplier
                        set KingPropAsset = CurrentKingVariant.PropAsset
                        set KingScale = CurrentKingVariant.PropScale
            
            FixedTransform := FixTransform(Route.InitialKing.Location)
            
            Print("SPAWNING KING PROP AT: X={FixedTransform.Translation.X}, Y={FixedTransform.Translation.Y}, Z={FixedTransform.Translation.Z}")

            Result := SpawnProp(KingPropAsset, FixedTransform.Translation, FixedTransform.Rotation)
            if (NewKingProp := Result(0)?):
                Print("KING PROP SPAWNED SUCCESSFULLY")
                
                NewKingProp.Show()
                Print("KING PROP SHOWN")
                
                if(NewKingProp.TeleportTo[FixedTransform]) {}
                
                if (State.CurrentKingProp?):
                    if(NewKingProp.TeleportTo[transform{
                        Translation := FixedTransform.Translation,
                        Rotation := FixedTransform.Rotation,
                        Scale := vector3{X:=0.01, Y:=0.01, Z:=0.01}
                    }]) {}
                    Sleep(0.05)
                    AnimateDefenderScale(NewKingProp, 0.01, KingScale.X, 0.8)
                
                set State.CurrentKingProp = option{NewKingProp}
                set State.CurrentKingMaxHealth = BaseHealth
                set State.KingHealth = BaseHealth
   
                    # ✅ REPLACE WITH JUST THIS:
                    KingDefense := defense_unit{
                        Prop := NewKingProp,
                        Health := BaseHealth,
                        DefenderTypeIndex := -1,
                        CurrentVariantLevel := 0,
                        MaybeVariant := false,
                        SecondaryProp := false
                    }
                    set State.Defenses += array{KingDefense}
                
                Print("KING SPAWNED - Health: {BaseHealth}, MaxHealth: {State.CurrentKingMaxHealth}")
                UpdateKingHealthUI(State)
                
                # ✅ NEW: SPAWN KING HP BAR IF ENABLED
                if (Route.InitialKing.EnableHealthBar?):
                    # Dispose old HP bar if it exists
                    if (OldHPBar := State.KingHealthBarProp?):
                        if (OldHPBar.IsValid[]):
                            OldHPBar.Dispose()
                    
                    HPSettings := Route.InitialKing.HealthBarSettings
                    KingPos := NewKingProp.GetTransform().Translation
                    
                    # ✅ SPAWN WITH FACE-UP ROTATION
                    FaceUpRotation := MakeRotation(vector3{X:=1.0, Y:=0.0, Z:=0.0}, DegreesToRadians(-90.0))
                    
                    HPBarResult := SpawnProp(HPSettings.Prop, KingPos + vector3{Z := HPSettings.ZOffset * 1.0}, FaceUpRotation)
                    if (HPBarProp := HPBarResult(0)?):
                        HPBarProp.Show()
                        
                        # ✅ SET SCALE AFTER SPAWNING
                        InitialTransform := transform{
                            Translation := KingPos + vector3{Z := HPSettings.ZOffset * 1.0},
                            Rotation := FaceUpRotation,
                            Scale := HPSettings.PropScale  # ✅ NOW THIS WORKS
                        }
                        if (HPBarProp.TeleportTo[InitialTransform]) {}
                        
                        set State.KingHealthBarProp = option{HPBarProp}
                        spawn{FollowKingWithHPBar(NewKingProp, HPBarProp, HPSettings, State)}
                        Print("✅ KING HP BAR SPAWNED WITH SCALE: {HPSettings.PropScale}")
            else:
                Print("FAILED TO SPAWN KING PROP!")
                            
                

    ShowContinueUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            Cfg := State.Config
            UIConfig := Cfg.ContinueUIConfig
            
            # Question text
            QuestionBlock := text_block{
                DefaultText := StringToMessage(UIConfig.QuestionText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 28.0
            }
            
            # Continue button (right)
            ContinueBtn := button_loud{DefaultText := StringToMessage(UIConfig.ContinueButtonText)}
            ContinueBtn.OnClick().Subscribe(OnContinuePressed)
            
            # Stop button (left)
            StopBtn := button_loud{DefaultText := StringToMessage(UIConfig.StopButtonText)}
            StopBtn.OnClick().Subscribe(OnStopPressed)
            
            # Button row
            ButtonRow := stack_box{
                Orientation := orientation.Horizontal,
                Slots := array{
                    stack_box_slot{Widget := StopBtn, Padding := margin{Right := 20.0}},
                    stack_box_slot{Widget := ContinueBtn}
                }
            }
            
            # Background
            Background := texture_block{
                DefaultImage := UIConfig.BackgroundTexture,
                DefaultDesiredSize := UIConfig.BackgroundSize
            }
            
            # Main panel
            MainPanel := overlay{
                Slots := array{
                    overlay_slot{Widget := Background},
                    overlay_slot{
                        Widget := QuestionBlock,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Center,
                        Padding := margin{Bottom := 80.0}
                    },
                    overlay_slot{
                        Widget := ButtonRow,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Bottom,
                        Padding := margin{Bottom := 40.0}
                    }
                }
            }
            
            # Canvas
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
            set State.ContinueUICanvas = option{UICanvas}
            set State.WaitingForContinueChoice = true
    
    HideContinueUI(Agent:agent):void =
        if (State := States[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (not P.IsActive[]): 
                return
            if (UI := State.ContinueUICanvas?):
                PlayerUI.RemoveWidget(UI)
            set State.ContinueUICanvas = false
            set State.WaitingForContinueChoice = false
    
    OnContinuePressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]): 
                return  # ✅ ADD THIS LINE
            if (Agent := agent[Player], State := States[Agent]):
                Print("CONTINUE BUTTON PRESSED")
                set State.RoundLoopCount += 1
                HideContinueUI(Agent)
    
    OnStopPressed(Msg:widget_message):void =
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]): 
                return  # ✅ ADD THIS LINE
            if (Agent := agent[Player], State := States[Agent], Cfg := State.Config):
                Print("STOP BUTTON PRESSED")
                set State.GameRunning = false
                HideContinueUI(Agent)
                Cfg.WinTrigger.Trigger(Agent)

    HandlePauseToggle(Agent : agent) : void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
                # ✅ CHECK IF GAME IS RUNNING FIRST
                if (State.GameRunning = false):
                    Print("🔥 GAME NOT RUNNING - PAUSE BLOCKED")
                    Cfg.CanOnlyPauseStopDuringRoundMessage.Show(Agent)  # ✅ SHOW MESSAGE
                    return
                
                if (State.GamePaused = true):
                    # UNPAUSE - Resume game
                    Print("RESUMING GAME FROM ROUND {State.PausedAtRound}, WAVE {State.PausedAtWave}")
                    set State.GamePaused = false
                    
                    # ✅ UPDATE BUTTON TEXT
                    Cfg.PauseButton.SetInteractionText(StringToMessage("Pause Round"))
                    
                    # ✅ RESTORE ROUND UI
                    if (RoundCfg := State.Config.Rounds[State.CurrentRound]):
                        var DisplayRoundNum : int = RoundCfg.RoundNumber
                        if (State.RoundLoopCount > 0):
                            set DisplayRoundNum = RoundCfg.RoundNumber + State.RoundLoopCount
                        ShowRoundUI(Agent, DisplayRoundNum)
                else:
                    # PAUSE - Freeze game
                    Print("PAUSING GAME AT ROUND {State.CurrentRound}")
                    set State.GamePaused = true
                    set State.PausedAtRound = State.CurrentRound
                    
                    # ✅ UPDATE BUTTON TEXT
                    Cfg.PauseButton.SetInteractionText(StringToMessage("Unpause Round"))
                    
                    # ✅ SHOW PAUSED UI
                    ShowRoundUI(Agent, -1)
                    
                    # Kill all current enemies
                    for (Enemy : State.Enemies):
                        if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                            if (Dmg := damageable[EnemyChar]):
                                Dmg.Damage(99999.0)
                        if (HPBar := Enemy.HealthBarProp?):
                            HPBar.Dispose()
                    set State.Enemies = array{}
            
            
    
    HandleStopGame(Agent : agent) : void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            # ✅ CHECK IF GAME IS RUNNING FIRST
            if (State.GameRunning = false):
                Print("🔥 GAME NOT RUNNING - STOP BLOCKED")
                Cfg.CanOnlyPauseStopDuringRoundMessage.Show(Agent)  # ✅ SHOW MESSAGE
                return
            
            Print("STOPPING GAME COMPLETELY")
            set State.GameRunning = false
            set State.GamePaused = false
            set State.RoundInProgress = false

            # ✅ UPDATE BILLBOARD
            Cfg.GameStatusBillboard.SetText(StringToMessage("Start Game"))
            
            # Kill all enemies
            for (Enemy : State.Enemies):
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    if (Dmg := damageable[EnemyChar]):
                        Dmg.Damage(99999.0)
                if (HPBar := Enemy.HealthBarProp?):
                    HPBar.Dispose()
            set State.Enemies = array{}
            
            # ✅ RESET KING HEALTH AND UI
            set State.KingHealth = State.CurrentKingMaxHealth
            UpdateKingHealthUI(State)
            
            # ✅ MAKE SURE KING IS VISIBLE
            if (KingProp := State.CurrentKingProp?):
                KingProp.Show()
            
            # ✅ RESPAWN ALL DEFENDERS
            RespawnDefenders(Agent)
            
            # ✅ RESET ROUND COUNTERS
            set State.CurrentRound = 0
            set State.RoundLoopCount = 0
            set State.DefenderPurchaseCounts = map{}
            if (P := player[Agent]):
                TDPersistenceManager.ClearAllDefenderPurchaseCounts(P)
            
            HideRoundUI(Agent)
            UpdateConfigBillboard(Cfg, Agent)
            HideContinueUI(Agent)

            Cfg.PauseButton.SetInteractionText(StringToMessage("Pause Round"))

    HandleRebirth(Agent:agent, RebirthIdx:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            if (State.GameRunning = true):
                Print("CANNOT REBIRTH WHILE GAME IS RUNNING")
                if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.KingRoutes.Length):
                    if (Route := Cfg.KingRoutes[State.SelectedKingRoute]):
                        if (RebirthIdx >= 0, RebirthIdx < Route.RouteRebirths.Length):
                            if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                                RebirthCfg.CannotRebirthDuringGameMessage.Show(Agent)
                return
            
            if (State.SelectedKingRoute < 0):
                Print("NO ROUTE SELECTED - CANNOT REBIRTH")
                return
            
            if (State.SelectedKingRoute >= Cfg.KingRoutes.Length):
                Print("INVALID ROUTE INDEX")
                return
            
            if (Route := Cfg.KingRoutes[State.SelectedKingRoute]):
                if (RebirthIdx < 0):
                    Print("INVALID REBIRTH INDEX: {RebirthIdx}")
                    return
                if (RebirthIdx >= Route.RouteRebirths.Length):
                    Print("REBIRTH INDEX OUT OF BOUNDS: {RebirthIdx}")
                    return
                
                if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                    Print("ACTIVATING REBIRTH LEVEL {RebirthIdx}: {RebirthCfg.RebirthName}")
                    
                    # ✅ HIDE/DISPOSE OLD REBIRTH PROPS
                    for (OldProp : State.CurrentRebirthProps):
                        if (OldProp.IsValid[]):
                            OldProp.Hide()
                            OldProp.Dispose()
                    set State.CurrentRebirthProps = array{}
                    
                    Print("REMOVING ALL DEFENDERS...")
                    for (Def : State.Defenses):
                        if (Def.Prop.IsValid[]):
                            AnimateDefenderScale(Def.Prop, 1.0, 0.0, 0.5)
                            Def.Prop.Dispose()

                    set State.Defenses = array{}
                    
                    Print("RESETTING PLACEMENT SPOTS...")
                    # ✅ USE CLEANUP FUNCTION
                    for (Spot : Cfg.DefensePlacementSpots):
                        CleanupPlacementSpot(Spot)
                    
                    set State.SavedDefenderPlacements = map{}
                    # ADD THESE LINES AFTER: set State.SavedDefenderPlacements = map{}
                    if (P := player[Agent]):
                        TDPersistenceManager.ClearAllDefenderPlacements(P)
                    
                    Print("RESETTING PURCHASE COUNTERS...")
                    set State.DefenderPurchaseCounts = map{}
                    # ADD THESE LINES AFTER: set State.DefenderPurchaseCounts = map{}
                    if (P := player[Agent]):
                        TDPersistenceManager.ClearAllDefenderPurchaseCounts(P)
                    
                    set State.CurrentRebirthLevel = RebirthIdx

                    # ADD THESE LINES AFTER: set State.CurrentRebirthLevel = RebirthIdx
                    if (P := player[Agent]):
                        TDPersistenceManager.UpdateKingRouteProgress(P, State.SelectedKingRoute, RebirthIdx)
                    
                    Print("UPGRADING KING TO VARIANT...")
                    UpgradeKingVariant(Agent, RebirthCfg.KingVariant, Route)
                    
                    # ✅ SHOW NEW REBIRTH PROPS
                    for (PropIdx := 0..RebirthCfg.RebirthPropAssets.Length - 1):
                        if (PropAsset := RebirthCfg.RebirthPropAssets[PropIdx]):
                            var PropTransform : transform = transform{}
                            if (PropIdx < RebirthCfg.RebirthPropTransforms.Length):
                                if (SavedTransform := RebirthCfg.RebirthPropTransforms[PropIdx]):
                                    set PropTransform = FixTransform(SavedTransform)
                            
                            PropResult := SpawnProp(PropAsset, PropTransform.Translation, PropTransform.Rotation)
                            if (NewProp := PropResult(0)?):
                                NewProp.Show()
                                set State.CurrentRebirthProps += array{NewProp}
                    
                    Print("✅ REBIRTH COMPLETE! Now at level {RebirthIdx}")

    UpgradeKingVariant(Agent:agent, Variant:king_variant, Route:king_route)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            Print("UPGRADING KING TO: {Variant.VariantName}")
            
            # Get current king prop
            if (OldKingProp := State.CurrentKingProp?):
                # Hide and shrink old king
                AnimateDefenderScale(OldKingProp, 1.0, 0.0, 0.8)
                Sleep(0.8)
                OldKingProp.Hide()
                
                FixedTransform := transform{
                    Translation := Route.InitialKing.Location.Translation,
                    Rotation := Route.InitialKing.Location.Rotation,
                    Scale := Variant.PropScale
                }
                
                Result := SpawnProp(Variant.PropAsset, FixedTransform.Translation, FixedTransform.Rotation)
                if (NewKingProp := Result(0)?):
                    Print("SPAWNED NEW KING PROP")
                    
                    # Dispose old king prop
                    OldKingProp.Dispose()
                    
                    # Update state to track new king prop
                    set State.CurrentKingProp = option{NewKingProp}
                    NewKingProp.Show()
                    
                    # Set it to tiny first
                    SmallTransform := transform{
                        Translation := FixedTransform.Translation,
                        Rotation := FixedTransform.Rotation,
                        Scale := vector3{X:=0.01, Y:=0.01, Z:=0.01}
                    }
                    if(NewKingProp.TeleportTo[SmallTransform]) {}
                    
                    # Grow animation
                    AnimateDefenderScale(NewKingProp, 0.01, Variant.PropScale.X, 0.8)
                    
                    # Update king health with multiplier (using BASE health from route config)
                    NewMaxHealth := Route.InitialKing.MaxHealth * Variant.MaxHealthMultiplier
                    set State.CurrentKingMaxHealth = NewMaxHealth
                    set State.KingHealth = NewMaxHealth
                    
                    UpdateKingHealthUI(State)
                    
                    Print("✅ KING UPGRADED! New health: {NewMaxHealth}")
                else:
                    Print("❌ FAILED TO SPAWN NEW KING PROP")

    UpgradeDefender(Agent: agent, SpotIdx: int)<suspends>: void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if:
            State := States[Agent]
            Cfg := State.Config
            SpotIdx >= 0
            SpotIdx < Cfg.DefensePlacementSpots.Length
            Spot := Cfg.DefensePlacementSpots[SpotIdx]
            Spot.IsOccupied?
            DefIdx := Spot.PlacedDefenderArrayIndex
            DefIdx >= 0
            DefIdx < State.Defenses.Length
            CurrentDef := State.Defenses[DefIdx]
            DefenderType := Cfg.Defenders[CurrentDef.DefenderTypeIndex]
        then:
            Print("UPGRADE BUTTON PRESSED FOR SPOT {SpotIdx}")
            
            NextLevel := CurrentDef.CurrentVariantLevel + 1
            
            if (CurrentDef.CurrentVariantLevel < DefenderType.UpgradeVariants.Length):
                if (NextVariant := DefenderType.UpgradeVariants[CurrentDef.CurrentVariantLevel]):
                    Print("UPGRADING TO: {NextVariant.VariantName}")
    
                    # ✅ DISPOSE OLD SECONDARY PROP
                    if (OldSecondary := CurrentDef.SecondaryProp?):
                        if (OldSecondary.IsValid[]):
                            OldSecondary.Dispose()
                    
                    # ✅ SPAWN NEW SECONDARY PROP
                    FixedSpotTransform := FixTransform(Spot.Location)
                    var NewSecondaryProp : ?creative_prop = false
                    
                    if (DefenderType.HasSecondaryProp?):
                        var SecondaryAssetToUse : creative_prop_asset = DefenderType.SecondaryPropAsset
                        var SecondaryOffsetToUse : vector3 = DefenderType.SecondaryPropOffset
                        var SecondaryRotOffsetToUse : float = DefenderType.SecondaryPropRotationOffset
                        
                        if (NextVariant.UseCustomSecondaryProp?):
                            set SecondaryAssetToUse = NextVariant.SecondaryPropAsset
                            set SecondaryOffsetToUse = NextVariant.SecondaryPropOffset
                            set SecondaryRotOffsetToUse = NextVariant.SecondaryPropRotationOffset
                        
                        SecondaryPos := FixedSpotTransform.Translation + SecondaryOffsetToUse
                        var FinalSecondaryRot : rotation = FixedSpotTransform.Rotation
                        if (SecondaryRotOffsetToUse <> 0.0):
                            set FinalSecondaryRot = FixedSpotTransform.Rotation.ApplyYaw(DegreesToRadians(SecondaryRotOffsetToUse))
                        
                        SecondaryResult := SpawnProp(SecondaryAssetToUse, SecondaryPos, FinalSecondaryRot)
                        if (SecondaryProp := SecondaryResult(0)?):
                            SecondaryProp.Show()
                            set NewSecondaryProp = option{SecondaryProp}
                    
                    # Update stats
                    NewHealth := DefenderType.MaxHealth * NextVariant.HealthMultiplier
                    
                    # ✅ UPDATE DEFENSE UNIT (NO NPC)
                    if (set State.Defenses[DefIdx] = defense_unit{
                        Prop := CurrentDef.Prop,
                        Health := NewHealth,
                        DefenderTypeIndex := CurrentDef.DefenderTypeIndex,
                        CurrentVariantLevel := NextLevel,
                        MaybeVariant := CurrentDef.MaybeVariant,
                        SecondaryProp := NewSecondaryProp
                    }):
                        Print("✅ UPGRADE COMPLETE!")
                        
                        set Spot.PlacedDefender = option{State.Defenses[DefIdx]}
                        if (set State.SavedDefenderPlacements[SpotIdx] = (CurrentDef.DefenderTypeIndex, NextLevel)) {}
                        if (P := player[Agent]):
                            TDPersistenceManager.SaveDefenderPlacement(P, SpotIdx, CurrentDef.DefenderTypeIndex, NextLevel)
                        
                        # Update upgrade button
                        if (NextLevel < DefenderType.UpgradeVariants.Length):
                            NextCost := DefenderType.UpgradeCost * Pow(DefenderType.UpgradeCostMultiplier, NextLevel * 1.0)
                            set Spot.CurrentUpgradeCost = NextCost
                            var NextCostInt : int = 0
                            if (IntCost := Floor[NextCost]):
                                set NextCostInt = IntCost
                            Spot.UpgradeButton.SetInteractionText(StringToMessage("Upgrade (${NextCostInt})"))
                        else:
                            set Spot.CurrentUpgradeCost = 0.0
                            Spot.UpgradeButton.SetInteractionText(StringToMessage("Max Upgrades Reached"))

    # ✅ LOCK FUNCTIONS     
    AcquireDefenderLock(State:player_state)<suspends>:void =
        loop:
            if (State.DefenderRemovalLock = false):
                set State.DefenderRemovalLock = true
                return
            Sleep(0.01)

    ReleaseDefenderLock(State:player_state):void =
        set State.DefenderRemovalLock = false

    # ✅ LOCK FUNCTIONS
    AcquireEnemyLock(State:player_state)<suspends>:void =
        loop:
            if (State.EnemyRemovalLock = false):
                set State.EnemyRemovalLock = true
                return
            Sleep(0.01)  # Wait 10ms and try again

    ReleaseEnemyLock(State:player_state):void =
        set State.EnemyRemovalLock = false


    PlaceDefenderAtSpot(Agent:agent, CD:carried_defender, Spot:defense_placement_spot, SpotIdx:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        
        # Remove from carried list
        var NewCarriedList : []carried_defender = array{}
        for (Carried : CarriedDefenders):
            if (Carried.Prop.GetTransform().Translation <> CD.Prop.GetTransform().Translation):
                set NewCarriedList += array{Carried}
        set CarriedDefenders = NewCarriedList
        
        Sleep(0.1)
        
        if (State := States[Agent], Cfg := State.Config):
            if (CD.DefenderIndex >= 0, CD.DefenderIndex < Cfg.Defenders.Length):
                if (Defender := Cfg.Defenders[CD.DefenderIndex]):
                    FixedSpotLocation := FixTransform(Spot.Location)
                    
                    # ✅ APPLY MainPropPlacementOffset
                    FinalDefenderPos := FixedSpotLocation.Translation + Defender.MainPropPlacementOffset
                    
                    FinalDefenderTransform := transform{
                        Translation := FinalDefenderPos,
                        Rotation := FixedSpotLocation.Rotation,
                        Scale := vector3{X:=1.0, Y:=1.0, Z:=1.0}
                    }
                    
                    # ✅ TELEPORT THE CARRIED PROP TO THE SPOT WITH OFFSET
                    if (CD.Prop.IsValid[]):
                        if (CD.Prop.TeleportTo[FinalDefenderTransform]) {}
                        Print("✅ DEFENDER PROP PLACED WITH OFFSET: {Defender.MainPropPlacementOffset}")
                    
                    # ✅ SPAWN SECONDARY PROP (base/platform) IF NEEDED
                    var MaybeSecondaryProp : ?creative_prop = false
                    if (Defender.HasSecondaryProp?):
                        SecondaryPos := FixedSpotLocation.Translation + Defender.SecondaryPropOffset
                        var FinalSecondaryRot : rotation = FixedSpotLocation.Rotation
                        if (Defender.SecondaryPropRotationOffset <> 0.0):
                            set FinalSecondaryRot = FixedSpotLocation.Rotation.ApplyYaw(DegreesToRadians(Defender.SecondaryPropRotationOffset))
                        
                        SecondaryResult := SpawnProp(Defender.SecondaryPropAsset, SecondaryPos, FinalSecondaryRot)
                        if (SecondaryProp := SecondaryResult(0)?):
                            SecondaryProp.Show()
                            set MaybeSecondaryProp = option{SecondaryProp}
                            Print("✅ SPAWNED SECONDARY PROP (BASE/PLATFORM)")
                    
                    # ✅ CREATE DEFENSE UNIT (PROP ONLY, NO NPC)
                    NewDefense := defense_unit{
                        Prop := CD.Prop,
                        Health := Defender.MaxHealth, 
                        DefenderTypeIndex := CD.DefenderIndex,
                        CurrentVariantLevel := 0,
                        MaybeVariant := false,
                        SecondaryProp := MaybeSecondaryProp
                    }

                    CurrentArrayIndex := State.Defenses.Length
                    set State.Defenses += array{NewDefense}

                    if (set State.SavedDefenderPlacements[SpotIdx] = (CD.DefenderIndex, 0)) {}
                    if (P := player[Agent]):
                        TDPersistenceManager.SaveDefenderPlacement(P, SpotIdx, CD.DefenderIndex, 0)
                    
                    # ✅ UPDATE SPOT AND BUTTONS
                    set Spot.IsOccupied = true
                    set Spot.PlacedDefender = option{NewDefense}
                    set Spot.PlacedDefenderArrayIndex = CurrentArrayIndex
                    Spot.PlacementButton.Disable()
                    
                    # ✅ SET UPGRADE COST AND ENABLE UPGRADE BUTTON
                    if (Defender.UpgradeVariants.Length > 0):
                        InitialCost := Defender.UpgradeCost
                        set Spot.CurrentUpgradeCost = InitialCost
                        
                        var CostInt : int = 0
                        if (IntCost := Floor[InitialCost]):
                            set CostInt = IntCost
                        Spot.UpgradeButton.SetInteractionText(StringToMessage("Upgrade (${CostInt})"))
                        Spot.UpgradeButton.Enable()
                    else:
                        Spot.UpgradeButton.SetInteractionText(StringToMessage("No Upgrades"))
                        Spot.UpgradeButton.Disable()
                    
                    Print("✅ DEFENDER PLACEMENT COMPLETE!")

                    # Inside tower_defense_controller class
    FollowPlayerWithDefender(Prop:creative_prop, Agent:agent)<suspends> : void =
        loop:
            # Check if this prop is still being carried
            var StillCarried : logic = false
            for (Carried : CarriedDefenders):
                if (Carried.Prop.IsValid[], Prop.IsValid[]):
                    if (Carried.Prop.GetTransform().Translation = Prop.GetTransform().Translation, Carried.CarryingAgent = Agent):
                        set StillCarried = true
            
            if (StillCarried = false):
                break
            
            if (Character := Agent.GetFortCharacter[]):
                if (not Character.IsActive[]): 
                    break
                PlayerTransform := Character.GetTransform()
                NewPropPosition := PlayerTransform.Translation + PlayerTransform.Rotation.RotateVector(CarryOffset)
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

    HandleStartWaves(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            if (P := player[Agent], not P.IsActive[]): 
                return
            if (State := States[Agent], Cfg := State.Config):
                # ✅ CHECK IF GAME IS ALREADY RUNNING
                if (State.GameRunning = true):
                    Print("GAME ALREADY RUNNING, IGNORING TRIGGER")
                    Cfg.CannotStartDuringRoundMessage.Show(Agent)  # ✅ SHOW MESSAGE
                    return

                     # ✅ UPDATE BILLBOARD
                Cfg.GameStatusBillboard.SetText(StringToMessage("Game Started"))
                
                # ✅ SET THE LOCK
                set State.GameRunning = true
                set State.GamePaused = false
    
                set State.CurrentRound = 0
                set State.RoundInProgress = false
                spawn{RunRound(Agent)}
                spawn{RunDefenses(Agent)}

    RunDefenses(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent]):
            loop:
                # ✅ EXIT IF GAME STOPPED
                if (State.GameRunning = false):
                    Print("RUNDEFENSES EXITING - GAME STOPPED")
                    return
                
                # ✅ CHECK FOR PAUSE
                if (State.GamePaused = false):
                    CurrentTime := GetSimulationElapsedTime()
                    
                    for (DefenseIdx := 0..State.Defenses.Length - 1):
                        if (DefenseIdx >= 0, DefenseIdx < State.Defenses.Length, Defense := State.Defenses[DefenseIdx]):
                            # ✅ SKIP KING - IT DOESN'T SHOOT
                            if (Defense.DefenderTypeIndex <> -1):
                                if (Defender := State.Config.Defenders[Defense.DefenderTypeIndex]):
                                    if (Defense.Prop.IsValid[]):
                                        # Calculate actual stats based on variant level
                                        var FinalDamage : float = Defender.Damage
                                        var FinalRange : float = Defender.Range
                                        var FinalFireRate : float = Defender.FireRate
    
                                        if (Defense.CurrentVariantLevel > 0, Defense.CurrentVariantLevel <= Defender.UpgradeVariants.Length):
                                            if (Variant := Defender.UpgradeVariants[Defense.CurrentVariantLevel - 1]):
                                                set FinalDamage = Defender.Damage * Variant.DamageMultiplier
                                                set FinalRange = Defender.Range * Variant.RangeMultiplier
                                                set FinalFireRate = Defender.FireRate * Variant.FireRateMultiplier
                                        
                                        # CHECK IF ENOUGH TIME HAS PASSED SINCE LAST FIRE
                                        if (Defender.AttackType <> attack_type.None):
                                            var LastFire : float = 0.0
                                            if (StoredTime := State.DefenderLastFireTime[DefenseIdx]):
                                                set LastFire = StoredTime
                                        
                                            TimeSinceLastFire := CurrentTime - LastFire
                                            
                                            # ONLY FIRE IF ENOUGH TIME HAS PASSED
                                            if (TimeSinceLastFire >= FinalFireRate):
                                                DefPos := Defense.Prop.GetTransform().Translation
                                                
                                                # Find closest enemy NPC in range
                                                var ClosestEnemy : ?int = false
                                                var ClosestDistance : float = FinalRange + 1.0
                                                
                                                for (EnemyIdx := 0..State.Enemies.Length - 1):
                                                    if (EnemyIdx >= 0, EnemyIdx < State.Enemies.Length):
                                                        if (Enemy := State.Enemies[EnemyIdx]):
                                                            if (not Enemy.IsDead?):
                                                                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                                                                    EnemyPos := EnemyChar.GetTransform().Translation
                                                                    Dist := Distance(DefPos, EnemyPos)
                                                                    if (Dist <= FinalRange, Dist < ClosestDistance):
                                                                        set ClosestEnemy = option{EnemyIdx}
                                                                        set ClosestDistance = Dist
                                                
                                                # Attack closest enemy
                                                if (TargetIdx := ClosestEnemy?, TargetIdx >= 0, TargetIdx < State.Enemies.Length):
                                                    if (Enemy := State.Enemies[TargetIdx]):
                                                        if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                                                            EnemyPos := EnemyChar.GetTransform().Translation

                                                            # ✅ ROTATE DEFENDER TO FACE ENEMY - SUBTRACT 90 DEGREES
                                                            DefenderPos := Defense.Prop.GetTransform().Translation
                                                            DirectionToEnemy := vector3{
                                                                X := EnemyPos.X - DefenderPos.X,
                                                                Y := EnemyPos.Y - DefenderPos.Y,
                                                                Z := 0.0
                                                            }
                                                            if (Dir := DirectionToEnemy.MakeUnitVector[]):
                                                                Yaw := ArcTan(Dir.Y, Dir.X)
                                                                
                                                                # ✅ SUBTRACT 90 DEGREES (PI/2)
                                                                FinalYaw := Yaw - 1.5707963268  # Subtract PI/2
                                                                FacingRot := MakeRotation(vector3{X:=0.0, Y:=0.0, Z:=1.0}, FinalYaw)
                                                                
                                                                CurrentTransform := Defense.Prop.GetTransform()
                                                                if (Defense.Prop.TeleportTo[CurrentTransform.Translation, FacingRot]) {}
                                                            
                                                            # Shoot projectile logic (same as before)
                                                            Defender.ShootSound.Play()
                                                            
                                                            if (Defender.AttackType = attack_type.LightningStrike):
                                                                if (LightningCfg := Defender.LightningConfig?):
                                                                    spawn{SpawnLightningVFX(DefPos, LightningCfg)}
                                                                    SkyPos := EnemyPos + vector3{Z := LightningCfg.SkyHeight}
                                                                    TargetPosAdjusted := EnemyPos + Defender.ProjectileSpawnOffset
                                                                    ProjResult := SpawnProp(Defender.ProjectileAsset, SkyPos, rotation{})
                                                                    if (Proj := ProjResult(0)?):
                                                                        spawn{MoveProjectileSmooth(Proj, SkyPos, TargetPosAdjusted, LightningCfg.LightningSpeed, State, TargetIdx, FinalDamage, Defender)}
                                                            else:
                                                                SpawnPos := DefPos + Defender.ProjectileSpawnOffset
                                                                TargetPosAdjusted := EnemyPos + Defender.ProjectileSpawnOffset
                                                                ProjResult := SpawnProp(Defender.ProjectileAsset, SpawnPos, rotation{})
                                                                if (Proj := ProjResult(0)?):
                                                                    spawn{MoveProjectileSmooth(Proj, SpawnPos, TargetPosAdjusted, Defender.ProjectileSpeed, State, TargetIdx, FinalDamage, Defender)}
                                                            
                                                            if (set State.DefenderLastFireTime[DefenseIdx] = CurrentTime) {}
                
                Sleep(0.1)
  

    OnClassSwitch(Agent:agent, Cfg:player_config, ConfigIndex:int):void =
        if (P := player[Agent], not P.IsActive[]): 
            return

            # ✅ CHECK IF PLAYER IS ALREADY IN A CLASS
        for (CheckCfg : PlayerConfigs):
            if (CheckCfg.OccupiedByAgent? = Agent):
                Print("PLAYER ALREADY IN A CLASS - CANNOT SWITCH")
                return
        
        # ✅ CHECK IF THIS CLASS IS ALREADY OCCUPIED
        if (Cfg.IsOccupied?):
            Print("THIS CLASS IS ALREADY OCCUPIED")
            return
        
        # ✅ DISPOSE JOIN PLOT PROP WHEN PLAYER JOINS
        if (JoinProp := Cfg.CurrentJoinPlotProp?):
            Print("🔥 PROP FOUND - DISPOSING")
            JoinProp.Hide()
            JoinProp.Dispose()
            Print("🔥 PROP HIDDEN AND DISPOSED")
        else:
            Print("🔥 NO PROP TO DISPOSE")
        set Cfg.CurrentJoinPlotProp = false
        
        # ✅ MARK CONFIG AS OCCUPIED
        set Cfg.IsOccupied = true
        set Cfg.OccupiedByAgent = option{Agent}
        Print("🔥 CONFIG MARKED AS OCCUPIED")

        # ✅ DISABLE THE SELECTOR SO NO ONE ELSE CAN USE IT
        Cfg.Selector.Disable()
        Print("🔥 SELECTOR DISABLED")

        # CLEANUP OLD STATE IF IT EXISTS
        if (OldState := States[Agent]):
            Print("CLEANING UP OLD STATE FOR CLASS SWITCH")
            
            # Dispose old defenders
            for (Def : OldState.Defenses):
                if (Def.Prop.IsValid[]):
                    Def.Prop.Dispose()
            
            # Kill old enemies
            for (Enemy : OldState.Enemies):
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    if (Dmg := damageable[EnemyChar]):
                        Dmg.Damage(99999.0)
                if (HPBar := Enemy.HealthBarProp?):
                    HPBar.Dispose()
            
            # Clean up carried defenders for this player
            var NewCarriedList : []carried_defender = array{}
            for (Carried : CarriedDefenders):
                if (Carried.CarryingAgent <> Agent):
                    set NewCarriedList += array{Carried}
                else:
                    if (Carried.Prop.IsValid[]):
                        Carried.Prop.Dispose()
            set CarriedDefenders = NewCarriedList
            
            # ✅ CLEANUP PLACEMENT SPOTS
            for (Spot : OldState.Config.DefensePlacementSpots):
                CleanupPlacementSpot(Spot)
            
            # Remove UI - use agent to player conversion
            if (P := player[Agent]):
                if (PlayerUI := GetPlayerUI[P]):
                    if (UI := OldState.KingUIContainer?):
                        PlayerUI.RemoveWidget(UI)
                    if (RoundUI := OldState.RoundUI?):
                        PlayerUI.RemoveWidget(RoundUI)
        
        # NOW CREATE NEW STATE
        State := player_state{Config := Cfg}
        set State.CurrentRound = 0
        set State.RoundInProgress = false
        set State.CurrentRebirthLevel = 0
        set State.DefenderPurchaseCounts = map{}
        set State.SelectedKingRoute = -1
        set State.KingRouteProgress = map{}
        set State.KingHealth = 500.0

        # ADD THESE LINES AFTER: State := player_state{Config := Cfg}
        # Initialize persistence for this player
        if (P := player[Agent]):
            TDPersistenceManager.InitializePlayer(P)
            
            # Load saved data
            if (SavedStats := PlayerStatsMap[P]):
                # Load selected route
                set State.SelectedKingRoute = SavedStats.SelectedKingRoute
                
                # Load route progress
                for (RouteProgress : SavedStats.KingRouteProgressData):
                    if (set State.KingRouteProgress[RouteProgress.RouteIndex] = RouteProgress.RebirthLevel) {}
                
                # Load defender placements
                for (Placement : SavedStats.SavedDefenderPlacements):
                    if (set State.SavedDefenderPlacements[Placement.SpotIndex] = (Placement.DefenderTypeIndex, Placement.VariantLevel)) {}
                
                # Load defender purchase counts
                for (CountData : SavedStats.DefenderPurchaseCounts):
                    if (set State.DefenderPurchaseCounts[CountData.DefenderIndex] = CountData.Count) {}
    
        # Initialize placement spots
        for (SpotIdx := 0..Cfg.DefensePlacementSpots.Length-1):
            if (Spot := Cfg.DefensePlacementSpots[SpotIdx]):
                Spot.PlacementButton.Enable()
                Spot.UpgradeButton.Disable()
                set Spot.IsOccupied = false
                set Spot.PlacedDefender = false
                set Spot.PlacedDefenderArrayIndex = -1
                set Spot.CurrentUpgradeCost = 0.0
                
                # Subscribe to placement button
                PlaceHandler := placement_button_handler{Controller := Self, Agent := Agent, SpotIndex := SpotIdx, Config := Cfg}
                Spot.PlacementButton.InteractedWithEvent.Subscribe(PlaceHandler.OnInteracted)
    
                # Subscribe to upgrade button
                UpgradeHandler := upgrade_defender_handler{
                    Controller := Self, 
                    Agent := Agent, 
                    SpotIndex := SpotIdx
                }
                Spot.UpgradeButton.InteractedWithEvent.Subscribe(UpgradeHandler.OnInteracted)
        
        # Subscribe to purchase triggers
        for (DefIdx := 0..Cfg.Defenders.Length-1):
            if (Def := Cfg.Defenders[DefIdx]):
                Handler := purchase_defender_handler{Controller := Self, Agent := Agent, DefenderIndex := DefIdx, Config := Cfg}
                Def.PurchaseTrigger.TriggeredEvent.Subscribe(Handler.OnTriggered)

        # ✅ ADD THIS NEW SECTION - Subscribe pause/stop buttons
        PauseHandler := pause_button_handler{Controller := Self, Agent := Agent}
        Cfg.PauseButton.InteractedWithEvent.Subscribe(PauseHandler.OnInteracted)

        StopHandler := stop_button_handler{Controller := Self, Agent := Agent}
        Cfg.StopButton.InteractedWithEvent.Subscribe(StopHandler.OnInteracted)

        # Set initial button text
        Cfg.PauseButton.SetInteractionText(StringToMessage("Pause Round"))
        Cfg.StopButton.SetInteractionText(StringToMessage("Stop Rounds"))
    
        # SUBSCRIBE TO ROUTE SWITCH TRIGGER
        RouteSwitchHandler := route_switch_trigger_handler{Controller := Self, Agent := Agent}
        Cfg.RouteSwitchTrigger.TriggeredEvent.Subscribe(RouteSwitchHandler.OnTriggered)
    
        # SUBSCRIBE TO REBIRTH TRIGGERS FOR EACH ROUTE
        for (RouteIdx := 0..Cfg.KingRoutes.Length-1):
            if (Route := Cfg.KingRoutes[RouteIdx]):
                for (RebirthIdx := 0..Route.RouteRebirths.Length-1):
                    if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                        RebirthHandler := rebirth_trigger_handler{Controller := Self, Agent := Agent, RebirthIndex := RebirthIdx}
                        RebirthCfg.RebirthTrigger.TriggeredEvent.Subscribe(RebirthHandler.OnTriggered)
        
        if (set States[Agent] = State) {}
    
        # ADD THIS - Map player to agent
        if (P := player[Agent]):
            if (set PlayerToAgent[P] = Agent) {}

            # ✅ TELEPORT PLAYER TO THEIR CONFIG LOCATION
        spawn{DelayedTeleport(Agent, Cfg)}

        UpdateConfigBillboard(Cfg, Agent)

        # ✅ INITIALIZE GAME STATUS BILLBOARD
        Cfg.GameStatusBillboard.SetText(StringToMessage("Start Game"))

        
        # START ROUTE SELECTION PROCESS
        spawn{InitializeRouteSelection(Agent, ConfigIndex)}
    
    InitializeRouteSelection(Agent:agent, ConfigIndex:int)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            Print("SHOWING ROUTE SELECTION UI")
            ShowRouteSelectionUI(Agent, false)
            
            loop:
                if (State.SelectedKingRoute >= 0):
                    Print("ROUTE SELECTED: {State.SelectedKingRoute}")
                    break
                Sleep(0.5)
            
            Sleep(0.5)
            
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.KingRoutes.Length):
                if (Route := Cfg.KingRoutes[State.SelectedKingRoute]):
                    Print("ADDING KING UI")
                    AddKingUI(Agent, Route.InitialKing.CharacterName, State.KingHealth, State.CurrentKingMaxHealth)

                        # ✅ Call farm manager directly with the index
            if (FarmMgr := Cfg.FarmManager?):
                FarmMgr.OnFarmClassSwitch(Agent, ConfigIndex)

    AddKingUI(Agent:agent, KingName:string, CurrentHP:float, MaxHP:float):void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
            # Background bar (black) - WIDER
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black, 
                DefaultDesiredSize := vector2{X := 720.0, Y := 38.0}
            }
            
            # ✅ CALCULATE WIDTH SAFELY
            var HealthBarWidth : float = 710.0
            if (MaxHP > 0.0):
                set HealthBarWidth = 710.0 * Clamp(CurrentHP / MaxHP, 0.0, 1.0)

            # Health bar (green) - TALLER
            HealthBar1 := color_block{
                DefaultColor := NamedColors.Green, 
                DefaultDesiredSize := vector2{X := HealthBarWidth, Y := 30.0}
            }
            
            # King name text - ✅ BIGGER SIZE WITH SHADOW
            KingNameText := text_block{
                DefaultText := StringToMessage(KingName), 
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 55.0
            }
            # ✅ ADD SHADOW
            KingNameText.SetShadowOpacity(1.0)
            KingNameText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})
            
            # HP text
            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurrentHP], MaxHPInt := Floor[MaxHP]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText := text_block{
                DefaultText := StringToMessage(HPTextString), 
                DefaultTextColor := NamedColors.White
            }
            # ✅ ADD SHADOW TO HP TEXT TOO
            HPText.SetShadowOpacity(1.0)
            HPText.SetShadowOffset(option{vector2{X := 1.0, Y := 1.0}})
            
            # Overlay bars and HP text
            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := HealthBar1
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := HPText
            
            # Stack name above bar
            KingStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 10.0}
                        Widget := KingNameText
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay
            
            # Canvas to position at BOTTOM CENTER
            KingCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                        Offsets := margin{Left := 0.0, Top := -195.0, Right := 0.0, Bottom := 0.0}
                        Alignment := vector2{X := 0.5, Y := 1.0}
                        SizeToContent := true
                        Widget := KingStack
            
            PlayerUI.AddWidget(KingCanvas)
            
            if (State := States[Agent]):
                set State.KingHealthBar = option{HealthBar1}
                set State.KingHealthText = option{HPText}
                set State.KingUIContainer = option{KingCanvas}

    StringToMessage<localizes>(S:string):message = "{S}"

    UpdateKingHealthUI(State:player_state):void =
        if (HPBar := State.KingHealthBar?, HPText := State.KingHealthText?):
            MaxHP := State.CurrentKingMaxHealth
            CurrentHP := State.KingHealth
            
            # ✅ CHECK FOR ZERO BEFORE DIVIDING
            if (MaxHP > 0.0):
                Ratio := Clamp(CurrentHP / MaxHP, 0.0, 1.0)
                HPBar.SetDesiredSize(vector2{X := 710.0 * Ratio, Y := 30.0})
            else:
                # Fallback if MaxHP is 0
                HPBar.SetDesiredSize(vector2{X := 0.0, Y := 30.0})
            
            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurrentHP], MaxHPInt := Floor[MaxHP]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText.SetText(StringToMessage(HPTextString))

    RunRound(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        Print("🔥 RUNROUND STARTED FOR AGENT")  # ✅ ADD THIS
        if (State := States[Agent], Cfg := State.Config):
            Print("🔥 STATE AND CFG FOUND")  # ✅ ADD THIS
            loop:
                Print("🔥 PASSED PAUSE CHECK")  # ✅ ADD THIS
                # ✅ CHECK FOR STOP
                if (State.GameRunning = false):
                    Print("❌ GAME NOT RUNNING - EXITING")
                    return

                Print("🔥 GAME IS RUNNING")  # ✅ ADD THIS
                # Get current round config
                var CurrentRoundIndex : int = State.CurrentRound
                Print("🔥 CURRENT ROUND INDEX: {CurrentRoundIndex}")  # ✅ ADD THIS
                
                # ✅ CHECK IF WE'RE PAST ALL ROUNDS
                if (CurrentRoundIndex >= Cfg.Rounds.Length):
                    Print("ALL ROUNDS COMPLETE! PLAYER WINS!")
                    RespawnDefenders(Agent)
                    CleanupAllEnemyHPBars(State)
                    set State.GameRunning = false

                    # ✅ UPDATE BILLBOARD
                    Cfg.GameStatusBillboard.SetText(StringToMessage("Start Game"))
                    
                    # ✅ FIRE WIN TRIGGER
                    Cfg.WinTrigger.Trigger(Agent)
                    return
                
                if (RoundCfg := Cfg.Rounds[CurrentRoundIndex]):
                    # ✅ CALCULATE DISPLAY ROUND NUMBER
                    var DisplayRoundNum : int = RoundCfg.RoundNumber
                    if (State.RoundLoopCount > 0):
                        # In infinite mode, add the loop count to show progression
                        set DisplayRoundNum = RoundCfg.RoundNumber + State.RoundLoopCount
                    
                    ShowRoundUI(Agent, DisplayRoundNum)  # ✅ USE CALCULATED NUMBER
                    set State.RoundInProgress = true
                    
                    # ✅ CALCULATE DIFFICULTY MULTIPLIER (only if in infinite mode)
                    var DifficultyMult : float = 1.0
                    if (State.RoundLoopCount > 0):
                        set DifficultyMult = Pow(RoundCfg.InfiniteModeDifficultyMultiplier, State.RoundLoopCount * 1.0)  # ✅ USE set, NOT if()
                        Print("INFINITE MODE - LOOP {State.RoundLoopCount}, DIFFICULTY: {DifficultyMult}")
                    
                    var Wave : int = 0
                    loop:
                        if (Wave >= RoundCfg.WaveCount):
                            break
                        
                        Print("SPAWNING WAVE {Wave + 1}")
                        
                        # Debug GamePaused value
                        if (State.GamePaused = true):
                            Print("GAMEPAUSE VALUE BEFORE LOOP: TRUE")
                        else:
                            Print("GAMEPAUSE VALUE BEFORE LOOP: FALSE")
                        
                        # ✅ CHECK FOR PAUSE BEFORE EACH WAVE
                        loop:
                            if (State.GamePaused = true):
                                Print("IN PAUSE CHECK LOOP - PAUSED: TRUE")
                            else:
                                Print("IN PAUSE CHECK LOOP - PAUSED: FALSE")
                                
                            if (State.GamePaused = false):
                                Print("BREAKING FROM PAUSE LOOP")
                                break
                            Sleep(0.5)
                        
                        Print("AFTER PAUSE CHECK, STARTING SPAWN")
                        
                        # SPAWN ALL ENEMIES IN THIS WAVE AT ONCE
                        for (SpawnIdx := 0..RoundCfg.EnemiesPerWave - 1):
                            # Check if king died or game stopped
                            if (State.KingHealth <= 0.0):
                                HandleKingDeath(Agent)
                                return
                            
                            if (State.GameRunning = false):
                                return
                            
                            # SELECT ENEMY TYPE USING EVENT SYSTEM
                            MaybeSelected := SelectEnemyType(Cfg)
                            if(Selected := MaybeSelected?):
                                TypeIdx := Selected(0)
                                MaybeVariant := Selected(1)
                                
                                if:
                                    TypeIdx >= 0
                                    TypeIdx < Cfg.Attackers.Length
                                    Atk := Cfg.Attackers[TypeIdx]
                                then:
                                    # FIND THE CORRECT NPC SPAWNER AND ANIMATIONS FOR VARIANT
                                    var SpawnerToUse : npc_spawner_device = Atk.NPCDefinition
                                    var WalkAnimToUse : ?animation_sequence = Atk.WalkAnimation
                                    var AttackAnimToUse : ?animation_sequence = Atk.AttackAnimation
                                    
                                    if(Variant := MaybeVariant?):
                                        for(VNS : Atk.VariantNPCSpawners):
                                            if(VNS.VariantName = Variant.Name):
                                                set SpawnerToUse = VNS.NPCSpawner
                                                set WalkAnimToUse = VNS.WalkAnimation
                                                set AttackAnimToUse = VNS.AttackAnimation
                                    
                                    # SPAWN THE CORRECT NPC
                                    SpawnerToUse.Spawn()
                                    SpawnedAgent := SpawnerToUse.SpawnedEvent.Await()


                                    # ✅ FIX: WAIT FOR NPC TO FULLY INITIALIZE
                                    Sleep(0.15)
                                    # TELEPORT TO SPAWN POSITION
                                    if (EnemyChar := SpawnedAgent.GetFortCharacter[]):
                                        if (Cfg.EnemySpawnTransforms.Length > 0):
                                            RandomSpawnIdx := GetRandomInt(0, Cfg.EnemySpawnTransforms.Length - 1)
                                            if (SpawnTransform := Cfg.EnemySpawnTransforms[RandomSpawnIdx]):
                                                FixedSpawnTransform := FixTransform(SpawnTransform)

                                                # ✅ FIX: ADD RANDOM OFFSET TO PREVENT COLLISION
                                                OffsetX := GetRandomFloat(-80.0, 80.0)
                                                OffsetY := GetRandomFloat(-80.0, 80.0)
                                                AdjustedPos := vector3{
                                                    X := FixedSpawnTransform.Translation.X + OffsetX,
                                                    Y := FixedSpawnTransform.Translation.Y + OffsetY,
                                                    Z := FixedSpawnTransform.Translation.Z
                                                }

                                                # ✅ FIX: USE OFFSET POSITION
                                                if (EnemyChar.TeleportTo[AdjustedPos, FixedSpawnTransform.Rotation]) {}
                                                Sleep(0.1)
                                    
                                    # SETUP NPC BEHAVIOR
                                    EnemyID := State.Enemies.Length
                                    
                                    
                                    # SPAWN HEALTH BAR IF ENABLED
                                    var MaybeHPBar : ?creative_prop = false
                                    
                                    if (Atk.EnableHealthBar?):
                                        if (EnemyChar := SpawnedAgent.GetFortCharacter[]):
                                            HPSettings := Atk.HealthBarSettings
                                            EnemyPos := EnemyChar.GetTransform().Translation
                                            HPBarTransform := transform{
                                                Translation := EnemyPos + vector3{Z := HPSettings.ZOffset * 1.0},
                                                Rotation := HPSettings.PropRotation,
                                                Scale := HPSettings.PropScale
                                            }
                                            HPBarResult := SpawnProp(HPSettings.Prop, HPBarTransform.Translation, HPBarTransform.Rotation)
                                            if (HPBarProp := HPBarResult(0)?):
                                                set MaybeHPBar = option{HPBarProp}
                                                HPBarProp.Show()
                                    
                                    # APPLY VARIANT MULTIPLIERS
                                    var HealthMult : float = 1.0
                                    var DamageMult : float = 1.0
                                    if(Variant := MaybeVariant?):
                                        set HealthMult *= Variant.HealthMultiplier
                                        set DamageMult *= Variant.DamageMultiplier
                                    
                                    # CALCULATE FINAL STATS (DIFFICULTY + VARIANT)
                                    ScaledHealth := Atk.MaxHealth * DifficultyMult * HealthMult
                                    ScaledDmg := Atk.Damage * DifficultyMult * DamageMult

                                    # ADD TO ENEMIES ARRAY
                                    set State.Enemies = State.Enemies + array{enemy_unit{
                                        ID := EnemyID, 
                                        Agent := SpawnedAgent,
                                        Health := ScaledHealth,
                                        AttackerIndex := TypeIdx,
                                        IsAttacking := false,
                                        HealthBarProp := MaybeHPBar,
                                        IsDead := false,
                                        ScaledDamage := ScaledDmg,
                                        MaybeVariant := MaybeVariant
                                    }}
                                    
                                    # UPDATE HEALTH BAR VISUAL
                                    UpdateHealthBarVisual(State, EnemyID)

                                    spawn{MoveEnemyAlongPath(SpawnedAgent, EnemyID, Agent)}
                        
                        # NOW WAIT FOR THIS WAVE TO DIE BEFORE SPAWNING NEXT WAVE
                        Print("WAITING FOR WAVE {Wave + 1} TO DIE")
                        loop:
                            if (State.GameRunning = false):
                                return
                            
                            # Count living enemies
                            var LivingCount : int = 0
                            for (Enemy : State.Enemies):
                                if (not Enemy.IsDead?):
                                    set LivingCount += 1
                            
                            if (LivingCount = 0):
                                Print("WAVE {Wave + 1} COMPLETE!")
                                break
                            Sleep(0.5)
                        set Wave += 1

                    # ALL WAVES DONE - ROUND WON!
                    Print("ROUND {RoundCfg.RoundNumber} COMPLETE!")
                    set State.RoundInProgress = false
                    HideRoundUI(Agent)
                    RoundCfg.OnRoundCompleteDevice.Trigger(Agent)
                    CleanupAllEnemyHPBars(State)
                    
                    # ✅ CHECK IF THIS IS A SPECIAL ROUND
                    if (RoundCfg.IsLastRound?):
                        if (RoundCfg.ContinueToInfiniteMode?):
                            # SHOW UI AND WAIT FOR CHOICE
                            Print("LAST ROUND COMPLETE - SHOWING CONTINUE UI")
                            ShowContinueUI(Agent)
                            
                            # Wait for player choice
                            loop:
                                if (State.GameRunning = false):
                                    return
                                if (State.WaitingForContinueChoice = false):
                                    # Choice was made
                                    if (State.RoundLoopCount > 0):
                                        Print("PLAYER CHOSE CONTINUE - RESTARTING ROUND WITH INCREASED DIFFICULTY")
                                    break
                                Sleep(0.5)
                        else:
                            # Just stop the game, player won!
                            Print("FINAL ROUND COMPLETE - GAME WON!")
                            set State.GameRunning = false
                            Cfg.WinTrigger.Trigger(Agent)
                            return
                    else:
                        # Normal round, just move to next
                        set State.CurrentRound += 1
                    
                    Sleep(3.0)

    CleanupAllEnemyHPBars(State:player_state):void =
        Print("CLEANING UP ALL ENEMY HP BARS")
        for (Enemy : State.Enemies):
            if (HPBar := Enemy.HealthBarProp?):
                if (HPBar.IsValid[]):
                    HPBar.Dispose()
        
        # Clear the enemies array since rounds are done
        set State.Enemies = array{}

    ShowRoundUI(Agent:agent, RoundNum:int):void =
        # ✅ HIDE OLD ROUND UI FIRST IF IT EXISTS
        if (State := States[Agent]):
            if (OldUI := State.RoundUI?):
                if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
                    PlayerUI.RemoveWidget(OldUI)
            set State.RoundUI = false
            set State.RoundText = false
        
        if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
            # ✅ CHOOSE TEXT BASED ON ROUND NUMBER
            var DisplayText : string = "Round {RoundNum}"
            if (RoundNum = -1):
                set DisplayText = "Paused"
            
            # ✅ BIGGER TEXT WITH SHADOW
            RoundText := text_block{
                DefaultText := StringToMessage(DisplayText),
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 62.0  # ✅ INCREASED FROM 32.0
            }
            # ✅ SET SHADOW USING METHODS (not in constructor)
            RoundText.SetShadowOpacity(1.0)  # ✅ FULL OPACITY
            RoundText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})  # ✅ 2px OFFSET
            
            # ✅ WHITE BORDER (OUTER LAYER)
            WhiteBorder := color_block{
                DefaultColor := NamedColors.White,
                DefaultDesiredSize := vector2{X := 300.0, Y := 90.0}  # ✅ BIGGER TO FIT NEW SIZE
            }
            
            # ✅ GREEN BACKGROUND (INNER LAYER)
            GreenBackground := color_block{
                DefaultColor := NamedColors.Green,
                DefaultDesiredSize := vector2{X := 285.0, Y := 75.0}  # ✅ SMALLER THAN BORDER
            }
            
            # ✅ LAYER: WHITE BORDER → GREEN BG → TEXT
            RoundOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := WhiteBorder}  # ✅ BOTTOM LAYER (WHITE)
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := GreenBackground  # ✅ MIDDLE LAYER (GREEN)
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := RoundText  # ✅ TOP LAYER (TEXT)
            
            RoundCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X:=0.5, Y:=0.0}, Maximum := vector2{X:=0.5, Y:=0.0}}
                        Offsets := margin{Top := 50.0}
                        Alignment := vector2{X := 0.5, Y := 0.0}
                        SizeToContent := true
                        Widget := RoundOverlay
            
            PlayerUI.AddWidget(RoundCanvas)
            if (State := States[Agent]):
                set State.RoundUI = option{RoundCanvas}
                set State.RoundText = option{RoundText}
    
    HideRoundUI(Agent:agent):void =
        if:
            State := States[Agent]
            UI := State.RoundUI?
            P := player[Agent]
            PlayerUI := GetPlayerUI[P]
        then:
            PlayerUI.RemoveWidget(UI)
            set State.RoundUI = false
    
    HandleKingDeath(Agent:agent)<suspends>:void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            # Get current route
            if (State.SelectedKingRoute < 0, State.SelectedKingRoute >= Cfg.KingRoutes.Length):
                Print("❌ NO VALID ROUTE SELECTED")
                return
            
            if (Route := Cfg.KingRoutes[State.SelectedKingRoute]):
                # ✅ REMOVE KING FROM DEFENSES ARRAY
                var NewDefenses : []defense_unit = array{}
                for (Def : State.Defenses):
                    if (Def.DefenderTypeIndex <> -1):  # Keep all except king
                        set NewDefenses += array{Def}

                set State.Defenses = NewDefenses
                
                # Kill all NPCs
                for (Enemy : State.Enemies):
                    if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                        if (Dmg := damageable[EnemyChar]):
                            Dmg.Damage(99999.0)
                
                # Clean up enemies array
                set State.Enemies = array{}
                
                # ✅ HIDE KING PROP
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingProp.Hide()
                        Print("🔥 KING HIDDEN ON DEATH")
                
                # ✅ HIDE KING HP BAR
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Hide()
                        Print("🔥 KING HP BAR HIDDEN ON DEATH")
    
                # Spawn death animation and prop
                DeathCfg := Cfg.KingDeathConfig
                
                var AnimPos : vector3 = Route.InitialKing.Location.Translation + DeathCfg.DeathAnimationOffset
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        set AnimPos = KingProp.GetTransform().Translation + DeathCfg.DeathAnimationOffset
                
                AnimResult := SpawnProp(DeathCfg.DeathAnimationProp, AnimPos, rotation{})
                if (AnimProp := AnimResult(0)?):
                    AnimProp.Show()
                    spawn{SpawnKingDeathAnimation(AnimProp, DeathCfg.DeathAnimationDuration)}
                
                var DeathPos : vector3 = Route.InitialKing.Location.Translation + DeathCfg.DeathPropOffset
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        set DeathPos = KingProp.GetTransform().Translation + DeathCfg.DeathPropOffset
                
                DeathResult := SpawnProp(DeathCfg.DeathProp, DeathPos, rotation{})
                if (DeathProp := DeathResult(0)?):
                    DeathProp.Show()
                    spawn{HideDeathPropAfterDelay(DeathProp, DeathCfg.DeathPropDuration)}
                
                # Wait for death animation to finish
                Sleep(DeathCfg.DeathPropDuration)
                
                # ✅ RE-SHOW KING PROP
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingTransform := FixTransform(Route.InitialKing.Location)
                        if (KingProp.TeleportTo[KingTransform]) {}
                        KingProp.Show()
                        Print("🔥 KING SHOWN AFTER RESPAWN")
    
                # ✅ RE-SHOW KING HP BAR
                if (KingHPBar := State.KingHealthBarProp?):
                    if (KingHPBar.IsValid[]):
                        KingHPBar.Show()
                        Print("🔥 KING HP BAR SHOWN AFTER RESPAWN")
    
                # Reset king health
                set State.KingHealth = State.CurrentKingMaxHealth
                UpdateKingHealthUI(State)
    
                # ✅ RE-ADD KING TO DEFENSES ARRAY
                if (KingProp := State.CurrentKingProp?):
                    if (KingProp.IsValid[]):
                        KingDefense := defense_unit{
                            Prop := KingProp,
                            Health := State.CurrentKingMaxHealth,
                            DefenderTypeIndex := -1,
                            CurrentVariantLevel := 0,
                            MaybeVariant := false,
                            SecondaryProp := false  # ✅ ADD THIS
                        }
                        set State.Defenses += array{KingDefense}
                        Print("🔥 KING RE-ADDED TO DEFENSES ARRAY - Length now: {State.Defenses.Length}")
    
                # Respawn defenders
                RespawnDefenders(Agent)
                
                # Fire fail trigger
                if (RoundCfg := Cfg.Rounds[State.CurrentRound]):
                    RoundCfg.OnRoundFailDevice.Trigger(Agent)
                
                # Reset round progress
                set State.CurrentRound = 0
                set State.RoundLoopCount = 0
                set State.DefenderPurchaseCounts = map{}
                
                set State.RoundInProgress = false
                set State.GameRunning = false

                # ✅ UPDATE BILLBOARD
                Cfg.GameStatusBillboard.SetText(StringToMessage("Start Game"))
                HideRoundUI(Agent)

    HideDeathPropAfterDelay(DeathProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (DeathProp.IsValid[]):
            DeathProp.Hide()
            DeathProp.Dispose()
    
    RespawnDefenders(Agent:agent):void =
        if (P := player[Agent], not P.IsActive[]): 
            return
        if (State := States[Agent], Cfg := State.Config):
            # Clear current defenses BUT KEEP KING
            for (Def : State.Defenses):
                if (Def.DefenderTypeIndex <> -1):
                    if (Def.Prop.IsValid[]):
                        Def.Prop.Dispose()
                    
                    if (SecondaryProp := Def.SecondaryProp?):
                        if (SecondaryProp.IsValid[]):
                            SecondaryProp.Dispose()
            
            # ✅ KEEP KING IN ARRAY
            var NewDefenses : []defense_unit = array{}
            for (Def : State.Defenses):
                if (Def.DefenderTypeIndex = -1):  # Keep king
                    set NewDefenses += array{Def}
            set State.Defenses = NewDefenses
            
            # ✅ RESPAWN SAVED DEFENDERS AS PROPS
            for (SpotIdx -> DefenderData : State.SavedDefenderPlacements):
                DefenderIdx := DefenderData(0)
                VariantLevel := DefenderData(1)
    
                if:
                    SpotIdx >= 0
                    SpotIdx < Cfg.DefensePlacementSpots.Length
                    DefenderIdx >= 0
                    DefenderIdx < Cfg.Defenders.Length
                    Spot := Cfg.DefensePlacementSpots[SpotIdx]
                    Defender := Cfg.Defenders[DefenderIdx]
                then:
                    # Determine which prop to spawn based on variant level
                    var PropToSpawn : creative_prop_asset = Defender.PropAsset
                    var HealthMultiplier : float = 1.0
                    
                    if (VariantLevel > 0, VariantLevel <= Defender.UpgradeVariants.Length):
                        if (Variant := Defender.UpgradeVariants[VariantLevel - 1]):
                            set PropToSpawn = Variant.PropAsset
                            set HealthMultiplier = Variant.HealthMultiplier
                    
                    # Spawn the main defender prop
                    FixedSpotTransform := FixTransform(Spot.Location)
                    Result := SpawnProp(PropToSpawn, FixedSpotTransform.Translation, FixedSpotTransform.Rotation)
                    if (SpawnedProp := Result(0)?):
                        SpawnedProp.Show()
                        
                        # ✅ SPAWN SECONDARY PROP IF NEEDED
                        var MaybeSecondaryProp : ?creative_prop = false
                        if (Defender.HasSecondaryProp?):
                            var SecondaryAssetToUse : creative_prop_asset = Defender.SecondaryPropAsset
                            var SecondaryOffsetToUse : vector3 = Defender.SecondaryPropOffset
                            var SecondaryRotOffsetToUse : float = Defender.SecondaryPropRotationOffset
                            
                            # Check if variant overrides secondary prop
                            if (VariantLevel > 0, VariantLevel <= Defender.UpgradeVariants.Length):
                                if (Variant := Defender.UpgradeVariants[VariantLevel - 1]):
                                    if (Variant.UseCustomSecondaryProp?):
                                        set SecondaryAssetToUse = Variant.SecondaryPropAsset
                                        set SecondaryOffsetToUse = Variant.SecondaryPropOffset
                                        set SecondaryRotOffsetToUse = Variant.SecondaryPropRotationOffset
                            
                            SecondaryPos := FixedSpotTransform.Translation + SecondaryOffsetToUse
                            var FinalSecondaryRot : rotation = FixedSpotTransform.Rotation
                            if (SecondaryRotOffsetToUse <> 0.0):
                                set FinalSecondaryRot = FixedSpotTransform.Rotation.ApplyYaw(DegreesToRadians(SecondaryRotOffsetToUse))
                            
                            SecondaryResult := SpawnProp(SecondaryAssetToUse, SecondaryPos, FinalSecondaryRot)
                            if (SecondaryProp := SecondaryResult(0)?):
                                SecondaryProp.Show()
                                set MaybeSecondaryProp = option{SecondaryProp}
                        
                        # Calculate health
                        FinalHealth := Defender.MaxHealth * HealthMultiplier
                        
                        # ✅ CREATE DEFENSE UNIT (PROPS ONLY)
                        NewDefense := defense_unit{
                            Prop := SpawnedProp, 
                            Health := FinalHealth, 
                            DefenderTypeIndex := DefenderIdx,
                            CurrentVariantLevel := VariantLevel,
                            MaybeVariant := false,
                            SecondaryProp := MaybeSecondaryProp
                        }
                        CurrentArrayIndex := State.Defenses.Length
                        set State.Defenses += array{NewDefense}
                        
                        # Update spot
                        set Spot.IsOccupied = true
                        set Spot.PlacedDefender = option{NewDefense}
                        set Spot.PlacedDefenderArrayIndex = CurrentArrayIndex
                        
                        # Set upgrade cost
                        if (VariantLevel < Defender.UpgradeVariants.Length):
                            NextCost := Defender.UpgradeCost * Pow(Defender.UpgradeCostMultiplier, VariantLevel * 1.0)
                            set Spot.CurrentUpgradeCost = NextCost
                            
                            var CostInt : int = 0
                            if (IntCost := Floor[NextCost]):
                                set CostInt = IntCost
                            Spot.UpgradeButton.SetInteractionText(StringToMessage("Upgrade (${CostInt})"))
                            Spot.UpgradeButton.Enable()
                        else:
                            set Spot.CurrentUpgradeCost = 0.0
                            Spot.UpgradeButton.SetInteractionText(StringToMessage("Max Upgrades Reached"))
                            Spot.UpgradeButton.Enable()

    

    UpdateHealthBarVisual(State:player_state, EnemyID:int):void =
        if:
            EnemyID >= 0
            EnemyID < State.Enemies.Length
            Unit := State.Enemies[EnemyID]
            HPBar := Unit.HealthBarProp?
            Atk := State.Config.Attackers[Unit.AttackerIndex]
        then:
            # ✅ CHECK FOR ZERO BEFORE DIVIDING
            var Percent : float = 0.0
            if (Atk.MaxHealth > 0.0):
                set Percent = Clamp(Unit.Health / Atk.MaxHealth, 0.0, 1.0) * 100.0
            
            HealthBarMaterial := SimulatorAssets.HealthBar.M_HP_Bar{}
            set HealthBarMaterial.HealthPercent = Percent
            HPBar.SetMaterial(HealthBarMaterial, ?Index := Atk.HealthBarSettings.MaterialIndex)

    # ✅ NEW: Dynamically find the next valid defender to attack (closest first)
    FindNextDefenderToAttack(State:player_state, EnemyChar:fort_character) : ?tuple(int, defense_unit) =
        if (not EnemyChar.IsActive[]):
            return false
        
        EnemyPos := EnemyChar.GetTransform().Translation
        
        # Find closest alive defender
        var ClosestDefIdx : int = -1
        var ClosestDist : float = 999999.0
        var ClosestDef : ?defense_unit = false
        
        for (DefIdx := 0..State.Defenses.Length - 1):
            if (DefIdx >= 0, DefIdx < State.Defenses.Length):
                if (Def := State.Defenses[DefIdx]):
                    if (Def.Prop.IsValid[], Def.Health > 0.0):
                        DefPos := Def.Prop.GetTransform().Translation
                        Dist := Distance(EnemyPos, DefPos)
                        
                        if (Dist < ClosestDist):
                            set ClosestDefIdx = DefIdx
                            set ClosestDist = Dist
                            set ClosestDef = option{Def}
        
        # Return the closest defender if found
        if (Def := ClosestDef?, ClosestDefIdx >= 0):
            return option{(ClosestDefIdx, Def)}
        
        return false

    # ✅ NEW: ISOLATED ATTACK FUNCTION - Each defender gets its own complete attack context
    AttackSingleDefender(OwnerAgent:agent, EnemyAgent:agent, EnemyID:int, DefIdx:int, State:player_state, Nav:navigatable, EnemyChar:fort_character, Anim:play_animation_controller)<suspends>:void =
        if (OP := player[OwnerAgent], not OP.IsActive[]): 
            return
        # Verify defender still exists
        if (DefIdx < 0 or DefIdx >= State.Defenses.Length):
            return
        
        if (Def := State.Defenses[DefIdx]):
            if (not Def.Prop.IsValid[] or Def.Health <= 0.0):
                return
            
            DefPos := Def.Prop.GetTransform().Translation
            var TargetPos : vector3 = DefPos

            # Calculate attack position (same logic as before)
            if (Def.DefenderTypeIndex = -1):
                if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.KingRoutes.Length):
                    if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                        if (Route.InitialKing.AttackTransforms.Length > 0):
                            RandomAttackIdx := GetRandomInt(0, Route.InitialKing.AttackTransforms.Length - 1)
                            if (AttackTransform := Route.InitialKing.AttackTransforms[RandomAttackIdx]):
                                FixedKingAttack := FixTransform(AttackTransform)
                                set TargetPos = vector3{
                                    X := FixedKingAttack.Translation.X,
                                    Y := FixedKingAttack.Translation.Y,
                                    Z := DefPos.Z
                                }
            else:
                var FoundAttackPos : logic = false
                for (SpotIdx := 0..State.Config.DefensePlacementSpots.Length - 1):
                    if (not FoundAttackPos?):
                        if (Spot := State.Config.DefensePlacementSpots[SpotIdx]):
                            if (Spot.PlacedDefenderArrayIndex = DefIdx):
                                if (Spot.AttackTransforms.Length > 0):
                                    RandomAttackIdx := GetRandomInt(0, Spot.AttackTransforms.Length - 1)
                                    if (AttackTransformFromSpot := Spot.AttackTransforms[RandomAttackIdx]):
                                        FixedAttack := FixTransform(AttackTransformFromSpot)
                                        set TargetPos = FixedAttack.Translation
                                        set FoundAttackPos = true
                
                if (FoundAttackPos = false):
                    Radius := 300.0
                    RandomAngle := GetRandomFloat(0.0, 6.28318530718)
                    OffsetX1 := Cos(RandomAngle) * Radius
                    OffsetY1 := Sin(RandomAngle) * Radius
                    set TargetPos = vector3{
                        X := DefPos.X + OffsetX1,
                        Y := DefPos.Y + OffsetY1,
                        Z := DefPos.Z
                    }

            # Apply random offset
            OffsetX := GetRandomFloat(-35.0, 35.0)
            OffsetY := GetRandomFloat(-35.0, 35.0)
            set TargetPos = vector3{X := TargetPos.X + OffsetX, Y := TargetPos.Y + OffsetY, Z := TargetPos.Z}

            Print("🚶 [ID:{EnemyID}] NAVIGATING TO DEFENDER {DefIdx}")
            
            # Navigation loop (same as before)
            var NavCompleted : logic = false
            loop:
                if (NavCompleted?):
                    break
                    
                if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                    if (CheckUnit := State.Enemies[EnemyID], CheckAtk := State.Config.Attackers[CheckUnit.AttackerIndex]):
                        BaseSpeedMultiplier := Clamp(CheckAtk.MovementSpeed / 100.0, 0.5, 2.0)
                        CurrentTime := GetSimulationElapsedTime()
                        
                        if (CheckUnit.FrozenUntil > CurrentTime):
                            if (CheckUnit.CurrentSpeedMultiplier <= 0.01):
                                Print("🧊 [ID:{EnemyID}] FROZEN - WAITING")
                                TimeRemaining := CheckUnit.FrozenUntil - CurrentTime
                                Sleep(TimeRemaining)
                                
                                if (set State.Enemies[EnemyID] = enemy_unit{
                                    ID := CheckUnit.ID,
                                    Agent := CheckUnit.Agent,
                                    Health := CheckUnit.Health,
                                    AttackerIndex := CheckUnit.AttackerIndex,
                                    IsAttacking := CheckUnit.IsAttacking,
                                    HealthBarProp := CheckUnit.HealthBarProp,
                                    IsDead := CheckUnit.IsDead,
                                    ScaledDamage := CheckUnit.ScaledDamage,
                                    MaybeVariant := CheckUnit.MaybeVariant,
                                    FrozenUntil := 0.0,
                                    CurrentSpeedMultiplier := 1.0
                                }) {}
                                Nav.SetMovementSpeedMultiplier(BaseSpeedMultiplier)
                                Print("♻️ [ID:{EnemyID}] UNFROZEN - RESUMING")
                            else:
                                SpeedMultiplier := Clamp(BaseSpeedMultiplier * CheckUnit.CurrentSpeedMultiplier, 0.5, 2.0)
                                Nav.SetMovementSpeedMultiplier(SpeedMultiplier)
                                Print("🐌 [ID:{EnemyID}] SLOWED - Speed: {SpeedMultiplier}")
                        else:
                            if (CheckUnit.CurrentSpeedMultiplier < 1.0):
                                if (set State.Enemies[EnemyID] = enemy_unit{
                                    ID := CheckUnit.ID,
                                    Agent := CheckUnit.Agent,
                                    Health := CheckUnit.Health,
                                    AttackerIndex := CheckUnit.AttackerIndex,
                                    IsAttacking := CheckUnit.IsAttacking,
                                    HealthBarProp := CheckUnit.HealthBarProp,
                                    IsDead := CheckUnit.IsDead,
                                    ScaledDamage := CheckUnit.ScaledDamage,
                                    MaybeVariant := CheckUnit.MaybeVariant,
                                    FrozenUntil := 0.0,
                                    CurrentSpeedMultiplier := 1.0
                                }) {}
                            Nav.SetMovementSpeedMultiplier(BaseSpeedMultiplier)
                
                CurrentPos := EnemyChar.GetTransform().Translation
                DistToTarget := Distance(CurrentPos, TargetPos)
                if (DistToTarget <= 50.0):
                    Print("✅ [ID:{EnemyID}] ALREADY AT DEFENDER")
                    set NavCompleted = true
                    break
                
                NavTarget := MakeNavigationTarget(TargetPos)
                race:
                    block:
                        Nav.NavigateTo(NavTarget, ?ReachRadius := 50.0)
                        Print("✅ [ID:{EnemyID}] NAVIGATION COMPLETED")
                        set NavCompleted = true
                    block:
                        loop:
                            Sleep(0.1)
                            if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                                if (MonitorUnit := State.Enemies[EnemyID]):
                                    CurrentTime := GetSimulationElapsedTime()
                                    if (MonitorUnit.FrozenUntil > CurrentTime, MonitorUnit.CurrentSpeedMultiplier <= 0.01):
                                        Print("🧊 [ID:{EnemyID}] FROZE DURING NAV - CANCELING")
                                        Nav.StopNavigation()
                                        break

            # Rotate to face defender
            if (Def.Prop.IsValid[]):
                DefenderPos := Def.Prop.GetTransform().Translation
                NPCPos1 := EnemyChar.GetTransform().Translation
                DirectionToDefender := vector3{
                    X := DefenderPos.X - NPCPos1.X,
                    Y := DefenderPos.Y - NPCPos1.Y,
                    Z := 0.0
                }
                if (Dir := DirectionToDefender.MakeUnitVector[]):
                    Yaw := ArcTan(Dir.Y, Dir.X)
                    FacingRot := MakeRotation(vector3{X:=0.0, Y:=0.0, Z:=1.0}, Yaw)
                    if (EnemyChar.TeleportTo[NPCPos1, FacingRot]) {}

            Print("⚔️ [ID:{EnemyID}] STARTING ATTACK LOOP ON DEFENDER {DefIdx}")

            # ---- Precompute Attack Animation (Before Loop) ----

            var AttackAnimToUse : ?animation_sequence = false
            if (Unit := State.Enemies[EnemyID]):
                if (Atk := State.Config.Attackers[Unit.AttackerIndex]):
                    set AttackAnimToUse = Atk.AttackAnimation
                    if(Variant := Unit.MaybeVariant?):
                        for(VNS : Atk.VariantNPCSpawners):
                            if(VNS.VariantName = Variant.Name):
                                if(VarAnim := VNS.AttackAnimation?):
                                    set AttackAnimToUse = option{VarAnim}

            # ✅ ATTACK LOOP - COMPLETELY ISOLATED PER DEFENDER
            var AnimationStarted : logic = false
            loop:
                if (EnemyID < 0 or EnemyID >= State.Enemies.Length):
                    return
                
                if (Unit := State.Enemies[EnemyID]):
                    if (Unit.IsDead? or Unit.Health <= 0.0):
                        if (HPBar := Unit.HealthBarProp?):
                            HPBar.Dispose()
                        return
                else:
                    return
                
                
                # Attack logic
                if (DefIdx >= 0 and DefIdx < State.Defenses.Length):
                    if (CurrentDef := State.Defenses[DefIdx]):
                        if (Unit := State.Enemies[EnemyID]):
                            if (Atk := State.Config.Attackers[Unit.AttackerIndex]):
                                Atk.AttackSound.Play()
                                
                                if(DNSettings := Atk.DamageNumberSettings?):
                                    FreshDefPos := CurrentDef.Prop.GetTransform().Translation
                                    spawn{ShowDamageNumber(FreshDefPos, Unit.ScaledDamage, 1.0, DNSettings, State)}
                                
                                Sleep(Atk.AttackInterval)

                                if (CurrentDef.DefenderTypeIndex = -1):
                                    NewHP := Max(State.KingHealth - Unit.ScaledDamage, 0.0)
                                    set State.KingHealth = NewHP
                                    UpdateKingHealthUI(State)
                                    
                                    if (set State.Defenses[DefIdx] = defense_unit{
                                        Prop := CurrentDef.Prop,
                                        Health := NewHP,
                                        DefenderTypeIndex := -1,
                                        CurrentVariantLevel := CurrentDef.CurrentVariantLevel,
                                        MaybeVariant := CurrentDef.MaybeVariant,
                                        SecondaryProp := CurrentDef.SecondaryProp
                                    }) {}
                                    
                                    if (NewHP <= 0.0):
                                        spawn{HandleKingDeath(OwnerAgent)}
                                        return
                                else:
                                    NewHP := CurrentDef.Health - Unit.ScaledDamage
                                    
                                    if (set State.Defenses[DefIdx] = defense_unit{
                                        Prop := CurrentDef.Prop, 
                                        Health := NewHP, 
                                        DefenderTypeIndex := CurrentDef.DefenderTypeIndex,
                                        CurrentVariantLevel := CurrentDef.CurrentVariantLevel,
                                        MaybeVariant := CurrentDef.MaybeVariant,
                                        SecondaryProp := CurrentDef.SecondaryProp
                                    }):
                                        if (NewHP <= 0.0):
                                                
                                            AcquireDefenderLock(State)
                                            AcquireEnemyLock(State)
                                            
                                            if (DefIdx < State.Defenses.Length):
                                                if (CheckDef := State.Defenses[DefIdx]):
                                                    CheckDef.Prop.Dispose()
                                                    
                                                    for (SIdx := 0..State.Config.DefensePlacementSpots.Length-1):
                                                        if (OSpot := State.Config.DefensePlacementSpots[SIdx]):
                                                            if (OSpot.PlacedDefenderArrayIndex = DefIdx):
                                                                CleanupPlacementSpot(OSpot)
                                            
                                            ReleaseEnemyLock(State)
                                            ReleaseDefenderLock(State)
                                            
                                            Print("✅ [ID:{EnemyID}] DEFENDER {DefIdx} KILLED - EXITING ATTACK FUNCTION")
                                            return  # ✅ EXIT THIS FUNCTION COMPLETELY
                                    else:
                                        Sleep(0.1)

                             
    
    PlayAttackAnimSpawn(Anim:play_animation_controller, Seq:animation_sequence, EnemyAgent:agent, CancelEvent:event())<suspends>:void =
        race:
            block:
                Anim.PlayAndAwait(Seq)
            block:
                if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                    EnemyChar.EliminatedEvent().Await()
            block:
                CancelEvent.Await()  # ✅ ADD THIS

    
    FollowNPCWithHPBar(NPCChar:fort_character, HPBar:creative_prop, Settings:HPDisplaySettings)<suspends>:void =
        loop:
            if (not NPCChar.IsActive[]):
                break
            if (not HPBar.IsValid[]):
                break
            NPCPos := NPCChar.GetTransform().Translation
            HPOffset := vector3{Z := Settings.ZOffset * 1.0}
            NewTransform := transform{
                Translation := NPCPos + HPOffset,
                Rotation := Settings.PropRotation,
                Scale := Settings.PropScale
            }
            if (HPBar.TeleportTo[NewTransform]) {}
            Sleep(0.05)  # ✅ FIX: Proper delay for smooth following
    
    FollowKingWithHPBar(KingProp:creative_prop, HPBar:creative_prop, Settings:HPDisplaySettings, State:player_state)<suspends>:void =
        loop:
            if (not KingProp.IsValid[]):
                break
            if (not HPBar.IsValid[]):
                break
            KingPos := KingProp.GetTransform().Translation
            HPOffset := vector3{Z := Settings.ZOffset * 1.0}
            
            # ✅ UPDATE HP BAR MATERIAL WITH KING HEALTH
            var Percent : float = 0.0
            if (State.CurrentKingMaxHealth > 0.0):
                set Percent = Clamp(State.KingHealth / State.CurrentKingMaxHealth, 0.0, 1.0) * 100.0
            
            HealthBarMaterial := SimulatorAssets.HealthBar.M_HP_Bar{}
            set HealthBarMaterial.HealthPercent = Percent
            HPBar.SetMaterial(HealthBarMaterial, ?Index := Settings.MaterialIndex)
            
            # ✅ USE SETTINGS SCALE (NOT CURRENT SCALE)
            FaceUpRotation := MakeRotation(vector3{X:=1.0, Y:=0.0, Z:=0.0}, DegreesToRadians(-90.0))
            
            NewTransform := transform{
                Translation := KingPos + HPOffset,
                Rotation := FaceUpRotation,
                Scale := Settings.PropScale  # ✅ USE THE EDITABLE SCALE
            }
            if (HPBar.TeleportTo[NewTransform]) {}
            Sleep(0.05)

    SpawnAttackAnimation(AnimProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (AnimProp.IsValid[]):
            AnimProp.Dispose()

    SpawnKingDeathAnimation(AnimProp:creative_prop, Duration:float)<suspends>:void =
        Sleep(Duration)
        if (AnimProp.IsValid[]):
            AnimProp.Dispose()

    MoveProjectileSmooth(
        Proj:creative_prop,
        StartPos:vector3,
        TargetPos:vector3,
        ProjectileSpeed:float,
        State:player_state,
        EnemyIdx:int,
        ActualDamage:float,
        Defender:defending_prop
    )<suspends>:void =
        if (not Proj.IsValid[]){ return }
        dt := 0.016
        HitRadius := 45.0
        OffsetZ := 100.0
        MaxLifetime := 8.0
        var Lifetime:float = 0.0
        var DidHit : logic = false
        
        loop:
            if (not Proj.IsValid[]){ break }
            
            # CHECK IF ENEMY STILL EXISTS
            if (EnemyIdx < 0):
                break
            if (EnemyIdx >= State.Enemies.Length):
                break
                
            if (Enemy := State.Enemies[EnemyIdx]):
                if:
                    EnemyIdx >= 0
                    EnemyIdx < State.Enemies.Length
                    Unit := State.Enemies[EnemyIdx]
                if (Enemy.IsDead = true):  # ✅ ADD THIS CHECK
                    break
                if (EnemyChar := Enemy.Agent.GetFortCharacter[]):
                    Cur := Proj.GetTransform().Translation
                    Target := EnemyChar.GetTransform().Translation + vector3{X := 0.0, Y := 0.0, Z := OffsetZ}
                    ToTarget := vector3{
                        X := Target.X - Cur.X,
                        Y := Target.Y - Cur.Y,
                        Z := Target.Z - Cur.Z
                    }
                    
                    if (Dir := ToTarget.MakeUnitVector[]):
                        Dist := Sqrt(ToTarget.X*ToTarget.X + ToTarget.Y*ToTarget.Y + ToTarget.Z*ToTarget.Z)
                        
                        if (Dist <= HitRadius):
                            set DidHit = true
                            
                            # APPLY DAMAGE HERE WHEN PROJECTILE ACTUALLY HITS
                            if (EnemyIdx >= 0, EnemyIdx < State.Enemies.Length, CurrentEnemy := State.Enemies[EnemyIdx]):
                                NewHealth := CurrentEnemy.Health - ActualDamage

                                 # ✅ APPLY FREEZE EFFECT IF DEFENDER HAS IT
                                var NewFrozenUntil : float = CurrentEnemy.FrozenUntil
                                var NewSpeedMult : float = CurrentEnemy.CurrentSpeedMultiplier

                                if (FreezeCfg := Defender.FreezeEffect?):
                                    CurrentTime := GetSimulationElapsedTime()
                                    set NewFrozenUntil = CurrentTime + FreezeCfg.FreezeDuration
                                    set NewSpeedMult = FreezeCfg.SpeedMultiplier

                                    Print("🧊 FREEZE CONFIG FOUND!")
                                    Print("   Duration: {FreezeCfg.FreezeDuration}")
                                    Print("   Speed Mult: {FreezeCfg.SpeedMultiplier}")
                                    Print("   Frozen Until: {NewFrozenUntil}")

                                    # ✅ SPAWN FREEZE VFX
                                    spawn{SpawnFreezeVFX(Target, Enemy.Agent, FreezeCfg)}
                                    Print("🧊 FREEZE APPLIED! Duration: {FreezeCfg.FreezeDuration}, Speed: {FreezeCfg.SpeedMultiplier}")
                                
                                if (set State.Enemies[EnemyIdx] = enemy_unit{
                                    ID := CurrentEnemy.ID,
                                    Agent := CurrentEnemy.Agent,
                                    Health := NewHealth,
                                    AttackerIndex := CurrentEnemy.AttackerIndex,
                                    IsAttacking := CurrentEnemy.IsAttacking,
                                    HealthBarProp := CurrentEnemy.HealthBarProp,
                                    IsDead := false,
                                    ScaledDamage := CurrentEnemy.ScaledDamage,
                                    MaybeVariant := CurrentEnemy.MaybeVariant,
                                    FrozenUntil := NewFrozenUntil,  # ✅ NEW
                                    CurrentSpeedMultiplier := NewSpeedMult  # ✅ NEW
                                }):
                                    
                                    UpdateHealthBarVisual(State, EnemyIdx)

                                    # ✅ ADD THIS RIGHT HERE (after UpdateHealthBarVisual):
                                    if(DNSettings := Defender.DamageNumberSettings?):
                                        spawn{ShowDamageNumber(Target, ActualDamage, 1.0, DNSettings, State)}
                                    
                                    if (NewHealth <= 0.0):
                                        # PLAY DEFEATED SOUND
                                        if (AtkType := State.Config.Attackers[CurrentEnemy.AttackerIndex]):
                                            AtkType.DefeatedSound.Play()
                                        
                                        # KILL THE NPC
                                        if (EnemyChar2 := CurrentEnemy.Agent.GetFortCharacter[]):
                                            if (DamageableNPC := damageable[EnemyChar2]):
                                                DamageableNPC.Damage(10000.0)
                                        
                                        # Clean up HP bar
                                        if (HPBar := CurrentEnemy.HealthBarProp?):
                                            HPBar.Dispose()

                                        # MARK AS DEAD - DON'T REMOVE FROM ARRAY
                                        if (set State.Enemies[EnemyIdx] = enemy_unit{
                                            ID := CurrentEnemy.ID,
                                            Agent := CurrentEnemy.Agent,
                                            Health := 0.0,
                                            AttackerIndex := CurrentEnemy.AttackerIndex,
                                            IsAttacking := CurrentEnemy.IsAttacking,
                                            HealthBarProp := false,
                                            IsDead := true,
                                            ScaledDamage := CurrentEnemy.ScaledDamage,
                                            MaybeVariant := CurrentEnemy.MaybeVariant
                                        }) {}
                            
                            # PLAY HIT SOUNDS
                            Defender.HitSound.Play()
                            if (AtkType := State.Config.Attackers[Enemy.AttackerIndex]):
                                AtkType.HitSound.Play()
                            
                            # SPAWN VFX
                            spawn{SpawnHitVFX(Target, Defender)}
                            break
                            
                        StepLen := Min(ProjectileSpeed * dt, Dist)
                        NewPos := vector3{
                            X := Cur.X + Dir.X * StepLen,
                            Y := Cur.Y + Dir.Y * StepLen,
                            Z := Cur.Z + Dir.Z * StepLen
                        }
                        Proj.MoveTo(NewPos, rotation{}, dt)
                    else:
                        break
                else:
                    break
            else:
                break
                
            Sleep(dt)
            set Lifetime += dt
            if (Lifetime >= MaxLifetime){ break }
            
        if (Proj.IsValid[]){ Proj.Hide() }
        Sleep(0.05)
        if (Proj.IsValid[]){ Proj.Dispose() }
        
    SpawnLightningVFX(Location:vector3, Config:lightning_config)<suspends>:void =
        VFXResult := SpawnProp(Config.SpawnVFXAtDefender, Location, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            Sleep(Config.VFXDuration)
            if (VFXProp.IsValid[]):
                VFXProp.Dispose()

    SpawnFreezeVFX(EnemyPos:vector3, EnemyAgent:agent, Config:freeze_effect_config)<suspends>:void =
        VFXResult := SpawnProp(Config.FreezeVFX, EnemyPos + vector3{Z := 100.0}, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            spawn{FollowEnemyWithVFX(EnemyAgent, VFXProp, Config.VFXDuration)}

    FollowEnemyWithVFX(EnemyAgent:agent, VFXProp:creative_prop, Duration:float)<suspends>:void =
        StartTime := GetSimulationElapsedTime()
        loop:
            Elapsed := GetSimulationElapsedTime() - StartTime
            if (Elapsed >= Duration):
                break
            
            if (not VFXProp.IsValid[]):
                break
            
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (not EnemyChar.IsActive[]):
                    break
                EnemyPos := EnemyChar.GetTransform().Translation
                VFXProp.MoveTo(EnemyPos + vector3{Z := 100.0}, rotation{}, 0.1)
            else:
                break
            
            Sleep(0.1)
        
        if (VFXProp.IsValid[]):
            VFXProp.Dispose()            
                
                
    SpawnHitVFX(HitLocation:vector3, Defender:defending_prop)<suspends>:void =
        VFXResult := SpawnProp(Defender.ProjectileHitVFX, HitLocation, rotation{})
        if (VFXProp := VFXResult(0)?):
            VFXProp.Show()
            Sleep(Defender.VFXDuration)
            VFXProp.Dispose()    
                
    

    MoveProjectileToTarget(Proj:creative_prop, TargetPos:vector3)<suspends>:void =
        StartPos := Proj.GetTransform().Translation
        NumSteps : int = 10
        for (Step := 0..NumSteps-1):
            T := ((Step + 1) * 1.0) / (NumSteps * 1.0)
            InterpPos := Lerp(StartPos, TargetPos, T)
            if (Proj.TeleportTo[InterpPos, rotation{}]) {}
            Sleep(0.02)
        Sleep(0.1)
        Proj.Dispose()

    FixTransform(InTransform : transform) : transform =
        return transform{
            Translation := vector3{
                X := InTransform.Translation.X,
                Y := -InTransform.Translation.Y,   # ✅ FIX Y COORDINATE
                Z := InTransform.Translation.Z
            },
            Rotation := InTransform.Rotation,
            Scale := InTransform.Scale
        }


    MoveEnemyAlongPath(EnemyAgent:agent, EnemyID:int, Owner:agent)<suspends>:void =
        if (State := States[Owner], Cfg := State.Config):
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (Nav := EnemyChar.GetNavigatable[]):
                    # Walk through each waypoint
                    for (Waypoint : Cfg.EnemyPathWaypoints):
                        FixedWaypoint := FixTransform(Waypoint)
                        NavTarget := MakeNavigationTarget(FixedWaypoint.Translation)
                        Nav.NavigateTo(NavTarget, ?ReachRadius := 100.0)
                        Sleep(0.5)
                    
                    # After all waypoints, attack king
                    if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < Cfg.KingRoutes.Length):
                        if (Route := Cfg.KingRoutes[State.SelectedKingRoute]):
                            KingPos := FixTransform(Route.InitialKing.Location).Translation
                            FinalTarget := MakeNavigationTarget(KingPos)
                            Nav.NavigateTo(FinalTarget, ?ReachRadius := 150.0)
                            
                            # Attack king until dead or enemy dies
                            AttackKing(EnemyAgent, EnemyID, Owner)
    
    AttackKing(EnemyAgent:agent, EnemyID:int, Owner:agent)<suspends>:void =
        if (State := States[Owner]):
            # ✅ GET ANIMATION CONTROLLER ONCE
            var Anim : ?play_animation_controller = false
            if (EnemyChar := EnemyAgent.GetFortCharacter[]):
                if (AnimCtrl := EnemyChar.GetPlayAnimationController[]):
                    set Anim = option{AnimCtrl}
            
            loop:
                # Check if enemy is dead
                if (EnemyID >= 0, EnemyID < State.Enemies.Length):
                    if (Enemy := State.Enemies[EnemyID]):
                        if (Enemy.IsDead? or Enemy.Health <= 0.0):
                            return
                        
                        if (Atk := State.Config.Attackers[Enemy.AttackerIndex]):
                            # ✅ PLAY ATTACK ANIMATION
                            if (AnimController := Anim?):
                                # Get the correct attack animation (base or variant)
                                var AttackAnimToUse : ?animation_sequence = Atk.AttackAnimation
                                if (Variant := Enemy.MaybeVariant?):
                                    for (VNS : Atk.VariantNPCSpawners):
                                        if (VNS.VariantName = Variant.Name):
                                            if (VarAnim := VNS.AttackAnimation?):
                                                set AttackAnimToUse = option{VarAnim}
                                
                                # Play the animation if it exists
                                if (AttackSeq := AttackAnimToUse?):
                                    spawn{AnimController.PlayAndAwait(AttackSeq)}
                            
                            Atk.AttackSound.Play()
                            
                            # Damage king
                            NewKingHP := Max(State.KingHealth - Enemy.ScaledDamage, 0.0)
                            set State.KingHealth = NewKingHP
                            UpdateKingHealthUI(State)
                            
                            if (NewKingHP <= 0.0):
                                spawn{HandleKingDeath(Owner)}
                                return
                            
                            Sleep(Atk.AttackInterval)
                    else:
                        return
                else:
                    return
            
    AnimateDefenderScale(Prop:creative_prop, StartScale:float, EndScale:float, Duration:float)<suspends>:void =
        StartTime := GetSimulationElapsedTime()
        loop:
            CurrentTime := GetSimulationElapsedTime()
            Elapsed := CurrentTime - StartTime
            
            if (Elapsed >= Duration):
                # Set final scale
                FinalTransform := Prop.GetTransform()
                if(Prop.TeleportTo[transform{
                    Translation := FinalTransform.Translation,
                    Rotation := FinalTransform.Rotation,
                    Scale := vector3{X := EndScale, Y := EndScale, Z := EndScale}
                }]) {}
                break
            
            # Lerp between start and end scale
            T := Elapsed / Duration
            CurrentScale := StartScale + (EndScale - StartScale) * T
            
            CurrentTransform := Prop.GetTransform()
            if(Prop.TeleportTo[transform{
                Translation := CurrentTransform.Translation,
                Rotation := CurrentTransform.Rotation,
                Scale := vector3{X := CurrentScale, Y := CurrentScale, Z := CurrentScale}
            }]) {}
            
            Sleep(0.016)  # ~60fps

    ShowDamageNumber(Location: vector3, DamageNumber: float, CritMultiplier: float, Settings: Damagable_Damage_Number_VFX_Settings, State: player_state)<suspends>: void=
        # Find the closest player to orient the damage number toward them
        var ClosestPlayer: ?player = false
        var ClosestDistance: float = 999999.0
        
        AllPlayers := GetPlayspace().GetPlayers()
        for(Player : AllPlayers):
            if(FC := Player.GetFortCharacter[], FC.IsActive[]):
                PlayerPos := FC.GetTransform().Translation
                Dist := Distance(Location, PlayerPos)
                if(Dist < ClosestDistance):
                    set ClosestDistance = Dist
                    set ClosestPlayer = option{Player}
        
        # Calculate rotation to face the closest player's VIEW DIRECTION
        var FacingRotation: rotation = rotation{}
        if(Player := ClosestPlayer?):
            if(FC := Player.GetFortCharacter[]):
                ViewRot := FC.GetViewRotation()
                # Remove pitch from view rotation - keep only yaw (horizontal rotation)
                ViewForward := ViewRot.GetLocalForward()
                # Calculate yaw by projecting forward vector onto horizontal plane
                HorizontalYaw := ArcTan(ViewForward.Y, ViewForward.X)
    
                # Determine if viewing from side or front/back
                # Check if forward is more aligned with X axis (side view) or Y axis (front/back view)
                AbsX := Abs(ViewForward.X)
                AbsY := Abs(ViewForward.Y)

                var RotationCorrection : float = 0.0
                if(AbsX > AbsY):
                    # Side view
                    set RotationCorrection = DegreesToRadians(180.0)
                else:
                    # Front or back
                    if(ViewForward.Y > 0.0):
                        # Front view - try 90°
                        set RotationCorrection = DegreesToRadians(90.0)
                    else:
                        # Back view
                        set RotationCorrection = DegreesToRadians(270.0)
        else:
            # Fallback rotation
            set FacingRotation = MakeRotation(vector3{X:=0.0, Y:=1.0, Z:=0.0}, 0.0).ApplyPitch(DegreesToRadians(90.0))
        
        RandX := GetRandomFloat(-20.0, 20.0)
        RandY := GetRandomFloat(-20.0, 20.0)
        SpawnLocation := Location + vector3{X:=RandX, Y:=RandY} + Settings.StartOffset
    
        # Spawn with larger scale
        if(prop := SpawnProp(Settings.VFXProp, transform{Translation := SpawnLocation, Rotation := FacingRotation, Scale := vector3{X:=2.5, Y:=2.5, Z:=2.5}})(0)?):
            # ✅ FIX: IMMEDIATELY SHOW PROP FOR INSTANT VISIBILITY
            prop.Show()
            
            if(CritMultiplier <= 1.0):
                DamageMaterial: SimulatorAssets.M_Numbers_Parameter_Control = SimulatorAssets.M_Numbers_Parameter_Control{}
                prop.SetMaterial(DamageMaterial)
                set DamageMaterial.DamageAmount = DamageNumber
                set DamageMaterial.Start_Pos_X = prop.GetTransform().Translation.X
                set DamageMaterial.Start_Pos_Y = prop.GetTransform().Translation.Y
                set DamageMaterial.Start_Pos_Z = prop.GetTransform().Translation.Z
                set DamageMaterial.Camera_Offset = Settings.CameraOffset
                prop.MoveTo(transform{Translation:=prop.GetTransform().Translation + Settings.FinalOffset, Rotation := FacingRotation, Scale := vector3{X:=2.75, Y:=2.5, Z:=2.5}}, Settings.Duration)
                prop.Dispose()
            else:
                DamageMaterial: SimulatorAssets.M_Numbers_Crit_Parameter_Control = SimulatorAssets.M_Numbers_Crit_Parameter_Control{}
                prop.SetMaterial(DamageMaterial)
                set DamageMaterial.DamageAmount = DamageNumber
                set DamageMaterial.Start_Pos_X = prop.GetTransform().Translation.X
                set DamageMaterial.Start_Pos_Y = prop.GetTransform().Translation.Y
                set DamageMaterial.Start_Pos_Z = prop.GetTransform().Translation.Z
                set DamageMaterial.Camera_Offset = Settings.CameraOffset
                prop.MoveTo(transform{Translation:=prop.GetTransform().Translation + Settings.FinalOffset, Rotation := FacingRotation, Scale := vector3{X:=3.5, Y:=3.0, Z:=3.0}}, Settings.Duration)
                prop.Dispose()

    ShrinkUIOut(PlayerUI:player_ui, UIWidget:widget, Duration:float)<suspends>:void =
        # Simulate shrinking by removing it after a delay
        # (Verse UI doesn't support direct scaling, so we just delay the removal for smooth transition)
        Sleep(Duration)
        PlayerUI.RemoveWidget(UIWidget)
    
    AddKingUIWithAnimation(Agent:agent, KingName:string, CurrentHP:float, MaxHP:float)<suspends>:void =
        if (P := player[Agent], PlayerUI := GetPlayerUI[P], State := States[Agent]):
            if (not P.IsActive[]): 
                return
            # Create UI elements
            BackgroundBar := color_block{
                DefaultColor := NamedColors.Black, 
                DefaultDesiredSize := vector2{X := 800.0, Y := 40.0}
            }
            
            var HealthBarWidth : float = 790.0
            if (MaxHP > 0.0):
                set HealthBarWidth = 790.0 * Clamp(CurrentHP / MaxHP, 0.0, 1.0)
    
            HealthBar1 := color_block{
                DefaultColor := NamedColors.Green, 
                DefaultDesiredSize := vector2{X := HealthBarWidth, Y := 30.0}
            }
            
            # ✅ BIGGER SIZE WITH SHADOW
            KingNameText := text_block{
                DefaultText := StringToMessage(KingName), 
                DefaultTextColor := NamedColors.White,
                DefaultTextSize := 55.0
            }
            # ✅ ADD SHADOW
            KingNameText.SetShadowOpacity(1.0)
            KingNameText.SetShadowOffset(option{vector2{X := 2.0, Y := 2.0}})
            
            var HPTextString : string = "??/??"
            if (CurrentHPInt := Floor[CurrentHP], MaxHPInt := Floor[MaxHP]):
                set HPTextString = "{CurrentHPInt}/{MaxHPInt}"
            HPText := text_block{
                DefaultText := StringToMessage(HPTextString), 
                DefaultTextColor := NamedColors.White
            }
            # ✅ ADD SHADOW TO HP TEXT
            HPText.SetShadowOpacity(1.0)
            HPText.SetShadowOffset(option{vector2{X := 1.0, Y := 1.0}})
            
            BarOverlay := overlay:
                Slots := array:
                    overlay_slot{Widget := BackgroundBar}
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Left
                        VerticalAlignment := vertical_alignment.Center
                        Padding := margin{Left := 5.0}
                        Widget := HealthBar1
                    overlay_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Center
                        Widget := HPText
            
            KingStack := stack_box:
                Orientation := orientation.Vertical
                Slots := array:
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Padding := margin{Bottom := 10.0}
                        Widget := KingNameText
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        Widget := BarOverlay
            
            KingCanvas := canvas:
                Slots := array:
                    canvas_slot:
                        Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                        Offsets := margin{Left := 0.0, Top := -120.0, Right := 0.0, Bottom := 0.0}
                        Alignment := vector2{X := 0.5, Y := 1.0}
                        SizeToContent := true
                        Widget := KingStack
            
            # ✅ ADD WITH FADE/SCALE EFFECT (simulated with delayed visibility)
            PlayerUI.AddWidget(KingCanvas, player_ui_slot{InputMode := ui_input_mode.None})
            
            set State.KingHealthBar = option{HealthBar1}
            set State.KingHealthText = option{HPText}
            set State.KingUIContainer = option{KingCanvas}