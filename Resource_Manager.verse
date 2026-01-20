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
using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/JSON }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Colors/NamedColors }
using { /Verse.org/Random }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

#THIS DEVICE CREATES CUSTOM RESOURCES FOR THE PLAYER

#Main resource manager creative device
TT_RM_AllResources<localizes>:message = "All of the resources that the players can collect (e.g. Money, Gems, etc.)"
TT_RM_ResourceModifiers<localizes>:message = "Used to spend or collect resources."
TT_RM_PositivePopUpSettings<localizes>:message = "Settings used to control 'pop ups' which can be displayed on the player's UI whenever a resource or attribute changes. Only effects positive collections."
TT_RM_NegativePopUpSettings<localizes>:message = "Settings used to control 'pop ups' which can be displayed on the player's UI whenever a resource or attribute changes. Only effects negative collections / spending."
TT_RM_DataIndicatorDetails<localizes>:message = "Settings used to create custom held values which can be communicated between Map Academy devices without needing direct references."  
TT_RM_ShowEntirePlayerUITrigger<localizes>:message = "Trigger Device that when triggered will show the Resource UI."
TT_RM_HideEntirePlayerUITrigger<localizes>:message = "Trigger Device that when triggered will hide the Resource UI."
TT_RM_ResetTrigger<localizes>:message = "Trigger Device that when will reset all of the resources for the player who triggers it."
Resource_Manager := class(creative_device):
    PersistenceManager : Base_Persistence_Manager = Resource_Persistence_Manager{}
    @editable{ToolTip := TT_RM_AllResources} AllResources : []GeneralResource = array{}
    @editable{ToolTip := TT_RM_ResourceModifiers} ResourceModifiers : []ResourceModifier = array{}
    @editable{ToolTip := TT_RM_PositivePopUpSettings} PositivePopUpSettings : PopUpAnimationSetting = PopUpAnimationSetting{}
    @editable{ToolTip := TT_RM_NegativePopUpSettings} NegativePopUpSettings : PopUpAnimationSetting = PopUpAnimationSetting{}
    @editable{ToolTip := TT_RM_DataIndicatorDetails} DataIndicatorDetails : DataIndicator_Details = DataIndicator_Details{}
    @editable{ToolTip := TT_RM_ShowEntirePlayerUITrigger} ShowEntireResourceUITrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_RM_HideEntirePlayerUITrigger} HideEntireResourceUITrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_RM_ResetTrigger} ResetTrigger : trigger_device = trigger_device{}
    var PlayersMap : [player]Player_Resource_Data = map{}
    var NextPopupIdx : [player]int = map{}
    
    #Initializes players and sets up other devices
    OnBegin<override>()<suspends>:void=
        CreateDefaultDataIndicators()
        
        for(Player : GetPlayspace().GetPlayers()){spawn. InitResourcePlayer(Player)}
        GetPlayspace().PlayerAddedEvent().Subscribe(InitResourcePlayerPre)
        GetPlayspace().PlayerRemovedEvent().Subscribe(RemoveFromPlayerMap)

        for(C : ResourceModifiers):
            set C.ResourceManager = Self
            C.ActivateTrigger.TriggeredEvent.Subscribe(C.PreHandleTrigger)

        for(DM : DataIndicatorDetails.DataIndicatorModifiers):
            set DM.ResourceManager = Self
            DM.ActivateTrigger.TriggeredEvent.Subscribe(DM.PreHandleTrigger)

        ShowEntireResourceUITrigger.TriggeredEvent.Subscribe(ShowResourceUIFromTrig)
        HideEntireResourceUITrigger.TriggeredEvent.Subscribe(HideResourceUIFromTrig)
        ResetTrigger.TriggeredEvent.Subscribe(ResetResources)

            # Add this function to Resource_Manager (copy the pattern from GetNewResources):
    GetNewDataIndicators() : []BaseDataIndicator =
        var NewDataIndicators : []BaseDataIndicator = array{}
        for(DI : DataIndicatorDetails.BaseDataIndicators):
            NewDI := MakeDataIndicator(DI)  # ✅ This already exists and creates a copy
            set NewDataIndicators += array{NewDI}
        return NewDataIndicators

    #Initializes a resource player
    InitResourcePlayerPre(InitPlayer : player) : void = spawn. InitResourcePlayer(InitPlayer)
    InitResourcePlayer(InitPlayer : player)<suspends>: void=
        if(not PlayersMap[InitPlayer]):
            NewResources := GetNewResources()
            NewDataIndicators := GetNewDataIndicators()  # ✅ Create unique copies for this player
            
            if(set PlayersMap[InitPlayer] = Player_Resource_Data{      
                Player := InitPlayer
                ResourceManager := Self
                Resources := NewResources
                DataIndicators := NewDataIndicators  # ✅ Use the copied data indicators
                PositivePopUpSettings := PositivePopUpSettings
                NegativePopUpSettings := NegativePopUpSettings
                }){}
                
            if(RP := PlayersMap[InitPlayer]):  
                Sleep(1.0)
                InitializeSavedData(InitPlayer)
                RP.InitPlayerDataIndicators()
                RP.Initialize()
                
    #Initializes the saved resource data for a player
    InitializeSavedData(Player : player): void=
        PersistenceManager.InitializePlayer(Player)
        if(RP := PlayersMap[Player],PlayerStats := PersistenceManager.GetPlayerStats[Player]):
            for(idx -> Re : RP.Resources):
                for(SIdx -> SavedResource : PlayerStats.ResourceCollection):
                    if(Re.ResourceName = SavedResource.ResourceName):
                        if(Re.PersistenceControls.AmountPersistence?){set Re.ResourceAmount = SavedResource.ResourceCount}
                        if(Re.PersistenceControls.BoostPersistence?){set Re.ResourceBoostAmount = SavedResource.ResourceBoost}
                        if(Re.PersistenceControls.ChancePersistence?){set Re.ResourceChanceAmount = SavedResource.ResourceChance}
                        if(Re.PersistenceControls.UIVisibilityPersistence?){set Re.ResourceVisibility = SavedResource.ResourceVisibility}

    #Removes the player from the map whenever they leave the session
    RemoveFromPlayerMap(Agent:agent) : void=
        spawn{DelayedRemove(Agent)}

    #Delays so that other devices have a chance to still access the player before the data is removed
    DelayedRemove(Agent : agent)<suspends> : void=
        Sleep(1.0)
        if(Player := player[Agent],Exists := PlayersMap[Player]):
            if(NewMap := PlayersMap.WithRemovedKey(Player)?):
                set PlayersMap = NewMap

    #Resets the player's resources
    ResetResources(MAgent : ?agent) : void =
        if(Agent := MAgent?, RP := PlayersMap[Agent]): 
            RP.ResetResources()

    #Creates default data indicators for all resources
    CreateDefaultDataIndicators() : void=
        for(Res : AllResources):
            NewDataIndicatorAmount := BaseDataIndicator:
                ResourceName := Res.ResourceName
                ConvertToNumber := true
                InitialValue := "0"
            NewDataIndicatorBoost := BaseDataIndicator:
                ResourceName := Res.ResourceName + "_Boost"
                ConvertToNumber := true
                InitialValue := "0"
            NewDataIndicatorChance := BaseDataIndicator:
                ResourceName := Res.ResourceName + "_Chance"
                ConvertToNumber := true
                InitialValue := "0"
            set DataIndicatorDetails.BaseDataIndicators += array{NewDataIndicatorAmount}
            set DataIndicatorDetails.BaseDataIndicators += array{NewDataIndicatorBoost}
            set DataIndicatorDetails.BaseDataIndicators += array{NewDataIndicatorChance}

    #Creates a data indicator for a value
    CreateDataIndicator<public>(Name : string, ConvertToNumber : logic):void=
        NewDataIndicator := BaseDataIndicator:
            ResourceName := Name
            ConvertToNumber := ConvertToNumber
            InitialValue := if(ConvertToNumber?){"0"}else{""}
        var AlreadyExists : logic = false
        for(DI : DataIndicatorDetails.BaseDataIndicators, DI.ResourceName = Name):
            set AlreadyExists = true
        if(not AlreadyExists?):
            set DataIndicatorDetails.BaseDataIndicators += array{NewDataIndicator}
        for(RP : PlayersMap):
            var Found : logic = false
            for(DI : RP.DataIndicators, DI.ResourceName = Name):
                set Found = true
            if(not Found?):
                PlayerDataIndicator := MakeDataIndicator(NewDataIndicator)
                PlayerDataIndicator.SetAgent(RP.Player)
                set RP.DataIndicators += array{PlayerDataIndicator}
    
    #Returns all of the players in the current match who can afford a price
    GetPlayersWhoCanAfford(Player : agent , NewSpendResource : SpendableResource , Amount : float) : []agent =
        var AffordPlayers : []agent = array{}
        for(DifferentPlayer : GetPlayspace().GetPlayers() , DifferentPlayer <> Player , DiffRP := PlayersMap[DifferentPlayer]):
            HasEnough := DiffRP.Check(array{NewSpendResource})
            if(HasEnough?){set AffordPlayers += array{DifferentPlayer}}
        return AffordPlayers

    #Returns a new array of resources that will be unique to each player
    GetNewResources() : []GeneralResource =
        var NewResources : []GeneralResource = array{}
        for(Re : AllResources):
            NewResource := GeneralResource{
                ResourceName := Re.ResourceName
                ResourceAmount := 0.0
                ResourceBoostAmount := 1.0
                ResourceChanceAmount := 0.0
                AmountText := false
                AmountImage := false
                BoostText := false
                BoostImage := false
                ResourceVisibility := if(InitVis := Re.UISettings?.StartUIVisible){InitVis} else{false}
                UISettings := Re.UISettings
                PersistenceControls := Re.PersistenceControls
                ResetControls := Re.ResetControls
                RebirthControls := Re.RebirthControls
                BaseCollectionChance := Re.BaseCollectionChance
            }
            set NewResources += array{NewResource}
        return NewResources

    #Shows the player's resource UI whenever triggered
    ShowResourceUIFromTrig(MAgent : ?agent) : void =
        if(Agent := MAgent? , RP := PlayersMap[Agent]):
            RP.ResourceCanvas.SetVisibility(widget_visibility.Visible)

    #Hides the player's resource UI whenever triggered
    HideResourceUIFromTrig(MAgent : ?agent) : void =
        if(Agent := MAgent?, RP := PlayersMap[Agent]): 
            RP.ResourceCanvas.SetVisibility(widget_visibility.Hidden)


