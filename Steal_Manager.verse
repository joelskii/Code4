<#
====================================================================================================
Copyright (c) 2024 MapAcademy. All rights reserved.

 

This software and its associated documentation files (the "Software") are the

proprietary property of MapAcademy and are protected by copyright law.

 

The Software is provided to you under the terms of the MapAcademy End User

License Agreement (the "License"). You may use, copy, distribute, and modify

the Software solely in accordance with the terms of the License.

 

BY USING THE SOFTWARE, YOU AGREE TO BE BOUND BY THE TERMS OF THE LICENSE.

IF YOU DO NOT AGREE TO THE TERMS OF THE LICENSE, DO NOT USE THE SOFTWARE.

 

The Software is distributed on an "AS IS" basis, WITHOUT WARRANTY OF ANY KIND,

either express or implied, including without limitation any warranties of

MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, or NON-INFRINGEMENT.

For more details, please refer to the MapAcademy End User License Agreement.
====================================================================================================
#>

using { /Fortnite.com }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Random }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI}

#THIS DEVICE IS USED TO MANAGE THE STEALING MECHANIC IN THE GAME

# NEW: Per-character tracker configuration
CharacterTracker := class<concrete>():
    @editable CharacterName : string = ""
    @editable VariantName : string = "None"
    @editable Tracker : tracker_device = tracker_device{}
    var StealManager : Steal_Manager = Steal_Manager{}

    UpdateTracker(Agent : agent) : void =
        if(SP := StealManager.PlayersStealMap[Agent]):
            var Count : int = 0
            for(OwnedChar : SP.OwnedCharacters):
                if(OwnedChar.Name = CharacterName):
                    # If VariantName is "None", count all variants
                    # Otherwise only count matching variants
                    if(VariantName = "None" or OwnedChar.Variant = VariantName):
                        set Count += 1
            Tracker.SetValue(Agent, Count)

# NEW: Crafting/Trading checker that validates tracker values
CharacterCombo := class<concrete>():
    @editable CharacterName : string = ""
    @editable RequiredCount : int = 0

CharacterChecker := class<concrete>():
    var StealManager : Steal_Manager = Steal_Manager{}
    @editable CheckTrigger : trigger_device = trigger_device{}
    @editable RequiredCombos : []CharacterCombo = array{}
    @editable RequiredResources : []SpendableResource = array{}
    @editable SuccessTrigger : trigger_device = trigger_device{}
    @editable FailureTrigger : trigger_device = trigger_device{}

    HandleCheck(MAgent : ?agent) : void =
        if:
            Agent := MAgent?
            PR := StealManager.ResourceManager.PlayersMap[Agent]
            SP := StealManager.PlayersStealMap[Agent]
        then:
            # Check resources first
            HasResources := PR.Check(RequiredResources)
            if(not HasResources?):
                FailureTrigger.Trigger(Agent)
                return

            # Check character counts via trackers
            var HasAllCharacters : logic = true
            for(Combo : RequiredCombos):
                # Find the tracker for this character
                var CurrentCount : int = 0
                for(CT : StealManager.CharacterTrackers):
                    if(CT.CharacterName = Combo.CharacterName):
                        set CurrentCount = CT.Tracker.GetValue(Agent)
                
                # ✅ REMOVED break - just let loop finish
                if(CurrentCount < Combo.RequiredCount):
                    set HasAllCharacters = false

            if(HasAllCharacters?):
                PR.Spend(RequiredResources)
                SuccessTrigger.Trigger(Agent)
            else:
                FailureTrigger.Trigger(Agent)

# --- NEW: Per-preset Lucky Rot config --------------------------
LuckyRotConfig := class<concrete>():
    @editable CharacterName : string = "Lucky Rot"     # Must match the CharacterPreset.CharacterName
    @editable RarityWhitelist : []string = array{}     # e.g., array{"Common","Uncommon"}
    @editable OpenDuration : float = 60.0              # seconds to wait before reveal
    @editable RevealTrigger : trigger_device = trigger_device{}
    @editable StartOpenTrigger : trigger_device = trigger_device{}

ScheduledCharacterSpawn := class<concrete>():
    @editable CharacterName : string = ""
    @editable SpawnSpecificRarity : string = ""
    @editable Duration : float = 60.0
    @editable GracePeriod : float = 15.0
    @editable TimerDisplayProp : creative_prop = creative_prop{}
    @editable NameDisplayProp : creative_prop = creative_prop{}
    @editable TimerTextSettings : Text_Banner = Text_Banner{}
    @editable NameTextSettings : Text_Banner = Text_Banner{}
    var StealManager : Steal_Manager = Steal_Manager{}
    var TimeRemaining : float = 0.0
    var IsActive : logic = false
    var IsInGracePeriod : logic = false
    
    # Timer prop materials
    var TimerMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var TimerMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    
    # Name prop materials
    var NameMaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var NameMaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}

    Initialize() : void =
        # Initialize timer prop
        if(TimerDisplayProp.IsValid[]):
            TimerDisplayProp.SetMaterial(TimerMaterialInstance01, ?Index := 0)
            TimerDisplayProp.SetMaterial(TimerMaterialInstance02, ?Index := 1)
            
            MaterialInstanceBlank1 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
            TimerDisplayProp.SetMaterial(MaterialInstanceBlank1, ?Index := 2)
            TimerDisplayProp.SetMaterial(MaterialInstanceBlank1, ?Index := 3)
            TimerDisplayProp.SetMaterial(MaterialInstanceBlank1, ?Index := 4)
        
        # Initialize name prop
        if(NameDisplayProp.IsValid[]):
            NameDisplayProp.SetMaterial(NameMaterialInstance01, ?Index := 0)
            NameDisplayProp.SetMaterial(NameMaterialInstance02, ?Index := 1)
            
            MaterialInstanceBlank2 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
            NameDisplayProp.SetMaterial(MaterialInstanceBlank2, ?Index := 2)
            NameDisplayProp.SetMaterial(MaterialInstanceBlank2, ?Index := 3)
            NameDisplayProp.SetMaterial(MaterialInstanceBlank2, ?Index := 4)
        
        UpdateDisplay()

    ResetTimer() : void =
        set IsActive = false
        set IsInGracePeriod = false
        set TimeRemaining = Duration
        UpdateDisplay()

        # Formats time in seconds to MM:SS or HH:MM:SS format
    FormatTime(Seconds : float) : string =
        # Convert total seconds to integer
        if (TotalSeconds := Floor[Seconds]):
            # Calculate hours, minutes, seconds using integer division
            if (Hours := Quotient[TotalSeconds, 3600]):
                if (Minutes := Quotient[TotalSeconds - (Hours * 3600), 60]):
                    if (Secs := Quotient[TotalSeconds - (Hours * 3600) - (Minutes * 60), 1]):
                        # Add leading zeros where needed
                        HourStr := if (Hours < 10) { "0{Hours}" } else { "{Hours}" }
                        MinStr := if (Minutes < 10) { "0{Minutes}" } else { "{Minutes}" }
                        SecStr := if (Secs < 10) { "0{Secs}" } else { "{Secs}" }

                        # Return HH:MM:SS or MM:SS format
                        if (Hours > 0):
                            return "{HourStr}:{MinStr}:{SecStr}"
                        else:
                            return "{MinStr}:{SecStr}"
        # Fallback if any conversion fails
        return "00:00"

    UpdateDisplay() : void =
        var DisplayName : string = if(SpawnSpecificRarity <> ""){ SpawnSpecificRarity } else { CharacterName }
        
        if(IsActive?):
            # Timer prop shows "Spawned"
            AssignParameters(TimerMaterialInstance01, "Spawned", TimerTextSettings, 1)
            AssignParameters(TimerMaterialInstance02, "", TimerTextSettings, 2)
            
            # Name prop shows character name
            AssignParameters(NameMaterialInstance01, DisplayName, NameTextSettings, 1)
            AssignParameters(NameMaterialInstance02, "", NameTextSettings, 2)
            
        else if(IsInGracePeriod?):
            # Timer prop shows "Spawned"
            AssignParameters(TimerMaterialInstance01, "Spawned", TimerTextSettings, 1)
            AssignParameters(TimerMaterialInstance02, "", TimerTextSettings, 2)
            
            # Name prop shows character name
            AssignParameters(NameMaterialInstance01, DisplayName, NameTextSettings, 1)
            AssignParameters(NameMaterialInstance02, "", NameTextSettings, 2)
            
        else:
            # Timer prop shows countdown with formatted time
            FormattedTime := FormatTime(TimeRemaining)
            AssignParameters(TimerMaterialInstance01, "In {FormattedTime}", TimerTextSettings, 1)
            AssignParameters(TimerMaterialInstance02, "", TimerTextSettings, 2)
            
            # Name prop shows character name
            AssignParameters(NameMaterialInstance01, DisplayName, NameTextSettings, 1)
            AssignParameters(NameMaterialInstance02, "", NameTextSettings, 2)

    CountdownLoop()<suspends> : void =
        loop:
            Sleep(1.0)
            
            if(IsInGracePeriod?):
                UpdateDisplay()
            else if(IsActive?):
                UpdateDisplay()
            else:
                set TimeRemaining -= 1.0
                if(TimeRemaining <= 0.0):
                    set TimeRemaining = 0.0
                    set IsActive = true
                UpdateDisplay()


GetPurchaseTrigger(Preset : CharacterPreset, MaybeVariant : ?CustomVariant) : ?trigger_device =
    # Prefer variant-specific trigger if the variant matches
    if(IsVar := MaybeVariant?):
        for(VBP : Preset.PropBlueprints.VariantBPs):
            if(VBP.VariantName = IsVar.Name):
                return option{VBP.PurchaseTrigger}   # wrap non-optional device

    # Fallback to the preset-level trigger
    return option{Preset.PurchaseTrigger}           # wrap non-optional device



GetPurchaseSound(Preset : CharacterPreset, MaybeVariant : ?CustomVariant) : audio_player_device =
    if(IsVar := MaybeVariant?):
        for(VBP : Preset.PropBlueprints.VariantBPs):
            if(VBP.VariantName = IsVar.Name , Snd := VBP.PurchaseSound):
                return Snd
    return Preset.PurchaseSound

    # Run the trigger on the next tick in an async context
TriggerNextTick(T : trigger_device, Agent : agent)<suspends> : void =
    Sleep(0.0)          # yield one tick
    T.Trigger(Agent)

SafeTrigger(Trig : ?trigger_device, Agent : agent) : void =
    if (T := Trig?):
        spawn{ TriggerNextTick(T, Agent) }   # call the suspending helper

    


FirePurchaseTriggers(Preset : CharacterPreset, MaybeVariant : ?CustomVariant, Buyer : agent) : void =
    # Fire ONLY the variant trigger if it exists, OTHERWISE fire preset trigger
    var Fired : logic = false
    if(IsVar := MaybeVariant?, IsVar.Name <> "None"):
        for(VBP : Preset.PropBlueprints.VariantBPs, not Fired?):
            if(VBP.VariantName = IsVar.Name, VBP.PurchaseTrigger):
                SafeTrigger(option{VBP.PurchaseTrigger}, Buyer)
                set Fired = true
    
    # Only fire preset trigger if no variant trigger was fired
    if(not Fired?):
        SafeTrigger(option{Preset.PurchaseTrigger}, Buyer)


#A plot that is assigned to a player which can hold characters
TT_SM_SP_PlotClass<localizes>:message = "A class and team selector device that is used to change the class of the player when they claim the plot."
TT_SM_SP_CharacterSlotSets<localizes>:message = "An array of character slot sets that are used to hold the characters that the player owns. Each set can be unlocked over time."
TT_SM_SP_PlotMutator<localizes>:message = "The mutator zone device that is used to detect when a player enters the plot."
TT_SM_SP_PlotLocation<localizes>:message = "The location of the plot in the world that purchased characters move towards."
TT_SM_SP_PlotTriggers<localizes>:message = "The plot triggers that are used to trigger events when a player is added to the plot or when the plot is reset."
TT_SM_SP_BarrierSettings<localizes>:message = "The barrier settings that are used to prevent stealing until the timer runs out."
Steal_Plot_Manager := class(creative_device):
    var StealManager : Steal_Manager = Steal_Manager{}
    @editable{ToolTip := TT_SM_SP_PlotClass} PlotClass : class_and_team_selector_device = class_and_team_selector_device{}
    @editable{ToolTip := TT_SM_SP_CharacterSlotSets} CharacterSlotSets : []CharacterSlotSet = array{}
    @editable{ToolTip := TT_SM_SP_PlotMutator} PlotMutator : mutator_zone_device = mutator_zone_device{}
    @editable{ToolTip := TT_SM_SP_PlotLocation} PlotLocation : transform = transform{}
    @editable{ToolTip := TT_SM_SP_PlotTriggers} PlotTriggers : PlotTrigger = PlotTrigger{}
    @editable{ToolTip := TT_SM_SP_BarrierSettings} BarrierSettings : BarrierSetting = BarrierSetting{}
    @editable UpstairsBarrierSettings : BarrierSetting = BarrierSetting{}
    @editable PlotTeleporter : teleporter_device = teleporter_device{}
    @editable UsernameBillboard : billboard_device = billboard_device{}
    @editable SuccessfulStealTrigger : trigger_device = trigger_device{}
    @editable ClaimIncomeSound : audio_player_device = audio_player_device{}
    @editable PlotResetTrigger : trigger_device = trigger_device{}
    @editable PlotMusic : audio_player_device = audio_player_device{}

    
    var CurrentPlayer : ?agent = false

    MakeUsernameMessage<localizes>(Plr : player) : message =
        "{Plr}"

        # Convert a plain string to a message
    S2M1<localizes>(Text : string) : message = "{Text}"

    UpdateBillboard() : void =
        if (Agent := CurrentPlayer?):
            if (P := player[Agent]):
                # ✅ actual Epic display name via message interpolation
                UsernameBillboard.SetText(MakeUsernameMessage(P))
            else:
                # ✅ still a message (not a string)
                UsernameBillboard.SetText(S2M1("Owned"))
        else:
            # ✅ still a message (not a string)
            UsernameBillboard.SetText(S2M1("Empty"))
    
        # optional, if you want to force-refresh
        UsernameBillboard.UpdateDisplay()
    

    #Returns an empty slot if available
    GetEmptySlot(Agent : agent) : ?CharacterSlot=
        if(SP := StealManager.PlayersStealMap[Agent]):
            for(SlotSet : CharacterSlotSets):
                if(SP.OwnedSlotSets.Find[SlotSet.Index]):
                    for(Slot : SlotSet.CharacterSlots):
                        if(not Slot.CurrentCharacter? and not Slot.IsInProgress?):
                            return option{Slot}
        return false

    HandleBarrier(MAgent : ?agent) : void= if(Agent := MAgent?){spawn{HandleBarrierAsync(Agent)}}

    HandleBarrierAsync(Agent : agent)<suspends> : void=
        if(BarrierSettings.IsRunning?):
            return  # Already running
            
        if(SP := StealManager.PlayersStealMap[Agent]):
            # ✅ SET OWNER for both barriers
            set BarrierSettings.PlotOwner = option{Agent}
            set UpstairsBarrierSettings.PlotOwner = option{Agent}
            
            # BASE BARRIER
            set BarrierSettings.TimeRemaining = BarrierSettings.InitialDuration + SP.AddedTimerTime
            set BarrierSettings.IsRunning = true
            BarrierSettings.BarrierDevice.Enable()
            BarrierSettings.UpdateDisplay()
            spawn{BarrierSettings.CountdownLoop()}
            
            # SLOT SET BARRIERS
            for(SlotSet : CharacterSlotSets , SP.OwnedSlotSets.Find[SlotSet.Index]):
                SlotSet.SlotSetsBarrier.Enable()
            
            # UPSTAIRS BARRIER
            var UpstairsSlotSetIndex : int = 1
            if(SP.OwnedSlotSets.Find[UpstairsSlotSetIndex]):
                if(not UpstairsBarrierSettings.IsRunning?):
                    set UpstairsBarrierSettings.TimeRemaining = UpstairsBarrierSettings.InitialDuration + SP.AddedTimerTime
                    set UpstairsBarrierSettings.IsRunning = true
                    UpstairsBarrierSettings.BarrierDevice.Enable()
                    UpstairsBarrierSettings.UpdateDisplay()
                    spawn{UpstairsBarrierSettings.CountdownLoop()}

                    # Add this new method to Steal_Plot_Manager class:
    DelayedTeleport(Agent : agent)<suspends> : void=
        Sleep(0.3)
        PlotTeleporter.Teleport(Agent)  # You'd need to add PlotTeleporter as @editable

                
            #Adds a player to the plot and changes the class of the player  
    AddPlayer(MAgent : ?agent) : void=
        if(not CurrentPlayer?):
            set CurrentPlayer = MAgent
            if(Agent := MAgent?):
                # ✅ SET BARRIER OWNERS IMMEDIATELY when player claims plot
                set BarrierSettings.PlotOwner = option{Agent}
                set UpstairsBarrierSettings.PlotOwner = option{Agent}
                
                spawn{DelayedTeleport(Agent)}
                PlotClass.ChangeClass(Agent)
                LoadSavedData(Agent)
                PlotTriggers.PlayerIsAddedToPlotTrigger.Trigger(Agent) 
                PlotMusic.Play(Agent)
        UpdateBillboard() 

    LoadSavedData(Agent : agent) : void=
        if(SP := StealManager.PlayersStealMap[Agent]):
            for(SlotSet : CharacterSlotSets):
                if(SP.OwnedSlotSets.Find[SlotSet.Index]):
                    # Animate props up smoothly instead of instant teleport
                    for(idx -> PropToShow : SlotSet.PropsToShowWhenUnlocked):
                        if(OriginalTransform := SlotSet.PropsToShowOriginalTransforms[idx]):
                            spawn{SlotSet.AnimatePropUp(PropToShow, OriginalTransform)}
                    
                    for(PropToHide : SlotSet.PropsToHideWhenUnlocked){PropToHide.Hide()}
    
            for(CharacterData : SP.OwnedCharacters):
                MaybeSelectedSlot := GetEmptySlot(Agent)
                if(SelectedSlot := MaybeSelectedSlot?):
                    var SelectedPreset : ?CharacterPreset = false
                    for(Preset : StealManager.CustomCharacters , not SelectedPreset?):
                        if(Preset.CharacterName = CharacterData.Name):
                            set SelectedPreset = option{Preset}
    
                    var SelectedVariant : ?CustomVariant = false
                    for(Variant : StealManager.Variants , not SelectedVariant?):
                        if(Variant.Name = CharacterData.Variant):
                            set SelectedVariant = option{Variant}
                    
                    if(ActualPreset := SelectedPreset?):
                        var TimeDifference : float = 0.0
                        var VariantBoost : float = 1.0
                        if(V := SelectedVariant? , V.Name <> "None"){ set VariantBoost = V.IncomeBoost }
                        var RealIncome : float = ActualPreset.Income.Amount * VariantBoost
                        if(StealManager.CharacterHeldValueSettings.ApplyBoostPreCollection? , PR := StealManager.ResourceManager.PlayersMap[SP.Player]):
                            CorrectResource := PR.GetResource(ActualPreset.Income.ResourceName)
                            set RealIncome *= CorrectResource.ResourceBoostAmount
    
                        if(TimeDifferenceNoDecimal := Int[GetSecondsSinceEpoch() - SP.LastOnlineTime] * 1.0){set TimeDifference = TimeDifferenceNoDecimal}
                        NewHeldValue := CharacterData.HeldValue + ((RealIncome * TimeDifference) * StealManager.OfflineResourceCollectionMultiplier)
                        set CharacterData.HeldValue = NewHeldValue
    
                        NewCharacter := DynamicCharacter{
                            StealManager := StealManager
                            Preset := ActualPreset
                            CurrentButton := MovingButton{}
                            MaybeVariant := SelectedVariant
                        }
                        set SelectedSlot.HeldAmount = CharacterData.HeldValue
                        spawn{NewCharacter.InPlotState(Agent , SelectedSlot , CharacterData)}
        


    Reset(Agent : agent , ResetProps : logic) : void=
        if(SP := StealManager.PlayersStealMap[Agent]):
            for(SlotSet : CharacterSlotSets):
                if(SP.OwnedSlotSets.Find[SlotSet.Index]):
                    if(ResetProps?):
                        # Move PropsToShow back underground using stored transforms
                        for(idx -> PropToShow : SlotSet.PropsToShowWhenUnlocked):
                            PropToShow.Hide()
                            if(OriginalTransform := SlotSet.PropsToShowOriginalTransforms[idx]):
                                UndergroundTransform := transform{
                                    Translation := vector3{
                                        X := OriginalTransform.Translation.X, 
                                        Y := OriginalTransform.Translation.Y, 
                                        Z := -10000.0
                                    },
                                    Rotation := OriginalTransform.Rotation,
                                    Scale := OriginalTransform.Scale
                                }
                                if(PropToShow.TeleportTo[UndergroundTransform]){}
                        
                        # Show PropsToHide in their original positions
                        for(PropToHide : SlotSet.PropsToHideWhenUnlocked){
                            PropToHide.Show()
                        }
                    
                    for(Slot : SlotSet.CharacterSlots):
                        if(HasCharacter := Slot.CurrentCharacter?):
                            HasCharacter.Reset()
                        set Slot.CurrentCharacter = false
                        set Slot.IsInProgress = false
                        set Slot.HeldAmount = 0.0
                        Slot.UpdateDisplayInfo()
        
        # ✅ ONLY clear barrier state, DON'T clear PlotOwner
        set BarrierSettings.IsRunning = false
        set BarrierSettings.TimeRemaining = 0.0
        # ❌ REMOVED: set BarrierSettings.PlotOwner = false
        BarrierSettings.BarrierDevice.Disable()
        BarrierSettings.UpdateDisplay()
        
        set UpstairsBarrierSettings.IsRunning = false
        set UpstairsBarrierSettings.TimeRemaining = 0.0
        # ❌ REMOVED: set UpstairsBarrierSettings.PlotOwner = false
        UpstairsBarrierSettings.BarrierDevice.Disable()
        UpstairsBarrierSettings.UpdateDisplay()

        PlotMusic.Stop(Agent)
        
        set CurrentPlayer = false
        PlotTriggers.PlotIsResetTrigger.Trigger()
        UpdateBillboard()

