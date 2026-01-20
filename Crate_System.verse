using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Devices/CreativeAnimation }
using { /Fortnite.com/Devices/CreativeAnimation/InterpolationTypes }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /Fortnite.com }
using { /Fortnite.com/Characters }
using { /Verse.org }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Random }
using { MasterAssets}
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
 
# ===== SIMPLIFIED CRATE SYSTEM FOR TOWER DEFENSE =====
 
# Player tracking
Crate_Player := class:
    var CrateSaves : [][]int = array{}
    var CrateComboCount : int = 0
    var LastHitTime : float = 0.0
    var CrateHealthBarUI : ?canvas = false
    var CrateHealthBar : ?color_block = false
    var CrateHealthText : ?text_block = false
    var HealthBarCrateIndex : int = -1
    var LastHealthBarUpdateTime : float = 0.0
    var PlayerClassIndex : int = -1  # Start at class 0 (default class)
    
    
 
MasterAssets := module:
    Text_Banner_Materials<public> := module:
        Font_Sheets<public> := module:
 
    
 
# Crate manager
Crate_Manager := class(creative_device):
    @editable EconomyManager : economy_manager = economy_manager{}
    @editable TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}
    @editable Crates : []Crate = array{}
    @editable CrateSettings : CrateSetting = CrateSetting{}
    @editable ResetCrateDataTrigger : trigger_device = trigger_device{}
    @editable ResetCratesTrigger : trigger_device = trigger_device{}
    @editable PlayerConfigs : []player_config_ref = array{}
    @editable PlotId : int = 0          # set uniquely per plot instance in the editor
    @editable MaxClasses : int = 4
    @editable MaxCratesPerSet : int = 64 # >= number of crates in one plot layout
    
    var PlayerList : [agent]Crate_Player = map{}
    var CrateAddedPlayers : []player = array{}
 
    OnBegin<override>()<suspends>:void=
        ResetCratesTrigger.TriggeredEvent.Subscribe(ResetAllCrates)
        ResetCrateDataTrigger.TriggeredEvent.Subscribe(ResetAllCratesData)
        
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        
        for (P : GetPlayspace().GetPlayers()):
            Print("Initializing existing player")
            OnPlayerAdded(P)
        
        for (Idx := 0..PlayerConfigs.Length-1):
            if (PCfg := PlayerConfigs[Idx]):
                Handler := crate_class_selector_handler{Index := Idx, Manager := Self}
                PCfg.Selector.ClassSwitchedEvent.Subscribe(Handler.HandleClassSwitched)
        
        spawn{InitCrates()}

    GetScopedIndex(CrateId:int) : int =
        SafeCrateId := Clamp(CrateId, 0, MaxCratesPerSet - 1)
        return SafeCrateId

    # Helper: resolve crate ID without mutating the crate (avoids assignment issues)
    ResolveCrateId(C:Crate, Idx:int) : int =
        return if (C.LogicalCrateId >= 0) then C.LogicalCrateId else Idx
 
    OnPlayerAdded(P : player) : void=
        if (not P.IsActive[]):
            return
        Print("OnPlayerAdded called!")
        if (Agent := agent[P]):
            Print("Got agent from player")
            if (not PlayerList[Agent]):
                Print("Agent not in PlayerList - adding")
                if (set PlayerList[Agent] = Crate_Player{}) {}
                TDPersistenceManager.InitializePlayer(P)
    
                # Defer loading until persistence is ready
                #spawn{WaitAndLoadCrateData(P, Agent)}
    
                set CrateAddedPlayers += array{P}
                Print("Added player to CrateAddedPlayers - count now: {CrateAddedPlayers.Length}")
            else:
                Print("Agent already in PlayerList")
        else:
            Print("Failed to get agent from player")

    WaitAndLoadCrateData(P: player, Agent: agent)<suspends>: void =
        if (not P.IsActive[]):
            return
        Sleep(0.3)
        for (i := 0..50):
            if (not P.IsActive[]):
                return
            if (TDPersistenceManager.GetPlayerStats[P]):
                LoadCrateDataForPlayer(P, Agent)
                return
            Sleep(0.1)
        Print("Persistence not ready after timeout; skipping load")
    
    OnClassSwitch(Agent:agent, ClassIndex:int):void =
        if (CratePlayer := PlayerList[Agent]):
            if (P := player[Agent]):
                if (not P.IsActive[]):
                    return
            set CratePlayer.PlayerClassIndex = ClassIndex
            spawn{ ReloadCratesForCurrentClass(Agent) }
    
    LoadCrateDataForPlayer(P : player, Agent : agent)<suspends> : void =
        if (not P.IsActive[]):
            return
        if (CratePlayer := PlayerList[Agent]):
            if (CratePlayer.PlayerClassIndex < 0):        # not assigned yet
                return
            if (Saved := TDPersistenceManager.GetPlayerStats[P]):
                for (Idx -> C : Crates):
                    CrateId := ResolveCrateId(C, Idx)
                    Scoped := GetScopedIndex(CrateId)     # class-agnostic key
                    if (Scoped >= 0, Scoped < Saved.CrateLevels.Length, Level := Saved.CrateLevels[Scoped]):
                        set C.LevelIDX = Level
                        C.UpdateCrate()
    
    ReloadCratesForCurrentClass(Agent:agent)<suspends> : void =
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (CratePlayer := PlayerList[Agent]):
                if (CratePlayer.PlayerClassIndex < 0):    # not assigned yet
                    return
                if (Saved := TDPersistenceManager.GetPlayerStats[P]):
                    for (Idx -> C : Crates):
                        CrateId := ResolveCrateId(C, Idx)
                        Scoped := GetScopedIndex(CrateId) # class-agnostic key
                        if (Scoped >= 0, Scoped < Saved.CrateLevels.Length, Level := Saved.CrateLevels[Scoped]):
                            set C.LevelIDX = Level
                            C.UpdateCrate()
 
    InitCrates()<suspends>: void=
        for(Idx -> C : Crates):
            set C.Idx = Idx
            set C.EconomyManager = EconomyManager
            set C.CrateManager = Self
            spawn{C.InitializeCrate()}
 
    OnPlayerLeft(P : player) : void =
        # Save before IsActive checks
        var ClassIdx : int = 0
        if (Agent := agent[P]):
            if (CratePlayer := PlayerList[Agent]):
                set ClassIdx = CratePlayer.PlayerClassIndex
    
        for (Idx -> C : Crates):
            CrateId := ResolveCrateId(C, Idx)
            Scoped := GetScopedIndex(CrateId)
            TDPersistenceManager.SaveCrateLevel(P, Scoped, C.LevelIDX)
    
        if (not P.IsActive[]):
            return
    
        if (Agent := agent[P]):
            HideHealthBarForPlayer(Agent)
            var UpdatedPlayerList : [agent]Crate_Player = map{}
            for (A -> CP : PlayerList):
                if (A <> Agent):
                    if (set UpdatedPlayerList[A] = CP) {}
            set PlayerList = UpdatedPlayerList
    
            var UpdatedPlayers : []player = array{}
            for (PP : CrateAddedPlayers):
                if (PP <> P):
                    set UpdatedPlayers += array{PP}
            set CrateAddedPlayers = UpdatedPlayers
    
            Print("Player removed from CrateAddedPlayers - count now: {CrateAddedPlayers.Length}")

    ResetAllCratesData(MAgent : ?agent) : void =
        if (Agent := MAgent?):
            Print("ResetAllCratesData called")
            if (CratePlayer := PlayerList[Agent]):
                # Clear only the local crate saves, not persistence
                set CratePlayer.CrateSaves = array{}
                set CratePlayer.CrateComboCount = 0
                set CratePlayer.LastHitTime = 0.0
                Print("Crate data cleared for player")
    
    ResetAllCrates(MAgent : ?agent) : void =
        Print("ResetAllCrates called")
        
        # Reset all crate states
        for (C : Crates):
            C.Reset()
        
        # Clear all player tracking
        for (P : CrateAddedPlayers):
            if (Agent := agent[P]):
                HideHealthBarForPlayer(Agent)
                if (CratePlayer := PlayerList[Agent]):
                    set CratePlayer.CrateSaves = array{}
                    set CratePlayer.CrateComboCount = 0
                    set CratePlayer.LastHitTime = 0.0
                    set CratePlayer.HealthBarCrateIndex = -1
        
        # Clear both lists
        set PlayerList = map{}
        set CrateAddedPlayers = array{}
        
        Print("All crates and player data reset")
    
    UpdateCrateHealthBarUI(Agent:agent, CrateIdx:int, CurrentHits:int, MaxHits:int):void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
        if (CratePlayer := PlayerList[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (CratePlayer.HealthBarCrateIndex <> CrateIdx):
                if (OldUI := CratePlayer.CrateHealthBarUI?):
                    PlayerUI.RemoveWidget(OldUI)
                    set CratePlayer.CrateHealthBarUI = false
                set CratePlayer.HealthBarCrateIndex = CrateIdx
            
            if (UI1 := CratePlayer.CrateHealthBarUI?):
                if (HPBar := CratePlayer.CrateHealthBar?, HPText := CratePlayer.CrateHealthText?):
                    if (MaxHits > 0):
                        Ratio := Clamp((CurrentHits * 1.0) / (MaxHits * 1.0), 0.0, 1.0)
                        HPBar.SetDesiredSize(vector2{X := 600.0 * Ratio, Y := 25.0})
                    else:
                        HPBar.SetDesiredSize(vector2{X := 0.0, Y := 25.0})
                    
                    HPTextString := "{CurrentHits}/{MaxHits} Hits"
                    HPText.SetText(StringToMessage(HPTextString))
            else:
                BackgroundBar := color_block{
                    DefaultColor := NamedColors.Black, 
                    DefaultDesiredSize := vector2{X := 610.0, Y := 35.0}
                }
                
                var HealthBarWidth : float = 600.0
                if (MaxHits > 0):
                    set HealthBarWidth = 600.0 * Clamp((CurrentHits * 1.0) / (MaxHits * 1.0), 0.0, 1.0)
        
                HealthBar1 := color_block{
                    DefaultColor := NamedColors.Orange, 
                    DefaultDesiredSize := vector2{X := HealthBarWidth, Y := 25.0}
                }
                
                HPTextString := "{CurrentHits}/{MaxHits} Hits"
                HPText := text_block{
                    DefaultText := StringToMessage(HPTextString), 
                    DefaultTextColor := NamedColors.White,
                    DefaultTextSize := 20.0
                }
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
                
                HealthCanvas := canvas:
                    Slots := array:
                        canvas_slot:
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.15}, Maximum := vector2{X := 0.5, Y := 0.15}}
                            Offsets := margin{Left := 0.0, Top := 0.0, Right := 0.0, Bottom := 0.0}
                            Alignment := vector2{X := 0.5, Y := 0.5}
                            SizeToContent := true
                            Widget := BarOverlay
                
                PlayerUI.AddWidget(HealthCanvas, player_ui_slot{InputMode := ui_input_mode.None})
                
                set CratePlayer.CrateHealthBarUI = option{HealthCanvas}
                set CratePlayer.CrateHealthBar = option{HealthBar1}
                set CratePlayer.CrateHealthText = option{HPText}
            
            set CratePlayer.LastHealthBarUpdateTime = GetSimulationElapsedTime()
            spawn{HideHealthBarAfterDelay(Agent)}
    
    HideHealthBarAfterDelay(Agent:agent)<suspends>:void =
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
        if (CratePlayer := PlayerList[Agent]):
            StartTime := CratePlayer.LastHealthBarUpdateTime
            Sleep(2.0)
            
            if (CratePlayer.LastHealthBarUpdateTime = StartTime):
                if (P := player[Agent], PlayerUI := GetPlayerUI[P]):
                    if (UI1 := CratePlayer.CrateHealthBarUI?):
                        PlayerUI.RemoveWidget(UI1)
                        set CratePlayer.CrateHealthBarUI = false
                        set CratePlayer.HealthBarCrateIndex = -1
    
    HideHealthBarForPlayer(Agent:agent):void =
        if (CratePlayer := PlayerList[Agent], P := player[Agent], PlayerUI := GetPlayerUI[P]):
            if (UI1 := CratePlayer.CrateHealthBarUI?):
                PlayerUI.RemoveWidget(UI1)
                set CratePlayer.CrateHealthBarUI = false
                set CratePlayer.HealthBarCrateIndex = -1
    
    StringToMessage<localizes>(S:string):message = "{S}"
 
