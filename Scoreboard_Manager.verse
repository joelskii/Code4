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
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/UI }
using { /Fortnite.com/UI }
using { /Verse.org/Colors }
using { /Verse.org/Assets }
using { /Verse.org/Colors/NamedColors }

#THIS DEVICE CREATES A UI LEADERBOARD THAT DISPLAYS THE PLAYERS IN THE LOBBY ALONG WITH THEIR RANKS AND SCORE

DeviceOption := class<concrete>():

TrackerOption := class<concrete>(DeviceOption):
    @editable TrackerDevice : tracker_device = tracker_device{}

DataIndicatorOption := class<concrete>(DeviceOption):
    @editable DataIndicatorName : string = ""


#Main Creative Device Class
TT_ScoreboardSettings<localizes>:message = "Settings used to control how the leaderboard appears"
TT_DeviceToReadFrom<localizes>:message = "What type of device to read player values from."
TT_DisplayDifferentDevice<localizes>:message = "If enabled, will display values from the chosen device instead of the device that is read from. Will still use the device to read from to determine the order of players."
TT_SortLowToHigh<localizes>:message = "If enabled, will sort the leaderboard from low to high instead of high to low."
UI_Scoreboard_Manager := class(creative_device):
    @editable{ToolTip := TT_ResourceManager} ResourceManager : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_DeviceToReadFrom} DeviceToReadFrom : DeviceOption = DeviceOption{}
    @editable{ToolTip := TT_DisplayDifferentDevice} DisplayDifferentDevices : []DeviceOption = array{}
    @editable{ToolTip := TT_ScoreboardSettings} ScoreboardSettings : CustomUIScoreBoardSetting = CustomUIScoreBoardSetting{}
    @editable{ToolTip := TT_SortLowToHigh} SortLowToHigh : logic = false
    @editable StandaloneTextBlocks : []CanvasTextMessageWidget = array{}

    var PlayerScoreboardMap : [player]Custom_UI_Scoreboard = map{}

    #Initializes players whenver they initially join
    OnBegin<override>()<suspends>:void=
        if(ScoreboardSettings.AlwaysDisplayPersonalScore?):
            if:
                var NewNum : int = ScoreboardSettings.MaximumDisplayedPlayers
                set NewNum += 1
                ConvertedNum := type{_X : int where _X >= 1, _X <= 10}[NewNum]
            then:
                set ScoreboardSettings.MaximumDisplayedPlayers = ConvertedNum
                Print("{ScoreboardSettings.MaximumDisplayedPlayers}")

        for(Player:GetPlayspace().GetPlayers()){InitiatePlayerScoreboard(Player)}
        GetPlayspace().PlayerAddedEvent().Subscribe(InitiatePlayerScoreboard)
        GetPlayspace().PlayerRemovedEvent().Subscribe(RemovePlayerFromScoreboards)
    
    #Creates a new scoreboard and initializes it for a player
    InitiatePlayerScoreboard(Agent:agent) : void=
        if(Player := player[Agent]):
            if(PlayerExists := PlayerScoreboardMap[Player]):

            else:
                NewUIScoreboard := Custom_UI_Scoreboard{ScoreboardManager := Self, ScoreboardSettings := ScoreboardSettings}
                if(set PlayerScoreboardMap[Player] = NewUIScoreboard){}
                NewUIScoreboard.Initialize(Agent)

    #Removes players from scoreboard map whenever they leave to clean up
    RemovePlayerFromScoreboards(Agent:agent) : void=
        if(Player := player[Agent],NewPlayerScoreboardMap := PlayerScoreboardMap.WithRemovedKey(Player)?):
            set PlayerScoreboardMap = NewPlayerScoreboardMap

#Class that holds the different widgets in each scoreboard slot
SB_Extra_Slot_Widgets := class():
    MainCanvas : canvas
    PositionTextBlock : text_block
    NameTextBlock : text_block
    ScoreTextBlock : text_block
    NewValueTextBlocks : [text_block]int

#Class that holds both a player and a value for sorting
PlayerWithValue := class():
    Player : player
    Value : float