#The Main Creative Device Class
TT_SM_Device_Rarities<localizes>:message = "All of the rarities that can be used for the characters. Ensure these are added in order of most likely to least"
TT_SM_Device_Variants<localizes>:message = "All of the variants that can be used for the characters."
TT_SM_Device_Characters<localizes>:message = "All of the characters that can spawn in the game."
TT_SM_Device_ConveyerButtons<localizes>:message = "Buttons that can be used to purchased spawned characters. You must create a button for every potential character that can be spawned at one time (Not including the characters in plots)."
TT_SM_Device_StealablePlots<localizes>:message = "An array of plots where player's claim to hold their characters. You must create a plot for every player in the game."
TT_SM_Device_ConveyerSettings<localizes>:message = "Settings used to control the spawning of characters on the conveyer."
TT_SM_Device_CharacterHeldValueSettings<localizes>:message = "Settings used to control how the held value of characters in character slots is displayed."
TT_SM_Device_AutoAssignPlot<localizes>:message = "If enabled, players will automatically be assigned a plot when they join the game."
TT_SM_Device_FailureHUDs<localizes>:message = "A collection of HUDs that can be used to display failure messages to players."
TT_SM_Device_AllEvents<localizes>:message = "All of the events that can be triggered in the game."
TT_SM_Device_ResetSavedDataAndPlotTrigger<localizes>:message = "A trigger device that when triggered will reset the players saved data (All Characters) and plot."
TT_SM_Device_PlayerBarrierTimerModifiers<localizes>:message = "An array of modifiers that can be used to modify the player's barrier time."
TT_SM_Device_OfflineResourceCollectionMultiplier<localizes>:message = "The multiplier applied to resource collection when offline."
Steal_Manager := class(creative_device):
    PersistenceManager : Steal_Persistence_Manager = Steal_Persistence_Manager{}
    @editable{ToolTip := TT_ResourceManager} ResourceManager : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_SM_Device_Rarities} Rarities : []CustomRarity = array{}
    @editable{ToolTip := TT_SM_Device_Variants} Variants : []CustomVariant = array{CustomVariant{Name := "None"}}
    @editable CharacterTrackers : []CharacterTracker = array{}
    @editable CharacterCheckers : []CharacterChecker = array{}
    @editable{ToolTip := TT_SM_Device_Characters} CustomCharacters : []CharacterPreset = array{}
    @editable{ToolTip := TT_SM_Device_ConveyerButtons} ConveyerButtons : []MovingButton = array{}
    @editable{ToolTip := TT_SM_Device_StealablePlots} StealablePlots : []Steal_Plot_Manager = array{}
    @editable{ToolTip := TT_SM_Device_ConveyerSettings} ConveyerSettings : ConveyerSetting = ConveyerSetting{}
    @editable{ToolTip := TT_SM_Device_CharacterHeldValueSettings} CharacterHeldValueSettings : CharacterHeldValueSetting = CharacterHeldValueSetting{}
    @editable{ToolTip := TT_SM_Device_AutoAssignPlot} AutoAssignPlot : logic = false
    @editable{ToolTip := TT_SM_Device_FailureHUDs} FailureHUDs : HUDCollection = HUDCollection{}
    @editable{ToolTip := TT_SM_Device_AllEvents} AllEvents : []CustomEvent = array{}
    @editable{ToolTip := TT_SM_Device_PlayerBarrierTimerModifiers} PlayerBarrierTimerModifiers : []PlayerBarrierTimerModifier = array{}
    @editable{ToolTip := TT_SM_Device_OfflineResourceCollectionMultiplier} OfflineResourceCollectionMultiplier : float = 1.0
    @editable ResetInProgressHUD : hud_message_device = hud_message_device{}
    @editable EnableLuckyRot : logic = false
    @editable LuckyRotConfigs : []LuckyRotConfig = array{}   # NEW: set one entry per Lucky Rot preset
    @editable LuckyRotReadyHUD : hud_message_device = hud_message_device{}     # keep using your HUDs
    @editable LuckyRotOpeningHUD : hud_message_device = hud_message_device{}
    @editable LuckyRotRevealVFXProp : creative_prop_asset = DefaultCreativePropAsset
    @editable LuckyRotRevealVFXDuration : float = 2.0
    @editable AllPlayerSpawners : []player_spawner_device = array{}
    @editable BeingStolenHUD : hud_message_device = hud_message_device{}
    @editable ScheduledSpawns : []ScheduledCharacterSpawn = array{}
    @editable StartingResources : []GainableResource = array{}
    var CurrentEvent : ?CustomEvent = false
    var PlayersStealMap : [player]Player_Steal_Data = map{}
    var IsResetting : logic = false
    var IsLoadingSavedData : logic = false
    var ResetGeneration : int = 0
    var ActiveCharacters : []DynamicCharacter = array{}

    #Initializes everything
    OnBegin<override>()<suspends>:void=
        CreateInitialDataIndicators()
        Sleep(0.0)
        InitializePlots()
        Sleep(0.0)
        InitializeEvents()
        Sleep(0.0)
        InitializeModifiers()
        for(Tracker : CharacterTrackers):
            set Tracker.StealManager = Self
        
        for(Checker : CharacterCheckers):
            set Checker.StealManager = Self
            Checker.CheckTrigger.TriggeredEvent.Subscribe(Checker.HandleCheck)
        Sleep(0.0)
        spawn{InitializeConveyer()}
        spawn{UpdatePlayerOnlineTimeLoop()}
        for(Player : GetPlayspace().GetPlayers()){InitializePlayer(Player)}
        GetPlayspace().PlayerAddedEvent().Subscribe(InitializePlayer)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        for(PS : AllPlayerSpawners){PS.SpawnedEvent.Subscribe(OnPlayerSpawned)}
        

    OnPlayerSpawned(Agent : agent) : void=
        OwnedPlot := FindPlot(Agent)
        if(OwnedPlot.CurrentPlayer?):  # Check if it's a real plot with a player
            OwnedPlot.PlotTeleporter.Teleport(Agent)

    #Adds players to the player map
    InitializePlayer(InAgent : agent) : void=
        if:
            InPlayer := player[InAgent]
            not PlayersStealMap[InPlayer]
            set PlayersStealMap[InPlayer] = Player_Steal_Data{Player := InPlayer, StealManager := Self}
            SP := PlayersStealMap[InPlayer]
        then:
            LoadPersistence(InPlayer)
            # Update all trackers when player joins
            for(Tracker : CharacterTrackers):
                Tracker.UpdateTracker(InAgent)
            spawn{AddDefaultSlotSets(InPlayer)}
            if(SP.LastOnlineTime <= 0.0):
                CurrentTime := GetSecondsSinceEpoch()
                set SP.LastOnlineTime = CurrentTime
                PersistenceManager.UpdatePlayerOnlineTime(InPlayer, CurrentTime)

                if(PR := ResourceManager.PlayersMap[InAgent]):
                    PR.Collect(StartingResources)

            if(AutoAssignPlot?):
                spawn{AssignPlot(InAgent)}

                    # Returns true if Name matches any configured Lucky Rot CharacterName
    IsLuckyRotName(Name : string) : logic =
        if (LuckyRotConfigs.Length <= 0):
            return false
        for (C : LuckyRotConfigs):
            if (C.CharacterName = Name):
                return true
        return false

    # Returns the config for a Lucky Rot preset name (or false)
    GetLuckyRotConfigByName(Name : string) : ?LuckyRotConfig =
        for (C : LuckyRotConfigs):
            if (C.CharacterName = Name):
                return option{C}
        return false


    #Removes players from the player map and calls the reset function whenever the player leaves
    OnPlayerRemoved(InPlayer : player) : void=
        CurrentTime := GetSecondsSinceEpoch()
        PersistenceManager.UpdatePlayerOnlineTime(InPlayer, CurrentTime)
        
        # ✅ DISPOSE AND RESET ALL SLOT STATE before the player leaves
        OwnedPlot := FindPlot(InPlayer)
        for(SlotSet : OwnedPlot.CharacterSlotSets):
            for(Slot : SlotSet.CharacterSlots):
                # Dispose character prop
                if(Char := Slot.CurrentCharacter?):
                    if(Char.CurrentProp.IsValid[]):
                        Char.CurrentProp.Dispose()
                    # ✅ CRITICAL: Clear the CurrentCharacter reference
                    set Slot.CurrentCharacter = false
                
                # ✅ RESET SLOT STATE
                set Slot.IsInProgress = false
                set Slot.HeldAmount = 0.0
                set Slot.IsLuckyRot = false
                set Slot.LuckyRotEndTime = 0.0
                set Slot.OriginalOwner = false
                set Slot.LuckyRotConfigName = ""
                
                # Hide display banner
                if(Slot.DisplayHeldValueProp.IsValid[]):
                    Slot.DisplayHeldValueProp.Hide()
                
                # Disable and clear buttons
                Slot.StealButton.Disable()
                Slot.SellButton.Disable()
                Slot.StealButton.SetInteractionText(StringToMessage(""))
                Slot.SellButton.SetInteractionText(StringToMessage(""))
                
                # ✅ Clear the display
                Slot.UpdateDisplayInfo()
        
        if:
            PlayersStealMap[InPlayer]
            NewList := PlayersStealMap.WithRemovedKey(InPlayer)?
            set PlayersStealMap = NewList
        
        OwnedPlot.Reset(InPlayer, true)

    #Loads the players persistence if they have any
    LoadPersistence(InPlayer : player) : void=
        PersistenceManager.InitializePlayer(InPlayer)
        if(SP := PlayersStealMap[InPlayer] , SavedStats := PlayerStatsMap[InPlayer]):
            set SP.AddedTimerTime = SavedStats.AddedTimerTime
            set SP.LastOnlineTime = SavedStats.LastOnlineTime
            set SP.OwnedSlotSets = SavedStats.SlotSets
            for(CharacterData : SavedStats.OwnedCharacters):
                NewCharacterData := Character_Data{
                    Name := CharacterData.CharacterName
                    HeldValue := CharacterData.HeldValue
                    Count := CharacterData.Count
                    Variant := CharacterData.Variant
                }
                set SP.OwnedCharacters += array{NewCharacterData}

    #Adds the default slot sets to the player if they do not have any
    AddDefaultSlotSets(InPlayer : player)<suspends> : void=
        Sleep(0.1)
        if(SP := PlayersStealMap[InPlayer] , Pl := StealablePlots[0]):
            if(SP.OwnedSlotSets.Length <= 0):
                for(idx -> SS : Pl.CharacterSlotSets):
                    if(UnlockTrigger := SS.UnlockTrigger?):
                    else:
                        if(not SP.OwnedSlotSets.Find[idx]):
                            set SP.OwnedSlotSets += array{idx}
                            PersistenceManager.UpdatePlayerSlotSets(InPlayer, SP.OwnedSlotSets)

    # NEW: Handler for plot-specific reset triggers
    OnPlotResetTriggered(MAgent : ?agent) : void =
        if(Agent := MAgent?):
            # Find which plot this agent owns
            for(Plot : StealablePlots):
                if(Plot.CurrentPlayer? = Agent):
                    spawn{ ResetSavedData(MAgent) }

    OnResetTriggered(MAgent : ?agent) : void =
        spawn{ ResetSavedData(MAgent) }
    
    ResetSavedData(MAgent : ?agent)<suspends> : void =
        if(Agent := MAgent?):
            if(SP := PlayersStealMap[Agent]):
                set ResetGeneration += 1

                set IsResetting = true
                ResetInProgressHUD.Show(Agent)
                
                Sleep(2.5)
                
                OwnedPlot := FindPlot(Agent)
    
                # DISABLE ALL SLOT BUTTONS
                for(SlotSet : OwnedPlot.CharacterSlotSets):
                    for(Slot : SlotSet.CharacterSlots):
                        Slot.StealButton.Disable()
                        Slot.SellButton.Disable()
                        Slot.StealButton.SetInteractionText(StringToMessage(""))
                        Slot.SellButton.SetInteractionText(StringToMessage(""))
                
                # Collect income
                for(SlotSet : OwnedPlot.CharacterSlotSets):
                    if(SP.OwnedSlotSets.Find[SlotSet.Index]):
                        for(Slot : SlotSet.CharacterSlots):
                            if(Slot.CurrentCharacter?){
                                Slot.CollectIncome(option{Agent})
                            }
                
                # Clear persistence
                for(CharacterData : SP.OwnedCharacters){
                    SP.RemoveCharacter(CharacterData)
                }
                set SP.OwnedCharacters = array{}
                
                OwnedPlot.Reset(Agent, true)
                
                Sleep(5.0)
                
                # Clear all buttons BUT KEEP THEM DISABLED
                for(B : ConveyerButtons){
                    B.Button.SetInteractionText(StringToMessage(""))
                    B.Button.Disable()  # STAY DISABLED
                    set B.IsAvailable = true
                    set B.IsResetting = false
                    set B.OwnerGeneration = -1
                }
                
                Sleep(1.5)
    
                # KEEP BUTTONS DISABLED - don't enable yet!
                # Remove this block:
                # for(B : ConveyerButtons){
                #     B.Button.Enable()
                # }
    
                set IsLoadingSavedData = true
                
                Sleep(0.2)
                OwnedPlot.AddPlayer(option{Agent})  # Loads saved data
                
                Sleep(3.0)  # Wait for saved characters to grab buttons
                
                # NOW enable buttons for conveyor
                for(B : ConveyerButtons){
                    B.Button.Enable()
                }
                
                # Resume conveyor
                set IsResetting = false
                set IsLoadingSavedData = false
    
                ResetInProgressHUD.Hide(Agent)
                            

    DelayedReAddAfterReset(Agent : agent, Plot : Steal_Plot_Manager)<suspends> : void =
        # CRITICAL: Wait for ALL async operations to complete
        Sleep(2.5)  # Increased significantly
        
        # Force-clear ALL conveyor buttons
        for(B : ConveyerButtons){
            B.Button.SetInteractionText(StringToMessage(""))
            B.Button.Disable()  
            if(not B.IsAvailable?){
                set B.IsResetting = false
                B.Reset()  # Force reset any stuck buttons
            }
        }
        
        Sleep(0.5)  # Let button resets settle

            # Re-enable after clear
        for(B : ConveyerButtons){
            B.Button.Enable()  # ADD THIS
        }
        
        # Verify buttons are truly ready
        var AllReady : logic = true
        var CheckAttempts : int = 0
        loop:
            set AllReady = true
            for(B : ConveyerButtons){
                if(not B.IsAvailable? or B.IsResetting?){
                    set AllReady = false
                }
            }
            
            if(AllReady?){ break }
            
            Sleep(0.2)
            set CheckAttempts += 1
            if(CheckAttempts > 10){ break }  # Safety exit after 2 seconds
        
        Plot.AddPlayer(option{Agent})
        
        # Reopen conveyor LAST
        set IsResetting = false


    #Assigns a plot to the player if auto assign is enabled
    AssignPlot(InAgent : agent)<suspends> : void=
        Sleep(0.1)
        var HasFound : logic = false
        for(PL : StealablePlots , not HasFound?):
            if(PL.CurrentPlayer = false):
                PL.AddPlayer(option{InAgent})
                set HasFound = true

    InitializeConveyer()<suspends> : void =
        # Initialize scheduled spawns
        for(Schedule : ScheduledSpawns):
            set Schedule.StealManager = Self
            set Schedule.TimeRemaining = Schedule.Duration
            Schedule.Initialize()
            spawn{Schedule.CountdownLoop()}
        
        loop:
            Sleep(ConveyerSettings.Frequency)
    
            # 1) Choose a character - CHECK SCHEDULED SPAWNS FIRST
            var MaybeSelected : ?CharacterPreset = false
            
            # Check if any scheduled spawn is active
            for(Schedule : ScheduledSpawns, not MaybeSelected?):
                if(Schedule.IsActive?):
                    # Start grace period
                    set Schedule.IsInGracePeriod = true
                    set Schedule.IsActive = false  # Clear it immediately
                    Schedule.UpdateDisplay()
                    
                    # NEW: Check if spawning by rarity instead of specific character
                    if(Schedule.SpawnSpecificRarity <> ""):
                        # Build pool of characters matching this rarity
                        var RarityPool : []CharacterPreset = array{}
                        for(Preset : CustomCharacters):
                            if(Preset.Rarity = Schedule.SpawnSpecificRarity):
                                set RarityPool += array{Preset}
                        
                        # Pick random from pool
                        if(RarityPool.Length > 0):
                            RandomIdx := GetRandomInt(0, RarityPool.Length - 1)
                            set MaybeSelected = option{RarityPool[RandomIdx]}
                    else:
                        # Original behavior: find specific character by name
                        for(Preset : CustomCharacters):
                            if(Preset.CharacterName = Schedule.CharacterName):
                                set MaybeSelected = option{Preset}
                    
                    # Reset after grace period
                    spawn{ResetScheduleAfterGrace(Schedule)}

                # If no scheduled spawn, use normal selection
                if(not MaybeSelected?):
                    set MaybeSelected = SelectCharacter()
                
                if (Selected := MaybeSelected?) {
    
                    var MaybeVariant : ?CustomVariant = false
                    var CanSpawn : logic = true
    
                    # 2) Event-aware variant selection
                    if (ACurrentEvent := CurrentEvent?, VList := ACurrentEvent.OnlyAllowCertainVariants?) {
                        var Pool : []CustomVariant = array{}
    
                        for (Name : VList) {
                            if (Name <> "None") {
                                for (V : Variants) {
                                    if (V.Name = Name) {
                                        var Supported : logic = false
                                        for (BP : Selected.PropBlueprints.VariantBPs) {
                                            if (BP.VariantName = Name) { set Supported = true }
                                        }
                                        if (Supported?) { set Pool += array{V} }
                                    }
                                }
                            }
                        }
    
                        if (Pool.Length > 0) {
                            Idx := GetRandomInt(0, Pool.Length - 1)
                            set MaybeVariant = option{ Pool[Idx] }
                        } else {
                            set CanSpawn = false
                        }
                    } else {
                        set MaybeVariant = GetVariant()
                    }
    
                    # 3) Spawn the character
                    if (CanSpawn?) {
                        NewDynamicCharacter := DynamicCharacter{
                            StealManager := Self,
                            Preset := Selected,
                            CurrentButton := MovingButton{},
                            MaybeVariant := MaybeVariant
                        }
    
                        set ActiveCharacters += array{NewDynamicCharacter}
    
                        spawn { NewDynamicCharacter.ConveyerState() }
                    }
                }
            
                
                
    ResetScheduleAfterGrace(Schedule : ScheduledCharacterSpawn)<suspends> : void =
        Sleep(Schedule.GracePeriod)
        Schedule.ResetTimer()
        Schedule.UpdateDisplay()  
                
                

    #Selects a character based on the rarity and the current event
    SelectCharacter() : ?CharacterPreset=
        var CharacterPool : []CharacterPreset = CustomCharacters
        if(CE := CurrentEvent?):
            if(NewCharacterList := CE.OnlyAllowCertainCharacters?):
                set CharacterPool = array{}
                for(Char : CustomCharacters):
                    if(NewCharacterList.Find[Char.CharacterName]):
                        set CharacterPool += array{Char}
                if(CharacterPool.Length <= 0):
                    set CharacterPool = CustomCharacters

                if (VariantList := CE.OnlyAllowCertainVariants?):
                    var FilteredPool : []CharacterPreset = array{}
                    for (Char : CharacterPool):
                        for (AllowedVariantName : VariantList):
                            for (VBP : Char.PropBlueprints.VariantBPs):
                                if (VBP.VariantName = AllowedVariantName):
                                    var CharExists : logic = false
                                    for (ExistingChar : FilteredPool):
                                        if (ExistingChar.CharacterName = Char.CharacterName):   # <<< change
                                            set CharExists = true
                                    if (CharExists = false):
                                        set FilteredPool += array{Char}
                
                    if (FilteredPool.Length <= 0):
                        return false                                   # <<< hard stop: no eligible chars
                    set CharacterPool = FilteredPool
                    
    

        MaybeRarity := GetRarity(CharacterPool)
        if(SelectedRarity := MaybeRarity?):
            var AvailableCharacters : []CharacterPreset = array{}
            for(Character : CharacterPool):
                if(Character.Rarity = SelectedRarity.Name):
                    if(RequiredEvent := Character.RequireEvent?):
                        if(TheCurrentEvent := CurrentEvent? , TheCurrentEvent.EventName = RequiredEvent):
                            set AvailableCharacters += array{Character}
                    else:
                        set AvailableCharacters += array{Character}
            if:
                AvailableCharacters.Length > 0
                RandomIndex := GetRandomInt(0, AvailableCharacters.Length - 1)
                SelectedCharacter := AvailableCharacters[RandomIndex]
            then:
                return option{SelectedCharacter}
        false

    #Selects a rarity based on the character pool and the current event
    GetRarity(CharacterPool : []CharacterPreset) : ?CustomRarity=
        var RarityPoolFromChars : []CustomRarity = array{}
        for(Char : CharacterPool):
            MaybeR := ReturnRarity(Char.Rarity)
            if(R := MaybeR? , not RarityPoolFromChars.Find[R]):
                set RarityPoolFromChars += array{R}

        if(RarityPoolFromChars.Length <= 0):
            return false

        # Intersect with rarity whitelist (if any)
        var RarityPool : []CustomRarity = RarityPoolFromChars
        if(CE := CurrentEvent?):
            if(OnlyRar := CE.OnlyAllowCertainRarities?):
                var Tmp : []CustomRarity = array{}
                for(R : RarityPoolFromChars):
                    if(OnlyRar.Find[R.Name]):
                        set Tmp += array{R}
                if(Tmp.Length <= 0):
                    return false
                set RarityPool = Tmp

        # Apply boost as multiplicative bias (avoid shifting random floor)
        var EffChances : []float = array{}
        var Total : float = 0.0
        var BoostOn : logic = false
        var BoostThreshold : float = 0.0
        if(CE := CurrentEvent?):
            if(BR := CE.BoostRarities?){ set BoostOn = true ; set BoostThreshold = BR }

        #CHANGE
        for(R : RarityPool):
            var W : float = R.Chance
            if(BoostOn?):
                # Example policy: rarities >= threshold get 1.25x; others 0.85x
                if(W >= BoostThreshold){ set W *= 1.25 } else { set W *= 0.85 }
            if(W < 0.0){ set W = 0.0 }
            set EffChances += array{W}
            set Total += W

        if(Total <= 0.0):
            return false

        # Weighted pick over [0, Total]
        Pick := GetRandomFloat(0.0, Total)
        var Run : float = 0.0
        for(idx -> W : EffChances):
            set Run += W
            if(Pick <= Run):
                return option{RarityPool[idx]}

        return option{RarityPool[RarityPool.Length - 1]}

    #Selects a variant based on the current event/rarities
    GetVariant() : ?CustomVariant=
        var Minimum : float = 0.0
        var VariantPool : []CustomVariant = Variants
        if(ACurrentEvent := CurrentEvent?):
            if(NewVariantList := ACurrentEvent.OnlyAllowCertainVariants?):
                set VariantPool = array{}
                for(Vari : Variants):
                    if(NewVariantList.Find[Vari.Name]):
                        if(Vari.Name <> "None"):                      # <<< strip None
                            set VariantPool += array{Vari}
        
                if(VariantPool.Length <= 0):
                    return false                                      # <<< do not fall back
        
                if(VariantPool.Length = 1):
                    return option{VariantPool[0]}
                else:
                    RandomIndex := GetRandomInt(0, VariantPool.Length - 1)
                    return option{VariantPool[RandomIndex]}
        


        # Build weights from Variant.Chance and apply optional boost as multiplier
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
                    set Base = Base * 1.25
                else:
                    set Base = Base * 0.85
            if(Base < 0.0){ set Base = 0.0 }
            set Weights += array{Base}
            set TotalWeight += Base

        if(TotalWeight <= 0.0):
            return false

        Pick := GetRandomFloat(0.0, TotalWeight)
        var Running : float = 0.0
        for(idx -> W : Weights):
            set Running += W
            if(Pick <= Running):
                if(VariantPool[idx].Name = "None"):
                    # Check if event forces a variant
                    if(ACurrentEvent := CurrentEvent?, NewVariantList := ACurrentEvent.OnlyAllowCertainVariants?):
                        # Event wants specific variants, pick one randomly
                        NonNoneVariants := for(V : VariantPool, V.Name <> "None") { V }
                        if(NonNoneVariants.Length > 0):
                            RandIdx := GetRandomInt(0, NonNoneVariants.Length - 1)
                            return option{NonNoneVariants[RandIdx]}
                    return false
                else:
                    return option{VariantPool[idx]}
        
        # Final fallback
        if(ACurrentEvent := CurrentEvent?, NewVariantList := ACurrentEvent.OnlyAllowCertainVariants?, VariantPool.Length > 0):
            # Event restricts variants, always return one
            NonNoneVariants := for(V : VariantPool, V.Name <> "None") { V }
            if(NonNoneVariants.Length > 0):
                return option{NonNoneVariants[0]}
        return option{VariantPool[0]}

    #Updates the players last online time every 10 seconds for every player in game
    UpdatePlayerOnlineTimeLoop()<suspends> : void=
        loop:
            Sleep(10.0)
            CurrentTime := GetSecondsSinceEpoch()
            for(Player : GetPlayspace().GetPlayers() , SP := PlayersStealMap[Player]):
                set SP.LastOnlineTime = CurrentTime
                PersistenceManager.UpdatePlayerOnlineTime(Player, CurrentTime)

    #Initializes the modifiers for the player barrier timer
    InitializeModifiers() : void=
        for(Modifier : PlayerBarrierTimerModifiers):
            set Modifier.StealManager = Self
            Modifier.ActivateTrigger.TriggeredEvent.Subscribe(Modifier.HandleModifier)

    InitializeEvents() : void =
        for(Event : AllEvents):
            set Event.StealManager = Self
            Event.StartEventTrigger.TriggeredEvent.Subscribe(Event.StartEvent)
            # Store original positions for PropsToShow and teleport underground
            for(Prop : Event.PropsToShow):
                set Event.PropsToShowOriginalTransforms += array{Prop.GetTransform()}
                Prop.Hide()
                if(Prop.TeleportTo[vector3{X := Prop.GetTransform().Translation.X, Y := Prop.GetTransform().Translation.Y, Z := -10000.0}, Prop.GetTransform().Rotation]){}
            # Store original positions for PropsToHide
            for(Prop : Event.PropsToHide):
                set Event.PropsToHideOriginalTransforms += array{Prop.GetTransform()}

    #Initializes the data indicators for the characters
    CreateInitialDataIndicators() : void=
        for(Character : CustomCharacters):
            NewDataIndicator := BaseDataIndicator:
                ResourceName := Character.CharacterName
                ConvertToNumber := false
                InitialValue := "false"
            set ResourceManager.DataIndicatorDetails.BaseDataIndicators += array{NewDataIndicator}

        #Initializes the plots
    InitializePlots() : void=
        for(Plot : StealablePlots):
            set Plot.StealManager = Self
            Plot.PlotTriggers.ManualAddPlayerToPlotTrigger.TriggeredEvent.Subscribe(Plot.AddPlayer)
            Plot.BarrierSettings.RefreshTrigger.TriggeredEvent.Subscribe(Plot.HandleBarrier)
            Plot.PlotResetTrigger.TriggeredEvent.Subscribe(OnPlotResetTriggered)

            # Initialize barrier display materials
            set Plot.BarrierSettings.StealManager = Self
            set Plot.BarrierSettings.DisplayProp = Plot.BarrierSettings.BarrierDisplayProp
            if(Plot.BarrierSettings.DisplayProp.IsValid[]):
                Plot.BarrierSettings.DisplayProp.SetMaterial(Plot.BarrierSettings.MaterialInstance01, ?Index := 1)
                Plot.BarrierSettings.DisplayProp.SetMaterial(Plot.BarrierSettings.MaterialInstance02, ?Index := 2)
                Plot.BarrierSettings.DisplayProp.SetMaterial(Plot.BarrierSettings.MaterialInstance03, ?Index := 0)
                MaterialInstanceBlank1 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                Plot.BarrierSettings.DisplayProp.SetMaterial(MaterialInstanceBlank1, ?Index := 3)
                Plot.BarrierSettings.DisplayProp.SetMaterial(MaterialInstanceBlank1, ?Index := 4)
                Plot.BarrierSettings.UpdateDisplay()
            
            # Initialize upstairs barrier display materials
            set Plot.BarrierSettings.StealManager = Self
            set Plot.UpstairsBarrierSettings.DisplayProp = Plot.UpstairsBarrierSettings.BarrierDisplayProp
            if(Plot.UpstairsBarrierSettings.DisplayProp.IsValid[]):
                Plot.UpstairsBarrierSettings.DisplayProp.SetMaterial(Plot.UpstairsBarrierSettings.MaterialInstance01, ?Index := 1)
                Plot.UpstairsBarrierSettings.DisplayProp.SetMaterial(Plot.UpstairsBarrierSettings.MaterialInstance02, ?Index := 2)
                Plot.UpstairsBarrierSettings.DisplayProp.SetMaterial(Plot.UpstairsBarrierSettings.MaterialInstance03, ?Index := 0)
                MaterialInstanceBlank2 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                Plot.UpstairsBarrierSettings.DisplayProp.SetMaterial(MaterialInstanceBlank2, ?Index := 3)
                Plot.UpstairsBarrierSettings.DisplayProp.SetMaterial(MaterialInstanceBlank2, ?Index := 4)
                Plot.UpstairsBarrierSettings.UpdateDisplay()
            
            Plot.UpdateBillboard()
            
            for(idx -> SlotSet : Plot.CharacterSlotSets):
                set SlotSet.Index = idx
                set SlotSet.StealManager = Self
                if(UnlockTrigger := SlotSet.UnlockTrigger?):
                    UnlockTrigger.TriggeredEvent.Subscribe(SlotSet.HandleUnlock)
                # Store original transforms and move underground
                for(PropToShow : SlotSet.PropsToShowWhenUnlocked):
                    set SlotSet.PropsToShowOriginalTransforms += array{PropToShow.GetTransform()}
                    CurrentTransform := PropToShow.GetTransform()
                    UndergroundTransform := transform{
                        Translation := vector3{X := CurrentTransform.Translation.X, Y := CurrentTransform.Translation.Y, Z := -10000.0},
                        Rotation := CurrentTransform.Rotation,
                        Scale := CurrentTransform.Scale
                    }
                    if(PropToShow.TeleportTo[UndergroundTransform]){}
                
                # PropsToHide stay visible initially
                for(PropToHide : SlotSet.PropsToHideWhenUnlocked){PropToHide.Show()}
                for(PropToHide : SlotSet.PropsToHideWhenUnlocked){PropToHide.Show()}
                for(Slot : SlotSet.CharacterSlots):
                    Slot.IsStolenProp.Hide()
                    set Slot.StealManager = Self
                    Slot.ClaimIncomeTrigger.TriggeredEvent.Subscribe(Slot.CollectIncome)
                    Slot.StealButton.Disable()
                    Slot.SellButton.Disable()

                    if(CharacterHeldValueSettings.HeldValueInfoSettings.Camera_Facing = FaceCamera.Face_Camera_On_Axis or CharacterHeldValueSettings.HeldValueInfoSettings.Camera_Facing = FaceCamera.Face_Camera):
                        if(Slot.DisplayHeldValueProp.TeleportTo[transform{Translation := Slot.DisplayHeldValueProp.GetTransform().Translation, Rotation := IdentityRotation().ApplyWorldRotationZ(3.14159), Scale := Slot.DisplayHeldValueProp.GetTransform().Scale}]){}
                    Slot.DisplayHeldValueProp.SetMaterial(Slot.MaterialInstance01, ?Index := 1)  
                    Slot.DisplayHeldValueProp.SetMaterial(Slot.MaterialInstance02, ?Index := 2)
                    Slot.DisplayHeldValueProp.SetMaterial(Slot.MaterialInstance03, ?Index := 0)
                    MaterialInstanceBlank : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
                    Slot.DisplayHeldValueProp.SetMaterial(MaterialInstanceBlank, ?Index := 3)
                    Slot.DisplayHeldValueProp.SetMaterial(MaterialInstanceBlank, ?Index := 4)

    #Finds the plot that the player owns and returns it
    FindPlot(Agent : agent) : Steal_Plot_Manager=
        for(Plot : StealablePlots):
            if(Plot.CurrentPlayer? = Agent):
                return Plot
        return Steal_Plot_Manager{}

    GetAvailableButtonWithText(PriceText : message, TargetGen : int, CharacterName : string)<suspends> : ?MovingButton =
        # CRITICAL: Reject stale requests immediately
        if(TargetGen <> ResetGeneration):
            return false
        
        var Attempts : int = 0
        
        loop:
            # Check generation each iteration
            if(TargetGen <> ResetGeneration):
                return false
            
            # ONLY search buttons assigned to THIS character
            for(Button : ConveyerButtons):
                if(Button.AssignedCharacterName = CharacterName):
                    if(Button.IsAvailable? and not Button.IsResetting? and Button.OwnerGeneration = -1):
                        # LOCK IT IMMEDIATELY
                        set Button.IsAvailable = false
                        set Button.IsResetting = true
                        set Button.OwnerGeneration = TargetGen
                        
                        # Force-clear any stale text
                        Button.Button.SetInteractionText(StringToMessage(""))
                        Button.Button.Disable()
                        
                        Sleep(0.02)
                        
                        # Triple verify BEFORE setting text
                        if(Button.OwnerGeneration = TargetGen and TargetGen = ResetGeneration and not Button.IsAvailable?):
                            Button.Button.SetInteractionText(PriceText)
                            
                            if(Button.Button.TeleportTo[vector3{X:= -5000.0, Y:= -5000.0, Z:= -5000.0}, rotation{}]){}
                            Sleep(0.15)
                            
                            set Button.IsResetting = false
                            Button.Button.Enable()
                            return option{Button}
                        else:
                            # Generation changed - abort
                            Button.Button.SetInteractionText(StringToMessage(""))
                            Button.Button.Disable()
                            set Button.IsAvailable = true
                            set Button.IsResetting = false
                            set Button.OwnerGeneration = -1
                            return false
            
            Sleep(0.2)
            set Attempts += 1
            
            if(Attempts > 30):
                # No dedicated button available for this character
                return false
        

    #Returns a rarity based on the name
    ReturnRarity(RarityName : string) : ?CustomRarity=
        for(Rarity : Rarities):
            if(Rarity.Name = RarityName):
                return option{Rarity}
        return false