#Player Class --------------------------------------------------------------------------------------------------------------------------------------------------------------------------


#Class for each player holding data
Player_Resource_Data := class<unique>(Base_Player):
    ResourceManager : Resource_Manager
    PositivePopUpSettings : PopUpAnimationSetting
    NegativePopUpSettings : PopUpAnimationSetting
    PositivePopUp : PopUpCreator = PopUpCreator{}
    NegativePopUp : PopUpCreator = PopUpCreator{}
    var Resources : []GeneralResource
    var ResourceCanvas : canvas = canvas{}
    var DataIndicators : []BaseDataIndicator = array{}
    ResourceChangedEvent : event(tuple(player, float, int, GeneralResource, ResourceEffectType, logic, logic, logic, ?PopUpAnimationSetting)) = event(tuple(player, float, int, GeneralResource, ResourceEffectType, logic, logic, logic, ?PopUpAnimationSetting)){}
    
    #Rebirth Values    
    var RebirthBoostAmount : float = 0.0      
    var RebirthAmount : float = 0.0         
    

    #Prestige Values
    var PrestigeAmount : float = 0.0
    var PrestigeBoostAmount : float = 0.0
    var SavePrestigePersistence : logic = false
    var PrestigeText : text_block = text_block{}
    var PrestigeImage : texture_block = texture_block{DefaultImage := MasterAssets.Placeholder}
    #Initializes the UI for the player
    Initialize() : void=
        PositivePopUp.InitializePopUp(Player)
        NegativePopUp.InitializePopUp(Player)
        # NEW: Set the resource manager reference
        set PositivePopUp.ResourceManagerRef = option{ResourceManager}
        set NegativePopUp.ResourceManagerRef = option{ResourceManager}
        if(PlayerUI := GetPlayerUI[Player]):
            NewCanvas : canvas = canvas{}
            for(idx -> Re : Resources, RUI := Re.UISettings?):
                if(DisplayAmount := RUI.DisplayAmountOnUI?):
                    if(NewImage := DisplayAmount.Image?):  
                        NewWidget := NewImage.GetNewWidget() 
                        NewCanvas.AddWidget(NewImage.Position.MakeCanvasSlot(NewWidget, false))
                        set Re.AmountImage = option{NewWidget}
                    if(NewText := DisplayAmount.Text?): 
                        NewWidget := NewText.GetNewWidget() 
                        NewCanvas.AddWidget(NewText.Position.MakeCanvasSlot(NewWidget, false))
                        set Re.AmountText = option{NewWidget}
                if(DisplayBoost := RUI.DisplayBoostOnUI?):
                    if(NewImage := DisplayBoost.Image?):  
                        NewWidget := NewImage.GetNewWidget() 
                        NewCanvas.AddWidget(NewImage.Position.MakeCanvasSlot(NewWidget, false))
                        set Re.BoostImage = option{NewWidget}
                    if(NewText := DisplayBoost.Text?):  
                        NewWidget := NewText.GetNewWidget() 
                        NewCanvas.AddWidget(NewText.Position.MakeCanvasSlot(NewWidget, false))
                        set Re.BoostText = option{NewWidget}
                spawn{HandleUIVisibility(Re)}
            PlayerUI.AddWidget(NewCanvas)
            set ResourceCanvas = NewCanvas
        UpdateUI()
        
    #Waits for the shown trigger to be triggered
    HandleUIVisibility(Re : GeneralResource)<suspends> : void=
        if(RUI := Re.UISettings?):
            if(RUI.StartUIVisible = Re.ResourceVisibility):
                if(RUI.StartUIVisible?):
                    set Re.ResourceVisibility = true
                else:
                    set Re.ResourceVisibility = false
                    UpdateUI()
            else:
                if(not Re.ResourceVisibility?):
                    UpdateUI()
            UpdatePersistence(Re)       

            race:
                #Makes the UI Visible whenever the trigger is triggered by the player
                block:
                    if(ShowTrigger := RUI.ShowResourceUITrigger?):
                        loop:
                            MAgent := ShowTrigger.TriggeredEvent.Await()
                            if(Agent := MAgent?):
                                if(Agent = Player):
                                    set Re.ResourceVisibility = true
                                    UpdateUI()
                                    UpdatePersistence(Re)       

                    else:
                        StallEvent : event() = event(){}
                        StallEvent.Await()
                block:
                    if(HideTrigger := RUI.HideResourceUITrigger?):
                        loop:
                            MAgent := HideTrigger.TriggeredEvent.Await()
                            if(Agent := MAgent?):
                                if(Agent = Player):
                                    set Re.ResourceVisibility = false
                                    UpdateUI()
                                    UpdatePersistence(Re)       

                    else:
                        StallEvent : event() = event(){}
                        StallEvent.Await()

                #Ends the loops whenever the player leaves
                block:
                    loop:
                        LeavingPlayer := ResourceManager.GetPlayspace().PlayerRemovedEvent().Await()
                        if(LeavingPlayer = Player):
                            break

        #Updates the UI all resource values and data indicators
    UpdateUI() : void=
        for(idx -> Re : Resources):
            if(RUI := Re.UISettings?):
                # Update canvas text widgets
                if(Widget := Re.BoostText?):
                    if(Re.RebirthControls.IsAmountEffectedByRebirths?):
                        Widget.SetText(RoundedAmount("",Re.ResourceBoostAmount + (RebirthAmount * RebirthBoostAmount) ,1,"x"))
                    else:
                        Widget.SetText(RoundedAmount("",Re.ResourceBoostAmount,1,"x"))
                if(Widget := Re.AmountText?, AmountDisplaySetting := RUI.DisplayAmountOnUI?):
                    if(NewText := AmountDisplaySetting.Text?):  
                        Widget.SetText(RoundedAmount(NewText.Prefix,Re.ResourceAmount, AmountDisplaySetting.RoundTextDecimalPlace,NewText.Suffix))
                
                # NEW: Update HUD total
                if(HUD := RUI.TotalHUDDevice?):
                    FormattedTotal := RoundedString("", Re.ResourceAmount, 0, "")
                    HUD.SetText(MasterS2M(FormattedTotal))
                    if(Re.ResourceVisibility?):
                        HUD.Show(Player)
                    else:
                        HUD.Hide(Player)
            
            # Handle visibility for canvas widgets
            if(Re.ResourceVisibility?):
                if(Widget := Re.AmountImage?){Widget.SetVisibility(widget_visibility.Visible)}
                if(Widget := Re.AmountText?){Widget.SetVisibility(widget_visibility.Visible)}
                if(Widget := Re.BoostImage?){Widget.SetVisibility(widget_visibility.Visible)}
                if(Widget := Re.BoostText?){Widget.SetVisibility(widget_visibility.Visible)}
            else:
                if(Widget := Re.AmountImage?){Widget.SetVisibility(widget_visibility.Hidden)}
                if(Widget := Re.AmountText?){Widget.SetVisibility(widget_visibility.Hidden)}
                if(Widget := Re.BoostImage?){Widget.SetVisibility(widget_visibility.Hidden)}
                if(Widget := Re.BoostText?){Widget.SetVisibility(widget_visibility.Hidden)}
            
            # Update data indicators
            if(DataIndicator := GetDataIndicator[Self, Re.ResourceName]):
                FormattedValue : string = RoundedString("", Re.ResourceAmount, 0, "")
                DataIndicator.SetValue(FormattedValue)
            if(DataIndicator := GetDataIndicator[Self, Re.ResourceName + "_Boost"]):
                FormattedValue := RoundedString("", Re.ResourceBoostAmount, 0, "")
                DataIndicator.SetValue(FormattedValue)
            if(DataIndicator := GetDataIndicator[Self, Re.ResourceName + "_Chance"]):
                FormattedValue := RoundedString("", Re.ResourceChanceAmount, 0, "")
                DataIndicator.SetValue(FormattedValue)
                
            if(Re.ResourceName = "Rebirth"):
                set RebirthAmount = Re.ResourceAmount
        PrestigeText.SetText(RoundedAmount("",PrestigeAmount,0,""))

    #Adds a resource to persistence based on the game type
    UpdatePersistence(Resource : GeneralResource) : void=
        PersistenceManager := ResourceManager.PersistenceManager
        if(ResourcePM := Resource_Persistence_Manager[PersistenceManager]):
            CurrentResourceAmount := if(Resource.PersistenceControls.AmountPersistence?){Resource.ResourceAmount} else{0.0}
            CurrentBoostAmount := if(Resource.PersistenceControls.BoostPersistence?){Resource.ResourceBoostAmount} else{1.0}
            CurrentChanceAmount := if(Resource.PersistenceControls.ChancePersistence?){Resource.ResourceChanceAmount} else{0.0}
            CurrentVisibility := if(Resource.PersistenceControls.UIVisibilityPersistence?){Resource.ResourceVisibility} else{true}
            ResourcePM.RecordNewResourcePersistence(Player, Resource.ResourceName, CurrentResourceAmount , CurrentBoostAmount, CurrentChanceAmount , CurrentVisibility)

    #Directly changes a resource amount and updates its persistence
    ResourceChange(Amount : float , ReIDX : int , EffectedResource : GeneralResource , WhatToEffect : ResourceEffectType , ShowPopUp : logic , EffectedByBoost : logic , EffectedByRebirths : logic , MaybePopUpSettings : ?PopUpAnimationSetting, ?CriticalAmount : float = 1.0) : void=
        var NewAmount : float = Amount
        if(EffectedByRebirths?){set NewAmount = NewAmount * (1.0 + RebirthAmount * RebirthBoostAmount)}
        if(EffectedByBoost?){set NewAmount = NewAmount * EffectedResource.ResourceBoostAmount}

        if(WhatToEffect = ResourceEffectType.BaseAmount):
            set EffectedResource.ResourceAmount += NewAmount
        else if(WhatToEffect = ResourceEffectType.BoostAmount):
            set EffectedResource.ResourceBoostAmount += NewAmount
        else if(WhatToEffect = ResourceEffectType.ChanceAmount):
            set EffectedResource.ResourceChanceAmount += NewAmount

        if(ShowPopUp?):
            var UsedPopUp : ?PopUpCreator = false
            var FinalPopUpSettings : PopUpAnimationSetting = PopUpAnimationSetting{}
            if(Amount > 0.0){set UsedPopUp = option{PositivePopUp} , set FinalPopUpSettings = PositivePopUpSettings}
            else if(Amount < 0.0){set UsedPopUp = option{NegativePopUp}, set FinalPopUpSettings = NegativePopUpSettings}
            if(NewPopUp := UsedPopUp?):
                if(NewPopUpSettings := MaybePopUpSettings?):
                    set NewPopUp.PopUpAnimationSettings = NewPopUpSettings
                else:
                    set NewPopUp.PopUpAnimationSettings = FinalPopUpSettings
                spawn{NewPopUp.AddPopUp(Player,EffectedResource.ToPopUpData(CriticalAmount), NewAmount)}

        UpdatePersistence(EffectedResource)
        UpdateUI()
        ResourceChangedEvent.Signal(Player , Amount, ReIDX, EffectedResource, WhatToEffect, ShowPopUp, EffectedByBoost, EffectedByRebirths, MaybePopUpSettings)

    #Collects a resource
    Collect(Res : []BaseResource): void=   
        for(idx -> Re : Resources):
            for(GainRes : Res):
                if(Re.ResourceName = GainRes.ResourceName):
                    FinalChance := GetRandomFloat(0.0,1.0)

                    #Additional Collectors
                    if(NewRes := ResourceModifierResource[GainRes]):
                        CollectionChance := if(OC := NewRes.OverrideCollectionChance?){OC}else{Re.BaseCollectionChance}
                        if(FinalChance <= (CollectionChance + Re.ResourceChanceAmount)):
                            HandleResourceModifierResourceResource(idx , NewRes , Re)
                    
                    #Gainable Resources
                    else if(NewRes := GainableResource[GainRes]):
                        CollectionChance := if(OC := NewRes.OverrideCollectionChance?){OC}else{Re.BaseCollectionChance}
                        if(FinalChance <= (CollectionChance + Re.ResourceChanceAmount)):
                            HandleGainableResource(idx , NewRes , Re)

                    #Resets
                    else if(NewRes := ResetResource[GainRes]):
                        HandleResetResource(idx , NewRes , Re)


    #Handles collection for Reset Resources
    HandleResetResource(idx : int , NewRes : ResetResource , Re : GeneralResource) : void=
        if(Re.ResetControls.ShouldAmountReset?):
            ResourceChange(Amount := -Re.ResourceAmount , ReIDX := idx , EffectedResource := Re  , WhatToEffect := ResourceEffectType.BaseAmount, false, false, false, false)
        if(Re.ResetControls.ShouldBoostReset?):
            ResourceChange(Amount := -Re.ResourceBoostAmount + 1.0 , ReIDX := idx , EffectedResource := Re  , WhatToEffect := ResourceEffectType.BoostAmount, false, false, false, false)
        if(Re.ResetControls.ShouldChanceReset?):
            ResourceChange(Amount := -Re.ResourceChanceAmount, ReIDX := idx , EffectedResource := Re  , WhatToEffect := ResourceEffectType.ChanceAmount, false, false, false, false)
        if(Re.ResetControls.ShouldUIVisibilityReset?):
            if(InitialVisibility := Re.UISettings?.StartUIVisible){set Re.ResourceVisibility = InitialVisibility}
            UpdateUI()
        UpdatePersistence(Re)

    #Handles collection for Gainable Resources
    HandleGainableResource(idx : int , NewRes : GainableResource , Re : GeneralResource) : void=
        var NewAmount : float = NewRes.Amount

        #Handles collecting second resource
        if:
            Multiplier := NewRes.CollectDifferentResource?.DifferentResourceAmountMultiplier
            SecondResource := NewRes.CollectDifferentResource?.DifferentResourceName
        then:
            for(Res : Resources, Res.ResourceName = SecondResource){set NewAmount = (Res.ResourceAmount * Multiplier)}

        var ShouldRebirthEffect : logic = if(
        NewRes.WhatToEffect = ResourceEffectType.BaseAmount):
            Re.RebirthControls.IsAmountEffectedByRebirths
        else if(NewRes.WhatToEffect = ResourceEffectType.BoostAmount):
            Re.RebirthControls.IsBoostEffectedByRebirths
        else:
            Re.RebirthControls.IsChanceEffectedByRebirths
            
        if(Override := NewRes.OverrideRebirthEffect?){set ShouldRebirthEffect = Override}

        ResourceChange(Amount := NewAmount , ReIDX := idx , EffectedResource := Re  , WhatToEffect := NewRes.WhatToEffect, ShowPopUp := NewRes.ShowPopUp, EffectedByBoost := NewRes.EffectedByBoost , EffectedByRebirths := ShouldRebirthEffect , MaybePopUpSettings := NewRes.OverridePopUpSettings , ?CriticalAmount := NewRes.CriticalAmount)

    #Combines different messages for displaying steal information to the player
    StealMessageCombine<localizes>(Message1 : message, Message2 : message,Message3 : message , Message4 : message) : message = "{Message1}{Message2}{Message3}{Message4}"
    
    #Handles collection for addition collector resources
    HandleResourceModifierResourceResource(idx : int , NewRes : ResourceModifierResource , Re : GeneralResource) : void=
        var NewAmount : float = NewRes.Amount
        var ShouldCollect : logic = true
        var ShouldRebirthEffect : logic = if(
        NewRes.WhatToEffect = ResourceEffectType.BaseAmount):
            Re.RebirthControls.IsAmountEffectedByRebirths
        else if(NewRes.WhatToEffect = ResourceEffectType.BoostAmount):
            Re.RebirthControls.IsBoostEffectedByRebirths
        else:
            Re.RebirthControls.IsChanceEffectedByRebirths

        #Handles collecting second resource
        if(DiffResource := NewRes.CollectDifferentResource?):
            Multiplier := DiffResource.DifferentResourceAmountMultiplier
            SecondResource := DiffResource.DifferentResourceName
            for(Res : Resources, Res.ResourceName = SecondResource){set NewAmount = (Res.ResourceAmount * Multiplier)}
                
        #Handles random range
        if(Range := NewRes.RandomAmountRange?):
            var RandomAmount : float = GetRandomFloat(Range.Minimum , Range.Maximum)
            if(Range.SelectInteger? , RandomAmountInt := Int[RandomAmount]):
                set RandomAmount = RandomAmountInt * 1.0
            set NewAmount = RandomAmount

        #Checks and updates rebirth override
        if(Override := NewRes.OverrideRebirthEffect?){set ShouldRebirthEffect = Override}

        #Handles stealing resources
        if(StealHUD := NewRes.StealFromRandomPlayer?):
            NewSpendResource := SpendableResource{ResourceName := NewRes.ResourceName, Amount := NewAmount}
            AffordPlayers := ResourceManager.GetPlayersWhoCanAfford(Player,NewSpendResource , NewAmount)
            if(AffordPlayers.Length > 0):
                if(SelectedPlayer := AffordPlayers[GetRandomInt(0,AffordPlayers.Length-1)] , SelectedRP := ResourceManager.PlayersMap[SelectedPlayer]):
                    SelectedRP.Spend(array{NewSpendResource})
                    InstigatorAgentMSG := MasterA2M(Player)
                    AmountMSG := RoundedAmount("",NewAmount,2,"")
                    ActualText1 := MasterS2M(" has stolen ")
                    ActualText2 := MasterS2M(" from you!")
                    StealHUD.SetText(StealMessageCombine(InstigatorAgentMSG,ActualText1,AmountMSG,ActualText2))
                    StealHUD.Show(SelectedPlayer)
            else:
                set ShouldCollect = false
                StealHUD.SetText(MasterS2M("No One Could be Stolen From"))
                StealHUD.Show(Player)
        else:
            if(ShouldCollect = true):
                ResourceChange(Amount := NewAmount , ReIDX := idx , EffectedResource := Re , WhatToEffect := NewRes.WhatToEffect , ShowPopUp := NewRes.ShowPopUp, NewRes.EffectedByBoost , ShouldRebirthEffect , NewRes.OverridePopUpSettings)

    #Checks if the player has enough resources
    Check(Res : []SpendableResource) : logic=
        var SuccessAmount : int = 0
        SuccessGoal := Res.Length
        if(SuccessGoal > 0):
            for(Re : Resources):
                for(SpendableRe : Res):
                    if(SpendableRe.ResourceName = Re.ResourceName):
                        if(SpendableRe.WhatToEffect = ResourceEffectType.BaseAmount):
                            if(Re.ResourceAmount >= SpendableRe.Amount):
                                set SuccessAmount += 1
                        else if(SpendableRe.WhatToEffect = ResourceEffectType.BoostAmount):
                             if(Re.ResourceBoostAmount >= SpendableRe.Amount):
                                set SuccessAmount += 1
                        else if(SpendableRe.WhatToEffect = ResourceEffectType.ChanceAmount):
                            if(Re.ResourceChanceAmount >= SpendableRe.Amount):
                                set SuccessAmount += 1


            for(SpendableRe : Res):
                if(SpendableRe.ResourceName = "Prestige"):
                    if(PrestigeAmount >= SpendableRe.Amount):
                        set SuccessAmount += 1

            if(SuccessAmount = SuccessGoal):
                return true
            else:
                return false
        else:
            return true

    #Removes resources from the player
    Spend(Res : []SpendableResource ): void=  
        for(idx -> Re : Resources):
            for(SpendableRe : Res):
                if(SpendableRe.ResourceName = Re.ResourceName , SpendableRe.RemoveResource?):
                    var NewAmount : float = SpendableRe.Amount
                    if(Multiplier := SpendableRe.SpendDifferentResource?.DifferentResourceAmountMultiplier, SecondAmount := SpendableRe.SpendDifferentResource?.DifferentResourceName):
                        for(SRe : Resources, SRe.ResourceName = SecondAmount):
                            set NewAmount = (SRe.ResourceAmount * Multiplier)
                    ResourceChange(Amount := -NewAmount , ReIDX := idx , EffectedResource := Re , WhatToEffect := SpendableRe.WhatToEffect , SpendableRe.ShowPopUp  , false , false , SpendableRe.OverridePopUpSettings)

        for(SpendableRe : Res):
            if(SpendableRe.ResourceName = "Prestige", SpendableRe.RemoveResource?):
                set PrestigeAmount -= SpendableRe.Amount
                if(SavePrestigePersistence?):
                    ResourceManager.PersistenceManager.RecordPlayerStat(Player, StatType.PrestigeCount, ?Score := -SpendableRe.Amount)
        
        UpdateUI()

    #Saves all of the persistence for the player as their current values
    SaveAllStats(Agent : agent) : void =
        PersistenceManager := ResourceManager.PersistenceManager
        if(ResourcePM := Resource_Persistence_Manager[PersistenceManager]):
            for(idx -> Re : Resources):
                UpdatePersistence(Re)

    #Resets all of the players resources
    ResetResources() : void=    
        var ResetArray : []ResetResource = array{}
        for(Re : Resources){set ResetArray += array{ResetResource{ResourceName := Re.ResourceName}}}
        Collect(ResetArray)

    #Initializes the players for each data indicator
    InitPlayerDataIndicators():void=
        for(DI : DataIndicators):
            DI.SetAgent(Player)

    #Returns the general resource from a name
    GetResource(Name : string) : GeneralResource=
        for(Re : Resources, Re.ResourceName = Name){return Re}
        ReturnResource : GeneralResource = GeneralResource{}