#Class created and added to each player. Holds all the UI elements.
Custom_UI_Scoreboard := class():
    var ScoreboardManager : UI_Scoreboard_Manager = UI_Scoreboard_Manager{}
    var ScoreboardSettings : CustomUIScoreBoardSetting = CustomUIScoreBoardSetting{}
    var UIScoreboardStackbox : stack_box = stack_box{Orientation := orientation.Vertical}
    var AllCustomCanvas : []SB_Extra_Slot_Widgets = array{}

    #Put Background Image Here (Will be used if custom image is enabled)
    #===================================================================================================================================
    SBBackgroundImage : texture = MasterAssets.Placeholder
    #===================================================================================================================================

    #Initializes this class
    Initialize(Agent:agent) : void=
        AddUI(Agent)
        spawn{InitializeStackBox()}
        spawn{UpdateUI(Agent)}

        #Adds the key UI elements to the player. Includes the main stackbox and the background.
    AddUI(Agent : agent) : void=
        if(Player := player[Agent] , PlayerUI := GetPlayerUI[Player]):
            NewCanvas : canvas = canvas{}
            NewCanvas.AddWidget(ScoreboardSettings.MainScoreboardPosition.MakeCanvasSlot(UIScoreboardStackbox, false))
            BSet := ScoreboardSettings.ScoreboardBackgroundSettings.GetNewWidget()
            NewCanvas.AddWidget(ScoreboardSettings.ScoreboardBackgroundSettings.Position.MakeCanvasSlot(BSet, false))
            
            # Add standalone text blocks
            for(TextWidget : ScoreboardManager.StandaloneTextBlocks):
                NewTextBlock := TextWidget.GetNewWidget()
                NewCanvas.AddWidget(TextWidget.Position.MakeCanvasSlot(NewTextBlock, false))
            
            PlayerUI.AddWidget(NewCanvas)

    #Initializes the stackbox, adding all of the slots and saving them into an array
    InitializeStackBox()<suspends> : void=
        Sleep(0.0)
        var SpacingAmount : float = 0.0
        for(idx := 1..ScoreboardSettings.MaximumDisplayedPlayers):
            NC := GetNewCanvas()
            if(idx <> 0):
                set SpacingAmount = ScoreboardSettings.ScoreboardSlotSettings.Spacing
            UIScoreboardStackbox.AddWidget(stack_box_slot:
                Widget := NC(0)
                HorizontalAlignment := horizontal_alignment.Fill
                VerticalAlignment := vertical_alignment.Top
                Padding := margin{Top := SpacingAmount}
            )
            set AllCustomCanvas += array{SB_Extra_Slot_Widgets{
                MainCanvas := NC(0)
                PositionTextBlock := NC(1)
                NameTextBlock := NC(2)
                ScoreTextBlock := NC(3)
                NewValueTextBlocks := NC(5)
            }}

    #Constantly updates the leaderboard for each player
    UpdateUI(Agent : agent)<suspends> : void=
        race:
            #Ends function when player leaves match
            block:
                loop:
                    PlayerLeft := ScoreboardManager.GetPlayspace().PlayerRemovedEvent().Await()
                    if(PlayerLeft = Agent){break}

            #Updates leaderboard
            loop:
                Sleep(0.1)

                NewSortedPlayers := GetSortedPlayers()
                var TopPlayers : []player = array{}

                for(S : AllCustomCanvas):
                    S.MainCanvas.SetVisibility(widget_visibility.Hidden)
                
                for(idx -> CurrentSlot : AllCustomCanvas , CP := NewSortedPlayers[idx]):
                    if(idx = ScoreboardSettings.MaximumDisplayedPlayers - 1 and ScoreboardSettings.AlwaysDisplayPersonalScore?):
                        for(IDX -> SP : NewSortedPlayers, SP.Player = Agent):
                            if(not TopPlayers.Find[SP.Player]):
                                CurrentSlot.PositionTextBlock.SetText(MasterS2M("#{IDX + 1}"))
                                CurrentSlot.NameTextBlock.SetTextColor(White)
                                CurrentSlot.NameTextBlock.SetText(MasterA2M(SP.Player))
                                FormattedValue := GetPlayersDisplayValue(SP.Player)
                                CurrentSlot.ScoreTextBlock.SetText(MasterS2M("{ScoreboardSettings.ScoreboardSlotSettings.DisplayPrefix}{FormattedValue}{ScoreboardSettings.ScoreboardSlotSettings.DisplaySuffix}"))
                                if(NewColor := ScoreboardSettings.ScoreboardSlotSettings.DisplayPersonalNameDifferentColor? , Agent = SP.Player):
                                    CurrentSlot.NameTextBlock.SetTextColor(NewColor)
                                if(NewColor := ScoreboardSettings.ScoreboardSlotSettings.DisplayTopNameDifferentColor? , idx = 0):
                                    CurrentSlot.NameTextBlock.SetTextColor(NewColor)
                                for(NVTB -> NTB : CurrentSlot.NewValueTextBlocks):
                                    NewValue := GetExtraValue(SP.Player , NTB)
                                    NVTB.SetText(MasterS2M("{NewValue}"))
                                CurrentSlot.MainCanvas.SetVisibility(widget_visibility.Visible)
                            else:
                                CurrentSlot.MainCanvas.SetVisibility(widget_visibility.Hidden)
                            
                    else:
                        set TopPlayers += array{CP.Player}
                        CurrentSlot.PositionTextBlock.SetText(MasterS2M("#{idx + 1}"))
                        CurrentSlot.NameTextBlock.SetTextColor(White)
                        CurrentSlot.NameTextBlock.SetText(MasterA2M(CP.Player))

                        FormattedValue := GetPlayersDisplayValue(CP.Player)
                        CurrentSlot.ScoreTextBlock.SetText(MasterS2M("{ScoreboardSettings.ScoreboardSlotSettings.DisplayPrefix}{FormattedValue}{ScoreboardSettings.ScoreboardSlotSettings.DisplaySuffix}"))

                        if(NewColor := ScoreboardSettings.ScoreboardSlotSettings.DisplayPersonalNameDifferentColor? , Agent = CP.Player):
                            CurrentSlot.NameTextBlock.SetTextColor(NewColor)
                        if(NewColor := ScoreboardSettings.ScoreboardSlotSettings.DisplayTopNameDifferentColor? , idx = 0):
                            CurrentSlot.NameTextBlock.SetTextColor(NewColor)
                        for(NVTB -> NTB : CurrentSlot.NewValueTextBlocks):
                            NewValue := GetExtraValue(CP.Player , NTB)
                            NVTB.SetText(MasterS2M("{NewValue}"))
                        CurrentSlot.MainCanvas.SetVisibility(widget_visibility.Visible)

    GetExtraValue(Player:player , Index : int)<transacts> : string=
        if(DO := ScoreboardManager.DisplayDifferentDevices[Index]):
            if(TO :=  TrackerOption[DO]):
                return ToString(TO.TrackerDevice.GetValue(Player))
            else if(DIO := DataIndicatorOption[DO]):
                if(DIO.DataIndicatorName <> ""):
                    if:
                        RM := ScoreboardManager.ResourceManager.PlayersMap[Player]
                        DI := GetDataIndicator[RM, DIO.DataIndicatorName]
                    then:
                        return DI.Value
        return ""
                    
    #Gets the value to read from a player based on the device selected
    GetPlayersReadValue(Player:player)<transacts> : float=
        if(TO :=  TrackerOption[ScoreboardManager.DeviceToReadFrom]):
            return TO.TrackerDevice.GetValue(Player) * 1.0
        else if(DIO := DataIndicatorOption[ScoreboardManager.DeviceToReadFrom]):
            if(DIO.DataIndicatorName <> ""):
                if:
                    RM := ScoreboardManager.ResourceManager.PlayersMap[Player]
                    DI := GetDataIndicator[RM, DIO.DataIndicatorName]
                    DIValue := DI.GetNumberValue()
                then:
                    return DIValue
        return 0.0

            #Gets the formatted string value from the data indicator
    GetPlayersDisplayValue(Player:player)<transacts> : string=
        if(DIO := DataIndicatorOption[ScoreboardManager.DeviceToReadFrom]):
            if(DIO.DataIndicatorName <> ""):
                if:
                    RM := ScoreboardManager.ResourceManager.PlayersMap[Player]
                    DI := GetDataIndicator[RM, DIO.DataIndicatorName]
                then:
                    return DI.Value
        return "0"

    #Returns an array of all players in the current playspace, sorted in order of rank value
    GetSortedPlayers() : []PlayerWithValue=
        var SortedArray : []PlayerWithValue = array{}
        for(Player : ScoreboardManager.GetPlayspace().GetPlayers() , PlayersValue := GetPlayersReadValue(Player)){set SortedArray += array{PlayerWithValue{Player := Player, Value := PlayersValue}}}
        for(I := 0..SortedArray.Length - 1):
            for(J := 0..SortedArray.Length - I - 2):
                if(E1 := SortedArray[J], E2 := SortedArray[J + 1]):
                    if(ScoreboardManager.SortLowToHigh?):
                        if(E1.Value > E2.Value):
                            if:
                                set SortedArray[J] = E2
                                set SortedArray[J + 1] = E1
                    else:
                        if(E1.Value < E2.Value):
                            if:
                                set SortedArray[J] = E2
                                set SortedArray[J + 1] = E1
        return SortedArray

    #Gets a new canvas for a player that includes all of the players information for the leaderboard. 
    #Also returns the text block for placement and the text block for the players name to be further adjusted depending on the players ranking position
    GetNewCanvas() : tuple(canvas , text_block , text_block , text_block , texture_block , [text_block]int)=
        NewCanvas : canvas = canvas{}
        var ScoreTB : text_block = text_block{}
        var PlacementTB : text_block = text_block{}
        var PlayerNameTB : text_block = text_block{}
        var ImageTextureBlock : texture_block = texture_block{DefaultImage := MasterAssets.Placeholder}

        #Adds background
        SlotBackgroundBlock := ScoreboardSettings.ScoreboardSlotSettings.SlotBackgroundOptions.GetNewWidget()
        NewCanvas.AddWidget(ScoreboardSettings.ScoreboardSlotSettings.SlotBackgroundOptions.Position.MakeCanvasSlot(SlotBackgroundBlock,false))

        #Adds all text blocksun
        var ExtraValueTextBlocks : [text_block]int = map{}
        for(TW : ScoreboardSettings.ScoreboardSlotSettings.TextWidgets):
            NewWidget := TW.GetNewWidget()
            if(TW.SBTextDisplayType = CustomUIScoreboardTextType.DisplayPlayerName){set PlayerNameTB = NewWidget}
            else if(TW.SBTextDisplayType = CustomUIScoreboardTextType.DisplayScoreboardPosition){set PlacementTB = NewWidget}
            else if(TW.SBTextDisplayType = CustomUIScoreboardTextType.DisplayPlayersReadValue){set ScoreTB = NewWidget}
            else if(TW.SBTextDisplayType = CustomUIScoreboardTextType.DisplayDifferentValue):
                if(IndexToDisplay := TW.DisplayDifferentValueIndex?):
                    if(set ExtraValueTextBlocks[NewWidget]= IndexToDisplay){}
            NewCanvas.AddWidget(TW.Position.MakeCanvasSlot(NewWidget, false))
        return (NewCanvas,PlacementTB ,PlayerNameTB , ScoreTB , ImageTextureBlock , ExtraValueTextBlocks)