#Player data for the steal manager
Player_Steal_Data := class():
    Player : player
    PersistenceManager : Steal_Persistence_Manager = Steal_Persistence_Manager{}
    var OwnedCharacters : []Character_Data = array{}
    var AddedTimerTime : float = 0.0
    var LastOnlineTime : float = 0.0
    var OwnedSlotSets : []int = array{}
    var LuckyRotTimers : [int]float = map{}
    StealManager : Steal_Manager = Steal_Manager{}
    

    #Adds a character to the players owned characters
    AddCharacter(Character : Character_Data) : void=
        set OwnedCharacters += array{Character}
        var CharacterCount : int = 0
        for(OC : OwnedCharacters):
            if(OC.Name = Character.Name):
                set CharacterCount += 1
        set Character.Count = CharacterCount
        PersistenceManager.AddNewCharacterPersistence(Player, Character.Name , Character.HeldValue , CharacterCount, Character.Variant)

        UpdateCharacterTracker(Character.Name)

    #Updates a currently owned characters held value
    UpdateCharacter(Character : Character_Data , HeldAmount : float) : void=
        set Character.HeldValue = HeldAmount
        PersistenceManager.UpdateCharacterPersistence(Player, Character.Name , HeldAmount , Character.Count, Character.Variant)

    #Removes a character from the players owned characters
    RemoveCharacter(Character : Character_Data) : void=
        PersistenceManager.RemoveCharacterPersistence(Player, Character.Name , Character.Count)
        if(NewOwnedCharacters := OwnedCharacters.RemoveFirstElement[Character]):
            set OwnedCharacters = NewOwnedCharacters
            for(CharacterData : OwnedCharacters):
                if(CharacterData.Name = Character.Name and CharacterData.Count > Character.Count):
                    set CharacterData.Count -= 1

        UpdateCharacterTracker(Character.Name)

    UpdateCharacterTracker(CharacterName : string) : void =
        if(Agent := agent[Player]):
            for(CT : StealManager.CharacterTrackers):  # ✅ Now accessible
                if(CT.CharacterName = CharacterName):
                    CT.UpdateTracker(Agent)