#Persistence --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

            
#Manages persistence for resources
Resource_Persistence_Manager := class<concrete>(Base_Persistence_Manager):

    #Records an update to a resources persistence
    RecordNewResourcePersistence(Agent : agent, ResourceName : string, ResourceAmount : float, BoostAmount : float, ChanceAmount : float , Visibility : logic) : void=
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
        then:
            var PlayerResourceDataList : []resource_data = PlayerStatsTable.ResourceCollection
            var TargetResourceIdx : int = -1
            for(Idx -> ResourceData : PlayerResourceDataList):
                if(ResourceData.ResourceName = ResourceName):
                    set TargetResourceIdx = Idx

            if(TargetResourceIdx >= 0, TargetResource := PlayerResourceDataList[TargetResourceIdx]):
                NewResourceData := resource_data:
                    ResourceName := TargetResource.ResourceName
                    ResourceCount := ResourceAmount
                    ResourceBoost := BoostAmount
                    ResourceChance := ChanceAmount
                    ResourceVisibility := Visibility
                if:
                    NewResourceDataList := PlayerResourceDataList.ReplaceElement[TargetResourceIdx , NewResourceData]
                    set PlayerResourceDataList = NewResourceDataList
            else:
                NewResource := resource_data:
                    ResourceName := ResourceName
                    ResourceCount := ResourceAmount
                    ResourceBoost := BoostAmount
                    ResourceChance := ChanceAmount
                    ResourceVisibility := Visibility

                    
                set PlayerResourceDataList += array{NewResource}
            if:
                set PlayerStatsMap[Player] = player_stats_table:
                    ResourceCollection := PlayerResourceDataList
                    MakePlayerStatsTable<constructor>(PlayerStatsTable)
            then:
                # Print("Recorded Resource Data - {PlayerResourceDataList.Length} - set {ResourceName}")


