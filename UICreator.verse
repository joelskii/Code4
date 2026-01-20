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

<# Version 1.3 #>

using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Fortnite.com/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors/NamedColors }
using { /Verse.org/Concurrency }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }

#THIS DEVICE IS USED TO DYNAMICALLY CREATE CUSTOM COMPLEX UI


TT_EffectSwitchingBasedOnInputr<localizes>:message = "If you would like to prevent M&K player\'s cursors from being reset upon page switches, set this to a value and have players activate the trigger that corresponds to their input type."
TT_UIC_ResetSavesTrigger<localizes>:message= "A trigger device that can be used to reset saved inserts and pages for a player. Triggering this trigger will reset saved pages and inserts for ALL collections."
UICreator := class(creative_device):
    var PlayersMap : [player]Player_UIs = map{}

    @editable
    ResourceManager : Resource_Manager = Resource_Manager{}

    @editable UICollections : []UICollection = array{}
    @editable AllInserts : InsertTypes = InsertTypes{}

    @editable{ToolTip := TT_EffectSwitchingBasedOnInputr} EffectSwitchingBasedOnInput : ?EffectSwitchingSettings = false

    @editable{ToolTip := TT_UIC_ResetSavesTrigger} ResetSaves : trigger_device = trigger_device{}

    #Initializes all players and UI at the start of the game
    OnBegin<override>()<suspends>:void=
        for(Player : GetPlayspace().GetPlayers()){InitiatePlayer(Player)}
        GetPlayspace().PlayerAddedEvent().Subscribe(InitiatePlayer)
        GetPlayspace().PlayerRemovedEvent().Subscribe(RemoveFromUIMap)
        for(Idx -> C : UICollections):
            set C.MainUICreator = Self
            set C.RM = ResourceManager
            set C.AllInserts = AllInserts
            set C.Idx = Idx
            C.Initialize()
            C.OpenTrigger.TriggeredEvent.Subscribe(C.Open)
            C.CloseTrigger.TriggeredEvent.Subscribe(C.Close)

        if(EffectSwitching := EffectSwitchingBasedOnInput?):

            EffectSwitching.MouseAndKeyTrigger.TriggeredEvent.Subscribe(ChangeToMK)

            EffectSwitching.ControllerTrigger.TriggeredEvent.Subscribe(ChangeToC)
            
        ResetSaves.TriggeredEvent.Subscribe(ResetUISaves)

    ResetUISaves(MAgent : ?agent):void=
        if:
            Agent := MAgent?
            Player := player[Agent]
            PUI := PlayersMap[Player]
        then:
            set PUI.CollectionSavedInfo = array{}

    #Initializes the player into the playermap
    InitiatePlayer(Agent:agent): void=
        if(Player := player[Agent], FC := Agent.GetFortCharacter[]):    
            if(PlayerExists := PlayersMap[Player]):     
            else:
                FC.EliminatedEvent().Subscribe(OnPlayerEliminated)
                if(set PlayersMap[Player] = Player_UIs{       
                    Player := Player
                    InputSetting := false
                    }){}

    
    ChangeToMK(MAgent : ?agent) : void=

        if(Agent := MAgent?):

            if(PUI := PlayersMap[Agent]):

                set PUI.InputSetting = option{"MK"}

    ChangeToC(MAgent : ?agent) : void=

        if(Agent := MAgent?):

            if(PUI := PlayersMap[Agent]):

                set PUI.InputSetting = option{"C"}

    OnPlayerEliminated(ER : elimination_result):void=
        EliminatedFC := ER.EliminatedCharacter
        if(Agent := EliminatedFC.GetAgent[], Player := player[Agent]):
            if(PUI := PlayersMap[Player]):
                for(Index -> AC : PUI.ActiveCollections):
                    if(AC.Collection.TakeInputControl?):
                        AC.Collection.Close(option{Agent})


    #Removes a player from the map
    RemoveFromUIMap(Agent:agent) : void=
        if(Player := player[Agent],Exists := PlayersMap[Player]):
            if(NewMap := PlayersMap.WithRemovedKey(Player)?):
                set PlayersMap = NewMap

                