#Manages persistence for the steal manager
Steal_Persistence_Manager := class<concrete>(Base_Persistence_Manager):

    #Updates the players owned slot sets to a new array of slot sets
    UpdatePlayerSlotSets(Agent : agent, NewSlotSets : []int)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    SlotSets := NewSlotSets
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    #Updates the players last online time to a new time
    UpdatePlayerOnlineTime(Agent : agent, NewTime : float)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    LastOnlineTime := NewTime
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    #Updates the players barrier time to a new time
    UpdatePlayerBarrierTimer(Agent : agent, NewTime : float)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    AddedTimerTime := NewTime
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    #Adds a new character to the players owned characters persistence
    AddNewCharacterPersistence(Agent : agent, CharacterName : string, HeldValue : float , Count : int , VariantName : string)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var PlayerOwnedCharacterList : []owned_character_data = PlayerStatsTable.OwnedCharacters

            NewCharacterData := owned_character_data{
                CharacterName := CharacterName
                HeldValue := HeldValue
                Count := Count
                Variant := VariantName
            }
            set PlayerOwnedCharacterList += array{NewCharacterData}
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    OwnedCharacters := PlayerOwnedCharacterList
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    #Updates an existing character in the players owned characters persistence with a new held value
    UpdateCharacterPersistence(Agent : agent, CharacterName : string, HeldValue : float , Count : int , VariantName : string)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var PlayerOwnedCharacterList : []owned_character_data = PlayerStatsTable.OwnedCharacters
            for(idx -> CharacterData : PlayerOwnedCharacterList):
                if(CharacterData.CharacterName = CharacterName and CharacterData.Count = Count):
                    NewCharacterData := owned_character_data{
                        CharacterName := CharacterName
                        HeldValue := HeldValue
                        Count := Count
                        Variant := VariantName
                    }
                    if(NewCharacterDataList := PlayerOwnedCharacterList.ReplaceElement[idx , NewCharacterData]):
                        set PlayerOwnedCharacterList = NewCharacterDataList
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    OwnedCharacters := PlayerOwnedCharacterList
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

    #Removes a character from the players owned characters persistence and updates the count of the remaining characters
    RemoveCharacterPersistence(Agent : agent, CharacterName : string, Count : int)<transacts> : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var PlayerOwnedCharacterList : []owned_character_data = PlayerStatsTable.OwnedCharacters
            for(idx -> CharacterData : PlayerOwnedCharacterList):
                if(CharacterData.CharacterName = CharacterName and CharacterData.Count = Count):
                    if(NewCharacterDataList := PlayerOwnedCharacterList.RemoveElement[idx]):
                        set PlayerOwnedCharacterList = NewCharacterDataList
            for(idx -> CharacterData : PlayerOwnedCharacterList):
                if(CharacterData.CharacterName = CharacterName and CharacterData.Count > Count):
                    NewCharacterData := owned_character_data{
                        CharacterName := CharacterName
                        HeldValue := CharacterData.HeldValue
                        Count := CharacterData.Count - 1
                        Variant := CharacterData.Variant
                    }
                    if(NewCharacterDataList := PlayerOwnedCharacterList.ReplaceElement[idx , NewCharacterData]):
                        set PlayerOwnedCharacterList = NewCharacterDataList
            if:
                set PlayerStatsMap[Player] = player_stats_table{
                    OwnedCharacters := PlayerOwnedCharacterList
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
                }

#A blueprint used to define the props and spawners for a character
TT_SM_CP_MovingProp<localizes>:message = "The prop that is displayed as the character when the character is on the conveyer or moving towards a plot."
TT_SM_CP_IdleProp<localizes>:message = "The prop that is displayed as the character when the character is inside of a plot."
TT_SM_CP_CarryableSpawners<localizes>:message = "The carryable spawners that can be used to spawn the character when it is stolen. To be 100% safe, you must create one spawner for every player in the game."
TT_SM_PB_VariantBPs<localizes>:message = "An array of variant blueprints that can be used to define different props for different variants of this character."
PropBlueprint := class<concrete>():
    @editable{ToolTip := TT_SM_CP_MovingProp} MovingProp : creative_prop_asset = DefaultCreativePropAsset
    @editable{ToolTip := TT_SM_CP_IdleProp} IdleProp : creative_prop_asset = DefaultCreativePropAsset
    @editable WalkingProp : creative_prop_asset = DefaultCreativePropAsset
    @editable{ToolTip := TT_SM_CP_CarryableSpawners} CarryableSpawners : []TrackedCarryable = array{}
    @editable{ToolTip := TT_SM_PB_VariantBPs} VariantBPs : []VariantBP = array{}
    @editable GroundOffsetZ : float = 0.0   # positive lifts it up a bit
    @editable WalkingGroundOffsetZ : float = 0.0


    #Returns the correct blueprint based on if the character is moving or idle and if it has a variant
    ReturnBlueprint(IsMoving : logic , MaybeVariant : ?CustomVariant) : creative_prop_asset=
        if(IsMoving?):
            if(IsVariant := MaybeVariant?):
                for(VBP : VariantBPs):
                    if(VBP.VariantName = IsVariant.Name):
                        return VBP.MovingProp
            return MovingProp
        else:
            if(IsVariant := MaybeVariant?):
                for(VBP : VariantBPs):
                    if(VBP.VariantName = IsVariant.Name):
                        return VBP.IdleProp
            return IdleProp

    ReturnWalkingBlueprint(MaybeVariant : ?CustomVariant) : creative_prop_asset=
        if(IsVariant := MaybeVariant?):
            for(VBP : VariantBPs):
                if(VBP.VariantName = IsVariant.Name):
                    return VBP.WalkingProp
        return WalkingProp

#A Preset used to define the characteristics of a character
TT_SM_CP_Price<localizes>:message = "The price of purchasing the character."
TT_SM_CP_Income<localizes>:message = "The income generated by the character every second."
TT_SM_CP_PropBlueprints<localizes>:message = "The prop blueprints that define the props and spawners used for this character."
TT_SM_CP_Rarity<localizes>:message = "The rarity of the character. This is used to determine the chance of the character being selected on the conveyer."
TT_SM_CP_CharacterName<localizes>:message = "The name of the character. This is used to display the character name in the button text."
TT_SM_CP_PurchaseSound<localizes>:message = "The sound that is played when the character is purchased."
TT_SM_CP_DisplayColor<localizes>:message = "The color used to display the character's name."
TT_SM_CP_RequireEvent<localizes>:message = "If enabled, then this is the event that is required to be active in order for the character to be selected on the conveyer."
CharacterPreset := class<concrete>():
    @editable{ToolTip := TT_SM_CP_Price} Price : SpendableResource = SpendableResource{}
    @editable{ToolTip := TT_SM_CP_Income} Income : GainableResource = GainableResource{}
    @editable{ToolTip := TT_SM_CP_PropBlueprints} PropBlueprints : PropBlueprint = PropBlueprint{}
    @editable{ToolTip := TT_SM_CP_Rarity} Rarity : string = ""
    @editable{ToolTip := TT_SM_CP_CharacterName} CharacterName : string = ""
    @editable{ToolTip := TT_SM_CP_PurchaseSound} PurchaseSound : audio_player_device = audio_player_device{}
    @editable PurchaseTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_CP_DisplayColor} DisplayColor : color = color{}
    @editable{ToolTip := TT_SM_CP_RequireEvent} RequireEvent : ?string = false
    @editable NameLine1 : string = ""    # first 12-ish chars (set in editor)
    @editable NameLine2 : string = ""    # overflow/second line (set in editor)
    @editable DedicatedButtons : []MovingButton = array{}
    ID : int = 0


    GetAvailableSpawner(MaybeVariant : ?CustomVariant) : ?TrackedCarryable =
        # First try variant spawners if variant exists
        if(IsVariant := MaybeVariant?):
            for(Spawner : PropBlueprints.VariantBPs):
                if(Spawner.VariantName = IsVariant.Name):
                    for(S : Spawner.CarryableSpawners):
                        if(S.IsAvailable?):
                            set S.IsAvailable = false
                            return option{S}
        
        # Always check main spawners as fallback (removed early return)
        for(Spawner : PropBlueprints.CarryableSpawners):
            if(Spawner.IsAvailable?):
                set Spawner.IsAvailable = false
                return option{Spawner}
        
        return false