#Resource Modifiers --------------------------------------------------------------------------------------------------------------------------------------------------------------------------


#Class of resource modifiers that allow for collection/removal of different resources from triggers
TT_AC_ActivateTrigger<localizes>:message = "Trigger device used to activate this resource modifier"
TT_AC_SuccessfulSpendTrigger<localizes>:message = "Trigger device that is triggered when resources defined in 'SpendResources' are successfully spent"
TT_AC_FailureSpendTrigger<localizes>:message = "Trigger device that is triggered when resources defined in 'SpendResources' are not successfully spent"
TT_AC_CollectResources<localizes>:message = "Resources that are collected when this modifier is activated"
TT_AC_SpendResources<localizes>:message = "Resources that are spent when this modifier is activated"
ResourceModifier := class<concrete>():
    var ResourceManager : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_AC_ActivateTrigger} ActivateTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_AC_SuccessfulSpendTrigger} SuccessfulSpendTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_AC_FailureSpendTrigger} FailureSpendTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_AC_CollectResources} CollectResources : []ResourceModifierResource = array{}
    @editable{ToolTip := TT_AC_SpendResources} SpendResources : []SpendableResource = array{}

    #A precursor used to spawn another function
    PreHandleTrigger (NAgent : ?agent) : void=
        if(Agent := NAgent?):
            spawn{ActivateModifier(Agent)}

    #Activates the modifier making various changes to a players resource amount
    ActivateModifier(Agent:agent)<suspends> : void=
        if(PR := ResourceManager.PlayersMap[Agent]):  
            PR.Collect(CollectResources)
            HasAmounts := PR.Check(SpendResources)
            if(HasAmounts?):
                SuccessfulSpendTrigger.Trigger(Agent)
                PR.Spend(SpendResources)
            else:
                FailureSpendTrigger.Trigger(Agent)
         