#Main Class for full UI collections
TT_Collection_OpenTrigger<localizes>:message = "A trigger device that opens the UI collection"
TT_Collection_CloseTrigger<localizes>:message = "A trigger device that closes the UI collection"
TT_Collection_UIPages<localizes>:message = "A list of pages that are in this collection"
TT_Collection_FirstPage<localizes>:message = "The identifier of the first page in this collection"
TT_Collection_TakeInputControl<localizes>:message = "Whether or not this collection takes input control from the player"
UICollection := class<concrete>():

    #The Index/ID of this collection assigned automatically at the start of the game
    var Idx : int = 0

    var MainUICreator : UICreator = UICreator{}
    var AllInserts : InsertTypes = InsertTypes{}
    var RM : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_Collection_OpenTrigger} OpenTrigger : trigger_device = trigger_device{}

    @editable{ToolTip := TT_Collection_CloseTrigger} CloseTrigger : trigger_device = trigger_device{}

    @editable{ToolTip := TT_Collection_UIPages} UIPages : []UIPage = array{}

    @editable{ToolTip := TT_Collection_FirstPage} FirstPage : string = ""

    @editable{ToolTip := TT_Collection_TakeInputControl} TakeInputControl : logic = true

    @editable CloseAfterDuration : ?float = false

    ManipulatorsUpdatedEvent : event(player) = event(player){}

    CollectionClosedEvent : event(player) = event(player){}
    
    #Initializes all pages in collections
    Initialize() : void=
        for(P : UIPages):
            set P.MainUICollection = Self
            set P.AllInserts = AllInserts
            set P.RM = RM

    Open(MAgent : ?agent) : void=
        spawn{DelayedOpen(MAgent)}


    ListenToManipulatorChanges(Agent : agent)<suspends>:void=
        race:
            block:
                loop:
                    ClosedAgent := CollectionClosedEvent.Await()
                    if(ClosedAgent = Agent):
                        break

            block:
                loop:
                    ManipulatorAgent := ManipulatorsUpdatedEvent.Await()
                    if:
                        ManipulatorAgent = Agent
                        Player := player[ManipulatorAgent]
                        PUI := MainUICreator.PlayersMap[Player]
                    then:
                        for:
                            Index -> AC : PUI.ActiveCollections
                            AC.Collection.Idx = Idx
                        do:
                            RefreshUI(Player,PUI,AC)

    #Opens the collection
    DelayedOpen(MAgent : ?agent)<suspends>: void=
        Sleep(0.0)
        if(Agent := MAgent? , Player := player[Agent] , PlayerUI := GetPlayerUI[Player] , PUI := MainUICreator.PlayersMap[Agent]):
            
            #Closes the collection if it is already open
            for(ActiveCollection : PUI.ActiveCollections):
                if(ActiveCollection.Collection.Idx = Idx):
                    Close(option{Agent})

            var NewCollectionUI : canvas = canvas{}
            
            #Creates a new collection reference
            NewCollectionData := PlayerCollectionInfo{
                Collection := Self,
                CollectionCanvas := NewCollectionUI
            }
            set PUI.ActiveCollections += array{NewCollectionData}

            for(ActiveCollection : PUI.ActiveCollections):
                if(ActiveCollection.Collection.Idx = Idx):
                    AddFirstPage(ActiveCollection.CollectionCanvas , Agent)
                    if(TakeInputControl?):
                        PlayerUI.AddWidget(ActiveCollection.CollectionCanvas , player_ui_slot{InputMode := ui_input_mode.All})
                    else:
                        PlayerUI.AddWidget(ActiveCollection.CollectionCanvas)
                    if(Delay := CloseAfterDuration?):
                        spawn{HandleDurationClose(ActiveCollection.CollectionCanvas,Delay,Agent)}

            spawn{ListenToManipulatorChanges(Agent)}

    #Closes the collection
    Close(MAgent : ?agent):void=
        if(Agent := MAgent?):
            spawn{AsyncClose(Agent)}


    AsyncClose(Agent : agent)<suspends>:void=
        if(Player := player[Agent] , PlayerUI := GetPlayerUI[Player] , PUI := MainUICreator.PlayersMap[Agent]):
            for(Index -> ActiveCollection : PUI.ActiveCollections):
                if(ActiveCollection.Collection.Idx = Idx):

                    PlayMainPageAnimation(Agent, ActiveCollection, false)


                    ActiveCollection.CollectionCanvas.SetVisibility(widget_visibility.Hidden)
                    PlayerUI.RemoveWidget(ActiveCollection.CollectionCanvas)

                    for(Sub : ActiveCollection.CollectionsSubscriptions):
                        Sub.Cancel()

                    for(Sub : ActiveCollection.CustomCollectionSubs):
                        Sub.Cancel()

                    if:
                        UpdatedList := PUI.ActiveCollections.RemoveElement[Index]
                        set PUI.ActiveCollections = UpdatedList

                CollectionClosedEvent.Signal(Player)

            

    #Handles closing the UI after a specified duration (if enabled)
    HandleDurationClose(Canvas : canvas,Delay : float, Agent:agent)<suspends> : void=
        Sleep(Delay)
        Close(option{Agent})

    #Adds the first page as the current page to the collection
    AddFirstPage(CollectionUI : canvas, Agent : agent) : void=
        if:
            PUI := MainUICreator.PlayersMap[Agent]
        then:
            var SavedInserts : []AddInster = array{}
            var SavedPage : ?string = false
            for:
                SC : PUI.CollectionSavedInfo
                SC.CollectionIdx = Idx
            do:
                set SavedPage = option{SC.SavedPage}
                


            var TargetPage : string = if(SP := SavedPage?, SP <> "", SP.Length > 0){SP} else {FirstPage}
            for:
                P : UIPages
                P.Identifier = TargetPage
            do:
                for:
                    SC : PUI.CollectionSavedInfo
                    SC.CollectionIdx = Idx
                do:
                    if(SI := SC.SavedInserts[TargetPage]):
                        set SavedInserts = SI
                    
                P.AddUI(CollectionUI , Agent, ?SavedInserts := SavedInserts)

    
    #Handles UI Refresh for controller players

    HandleUIRefresh(Player : player , CollectionUI : canvas) : void=

        if(PlayerUI := GetPlayerUI[Player], PUI := MainUICreator.PlayersMap[Player]):

            if(HasInputControls := PUI.InputSetting?):

                if(HasInputControls = "C"):

                    PlayerUI.RemoveWidget(CollectionUI)

                    PlayerUI.AddWidget(CollectionUI , player_ui_slot{InputMode := ui_input_mode.All})

            else:

                PlayerUI.RemoveWidget(CollectionUI)

                PlayerUI.AddWidget(CollectionUI , player_ui_slot{InputMode := ui_input_mode.All})



    RefreshUI(Player : player,PUI : Player_UIs, ActiveCollection : PlayerCollectionInfo):void=
        #Gets the current widget and insert trees
        CurrentWidgetTree := ActiveCollection.CurrentPageInfo.WidgetTree
        CurrentAddedInserts := ActiveCollection.CurrentPageInfo.InsertTree

        #Builds the refreshed widget tree
        RefreshedWidgetTree := ActiveCollection.CurrentPageInfo.Page.BuildWidgetTree(Player)

        #Rebuilds the widget tree
        PUI.RebuildWidgetTree(CurrentWidgetTree, RefreshedWidgetTree)
    
        #Updates the insert manipulators
        PUI.UpdateInsertManipulators(RM, ActiveCollection)

        #Rebuilds the insert tree
        PUI.RebuildInsertTree(RM, ActiveCollection.CurrentPageInfo)



    #Function that is used to track and handle when UI buttons are pressed after they have been created
    ButtonWait(ClickButton : text_button_base, BW : CreatorButtonWidget , PrevPage : UIPage)<suspends> : void=
        var ShouldDisposeOnEnd : logic = false
        #Waits for the button to be clicked
        Message := ClickButton.OnClick().Await()
        Player := Message.Player


        if(Audio := BW.AudioPlayer?):
            Audio.Play(Player)

        #Triggers activate trigger if enabled
        if(AT := BW.ActivateTrigger?){AT.Trigger(Player)}

        

        #Updates the page manipulators if enabled
        if(BW.UpdatePageManipulators?):
            if(PUI := MainUICreator.PlayersMap[Player]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                do:
                    RefreshUI(Player,PUI,ActiveCollection)




        #Switches pages if enabled
        if(PS := BW.PageSwitch?):
            if(PUI := MainUICreator.PlayersMap[Player]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx #Gets the current active collection
                do:
                    CurrentPage := ActiveCollection.CurrentPageInfo
                    CollectionCanvas := ActiveCollection.CollectionCanvas

                    CurrentPageAnimations := ActiveCollection.CurrentPageInfo.Page.PageExitAnimation
                    CurrentPageCanvas := ActiveCollection.CurrentPageInfo.PageCanvas
                    CurrentPagePosition := ActiveCollection.CurrentPageInfo.Page.PagePosition
                    
                    if(PS.PrePlayPageAnimation?):

                        if(PrevPage.Identifier <> PS.PageIdentifier){set ActiveCollection.PreviousPage = PrevPage.Identifier} #Sets the previous page to the current page
                        var SavedInserts : []AddInster = array{}
                        for:
                            SC : PUI.CollectionSavedInfo
                            SC.CollectionIdx = Idx 
                        do:
                            if(SI := SC.SavedInserts[PS.PageIdentifier]):
                               
                               set SavedInserts = SI

                        for(P : UIPages):
                            if(P.Identifier = PS.PageIdentifier){P.AddUI(CollectionCanvas , Player, ?SavedInserts := SavedInserts)}

                        if(PA := CurrentPageAnimations?):
                            PA.HandleAnimation(ActiveCollection.Collection , CurrentPageCanvas ,CalculatePositionAfterAnimation(CurrentPagePosition, ActiveCollection.CurrentPageInfo.Page.PageAnimation) , CurrentPageCanvas, ActiveCollection.CollectionCanvas, Player)
                            var WaitDuration : float = 0.0
                            for:
                                KF : PA.KeyFrames
                            do:
                                set WaitDuration += KF.Time
                            Sleep(WaitDuration)
                        else:
                        
                        
                        CurrentPage.PageCanvas.SetVisibility(widget_visibility.Hidden)
                        CollectionCanvas.RemoveWidget(CurrentPage.PageCanvas)
                        HandleUIRefresh(Player , ActiveCollection.CollectionCanvas)
                            
            
                    else:
                        PlayMainPageAnimation(Player,ActiveCollection, true)
                        CurrentPage.PageCanvas.SetVisibility(widget_visibility.Hidden)
                        CollectionCanvas.RemoveWidget(CurrentPage.PageCanvas)

                        if(PrevPage.Identifier <> PS.PageIdentifier){set ActiveCollection.PreviousPage = PrevPage.Identifier} #Sets the previous page to the current page
                        var SavedInserts : []AddInster = array{}
                        for:
                            SC : PUI.CollectionSavedInfo
                            SC.CollectionIdx = Idx 
                        do:
                            if(SI := SC.SavedInserts[PS.PageIdentifier]):
                               
                               set SavedInserts = SI

                        for(P : UIPages):
                            if(P.Identifier = PS.PageIdentifier){P.AddUI(CollectionCanvas , Player, ?SavedInserts := SavedInserts)}
                        HandleUIRefresh(Player , ActiveCollection.CollectionCanvas)



                    set ShouldDisposeOnEnd = true 
                        
        #Goes to previous page if enabled
        if(BackPage := BW.GoToPreviousPage?):
            if(PUI := MainUICreator.PlayersMap[Player]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                do:
                    if(ActiveCollection.PreviousPage <> "", ActiveCollection.PreviousPage.Length > 0):
                        CurrentPage := ActiveCollection.CurrentPageInfo
                        CollectionCanvas := ActiveCollection.CollectionCanvas
                        CurrentPage.PageCanvas.SetVisibility(widget_visibility.Hidden)
                        CollectionCanvas.RemoveWidget(CurrentPage.PageCanvas)
                        for(P : UIPages):
                            if(P.Identifier = ActiveCollection.PreviousPage){P.AddUI(CollectionCanvas , Player)}
                        set ActiveCollection.PreviousPage = PrevPage.Identifier

                        set ShouldDisposeOnEnd = true

                        HandleUIRefresh(Player , ActiveCollection.CollectionCanvas)
                    else:
                        ActiveCollection.Collection.AsyncClose(Player) #Closes the collection
                        set ShouldDisposeOnEnd = true


        #Closes UI if enableds
        if(UC := BW.UIClose?):
            if(PlayerUI := GetPlayerUI[Player] , PUI := MainUICreator.PlayersMap[Player]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                do:
                    ActiveCollection.Collection.AsyncClose(Player) #Closes the collection
                    set ShouldDisposeOnEnd = true

        
        #Removes an insert if enabled
        for(RIN : BW.RemoveInsert):
            if(PUI := MainUICreator.PlayersMap[Player]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                    Index -> AIN :  ActiveCollection.CurrentPageInfo.InsertTree #Gets the index and insert info of the insert to remove
                do:
                    if:
                        RIN = AIN.InsertIdentifier #Checks if the identifier matches
                    then:
                        if:
                            MIA := AIN.MainInsertAdded?
                            ExitAnim := MIA.ExitAnimation?
                        then:
                            spawn{ExitAnim.HandleAnimation(ActiveCollection.Collection , ActiveCollection.CurrentPageInfo.PageCanvas , MIA.WidgetPosition , AIN.InsertWidget, AIN.MainCanvas , Player)}
                            spawn{DelayedWidgetRemove(AIN.MainCanvas, AIN.InsertWidget, GetAnimDuration(ExitAnim))}
                        else:
                            AIN.InsertWidget.SetVisibility(widget_visibility.Collapsed)
                            AIN.MainCanvas.RemoveWidget(AIN.InsertWidget) #Removes the widget from the canvas
                        if:
                            UpdatedInsertsList := ActiveCollection.CurrentPageInfo.InsertTree.RemoveElement[Index] #Removes the reference to the insert info from the current page
                            set ActiveCollection.CurrentPageInfo.InsertTree = UpdatedInsertsList


                    

                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                    CS : PUI.CollectionSavedInfo
                    CS.CollectionIdx = Idx
                    SavedInserts := CS.SavedInserts[ActiveCollection.CurrentPageInfo.Page.Identifier]
                do:
                    var FinalList : []AddInster = array{}
                    for:
                        Sidx -> SI : SavedInserts
                    do:
                        if(SI.Identifier <> RIN):
                            set FinalList += array{SI}

                    if:
                        set CS.SavedInserts[ActiveCollection.CurrentPageInfo.Page.Identifier] = FinalList
                                    


                    

        #Adds an insert if enabled
        for(AIN : BW.AddInsert):
            ManipIdentifier := GetInsertManipIdentifier(RM, Player, AIN.InsertManipulator)
            FinalInsertIdentifier := if(ManipIdentifier <> "", ManipIdentifier.Length > 0){ManipIdentifier} else {AIN.Identifier}
            if(PUI := MainUICreator.PlayersMap[Player]):
                #Gets the current collection
                var SavedInsertsList : []AddInster = array{}
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = Idx
                do:
                    #Gets the current page and canvas
                    CurrentPage := ActiveCollection.CurrentPageInfo.Page
                    CurrentPageCanvas := ActiveCollection.CurrentPageInfo.PageCanvas
                    CurrentPageInserts := ActiveCollection.CurrentPageInfo.InsertTree
                    AllPageInserts := CurrentPage.AllInserts

                    #Adds Inserts
                    for(AllIn : AllInserts.CustomInserts):
                        if(AllIn.Identifier = FinalInsertIdentifier):
                            var AlreadyAdded : logic = false
                            if(AIN.OneTimeInsert?):
                                for:
                                    AIdx -> AI : CurrentPageInserts
                                do:
                                    if(FinalInsertIdentifier = AI.InsertIdentifier):
                                        set AlreadyAdded = true

                            if(not AlreadyAdded?):
                                InsertData := AllIn.GetInsert(ActiveCollection.Collection , CurrentPageCanvas ,Player,CurrentPage, RM)
                                if(AddDelay := AIN.AddDelay?):
                                    InsertData(0).SetVisibility(widget_visibility.Collapsed)
                                    spawn{StartAddDelay(Player,AddDelay,InsertData(0))}
                                CurrentPageCanvas.AddWidget(AIN.InsertPosition.MakeCanvasSlot(InsertData(0),false))
                                if(AnimationSettings := AIN.InsertAnimation?){spawn{AnimationSettings.HandleAnimation(Self , CurrentPageCanvas ,AIN.InsertPosition , InsertData(0), CurrentPageCanvas , Player, ?StartDelay := option{AIN.AddDelay?})}}

                                InsertInfo := AddedInsertInfo{
                                    MainCanvas := CurrentPageCanvas,
                                    InsertIdentifier := FinalInsertIdentifier,
                                    MainInsertAdded := option{AddedWidgetInfo{Widget := InsertData(0), WidgetPosition := CalculatePositionAfterAnimation(AIN.InsertPosition, AIN.InsertAnimation), ExitAnimation := AIN.InsertHideAnimation}},
                                    InsertWidget := InsertData(0),
                                    InsertManip := AIN.InsertManipulator,
                                    ControlWidgets := InsertData(1)
                                }

                                #Adds the reference to the insert info to the current page
                                set ActiveCollection.CurrentPageInfo.InsertTree += array{InsertInfo}
                                
                                if(AIN.ShouldSave?):
                                    set SavedInsertsList += array{
                                        AddInster{
                                            Identifier := FinalInsertIdentifier,
                                            InsertPosition := AIN.InsertPosition,
                                            InsertAnimation := AIN.InsertAnimation,
                                            InsertHideAnimation := AIN.InsertHideAnimation,
                                            InsertHide := AIN.InsertHide,
                                            InsertManipulator := AIN.InsertManipulator
                                        }
                                    }
                                

                                if(HD := AIN.InsertHide?):
                                    if(HD.HideAfterDuration > 0.0):
                                        spawn{HD.HideInsert(CurrentPageCanvas , InsertData(0))}

                    #Adds timer inserts
                    for(TimerIn : AllInserts.TimerInserts):
                        if(TimerIn.Identifier = FinalInsertIdentifier):
                            NewWidget := TimerIn.GetInsert(Player,CurrentPage)
                            CurrentPageCanvas.AddWidget(AIN.InsertPosition.MakeCanvasSlot(NewWidget,false))
                            if(AnimationSettings := AIN.InsertAnimation?){spawn{AnimationSettings.HandleAnimation(Self , CurrentPageCanvas ,AIN.InsertPosition , NewWidget, CurrentPageCanvas , Player)}}

                            InsertInfo := AddedInsertInfo{
                                MainCanvas := CurrentPageCanvas,
                                InsertIdentifier := FinalInsertIdentifier,
                                InsertWidget := NewWidget,
                                InsertManip := AIN.InsertManipulator,
                                ControlWidgets := array{AddedWidgetInfo{Widget := NewWidget, WidgetPosition := CalculatePositionAfterAnimation(AIN.InsertPosition, AIN.InsertAnimation)}}
                            }

                            #Adds the reference to the insert info to the current page
                            set ActiveCollection.CurrentPageInfo.InsertTree += array{InsertInfo}

                            #Hides the insert if enabled
                            if(HD := AIN.InsertHide?):
                                if(HD.HideAfterDuration > 0.0):
                                    spawn{HD.HideInsert(CurrentPageCanvas , NewWidget)}

                    if(SavedInsertsList.Length > 0):
                        var CurrentSavedCollection : ?CollectionnSavedInfo = false
                        for:
                            CS : PUI.CollectionSavedInfo
                            CS.CollectionIdx = Idx
                        do:
                            set CurrentSavedCollection = option{CS}


                        if(not CurrentSavedCollection?):
                            NewCollectionSaves := CollectionnSavedInfo:
                                CollectionIdx := Idx
                                SavedPage := ""
                                SavedInserts := map{
                                    CurrentPage.Identifier => SavedInsertsList
                                }
        
                            set PUI.CollectionSavedInfo += array{NewCollectionSaves}
                        else if(CS := CurrentSavedCollection?):
                            if:
                                CurrentSavedPageInserts := CS.SavedInserts[CurrentPage.Identifier]
                                set CS.SavedInserts[CurrentPage.Identifier] = CurrentSavedPageInserts + SavedInsertsList
                            else:
                                option:
                                    set CS.SavedInserts[CurrentPage.Identifier] = SavedInsertsList

                        RefreshUI(Player,PUI,ActiveCollection)
            


        #Determines if the button should wait for another click or not
        if(BW.OneTimeUse = false, ShouldDisposeOnEnd = false):
                spawn{ButtonWait(ClickButton , BW , PrevPage)}



                        

#Class for each page on UI
TT_SavePage<localizes>:message = "If true, this page will become the default page for the collection once it is opened and every time the collection is opened, this page will be shown"
UIPage := class<concrete>():
    var RM : Resource_Manager = Resource_Manager{}
    var MainUICollection : UICollection = UICollection{}
    var AllInserts : InsertTypes = InsertTypes{}
    @editable Identifier : string = ""
    @editable Widgets : []AddWidget = array{}
    @editable var Inserts : []AddInster = array{}
    @editable PagePosition : CanvasPosition = CanvasPosition{}
    @editable PageAnimation : ?WidgetAnimationSettings = false
    @editable PageExitAnimation : ?ExitAnimationSettings = false
    @editable{ToolTip := TT_SavePage} SavePage : logic = false

    SwitchHandleEventSub(Agent : agent):void=
        if(Player := player[Agent]):
            MainUICollection.ManipulatorsUpdatedEvent.Signal(Player)

    StatCreatorHandleEventSub(Data : (tuple(?agent, int))):void=
        if:
            Agent := Data(0)?
            Player := player[Agent]
        then:
            MainUICollection.ManipulatorsUpdatedEvent.Signal(Player)

    var LastTriggered : float = 0.0
    DataIndicatorHandleEventSub(Value : string, Magent : ?agent):void=
        CurrentTime := GetSecondsSinceEpoch()
        Diff := CurrentTime - LastTriggered
        if:
            Diff > 0.1
            Agent := Magent?
            Player := player[Agent]
        then:
            set LastTriggered = CurrentTime
            spawn{DelayedUpdate(Player)}

    DelayedUpdate(Player : player)<suspends>:void=
        Sleep(0.05)
        MainUICollection.ManipulatorsUpdatedEvent.Signal(Player)


    AddCollectionSub(Agent : agent, Subs : []cancelable):void=
        if:
            Player := player[Agent]
            PUI := MainUICollection.MainUICreator.PlayersMap[Agent]
        then:
            for:
                ActiveCollection : PUI.ActiveCollections
                ActiveCollection.Collection.Idx = MainUICollection.Idx
            do:
                set ActiveCollection.CollectionsSubscriptions += Subs


    AddCustomCollectionSub(Agent : agent, Subs : []custom_cancelable):void=
        if:
            Player := player[Agent]
            PUI := MainUICollection.MainUICreator.PlayersMap[Agent]
        then:
            for:
                ActiveCollection : PUI.ActiveCollections
                ActiveCollection.Collection.Idx = MainUICollection.Idx
            do:
                set ActiveCollection.CustomCollectionSubs += Subs
    
    #Creates and adds the page UI to a main collection UI that is sent
    AddUI(CollectionUI : canvas , Agent : agent, ?SavedInserts : []AddInster = array{}):void=
        var FinalInserts : []AddInster = Inserts

        if(SavedInserts[0]):
            set FinalInserts += SavedInserts

        var MainPageUI : canvas = canvas{}
        var NewPlayerInsertTree : []AddedInsertInfo = array{}
        var NewPlayerWidgetTree : []AddedWidgetInfo = array{} 
        var CurrentWidgetIndex : int = 0

        #Adds Widgets
        for(Widget : Widgets):
            if(BW := Widget.Button?):
                NewWidget := BW.GetNewCreatorWidget(Agent, RM) #Gets the new widget
                if:
                    set NewPlayerWidgetTree +=  array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}} #Adds the new widget to the widget tree
                    WidgetRef := NewPlayerWidgetTree[CurrentWidgetIndex] #Gets the reference to the new widget
                    set CurrentWidgetIndex += 1 #Increments the widget index
                    ButtonWidgetRef := text_button_base[WidgetRef.Widget] #Converts the widget reference to a button widget reference
                then:
                    if(AddDelay := Widget.AddDelay?):
                        ButtonWidgetRef.SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,ButtonWidgetRef)}

                    MainPageUI.AddWidget(Widget.Position.MakeCanvasSlot(ButtonWidgetRef,false))
                    spawn{MainUICollection.ButtonWait(ButtonWidgetRef,BW, Self)}
                    if(not PageAnimation?, AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,Widget.Position , ButtonWidgetRef, MainPageUI , Agent, ?StartDelay := option{Widget.AddDelay?})}}             

                if(ButtonManips := BW.ButtonManipulator?):
                    if(ButtonManips.UseSwitch?, SwitchDevice := ButtonManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(SwitchHandleEventSub)

                        AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})
                        

                    if(ButtonManips.UseStatCreator?, StatDevice := ButtonManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)

                        AddCollectionSub(Agent, array{StatSub})

                    if(ButtonManips.UseDataIndicator?, DI := ButtonManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})

                        

                if(TextManips := BW.TextManipulator?):
                    if(TextManips.UseSwitch?, SwitchDevice := TextManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(SwitchHandleEventSub)

                        AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(TextManips.UseStatCreator?, StatDevice := TextManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)

                        AddCollectionSub(Agent, array{StatSub})

                    if(TextManips.UseDataIndicator?, DI := TextManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})

                    if(TextManips.UseDataIndicator?, DI := TextManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})


                    
                        


            if(TW := Widget.Text?):
                NewWidget := TW.GetNewCreatorWidget(Agent, RM) #Gets the new widget
                if:
                    set NewPlayerWidgetTree +=  array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}} #Adds the new widget to the widget tree
                    WidgetRef := NewPlayerWidgetTree[CurrentWidgetIndex] #Gets the reference to the new widget
                    set CurrentWidgetIndex += 1 #Increments the widget index
                then:
                    if(AddDelay := Widget.AddDelay?):
                        WidgetRef.Widget.SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,WidgetRef.Widget)}
                    MainPageUI.AddWidget(Widget.Position.MakeCanvasSlot(WidgetRef.Widget,false))
                    if(not PageAnimation?, AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,Widget.Position , WidgetRef.Widget, MainPageUI , Agent, ?StartDelay := option{Widget.AddDelay?})}}

                if(TextManips := TW.Manipulator?):
                    if(TextManips.UseSwitch?, SwitchDevice := TextManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(SwitchHandleEventSub)

                        AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(TextManips.UseStatCreator?, StatDevice := TextManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)

                        AddCollectionSub(Agent, array{StatSub})

                    if(TextManips.UseDataIndicator?, DI := TextManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})


            if(IW := Widget.Image?):
                NewWidget := IW.GetNewCreatorWidget(Agent, RM) #Gets the new widget
                if:
                    set NewPlayerWidgetTree +=  array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}} #Adds the new widget to the widget tree
                    WidgetRef := NewPlayerWidgetTree[CurrentWidgetIndex] #Gets the reference to the new widget
                    set CurrentWidgetIndex += 1 #Increments the widget index
                then:
                    if(AddDelay := Widget.AddDelay?):
                        WidgetRef.Widget.SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,WidgetRef.Widget)}
                    MainPageUI.AddWidget(Widget.Position.MakeCanvasSlot(WidgetRef.Widget,false))
                    if(not PageAnimation?, AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,Widget.Position , NewWidget, MainPageUI , Agent, ?StartDelay := option{Widget.AddDelay?})}}
            
                if(ImageManips := IW.Manipulator?):
                    if(ImageManips.UseSwitch?, SwitchDevice := ImageManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(SwitchHandleEventSub)

                        AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(ImageManips.UseStatCreator?, StatDevice := ImageManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)

                        AddCollectionSub(Agent, array{StatSub})

                    if(ImageManips.UseDataIndicator?, DI := ImageManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})
            
            if(CW := Widget.Color?):
                NewWidget := CW.GetNewCreatorWidget(Agent, RM) #Gets the new widget
                if:
                    set NewPlayerWidgetTree +=  array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}} #Adds the new widget to the widget tree
                    WidgetRef := NewPlayerWidgetTree[CurrentWidgetIndex] #Gets the reference to the new widget
                    set CurrentWidgetIndex += 1 #Increments the widget index
                then:
                    if(AddDelay := Widget.AddDelay?):
                        WidgetRef.Widget.SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,WidgetRef.Widget)}
                    MainPageUI.AddWidget(Widget.Position.MakeCanvasSlot(WidgetRef.Widget,false))
                    if(not PageAnimation?, AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,Widget.Position , NewWidget, MainPageUI , Agent, ?StartDelay := option{Widget.AddDelay?})}}


                if(ColorManips := CW.Manipulator?):
                    if(ColorManips.UseSwitch?, SwitchDevice := ColorManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(SwitchHandleEventSub)

                        AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(ColorManips.UseStatCreator?, StatDevice := ColorManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)

                        AddCollectionSub(Agent, array{StatSub})

                    if(ColorManips.UseDataIndicator?, DI := ColorManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        IndicatorSub := DI.Subscribe(DataIndicatorHandleEventSub)

                        AddCustomCollectionSub(Agent, array{IndicatorSub})

        #Adds Inserts
        for(AllIn : AllInserts.CustomInserts):
            for(In : FinalInserts):
                var InsertIdToUse : string = In.Identifier
                if(InsertManips := In.InsertManipulator?, Player := player[Agent]):
                    NewInsertIdToUse := GetInsertManipIdentifier(RM, Player, In.InsertManipulator)
                    set InsertIdToUse = NewInsertIdToUse
                    
                if(AllIn.Identifier = InsertIdToUse):
                    InsertData := AllIn.GetInsert(MainUICollection , MainPageUI ,Agent,Self, RM)
                    if(AddDelay := In.AddDelay?):
                        InsertData(0).SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,InsertData(0))}
                    MainPageUI.AddWidget(In.InsertPosition.MakeCanvasSlot(InsertData(0),false))
                    if(not PageAnimation?, AnimationSettings := In.InsertAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,In.InsertPosition , InsertData(0), MainPageUI , Agent, ?StartDelay := option{In.AddDelay?})}}

                    #Hides the insert if enabled
                    if(HD := In.InsertHide?):
                        if(HD.HideAfterDuration > 0.0):
                            spawn{HD.HideInsert(MainPageUI , InsertData(0))}

                    InsertInfo := AddedInsertInfo{
                        MainCanvas := MainPageUI,
                        InsertIdentifier := In.Identifier,
                        MainInsertAdded := option{AddedWidgetInfo{Widget := InsertData(0), WidgetPosition := CalculatePositionAfterAnimation(In.InsertPosition, In.InsertAnimation), ExitAnimation := In.InsertHideAnimation}},
                        InsertWidget := InsertData(0),
                        InsertManip := In.InsertManipulator,
                        ControlWidgets := InsertData(1)
                    }

                    #Adds the reference to the insert info to the current page
                    set NewPlayerInsertTree += array{InsertInfo}

                
        #Adds progress bar inserts
        for(BarIn : AllInserts.ProgressBarInserts):
            for(In : FinalInserts):
                if(BarIn.Identifier = In.Identifier):
                    MaybeNewWidget := BarIn.GetInsert(Agent,Self)
                    if(NewWidget := MaybeNewWidget?):
                        MainWidget := NewWidget(0)
                        ControlWidget := NewWidget(1)
                        if(AddDelay := In.AddDelay?):
                            MainWidget.SetVisibility(widget_visibility.Collapsed)
                            spawn{StartAddDelay(Agent,AddDelay,MainWidget)}
                        MainPageUI.AddWidget(In.InsertPosition.MakeCanvasSlot(MainWidget,false))

                        if(not PageAnimation?, AnimationSettings := In.InsertAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,In.InsertPosition , MainWidget, MainPageUI , Agent, ?StartDelay := option{In.AddDelay?})}}


                        #Hides the insert if enabled
                        if(HD := In.InsertHide?):
                            if(HD.HideAfterDuration > 0.0):
                                spawn{HD.HideInsert(MainPageUI , MainWidget)}

                        InsertInfo := AddedInsertInfo{
                            MainCanvas := MainPageUI,
                            InsertIdentifier := In.Identifier,
                            InsertWidget := MainWidget,
                            InsertManip := In.InsertManipulator,
                            ControlWidgets := array{AddedWidgetInfo{Widget := ControlWidget, WidgetPosition := CalculatePositionAfterAnimation(In.InsertPosition, In.InsertAnimation)}}
                        }

                        if(BarStatCreator := BarIn.StatCreator?):
                            BarStatCreatorSub := BarStatCreator.ValueChangedEvent.Subscribe(StatCreatorHandleEventSub)
                            AddCollectionSub(Agent, array{BarStatCreatorSub})

                        #Adds the reference to the insert info to the current page
                        set NewPlayerInsertTree += array{InsertInfo}

        #Adds timer inserts
        for(TimerIn : AllInserts.TimerInserts):
            for(In : Inserts):
                if(TimerIn.Identifier = In.Identifier):
                    NewWidget := TimerIn.GetInsert(Agent,Self)

                    if(AddDelay := In.AddDelay?):
                        NewWidget.SetVisibility(widget_visibility.Collapsed)
                        spawn{StartAddDelay(Agent,AddDelay,NewWidget)}

                    MainPageUI.AddWidget(In.InsertPosition.MakeCanvasSlot(NewWidget,false))
                    if(not PageAnimation?, AnimationSettings := In.InsertAnimation?){spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,In.InsertPosition , NewWidget, MainPageUI , Agent, ?StartDelay := option{In.AddDelay?})}}

                    #Hides the insert if enabled
                    if(HD := In.InsertHide?):
                        if(HD.HideAfterDuration > 0.0):
                            spawn{HD.HideInsert(MainPageUI , NewWidget)}


                    InsertInfo := AddedInsertInfo{
                        MainCanvas := MainPageUI,
                        InsertIdentifier := In.Identifier,
                        InsertWidget := NewWidget,
                        InsertManip := In.InsertManipulator,
                        ControlWidgets := array{AddedWidgetInfo{Widget := NewWidget, WidgetPosition := TimerIn.TimerPosition}}
                    }

                    #Adds the reference to the insert info to the current page
                    set NewPlayerInsertTree += array{InsertInfo}
                
        #Adds the UI to collection
        CollectionUI.AddWidget(PagePosition.MakeCanvasSlot(MainPageUI,false))

        #Adds the current page info to the player
        if(PUI := MainUICollection.MainUICreator.PlayersMap[Agent]):
            for:
                ActiveCollection : PUI.ActiveCollections
                ActiveCollection.Collection.Idx = MainUICollection.Idx
            do:
                CurrentPageInfo := PlayerPageInfo{
                        Page := Self,
                        PageCanvas := MainPageUI,
                        WidgetTree := NewPlayerWidgetTree,
                        InsertTree := NewPlayerInsertTree
                }
                set ActiveCollection.CurrentPageInfo = CurrentPageInfo
                MainUICollection.RefreshUI(PUI.Player,PUI,ActiveCollection)

                    
    
            if(SavePage?):
                var CurrentSavedCollection : ?CollectionnSavedInfo = false
                for:
                    CS : PUI.CollectionSavedInfo
                    CS.CollectionIdx = MainUICollection.Idx
                do:
                    set CurrentSavedCollection = option{CS}



                if(not CurrentSavedCollection?):
                    NewCollectionSaves := CollectionnSavedInfo:
                        CollectionIdx := MainUICollection.Idx
                        SavedPage := Self.Identifier
                        SavedInserts := if(SavedInserts[0]){map{Self.Identifier => SavedInserts}}else{map{}}

                    set PUI.CollectionSavedInfo += array{NewCollectionSaves}

                else if(CS := CurrentSavedCollection?):
                    set CS.SavedPage = Self.Identifier







                    

        if(AnimationSettings := PageAnimation?):
            spawn{AnimationSettings.HandleAnimation(MainUICollection , MainPageUI ,PagePosition , MainPageUI, CollectionUI , Agent)}


    #Builds and returns the widget tree without modifying the UI
    BuildWidgetTree(Agent : agent): []AddedWidgetInfo=
        var NewPlayerWidgetTree : []AddedWidgetInfo = array{} 
        
        #Adds Widgets
        for(Widget : Widgets):
            if(BW := Widget.Button?):
                NewWidget := BW.GetNewCreatorWidget(Agent, RM)
                set NewPlayerWidgetTree += array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}
            
            if(TW := Widget.Text?):
                NewWidget := TW.GetNewCreatorWidget(Agent, RM)
                set NewPlayerWidgetTree += array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}

            if(IW := Widget.Image?):
                NewWidget := IW.GetNewCreatorWidget(Agent, RM)
                set NewPlayerWidgetTree += array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}

            if(CW := Widget.Color?):
                NewWidget := CW.GetNewCreatorWidget(Agent, RM)
                set NewPlayerWidgetTree += array{AddedWidgetInfo{Widget := NewWidget, ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}

        return NewPlayerWidgetTree




#Button Widget Classes ------------------------------------------------------------------------------------------------------

PageSwitchSettings := class<concrete>():
    @editable PageIdentifier : string = ""
    @editable PrePlayPageAnimation : logic = false

#Button Widget Class
TT_CBW_OneTimeUse<localizes>:message = "If true, the button will not do anything after it is clicked once"
TT_CBW_UpdatePageManipulators<localizes>:message = "If true, the manipulators for the current page will be updated when the button is clicked"
TT_CBW_AddInsert<localizes>:message = "If set, Adds an insert to the page when the button is clicked"
TT_CBW_RemoveInsert<localizes>:message = "If set, Removes any insert with this identifier from the page when the button is clicked"

CreatorButtonWidget:= class<concrete>(BaseButtonWidget):
    @editable Prefix : ?TextAffixSettings = false
    @editable Suffix : ?TextAffixSettings = false
    @editable AudioPlayer : ?audio_player_device = false
    @editable var ActivateTrigger : ?trigger_device = false
    @editable PageSwitch : ?PageSwitchSettings = false
    @editable UIClose : logic = false

    @editable{ToolTip := TT_CBW_OneTimeUse} OneTimeUse : logic = false

    @editable GoToPreviousPage : logic = false

    @editable{ToolTip := TT_CBW_UpdatePageManipulators} UpdatePageManipulators : logic = false

    @editable TextManipulator : ?TextWidgetManipulator = false
    @editable ButtonManipulator : ?ButtonWidgetManipulator = false
    @editable LoadTextAnimation : ?float = false

    @editable{ToolTip := TT_CBW_AddInsert} AddInsert : []SaveableInsert = array{}

    @editable{ToolTip := TT_CBW_RemoveInsert} RemoveInsert : []string = array{}
    
    #Creates and returns a button widget
    GetNewCreatorWidget(Agent : agent, RM : Resource_Manager) : text_button_base =
        var AllButtons : UIAllButtons = UIAllButtons{}
        NewButton := AllButtons.GetButton(ButtonType)
        NewButton.SetText(UIStringToMessage(ButtonText))
        
        #Handles different manipulators for the buttons text
        if(WM := TextManipulator?):

            Print("Button has text manipulator")
            if(SwitchSettings := WM.UseSwitch?):
                if(WM.CheckSwitch.GetCurrentState[Agent]):
                    NewButton.SetText(UIStringToMessage("{SwitchSettings.OnText}"))
                else:
                    NewButton.SetText(UIStringToMessage("{SwitchSettings.OffText}"))

            if(TrackerSettings := WM.UseTracker?):
                SetDynamicManipText(RM, Agent, NewButton, WM.CheckedTracker.GetValue(Agent), TrackerSettings.TrackerLevels, TrackerSettings.RoundTrackerAmount)


            if(StatCreatorSettings := WM.UseStatCreator?, DeviceValue := WM.CheckedStatCreator.GetValue[Agent]):
                SetDynamicManipText(RM, Agent, NewButton, DeviceValue, StatCreatorSettings.StatCreatorLevels, StatCreatorSettings.RoundStatCreatorAmount)

            if(DataIndicatorSettings := WM.UseDataIndicator?, DI := WM.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                Print("Button has data indicator")
                SetDynamicIndicatorText(RM, Agent, NewButton, DI.GetNumberValue(), DataIndicatorSettings.DataIndicatorLevels, DataIndicatorSettings.RoundDataIndicatorValue)


        #Handles different manipulators for the buttons functionality
        if(BM := ButtonManipulator?):
            if(SwitchSettings := BM.UseSwitch?):
                if(BM.CheckSwitch.GetCurrentState[Agent]):
                    set ActivateTrigger = option{SwitchSettings.OnTrigger}
                    if(SwitchSettings.DisableIfOff?):
                        NewButton.SetEnabled(true)
                    SetWidgetVisibility(NewButton, SwitchSettings.OnVisibility)
                else:
                    set ActivateTrigger = option{SwitchSettings.OffTrigger}
                    if(SwitchSettings.DisableIfOff?):
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, SwitchSettings.OffVisibility)
            if(TrackerSettings := BM.UseTracker?):
                SetDynamicButtonState(RM, Agent, NewButton, BM.CheckedTracker.GetValue(Agent), TrackerSettings.TrackerLevels)

            if(StatCreatorSettings := BM.UseStatCreator?, DeviceValue := BM.CheckedStatCreator.GetValue[Agent]):
                SetDynamicButtonState(RM, Agent, NewButton, DeviceValue, StatCreatorSettings.StatCreatorLevels)

            if(DataIndicatorSettings := BM.UseDataIndicator?, DI := BM.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                SetIndicatorButtonState(RM, Agent, NewButton, DI.GetNumberValue(), DataIndicatorSettings.DataIndicatorLevels)

        #Creates load animation if enabled
        if(LoadSpeed := LoadTextAnimation?):
            FullText := NewButton.GetText()
            NewButton.SetText(MasterS2M(""))
            spawn{PlayTextLoadAnimation(LoadSpeed,FullText,NewButton)}
        return NewButton


    SetDynamicManipText(RM : Resource_Manager, Agent : agent, TW : text_button_base, Value : int, Levels : []TextTrackerLevel, RoundPlaces : ?int):void=
        var SuffixText : string = ""
        var PrefixText : string = ""
        if(NewSuffix := Suffix?){set SuffixText = GetAffixText(RM, Agent, NewSuffix)}
        if(NewPrefix := Prefix?){set PrefixText = GetAffixText(RM, Agent, NewPrefix)}
        TrackerAmount := Value * 1.0

        TrackerAmountString : string = if(RoundVal := RoundPlaces?){RoundedString("",Value * 1.0,RoundVal,"")}else{ToString(Value)}

        var TrackerText : string = "{TrackerAmountString}"
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM) * 1.0
            if(TL.CheckType = Checktype.EqualTo):
                if(TrackerAmount = CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)

                    #SetWidgetVisibility(TW, TL.IsVisible)
            else if(TL.CheckType = Checktype.GreaterThan):
                if(TrackerAmount > CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)
                    #SetWidgetVisibility(TW, TL.IsVisible)
            else if(TL.CheckType = Checktype.LessThan):

                if(TrackerAmount < CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)
                    #SetWidgetVisibility(TW, TL.IsVisible)

        FinalString := "{PrefixText}{TrackerText}{SuffixText}"
        TW.SetText(UIStringToMessage(FinalString))


    SetDynamicIndicatorText(RM : Resource_Manager, Agent : agent, TW : text_button_base, Value : float, Levels : []TextTrackerLevel, RoundPlaces : ?int):void=
        var SuffixText : string = ""
        var PrefixText : string = ""
        if(NewSuffix := Suffix?){set SuffixText = GetAffixText(RM, Agent, NewSuffix)}
        if(NewPrefix := Prefix?){set PrefixText = GetAffixText(RM, Agent, NewPrefix)}
        
        IndicatorStringAmount := if(RoundVal := RoundPlaces?){RoundedString("",Value * 1.0,RoundVal,"")}else{ToString(Value)}

        var IndicatorText : string = "{IndicatorStringAmount}"
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM)
            if(TL.CheckType = Checktype.EqualTo):
                if(Value = CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)
                    #if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.GreaterThan):
                if(Value > CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)
                    #if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.LessThan):
                if(Value < CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    #TW.SetTextColor(TL.TextColor)
                    #if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}

        FinalString := "{PrefixText}{IndicatorText}{SuffixText}"
        Print("Settings button text to {FinalString}")
        TW.SetText(UIStringToMessage(FinalString))
    

    SetDynamicButtonState(RM : Resource_Manager, Agent : agent, NewButton : text_button_base, Value : int, Levels : []ButtonTrackerLevel):void=
        TrackerAmount := Value * 1.0
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM) * 1.0
            if(TL.CheckType = Checktype.EqualTo):
                if(TrackerAmount = CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)

                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)
            else if(TL.CheckType = Checktype.GreaterThan):
                if(TrackerAmount > CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)

                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)
            else if(TL.CheckType = Checktype.LessThan):
                if(TrackerAmount < CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)

                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)


    SetIndicatorButtonState(RM : Resource_Manager, Agent : agent, NewButton : text_button_base, Value : float, Levels : []ButtonTrackerLevel):void=
        IndicatorValue := Value
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM)
            if(TL.CheckType = Checktype.EqualTo):
                if(IndicatorValue = CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)
                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)
            else if(TL.CheckType = Checktype.GreaterThan):
                if(IndicatorValue > CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)
                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)
            else if(TL.CheckType = Checktype.LessThan):
                if(IndicatorValue < CompareValue):
                    set ActivateTrigger = option{TL.Trigger}
                    if(TL.IsEnabled?):
                        NewButton.SetEnabled(true)
                    else:
                        NewButton.SetEnabled(false)
                    SetWidgetVisibility(NewButton, TL.IsVisible)


    #Plays animation for the button where the text loads over time
    PlayTextLoadAnimation(Speed : float, FullText : string , Button : text_button_base)<suspends> : void=
        var CurrentText : []char = array{}
        for(Ch : FullText):
            set CurrentText += array{Ch}
            Button.SetText(MasterS2M("{CurrentText}"))
            Sleep(Speed)