#A class for each individual physical character that is spawned
DynamicCharacter := class():
    StealManager : Steal_Manager = Steal_Manager{}
    var Preset : CharacterPreset = CharacterPreset{}
    var CurrentButton : MovingButton = MovingButton{}
    var CurrentProp : creative_prop = creative_prop{}
    var MaybeVariant : ?CustomVariant = false
    var IsHovering : logic = false
    var IsPurchased : logic = false
    ResetEvent : event() = event(){}
    var MyGeneration : int = 0

    GetGroundOffsetZ(MaybeVariant1 : ?CustomVariant, IsWalking : logic) : float =
        if (IsVar := MaybeVariant1?):
            for (V : Preset.PropBlueprints.VariantBPs):
                if (V.VariantName = IsVar.Name):
                    return if (IsWalking?) { V.WalkingGroundOffsetZ } else { V.GroundOffsetZ }
        return if (IsWalking?) { Preset.PropBlueprints.WalkingGroundOffsetZ } else { Preset.PropBlueprints.GroundOffsetZ }

    MakeStealingMessage<localizes>(Stealer : player) : message =
        "{Stealer} is stealing your Brainrot!"

    MakeStoleSuccessMessage<localizes>(Stealer : player) : message =
        "{Stealer} successfully stole your Brainrot!"

    GetVariantAdjustedBasePrice() : float =
        var Amt : float = Preset.Price.Amount
        if(V := MaybeVariant? , V.Name <> "None"){
            set Amt *= V.PriceIncreaseMultiplier
        }
        return Amt

    SafeSetButtonText(Text : message)<suspends> : void =
        if(CurrentButton.OwnerGeneration = MyGeneration):
            CurrentButton.Button.SetInteractionText(Text)
    
    SafeMoveButton(Xf : transform, Dur : float)<suspends> : void =
        if(CurrentButton.OwnerGeneration = MyGeneration):
            CurrentButton.Button.MoveTo(Xf, Dur)

    LuckyRotCountdown(Slot : CharacterSlot, Owner : agent)<suspends> : void =
        loop:
            Sleep(1.0)
            if (not Slot.IsLuckyRot? or Slot.OriginalOwner? <> Owner):
                break
            TimeLeft := Slot.LuckyRotEndTime - GetSecondsSinceEpoch()
            Slot.UpdateDisplayInfo()
            if (TimeLeft <= 0.0):
                Slot.SellButton.SetInteractionText(StringToMessage("Reveal NOW!"))
                StealManager.LuckyRotReadyHUD.Show(Owner)
                break
    

    DelayedDispose(Prop : creative_prop, Duration : float)<suspends> : void =
        Sleep(Duration)
        if(Prop.IsValid[]):
            Prop.Dispose()
            
    RevealLuckyRot(Agent : agent, Slot : CharacterSlot, SP : Player_Steal_Data, OldData : Character_Data)<suspends> : void =
        # Keep a handle to whatever prop is currently shown so we can hide it mid-VFX

        for (Cfg : StealManager.LuckyRotConfigs):
            if (Cfg.CharacterName = OldData.Name):
                SafeTrigger(option{Cfg.RevealTrigger}, Agent)

        var OldProp : ?creative_prop = false
        if (CurrentProp.IsValid[]){ set OldProp = option{CurrentProp} }
    
        # 1) FIRE THE VFX FIRST (old prop still visible)
        VFXXf := FixTransform(Slot.Location)
        if (FX := SpawnProp(StealManager.LuckyRotRevealVFXProp, VFXXf)(0)?){
            spawn { DelayedDispose(FX, StealManager.LuckyRotRevealVFXDuration) }
        }
    
        # Let the burst run briefly, then hide the old prop in the middle of it
        Sleep(0.18)   # tweak 0.10–0.25 to taste
        if (P := OldProp? , P.IsValid[]){ P.Dispose() }
    
        # Optional tiny overlap so the new character appears inside the burst
        Sleep(0.05)
    
        # 2) CLEAR LUCKY ROT STATE + REMOVE OLD DATA
        set Slot.IsLuckyRot = false
        set Slot.LuckyRotEndTime = 0.0
        set Slot.OriginalOwner = false
        set Slot.CurrentCharacter = false
        SP.RemoveCharacter(OldData)
    
        # 3) GATHER WHITELIST FOR THIS CONFIG (inline; no helpers)
        var TargetWhitelist : []string = array{}
        for (Cfg : StealManager.LuckyRotConfigs , TargetWhitelist.Length = 0):
            if (Cfg.CharacterName = Slot.LuckyRotConfigName):
                set TargetWhitelist = Cfg.RarityWhitelist
    
        # 4) BUILD CANDIDATE POOL (exclude any Lucky Rot presets)
        var CharacterPool : []CharacterPreset = array{}
        for (Char : StealManager.CustomCharacters):
            # Is Char itself configured as a Lucky Rot preset?
            var IsRotName : logic = false
            for (Cfg2 : StealManager.LuckyRotConfigs , not IsRotName?):
                if (Cfg2.CharacterName = Char.CharacterName):
                    set IsRotName = true
    
            if (not IsRotName?):
                # If no whitelist, allow all; otherwise filter by rarity
                if (TargetWhitelist.Length = 0 or TargetWhitelist.Find[Char.Rarity]):
                    set CharacterPool += array{Char}
    
        if (CharacterPool.Length <= 0):
            set Slot.LuckyRotConfigName = ""     # nothing to reveal
            return
    
        # 5) PICK A NEW PRESET AND SPAWN IT
        RandomIndex := GetRandomInt(0, CharacterPool.Length - 1)
        if (NewPreset := CharacterPool[RandomIndex]):
            NewCharacter := DynamicCharacter{
                StealManager := StealManager
                Preset := NewPreset
                CurrentButton := MovingButton{}
                MaybeVariant := StealManager.GetVariant()
            }
    
            var VariantName : string = ""
            if (HasVar := NewCharacter.MaybeVariant?){ set VariantName = HasVar.Name }
    
            NewData := Character_Data{
                Name := NewPreset.CharacterName,
                HeldValue := 0.0,
                Variant := VariantName
            }
            SP.AddCharacter(NewData)
    
                        # Spawn the new character while the VFX is still fading
            spawn { NewCharacter.InPlotState(Agent, Slot, NewData) }

            set Slot.LuckyRotConfigName = ""     # clear binding after reveal
            
            


                

    LandToPlotGround(Plot : Steal_Plot_Manager)<suspends> : void=
        Cur := CurrentProp.GetTransform().Translation
        GroundZ := Plot.PlotLocation.Translation.Z
                + StealManager.ConveyerSettings.WalkStartZOffset
                + GetGroundOffsetZ(MaybeVariant, true)   # true = walking
    
        LandPos := vector3{ X := Cur.X, Y := Cur.Y, Z := GroundZ }
        LandXf  := transform{ Translation := LandPos, Rotation := IdentityRotation(), Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0} }
        Dur := StealManager.ConveyerSettings.LandDuration
    
        sync:
            CurrentProp.MoveTo(LandXf, Dur)
            CurrentButton.Button.MoveTo(LandXf, Dur)
    
        if(CurrentProp.TeleportTo[LandXf]){}
        if(CurrentButton.Button.TeleportTo[LandXf]){}
        

    LandToTargetGround(Target : transform)<suspends> : void=
        Cur := CurrentProp.GetTransform().Translation
        GroundZ := Target.Translation.Z
                + StealManager.ConveyerSettings.WalkStartZOffset
                + GetGroundOffsetZ(MaybeVariant, true)   # true = walking

        LandTarget := vector3{X := Cur.X, Y := Cur.Y, Z := GroundZ}
        LandXform := transform{Translation := LandTarget, Rotation := IdentityRotation(), Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}}
        Dur := StealManager.ConveyerSettings.LandDuration
    
        sync:
            CurrentProp.MoveTo(LandXform, Dur)
            CurrentButton.Button.MoveTo(LandXform, Dur)
        



    Reset() : void=
        ResetEvent.Signal()
        
        # Clear button state BEFORE resetting
        CurrentButton.Button.SetInteractionText(StringToMessage(""))
        CurrentButton.Button.Disable()
        
        CurrentButton.Reset()
        
        # Dispose prop with validation
        if(CurrentProp.IsValid[]){
            CurrentProp.Dispose()
        }
        
        set IsHovering = false

    MoveCharacterTo(TargetPos : transform , RotateFirst : logic)<suspends> : void=
        MoveCharacterToWithSpeed(TargetPos, RotateFirst, StealManager.ConveyerSettings.WalkSpeed)
    

    MoveCharacterToWithSpeed(TargetPos : transform , RotateFirst : logic, MoveSpeed : float)<suspends> : void=
        FinalTransform := FixTransform(TargetPos)
        FinalPosition := FinalTransform.Translation
        InitialPosition := CurrentProp.GetTransform().Translation
        FullDistance := Distance(FinalPosition, InitialPosition)
        FinalDuration := FullDistance / MoveSpeed
    
        if(RotateFirst?):
            NewRotation := GetRotationToLocation(InitialPosition, FinalPosition)
            CurrentProp.MoveTo(InitialPosition , NewRotation , 0.5)
            sync:
                CurrentButton.Button.MoveTo(FinalPosition, NewRotation, FinalDuration)
                CurrentProp.MoveTo(FinalPosition, NewRotation, FinalDuration)
        else:
            sync:
                CurrentButton.Button.MoveTo(FinalTransform, FinalDuration)
                CurrentProp.MoveTo(FinalTransform, FinalDuration)
        

    MoveCharacterToWithSpeedFlatZ(TargetPos : transform , RotateFirst : logic, MoveSpeed : float)<suspends> : void=
        FinalTransform := FixTransform(TargetPos)
    
        CurrentZ := CurrentProp.GetTransform().Translation.Z
    
        GroundedFinal := transform{
            Translation := vector3{
                X := FinalTransform.Translation.X,
                Y := FinalTransform.Translation.Y,
                Z := CurrentZ
            },
            Rotation := FinalTransform.Rotation,
            Scale := FinalTransform.Scale
        }
    
        FinalPosition := GroundedFinal.Translation
        InitialPosition := CurrentProp.GetTransform().Translation
        FullDistance := Distance(FinalPosition, InitialPosition)
        FinalDuration := FullDistance / MoveSpeed
    
        if(RotateFirst?):
            NewRotation := GetRotationToLocation(InitialPosition, FinalPosition)
            CurrentProp.MoveTo(InitialPosition , NewRotation , 0.08)
            Sleep(0.1)
            sync:
                CurrentButton.Button.MoveTo(FinalPosition, NewRotation, FinalDuration)
                CurrentProp.MoveTo(FinalPosition, NewRotation, FinalDuration)
        else:
            sync:
                CurrentButton.Button.MoveTo(GroundedFinal, FinalDuration)
                CurrentProp.MoveTo(GroundedFinal, FinalDuration)
                
                



    ConveyerState()<suspends> : void=
        set MyGeneration = StealManager.ResetGeneration
        
        # Abort if already obsolete
        if(MyGeneration <> StealManager.ResetGeneration):
            return
    
        # Generate spawn position
        RandomX := GetRandomFloat(StealManager.ConveyerSettings.SpawnAreaMinX, StealManager.ConveyerSettings.SpawnAreaMaxX)
        RandomY := GetRandomFloat(StealManager.ConveyerSettings.SpawnAreaMinY, StealManager.ConveyerSettings.SpawnAreaMaxY)
        SkyPosition := vector3{ X := RandomX, Y := -RandomY, Z := StealManager.ConveyerSettings.SkyHeight }
    
        # Set price and spawn
        BasePrice := GetVariantAdjustedBasePrice()
        PriceMsg := RoundedAmount("Purchase: ", BasePrice , 0 , "")
    
        # Get button with text atomically
        MaybeBtn := StealManager.GetAvailableButtonWithText(PriceMsg, MyGeneration, Preset.CharacterName)
        if(Btn := MaybeBtn?):
            set CurrentButton = Btn
        else:
            return
        
        SkyXf := transform{
            Translation := SkyPosition,
            Rotation := IdentityRotation(),
            Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}
        }
    
        # SPAWN WITH MOVING/FLYING PROP FIRST
        NewPropAsset := Preset.PropBlueprints.ReturnBlueprint(true, MaybeVariant)
        if:
            SpawnedProp := SpawnProp(NewPropAsset, SkyXf)(0)?
            CurrentButton.Button.TeleportTo[SkyXf]
        then:
            set CurrentProp = SpawnedProp
            Sleep(0.05)
            
            # Check after spawn
            if(MyGeneration <> StealManager.ResetGeneration):
                if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                CurrentButton.Reset()
                return
            
            if(CurrentProp.TeleportTo[SkyXf]){}
            if(CurrentButton.Button.TeleportTo[SkyXf]){}
    
            # Calculate ground position
            Final := StealManager.ConveyerSettings.FinalLocation
            PropOffZ := GetGroundOffsetZ(MaybeVariant, true)
            GroundZ := Final.Translation.Z + StealManager.ConveyerSettings.WalkStartZOffset + PropOffZ
    
            # Land at spawn X/Y but ground Z
            LandPos := vector3{X := RandomX, Y := -RandomY, Z := GroundZ}
            LandXf := transform{
                Translation := LandPos,
                Rotation := IdentityRotation(),
                Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}
            }
    
            # Build price
            var FinalPrice : SpendableResource = SpendableResource{
                ResourceName := Preset.Price.ResourceName
                Amount := BasePrice
                WhatToEffect := Preset.Price.WhatToEffect
                ShowPopUp := Preset.Price.ShowPopUp
                OverridePopUpSettings := Preset.Price.OverridePopUpSettings
                RemoveResource := Preset.Price.RemoveResource
            }
    
            # Check Lucky Rot
            var IsThisLuckyRotPreset : logic = false
            if (StealManager.EnableLuckyRot?):
                for (Cfg : StealManager.LuckyRotConfigs , not IsThisLuckyRotPreset?):
                    if (Cfg.CharacterName = Preset.CharacterName):
                        set IsThisLuckyRotPreset = true
    
            # START RACE BEFORE FALLING - purchase active during entire lifetime
            race:
                # Purchase block - ALWAYS ACTIVE
                block:
                    loop:
                        Buyer := CurrentButton.Button.InteractedWithEvent.Await()
                        
                        if(MyGeneration <> StealManager.ResetGeneration):
                            break
                        
                        if(CP := StealManager.ResourceManager.PlayersMap[Buyer]):
                            BuyerPlot := StealManager.FindPlot(Buyer)
                            var AlreadyBuyingThis : logic = false
                            for(SlotSet : BuyerPlot.CharacterSlotSets):
                                for(Slot : SlotSet.CharacterSlots):
                                    if(Slot.IsInProgress?):
                                        if(InProgressChar := Slot.CurrentCharacter?):
                                            if(InProgressChar.Preset.CharacterName = Preset.CharacterName):
                                                set AlreadyBuyingThis = true
                            
                            if(AlreadyBuyingThis?):
                                StealManager.FailureHUDs.AlreadyPurchasingHUD.Show(Buyer)
                            else:
                                HasEnough := CP.Check(array{FinalPrice})
                                if(HasEnough?):
                                    Plot := StealManager.FindPlot(Buyer)
                                    HasSlot := Plot.GetEmptySlot(Buyer)
                                    if(TheSlot := HasSlot?):
                                        if(MyGeneration <> StealManager.ResetGeneration):
                                            set TheSlot.IsInProgress = false
                                            break
                                        
                                        CP.Spend(array{FinalPrice})
                                        GetPurchaseSound(Preset, MaybeVariant).Play(Buyer)
                                        FirePurchaseTriggers(Preset, MaybeVariant, Buyer)
                                        set TheSlot.IsInProgress = true
                                        
                                        if (IsThisLuckyRotPreset?):
                                            set TheSlot.IsLuckyRot = true
                                            set TheSlot.LuckyRotEndTime = 0.0
                                            set TheSlot.OriginalOwner = false
                                            set TheSlot.LuckyRotConfigName = Preset.CharacterName
                                        
                                        spawn{ CarryToPlotState(Buyer, 1, TheSlot) }
                                        break
                                    else:
                                        StealManager.FailureHUDs.PlotFullHUD.Show(Buyer)
                                else:
                                    StealManager.FailureHUDs.PriceFailureHUD.Show(Buyer)
    
                # Fall, wait, walk, and despawn block
                block:
                    # DROP WITH FLYING PROP
                    spawn{ CurrentProp.MoveTo(LandXf, StealManager.ConveyerSettings.FallDuration) }
                    spawn{ SafeMoveButton(LandXf, StealManager.ConveyerSettings.FallDuration) }
                    Sleep(StealManager.ConveyerSettings.FallDuration)
    
                    # Check after fall
                    if(MyGeneration <> StealManager.ResetGeneration):
                        if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                        CurrentButton.Reset()
                        return
    
                    # NOW SWAP TO WALKING PROP (after landing)
                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                    WalkAsset := Preset.PropBlueprints.ReturnWalkingBlueprint(MaybeVariant)
                    if(NewWalk := SpawnProp(WalkAsset, LandXf)(0)?){ 
                        set CurrentProp = NewWalk 
                        if(CurrentProp.TeleportTo[LandXf]){}
                    }
    
                    # Wait before despawn
                    Sleep(StealManager.ConveyerSettings.TimeBeforeDespawn)
                    
                    # Check before walking
                    if(MyGeneration <> StealManager.ResetGeneration):
                        if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                        CurrentButton.Reset()
                        return
    
                    # Walk to final location
                    MoveCharacterToWithSpeedFlatZ(Final, true, StealManager.ConveyerSettings.WalkSpeed)
    
                    # Swap back to flying and ascend
                    if(MyGeneration <> StealManager.ResetGeneration):
                        if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                        CurrentButton.Reset()
                        return
    
                    CurrentPos := CurrentProp.GetTransform().Translation
                    CurrentXf := transform{
                        Translation := CurrentPos,
                        Rotation := IdentityRotation(),
                        Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}
                    }
                    
                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                    FlyingAsset := Preset.PropBlueprints.ReturnBlueprint(true, MaybeVariant)
                    if(NewFlying := SpawnProp(FlyingAsset, CurrentXf)(0)?){ 
                        set CurrentProp = NewFlying 
                        Sleep(0.05)
                        if(CurrentProp.TeleportTo[CurrentXf]){}
                    }
                    
                    # Random horizontal offset for tornado spread
                    RandomOffsetX := GetRandomFloat(-700.0, 700.0)
                    RandomOffsetY := GetRandomFloat(-700.0, 700.0)
                    
                    SkyReturnPos := vector3{
                        X := CurrentPos.X + RandomOffsetX, 
                        Y := CurrentPos.Y + RandomOffsetY, 
                        Z := StealManager.ConveyerSettings.SkyHeight
                    }
                    
                    RandomYaw := GetRandomFloat(0.0, 360.0)
                    SpinRotation := MakeRotationFromYawPitchRollDegrees(RandomYaw, 0.0, 0.0)
                    
                    SkyReturnXf := transform{
                        Translation := SkyReturnPos,
                        Rotation := SpinRotation,
                        Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0}
                    }
    
                    # Fly up with spin!
                    spawn{ CurrentProp.MoveTo(SkyReturnXf, StealManager.ConveyerSettings.FallDuration) }
                    spawn{ SafeMoveButton(SkyReturnXf, StealManager.ConveyerSettings.FallDuration) }
                    Sleep(StealManager.ConveyerSettings.FallDuration)
    
                    # Dispose at the top
                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                    if(CurrentButton.OwnerGeneration = MyGeneration):
                        CurrentButton.Button.SetInteractionText(StringToMessage(""))
                        CurrentButton.Button.Disable()
                    CurrentButton.Reset()
                


                

    BobLoop()<suspends> : void=
        InitialZ := StealManager.ConveyerSettings.HoverHeight
        var Time : float = 0.0
    
        loop:
            if(not IsHovering? or not CurrentProp.IsValid[]){ break }
    
            Sleep(0.1)  # 10 FPS updates
            set Time += 0.1
    
            BobOffset := Sin(Time * StealManager.ConveyerSettings.BobSpeed) * StealManager.ConveyerSettings.BobAmount
            NewZ := InitialZ + BobOffset
    
            if(CurrentProp.IsValid[]):
                Cur := CurrentProp.GetTransform().Translation
                NewPos := vector3{ X := Cur.X, Y := Cur.Y, Z := NewZ }
                Xf := transform{ Translation := NewPos, Rotation := IdentityRotation(), Scale := vector3{X := 1.0, Y := 1.0, Z := 1.0} }
    
                # ✅ Smooth: Duration is 2x the sleep time for overlap
                CurrentProp.MoveTo(Xf, 0.2)  # Longer duration = smoother
                SafeMoveButton(Xf, 0.2)

                
    CarryToPlotState(Agent : agent, PurchaseCount : int, OpenSlot : CharacterSlot)<suspends> : void=
        # Check generation
        if(MyGeneration <> StealManager.ResetGeneration):
            if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
            CurrentButton.Reset()
            set OpenSlot.IsInProgress = false
            return
        
        # Get a carryable spawner (same as stealing)
        if(BuyingPlayer := player[Agent]):
            MaybeSpawner := Preset.GetAvailableSpawner(MaybeVariant)
            if(SelectedSpawner := MaybeSpawner?):
                # Dispose the hovering prop
                if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                CurrentButton.Reset()
                
                # Spawn carryable and force player to carry
                branch:
                    SelectedSpawner.CarryableSpawner.Spawn()
                    Sleep(0.0)
                    SelectedSpawner.CarryableSpawner.ForcePlayerToCarry(BuyingPlayer)
                
                BuyerPlot := StealManager.FindPlot(Agent)
                
                race:
                    # If they enter their plot with it → success!
                    block:
                        loop:
                            EnteringAgent := BuyerPlot.PlotMutator.AgentEntersEvent.Await()
                            if(EnteringAgent = Agent):
                                # They made it! Now place it in the slot
                                SelectedSpawner.CarryableSpawner.Despawn()
                                SelectedSpawner.Reset()
                                
                                # Register ownership
                                var VariantName : string = ""
                                if(HasVariant := MaybeVariant?){ set VariantName = HasVariant.Name }
                                NewCharacterData := Character_Data{ 
                                    Name := Preset.CharacterName, 
                                    HeldValue := OpenSlot.HeldAmount, 
                                    Variant := VariantName 
                                }
                                if(SP := StealManager.PlayersStealMap[Agent]){ 
                                    SP.AddCharacter(NewCharacterData) 
                                }
                                
                                spawn{ InPlotState(Agent, OpenSlot, NewCharacterData) }
                                set OpenSlot.IsInProgress = false
                                break
                    
                    # If they drop it → auto-walk to base (can be stolen!)
                    block:
                        ReleaseAgent := SelectedSpawner.CarryableSpawner.ReleaseEvent.Await()
                        if(ReleaseAgent = Agent):
                            SelectedSpawner.CarryableSpawner.Despawn()
                            SelectedSpawner.Reset()
                            
                            # NOW it walks to base automatically
                            spawn{ ToPlotState(Agent, PurchaseCount, OpenSlot) }
                    
                    # If reset happens
                    block:
                        ResetEvent.Await()
                        SelectedSpawner.CarryableSpawner.Despawn()
                        SelectedSpawner.Reset()
                        set OpenSlot.IsInProgress = false                            

            
    ToPlotState(Agent : agent , PurchaseCount : int , OpenSlot : CharacterSlot)<suspends> : void=
        # Check immediately
        if(MyGeneration <> StealManager.ResetGeneration):
            if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
            CurrentButton.Reset()
            set OpenSlot.IsInProgress = false
            return
    
        Sleep(0.1)
        
        # Check after sleep
        if(MyGeneration <> StealManager.ResetGeneration):
            if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
            CurrentButton.Reset()
            set OpenSlot.IsInProgress = false
            return
        
        set IsHovering = false
    
        # Swap to walking prop
        if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
        WalkAsset := Preset.PropBlueprints.ReturnWalkingBlueprint(MaybeVariant)
        StartXform := CurrentButton.Button.GetTransform()
        if(NewWalk := SpawnProp(WalkAsset, StartXform)(0)?){ 
            set CurrentProp = NewWalk
            Sleep(0.05)
            
            # Check after prop spawn
            if(MyGeneration <> StealManager.ResetGeneration):
                if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                CurrentButton.Reset()
                set OpenSlot.IsInProgress = false
                return
            
            if(CurrentProp.TeleportTo[StartXform]){}
        }
    
        # Update price
        NewPrice := UpdatePrice(PurchaseCount)
        SafeSetButtonText(RoundedAmount("Purchase: ", NewPrice.Amount , 0 , ""))
    
        race:
            # Abort on reset
            block:
                ResetEvent.Await()
                set OpenSlot.IsInProgress = false
    
            # Walk to plot
            block:
                Plot1 := StealManager.FindPlot(Agent)
    
                spawn{ LandToPlotGround(Plot1) }
                Sleep(StealManager.ConveyerSettings.LandDuration + 0.05)
                
                # Check after landing
                if(MyGeneration <> StealManager.ResetGeneration):
                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                    CurrentButton.Reset()
                    set OpenSlot.IsInProgress = false
                    return
    
                MoveCharacterToWithSpeedFlatZ(Plot1.PlotLocation, true, StealManager.ConveyerSettings.WalkSpeed)
                
                # Check after walk
                if(MyGeneration <> StealManager.ResetGeneration):
                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                    CurrentButton.Reset()
                    set OpenSlot.IsInProgress = false
                    return
    
                # Register ownership
                var VariantName : string = ""
                if(HasVariant := MaybeVariant?){ set VariantName = HasVariant.Name }
                NewCharacterData := Character_Data{ Name := Preset.CharacterName, HeldValue := OpenSlot.HeldAmount, Variant := VariantName }
                if(SP := StealManager.PlayersStealMap[Agent]){ SP.AddCharacter(NewCharacterData) }
    
                spawn{ InPlotState(Agent, OpenSlot, NewCharacterData) }
                set OpenSlot.IsInProgress = false
    
            # Allow mid-walk purchases
            block:
                loop:
                    InteractingAgent := CurrentButton.Button.InteractedWithEvent.Await()
                    
                    # Check generation
                    if(MyGeneration <> StealManager.ResetGeneration):
                        break
                    
                    if(InteractingAgent <> Agent , CP2 := StealManager.ResourceManager.PlayersMap[InteractingAgent]):
                        HasEnough2 := CP2.Check(array{NewPrice})
                        if(HasEnough2?):
                            NewPlot := StealManager.FindPlot(InteractingAgent)
                            HasSlot2 := NewPlot.GetEmptySlot(InteractingAgent)
                            if(TheSlot2 := HasSlot2?):
                                # Final check before redirect
                                if(MyGeneration <> StealManager.ResetGeneration):
                                    break
                                
                                set OpenSlot.IsInProgress = false
                                CP2.Spend(array{NewPrice})
                                GetPurchaseSound(Preset, MaybeVariant).Play(InteractingAgent)
                                FirePurchaseTriggers(Preset, MaybeVariant, InteractingAgent)
                                set TheSlot2.IsInProgress = true
                                spawn{ ToPlotState(InteractingAgent , PurchaseCount + 1 , TheSlot2) }
                                break
                            else:
                                StealManager.FailureHUDs.PlotFullHUD.Show(InteractingAgent)
                        else:
                            StealManager.FailureHUDs.PriceFailureHUD.Show(InteractingAgent)
                    else:
                        StealManager.FailureHUDs.AlreadyPurchasingHUD.Show(InteractingAgent)

                

    InPlotState(Agent : agent , OpenSlot : CharacterSlot , NewCharacterData : Character_Data)<suspends> : void=
        if(MyGeneration <> StealManager.ResetGeneration):
            if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
            CurrentButton.Reset()
            set OpenSlot.IsInProgress = false
            set OpenSlot.CurrentCharacter = false
            return

        Plot := StealManager.FindPlot(Agent)
        
        Base := FixTransform(OpenSlot.Location)
        FinalPosition := Base
        
        set OpenSlot.CurrentCharacter = option{Self}
        
        # --- Lucky Rot check (variant-aware, no helpers, no break) -----------------
        var IsRot : logic = false
        if (StealManager.EnableLuckyRot?):
            for (Cfg : StealManager.LuckyRotConfigs , not IsRot?):
                if (Cfg.CharacterName = Preset.CharacterName):
                    set IsRot = true
    
        if (IsRot?):
            set OpenSlot.IsLuckyRot = true
            set OpenSlot.OriginalOwner = false
            set OpenSlot.LuckyRotEndTime = 0.0
            set OpenSlot.LuckyRotConfigName = Preset.CharacterName
            OpenSlot.SellButton.SetInteractionText(StringToMessage("Open Lucky Rot"))
            OpenSlot.UpdateDisplayInfo()
        # ---------------------------------------------------------------------------
    
        if(RP := StealManager.ResourceManager.PlayersMap[Agent]):
            StealManager.ResourceManager.CreateDataIndicator(Preset.CharacterName , false)
            if(DI := GetDataIndicator[RP, Preset.CharacterName]){ DI.SetValue("True") }
    
        if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
        CurrentButton.Reset()
    
        OpenSlot.StealButton.Enable()
        OpenSlot.SellButton.Enable()
    
        if(SP := StealManager.PlayersStealMap[Agent]):
            NewPropAsset := Preset.PropBlueprints.ReturnBlueprint(false, MaybeVariant)
            if(NewProp := SpawnProp(NewPropAsset , FinalPosition)(0)?){ set CurrentProp = NewProp }

                    # ✅ NEW: Show and update the display banner
            if(OpenSlot.DisplayHeldValueProp.IsValid[]):
                OpenSlot.DisplayHeldValueProp.Show()
            OpenSlot.UpdateDisplayInfo()  # This already exists below, but ensure it runs
    
            var SellBase : float = Preset.Price.Amount
            if(V := MaybeVariant? , V.Name <> "None"){
                set SellBase *= V.PriceIncreaseMultiplier
            }
    
            # Set normal sell button text first
            if (not OpenSlot.IsLuckyRot?):
                OpenSlot.SellButton.SetInteractionText(
                    RoundedAmount("Sell: $", SellBase / 2.0 , 0 , "")
                )
            else:
                # Override with Lucky Rot text if it's a Lucky Rot
                OpenSlot.SellButton.SetInteractionText(StringToMessage("Open Lucky Rot"))
            
            OpenSlot.StealButton.SetInteractionText(MasterS2M("Steal: {Preset.CharacterName}"))
            
            race:
                # A) Abort if reset (owner leaves, etc.)
                block:
                    ResetEvent.Await()
                    set OpenSlot.IsInProgress = false
                    set OpenSlot.CurrentCharacter = false
    
                # B) Income loop (normal or Lucky Rot waiting)
                block:
                    var VariantBoost : float = 1.0
                    if(V := MaybeVariant? , V.Name <> "None"){ set VariantBoost = V.IncomeBoost }
                    
                    if (OpenSlot.IsLuckyRot?):
                        # Lucky Rot generates income until it's ready to open
                        loop:
                            Sleep(1.0)
                            if (not OpenSlot.IsLuckyRot?):
                                break
                            CurrentTime := GetSecondsSinceEpoch()
                            if (OpenSlot.LuckyRotEndTime > 0.0 and CurrentTime < OpenSlot.LuckyRotEndTime):
                                # Still waiting - generate income
                                var AmountToIncrease : float = Preset.Income.Amount * VariantBoost
                                if(StealManager.CharacterHeldValueSettings.ApplyBoostPreCollection?):
                                    if(PR := StealManager.ResourceManager.PlayersMap[SP.Player]):
                                        CorrectResource := PR.GetResource(Preset.Income.ResourceName)
                                        set AmountToIncrease *= CorrectResource.ResourceBoostAmount
                                set OpenSlot.HeldAmount += AmountToIncrease
                                SP.UpdateCharacter(NewCharacterData, OpenSlot.HeldAmount)
                            OpenSlot.UpdateDisplayInfo()
                    else:
                        OpenSlot.GenerateIncome(SP, NewCharacterData, VariantBoost)
    
                # C) Sell button
                block:
                    loop:
                        InteractingAgent := OpenSlot.SellButton.InteractedWithEvent.Await()
                        if(InteractingAgent = Agent):
                            if (OpenSlot.IsLuckyRot?):
                                CurrentTime := GetSecondsSinceEpoch()
    
                                # Per-config OpenDuration (inline lookup, no helpers)
                                var OpenDur : float = 60.0
                                for (Cfg : StealManager.LuckyRotConfigs):
                                    if (Cfg.CharacterName = OpenSlot.LuckyRotConfigName):
                                        set OpenDur = Cfg.OpenDuration
                                        # (no break needed)
    
                                if (OpenSlot.LuckyRotEndTime <= 0.0):
                                    # Fire start open trigger IMMEDIATELY
                                    for (Cfg : StealManager.LuckyRotConfigs):
                                        if (Cfg.CharacterName = OpenSlot.LuckyRotConfigName):
                                            SafeTrigger(option{Cfg.StartOpenTrigger}, Agent)
                                    
                                    set OpenSlot.LuckyRotEndTime = CurrentTime + OpenDur
                                    set OpenSlot.OriginalOwner = option{Agent}
                                    OpenSlot.SellButton.SetInteractionText(StringToMessage("Reveal (Wait)"))
                                    StealManager.LuckyRotOpeningHUD.Show(Agent)
                                    OpenSlot.UpdateDisplayInfo()
                                    spawn{LuckyRotCountdown(OpenSlot, Agent)}
                                else if (CurrentTime >= OpenSlot.LuckyRotEndTime):
                                    spawn{RevealLuckyRot(Agent, OpenSlot, SP, NewCharacterData)}
                                    break
                            else if (CP := StealManager.ResourceManager.PlayersMap[InteractingAgent]):
                                CP.Collect(array{ GainableResource{
                                    ResourceName := Preset.Price.ResourceName
                                    Amount := SellBase / 2.0
                                    WhatToEffect := Preset.Price.WhatToEffect
                                    ShowPopUp := Preset.Income.ShowPopUp
                                    OverrideCollectionChance := option{1.0}
                                    OverridePopUpSettings := Preset.Price.OverridePopUpSettings
                                }})
                                OpenSlot.CollectIncome(option{Agent})
    
                                if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                                set OpenSlot.CurrentCharacter = false
                                OpenSlot.StealButton.Disable()
                                OpenSlot.SellButton.Disable()
                                OpenSlot.UpdateDisplayInfo()
                                SP.RemoveCharacter(NewCharacterData)
                                break
    
                # D) Steal button (another player tries to steal)
                block:
                    loop:
                        InteractingAgent := OpenSlot.StealButton.InteractedWithEvent.Await()
                        if(InteractingAgent <> Agent):
                            if (OpenSlot.IsLuckyRot? and OpenSlot.LuckyRotEndTime > 0.0):
                                CurrentTime := GetSecondsSinceEpoch()
                                if (CurrentTime >= OpenSlot.LuckyRotEndTime):
                                    StealManager.FailureHUDs.PlotFullHUD.Show(InteractingAgent)
                            else:
                                InteractingPlot := StealManager.FindPlot(InteractingAgent)
                                HasSlot := InteractingPlot.GetEmptySlot(InteractingAgent)
                                if(TheSlot := HasSlot?):
                                    if (OpenSlot.IsLuckyRot? and OpenSlot.LuckyRotEndTime > 0.0):
                                        # Transfer Lucky Rot state + config to the new slot
                                        set TheSlot.IsLuckyRot = true
                                        set TheSlot.LuckyRotEndTime = OpenSlot.LuckyRotEndTime
                                        set TheSlot.OriginalOwner = false
                                        set TheSlot.LuckyRotConfigName = OpenSlot.LuckyRotConfigName
                                    
                                    set TheSlot.IsInProgress = true
                                    if (OpenSlot.IsLuckyRot? and OpenSlot.LuckyRotEndTime > 0.0):
                                        # Clear old slot state after transfer
                                        set OpenSlot.IsLuckyRot = false
                                        set OpenSlot.LuckyRotEndTime = 0.0
                                        set OpenSlot.OriginalOwner = false
                                        set OpenSlot.LuckyRotConfigName = ""
                                    
                                    set TheSlot.IsInProgress = true
                                    set OpenSlot.IsInProgress = true
    
                                    if(CurrentProp.IsValid[]){ CurrentProp.Dispose() }
                                    OpenSlot.StealButton.Disable()
                                    OpenSlot.SellButton.Disable()
                                    OpenSlot.UpdateDisplayInfo()
    
                                    spawn{ InStealState(Agent , InteractingAgent , OpenSlot , TheSlot , NewCharacterData) }
                                    break
                            
                        

    #Handles the state of the character when it is being stolen by another player
    InStealState(OwnerAgent : agent , StealingAgent : agent , PreviousSlot : CharacterSlot , GoingToSlot : CharacterSlot , CharacterData : Character_Data)<suspends> : void=
        if(StealingPlayer := player[StealingAgent]):
            MaybeSpawner := Preset.GetAvailableSpawner(MaybeVariant)
            if(SelectedSpawner := MaybeSpawner?):
                if(SP := StealManager.PlayersStealMap[OwnerAgent]):
                    branch:
                        SelectedSpawner.CarryableSpawner.Spawn()
                        Sleep(0.0)
                        SelectedSpawner.CarryableSpawner.ForcePlayerToCarry(StealingPlayer)
                    PreviousSlot.IsStolenProp.Show()
                    StealManager.BeingStolenHUD.SetText(MakeStealingMessage(StealingPlayer))
                    StealManager.BeingStolenHUD.Show(OwnerAgent)
                    StealingPlot := StealManager.FindPlot(StealingAgent)
                    race:

                        #Resets the slot and character whenever the reset event is triggered (Player Leaves)
                        block:
                            ResetEvent.Await()
                            set GoingToSlot.IsInProgress = false
                            set PreviousSlot.IsInProgress = false
                            set PreviousSlot.CurrentCharacter = false

                                                #Cancels the stealing process if the stealing player is damaged
                        block:
                            if(StealingFC := StealingPlayer.GetFortCharacter[]):
                                StealingFC.DamagedEvent().Await()
                                # ADD THIS: Force the player to drop the carryable
                                SelectedSpawner.CarryableSpawner.Despawn()
                                SelectedSpawner.Reset()
                                StealManager.BeingStolenHUD.Hide(OwnerAgent)
                                
                                set GoingToSlot.IsInProgress = false
                                set PreviousSlot.IsInProgress = false
                                set PreviousSlot.CurrentCharacter = false
                                PreviousSlot.IsStolenProp.Hide()
                                spawn{InPlotState(OwnerAgent, PreviousSlot , CharacterData)}

                        #Cancels the stealing process if the stealing player is damaged while shielded
                        block:
                            if(StealingFC := StealingPlayer.GetFortCharacter[]):
                                StealingFC.DamagedShieldEvent().Await()
                                # ADD THIS: Force the player to drop the carryable
                                SelectedSpawner.CarryableSpawner.Despawn()
                                SelectedSpawner.Reset()
                                StealManager.BeingStolenHUD.Hide(OwnerAgent)
                                
                                set GoingToSlot.IsInProgress = false
                                set PreviousSlot.IsInProgress = false
                                set PreviousSlot.CurrentCharacter = false
                                PreviousSlot.IsStolenProp.Hide()
                                spawn{InPlotState(OwnerAgent, PreviousSlot , CharacterData)}

                                                #Cancels the stealing process if the stealing player drops the carryable
                        block:
                            loop:
                                ReleaseAgent := SelectedSpawner.CarryableSpawner.ReleaseEvent.Await()
                                if(ReleaseAgent = StealingAgent):
                                    SelectedSpawner.CarryableSpawner.Despawn()  # ADD THIS LINE
                                    SelectedSpawner.Reset()  # ADD THIS LINE
                                    StealManager.BeingStolenHUD.Hide(OwnerAgent)
                                    set GoingToSlot.IsInProgress = false
                                    set PreviousSlot.IsInProgress = false
                                    set PreviousSlot.CurrentCharacter = false
                                    PreviousSlot.IsStolenProp.Hide()
                                    spawn{InPlotState(OwnerAgent, PreviousSlot , CharacterData)}
                                    break

                        #Completes the stealing process if the stealing player enters their own plot
                        block:
                            loop:
                                EnteringAgent := StealingPlot.PlotMutator.AgentEntersEvent.Await()
                                if(EnteringAgent = StealingAgent):
                                    PreviousSlot.CollectIncome(option{StealingAgent})
                                    StealManager.BeingStolenHUD.SetText(MakeStoleSuccessMessage(StealingPlayer))
                                    spawn{HideHUDAfterDelay(OwnerAgent, 3.0)}
                                    set PreviousSlot.CurrentCharacter = false
                                    set GoingToSlot.IsInProgress = false
                                    set PreviousSlot.IsInProgress = false
                                    SP.RemoveCharacter(CharacterData)
                                    if(StealingSP := StealManager.PlayersStealMap[StealingAgent]){StealingSP.AddCharacter(CharacterData)}
                                    spawn{InPlotState(StealingAgent, GoingToSlot , CharacterData)}
                                    StealingPlot.SuccessfulStealTrigger.Trigger(StealingAgent)  # NEW: Fire per-player steal trigger
                                    break
                    SelectedSpawner.Reset()
                    PreviousSlot.IsStolenProp.Hide()
                    StealManager.BeingStolenHUD.Hide(OwnerAgent)
                    PreviousSlot.UpdateDisplayInfo()
            else:
                Print("No Spawners Available")

    HideHUDAfterDelay(Agent : agent, Delay : float)<suspends> : void =
        Sleep(Delay)
        StealManager.BeingStolenHUD.Hide(Agent)

    UpdatePrice(PurchaseCount : int) : SpendableResource =
        Base := GetVariantAdjustedBasePrice()
        Mult := (1.0 + StealManager.ConveyerSettings.PriceIncreasePerPurchase * PurchaseCount)
    
        return SpendableResource{
            ResourceName := Preset.Price.ResourceName
            Amount := Base * Mult
            WhatToEffect := Preset.Price.WhatToEffect
            ShowPopUp := Preset.Price.ShowPopUp
            OverridePopUpSettings := Preset.Price.OverridePopUpSettings
            RemoveResource := Preset.Price.RemoveResource
        }
        