#Data indicator classes --------------------------------------------------------------------------------------------------------------------------------------------------------------------------


#A 'data indicator' which holds temporary values that communicate between devices
TT_BDI_InitialValue<localizes>:message = "The starting value of the data indicator"
TT_BDI_ConvertToNumber<localizes>:message = "Whether or not the data indicator value should be converted to a number"
BaseDataIndicator:= class(BaseResource):
    var Value : string = ""
    var MAgent : ?agent = false
    @editable{ToolTip := TT_BDI_InitialValue} InitialValue : string = ""
    @editable{ToolTip := TT_BDI_ConvertToNumber} ConvertToNumber : logic = false

    #Returns the current value outright
    GetValue() : string=
        return Value

    #Gets the current value as a float
    GetNumberValue()<transacts> : float=
        if(ConvertToNumber?):
            return ParseStringValue(Value)
        else:
            return 0.0

    #Initializes the agent this data indicator is assigned to
    SetAgent(Agent : agent):void=
        set MAgent = option{Agent}

    #Updates the value of this indicator to a new string value
    SetValue(NewValue : string):void=
        set Value = NewValue
        UpdateEvent.Signal(Value, MAgent)

    #Updates the value of this indicator to a new int value
    SetValue(NewValue : int):void=
        set Value = "{NewValue}"
        UpdateEvent.Signal(Value, MAgent)
    
    #Updates the value of this indicator to a new float value
    SetValue(NewValue : float):void=
        set Value = "{NewValue}"
        UpdateEvent.Signal(Value, MAgent)