#Collection of settings for the overall score board
TT_MainScoreboardPosition<localizes>:message = "Position of the stackbox on the Players UI"
TT_ScoreboardBackgroundSettings<localizes>:message = "Controls an optional background to display behind the Scoreboard"
TT_ScoreboardSlotSettings<localizes>:message = "Settings used to control each individual slot on the leaderboard where players information will be held"
TT_AlwaysDisplayPersonalScore<localizes>:message = "If enabled, will always display the players personal score and position at the bottom of the leaderboard, even if they are not within the top of the leaderboard"
TT_MaximumDisplayedPlayers<localizes>:message = "Maximum amount of players that can be held on the scoreboard at a time."
CustomUIScoreBoardSetting := class<concrete>():
    @editable{ToolTip := TT_MainScoreboardPosition} MainScoreboardPosition : CanvasPosition = CanvasPosition{}
    @editable{ToolTip := TT_ScoreboardBackgroundSettings} ScoreboardBackgroundSettings : Canvas_Background_Widget = Canvas_Background_Widget{}
    @editable{ToolTip := TT_ScoreboardSlotSettings} ScoreboardSlotSettings : CustomScoreboardSlotSetting = CustomScoreboardSlotSetting{}
    @editable{ToolTip := TT_AlwaysDisplayPersonalScore} AlwaysDisplayPersonalScore : logic = false
    @editable{ToolTip := TT_MaximumDisplayedPlayers} var MaximumDisplayedPlayers : type{_X : int where _X >= 1, _X <= 10} = 10