#A class for each individual slot in a plot that can hold a character
TT_SM_CS_Location<localizes>:message = "The location the character will be at whilst in this slot."
TT_SM_CS_ClaimIncomeTrigger<localizes>:message = "The trigger device that is used to claim the income from the character in this slot.\n*Required Settings*\nActivatingClass: (Same class as the plot)"
TT_SM_CS_SellButton<localizes>:message = "The button device that is used to sell the character in this slot.\n*Required Settings*\nRequiredClass: (Same class as the plot)"
TT_SM_CS_StealButton<localizes>:message = "The button device that is used to steal the character in this slot.\n*Required Settings*\nRequiredClass: (Same class as the plot)\nInvertClassSelection: true"
TT_SM_CS_IsStolenProp<localizes>:message = "The prop that is shown when the character in this slot is stolen.\n*Required Settings*\nActorHiddenInGame : true"
TT_SM_CS_DisplayHeldValueProp<localizes>:message = "The prop that is used to display the held value of the character in this slot.\n*Required Settings*\nUse 'BP_Banner' from MasterAssets"
CharacterSlot := class<concrete>():
    var StealManager : Steal_Manager = Steal_Manager{}
    @editable{ToolTip := TT_SM_CS_Location} Location : transform = transform{}
    @editable{ToolTip := TT_SM_CS_ClaimIncomeTrigger} ClaimIncomeTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_CS_SellButton} SellButton : button_device = button_device{}
    @editable{ToolTip := TT_SM_CS_StealButton} StealButton : button_device = button_device{}
    @editable{ToolTip := TT_SM_CS_IsStolenProp} IsStolenProp : creative_prop = creative_prop{}
    @editable{ToolTip := TT_SM_CS_DisplayHeldValueProp} DisplayHeldValueProp : creative_prop = creative_prop{}
    var CurrentCharacter : ?DynamicCharacter = false
    var IsInProgress : logic = false
    var HeldAmount : float = 0.0
    var IsLuckyRot : logic = false
    var LuckyRotEndTime : float = 0.0
    var LuckyRotConfigName : string = ""   # NEW: which Lucky Rot config (by CharacterName) this slot uses
    var OriginalOwner : ?agent = false
    MaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    MaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    MaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}

    #Generates the income for the selected character in a loop and updates the display info
    GenerateIncome(SP : Player_Steal_Data, CharacterData : Character_Data , AdditionalBoost : float)<suspends> : void=
        loop:
            Sleep(1.0)
            if(SelectedCharacter := CurrentCharacter?):
                var AmountToIncrease : float = SelectedCharacter.Preset.Income.Amount * AdditionalBoost
                if(StealManager.CharacterHeldValueSettings.ApplyBoostPreCollection?):
                    if(PR := StealManager.ResourceManager.PlayersMap[SP.Player]):
                        CorrectResource := PR.GetResource(SelectedCharacter.Preset.Income.ResourceName)
                        set AmountToIncrease *= CorrectResource.ResourceBoostAmount
                set HeldAmount += AmountToIncrease
                SP.UpdateCharacter(CharacterData , HeldAmount)
                UpdateDisplayInfo()  
                
    #Collects the income from this slot
    CollectIncome(MAgent : ?agent) : void=
        if(Agent := MAgent? , CP := StealManager.ResourceManager.PlayersMap[Agent]):
            if(SelectedCharacter := CurrentCharacter?):
                Plot := StealManager.FindPlot(Agent)
                Plot.ClaimIncomeSound.Play(Agent)
                CP.Collect(array{GainableResource{
                    ResourceName := SelectedCharacter.Preset.Income.ResourceName
                    EffectedByBoost := if(StealManager.CharacterHeldValueSettings.ApplyBoostPreCollection?){false}else{true}
                    Amount := HeldAmount
                    WhatToEffect := SelectedCharacter.Preset.Income.WhatToEffect
                    ShowPopUp := SelectedCharacter.Preset.Income.ShowPopUp
                    OverrideCollectionChance := option{1.0}
                    OverridePopUpSettings := SelectedCharacter.Preset.Income.OverridePopUpSettings
                }})
                set HeldAmount = 0.0
                UpdateDisplayInfo()
              
    UpdateDisplayInfo() : void =
        if (IsLuckyRot?):
            if (OriginalOwner?):
                TimeLeft := Max(0.0, LuckyRotEndTime - GetSecondsSinceEpoch())
                TimeString := if (TimeLeft > 0.0) { RoundedString("", TimeLeft, 0, "s") } else { "READY!" }
                IncomeString := RoundedString("$", HeldAmount, 0, "/s")  # ADD THIS - show accumulated income
                AssignParameters(MaterialInstance01, "Lucky Rot", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
                AssignParameters(MaterialInstance02, IncomeString, StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)  # CHANGE THIS - show income instead of time
                AssignParameters(MaterialInstance03, TimeString, StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)  # MOVE TIME TO LINE 3
            else:
                AssignParameters(MaterialInstance01, "Lucky Rot", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
                AssignParameters(MaterialInstance02, "Unopened", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)
                AssignParameters(MaterialInstance03, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)
        else if (CC := CurrentCharacter?):
            var NameL1 : string = if (CC.Preset.NameLine1 <> "") { CC.Preset.NameLine1 } else { CC.Preset.CharacterName }
            var NameL2 : string = CC.Preset.NameLine2
    
            for (L : StealManager.CharacterHeldValueSettings.HeldValueInfoLines):
                if (L.Line = 1):
                    var FinalString : string = ""
                    if (L.Show = HeldValueInfoType.Value) { set FinalString = RoundedString("", HeldAmount, 0, "") }
                    else if (L.Show = HeldValueInfoType.Name) { set FinalString = NameL1 }
                    AssignParameters(MaterialInstance01, "{L.Prefix}{FinalString}{L.Suffix}", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
    
                else if (L.Line = 2):
                    var FinalString : string = ""
                    if (L.Show = HeldValueInfoType.Value) { set FinalString = RoundedString("", HeldAmount, 0, "") }
                    else if (L.Show = HeldValueInfoType.Name) { set FinalString = NameL2 }
                    AssignParameters(MaterialInstance02, "{L.Prefix}{FinalString}{L.Suffix}", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)
    
                else if (L.Line = 3):
                    var FinalString : string = ""
                    if (L.Show = HeldValueInfoType.Value) { set FinalString = RoundedString("", HeldAmount, 0, "") }
                    else if (L.Show = HeldValueInfoType.Name) { set FinalString = "" }
                    AssignParameters(MaterialInstance03, "{L.Prefix}{FinalString}{L.Suffix}", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)
        else:
            AssignParameters(MaterialInstance01, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
            AssignParameters(MaterialInstance02, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)
            AssignParameters(MaterialInstance03, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)


#A custom event that when started will hide and show props, start a timer and set the current event in the steal manager
TT_SM_CE_EventName<localizes>:message = "The name of this event."
TT_SM_CE_StartEventTrigger<localizes>:message = "The trigger device that is used to start the event."
TT_SM_CE_EventDurationTimer<localizes>:message = "The timer device that is used to control the duration of the event."
TT_SM_CE_BoostRarities<localizes>:message = "The amount added to the rarity selection during this event. Example: An added rarity of 0.31 will ensure that all characters with a rarity of 0.7 or higher will not spawn during this event."
TT_SM_CE_BoostVariants<localizes>:message = "The amount added to the variant selection during this event. Example: An added variant of 0.2 will ensure that all characters with a variant price increase multiplier of 0.8 or higher will not spawn during this event."
TT_SM_CE_OnlyAllowCertainRarities<localizes>:message = "If set, only characters with these rarities will spawn during this event."
TT_SM_CE_OnlyAllowCertainCharacters<localizes>:message = "If set, only characters with these names will spawn during this event."
TT_SM_CE_OnlyAllowCertainVariants<localizes>:message = "If set, all characters will spawn with these variants during this event."
TT_SM_CE_PropsToHide<localizes>:message = "The props that are hidden during the event."
TT_SM_CE_PropsToShow<localizes>:message = "The props that are shown during the event."
CustomEvent := class<concrete>():
    var StealManager : Steal_Manager = Steal_Manager{}
    var PropsToShowOriginalTransforms : []transform = array{}
    var PropsToHideOriginalTransforms : []transform = array{}
    @editable{ToolTip := TT_SM_CE_EventName} EventName : string = ""
    @editable{ToolTip := TT_SM_CE_StartEventTrigger} StartEventTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_CE_EventDurationTimer} EventDurationTimer : timer_device = timer_device{}
    @editable{ToolTip := TT_SM_CE_BoostRarities} BoostRarities : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable{ToolTip := TT_SM_CE_BoostVariants} BoostVariants : ?type{_X : float where _X >= 0.0, _X <= 1.0} = false
    @editable{ToolTip := TT_SM_CE_OnlyAllowCertainRarities} OnlyAllowCertainRarities : ?[]string = false
    @editable{ToolTip := TT_SM_CE_OnlyAllowCertainCharacters} OnlyAllowCertainCharacters : ?[]string = false
    @editable{ToolTip := TT_SM_CE_OnlyAllowCertainVariants} OnlyAllowCertainVariants : ?[]string = false
    @editable{ToolTip := TT_SM_CE_PropsToHide} PropsToHide : []creative_prop = array{}
    @editable{ToolTip := TT_SM_CE_PropsToShow} PropsToShow : []creative_prop = array{}

    #Start the event, activating everything and waiting for the event to complete before deactivating everything
    StartEvent(MAgent : ?agent) : void= spawn{HandleEvent()}
    
    HandleEvent()<suspends> : void =
        EventDurationTimer.Start()
        set StealManager.CurrentEvent = option{Self}
        
        # Teleport PropsToHide underground
        for(idx -> Prop : PropsToHide):
            Prop.Hide()
            if(Prop.TeleportTo[vector3{X := Prop.GetTransform().Translation.X, Y := Prop.GetTransform().Translation.Y, Z := -10000.0}, Prop.GetTransform().Rotation]){}
        
        # Bring PropsToShow back using stored transforms
        for(idx -> Prop : PropsToShow):
            if(OriginalTransform := PropsToShowOriginalTransforms[idx]):
                Prop.Show()
                if(Prop.TeleportTo[OriginalTransform]){}
    
        EventDurationTimer.SuccessEvent.Await()
        set StealManager.CurrentEvent = false
        
        # Bring PropsToHide back using stored transforms
        for(idx -> Prop : PropsToHide):
            if(OriginalTransform := PropsToHideOriginalTransforms[idx]):
                Prop.Show()
                if(Prop.TeleportTo[OriginalTransform]){}
        
        # Teleport PropsToShow back underground
        for(Prop : PropsToShow):
            Prop.Hide()
            if(Prop.TeleportTo[vector3{X := Prop.GetTransform().Translation.X, Y := Prop.GetTransform().Translation.Y, Z := -10000.0}, Prop.GetTransform().Rotation]){}

#A class that allows players to unlock character slots for their plot, has a combination of different slots
TT_SM_CSS_UnlockTrigger<localizes>:message = "The trigger device that is used to unlock this set of character slots. If not set then it will be automatically unlocked."
TT_SM_CSS_CharacterSlots<localizes>:message = "The character slots that are used to hold the characters in the plot."
TT_SM_CSS_PropsToShowWhenUnlocked<localizes>:message = "The props that are shown when this set of character slots is unlocked. Will be hidden automatically at the start of the game."
TT_SM_CSS_PropsToHideWhenUnlocked<localizes>:message = "The props that are hidden when this set of character slots is unlocked. Will be shown automatically at the start of the game."
CharacterSlotSet := class<concrete>():
    @editable{ToolTip := TT_SM_CSS_UnlockTrigger} UnlockTrigger : ?trigger_device = false
    @editable{ToolTip := TT_SM_CSS_CharacterSlots} CharacterSlots : []CharacterSlot = array{}
    @editable UnlockRewards : []GainableResource = array{}  # ✅ NEW: Configure in editor
    @editable{ToolTip := TT_SM_CSS_PropsToShowWhenUnlocked} PropsToShowWhenUnlocked : []creative_prop = array{}
    @editable{ToolTip := TT_SM_CSS_PropsToHideWhenUnlocked} PropsToHideWhenUnlocked : []creative_prop = array{}
    @editable SlotSetsBarrier : barrier_device = barrier_device{}
    var Index : int = 0
    var StealManager : Steal_Manager = Steal_Manager{}
    var PropsToShowOriginalTransforms : []transform = array{}

    # In CharacterSlotSet class, replace the HandleUnlock function:

    HandleUnlock(MAgent : ?agent) : void=
        if(Agent := MAgent?, SP := StealManager.PlayersStealMap[Agent]):
            if(not SP.OwnedSlotSets.Find[Index]):
                set SP.OwnedSlotSets += array{Index}
                StealManager.PersistenceManager.UpdatePlayerSlotSets(Agent, SP.OwnedSlotSets)
                
                # ✅ Give configured rewards directly
                if(PR := StealManager.ResourceManager.PlayersMap[Agent]):
                    PR.Collect(UnlockRewards)
                
                # Reset plot
                for(Plot : StealManager.StealablePlots):
                    if(Plot.CurrentPlayer? = Agent):
                        Plot.PlotResetTrigger.Trigger(Agent)

    AnimatePropUp(Prop : creative_prop, TargetTransform : transform)<suspends> : void =
        Prop.Show()

        if(Prop.TeleportTo[TargetTransform]){}
        
        Sleep(0.05)

        # Start underground
        StartZ := -10000.0
        FinalZ := TargetTransform.Translation.Z
        OvershootZ := FinalZ + 30.0
        
        BaseX := TargetTransform.Translation.X
        BaseY := TargetTransform.Translation.Y
        
        # Teleport to start
        StartXf := transform{
            Translation := vector3{X := BaseX, Y := BaseY, Z := StartZ},
            Rotation := TargetTransform.Rotation,
            Scale := TargetTransform.Scale
        }
        if(Prop.TeleportTo[StartXf]){}
        
        Sleep(0.05)
        
        # Manual smooth rise (30 steps over 0.6 seconds)
        TotalRise := OvershootZ - StartZ
        Steps := 30
        StepDelay := 0.02  # 20ms per step
        
        for(i := 0..Steps):
            Progress := (i * 1.0) / (Steps * 1.0)
            # Ease out curve: 1 - (1-x)^2
            EasedProgress := 1.0 - Pow(1.0 - Progress, 2.0)
            CurrentZ := StartZ + (TotalRise * EasedProgress)
            
            CurrentXf := transform{
                Translation := vector3{X := BaseX, Y := BaseY, Z := CurrentZ},
                Rotation := TargetTransform.Rotation,
                Scale := TargetTransform.Scale
            }
            if(Prop.TeleportTo[CurrentXf]){}
            Sleep(StepDelay)
        
        # Settle down (15 steps over 0.3 seconds)
        SettleDistance := OvershootZ - FinalZ
        SettleSteps := 15
        
        for(i := 0..SettleSteps):
            Progress := (i * 1.0) / (SettleSteps * 1.0)
            # Ease in curve: x^2
            EasedProgress := Pow(Progress, 2.0)
            CurrentZ := OvershootZ - (SettleDistance * EasedProgress)
            
            CurrentXf := transform{
                Translation := vector3{X := BaseX, Y := BaseY, Z := CurrentZ},
                Rotation := TargetTransform.Rotation,
                Scale := TargetTransform.Scale
            }
            if(Prop.TeleportTo[CurrentXf]){}
            Sleep(StepDelay)
        
        # Final lock
        if(Prop.TeleportTo[TargetTransform]){}

#A class that allows players to change their barrier timer
TT_SM_PBTM_ActivateTrigger<localizes>:message = "Trigger device used to activate the modifier for whoever triggers it."
TT_SM_PBTM_Amount<localizes>:message = "The amount of time that is added to the players barrier timer."
TT_SM_PBTM_ModifyBy<localizes>:message = "The type of modifier that is applied to the players barrier timer.\n*Add* - Adds the amount to the current barrier timer.\n*Set* - Sets the barrier timer to the amount."
PlayerBarrierTimerModifier := class<concrete>():
    var StealManager : Steal_Manager = Steal_Manager{}
    @editable{ToolTip := TT_SM_PBTM_ActivateTrigger} ActivateTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_PBTM_Amount} Amount : float = 0.0
    @editable{ToolTip := TT_SM_PBTM_ModifyBy} ModifyBy : ModifierType = ModifierType.Add

        

    # In PlayerBarrierTimerModifier:
    HandleModifier(MAgent : ?agent) : void=
        if(Agent := MAgent?):
            if(SP := StealManager.PlayersStealMap[Agent]):
                Plot := StealManager.FindPlot(Agent)
                
                if(Plot.CurrentPlayer?):
                    if(ModifyBy = ModifierType.Add):
                        set SP.AddedTimerTime += Amount
                        
                        # Update running barriers
                        if(Plot.BarrierSettings.IsRunning?):
                            set Plot.BarrierSettings.TimeRemaining += Amount
                        
                        if(Plot.UpstairsBarrierSettings.IsRunning?):
                            set Plot.UpstairsBarrierSettings.TimeRemaining += Amount
                    else:
                        set SP.AddedTimerTime = Amount
                        
                        if(Plot.BarrierSettings.IsRunning?):
                            NewTotal := Plot.BarrierSettings.InitialDuration + Amount
                            set Plot.BarrierSettings.TimeRemaining = NewTotal
                        
                        if(Plot.UpstairsBarrierSettings.IsRunning?):
                            NewTotal := Plot.UpstairsBarrierSettings.InitialDuration + Amount
                            set Plot.UpstairsBarrierSettings.TimeRemaining = NewTotal
                    
                    # Save to persistence
                    StealManager.PersistenceManager.UpdatePlayerBarrierTimer(Agent, SP.AddedTimerTime)
                    
                    # ✅ Increment generation to cancel any pending updates, then schedule new one
                    set Plot.BarrierSettings.DisplayUpdateGeneration += 1
                    set Plot.UpstairsBarrierSettings.DisplayUpdateGeneration += 1
                    spawn{DelayedDisplayUpdate(Plot, Plot.BarrierSettings.DisplayUpdateGeneration, Plot.UpstairsBarrierSettings.DisplayUpdateGeneration)}

    DelayedDisplayUpdate(Plot : Steal_Plot_Manager, BaseGen : int, UpstairsGen : int)<suspends> : void =
        Sleep(0.05)
        
        # Only update if generation still matches (not cancelled by reset)
        if(Plot.BarrierSettings.DisplayUpdateGeneration = BaseGen):
            Plot.BarrierSettings.UpdateDisplay()
        
        if(Plot.UpstairsBarrierSettings.DisplayUpdateGeneration = UpstairsGen):
            Plot.UpstairsBarrierSettings.UpdateDisplay()

#A class that tracks carryables to make sure they are available for use
TT_SM_TC_CarryableSpawner<localizes>:message = "The carryable spawner device that is used to spawn the carryable when a character is stolen.\n*Required Settings*\nRespawnAutomatically: false\nCarryableTakesDamage: false\nCanBeThrown: false"
TrackedCarryable := class<concrete>():
    @editable{ToolTip := TT_SM_TC_CarryableSpawner} CarryableSpawner : carryable_spawner_device = carryable_spawner_device{}
    var IsAvailable : logic = true

    #Resets the carryable spawner and makes it available again
    Reset() : void=
        CarryableSpawner.Despawn()
        set IsAvailable = true

#A class that tracks the moving button that is used to teleport characters and then they are available
TT_SM_MB_ButtonDevice<localizes>:message = "The button device that is used to move with the character when they are spawned on the conveyer.\n*Required Settings*\nVisibleInGame: false\nInteractionRadius: more than 0.0"
MovingButton := class<concrete>():
    @editable{ToolTip := TT_SM_MB_ButtonDevice} Button : button_device = button_device{}
    @editable AssignedCharacterName : string = ""  # NEW: Which character owns this
    var IsAvailable : logic = true
    var IsResetting : logic = false
    var OwnerGeneration : int = -1

    Reset() : void=
        # Clear SYNCHRONOUSLY
        Button.SetInteractionText(StringToMessage(""))
        Button.Disable()
        
        if(not IsResetting?):
            set IsResetting = true
            spawn{DelayedReset()}
    
    DelayedReset()<suspends> : void=
        Sleep(1.8)
        
        # Teleport
        if(Button.TeleportTo[vector3{X:= -5000.0, Y:= -5000.0, Z:= -5000.0}, rotation{}]){}
        Sleep(0.05)
        if(Button.TeleportTo[vector3{X:= -5000.0, Y:= -5000.0, Z:= -5000.0}, rotation{}]){}
        
        # DON'T re-enable here - GetAvailableButton handles it
        set OwnerGeneration = -1
        set IsAvailable = true
        set IsResetting = false

#A class that allows for the use of a singular hud message device that's text can be changed
TT_SM_CH_HUDDevice<localizes>:message = "The hud message device that is used to show the custom hud message.\n*Required Settings*\nMessage Recipient: Triggering Player"
TT_SM_CH_ChangeText<localizes>:message = "If enabled, will override the hud message text with this text."
CustomHUD := class<concrete>():
    @editable{ToolTip := TT_SM_CH_HUDDevice} HUDDevice : hud_message_device = hud_message_device{}
    @editable{ToolTip := TT_SM_CH_ChangeText} ChangeText : ?string = false

    #Shows the hud message device with the current text, if it has changed it will update the text
    Show(Agent : agent) : void=
        if(NewText := ChangeText?):
            HUDDevice.SetText(MasterS2M(NewText))
        HUDDevice.Show(Agent)

#A class that holds different variants that can be applied to characters
TT_SM_CV_Name<localizes>:message = "The name of this variant."
TT_SM_CV_Chance<localizes>:message = "The chance that this variant will be applied to a character when it is spawned. A chance of 0.2 means there is a 20% chance that this variant will be applied."
TT_SM_CV_IncomeBoost<localizes>:message = "The amount that the income from the character is boosted by when this variant is applied."
TT_SM_CV_PriceIncreaseMultiplier<localizes>:message = "The amount that the price of the character is increased by when this variant is applied. A multiplier of 1.2 means that the price is increased by 20%."
TT_SM_CV_DisplayColor<localizes>:message = "The color that is used to display this variant in the character slot held value info."
CustomVariant := class<concrete>():
    @editable{ToolTip := TT_SM_CV_Name} Name : string = ""
    @editable{ToolTip := TT_SM_CV_Chance} Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable{ToolTip := TT_SM_CV_IncomeBoost} IncomeBoost : float = 1.0
    @editable{ToolTip := TT_SM_CV_PriceIncreaseMultiplier} PriceIncreaseMultiplier : float = 1.0
    @editable{ToolTip := TT_SM_CV_DisplayColor} DisplayColor : color = color{}

#A class that holds different props and spawners that are used for a character preset for each variant
TT_SM_VBP_VariantName<localizes>:message = "The name of this variant, must match the name in the CustomVariant class."
VariantBP := class<concrete>():
    @editable{ToolTip := TT_SM_VBP_VariantName} VariantName : string = ""
    @editable{ToolTip := TT_SM_CP_MovingProp} MovingProp : creative_prop_asset = DefaultCreativePropAsset
    @editable{ToolTip := TT_SM_CP_IdleProp} IdleProp : creative_prop_asset = DefaultCreativePropAsset
    @editable WalkingProp : creative_prop_asset = DefaultCreativePropAsset
    @editable PurchaseSound : audio_player_device = audio_player_device{}
    @editable PurchaseTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_CP_CarryableSpawners} CarryableSpawners : []TrackedCarryable = array{}
    @editable GroundOffsetZ   : float = 0.0
    @editable WalkingGroundOffsetZ : float = 0.0


#Settings used for each plots barrier
TT_SM_BS_Timer<localizes>:message = "The timer device that is used to control the duration of the barrier.\n*Required Settings*\nCompletion Behavior: Reset"
TT_SM_BS_BarrierDevice<localizes>:message = "The barrier device that is used to prevent stealing until the timer runs out.\n*Required Settings*\nIgnore Class: (Same class as the plot)\nEnabledOnPhase: None"
TT_SM_BS_RefreshTrigger<localizes>:message = "The trigger device that is used to refresh the barrier timer.\n*Required Settings*\nActivatingClass: (Same class as the plot)"
TT_SM_BS_InitialDuration<localizes>:message = "The initial duration of the barrier timer."
BarrierSetting := class<concrete>():
    var StealManager : Steal_Manager = Steal_Manager{}
    @editable BarrierDevice : barrier_device = barrier_device{}
    @editable RefreshTrigger : trigger_device = trigger_device{}
    @editable InitialDuration : float = 60.0
    @editable BarrierDisplayProp : creative_prop = creative_prop{}
    var IsRunning : logic = false
    var TimeRemaining : float = 0.0
    var DisplayProp : creative_prop = creative_prop{}
    var MaterialInstance01 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance02 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    var MaterialInstance03 : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}
    
    # ✅ NEW: Store the plot owner
    var PlotOwner : ?agent = false
    
    var DisplayUpdateGeneration : int = 0


    UpdateDisplay() : void =
        if (IsRunning?):
            AssignParameters(MaterialInstance01, "Base Locked", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
            AssignParameters(MaterialInstance02, RoundedString("", TimeRemaining, 0, "s"), StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)
            AssignParameters(MaterialInstance03, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)
        else:
            # ✅ Calculate total - use stored owner
            var TotalTime : float = InitialDuration
            if(Owner := PlotOwner?):
                if(SP := StealManager.PlayersStealMap[Owner]):
                    set TotalTime = InitialDuration + SP.AddedTimerTime
            
            AssignParameters(MaterialInstance01, "Lock Base", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 1)
            AssignParameters(MaterialInstance02, RoundedString("", TotalTime, 0, "s"), StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 2)
            AssignParameters(MaterialInstance03, "", StealManager.CharacterHeldValueSettings.HeldValueInfoSettings, 3)
        
        # Re-apply materials to prop
        if(DisplayProp.IsValid[]):
            DisplayProp.SetMaterial(MaterialInstance01, ?Index := 1)
            DisplayProp.SetMaterial(MaterialInstance02, ?Index := 2)
            DisplayProp.SetMaterial(MaterialInstance03, ?Index := 0)
    
    CountdownLoop()<suspends> : void =
        loop:
            if (not IsRunning?):
                break
            Sleep(1.0)
            set TimeRemaining -= 1.0
            if (TimeRemaining <= 0.0):
                set TimeRemaining = 0.0
                set IsRunning = false
                BarrierDevice.Disable()
                # ❌ DON'T CLEAR PlotOwner HERE
                # set PlotOwner = false  # <-- REMOVE THIS LINE
                UpdateDisplay()
                break
            UpdateDisplay()

#Settings used to control how the held value in character slots are handled and displayed
TT_SM_CV_HeldValueInfoLines<localizes>:message = "The lines that are used to display the held value info in the character slots."
TT_SM_CV_HeldValueInfoSettings<localizes>:message = "The settings that are used to control how the held value info is displayed in the character slots."
TT_SM_CV_ApplyBoostPreCollection<localizes>:message = "If enabled, will apply the resource boost to the held value before it is collected by the player."
CharacterHeldValueSetting := class<concrete>():
    @editable{ToolTip := TT_SM_CV_HeldValueInfoLines} HeldValueInfoLines : []HeldValueInfoLine = array{}
    @editable{ToolTip := TT_SM_CV_HeldValueInfoSettings} HeldValueInfoSettings : Text_Banner = Text_Banner{}
    @editable{ToolTip := TT_SM_CV_ApplyBoostPreCollection} ApplyBoostPreCollection : logic = false

#Settings used to control how each line in a character slots held value info is displayed
TT_SM_HVIL_Line<localizes>:message = "The line number that this held value info line will be displayed in."
TT_SM_HVIL_Prefix<localizes>:message = "The prefix that is displayed before the held value info."
TT_SM_HVIL_Suffix<localizes>:message = "The suffix that is displayed after the held value info."
TT_SM_HVIL_Show<localizes>:message = "The type of held value info that is displayed."
HeldValueInfoLine := class<concrete>():
    @editable{ToolTip := TT_SM_HVIL_Line} Line : type{_X : int where _X >= 1, _X <= 3} = 1
    @editable{ToolTip := TT_SM_HVIL_Prefix} Prefix : string = ""
    @editable{ToolTip := TT_SM_HVIL_Suffix} Suffix : string = ""
    @editable{ToolTip := TT_SM_HVIL_Show} Show : HeldValueInfoType = HeldValueInfoType.Nothing

#A class that holds different triggers for controlling plots
TT_SM_PT_ManualAddPlayerToPlotTrigger<localizes>:message = "The trigger device that is used to manually add a player to the plot. Not required if auto assign is enabled."
TT_SM_PT_PlayerIsAddedToPlotTrigger<localizes>:message = "A trigger device that is triggerd for a player whenever they are added to the plot. Can be used to activate things such as teleporters or player references."
TT_SM_PT_PlotIsResetTrigger<localizes>:message = "A trigger device that is triggered for a player whenever the plot is reset. Can be used to reset things such as player references."
PlotTrigger := class<concrete>():
    @editable{ToolTip := TT_SM_PT_ManualAddPlayerToPlotTrigger} ManualAddPlayerToPlotTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_PT_PlayerIsAddedToPlotTrigger} PlayerIsAddedToPlotTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_SM_PT_PlotIsResetTrigger} PlotIsResetTrigger : trigger_device = trigger_device{}