#Creates a new data indicator
MakeDataIndicator<constructor>(OldData : BaseDataIndicator)<transacts> := BaseDataIndicator:
    ResourceName := OldData.ResourceName
    Value := OldData.Value
    ConvertToNumber := OldData.ConvertToNumber

#A group of both base data indicators that can be set up and modifiers to change them
TT_DID_BaseDataIndicators<localizes>:message = "List of base data indicators that can be set up and modified"
TT_DID_DataIndicatorModifiers<localizes>:message = "List of modifiers that can be used to change the value of a data indicator"
DataIndicator_Details := class<concrete>():
    @editable{ToolTip := TT_DID_BaseDataIndicators} var BaseDataIndicators : []BaseDataIndicator = array{}
    @editable{ToolTip := TT_DID_DataIndicatorModifiers} DataIndicatorModifiers : []DataIndicatorModifier = array{}

#Sets a data indicators value to a new value
SetDataIndicator(RP : Player_Resource_Data, Name : string, Value : string):void=
    var Found : logic = false
    for:
        DI : RP.DataIndicators
        not Found?
        DI.ResourceName = Name
    do:
        set Found = true
        DI.SetValue(Value)

#Returns the data indicators value
GetDataIndicator(RP : Player_Resource_Data, Name : string)<transacts><decides>:BaseDataIndicator=
    var FoundDataIndicators : []BaseDataIndicator = array{}
    var Found : logic = false
    for:
        DI : RP.DataIndicators
        not Found?
        DI.ResourceName = Name
    do:
        set Found = true
        set FoundDataIndicators += array{DI}
    FoundDataIndicators[0]

#Different options for how a data indicator's modifier should behave
DataIndicatorModifierType := enum:
    Add
    Subtract
    Set

#A modifier used to control data indicators
TT_DIM_Identifier<localizes>:message = "The identifier of the data indicator that this modifier will change"
TT_DIM_Amount<localizes>:message = "The amount that the data indicator will be changed by"
TT_DIM_ConvertToNumber<localizes>:message = "Whether or not the data indicator value should be converted to a number"
TT_DIM_Type<localizes>:message = "The type of modifier that will be used"
TT_DIM_ActivateTrigger<localizes>:message = "A trigger device that will activate the modifier"
DataIndicatorModifier := class<concrete>:
    var ResourceManager : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_DIM_Identifier} Identifier : string = ""
    @editable{ToolTip := TT_DIM_Amount} Amount : string = ""
    @editable{ToolTip := TT_DIM_ConvertToNumber} ConvertToNumber : logic = false
    @editable{ToolTip := TT_DIM_Type} Type : DataIndicatorModifierType = DataIndicatorModifierType.Add
    @editable{ToolTip := TT_DIM_ActivateTrigger} ActivateTrigger : trigger_device = trigger_device{}

    #A precursor used to spawn a new function
    PreHandleTrigger(NAgent : ?agent) : void=
        if(Agent := NAgent?):
            spawn{ActivateModifier(Agent, false)}

    #Activates the modifier, making changes to the data indicator
    ActivateModifier(Agent : agent, SecondTry : logic)<suspends> : void=
        if(RP := ResourceManager.PlayersMap[Agent]):
            if(DI := GetDataIndicator[RP,Identifier]):
                if(Type = DataIndicatorModifierType.Set):
                    if(ConvertToNumber?):
                        FinalValue := ParseStringValue(Amount)
                        DI.SetValue(FinalValue)
                    else:
                        DI.SetValue(Amount)
                else:
                    if(ConvertToNumber?):
                        CurrentValue := DI.GetNumberValue()
                        AmounTValue := ParseStringValue(Amount)
                        if(Type = DataIndicatorModifierType.Add):
                            DI.SetValue(CurrentValue + AmounTValue)
                        else:
                            DI.SetValue(CurrentValue - AmounTValue)
            else:
                if(not SecondTry?):
                    ResourceManager.CreateDataIndicator(Identifier, ConvertToNumber)
                    spawn{ActivateModifier(Agent, true)}


#Resource Classes --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

#Settings that control a resources persistence
TT_PEC_AmountPersistence<localizes>:message = "If enabled, the base amount of the resource will save."
TT_PEC_BoostPersistence<localizes>:message = "If enabled, the boost amount of the resource will save."
TT_PEC_ChancePersistence<localizes>:message = "If enabled, the chance amount of the resource will save."
TT_PEC_UIVisibilityPersistence<localizes>:message = "If enabled, the UI visibility of the resource will save."
PersistenceControl := class<concrete>():
    @editable{ToolTip := TT_PEC_AmountPersistence} AmountPersistence : logic = false
    @editable{ToolTip := TT_PEC_BoostPersistence} BoostPersistence : logic = false
    @editable{ToolTip := TT_PEC_ChancePersistence} ChancePersistence : logic = false
    @editable{ToolTip := TT_PEC_UIVisibilityPersistence} UIVisibilityPersistence : logic = false

#Settings that control how a resource resets
TT_RESC_ShouldAmountReset<localizes>:message = "If enabled, the base amount of the resource will reset."
TT_RESC_ShouldBoostReset<localizes>:message = "If enabled, the boost amount of the resource will reset."
TT_RESC_ShouldChanceReset<localizes>:message = "If enabled, the chance amount of the resource will reset."
TT_RESC_ShouldUIVisibilityReset<localizes>:message = "If enabled, the UI visibility of the resource will reset."
ResetControl := class<concrete>(): 
    @editable{ToolTip := TT_RESC_ShouldAmountReset} ShouldAmountReset : logic = false
    @editable{ToolTip := TT_RESC_ShouldBoostReset} ShouldBoostReset : logic = false
    @editable{ToolTip := TT_RESC_ShouldChanceReset} ShouldChanceReset : logic = false
    @editable{ToolTip := TT_RESC_ShouldUIVisibilityReset} ShouldUIVisibilityReset : logic = false

#Settings that control if a resource is effected by rebirths
TT_REBC_IsAmountEffectedByRebirths<localizes>:message = "If enabled, the base amount of the resource will be effected by the players rebirth amount/boost when collected."
TT_REBC_IsBoostEffectedByRebirths<localizes>:message = "If enabled, the boost amount of the resource will be effected by the players rebirth amount/boost when collected."
TT_REBC_IsChanceEffectedByRebirths<localizes>:message = "If enabled, the chance amount of the resource will be effected by the players rebirth amount/boost when collected."
RebirthControl := class<concrete>(): 
    @editable{ToolTip := TT_REBC_IsAmountEffectedByRebirths} IsAmountEffectedByRebirths : logic = false
    @editable{ToolTip := TT_REBC_IsBoostEffectedByRebirths} IsBoostEffectedByRebirths : logic = false
    @editable{ToolTip := TT_REBC_IsChanceEffectedByRebirths} IsChanceEffectedByRebirths : logic = false