#Collection of settings for each individual scoreboard slot (One exists for every player)
TT_SlotBackgroundOptions<localizes>:message = "Settings used to control the background within the scoreboard slot"
TT_TextWidgets<localizes>:message = "A collection of text blocks added within the scoreboard slot. Can be used to display various player and leaderboard values"
TT_Spacing<localizes>:message = "The distance in-between each scoreboard slot / player"
TT_DisplaySuffix<localizes>:message = "The suffix that displays at the end of the players value.\nExample: 'XP' would result in : 135XP"
TT_DisplayPrefix<localizes>:message = "The prefix that displays at the beginning of the players value.\nExample: 'Score-' would result in : Score-135"
TT_DisplayPersonalNameDifferentColor<localizes>:message = "If Enabled, will display the player's own name, a different color than other players"
TT_DisplayTopNameDifferentColor<localizes>:message = "If Enabled, will display the top player's name, a different color than other players (Overrides Personal Name)"
CustomScoreboardSlotSetting := class<concrete>():
    @editable{ToolTip := TT_SlotBackgroundOptions} SlotBackgroundOptions : Canvas_Background_Widget = Canvas_Background_Widget{}
    @editable{ToolTip := TT_TextWidgets} TextWidgets : []CustomUIScoreboardTextWidget = array{}
    @editable{ToolTip := TT_Spacing} Spacing : float = 0.0
    @editable{ToolTip := TT_DisplaySuffix} DisplaySuffix : string = ""
    @editable{ToolTip := TT_DisplayPrefix} DisplayPrefix : string = ""
    @editable{ToolTip := TT_DisplayPersonalNameDifferentColor} DisplayPersonalNameDifferentColor : ?color = false
    @editable{ToolTip := TT_DisplayTopNameDifferentColor} DisplayTopNameDifferentColor : ?color = false