crate_class_selector_handler := class:
    Index : int
    Manager : Crate_Manager
    
    HandleClassSwitched(Agent:agent):void =
        Manager.OnClassSwitch(Agent, Index)
 
player_config_ref := class<concrete>:
    @editable
    Selector : class_and_team_selector_device = class_and_team_selector_device{}
 
# Simplified Crate with animations
Crate := class<concrete>():
    var EconomyManager : economy_manager = economy_manager{}
    var CrateManager : Crate_Manager = Crate_Manager{}
    var CrateSettings : CrateSetting = CrateSetting{}
    var CurrentLevel : CrateLevel = CrateLevel{} 
    var Idx : int = 0                        
    var LevelIDX : int = 0                                                                  
    var CurrentTargetAmount : int = 0
    var InitialTransform : transform = transform{}
    var CurrentCrateProp : creative_prop = creative_prop{}
    var MaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var DisplayInfoProp : ?creative_prop = false
    var HealthBarProp : ?creative_prop = false
    var IsHittable : logic = true
    HPBarMat : SimulatorAssets.HealthBar.M_HP_Bar = SimulatorAssets.HealthBar.M_HP_Bar{}
    
    CrateHitEvent : event(agent) = event(agent){}

    @editable HitSFX : ?audio_player_device = false
    @editable DestroySFX : ?audio_player_device = false
    var LastHitAgent : ?agent = false

    # Accolades: separate devices for hit and destroy (not logic)
    @editable HitAccoladesDevice : accolades_device = accolades_device{}
    @editable DestroyAccoladesDevice : accolades_device = accolades_device{}
    
    @editable PropManipulator : prop_manipulator_device = prop_manipulator_device{}    
    @editable CrateProp : creative_prop = creative_prop{}
    @editable CrateLevels : []CrateLevel = array{}
    @editable HitVFX : ?creative_prop_asset = false
    @editable DestroyVFX : ?creative_prop_asset = false
    @editable EnableHealthBar : logic = false
    @editable HealthBarSettings : HPDisplaySettings = HPDisplaySettings{}
    @editable DisplayInfoPropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable DisplayInfoOffset : vector3 = vector3{Z := 200.0}
    @editable AllowedClassIndex : int = -1
    @editable LogicalCrateId : int = -1
    @editable LevelTransitionVFX : ?creative_prop_asset = false
    @editable RespawnVFX : ?creative_prop_asset = false

    var HiddenParkingOffset : vector3 = vector3{X := 0.0, Y := 0.0, Z := -200000.0}
    var TransitionVFXProp : ?creative_prop = false

    HidePropSafely(Prop:?creative_prop, Level:CrateLevel):void =
        if (P := Prop?):
            Orig := Level.InitialScale
            ParkTf := transform{
                Translation := Orig.Translation + vector3{X := 0.0, Y := 0.0, Z := -200000.0},
                Rotation := Orig.Rotation,
                Scale := Orig.Scale
            }
            if (P.TeleportTo[ParkTf]) {}
            P.Hide()
    
    ShowPropAtSaved(Prop:?creative_prop, Level:CrateLevel):void =
        if (P := Prop?):
            Tf := Level.InitialScale
            if (P.TeleportTo[Tf]) {}
            P.Show()
 
 
 
    InitializeCrate()<suspends>: void=
        PropManipulator.DamagedEvent.Subscribe(TryHit)
        set CrateSettings = CrateManager.CrateSettings
    
        # Save initial transforms and park all but level 0
        for (Idx1 -> Level : CrateLevels):
            if (LevelProp := Level.LevelProp?):
                set Level.InitialScale = LevelProp.GetTransform()
                if (Idx1 = 0):
                    set InitialTransform = LevelProp.GetTransform()
                    ShowPropAtSaved(option{LevelProp}, Level)
                else:
                    HidePropSafely(option{LevelProp}, Level)
            else:
                set Level.InitialScale = CrateProp.GetTransform()
                if (Idx1 = 0):
                    set InitialTransform = CrateProp.GetTransform()
        
        if (FirstLevel := CrateLevels[0]):
            set CurrentLevel = FirstLevel
            if (InitialTarget := FirstLevel.UpgradeTarget?):
                set CurrentTargetAmount = InitialTarget
            if (NewProp := FirstLevel.LevelProp?):
                set CurrentCrateProp = NewProp
                # park base if a level prop is active
                HidePropSafely(option{CrateProp}, FirstLevel)
            else:
                set CurrentCrateProp = CrateProp
                ShowPropAtSaved(option{CrateProp}, FirstLevel)
        
        NewMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
        NewMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
        NewMaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
        set MaterialInstance01 = NewMaterialInstance01
        set MaterialInstance02 = NewMaterialInstance02
        set MaterialInstance03 = NewMaterialInstance03
        
        if (DispProp := DisplayInfoProp?):
            DispProp.Show()
            if(CrateSettings.DisplaySettings.Camera_Facing = FaceCamera.Face_Camera_On_Axis or CrateSettings.DisplaySettings.Camera_Facing = FaceCamera.Face_Camera):
                if(DispProp.TeleportTo[transform{
                    Translation := DispProp.GetTransform().Translation, 
                    Rotation := IdentityRotation().ApplyWorldRotationZ(1.5708), 
                    Scale := DispProp.GetTransform().Scale
                }]){}
            DispProp.SetMaterial(MaterialInstance01, ?Index := 1)
            DispProp.SetMaterial(MaterialInstance02, ?Index := 2)
            DispProp.SetMaterial(MaterialInstance03, ?Index := 0)
        
        if (HPBar := HealthBarProp?):
            HPBar.Show()
            HPBar.SetMaterial(HPBarMat)
        
        spawn{HandleCrateUpgrades()}
        UpdateCrate()
 
    CreateDisplayProp()<suspends> : void=
        CratePos := CurrentCrateProp.GetTransform().Translation
        DisplayRotation := IdentityRotation().ApplyWorldRotationZ(3.14159)
        DisplayResult := SpawnProp(DisplayInfoPropAsset, CratePos + DisplayInfoOffset, DisplayRotation)
        
        if (DispProp := DisplayResult(0)?):
            set DisplayInfoProp = option{DispProp}
            DispProp.Show()
            
            DispProp.SetMaterial(MaterialInstance01, ?Index := 2)
            Sleep(0.0)
            DispProp.SetMaterial(MaterialInstance02, ?Index := 0)
            Sleep(0.0)
            DispProp.SetMaterial(MaterialInstance03, ?Index := 4)
            
            spawn{UpdateDisplayInfo()}
            spawn{FollowCrateWithDisplay()}
    
    FollowCrateWithDisplay()<suspends> : void=
        DisplayRotation := IdentityRotation().ApplyWorldRotationZ(3.14159)
        loop:
            if (DispProp := DisplayInfoProp?):
                if (not DispProp.IsValid[]):
                    break
                DispProp.MoveTo(CurrentCrateProp.GetTransform().Translation + DisplayInfoOffset, DisplayRotation, 0.1)
                Sleep(0.0)
            else:
                break
 
 
    UpdateDisplayInfo()<suspends> : void=
        if:
            DispProp := DisplayInfoProp?
            Mat1 := MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters[MaterialInstance01]
            Mat2 := MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters[MaterialInstance02]
            Mat3 := MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters[MaterialInstance03]
        then:
            HitsString := "{CurrentTargetAmount}"
            AssignParameters(Mat1, HitsString, CrateSettings.DisplaySettings, 1)
            
            LevelString := "LEVEL {LevelIDX + 1}"
            AssignParameters(Mat2, LevelString, CrateSettings.DisplaySettings, 2)
            
            AssignParameters(Mat3, "", CrateSettings.DisplaySettings, 3)         
 
    CreateHealthBar()<suspends> : void=
        CratePos := CurrentCrateProp.GetTransform().Translation
        HPBarRotation := IdentityRotation().ApplyWorldRotationZ(1.5708 + 3.14159)
        
        HPBarTransform := transform{
            Translation := CratePos + vector3{Z := HealthBarSettings.ZOffset * 1.0},
            Rotation := HPBarRotation,
            Scale := HealthBarSettings.PropScale
        }
        HPBarResult := SpawnProp(HealthBarSettings.Prop, HPBarTransform.Translation, HPBarTransform.Rotation)
        
        if (HPBar := HPBarResult(0)?):
            set HealthBarProp = option{HPBar}
            HPBar.Show()
            if (HPBar.TeleportTo[HPBarTransform]) {}
            
            InitialMaterial := SimulatorAssets.HealthBar.M_HP_Bar{}
            set InitialMaterial.HealthPercent = 100.0
            HPBar.SetMaterial(InitialMaterial, ?Index := HealthBarSettings.HealthBarMaterialIndex)
            spawn{FollowCrateWithHPBar()}
    
    FollowCrateWithHPBar()<suspends> : void=
        HPBarRotation := IdentityRotation().ApplyWorldRotationZ(1.5708)
        loop:
            if (HPBar := HealthBarProp?):
                if (not HPBar.IsValid[]):
                    break
                HPBar.MoveTo(CurrentCrateProp.GetTransform().Translation + vector3{Z := HealthBarSettings.ZOffset * 1.0}, HPBarRotation, 0.1)
                Sleep(0.0)
            else:
                break
 
 
    UpdateHealthBarVisual() : void=
        if:
            HPBar := HealthBarProp?
            TargetHits := CurrentLevel.UpgradeTarget?
            TargetHits > 0
        then:
            Percent := Clamp((CurrentTargetAmount * 1.0) / (TargetHits * 1.0), 0.0, 1.0) * 100.0
            NewMaterial := SimulatorAssets.HealthBar.M_HP_Bar{}
            set NewMaterial.HealthPercent = Percent
            HPBar.SetMaterial(NewMaterial, ?Index := HealthBarSettings.HealthBarMaterialIndex)
    
    TryHit(Agent : agent) : void=
        if (IsHittable = false):  # ← ADD THIS CHECK
            return
        Print("TRY HIT CALLED")
        
        if (P := player[Agent]):
            if (not P.IsActive[]):  # ← ADD THIS
                return
            Print("Agent is a player")
            if (CrateManager.CrateAddedPlayers.Find[P]):
                Print("Player in CrateAddedPlayers - checking class")
                
                if (AllowedClassIndex >= 0):
                    if (CratePlayer := CrateManager.PlayerList[Agent]):
                        if (CratePlayer.PlayerClassIndex <> AllowedClassIndex):
                            Print("Player class {CratePlayer.PlayerClassIndex} doesn't match required class {AllowedClassIndex}")
                            return
                        Print("Player class matches - allowing hit")
                
                if (CrateSettings.DelaySettings.DelayBetweenHits?):
                    if (not CrateSettings.DelaySettings.CurrentDelay?):
                        OnHit(Agent)
                        spawn{CrateSettings.DelaySettings.StartDelay()}
                else:
                    OnHit(Agent)
            else:
                Print("Player NOT in CrateAddedPlayers")
        else:
            Print("Agent is NOT a player")
 
    OnHit(Agent : agent) : void=  
        if (P := player[Agent]):
            if (not P.IsActive[]):
                return
            if (CratePlayer := CrateManager.PlayerList[Agent]):
                CrateHitEvent.Signal(Agent)
    
                # ← ADDED: remember last hitter and play per-agent hit SFX
                set LastHitAgent = option{Agent}
                if (SFX1 := HitSFX?):
                    SFX1.Play(Agent)

                HitAccoladesDevice.Award(Agent)
    
                CurrentTime := GetSimulationElapsedTime()
                TimeSinceLastHit := CurrentTime - CratePlayer.LastHitTime
                
                if (TimeSinceLastHit <= CrateSettings.ComboSettings.ComboWindow):
                    set CratePlayer.CrateComboCount += 1
                else:
                    set CratePlayer.CrateComboCount = 1
                
                set CratePlayer.LastHitTime = CurrentTime
                
                var ComboMultiplier : float = 1.0
                ComboIndex := Min(CratePlayer.CrateComboCount - 1, CrateSettings.ComboSettings.ComboMultipliers.Length - 1)
                if:
                    ComboIndex >= 0
                    ComboIndex < CrateSettings.ComboSettings.ComboMultipliers.Length
                    Multiplier := CrateSettings.ComboSettings.ComboMultipliers[ComboIndex]
                then:
                    set ComboMultiplier = Multiplier
                
                spawn{HandleHitAnimation()}
                spawn{SpawnHitVFX()}
                
                if (CratePlayer.CrateComboCount > 1):
                    spawn{SpawnComboVFX(CratePlayer.CrateComboCount)}
                
                for(Res : CurrentLevel.CollectResources):
                    var FinalAmount : int = 0
                    if (AmountFloat := Floor[Res.Amount * 1.0 * ComboMultiplier]):
                        set FinalAmount = AmountFloat
                    CrateManager.EconomyManager.AddCurrency(P, Res.ResourceName, FinalAmount)
    
                spawn{UpdateDisplayInfo()}
                UpdateHealthBarVisual()
                
                if (TargetHits := CurrentLevel.UpgradeTarget?):
                    CrateManager.UpdateCrateHealthBarUI(Agent, Idx, CurrentTargetAmount, TargetHits)
 
    SpawnComboVFX(ComboCount : int)<suspends> : void=
        if (VFXAsset := CrateSettings.ComboSettings.ComboVFX?):
            Result := SpawnProp(VFXAsset, CurrentCrateProp.GetTransform().Translation + vector3{Z := 150.0}, rotation{})
            if (VFXProp := Result(0)?):
                VFXProp.Show()
                Sleep(1.0)
                if (VFXProp.IsValid[]):
                    VFXProp.Dispose()
 
    HandleHitAnimation()<suspends> : void=
        if (CurrentCrateProp.IsValid[]):
            OriginalPos := CurrentCrateProp.GetTransform().Translation
            OriginalRot := CurrentCrateProp.GetTransform().Rotation
            OriginalScale := CurrentCrateProp.GetTransform().Scale
            
            Steps := 10
            Duration := 0.2
            
            for (Step := 0..Steps):
                T := (Step * 1.0) / (Steps * 1.0)
                
                BounceHeight := Sin(T * 3.14159) * 30.0
                
                SquashAmount := Sin(T * 3.14159) * 0.2
                ScaleMultiplier := vector3{
                    X := 1.0 + SquashAmount,
                    Y := 1.0 - SquashAmount,
                    Z := 1.0 + SquashAmount
                }
                
                SpinAngle := Sin(T * 3.14159) * 0.3
                NewRotation := OriginalRot.ApplyWorldRotationZ(SpinAngle)
                
                if (CurrentCrateProp.TeleportTo[transform{
                    Translation := OriginalPos + vector3{Z := BounceHeight},
                    Rotation := NewRotation,
                    Scale := vector3{
                        X := OriginalScale.X * ScaleMultiplier.X,
                        Y := OriginalScale.Y * ScaleMultiplier.Y,
                        Z := OriginalScale.Z * ScaleMultiplier.Z
                    }
                }]) {}
                
                Sleep(Duration / (Steps * 1.0))
            
            if (CurrentCrateProp.TeleportTo[transform{
                Translation := OriginalPos,
                Rotation := OriginalRot,
                Scale := OriginalScale
            }]) {}

    SpawnTransitionVFX()<suspends> : void=
        if (VFXAsset := LevelTransitionVFX?):
            Result := SpawnProp(VFXAsset, CurrentCrateProp.GetTransform().Translation, rotation{})
            if (VFXProp := Result(0)?):
                VFXProp.Show()
                set TransitionVFXProp = option{VFXProp}
    
    SpawnRespawnVFX()<suspends> : void=
        if (VFXAsset := RespawnVFX?):
            Result := SpawnProp(VFXAsset, CurrentCrateProp.GetTransform().Translation, rotation{})
            if (VFXProp := Result(0)?):
                VFXProp.Show()
                Sleep(2.0)
                if (VFXProp.IsValid[]):
                    VFXProp.Dispose()
 
    SpawnHitVFX()<suspends> : void=
        if (VFXAsset := HitVFX?):
            Result := SpawnProp(VFXAsset, CurrentCrateProp.GetTransform().Translation + vector3{Z := 100.0}, rotation{})
            if (VFXProp := Result(0)?):
                VFXProp.Show()
                Sleep(1.0)
                if (VFXProp.IsValid[]):
                    VFXProp.Dispose()
 
    SpawnDestroyVFX()<suspends> : void=
        if (VFXAsset := DestroyVFX?):
            Result := SpawnProp(VFXAsset, CurrentCrateProp.GetTransform().Translation, rotation{})
            if (VFXProp := Result(0)?):
                VFXProp.Show()
                Sleep(2.0)
                if (VFXProp.IsValid[]):
                    VFXProp.Dispose()
 
    AddHit(Agent : agent) : logic=
        set CurrentTargetAmount -= 1
        spawn{UpdateDisplayInfo()}
        if (CurrentTargetAmount <= 0):
            if (LevelIDX >= CrateLevels.Length - 1):
                # At max level - trigger respawn
                return true
            else:
                # Not at max - level up
                set LevelIDX += 1
                spawn{HandleLevelUpAnimation()}
                return true
        return false
 
    HandleLevelUpAnimation()<suspends> : void=
        set IsHittable = false
    
        # First save (immediately after level index changes)
        for (P : CrateManager.CrateAddedPlayers):
            CrateId := CrateManager.ResolveCrateId(Self, Idx)
            Scoped := CrateManager.GetScopedIndex(CrateId)
            CrateManager.TDPersistenceManager.SaveCrateLevel(P, Scoped, LevelIDX)
        
        spawn{SpawnDestroyVFX()}
        # Park current prop instead of only hiding
        HidePropSafely(option{CurrentCrateProp}, CurrentLevel)
    
        # ← NEW: Spawn transition VFX during upgrade wait
        spawn{SpawnTransitionVFX()}
    
        Sleep(CurrentLevel.LevelUpDuration)
    
        # ← NEW: Remove transition VFX when level appears
        if (VFX := TransitionVFXProp?):
            if (VFX.IsValid[]):
                VFX.Dispose()
            set TransitionVFXProp = false
    
        if (NewLevel := CrateLevels[LevelIDX]):
            set CurrentLevel = NewLevel
            if (NewTarget := NewLevel.UpgradeTarget?):
                set CurrentTargetAmount = NewTarget
    
            # Park all level props and base by default
            for (L : CrateLevels):
                HidePropSafely(L.LevelProp, L)
            HidePropSafely(option{CrateProp}, CurrentLevel)
    
            # ← NEW: Spawn respawn VFX before showing new level
            spawn{SpawnRespawnVFX()}
            Sleep(0.5)
            # Choose new active prop and unpark/show
            if (NewProp := NewLevel.LevelProp?):
                set CurrentCrateProp = NewProp
                ShowPropAtSaved(option{CurrentCrateProp}, NewLevel)
            else:
                set CurrentCrateProp = CrateProp
                ShowPropAtSaved(option{CrateProp}, NewLevel)
    
        set IsHittable = true
        UpdateHealthBarVisual()
    
        # You can keep this later save or remove it; it's redundant but harmless
        for (P : CrateManager.CrateAddedPlayers):
            CrateId := CrateManager.ResolveCrateId(Self, Idx)
            Scoped := CrateManager.GetScopedIndex(CrateId)
            CrateManager.TDPersistenceManager.SaveCrateLevel(P, Scoped, LevelIDX)
 
    HandleCrateUpgrades()<suspends> : void=
        loop:
            Print("HandleCrateUpgrades loop start - LevelIDX: {LevelIDX}, MaxIndex: {CrateLevels.Length - 1}")
            if (LevelIDX >= CrateLevels.Length - 1):
                Print("AT MAX LEVEL - entering destruction loop")
                # ✅ AT MAX LEVEL - LOOP FOREVER FOR REPEATED DESTRUCTION
                loop:
                    if (TargetHits := CurrentLevel.UpgradeTarget?):
                        Print("Has target hits: {TargetHits}, CurrentTargetAmount: {CurrentTargetAmount}")
                        loop:
                            HitAgent := CrateHitEvent.Await()
                            Print("Hit received at max level")
                            DidDestroy := AddHit(HitAgent)
                            Print("AddHit completed, CurrentTargetAmount now: {CurrentTargetAmount}")
                            if (DidDestroy = true):
                                Print("Calling HandleFinalDestruction")
                                spawn{HandleFinalDestruction()}
                                break
                    else:
                        Print("No target hits at max level")
                        break
            else:
                Print("NOT at max level - normal upgrade")
                # ✅ NOT AT MAX LEVEL - NORMAL UPGRADE LOGIC
                if (TargetHits := CurrentLevel.UpgradeTarget?):
                    loop:
                        HitAgent := CrateHitEvent.Await()
                        DidUpgrade := AddHit(HitAgent)
                        if (DidUpgrade = true):
                            break
                else:
                    break

    HandleFinalDestruction()<suspends> : void=
        set IsHittable = false
        for (P : CrateManager.CrateAddedPlayers):
            if (Agent := agent[P]):
                if (P.IsActive[]):
                    CrateManager.HideHealthBarForPlayer(Agent)
    
        # ← ADDED: play destroy SFX and grant destroyed rewards to last hitter
        if (A := LastHitAgent?, Finisher := player[A]):
            if (SFX1 := DestroySFX?):
                SFX1.Play(A)
            for (Res : CurrentLevel.DestroyedCollectResources):
                CrateManager.EconomyManager.AddCurrency(Finisher, Res.ResourceName, Res.Amount)

            DestroyAccoladesDevice.Award(A)
    
        spawn{SpawnDestroyVFX()}
        CurrentCrateProp.Hide()
        
        Sleep(CurrentLevel.LevelUpDuration)

        if (TargetHits := CurrentLevel.UpgradeTarget?):
            set CurrentTargetAmount = TargetHits

        Print("About to spawn respawn VFX")  # ← ADD THIS
        SpawnRespawnVFX()  # Remove spawn here, run inline
        Print("Respawn VFX spawned, showing crate")  # ← ADD THIS

        CurrentCrateProp.Show()
        UpdateHealthBarVisual()
        spawn{UpdateDisplayInfo()}
    
        # ← ADDED: clear last hitter after the cycle
        set LastHitAgent = false
    
        set IsHittable = true
 
    UpdateCrate() : void=
        if (NewLevel := CrateLevels[LevelIDX], CurrentLevel <> NewLevel):
            set CurrentLevel = NewLevel
            if (NewTarget := NewLevel.UpgradeTarget?):
                set CurrentTargetAmount = NewTarget
    
            for (L : CrateLevels):
                HidePropSafely(L.LevelProp, L)
            HidePropSafely(option{CrateProp}, CurrentLevel)
    
            if (NewProp := CurrentLevel.LevelProp?):
                set CurrentCrateProp = NewProp
                ShowPropAtSaved(option{CurrentCrateProp}, CurrentLevel)
            else:
                set CurrentCrateProp = CrateProp
                ShowPropAtSaved(option{CrateProp}, CurrentLevel)
    
        UpdateHealthBarVisual()
        spawn{UpdateDisplayInfo()}
 
    Reset() : void=
        set LevelIDX = 0
        set LastHitAgent = false
        UpdateCrate()
 