#Settings used to control the conveyer that handles new characters
TT_SM_CS_InitialLocation<localizes>:message = "The initial location of the conveyer that characters will be spawned at."
TT_SM_CS_FinalLocation<localizes>:message = "The final location of the conveyer that characters will be moved to."
TT_SM_CS_Speed<localizes>:message = "The speed the characters will move."
TT_SM_CS_Frequency<localizes>:message = "How many seconds in between each character spawn on the conveyer."
TT_SM_CS_PriceIncreasePerPurchase<localizes>:message = "The amount that the price of the character will increase by for each purchase made while the character moving towards a plot."
ConveyerSetting := class<concrete>():
    @editable SkyHeight : float = 2000.0  # How high characters spawn
    @editable HoverHeight : float = 300.0  # Where they hover for purchasing
    @editable SpawnAreaMinX : float = -1000.0
    @editable SpawnAreaMaxX : float = 1000.0
    @editable SpawnAreaMinY : float = -1000.0
    @editable SpawnAreaMaxY : float = 1000.0
    @editable FallDuration : float = 3.0  # Time to fall from sky to hover
    @editable BobAmount : float = 20.0  # How much they bob up/down
    @editable BobSpeed : float = 2.0  # Speed of bobbing
    @editable Frequency : float = 2.0  # Seconds between spawns
    @editable TimeBeforeDespawn : float = 15.0  # How long they hover before disappearing
    @editable FinalLocation : transform = transform{}   # where props walk to if not purchased
    @editable{ToolTip := TT_SM_CS_PriceIncreasePerPurchase} PriceIncreasePerPurchase : float = 0.1

    # NEW: walking and landing
    @editable WalkSpeed : float = 450.0            # units/sec for plot walk
    @editable LandDuration : float = 0.35          # time to drop from hover to ground
    @editable WalkStartZOffset : float = 0.0       # optional offset if mesh needs it