#Widget manipulator for button widget
ButtonWidgetManipulator := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipButton = false
    @editable UseTracker : ?TrackerManipButton = false
    @editable UseStatCreator : ?StatCreatorManipButton = false
    @editable UseDataIndicator : ?DataIndicatorManipButton = false

#A class used for buttons to be manipulated by trackers
TrackerManipButton:= class<concrete>():
    @editable TrackerLevels : []ButtonTrackerLevel = array{}

StatCreatorManipButton:= class<concrete>():
    @editable StatCreatorLevels : []ButtonTrackerLevel = array{}

#Different tracker levels used to manipulate a buttons
TT_IsVisible<localizes>:message = "Whether the button is visible if this level is active"
TT_OnVis<localizes>:message = "Whether the button is visible if the switch is on"
TT_OffVis<localizes>:message = "Whether the button is visible if the switch is off"
ButtonTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable Trigger : trigger_device = trigger_device{}
    @editable IsEnabled : logic = true
    @editable{ToolTip := TT_IsVisible} IsVisible : logic = true

#A class used for buttons to be manipulated by a switch
SwitchManipButton := class<concrete>():
    @editable OnTrigger : trigger_device = trigger_device{}
    @editable OffTrigger : trigger_device = trigger_device{}
    @editable DisableIfOff : logic = false
    @editable{ToolTip := TT_OnVis} OnVisibility : logic = true
    @editable{ToolTip := TT_OffVis} OffVisibility : logic = true