#Base resource class that all resources are inherited from
TT_BR_ResourceName<localizes>:message = "Unique Identifier Used to determinate between different resources. Note: Caps Sensitive"
BaseResource := class<concrete>(custom_subscribable(tuple(string, ?agent))):    
    @editable{ToolTip := TT_BR_ResourceName} ResourceName : string = ""

#Resource that can be created and used for all other resources
TT_GR_UISettings<localizes>:message = "Settings that control how this resource displays on the player's UI."
TT_GR_PersistenceControls<localizes>:message = "Settings that control how this resource saves."
TT_GR_ResetControls<localizes>:message = "Settings that control how this resource resets."
TT_GR_RebirthControls<localizes>:message = "Settings that control how this resource is effected by rebirth amount/boost"
TT_GR_BaseCollectionChance<localizes>:message = "The base collection chance for the resource, this is used to randomize if a resource is collected. Setting this to 1.0 will result in the resource being collected every time."
GeneralResource := class<concrete>(BaseResource):
    @editable{ToolTip := TT_GR_UISettings} UISettings : ?BaseUISettings = false
    @editable{ToolTip := TT_GR_PersistenceControls} PersistenceControls : PersistenceControl = PersistenceControl{}
    @editable{ToolTip := TT_GR_ResetControls} ResetControls : ResetControl = ResetControl{}
    @editable{ToolTip := TT_GR_RebirthControls} RebirthControls : RebirthControl = RebirthControl{}
    @editable{ToolTip := TT_GR_BaseCollectionChance} BaseCollectionChance : type {_X:float where 0.0 <= _X, _X <= 1.0} = 1.0
    var ResourceAmount : float = 0.0
    var ResourceBoostAmount : float = 1.0
    var ResourceChanceAmount : float = 0.0
    var ResourceVisibility : logic = false
    var AmountText : ?text_block = false
    var AmountImage : ?texture_block = false
    var BoostText : ?text_block = false
    var BoostImage : ?texture_block = false
   

#Resource the can be gained, only for resource modifiers and includes more settings
TT_RMR_Value<localizes>:message = "The amount of resource the player gains. To add automatic number labeling add an '_(suffix)'. Example: 10.5_M  or 10_B"
TT_RMR_CollectDifferentResource<localizes>:message = "If enabled, this will ovveride the value and instead collect the base amount of the resource selected here."
TT_RMR_OverridePopUpSettingst<localizes>:message = "If enabled, new pop up settings can be applied to the collection of this resource."
TT_RMR_StealFromRandomPlayer<localizes>:message = "If enabled, collecting this resource will attempt to steal it from a random player in the lobby. Must select a hud message device to show to the player who is stolen from.\nWill fail if no players meet the criteria."
TT_RMR_RandomAmountRange<localizes>:message = "Overrides the value by instead selecting a random amount from the selected values."
TT_RMR_OverrideCollectionChance<localizes>:message = "Overrides the base collection chance of the resource."
TT_RMR_OverrideRebirthEffect<localizes>:message = "Overrides whether or not this resource will be effected by the rebirth amount."
TT_RMR_EffectedByBoost<localizes>:message = "Whether or not the collection of this resource will be effected by this resource's boost amount."
TT_RMR_ShowPopUp<localizes>:message = "Whether or not collecting this resource will display a pop up to the player."
TT_RMR_WhatToEffect<localizes>:message = "What in this resource should be effected."
ResourceModifierResource := class<concrete>(BaseResource):    
    @editable{ToolTip := TT_RMR_Value}  Value : string = ""
    @editable{ToolTip := TT_RMR_CollectDifferentResource} CollectDifferentResource : ?DifferentResourceData = false
    @editable{ToolTip := TT_RMR_OverridePopUpSettingst} OverridePopUpSettings : ?PopUpAnimationSetting = false
    @editable{ToolTip := TT_RMR_StealFromRandomPlayer} StealFromRandomPlayer : ?hud_message_device = false
    @editable{ToolTip := TT_RMR_RandomAmountRange} RandomAmountRange : ?RandomAmountRangeSetting = false
    @editable{ToolTip := TT_RMR_OverrideCollectionChance} OverrideCollectionChance : ?float = false
    @editable{ToolTip := TT_RMR_OverrideRebirthEffect} OverrideRebirthEffect : ?logic = false
    @editable{ToolTip := TT_RMR_EffectedByBoost} EffectedByBoost : logic = true
    @editable{ToolTip := TT_RMR_ShowPopUp} ShowPopUp : logic = false
    @editable{ToolTip := TT_RMR_WhatToEffect} WhatToEffect : ResourceEffectType = ResourceEffectType.BaseAmount
    var Amount : float = 0.0

    block:
        if(Value <> ""):
            set Amount = ParseStringValue(Value)

#Resource the can be gained
TT_GR_Resource_Amount<localizes>:message = "The amount of resource the player gains. To add automatic number labeling add an '_(suffix)'. Example: 10.5_M  or 10_B"
TT_GR_EffectedByBoost<localizes>:message = "Whether or not the collection of this resource is effected by its boost amount"
TT_GR_ShowPopUp<localizes>:message = "Whether or not the collection of this resource will make a pop up appear on the players screen"
TT_GR_CollectDifferentResource<localizes>:message = "If enabled, this will ovveride the value and instead collect the base amount of the resource selected here."
TT_GR_OverrideRebirthEffect<localizes>:message = "If Enabled, overrides the resources default 'EffectedByRebirth' state and can be either disabled or enabled"
TT_GR_OverridePopUpSettings<localizes>:message = "If Enabled, overrides the default 'BasePopUpSettings' and allows for the creation of custom pop up settings for this collection"
TT_GR_OverrideCollectionChance<localizes>:message = "If Set, overrides the default 'BaseCollectionChance' and uses custom odds for this collection"
TT_GR_WhatToEffect<localizes>:message = "What in this resource should be effected."
GainableResource := class<concrete>(BaseResource):    
    @editable{ToolTip := TT_GR_Resource_Amount} var Value : string = ""
    @editable{ToolTip := TT_GR_EffectedByBoost} EffectedByBoost : logic = true
    @editable{ToolTip := TT_GR_ShowPopUp} ShowPopUp : logic = false
    @editable{ToolTip := TT_GR_CollectDifferentResource} CollectDifferentResource : ?DifferentResourceData = false
    @editable{ToolTip := TT_GR_OverrideRebirthEffect} OverrideRebirthEffect : ?logic = false
    @editable{ToolTip := TT_GR_OverridePopUpSettings} OverridePopUpSettings : ?PopUpAnimationSetting = false
    @editable{ToolTip := TT_GR_OverrideCollectionChance} OverrideCollectionChance : ?float = false
    @editable{ToolTip := TT_GR_WhatToEffect} WhatToEffect : ResourceEffectType = ResourceEffectType.BaseAmount
    var Amount : float = 0.0
    CriticalAmount : float = 1.0
    block:
        if(Value <> ""):
            set Amount = ParseStringValue(Value)