#A custom rarity that can be assigned to different character presets
TT_SM_CR_Name<localizes>:message = "The name of the custom rarity."
TT_SM_CR_Chance<localizes>:message = "The chance of this custom rarity being selected when spawning characters."
CustomRarity := class<concrete><unique>():
    @editable{ToolTip := TT_SM_CR_Name} Name : string = ""
    @editable{ToolTip := TT_SM_CR_Chance} Chance : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable DisplayColor : color = color{}

#A collection of different failure hud message devices
TT_SM_HC_PriceFailureHUD<localizes>:message = "The hud message device that is shown when the player does not have enough money to purchase a character."
TT_SM_HC_PlotFullHUD<localizes>:message = "The hud message device that is shown when the plot is full and the player cannot purchase or steal a character."
TT_SM_HC_AlreadyPurchasingHUD<localizes>:message = "The hud message device that is shown when the player is already purchasing a character and cannot purchase the same one."
HUDCollection := class<concrete>():
    @editable{ToolTip := TT_SM_HC_PriceFailureHUD} PriceFailureHUD : CustomHUD = CustomHUD{}
    @editable{ToolTip := TT_SM_HC_PlotFullHUD} PlotFullHUD : CustomHUD = CustomHUD{}
    @editable{ToolTip := TT_SM_HC_AlreadyPurchasingHUD} AlreadyPurchasingHUD : CustomHUD = CustomHUD{}

#A class that holds data for each character a player owns which can be saved and loaded
Character_Data := class<unique>():
    Name : string
    var HeldValue : float = 0.0
    var Count : int = 0
    var Variant : string = ""

#Different types of modifiers that can be applied to barrier added time
ModifierType := enum:
    Add
    Set

#Different options for controlling what is displayed in each line when displaying a slots held value info
HeldValueInfoType := enum:
    Nothing
    Value
    Name        


FixTransform(InTransform : transform) : transform=
    return transform{
        Translation := vector3{
            X := InTransform.Translation.X,
            Y := -InTransform.Translation.Y,   # mirror Y
            Z := InTransform.Translation.Z
        },
        Rotation := InTransform.Rotation,
        Scale := InTransform.Scale
    }
    
    

#MOVE TO MASTER HELPER
GetRotationToLocation(RotatedLocation : vector3 , LocationToRotateTo : vector3) : rotation=
    if(LookDirection := (LocationToRotateTo - RotatedLocation).MakeUnitVector[]):
        Yaw := RadiansToDegrees(ArcTan(LookDirection.Y, LookDirection.X))
        Pitch := 0.0
        Roll := 0.0
        NewRotation := MakeRotationFromYawPitchRollDegrees(Yaw, Pitch, Roll)
        return NewRotation
    return rotation{}

    # Teleports a prop underground to remove collision
TeleportPropUnderground(Prop : creative_prop) : void =
    CurrentTransform := Prop.GetTransform()
    UndergroundTransform := transform{
        Translation := vector3{
            X := CurrentTransform.Translation.X,
            Y := CurrentTransform.Translation.Y, 
            Z := -10000.0  # Far underground
        },
        Rotation := CurrentTransform.Rotation,
        Scale := CurrentTransform.Scale
    }
    if(Prop.TeleportTo[UndergroundTransform]){}

# Brings a prop back to its original position
TeleportPropBack(Prop : creative_prop, OriginalTransform : transform) : void =
    if(Prop.TeleportTo[OriginalTransform]){}

StringToMessage<localizes>(Text : string) : message = "{Text}"