#Text Widget Classes ------------------------------------------------------------------------------------------------------


#Text Widget Class
CreatorTextWidget:= class<concrete>(CanvasTextMessageWidget):
    @editable ShowPlayerName : logic = false
    @editable CustomPrefix : ?TextAffixSettings = false
    @editable CustomSuffix : ?TextAffixSettings = false
    @editable Manipulator : ?TextWidgetManipulator = false
    @editable LoadTextAnimation : ?float = false
    @editable FadeInText : ?float = false
    
    #Creates and returns a text widget
    GetNewCreatorWidget(Agent : agent, RM : Resource_Manager, ?NoAnim : logic = false) : text_block =
        var TW : text_block = text_block{
            DefaultText := UIStringToMessage(TextMessage)
            DefaultTextColor := TextColor
            DefaultTextOpacity := TextOpacity
            DefaultShadowColor := TextShadowColor
            DefaultShadowOffset := option{TextShadowOffset}
            DefaultShadowOpacity := TextShadowOpacity
            DefaultJustification := TextJustification
        }
        #Handles the manipulators used to change the text
        if(WM := Manipulator?):
            if(SwitchSettings := WM.UseSwitch?):
                if(WM.CheckSwitch.GetCurrentState[Agent]):
                    TW.SetText(UIStringToMessage("{SwitchSettings.OnText}"))
                    SetWidgetVisibility(TW, SwitchSettings.OnVisibility)
                else:
                    TW.SetText(UIStringToMessage("{SwitchSettings.OffText}"))
                    SetWidgetVisibility(TW, SwitchSettings.OffVisibility)
            if(TrackerSettings := WM.UseTracker?):
                SetDynamicManipText(RM, Agent, TW, WM.CheckedTracker.GetValue(Agent), TrackerSettings.TrackerLevels, TrackerSettings.RoundTrackerAmount)


            if(StatCreatorSettings := WM.UseStatCreator?, DeviceValue := WM.CheckedStatCreator.GetValue[Agent]):
                SetDynamicManipText(RM, Agent, TW, DeviceValue, StatCreatorSettings.StatCreatorLevels, StatCreatorSettings.RoundStatCreatorAmount)
            
            if(DataIndicatorSettings := WM.UseDataIndicator?, DI := WM.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                SetDynamicIndicatorText(RM, Agent, TW, DI.GetNumberValue(), DataIndicatorSettings.DataIndicatorLevels, DataIndicatorSettings.RoundDataIndicatorValue)

        #Adds the players name if enabled
        if(ShowPlayerName?){TW.SetText(UIAgentToMessage(Agent))}

        #Spawns loading text animation
        if(LoadSpeed := LoadTextAnimation?, not NoAnim?):
            FullText := TW.GetText()
            TW.SetText(MasterS2M(""))
            spawn{PlayTextLoadAnimation(LoadSpeed,FullText,TW)}

        #Spawns fading text animation
        if(FadeSpeed := FadeInText?, not NoAnim?):
            spawn{PlayTextFade(FadeSpeed,TW)}
        return TW


    SetDynamicManipText(RM : Resource_Manager, Agent : agent, TW : text_block, Value : int, Levels : []TextTrackerLevel, RoundPlaces : ?int):void=
        var SuffixText : string = ""
        var PrefixText : string = ""
        if(NewSuffix := CustomSuffix?){set SuffixText = GetAffixText(RM, Agent, NewSuffix)}
        if(NewPrefix := CustomPrefix?){set PrefixText = GetAffixText(RM, Agent, NewPrefix)}
        TrackerAmount := Value * 1.0

        TrackerAmountString : string = if(RoundVal := RoundPlaces?){RoundedString("",Value * 1.0,RoundVal,"")}else{ToString(Value)}

        var TrackerText : string = "{TrackerAmountString}"
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM)
            if(TL.CheckType = Checktype.EqualTo):
                if(TrackerAmount = CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.GreaterThan):
                if(TrackerAmount > CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.LessThan):

                if(TrackerAmount < CompareValue):
                    if(TL.Text <> ""){set TrackerText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}

        FinalString := "{PrefixText}{TrackerText}{SuffixText}"
        TW.SetText(UIStringToMessage(FinalString))
        

    SetDynamicIndicatorText(RM : Resource_Manager, Agent : agent, TW : text_block, Value : float, Levels : []TextTrackerLevel, RoundPlaces : ?int):void=
        var SuffixText : string = ""
        var PrefixText : string = ""
        if(NewSuffix := CustomSuffix?){set SuffixText = GetAffixText(RM, Agent, NewSuffix)}
        if(NewPrefix := CustomPrefix?){set PrefixText = GetAffixText(RM, Agent, NewPrefix)}
        
        IndicatorStringAmount := if(RoundVal := RoundPlaces?){RoundedString("",Value * 1.0,RoundVal,"")}else{ToString(Value)}

        var IndicatorText : string = "{IndicatorStringAmount}"
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM)
            if(TL.CheckType = Checktype.EqualTo):
                if(Value = CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.GreaterThan):
                if(Value > CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}
            else if(TL.CheckType = Checktype.LessThan):
                if(Value < CompareValue):
                    if(TL.Text <> ""){set IndicatorText = TL.Text}
                    TW.SetTextColor(TL.TextColor)
                    if(Vis := TL.IsVisible?){SetWidgetVisibility(TW, Vis)}

        FinalString := "{PrefixText}{IndicatorText}{SuffixText}"
        TW.SetText(UIStringToMessage(FinalString))


    #Plays a text loading animation
    PlayTextLoadAnimation(Speed : float, FullText : string , TextBlock : text_block)<suspends> : void=
        var CurrentText : []char = array{}
        for(Ch : FullText):
            set CurrentText += array{Ch}
            TextBlock.SetText(MasterS2M("{CurrentText}"))
            Sleep(Speed)

    #Plays a text fading animation
    PlayTextFade(Speed : float, TextBlock : text_block)<suspends> : void=
        var CurrentTextOpacity : float = 0.0
        var CurrentShadowOpacity : float = 0.0
        ChangeAmountText := TextBlock.GetTextOpacity()
        ChangeAmountShadow := TextBlock.GetShadowOpacity()
        var ChangeRateText : float = ((ChangeAmountText/Speed) / 30.0)
        var ChangeRateShadow : float = ((ChangeAmountShadow/Speed) / 30.0)
        race:
            Sleep(Speed)
            loop:
                Sleep(0.0)
                if:
                    NewTextOpacity := type{_X : float where _X >= 0.0, _X <= 1.0}[CurrentTextOpacity]
                    NewShadowOpacity := type{_X : float where _X >= 0.0, _X <= 1.0}[CurrentShadowOpacity]
                then:
                    TextBlock.SetTextOpacity(NewTextOpacity)
                    TextBlock.SetShadowOpacity(NewShadowOpacity)
                    set CurrentTextOpacity += ChangeRateText
                    set ChangeRateShadow += ChangeRateShadow

#Widget manipulator for text widgets
TextWidgetManipulator := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipText = false
    @editable UseTracker : ?TrackerManipText = false
    @editable UseStatCreator : ?StatCreatorManipText = false
    @editable UseDataIndicator : ?DataIndicatorManipText = false