#Text widget with various leaderboard specific settings
TT_SBTextDisplayType<localizes>:message = "Different options for this text widget to display. Will override the text's message"
TT_DisplayDifferentValueIndex<localizes>:message = "If set and SBTextDisplayType is DisplayDifferentValue, will show the value from the corresponding index in DisplayDifferentDevices"
CustomUIScoreboardTextWidget := class<concrete>(CanvasTextWidget):
    @editable{ToolTip := TT_SBTextDisplayType} SBTextDisplayType : CustomUIScoreboardTextType = CustomUIScoreboardTextType.DoNotOverride
    @editable{ToolTip := TT_DisplayDifferentValueIndex} DisplayDifferentValueIndex : ?int = false

#Options for if the 'UseCustomImage' option is selected for the main scoreboard background
TT_SlotBackgroundPosition<localizes>:message = "Position of the background image"
CustomBackgroundCustomImage := class<concrete>():
    @editable{ToolTip := TT_SlotBackgroundPosition} SlotBackgroundPosition : CanvasPosition = CanvasPosition{}
    
#Different options to display on texts held on the leaderboard for each player
CustomUIScoreboardTextType := enum:
    DoNotOverride
    DisplayPlayerName
    DisplayScoreboardPosition
    DisplayPlayersReadValue
    DisplayDifferentValue