# Crate level config
CrateLevel := class<concrete><unique>():     
    var InitialScale : transform = transform{}
    @editable CollectResources : []GainableResource = array{}
    @editable DestroyedCollectResources : []GainableResource = array{}
    @editable UpgradeTarget : ?int = false
    @editable LevelProp : ?creative_prop = false
    @editable LevelUpDuration : float = 2.0
 
# Resource gain
GainableResource := class<concrete>:
    @editable ResourceName : string = ""
    @editable Amount : int = 1
 
CrateSetting := class<concrete>():
    @editable DelaySettings : DelaySetting = DelaySetting{}
    @editable ComboSettings : ComboSetting = ComboSetting{}
    @editable DisplaySettings : Text_Banner = Text_Banner{}
 
ComboSetting := class<concrete>():
    @editable ComboWindow : float = 2.0
    @editable ComboMultipliers : []float = array{1.0, 1.5, 2.0, 3.0}
    @editable ComboVFX : ?creative_prop_asset = false
 
DelaySetting := class<concrete>():
    @editable DelayBetweenHits : logic = false
    @editable DelayDuration : float = 0.5
    var CurrentDelay : logic = false
    
    StartDelay()<suspends> : void=
        set CurrentDelay = true
        Sleep(DelayDuration)
        set CurrentDelay = false