TextAffixSettings := class<concrete>():
    @editable DefaultValue : string = ""
    @editable ValueManipulator : ?TextAffixManipulator = false

    GetAffixText(Agent : agent, RM : Resource_Manager):string=
        if(VM := ValueManipulator?):
            if(SM := VM.UseSwitch?):
                if(VM.CheckSwitch.GetCurrentState[Agent]):
                    return SM.OnText
                else:
                    return SM.OffText

            else if(TM := VM.UseTracker?):

                TrackerAmount := VM.CheckedTracker.GetValue(Agent) * 1.0
                var PrefixText : string = ""
                var SuffixText : string = ""
                if(NewPrefix := TM.Prefix?){set PrefixText = NewPrefix}
                if(NewSuffix := TM.Suffix?){set SuffixText = NewSuffix}
                for(TL : TM.TrackerLevels):
                    CompareValue := TL.GetValue(Agent, RM)
                    if(TL.CheckType = Checktype.EqualTo):
                        if(TrackerAmount = CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"
        
                    else if(TL.CheckType = Checktype.GreaterThan):
                        if(TrackerAmount > CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"
                    else if(TL.CheckType = Checktype.LessThan):
        
                        if(TrackerAmount < CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"

                TrackerAmountString : string = if(RoundVal := TM.RoundTrackerAmount?){RoundedString("",TrackerAmount * 1.0,RoundVal,"")}else{ToString(TrackerAmount)}
                return "{PrefixText}{TrackerAmountString}{SuffixText}"

            else if(SCM := VM.UseStatCreator?, SCAmount := VM.CheckedStatCreator.GetValue[Agent] * 1.0):
                var PrefixText : string = ""
                var SuffixText : string = ""
                if(NewPrefix := SCM.Prefix?){set PrefixText = NewPrefix}
                if(NewSuffix := SCM.Suffix?){set SuffixText = NewSuffix}
                for(TL : SCM.StatCreatorLevels):
                    CompareValue := TL.GetValue(Agent, RM) * 1.0
                    if(TL.CheckType = Checktype.EqualTo):
                        if(SCAmount = CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"  

                    else if(TL.CheckType = Checktype.GreaterThan):
                        if(SCAmount > CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"
                    else if(TL.CheckType = Checktype.LessThan):
                        if(SCAmount < CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"

            else if(DIM := VM.UseDataIndicator?, DI := VM.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                DIAmount := DI.GetNumberValue()
                var PrefixText : string = ""
                var SuffixText : string = ""
                if(NewPrefix := DIM.Prefix?){set PrefixText = NewPrefix}
                if(NewSuffix := DIM.Suffix?){set SuffixText = NewSuffix}
                for(TL : DIM.DataIndicatorLevels):
                    CompareValue := TL.GetValue(Agent, RM)
                    if(TL.CheckType = Checktype.EqualTo):
                        if(DIAmount = CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"  

                    else if(TL.CheckType = Checktype.GreaterThan):
                        if(DIAmount > CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"
                    else if(TL.CheckType = Checktype.LessThan):
                        if(DIAmount < CompareValue):
                            return "{PrefixText}{TL.Text}{SuffixText}"

                TrackerAmountString : string = if(RoundVal := DIM.RoundDataIndicatorAmount?){RoundedString("",DIAmount * 1.0,RoundVal,"")}else{ToString(DIAmount)}
                return "{PrefixText}{TrackerAmountString}{SuffixText}"
                    


        return DefaultValue

TextAffixManipulator := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipTextAffix = false
    @editable UseTracker : ?TrackerManipTextAffix = false
    @editable UseStatCreator : ?StatCreatorManipTextAffix = false
    @editable UseDataIndicator : ?DataIndicatorManipTextAffix = false # Added for Data Indicator Affix manipulation

SwitchManipTextAffix := class<concrete>():
    @editable OnText : string = ""
    @editable OffText : string = ""

TextAffixTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable Text : string = ""

TrackerManipTextAffix := class<concrete>():
    @editable DisplayTrackerAmount : logic = false
    @editable RoundTrackerAmount : ?int = false
    @editable Prefix : ?string = false
    @editable Suffix : ?string = false
    @editable TrackerLevels : []TextTrackerLevel = array{}

StatCreatorManipTextAffix := class<concrete>():
    @editable DisplayStatCreatorAmount : logic = false
    @editable RoundStatCreatorAmount : ?int = false
    @editable Prefix : ?string = false
    @editable Suffix : ?string = false
    @editable StatCreatorLevels : []TextTrackerLevel = array{}


DataIndicatorManipTextAffix := class<concrete>():
    @editable DisplayDataIndicatorAmount : logic = false
    @editable RoundDataIndicatorAmount : ?int = false
    @editable Prefix : ?string = false
    @editable Suffix : ?string = false
    @editable DataIndicatorLevels : []TextTrackerLevel = array{}




#Manipulator specifically for switches to effect text widgets
TT_TxtOnVis<localizes>:message = "Whether the text is visible if the switch is on"
TT_TxtOffVis<localizes>:message = "Whether the text is visible if the switch is off"
SwitchManipText := class<concrete>():
    @editable OnText : string = ""
    @editable OffText : string = ""
    @editable{ToolTip := TT_TxtOnVis} OnVisibility : logic = true
    @editable{ToolTip := TT_TxtOffVis} OffVisibility : logic = true

#Manipulator specifically for trackers to effect text widgets 
TT_DisplayTrackerAmount<localizes>:message = "If DisplayTrackerAmount is enabled, the value will be rounded to this number of decimal places"
TrackerManipText:= class<concrete>():
    @editable DisplayTrackerAmount : logic = false
    @editable{ToolTip := TT_DisplayTrackerAmount} RoundTrackerAmount : ?int = false
    @editable TrackerLevels : []TextTrackerLevel = array{}

TT_DisplayStatCreatorAmount<localizes>:message = "If DisplayStatCreatorAmount is enabled, the value will be rounded to this number of decimal places"
StatCreatorManipText := class<concrete>():
    @editable DisplayStatCreatorAmount : logic= false
    @editable{ToolTip := TT_DisplayStatCreatorAmount} RoundStatCreatorAmount : ?int = false
    @editable StatCreatorLevels : []TextTrackerLevel = array{}


#Different levels that can be used to change the text widget from different tracker values
TT_TextIsVisible<localizes>:message = "Whether the text is visible if this level is active"
TextTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable Text : string = ""
    @editable TextColor : color = White
    @editable{ToolTip := TT_TextIsVisible} IsVisible : ?logic = false


#Color Widget Classes ------------------------------------------------------------------------------------------------------


#Color Block Widget Class
CreatorColorWidget:= class<concrete>(BaseColorWidget):
    @editable Manipulator : ?ColorWidgetManipulator = false
    @editable FadeInColor : ?float = false
    #Creates and returns a color block widget
    GetNewCreatorWidget(Agent:agent, RM : Resource_Manager) : color_block =
        var CW : color_block = color_block{
            DefaultColor := DefaultColor
            DefaultOpacity := DefaultOpacity
        }
        
        #Changes the color and opacity based on manipulators
        if(Manip := Manipulator?):
            if(SwitchSettings := Manip.UseSwitch?):
                if(Manip.CheckSwitch.GetCurrentState[Agent]):
                    CW.SetColor(SwitchSettings.OnColor)
                    SetWidgetVisibility(CW, SwitchSettings.OnVisibility)
                else:
                    CW.SetColor(SwitchSettings.OffColor)
                    SetWidgetVisibility(CW, SwitchSettings.OffVisibility)
            if(TrackerSettings := Manip.UseTracker?):
                SetDynamicManipColor(RM, Agent, CW, Manip.CheckedTracker.GetValue(Agent), TrackerSettings.TrackerLevels)

            if(StatCreatorSettings := Manip.UseStatCreator?, DeviceValue := Manip.CheckedStatCreator.GetValue[Agent]):
                SetDynamicManipColor(RM, Agent, CW, DeviceValue, StatCreatorSettings.StatCreatorLevels)

            if(DataIndicatorSettings := Manip.UseDataIndicator?):
                SetIndicatorManipColor(RM, Manip.CheckedDataIndicator, Agent, CW, DataIndicatorSettings.DataIndicatorLevels)
        #Spawns the fade in animation if enabled
        if(FadeSpeed := FadeInColor?):
            spawn{PlayColorFade(FadeSpeed,CW)}
        return CW


    SetDynamicManipColor(RM : Resource_Manager, Agent : agent, CW : color_block, Value : int, Levels : []ColorTrackerLevel):void=
        TrackerAmount := Value * 1.0
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM)
            if(TL.CheckType = Checktype.EqualTo):
                if(TrackerAmount = CompareValue):
                    CW.SetColor(TL.Color)

                    CW.SetOpacity(TL.Opacity)
                    SetWidgetVisibility(CW,TL.IsVisible)
            else if(TL.CheckType = Checktype.GreaterThan):
                if(TrackerAmount > CompareValue):
                    CW.SetColor(TL.Color)
                    CW.SetOpacity(TL.Opacity)
                    SetWidgetVisibility(CW,TL.IsVisible)

            else if(TL.CheckType = Checktype.LessThan):
                if(TrackerAmount < CompareValue):
                    CW.SetColor(TL.Color)
                    CW.SetOpacity(TL.Opacity)
                    SetWidgetVisibility(CW,TL.IsVisible)


    SetIndicatorManipColor(RM : Resource_Manager, Identifier : string, Agent : agent,CW : color_block, IndicatorLevels : []ColorTrackerLevel):void=
        if(DI := Identifier.FetchIndicator[RM, Agent]):
            Value := DI.GetNumberValue()
            for(DL : IndicatorLevels):
                CompareValue := DL.GetValue(Agent, RM) * 1.0
                if(DL.CheckType = Checktype.EqualTo):
                    if(Value = CompareValue):
                        CW.SetColor(DL.Color)
                        CW.SetOpacity(DL.Opacity)
                        SetWidgetVisibility(CW, DL.IsVisible)

                else if(DL.CheckType = Checktype.GreaterThan):
                    if(Value > CompareValue):
                        CW.SetColor(DL.Color)
                        CW.SetOpacity(DL.Opacity)
                        SetWidgetVisibility(CW, DL.IsVisible)

                else if(DL.CheckType = Checktype.LessThan):
                    if(Value < CompareValue):
                        CW.SetColor(DL.Color)
                        CW.SetOpacity(DL.Opacity)
                        SetWidgetVisibility(CW, DL.IsVisible)
                                        


    #Fades in the color block
    PlayColorFade(Speed : float, ColorBlock : color_block)<suspends> : void=
        var CurrentOpacity : float = 0.0
        ChangeInOpacity := ColorBlock.GetOpacity()
        var ChangeRate : float = ((ChangeInOpacity/Speed) / 30.0)
        race:
            Sleep(Speed)
            loop:
                Sleep(0.0)
                if(NewOpacity := type{_X : float where _X >= 0.0, _X <= 1.0}[CurrentOpacity]):
                    ColorBlock.SetOpacity(NewOpacity)
                    set CurrentOpacity += ChangeRate

#Widget manipulator for color block widgets
ColorWidgetManipulator := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipColor = false
    @editable UseTracker : ?TrackerManipColor = false
    @editable UseStatCreator : ?StatCreatorManipColor = false
    @editable UseDataIndicator : ?DataIndicatorManipColor = false

#Manipulator that allows for the switch to effect the colors
TT_OnColorVis<localizes>:message = "Whether the color is visible if the switch is on"
TT_OffColorVis<localizes>:message = "Whether the color is visible if the switch is off"
SwitchManipColor := class<concrete>():
    @editable OnColor : color = color{}
    @editable OffColor : color = color{}
    @editable{ToolTip := TT_OnColorVis} OnVisibility : logic = true
    @editable{ToolTip := TT_OffColorVis} OffVisibility : logic = true

#Manipulator that allows for a tracker to effect the color and opacity
TrackerManipColor:= class<concrete>():
    @editable TrackerLevels : []ColorTrackerLevel = array{}

#Manipulator that allows for a stat creator to effect the color and opacity
StatCreatorManipColor := class<concrete>():
    @editable StatCreatorLevels : []ColorTrackerLevel = array{}

#Different levels used by the tracker to change color and opacity
TT_ColorIsVisible<localizes>:message = "Whether the color is visible if this level is active"
ColorTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable Color : color = color{}
    @editable Opacity : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0
    @editable{ToolTip := TT_ColorIsVisible} IsVisible : logic = true




#Texture Widget Classes ------------------------------------------------------------------------------------------------------


#Image Widget Class
CreatorImageWidget := class<concrete>():
    @editable ImageTexture : texture = MasterAssets.Placeholder
    @editable ImageTint : color = White
    @editable Manipulator : ?ImageWidgetManipulator = false

    #Add Images Here
    #======================================================================================================================================================
    var AllImages : []texture = array{}
    #======================================================================================================================================================

    #Creates and returns an image widget
    GetNewCreatorWidget(Agent:agent, RM : Resource_Manager) : texture_block =
        var IW : texture_block = texture_block{DefaultImage := ImageTexture , DefaultTint := ImageTint}
        if(Manip := Manipulator?):
            #Changes the image based on different manipulators
            if(SwitchSettings := Manip.UseSwitch?):
                if(Manip.CheckSwitch.GetCurrentState[Agent]):
                    IW.SetImage(SwitchSettings.OnImageTexture)
                    SetWidgetVisibility(IW, SwitchSettings.OnVisibility)
                else:
                    IW.SetImage(SwitchSettings.OffImageTexture)
                    SetWidgetVisibility(IW, SwitchSettings.OffVisibility)
            if(TrackerSettings := Manip.UseTracker?):
                SetDynamicManipImage(RM, Agent, IW, Manip.CheckedTracker.GetValue(Agent), TrackerSettings.TrackerLevels)

            if(StatCreatorSettings := Manip.UseStatCreator?, DeviceValue := Manip.CheckedStatCreator.GetValue[Agent]):
                SetDynamicManipImage(RM, Agent, IW, DeviceValue, StatCreatorSettings.StatCreatorLevels)

            if(Levels := Manip.UseDataIndicator?):
                SetIndicatorManipImage(RM, Manip.CheckedDataIndicator, Agent, IW, Levels.DataIndicatorLevels)

            
        return IW


    SetDynamicManipImage(RM : Resource_Manager, Agent : agent, IW : texture_block, Value : int, Levels : []ImageTrackerLevel):void=
        TrackerAmount := Value * 1.0
        for(TL : Levels):
            CompareValue := TL.GetValue(Agent, RM) * 1.0
            NewImage := TL.ImageTexture
            if(TL.CheckType = Checktype.EqualTo):
                if(TrackerAmount = CompareValue):

                    IW.SetImage(NewImage)
                    IW.SetTint(TL.ImageTint)
                    SetWidgetVisibility(IW, TL.IsVisible)
            else if(TL.CheckType = Checktype.GreaterThan):
                if(TrackerAmount > CompareValue):
                    IW.SetImage(NewImage)
                    IW.SetTint(TL.ImageTint)
                    SetWidgetVisibility(IW, TL.IsVisible)

            else if(TL.CheckType = Checktype.LessThan):
                if(TrackerAmount < CompareValue):
                    IW.SetImage(NewImage)
                    IW.SetTint(TL.ImageTint)
                    SetWidgetVisibility(IW, TL.IsVisible)


    SetIndicatorManipImage(RM : Resource_Manager, Identifier : string, Agent : agent, IW : texture_block, IndicatorLevels : []ImageTrackerLevel):void=
        if(DI := Identifier.FetchIndicator[RM, Agent]):
            Value := DI.GetNumberValue()
            for(DL : IndicatorLevels):
                CompareValue := DL.GetValue(Agent, RM) * 1.0
                NewImage := DL.ImageTexture
                if(DL.CheckType = Checktype.EqualTo):
                    if(Value = CompareValue):
                        IW.SetImage(NewImage)
                        IW.SetTint(DL.ImageTint)
                        SetWidgetVisibility(IW, DL.IsVisible)

                else if(DL.CheckType = Checktype.GreaterThan):
                    if(Value > CompareValue):
                        IW.SetImage(NewImage)
                        IW.SetTint(DL.ImageTint)
                        SetWidgetVisibility(IW, DL.IsVisible)

                else if(DL.CheckType = Checktype.LessThan):
                    if(Value < CompareValue):
                        IW.SetImage(NewImage)
                        IW.SetTint(DL.ImageTint)
                        SetWidgetVisibility(IW, DL.IsVisible)
                        
                        
                        
                        
                        



#Widget manipulator for image widget
ImageWidgetManipulator := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipImage = false
    @editable UseTracker : ?TrackerManipImage = false
    @editable UseStatCreator : ?StatCreatorManipImage = false
    @editable UseDataIndicator : ?DataIndicatorManipImage = false

#Manipulator allowing a switch to effect the texture widget
TT_OnImgVis<localizes>:message = "determines if the image is visible if the switch is on"
TT_OffImgVis<localizes>:message = "determines if the image is visible if the switch is off"
SwitchManipImage:= class<concrete>():
    @editable OnImageTexture : texture = MasterAssets.Placeholder
    @editable OffImageTexture : texture = MasterAssets.Placeholder
    @editable{ToolTip := TT_OnImgVis} OnVisibility : logic = true
    @editable{ToolTip := TT_OffImgVis} OffVisibility : logic = true

#Manipulator allowing tracker to effect the texture widget
TrackerManipImage:= class<concrete>():
    @editable TrackerLevels : []ImageTrackerLevel = array{}

#Manipulator allowing a stat creator to effect the texture widget
StatCreatorManipImage:= class<concrete>():
    @editable StatCreatorLevels : []ImageTrackerLevel = array{}

#Different levels used by the tracker to change the image and tint
TT_ImageIsVisible<localizes>:message = "Whether the image is visible if this level is active"
ImageTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable ImageTexture : texture = MasterAssets.Placeholder
    @editable ImageTint : color = White
    @editable{ToolTip := TT_ImageIsVisible} IsVisible : logic = true



#Base Widget Classes ------------------------------------------------------------------------------------------------------


#Base class for a widget manipulator
WidgetManipulator := class<concrete>():
    @editable CheckSwitch : switch_device = switch_device{}
    @editable CheckedTracker : tracker_device = tracker_device{}
    @editable CheckedStatCreator : stat_creator_device = stat_creator_device{}
    @editable CheckedDataIndicator : string = "" # The ResourceName of the BaseDataIndicator

#Class used to add a type of widget
AddWidget:= class<concrete>():
    @editable Position : CanvasPosition = CanvasPosition{}
    @editable Button : ?CreatorButtonWidget = false
    @editable Text : ?CreatorTextWidget = false
    @editable Image : ?CreatorImageWidget = false
    @editable Color : ?CreatorColorWidget = false
    @editable WidgetAnimation : ?WidgetAnimationSettings = false
    @editable ExitAnimation : ?ExitAnimationSettings = false
    @editable AddDelay : ?float = false

#Base class for tracker levels
BaseTrackerLevel := class<concrete>():
    @editable Value : int = 0
    @editable TrackerValue : ?tracker_device = false
    @editable StatCreatorValue : ?stat_creator_device = false
    @editable DataIndicatorValue : ?string = false
    @editable CheckType : Checktype = Checktype.EqualTo

    GetValue(Agent : agent, RM : Resource_Manager):float=
        if(SC := StatCreatorValue?, FinalValue := SC.GetValue[Agent]):
            return FinalValue * 1.0
        else if(TV := TrackerValue?):
            return TV.GetValue(Agent) * 1.0
        else if(DI := DataIndicatorValue?.FetchIndicator[RM, Agent]):
            return DI.GetNumberValue()
        else:
            return Value * 1.0



BaseStatCreatorLevel := class<concrete>():
    @editable Value : int = 0
    @editable CheckType : Checktype = Checktype.EqualTo

#Different ways to check a tracker for each tracker level
Checktype := enum:
    EqualTo
    GreaterThan
    LessThan


# Insert Classes ------------------------------------------------------------------------------------------------------


#Class used to identify and add inserts
AddInster := class<concrete>():
    @editable Identifier : string = ""
    @editable InsertManipulator : ?InsertManipulators = false
    @editable InsertPosition : CanvasPosition = CanvasPosition{}
    @editable InsertAnimation : ?WidgetAnimationSettings = false
    @editable InsertHideAnimation : ?ExitAnimationSettings = false
    @editable InsertHide : ?InsertHideSettings = false
    @editable AddDelay : ?float = false

TT_ShouldSave<localizes>:message = "if true, this insert will be re-added every time the page is shown, until it is removed"
TT_OneTimeInsert<localizes>:message = "if true, this insert can only be added once to the page"
SaveableInsert := class<concrete>(AddInster):
    @editable{ToolTip := TT_ShouldSave} ShouldSave : logic = false
    @editable{ToolTip := TT_OneTimeInsert} OneTimeInsert : logic = false

InsertManipulators := class<concrete>(WidgetManipulator):
    @editable UseSwitch : ?SwitchManipInsert = false
    @editable UseTracker : ?TrackerManipInsert = false
    @editable UseStatCreator : ?StatCreatorManipInsert = false
    @editable UseDataIndicator : ?DataIndicatorManipInsert = false

TT_OnInsert<localizes>:message = "The identifier of the insert to addd if the switch is on"
TT_OffInsert<localizes>:message = "The identifier of the insert to addd if the switch is off"
TT_OnVisibility<localizes>:message = "Whether the insert is visible if the switch is on"
TT_OffVisibility<localizes>:message = "Whether the insert is visible if the switch is off"
SwitchManipInsert := class<concrete>():
    @editable{ToolTip := TT_OnInsert} OnInsert : string = ""
    @editable{ToolTip := TT_OffInsert} OffInsert : string = ""
    @editable{ToolTip := TT_OnVisibility} OnVisibility : logic = true
    @editable{ToolTip := TT_OffVisibility} OffVisibility : logic = true

TrackerManipInsert := class<concrete>():
    @editable TrackerLevels : []InsertTrackerLevel = array{}

StatCreatorManipInsert := class<concrete>():
    @editable StatCreatorLevels : []InsertTrackerLevel = array{}

# Manipulator allowing Data Indicator to effect the insert
DataIndicatorManipInsert := class<concrete>():
    @editable DataIndicatorLevels : []DataIndicatorInsertLevel = array{}

TT_Insert<localizes>:message = "The identifier of the insert to addd if this level is active"
TT_IsVisibleInsert<localizes>:message = "Whether the insert is visible if this level is active"
InsertTrackerLevel := class<concrete>(BaseTrackerLevel):
    @editable{ToolTip := TT_Insert} Insert : string = ""
    @editable{ToolTip := TT_IsVisibleInsert} IsVisible : logic = true

# Data Indicator level for inserts
DataIndicatorInsertLevel := class<concrete>(BaseTrackerLevel):
    @editable Insert : string = "" # The insert identifier to potentially use
    @editable IsVisible : logic = true # Visibility if this level matches
    

#Collections of different inserts that can be added to pages
TT_CustomInserts<localizes>:message = "Custom widget inserts that can be added to pages"
TT_ProgressBarInserts<localizes>:message = "Progress bar inserts that can be added to pages"
TT_TimerInserts<localizes>:message = "Timer inserts that can be added to pages"
InsertTypes := class<concrete>():
    @editable{ToolTip := TT_CustomInserts} CustomInserts : []UIInsert = array{}
    @editable{ToolTip := TT_ProgressBarInserts} ProgressBarInserts : []PBInsert = array{}
    @editable{ToolTip := TT_TimerInserts} TimerInserts : []TimerInsert = array{}

TT_InsertHide_HideDuration<localizes>:message = "How long to wait after adding the insert before hiding it"
InsertHideSettings := class<concrete>():
    @editable{ToolTip := TT_InsertHide_HideDuration} HideAfterDuration : float = 0.0

    HideInsert(MainCanvas : canvas, InsertCanvas : canvas)<suspends>:void=
        Sleep(HideAfterDuration)
        InsertCanvas.SetVisibility(widget_visibility.Collapsed)
        MainCanvas.RemoveWidget(InsertCanvas)


#Class for each insert
UIInsert := class<concrete>():
    @editable Identifier : string = ""
    @editable Widgets : []AddWidget = array{}
    
    #Creates and returns a canvas for this insert
    GetInsert(Collection : UICollection, CurrentCanvas : canvas ,Agent:agent , Page : UIPage, RM : Resource_Manager, ?NoAnim : logic = false) : tuple(canvas, []AddedWidgetInfo)=
        NewInsert : canvas = canvas{}
        var ControlWidgets : []AddedWidgetInfo = array{} #Holds references to all control widgets
        for(Widget : Widgets):
            if(BW := Widget.Button?):
                ClickButton := BW.GetNewCreatorWidget(Agent, RM)
                set ControlWidgets += array{AddedWidgetInfo{Widget := ClickButton,ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}
                NewInsert.AddWidget(Widget.Position.MakeCanvasSlot(ClickButton,false))
                spawn{Page.MainUICollection.ButtonWait(ClickButton,BW, Page)}

                if(ButtonManips := BW.ButtonManipulator?):
                    if(ButtonManips.UseSwitch?, SwitchDevice := ButtonManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(Page.SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(Page.SwitchHandleEventSub)

                        Page.AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})
                        

                    if(ButtonManips.UseStatCreator?, StatDevice := ButtonManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(Page.StatCreatorHandleEventSub)

                        Page.AddCollectionSub(Agent, array{StatSub})

                    if(ButtonManips.UseDataIndicator?, DI := ButtonManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        DataSub := DI.Subscribe(Page.DataIndicatorHandleEventSub)

                        Page.AddCustomCollectionSub(Agent, array{DataSub})

                if(TextManips := BW.TextManipulator?):
                    if(TextManips.UseSwitch?, SwitchDevice := TextManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(Page.SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(Page.SwitchHandleEventSub)

                        Page.AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(TextManips.UseStatCreator?, StatDevice := TextManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(Page.StatCreatorHandleEventSub)

                        Page.AddCollectionSub(Agent, array{StatSub})

                    if(TextManips.UseDataIndicator?, DI := TextManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        DataSub := DI.Subscribe(Page.DataIndicatorHandleEventSub)

                        Page.AddCustomCollectionSub(Agent, array{DataSub})

                if(AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(Collection , CurrentCanvas ,Widget.Position , ClickButton, NewInsert , Agent)}}

            if(TW := Widget.Text?):
                NewWidget := TW.GetNewCreatorWidget(Agent, RM, ?NoAnim := NoAnim)
                set ControlWidgets += array{AddedWidgetInfo{Widget := NewWidget,ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}
                NewInsert.AddWidget(Widget.Position.MakeCanvasSlot(NewWidget,false))

                if(TextManips := TW.Manipulator?):
                    if(TextManips.UseSwitch?, SwitchDevice := TextManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(Page.SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(Page.SwitchHandleEventSub)

                        Page.AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})


                    if(TextManips.UseStatCreator?, StatDevice := TextManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(Page.StatCreatorHandleEventSub)


                        Page.AddCollectionSub(Agent, array{StatSub})

                    if(TextManips.UseDataIndicator?, DI := TextManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        DataSub := DI.Subscribe(Page.DataIndicatorHandleEventSub)

                        Page.AddCustomCollectionSub(Agent, array{DataSub})

                if(AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(Collection , CurrentCanvas ,Widget.Position , NewWidget, NewInsert , Agent)}}


            if(IW := Widget.Image?):
                NewWidget := IW.GetNewCreatorWidget(Agent, RM)
                set ControlWidgets += array{AddedWidgetInfo{Widget := NewWidget,ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}
                NewInsert.AddWidget(Widget.Position.MakeCanvasSlot(NewWidget,false))

                if(ImageManips := IW.Manipulator?):
                    if(ImageManips.UseSwitch?, SwitchDevice := ImageManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(Page.SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(Page.SwitchHandleEventSub)

                        Page.AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})


                    if(ImageManips.UseStatCreator?, StatDevice := ImageManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(Page.StatCreatorHandleEventSub)


                        Page.AddCollectionSub(Agent, array{StatSub})

                    if(ImageManips.UseDataIndicator?, DI := ImageManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        DataSub := DI.Subscribe(Page.DataIndicatorHandleEventSub)

                        Page.AddCustomCollectionSub(Agent, array{DataSub})
                
                if(AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(Collection , CurrentCanvas ,Widget.Position , NewWidget, NewInsert , Agent)}}
            if(CW := Widget.Color?):

                NewWidget := CW.GetNewCreatorWidget(Agent, RM)
                set ControlWidgets += array{AddedWidgetInfo{Widget := NewWidget,ExitAnimation := Widget.ExitAnimation, WidgetPosition := CalculatePositionAfterAnimation(Widget.Position, Widget.WidgetAnimation)}}
                NewInsert.AddWidget(Widget.Position.MakeCanvasSlot(NewWidget,false))

                if(ColorManips := CW.Manipulator?):
                    if(ColorManips.UseSwitch?, SwitchDevice := ColorManips.CheckSwitch):
                        SwitchOnSub := SwitchDevice.TurnedOnEvent.Subscribe(Page.SwitchHandleEventSub)
                        SwitchOffSub := SwitchDevice.TurnedOffEvent.Subscribe(Page.SwitchHandleEventSub)


                        Page.AddCollectionSub(Agent, array{SwitchOnSub, SwitchOffSub})

                    if(ColorManips.UseStatCreator?, StatDevice := ColorManips.CheckedStatCreator):
                        StatSub := StatDevice.ValueChangedEvent.Subscribe(Page.StatCreatorHandleEventSub)



                        Page.AddCollectionSub(Agent, array{StatSub})

                    if(ColorManips.UseDataIndicator?, DI := ColorManips.CheckedDataIndicator.FetchIndicator[RM, Agent]):
                        DataSub := DI.Subscribe(Page.DataIndicatorHandleEventSub)

                        Page.AddCustomCollectionSub(Agent, array{DataSub})

                if(AnimationSettings := Widget.WidgetAnimation?){spawn{AnimationSettings.HandleAnimation(Collection , CurrentCanvas ,Widget.Position , NewWidget, NewInsert , Agent)}}


        return (NewInsert, ControlWidgets)

#Class for a premade progress bar insert
PBInsert := class<concrete>():
    @editable Identifier : string = ""
    @editable Tracker : ?tracker_device = false
    @editable StatCreator : ?stat_creator_device = false
    @editable Levels : []PBLevel = array{}
    @editable Bars : PBBar = PBBar{}
    @editable HideSettings : ?InsertHideSettings = false

    #Creates and returns a canvas for this insert
    GetInsert(Agent:agent , Page : UIPage) : ?tuple(canvas, color_block)=
        NewInsert : canvas = canvas{}
        #Handles if color blocks are selected
        if(ColorSettings := Bars.UseColors?):
            BackWid := ColorSettings.BackgroundBar.GetNewWidget()
            ProgWid := ColorSettings.ColorProgressBar.GetNewWidget()
            BarStackbox : stack_box = stack_box{Orientation := orientation.Horizontal}
            var PBScaler : color_block = color_block{DefaultOpacity := 0.0}

            BarStackbox.AddWidget(stack_box_slot{Widget := ProgWid , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill, Distribution := option{1.0}})
            BarStackbox.AddWidget(stack_box_slot{Widget := PBScaler , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
            NewInsert.AddWidget(ColorSettings.BackgroundBar.Position.MakeCanvasSlot(BackWid,false))
            NewInsert.AddWidget(ColorSettings.ColorProgressBar.Position.MakeCanvasSlot(BarStackbox,false))

            PL := GetLevel(Agent)
            PlayerValue := GetPlayerValue(Agent)

            PlayersLevel := PL(0)
            PlayerLevelIDX := PL(1)

            var NextLevelGoal : int = 0
            if(NewLVGoal := Levels[PlayerLevelIDX + 1].GoalValue){set NextLevelGoal = NewLVGoal}

            BarPercentage := ((PlayerValue * 1.0) - PlayersLevel.GoalValue * 1.0) / ((NextLevelGoal * 1.0) - PlayersLevel.GoalValue * 1.0)
            NewBarAmount := ColorSettings.ColorProgressBar.Position.Right - (ColorSettings.ColorProgressBar.Position.Right * BarPercentage)
            PBScaler.SetDesiredSize(vector2{X:= NewBarAmount, Y:= 0.0})
            if(NextLevelGoal = 0){PBScaler.SetDesiredSize(vector2{X:= 0.0, Y:= 0.0})}
            return option{(NewInsert, PBScaler)}
                
        #Handles if custom images are selected
        else if(ImageSettings := Bars.UseImages?):
            BackWid := ImageSettings.BackgroundBar.GetNewWidget()
            ProgWid := ImageSettings.ImageProgressBar.GetNewWidget()
            BarStackbox : stack_box = stack_box{Orientation := orientation.Horizontal}
            var PBScaler : color_block = color_block{DefaultOpacity := 0.0}

            BarStackbox.AddWidget(stack_box_slot{Widget := ProgWid , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill, Distribution := option{1.0}})
            BarStackbox.AddWidget(stack_box_slot{Widget := PBScaler , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
            NewInsert.AddWidget(ImageSettings.BackgroundBar.Position.MakeCanvasSlot(BackWid,false))
            NewInsert.AddWidget(ImageSettings.ImageProgressBar.Position.MakeCanvasSlot(BarStackbox,false))

            PL := GetLevel(Agent)
            PlayerValue := GetPlayerValue(Agent)
            PlayersLevel := PL(0)
            PlayerLevelIDX := PL(1)
            
            var NextLevelGoal : int = 0
            if(NewLVGoal := Levels[PlayerLevelIDX + 1].GoalValue){set NextLevelGoal = NewLVGoal}

            BarPercentage := ((PlayerValue * 1.0) - PlayersLevel.GoalValue * 1.0) / ((NextLevelGoal * 1.0) - PlayersLevel.GoalValue * 1.0)
            NewBarAmount := ImageSettings.ImageProgressBar.Position.Right - (ImageSettings.ImageProgressBar.Position.Right * BarPercentage)
            PBScaler.SetDesiredSize(vector2{X:= NewBarAmount, Y:= 0.0})
            if(NextLevelGoal = 0){PBScaler.SetDesiredSize(vector2{X:= 0.0, Y:= 0.0})}
            return option{(NewInsert, PBScaler)}

        return false


    GetPlayerValue(Agent : agent):int=
        var PlayerValue : int = 0
        if(TrackerSettings := Tracker?):
            set PlayerValue = TrackerSettings.GetValue(Agent)
        else if:
            StatCreatorSettings := StatCreator?
            NewValue := StatCreatorSettings.GetValue[Agent]
            set PlayerValue = NewValue

        return PlayerValue

    #Gets the current tracker level of the player
    GetLevel(Agent:agent) : tuple(PBLevel , int)=
        PlayerValue := GetPlayerValue(Agent)
        var NewLevel : PBLevel = PBLevel{}
        var LevelIDX : int = 0
        for(idx -> L : Levels):
            if(PlayerValue >= L.GoalValue):
                set NewLevel = L
                set LevelIDX = idx
        return (NewLevel , LevelIDX)

    #Gets the percentage of the progress bar filled
    GetBarValue(Agent:agent) : float=
        if(ColorSettings := Bars.UseColors?):
            PL := GetLevel(Agent)
            PlayerValue := GetPlayerValue(Agent)
            PlayersLevel := PL(0)
            PlayerLevelIDX := PL(1)

            var NextLevelGoal : int = 0
            if(NewLVGoal := Levels[PlayerLevelIDX + 1].GoalValue){set NextLevelGoal = NewLVGoal}

            var BarPercentage : float = ((PlayerValue * 1.0) - PlayersLevel.GoalValue * 1.0) / ((NextLevelGoal * 1.0) - PlayersLevel.GoalValue * 1.0)
            if(NextLevelGoal = 0){set BarPercentage = 0.0}
            return BarPercentage
        else if(ImageSettings := Bars.UseImages?):
            PL := GetLevel(Agent)
            PlayerValue := GetPlayerValue(Agent)
            PlayersLevel := PL(0)
            PlayerLevelIDX := PL(1)
            
            var NextLevelGoal : int = 0
            if(NewLVGoal := Levels[PlayerLevelIDX + 1].GoalValue){set NextLevelGoal = NewLVGoal}

            BarPercentage := ((PlayerValue * 1.0) - PlayersLevel.GoalValue * 1.0) / ((NextLevelGoal * 1.0) - PlayersLevel.GoalValue * 1.0)
            var NewBarAmount : float = ImageSettings.ImageProgressBar.Position.Right - (ImageSettings.ImageProgressBar.Position.Right * BarPercentage)
            if(NextLevelGoal = 0){set NewBarAmount = 0.0}
            return NewBarAmount

        return 0.0

#Class used to add a Progress Bar Insert
PBBar := class<concrete>():
    @editable UseColors : ?PBColors = false
    @editable UseImages : ?PBImages = false

#Different options for progress bar colors
PBColors := class<concrete>():
    @editable BackgroundBar : PBColorBar = PBColorBar{}
    @editable ColorProgressBar : PBColorBar = PBColorBar{}

#Option for if color bar is selected
PBColorBar := class<concrete>(BaseColorWidget):
    @editable Position : CanvasPosition = CanvasPosition{}

#Different options for progress bar custom images
PBImages := class<concrete>():
    @editable BackgroundBar : PBImageBar = PBImageBar{}
    @editable ImageProgressBar : PBImageBar = PBImageBar{}

#Option for if custom image bar is selected
PBImageBar := class<concrete>(BaseImageWidget):
    @editable Position : CanvasPosition = CanvasPosition{}

#Level for a progress bar
PBLevel := class<concrete>():
    @editable GoalValue : int = 0

#Class used to add a timer insert
TT_TimerManager<localizes>:message = "The timer manager device"

TimerInsert := class<concrete>():
    @editable Identifier : string = ""
    @editable{ToolTip := TT_TimerManager} TimerManager : ?Timer_Manager = false
    @editable TimerPosition : CanvasPosition = CanvasPosition{}
    @editable TextWidget : BaseTextWidget = BaseTextWidget{}
    @editable HideSettings : ?InsertHideSettings = false


    #Event used to dispose of previous timers
    DisposePreviousTimersEvent : event(player) = event(player){}


    GetTimeText(SecondRemaining : int, TMDisplayType : timer_display_type):string=
        if(TMDisplayType = timer_display_type.H_M_S):
            if:
                Hours := Floor(SecondRemaining / 3600)
                Minutes := Floor(Mod[SecondRemaining, 3600] / 60)
                Seconds := Mod[SecondRemaining, 60]
            then:
                FinalHours := if(Hours < 10){"0{Hours}"} else {"{Hours}"}
                FinalMinutes := if(Minutes < 10){"0{Minutes}"} else {"{Minutes}"}
                FinalSeconds := if(Seconds < 10){"0{Seconds}"} else {"{Seconds}"}
                return "{FinalHours}:{FinalMinutes}:{FinalSeconds}"

        else if(TMDisplayType = timer_display_type.M_S):
            if:
                Minutes := Floor(SecondRemaining / 60)
                Seconds := Mod[SecondRemaining, 60]
            then:
                FinalMinutes := if(Minutes < 10){"0{Minutes}"} else {"{Minutes}"}
                FinalSeconds := if(Seconds < 10){"0{Seconds}"} else {"{Seconds}"}
                return "{FinalMinutes}:{FinalSeconds}"

        DisplaySeconds := if(SecondRemaining < 10){"0{SecondRemaining}"} else {"{SecondRemaining}"}
        return DisplaySeconds


    #Creates and returns a canvas for this insert
    GetInsert(Agent:agent , Page : UIPage):canvas=
        NewInsert : canvas = canvas{}
        TimerTextBlock := TextWidget.GetNewWidget()
        if(TM := TimerManager?):
            PlayerTimers := TM.GetTimersMap()
            if:
                Player := player[Agent]
                PlayerTimer := PlayerTimers[Player] #Gets the player timer
                CurrentTime := PlayerTimer.GetTime[] #Gets the current time of the timer
            then:
                TimerTextBlock.SetText(UIStringToMessage(GetTimeText(CurrentTime, TM.TimerDisplayType))) #Sets the text to the current time
                NewInsert.AddWidget(TimerPosition.MakeCanvasSlot(TimerTextBlock,false)) #Adds the timer text to the insert
                DisposePreviousTimersEvent.Signal(Player) #Signals the event to dispose of previous timers
                spawn{InitTimerListener(Player,PlayerTimer,NewInsert,Page,TimerTextBlock)} #Starts the timer listener
            else:
                Print("Failed to get player timer")
        return NewInsert

    #Listens for events from the timer and updates the timer text
    InitTimerListener(Player : player, PlayerTimer : Timer_Data, InsertCanvas : canvas, Page : UIPage, TimerText : text_block)<suspends>:void=
        if(TM := TimerManager?):
            race:
                block:
                    loop:
                        TickEvent := PlayerTimer.TimerTickEvent.Await() #Waits for a timer tick event
                        if:
                            IntTime := Round[TickEvent]
                        then:
                            TimerText.SetText(UIStringToMessage(GetTimeText(IntTime, TM.TimerDisplayType)))

                block:
                    loop:
                        DisposeEvent := DisposePreviousTimersEvent.Await() #Waits for a dispose event
                        if(DisposeEvent = Player):
                            break

                block:
                    PlayerTimer.TimerCompletedEvent.Await() #Waits for a timer completion event
                    if:
                        PUI := Page.MainUICollection.MainUICreator.PlayersMap[Player] #Gets the player ui
                    then:
                        for(ActiveCollection : PUI.ActiveCollections):
                            if(ActiveCollection.CurrentPageInfo.Page.Identifier = Page.Identifier):
                                ActiveCollection.CurrentPageInfo.PageCanvas.RemoveWidget(InsertCanvas) #Removes the insert canvas from the page


                block:
                    PlayerTimer.TimerCancelledEvent.Await() #Waits for a timer cancellation event
                    if:
                        PUI := Page.MainUICollection.MainUICreator.PlayersMap[Player] #Gets the player ui
                    then:
                        for(ActiveCollection : PUI.ActiveCollections):
                            if(ActiveCollection.CurrentPageInfo.Page.Identifier = Page.Identifier):
                                ActiveCollection.CurrentPageInfo.PageCanvas.RemoveWidget(InsertCanvas) #Removes the insert canvas from the page

                

#Player and Localize Classes ------------------------------------------------------------------------------------------------------


#Localizing Functions
UIAgentToMessage<localizes>(Agent : agent) : message = "{Agent}"
UIStringToMessage<localizes>(String : string) : message = "{String}"
UIIntToMessage<localizes>(IntVal : int) : message = "{IntVal}"


#Data about a widget added to a page
AddedWidgetInfo := class:
    Widget : widget #the widget
    WidgetPosition : CanvasPosition #the position of the widget
    ExitAnimation : ?ExitAnimationSettings = false #the animation to play when the widget is removed


#used to hold reference to each added insert
AddedInsertInfo := class:
    MainCanvas : canvas #the canvas the insert was added to
    InsertIdentifier : string #the identifier of the insert
    var InsertWidget : widget #the main canvas widget of the insert
    MainInsertAdded : ?AddedWidgetInfo = false 
    InsertManip : ?InsertManipulators = false
    ControlWidgets : []AddedWidgetInfo = array{} #list of widgets in the insert that need to be updated


#Class used to hold information about each active collection
PlayerCollectionInfo := class:
    Collection : UICollection #reference to the collection
    var CollectionCanvas : canvas = canvas{} #the canvas of the collection
    var PreviousPage : string = "" #the identifier of the previous page in the collection
    var CurrentPageInfo : PlayerPageInfo = PlayerPageInfo{} #information about the current page in the collection
    var CollectionsSubscriptions : []cancelable = array{}
    var CustomCollectionSubs : []custom_cancelable = array{}


#Class used to hold information about each page
PlayerPageInfo := class:
    Page : UIPage = UIPage{} #reference to the page
    var PageCanvas : canvas = canvas{} #the canvas of the page
    var WidgetTree : []AddedWidgetInfo = array{} #list of all widgets on the page
    var InsertTree : []AddedInsertInfo = array{} #list of all added inserts on the page
    #var SavedInserts : []AddInster = array{}



    GetMaxAnimationTime(IsPageSwitch : logic):float=
        var CurrentKeyFramesDuration : float = 0.0
        var MaxTime : float = 0.0
        for:
            Aw : WidgetTree
            ExitAnim := Aw.ExitAnimation?
        do:
            if(not ExitAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                for:
                    KeyFrame : ExitAnim.KeyFrames
                do:
                    set CurrentKeyFramesDuration += KeyFrame.Time
                if(CurrentKeyFramesDuration > MaxTime){set MaxTime = CurrentKeyFramesDuration}
                set CurrentKeyFramesDuration = 0.0

        for:
            In : InsertTree
            not In.MainInsertAdded?.ExitAnimation?
            ICW : In.ControlWidgets
            ExitAnim := ICW.ExitAnimation?
        do:
            if(not ExitAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                for:
                    KeyFrame : ExitAnim.KeyFrames
                do:
                    set CurrentKeyFramesDuration += KeyFrame.Time
                if(CurrentKeyFramesDuration > MaxTime){set MaxTime = CurrentKeyFramesDuration}
                set CurrentKeyFramesDuration = 0.0

        for:
            In : InsertTree
            InsertHideAnim := In.MainInsertAdded?.ExitAnimation?
        do:
            if(not InsertHideAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                for:
                    KeyFrame : InsertHideAnim.KeyFrames
                do:
                    set CurrentKeyFramesDuration += KeyFrame.Time
                if(CurrentKeyFramesDuration > MaxTime){set MaxTime = CurrentKeyFramesDuration}
                set CurrentKeyFramesDuration = 0.0

        return MaxTime

    PlayExitAnimations(Agent : agent, IsPageSwitch : logic)<suspends>:void=
        MaxDuration := GetMaxAnimationTime(IsPageSwitch)
        if(MaxDuration > 0.0):
            for:
                AW : WidgetTree
                ExitAnim := AW.ExitAnimation?
            do:
                if(not ExitAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                    spawn:
                        ExitAnim.HandleAnimation(Page.MainUICollection , PageCanvas , AW.WidgetPosition , AW.Widget, PageCanvas , Agent)


            for:
                Idx -> In : InsertTree
                not In.MainInsertAdded?.ExitAnimation?
                ICW : In.ControlWidgets
                ExitAnim := ICW.ExitAnimation?
                InCan := canvas[In.InsertWidget]
            do:
                if(not ExitAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                    spawn:
                        ExitAnim.HandleAnimation(Page.MainUICollection , PageCanvas , ICW.WidgetPosition , ICW.Widget, InCan , Agent)

            for:
                In : InsertTree
                MainInsertInfo := In.MainInsertAdded?
                InsertHideAnim := MainInsertInfo.ExitAnimation?
            do:
                if(not InsertHideAnim.PlayOnPageSwitchOnly? or IsPageSwitch?):
                    spawn:
                        InsertHideAnim.HandleAnimation(Page.MainUICollection , PageCanvas , MainInsertInfo.WidgetPosition , MainInsertInfo.Widget, In.MainCanvas , Agent)
            Sleep(MaxDuration + 0.01)



CollectionnSavedInfo := class:
    CollectionIdx : int
    var SavedPage : string  
    var SavedInserts : [string][]AddInster = map{}


#Class that holds values for each player
Player_UIs := class<unique>(): 
    Player : player
    var InputSetting : ?string = false
    var MainUI : ?canvas = false
    var ActiveCollections : []PlayerCollectionInfo = array{} #list of all active collections for the player
    var CollectionSavedInfo : []CollectionnSavedInfo = array{}


    UpdateInsertManipulators(RM : Resource_Manager, Collection : PlayerCollectionInfo):void=
        PageInserts := Collection.CurrentPageInfo.InsertTree
        for:
            Idx -> IN : PageInserts
            InsertManip := IN.InsertManip?
        do:
            UpdateInsertManip(RM, Collection,IN,InsertManip)


    UpdateInsertManip(RM : Resource_Manager, Collection : PlayerCollectionInfo, InsertInfo : AddedInsertInfo, InsertManip : InsertManipulators):void=
        if(SwitchSettings := InsertManip.UseSwitch?):
            if(InsertManip.CheckSwitch.GetCurrentState[Player]):
                SetWidgetVisibility(InsertInfo.InsertWidget,SwitchSettings.OnVisibility)
            else:
                SetWidgetVisibility(InsertInfo.InsertWidget,SwitchSettings.OffVisibility)

        if(TrackerSettings := InsertManip.UseTracker?):
            TrackerValue := InsertManip.CheckedTracker.GetValue(Player) * 1.0
            for(TL : TrackerSettings.TrackerLevels):
                CompareValue := TL.GetValue(Player, RM)
                if(TL.CheckType = Checktype.EqualTo):
                    if(TrackerValue = CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)


                else if(TL.CheckType = Checktype.GreaterThan):
                    if(TrackerValue > CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)


                else if(TL.CheckType = Checktype.LessThan):
                    if(TrackerValue < CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)


        if(StatCreatorSettings := InsertManip.UseStatCreator?, StatCreatorValue := InsertManip.CheckedStatCreator.GetValue[Player] * 1.0):
            for(TL : StatCreatorSettings.StatCreatorLevels):
                CompareValue := TL.GetValue(Player, RM)
                if(TL.CheckType = Checktype.EqualTo):
                    if(StatCreatorValue = CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)


                else if(TL.CheckType = Checktype.GreaterThan):
                    if(StatCreatorValue > CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)


                else if(TL.CheckType = Checktype.LessThan):
                    if(StatCreatorValue < CompareValue):
                        SetWidgetVisibility(InsertInfo.InsertWidget,TL.IsVisible)







    #matches widgets from the current tree to the new tree
    RebuildWidgetTree(CurrentWidgetTree : []AddedWidgetInfo, NewWidgetTree : []AddedWidgetInfo):void=
        
        for:
            Index -> NW : NewWidgetTree
            CW := CurrentWidgetTree[Index]
        do:
            Print("Rebuilding Widget Tree")
            UpdateWidget(CW.Widget,NW.Widget) #Updates the widget if the types match



    # Rebuilds the insert tree by matching the current inserts to the new inserts
    RebuildInsertTree(RM : Resource_Manager, PlayerUIPage : PlayerPageInfo):void=
        PageInserts := PlayerUIPage.Page.AllInserts
        for:
            InsertItem : PlayerUIPage.InsertTree
        do:
            for(AllIn : PageInserts.CustomInserts): #Handles updating custom inserts
                var InsertIdToUse : string = InsertItem.InsertIdentifier
                if(InsertItem.InsertManip?):
                    NewInsertIdToUse := GetInsertManipIdentifier(RM, Player, InsertItem.InsertManip)
                    set InsertIdToUse = NewInsertIdToUse

                if(AllIn.Identifier = InsertIdToUse):
                    CurrentWidgets := InsertItem.ControlWidgets
                    InsertData := AllIn.GetInsert(UICollection{}, canvas{},Player,PlayerUIPage.Page, RM, ?NoAnim := true) #Gets the insert data
                    for:
                        Index -> IW : InsertData(1)
                        CW := CurrentWidgets[Index]
                    do:
                        Print("Rebuilding Insert Tree")
                        UpdateWidget(CW.Widget,IW.Widget)

            for(PBIn : PageInserts.ProgressBarInserts): #Handles updating progress bars
                if(PBIn.Identifier = InsertItem.InsertIdentifier, CurrentWidget := InsertItem.ControlWidgets[0]):
                    
                    if(PBColorBlock := color_block[CurrentWidget.Widget]):
                        NewInsert := PBIn.GetInsert(Player,PlayerUIPage.Page)
                        if(NI := NewInsert?):
                            NewBarSize := NI(1).GetDesiredSize()
                            PBColorBlock.SetDesiredSize(NewBarSize)

                    else:

            for(TimerIn : PageInserts.TimerInserts): #Handles updating timer inserts
                if(TimerIn.Identifier = InsertItem.InsertIdentifier):
                    #Ignore


    #Updates the widget if the types match
    UpdateWidget(CW : widget, NW : widget):void=
        if:
            NewTextBlock := text_block[NW]
            CurrentTextBlock := text_block[CW]
        then:
            CurrentTextBlock.SetText(UIStringToMessage(NewTextBlock.GetText()))
            CurrentTextBlock.SetTextColor(NewTextBlock.GetTextColor())
            CurrentTextBlock.SetVisibility(NewTextBlock.GetVisibility())

        else if:
            NewButton := text_button_base[NW]
            CurrentButton := text_button_base[CW]
        then:
            CurrentButton.SetText(UIStringToMessage(NewButton.GetText()))
            CurrentButton.SetEnabled(NewButton.IsEnabled())
            CurrentButton.SetVisibility(NewButton.GetVisibility())

        else if:
            NewColor := color_block[NW]
            CurrentColor := color_block[CW]
        then:
            CurrentColor.SetColor(NewColor.GetColor())
            CurrentColor.SetOpacity(NewColor.GetOpacity())
            CurrentColor.SetVisibility(NewColor.GetVisibility())

        else if:
            NewImage := texture_block[NW]
            CurrentImage := texture_block[CW]
        then:
            CurrentImage.SetImage(NewImage.GetImage())
            CurrentImage.SetTint(NewImage.GetTint())
            CurrentImage.SetVisibility(NewImage.GetVisibility())

        else:
            Print("TYPE ERROR!!")
            Print(ToDiagnostic(NW)) 
            Print(ToDiagnostic(CW))

    


#Widget Animation Classes ------------------------------------------------------------------------------------------------------
   

#Different settings used to control and manage animations for UI elements
WidgetAnimationSettings := class<concrete>():
    @editable PlayType : Playtype = Playtype.Once
    @editable KeyFrames : []UIAnimationFrame = array{}

    #Plays all of the animations for the widget
    #, ?MaybeInsertData : ?AddedInsertInfo = false)
    HandleAnimation(MainUICollection : UICollection, MainPage : canvas, InitialPosition : CanvasPosition , WidgetToAnimate : widget , ParentWidget : canvas , Agent : agent, ?MaybeInsertData : ?AddedInsertInfo = false, ?StartDelay : ?float = false)<suspends> : void=
        if(SD := StartDelay?):
            Sleep(SD)
        var CurrentPosition : CanvasPosition = InitialPosition
        for(F : KeyFrames):
            CurrentMargin := CurrentPosition.GetMargin(false)
            NewLeft := CurrentMargin.Left + F.DeltaLeft
            NewTop := CurrentMargin.Top + F.DeltaTop
            NewBottom := CurrentMargin.Bottom + F.DeltaBottom
            NewRight := CurrentMargin.Right + F.DeltaRight
            NewMargin := margin{
                Left := NewLeft
                Top := NewTop
                Bottom := NewBottom
                Right := NewRight
            }
            NewPosition := spawn{MoveWidgetPosition(WidgetToAnimate , ParentWidget , CurrentPosition , NewMargin, F.Time)}.Await()
            if(InsertData := MaybeInsertData?):
                set InsertData.InsertWidget = ParentWidget
            set CurrentPosition = NewPosition
                    
        if(PlayType = Playtype.Looping):
            if(PUI := MainUICollection.MainUICreator.PlayersMap[Agent]):
                for:
                    ActiveCollection : PUI.ActiveCollections
                    ActiveCollection.Collection.Idx = MainUICollection.Idx
                    ActiveCollection.CurrentPageInfo.PageCanvas = MainPage
                do:
                    spawn{HandleAnimation(MainUICollection,MainPage,InitialPosition,WidgetToAnimate,ParentWidget,Agent)}

                    
TT_PlayOnPageSwitchOnly<localizes>:message = "Whether the animation should only play when switching pages (if true, exit animations will not play on page close)"
ExitAnimationSettings := class<concrete>(WidgetAnimationSettings):
    @editable{ToolTip := TT_PlayOnPageSwitchOnly} PlayOnPageSwitchOnly : logic = false

#Different ways an animation can play
Playtype := enum:
    Once
    Looping

#Class used to set different keyframes for animations
UIAnimationFrame := class<concrete>():
    @editable DeltaLeft : float = 0.0
    @editable DeltaTop : float = 0.0
    @editable DeltaRight : float = 0.0
    @editable DeltaBottom : float = 0.0
    @editable Time : float = 0.0


DelayedWidgetRemove(ParentCanvas : canvas, Widget : widget, Delay : float)<suspends>:void=
    Sleep(Delay)
    Widget.SetVisibility(widget_visibility.Collapsed)
    ParentCanvas.RemoveWidget(Widget)

GetAnimDuration(Anim : WidgetAnimationSettings):float=
    var CurrentKeyFramesDuration : float = 0.0
    for:
        KF : Anim.KeyFrames
    do:
        set CurrentKeyFramesDuration += KF.Time
    return CurrentKeyFramesDuration



SetWidgetVisibility(Widget : widget, Visibility : logic):void=
    GetVisibility := Widget.GetVisibility()
    CurrentVis := if(GetVisibility = widget_visibility.Visible){true}else{false}
    TargetVis := if(Visibility?){widget_visibility.Visible}else{widget_visibility.Hidden}
    if(CurrentVis <> Visibility):
        Widget.SetVisibility(TargetVis)

PlayMainPageAnimation(Agent : agent, ActiveCollection : PlayerCollectionInfo, IsPageSwitch : logic)<suspends>:void=
    CurrentPageAnimations := ActiveCollection.CurrentPageInfo.Page.PageExitAnimation
    if(PA := CurrentPageAnimations?):
        if(not PA.PlayOnPageSwitchOnly? or IsPageSwitch?):
            PagePos := ActiveCollection.CurrentPageInfo.Page.PagePosition
            CurrentPositon := if(Anim := ActiveCollection.CurrentPageInfo.Page.PageAnimation?){CalculatePositionAfterAnimation(PagePos,option{Anim})}else{PagePos}
            var WaitDuration : float = 0.0
            for:
                KF : PA.KeyFrames
            do:
                set WaitDuration += KF.Time
            #sync:
            PA.HandleAnimation(ActiveCollection.Collection , ActiveCollection.CurrentPageInfo.PageCanvas ,CurrentPositon , ActiveCollection.CurrentPageInfo.PageCanvas, ActiveCollection.CollectionCanvas, Agent)
                #Sleep(WaitDuration)

    else:
        CurrentPage := ActiveCollection.CurrentPageInfo
        CurrentPage.PlayExitAnimations(Agent, IsPageSwitch)


StartAddDelay(Agent : agent, Delay : float, Widget : widget)<suspends>:void=
    Sleep(Delay)
    Widget.SetVisibility(widget_visibility.Visible)


CalculatePositionAfterAnimation(CurrentPosition : CanvasPosition, WidgetAnimation : ?WidgetAnimationSettings)<transacts>:CanvasPosition=
    var FinalTop : float = CurrentPosition.Top
    var FinalLeft : float = CurrentPosition.Left
    var FinalRight : float = CurrentPosition.Right
    var FinalBottom : float = CurrentPosition.Bottom
    if(WA := WidgetAnimation?):
        for:
            KF : WA.KeyFrames
        do:
            set FinalLeft += KF.DeltaLeft
            set FinalTop += KF.DeltaTop
            set FinalRight += KF.DeltaRight
            set FinalBottom += KF.DeltaBottom
        return CanvasPosition:
            AnchorX := CurrentPosition.AnchorX
            AnchorY := CurrentPosition.AnchorY
            Allignment := CurrentPosition.Allignment
            ZOrder := CurrentPosition.ZOrder
            Left := FinalLeft
            Top := FinalTop
            Right := FinalRight
            Bottom := FinalBottom
    else:
        return CurrentPosition

GetInsertManipIdentifier(RM : Resource_Manager, Player : player, MaybeInsertManip : ?InsertManipulators):string=
    if(InsertManip := MaybeInsertManip?):
        if(SwitchSettings := InsertManip.UseSwitch?):
            if(InsertManip.CheckSwitch.GetCurrentState[Player]):
                if(SwitchSettings.OnInsert.Length > 0){return SwitchSettings.OnInsert}
            else:
                if(SwitchSettings.OffInsert.Length > 0){return SwitchSettings.OffInsert}

        if(TrackerSettings := InsertManip.UseTracker?):
            TrackerValue := InsertManip.CheckedTracker.GetValue(Player) * 1.0
            for(TL : TrackerSettings.TrackerLevels):
                CompareValue := TL.GetValue(Player, RM)
                if(TL.CheckType = Checktype.EqualTo):
                    if(TrackerValue = CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}


                else if(TL.CheckType = Checktype.GreaterThan):
                    if(TrackerValue > CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}


                else if(TL.CheckType = Checktype.LessThan):
                    if(TrackerValue < CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}


        if(StatCreatorSettings := InsertManip.UseStatCreator?, StatCreatorValue := InsertManip.CheckedStatCreator.GetValue[Player] * 1.0):
            for(TL : StatCreatorSettings.StatCreatorLevels):
                CompareValue := TL.GetValue(Player, RM)
                if(TL.CheckType = Checktype.EqualTo):
                    if(StatCreatorValue = CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}


                else if(TL.CheckType = Checktype.GreaterThan):
                    if(StatCreatorValue > CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}


                else if(TL.CheckType = Checktype.LessThan):
                    if(StatCreatorValue < CompareValue):
                        if(TL.Insert.Length > 0){return TL.Insert}
    return ""
                    



GetAffixText(RM : Resource_Manager, Agent : agent, AffixSettings : TextAffixSettings):string=
    if(AffixSettings.ValueManipulator?):
        return AffixSettings.GetAffixText(Agent, RM)
    else:
        return AffixSettings.DefaultValue


EffectSwitchingSettings := class<concrete>():
    @editable MouseAndKeyTrigger : trigger_device = trigger_device{}
    @editable ControllerTrigger : trigger_device = trigger_device{}

# Manipulator allowing Data Indicator to effect button widgets
DataIndicatorManipButton := class<concrete>():
    @editable DataIndicatorLevels : []ButtonTrackerLevel = array{}

# Manipulator allowing Data Indicator to effect text widgets
DataIndicatorManipText := class<concrete>():
    @editable UseDataIndicatorValue : logic = false
    @editable RoundDataIndicatorValue : ?int = false
    @editable DataIndicatorLevels : []TextTrackerLevel = array{}


# Data Indicator Level for Text Affixes
DataIndicatorTextAffixLevel := class<concrete>(BaseTrackerLevel):
    @editable Text : string = "" # Text to use for the affix if this level matches


# Manipulator allowing Data Indicator to effect color widgets
DataIndicatorManipColor := class<concrete>():
    @editable DataIndicatorLevels : []ColorTrackerLevel = array{}

# Data Indicator level for color widgets

# Manipulator allowing Data Indicator to effect image widgets
DataIndicatorManipImage := class<concrete>():
    @editable DataIndicatorLevels : []ImageTrackerLevel = array{}


(InIdentifier : string).FetchIndicator(RM : Resource_Manager, Agent : agent)<decides><transacts>:BaseDataIndicator=
    P := player[Agent]
    RP := RM.PlayersMap[P]
    DI := GetDataIndicator[RP, InIdentifier]
    DI