#Resource the can be spent
TT_SR_SpendDifferentResource<localizes>:message = "If enabled, this will ovveride the value and instead spend the base amount of the resource selected here."
TT_SR_Resource_RemoveResource<localizes>:message = "Whether or not the resource is removed (if false, this will just check if the player has this amount of resource)"
TT_SR_Resource_Amount<localizes>:message = "The amount of resource required"
TT_SR_WhatToEffect<localizes>:message = "What in this resource should be effected."
SpendableResource := class<concrete>(BaseResource):    
    @editable{ToolTip := TT_SR_SpendDifferentResource} SpendDifferentResource : ?DifferentResourceData = false
    @editable{ToolTip := TT_SR_Resource_RemoveResource} RemoveResource : logic = true
    @editable{ToolTip := TT_SR_Resource_Amount} var Value : string = ""
    @editable{ToolTip := TT_SR_WhatToEffect} WhatToEffect : ResourceEffectType = ResourceEffectType.BaseAmount
    @editable{ToolTip := TT_GR_ShowPopUp} ShowPopUp : logic = false
    @editable{ToolTip := TT_GR_OverridePopUpSettings} OverridePopUpSettings : ?PopUpAnimationSetting = false
    var Amount : float = 0.0
    block:
        if(Value <> ""):
            set Amount = ParseStringValue(Value)

#Resource that is reset
ResetResource := class<concrete>(BaseResource):    

#Options that control whenever a resource collects a different resource
TT_DRD_DifferentResourceName<localizes>:message = "The name of the resource that it\'s amount will be collected/spent"
TT_DRD_DifferentResourceAmountMultiplier<localizes>:message = "The multiplier that will be applied to the amount of the resource defined in 'DifferentResourceName'"
DifferentResourceData := class<concrete>():
    @editable{ToolTip := TT_DRD_DifferentResourceName} DifferentResourceName : string = ""
    @editable{ToolTip := TT_DRD_DifferentResourceAmountMultiplier} DifferentResourceAmountMultiplier : float = 1.0

#Settings that control how a resource's UI is displayed
TT_BUS_DisplayAmountOnUI<localizes>:message = "If enabled, will display the resource's base amount on the UI."
TT_BUS_DisplayBoostOnUI<localizes>:message = "If enabled, will display the resource's boost amount on the UI."
TT_BUS_CritPopUpImage<localizes>:message = "The image used in pop ups to display whenever this resource is collected, with a crit."
TT_BUS_PopUpImage<localizes>:message = "The image used in pop ups to display whenever this resource is collected."
TT_BUS_ShowResourceUITrigger<localizes>:message = "A trigger device that when triggered by a player, will show this resource's UI."
TT_BUS_HideResourceUITrigger<localizes>:message = "A trigger device that when triggered by a player, will hide this resource's UI."
TT_BUS_StartUIVisible<localizes>:message = "If enabled, this resource's UIs will be visible at the start of the game."
TT_BUS_TotalHUDDevice<localizes>:message = "HUD Message Device that displays the current total amount of this resource."
BaseUISettings := class<concrete>():
    @editable{ToolTip := TT_BUS_DisplayAmountOnUI} DisplayAmountOnUI : ?DisplayAmountOnUISetting = false
    @editable{ToolTip := TT_BUS_DisplayBoostOnUI} DisplayBoostOnUI : ?DisplayBoostOnUISetting = false
    @editable{ToolTip := TT_BUS_CritPopUpImage} CritPopUpImage : ?texture = false
    @editable{ToolTip := TT_BUS_PopUpImage} PopUpImage : ?texture = false
    @editable{ToolTip := TT_BUS_ShowResourceUITrigger} ShowResourceUITrigger : ?trigger_device = false
    @editable{ToolTip := TT_BUS_HideResourceUITrigger} HideResourceUITrigger : ?trigger_device = false
    @editable{ToolTip := TT_BUS_StartUIVisible} StartUIVisible : logic = true
    @editable{ToolTip := TT_BUS_TotalHUDDevice} TotalHUDDevice : ?hud_message_device = false

#Settings that control the resource amount on the players UI
TT_DAS_Image<localizes>:message = "An image that can be added to this resources UI."
TT_DAS_Text<localizes>:message = "The text that will display the amount of this resource."
TT_DAS_RoundTextDecimalPlace<localizes>:message = "The amount of decimal places the Text will be cut off at."
DisplayAmountOnUISetting := class<concrete>():
    @editable{ToolTip := TT_DAS_Image} Image : ?CanvasImageWidget = false
    @editable{ToolTip := TT_DAS_Text} Text : ?CanvasTextWidget = false
    @editable{ToolTip := TT_DAS_RoundTextDecimalPlace} RoundTextDecimalPlace : int = 0

#Settings that control the resource boost on the players UI
TT_DBS_Image<localizes>:message = "An image that can be added to this resources boost UI."
TT_DBS_Text<localizes>:message = "The text that will display the amount of this resource's boost."
DisplayBoostOnUISetting := class<concrete>():
    @editable{ToolTip := TT_DBS_Image} Image : ?CanvasImageWidget = false
    @editable{ToolTip := TT_DBS_Text} Text : ?CanvasTextWidget = false

#Settings that control a range the a collected resources value can be
TT_RAR_Minimum<localizes>:message = "The minimum amount that can be selected."
TT_RAR_Maximum<localizes>:message = "The maximum amount that can be selected."
TT_RAR_SelectInteger<localizes>:message = "If enabled, this amount will only collect integers rather than floats. Example: 5.0 rather than 5.267"
RandomAmountRangeSetting := class<concrete>():
    @editable{ToolTip := TT_RAR_Minimum} Minimum : float = 0.0
    @editable{ToolTip := TT_RAR_Maximum} Maximum : float = 0.0
    @editable{ToolTip := TT_RAR_SelectInteger} SelectInteger : logic = false

#Different options for effecting resources collection
ResourceEffectType := enum:
    BaseAmount
    BoostAmount
    ChanceAmount

#Converts a resource to data used in a pop up
(InResource : GeneralResource).ToPopUpData(CriticalMultiplier : float) : PopUpData=
    var MaybeSuffixData : ?PopUpSuffixData= false
    if(CriticalMultiplier > 1.0):
        NewSuffixData : PopUpSuffixData = PopUpSuffixData:
            SuffixValue := CriticalMultiplier
            SuffixStrength := SuffixTextStrength.Low
            SuffixStrengthColor := SuffixColor{}
            SuffixImage := if(RUI := InResource.UISettings? , NewImage := RUI.CritPopUpImage?){NewImage}else{MasterAssets.Placeholder}

        set MaybeSuffixData = option{NewSuffixData}
    PopUpData:
        PopUpName := InResource.ResourceName
        PopUpValue := InResource.ResourceAmount
        PopUpImage := if(RUI := InResource.UISettings? , NewImage := RUI.PopUpImage?){NewImage}else{MasterAssets.Placeholder}
        SuffixData := MaybeSuffixData

#Converts an array of gainable resources to spendable resources
(InResources : []GainableResource).ToSpendable() : []SpendableResource=
    var RemoveResources : []SpendableResource = array{}
    for(Re : InResources):
        set RemoveResources += array{SpendableResource{
            ResourceName := Re.ResourceName
            SpendDifferentResource := Re.CollectDifferentResource
            RemoveResource := true
            Amount := Re.Amount
            Value := Re.Value
            WhatToEffect := Re.WhatToEffect
        }}      
    return RemoveResources                          