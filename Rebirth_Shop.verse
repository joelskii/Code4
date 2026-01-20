using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath}
using { /Fortnite.com/UI}
using { /Verse.org/Assets }
using { /Verse.org/Concurrency}
 
# Rebirth slot data for shop
rebirth_shop_slot := struct<concrete>:
    @editable
    RebirthIndex : int = 0  # Index in Route.RouteRebirths array
    @editable
    AvailableImage : texture = MasterAssets.Placeholder  # Image when rebirth is available
    @editable
    LockedImage : texture = MasterAssets.Placeholder  # Image when locked
    @editable
    CurrentImage : texture = MasterAssets.Placeholder  # Image when this is the current rebirth
    @editable
    ImageSize : vector2 = vector2{X := 100.0, Y := 100.0}
    
    # Rebirth Name Text
    @editable
    RebirthName : string = "Rebirth 0"
    @editable
    RebirthNameTextSize : float = 20.0
    @editable
    RebirthNameTextColor : color = NamedColors.White
    @editable
    RebirthNamePosition : vector2 = vector2{X := 0.0, Y := -40.0}
    @editable
    RebirthNameJustification : text_justification = text_justification.Center
    
    # Rebirth Description Text
    @editable
    RebirthDescription : string = "Base Level"
    @editable
    RebirthDescriptionTextSize : float = 14.0
    @editable
    RebirthDescriptionTextColor : color = NamedColors.Gray
    @editable
    RebirthDescriptionPosition : vector2 = vector2{X := 0.0, Y := -15.0}
    @editable
    RebirthDescriptionJustification : text_justification = text_justification.Center
    @editable
    ShowDescription : logic = true
    
    # Cost display
    @editable
    ShowCost : logic = true
    @editable
    CostTextSize : float = 18.0
    @editable
    CostTextColor : color = NamedColors.Yellow
    @editable
    CostPosition : vector2 = vector2{X := 0.0, Y := 50.0}
    @editable
    CostJustification : text_justification = text_justification.Center
 
# Scroll controller for rebirth list
rebirth_scroll_controller := class:
    var SlotWidgets : []widget = array{}
    var VisibleStart : int = 0
    var WindowSize : int = 3
    
 
    Apply() : void =
        for (Idx -> Widget : SlotWidgets):
            if (Idx >= VisibleStart and Idx < VisibleStart + WindowSize):
                Widget.SetVisibility(widget_visibility.Visible)
            else:
                Widget.SetVisibility(widget_visibility.Collapsed)
 
    OnUp() : void =
        if (VisibleStart > 0):
            set VisibleStart = VisibleStart - 1
            Apply()
 
    OnDown() : void =
        if (VisibleStart + WindowSize < SlotWidgets.Length):
            set VisibleStart = VisibleStart + 1
            Apply()
 
# Click handler for rebirth buttons
rebirth_activate_handler := class:
    Owner : rebirth_shop_ui_manager = rebirth_shop_ui_manager{}
    RebirthIdx : int = 0
 
    OnClick(Msg : widget_message) : void =
        spawn{Owner.ActivateRebirth(Msg, RebirthIdx)}
 
# Panel/background config (reuse from defender shop pattern)
rebirth_panel_config := class<concrete>:
    @editable Texture : texture = MasterAssets.Placeholder
    @editable Size    : vector2 = vector2{ X := 900.0, Y := 600.0 }
    @editable Offset  : vector2 = vector2{ X := 0.0,  Y := 0.0 }
    @editable Padding : padding_config = padding_config{}
    @editable UseTexture     : logic = true
    @editable SolidColor     : color = NamedColors.Black
    @editable SolidOpacity   : float = 0.86
 
# Audio config
rebirth_audio_config := class<concrete>:
    @editable OpenUI : audio_player_device = audio_player_device{}
    @editable CloseUI : audio_player_device = audio_player_device{}
    @editable UpDown : audio_player_device = audio_player_device{}
    @editable RebirthSuccess : audio_player_device = audio_player_device{}
    @editable RebirthFail : audio_player_device = audio_player_device{}
 
# HUD message config
rebirth_hud_config := class<concrete>:
    @editable RebirthSuccessMessage : hud_message_device = hud_message_device{}
    @editable CannotRebirthDuringGameMessage : hud_message_device = hud_message_device{}
    @editable RebirthFailMessage : hud_message_device = hud_message_device{}
    @editable NoRouteSelectedMessage : hud_message_device = hud_message_device{}
 
rebirth_timer_config := class<concrete>:
    @editable EnableAutoClose : logic = true
    @editable AutoCloseTime : float = 60.0
    @editable TimerText : string = "UI Closing in"
    @editable TimerTextSize : float = 16.0
    @editable TimerTextColor : color = NamedColors.White
    @editable TimerPosition : vector2 = vector2{X := 0.0, Y := -250.0}
    @editable ShowTimer : logic = true
 
# Route header config - shows which route is active
route_header_config := class<concrete>:
    @editable ShowHeader : logic = true
    @editable HeaderTextSize : float = 28.0
    @editable HeaderTextColor : color = NamedColors.Yellow
    @editable HeaderPosition : vector2 = vector2{X := 0.0, Y := -280.0}
    @editable HeaderPrefix : string = "Current Route: "

route_image_config := class<concrete>:
    @editable RouteIndex : int = 0
    @editable RouteImage : texture = MasterAssets.Placeholder
    @editable ImageSize : vector2 = vector2{X := 200.0, Y := 200.0}
    @editable ImagePosition : vector2 = vector2{X := 300.0, Y := 0.0}  # Offset from center
 
# Main rebirth shop UI manager
rebirth_shop_ui_manager := class(creative_device):
    @editable
    TowerDefenseController : tower_defense_controller = tower_defense_controller{}
    
    @editable
    OpenShopTrigger : trigger_device = trigger_device{}
    
    @editable
    CloseShopTrigger : trigger_device = trigger_device{}
 
    @editable
    Panel : rebirth_panel_config = rebirth_panel_config{}
 
    @editable
    Audio : rebirth_audio_config = rebirth_audio_config{}
 
    @editable
    HUD : rebirth_hud_config = rebirth_hud_config{}
 
    @editable
    RouteHeader : route_header_config = route_header_config{}
 
    @editable
    SlotSize : vector2 = vector2{X := 400.0, Y := 120.0}
 
    @editable
    Timer : rebirth_timer_config = rebirth_timer_config{}
 
    # ✅ EDITABLE SLOT CONFIGURATIONS (one per max rebirth level)
    # Designer sets these up once, then we populate them dynamically per route
    @editable
    RebirthSlotTemplates : []rebirth_shop_slot = array{}

    @editable
    RouteImages : []route_image_config = array{}  # One per route
 
    var PlayerCanvas : [player]canvas = map{}
    var PlayerScrollControllers : [player]rebirth_scroll_controller = map{}
    var PlayerSlotContexts : [player][int]tuple(texture_block, texture_block, texture_block, button_loud, button_loud, button_loud, text_block, text_block, text_block) = map{}
    var PlayerTimerTexts : [player]text_block = map{}
    var PlayerTimerSession : [player]int = map{}
    var PlayerRouteHeaders : [player]text_block = map{}
    var PlayerRouteImageBlocks : [player]texture_block = map{}  # Track the image widget
    var NumSlotsVisible : int = 3
 
    OnBegin<override>()<suspends>:void=
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        
        for (Player : GetPlayspace().GetPlayers()):
            if (Player.IsActive[]):
                InitializePlayer(Player)
 
        OpenShopTrigger.TriggeredEvent.Subscribe(OnOpenTriggerActivated)
        CloseShopTrigger.TriggeredEvent.Subscribe(OnCloseTriggerActivated)
 
        spawn{ UpdateAllRebirthStates() }
 
    UpdateAllRebirthStates()<suspends> : void =
        loop:
            Sleep(0.1)
            for (PlayerKey -> Canvas : PlayerCanvas):
                if (Agent := agent[PlayerKey]):
                    UpdatePlayerRebirthStates(PlayerKey, Agent)
 
    UpdatePlayerRebirthStates(Player : player, Agent : agent) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (State := TowerDefenseController.States[Agent], Contexts := PlayerSlotContexts[Player]):
            # Get current route
            if (State.SelectedKingRoute < 0):
                return
            
            if (State.SelectedKingRoute >= State.Config.KingRoutes.Length):
                return
            
            if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                for (RebirthIdx -> Slot : RebirthSlotTemplates):
                    if (Context := Contexts[RebirthIdx]):
                        AvailableImg := Context(0)
                        LockedImg := Context(1)
                        CurrentImg := Context(2)
                        ActivateBtn := Context(3)
                        LockedBtn := Context(4)
                        CurrentBtn := Context(5)
                        CostText := Context(6)
                        NameText := Context(7)
                        DescriptionText := Context(8)
                        
                        # Check if this rebirth exists in current route
                        if (RebirthIdx >= Route.RouteRebirths.Length):
                            # Rebirth doesn't exist in this route - hide everything
                            AvailableImg.SetVisibility(widget_visibility.Hidden)
                            LockedImg.SetVisibility(widget_visibility.Hidden)
                            CurrentImg.SetVisibility(widget_visibility.Hidden)
                            ActivateBtn.SetVisibility(widget_visibility.Hidden)
                            LockedBtn.SetVisibility(widget_visibility.Hidden)
                            CurrentBtn.SetVisibility(widget_visibility.Hidden)
                            CostText.SetVisibility(widget_visibility.Hidden)
                            NameText.SetVisibility(widget_visibility.Hidden)
                            DescriptionText.SetVisibility(widget_visibility.Hidden)
                        else:
                            # Rebirth exists in route - UPDATE TEXT with new route data
                            if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                                NameText.SetText(MakeMessage(RebirthCfg.RebirthName))
                                NameText.SetVisibility(widget_visibility.Visible)
                                
                                # Update description - using template description for now
                                if (Slot.ShowDescription?):
                                    DescriptionText.SetVisibility(widget_visibility.Visible)
                                else:
                                    DescriptionText.SetVisibility(widget_visibility.Hidden)
                                
                                # Update cost
                                var CostInt : int = 0
                                if (CostFloor := Floor[RebirthCfg.RebirthCost]):
                                    set CostInt = CostFloor
                                CostText.SetText(MakeMessage("Cost: {CostInt}"))
                                
                                if (Slot.ShowCost?):
                                    CostText.SetVisibility(widget_visibility.Visible)
                                else:
                                    CostText.SetVisibility(widget_visibility.Hidden)
                            
                            # Update visibility based on rebirth state
                            CurrentRebirthLevel := State.CurrentRebirthLevel
                            
                            if (RebirthIdx = CurrentRebirthLevel):
                                # This is the current rebirth
                                AvailableImg.SetVisibility(widget_visibility.Hidden)
                                LockedImg.SetVisibility(widget_visibility.Hidden)
                                CurrentImg.SetVisibility(widget_visibility.Visible)
                                ActivateBtn.SetVisibility(widget_visibility.Hidden)
                                LockedBtn.SetVisibility(widget_visibility.Hidden)
                                CurrentBtn.SetVisibility(widget_visibility.Visible)
                            else if (RebirthIdx < CurrentRebirthLevel):
                                # Past rebirth (already unlocked)
                                AvailableImg.SetVisibility(widget_visibility.Visible)
                                LockedImg.SetVisibility(widget_visibility.Hidden)
                                CurrentImg.SetVisibility(widget_visibility.Hidden)
                                ActivateBtn.SetVisibility(widget_visibility.Visible)
                                LockedBtn.SetVisibility(widget_visibility.Hidden)
                                CurrentBtn.SetVisibility(widget_visibility.Hidden)
                            else if (RebirthIdx = CurrentRebirthLevel + 1):
                                # Next available rebirth
                                AvailableImg.SetVisibility(widget_visibility.Visible)
                                LockedImg.SetVisibility(widget_visibility.Hidden)
                                CurrentImg.SetVisibility(widget_visibility.Hidden)
                                ActivateBtn.SetVisibility(widget_visibility.Visible)
                                LockedBtn.SetVisibility(widget_visibility.Hidden)
                                CurrentBtn.SetVisibility(widget_visibility.Hidden)
                            else:
                                # Future rebirth (locked)
                                AvailableImg.SetVisibility(widget_visibility.Hidden)
                                LockedImg.SetVisibility(widget_visibility.Visible)
                                CurrentImg.SetVisibility(widget_visibility.Hidden)
                                ActivateBtn.SetVisibility(widget_visibility.Hidden)
                                LockedBtn.SetVisibility(widget_visibility.Visible)
                                CurrentBtn.SetVisibility(widget_visibility.Hidden)
 
    OnOpenTriggerActivated(MaybeAgent : ?agent):void=
        if (Agent := MaybeAgent?, Player := player[Agent]):
            ShowUI(Player)
    
    OnCloseTriggerActivated(MaybeAgent : ?agent):void=
        if (Agent := MaybeAgent?, Player := player[Agent]):
            RemoveUI(Player)
        
    OnPlayerAdded(Player:player):void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        InitializePlayer(Player)
 
    OnPlayerRemoved(Player:player):void=
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        RemoveUI(Player)
 
    InitializePlayer(Player:player):void =
        Print("Rebirth Shop UI: Player initialized")
 
    ShowUI(Player:player):void=
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (Agent := agent[Player]):
            if (State := TowerDefenseController.States[Agent]):
                # Check if route selected
                if (State.SelectedKingRoute < 0):
                    HUD.NoRouteSelectedMessage.Show(Agent)
                    return
                
                Audio.OpenUI.Play(Agent)
                if (PlayerUI := GetPlayerUI[Player]):
                    # Increment session to kill any old timers
                    var NewSession:int = 1
                    if (OldSession := PlayerTimerSession[Player]):
                        set NewSession = OldSession + 1
                    if (set PlayerTimerSession[Player] = NewSession) {}
                    
                    Canvas := BuildMainCanvas(Player, Agent)
                    PlayerUI.AddWidget(Canvas, player_ui_slot{InputMode := ui_input_mode.All})
                    if (set PlayerCanvas[Player] = Canvas) {}
                    
                    UpdatePlayerRebirthStates(Player, Agent)
                    
                    if (Timer.EnableAutoClose?):
                        spawn{RunAutoCloseTimer(Player, NewSession)}
 
    RemoveUI(Player:player):void=
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        # Invalidate any running timer immediately
        var Next:int = 1
        if (Old := PlayerTimerSession[Player]):
            set Next = Old + 1
        if (set PlayerTimerSession[Player] = Next) {}
        
        if (Agent := agent[Player]):
            Audio.CloseUI.Play(Agent)
        
        # Remove UI
        if (Canvas := PlayerCanvas[Player], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(Canvas)
        
        # Clean up maps
        var TmpCanvas:[player]canvas = map{}
        for (K->V:PlayerCanvas, K <> Player):
            if (set TmpCanvas[K] = V) {}
        set PlayerCanvas = TmpCanvas
        
        var TmpControllers:[player]rebirth_scroll_controller = map{}
        for (K->V:PlayerScrollControllers, K <> Player):
            if (set TmpControllers[K] = V) {}
        set PlayerScrollControllers = TmpControllers
        
        var TmpContexts:[player][int]tuple(texture_block, texture_block, texture_block, button_loud, button_loud, button_loud, text_block, text_block, text_block) = map{}
        for (K->V:PlayerSlotContexts, K <> Player):
            if (set TmpContexts[K] = V) {}
        set PlayerSlotContexts = TmpContexts
        
        var TmpTimerTexts:[player]text_block = map{}
        for (K->V:PlayerTimerTexts, K <> Player):
            if (set TmpTimerTexts[K] = V) {}
        set PlayerTimerTexts = TmpTimerTexts
        
        var TmpRouteHeaders:[player]text_block = map{}
        for (K->V:PlayerRouteHeaders, K <> Player):
            if (set TmpRouteHeaders[K] = V) {}
        set PlayerRouteHeaders = TmpRouteHeaders

        var TmpRouteImages:[player]texture_block = map{}
        for (K->V:PlayerRouteImageBlocks, K <> Player):
            if (set TmpRouteImages[K] = V) {}
        set PlayerRouteImageBlocks = TmpRouteImages
 
    RunAutoCloseTimer(Player:player, MySession:int)<suspends>:void=
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (Timer.EnableAutoClose = false):
            return
        
        var TimeRemaining:float = Timer.AutoCloseTime
        
        loop:
            if (Current := PlayerTimerSession[Player]):
                if (Current <> MySession):
                    return
            else:
                return
            
            if (PlayerCanvas[Player] = false):
                return
            
            if (TimeRemaining <= 0.0):
                RemoveUI(Player)
                return
            
            if (TimerText := PlayerTimerTexts[Player], Timer.ShowTimer?):
                if (Seconds := Floor[TimeRemaining]):
                    TimerText.SetText(MakeMessage("{Timer.TimerText} {Seconds}..."))
            
            Sleep(1.0)
            set TimeRemaining = TimeRemaining - 1.0
 
    GetNumVisibleSlots():int=
        Count := RebirthSlotTemplates.Length
        if (Count >= NumSlotsVisible):
            NumSlotsVisible
        else:
            Count
 
    UpPressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Agent := agent[Player]):
                Audio.UpDown.Play(Agent)
            if (Controller := PlayerScrollControllers[Player]):
                Controller.OnUp()
    
    DownPressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (Agent := agent[Player]):
                Audio.UpDown.Play(Agent)
            if (Controller := PlayerScrollControllers[Player]):
                Controller.OnDown()
    
    ClosePressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            RemoveUI(Player)
 
    ActivateRebirth(Msg : widget_message, RebirthIdx : int)<suspends> : void =
        if (Player := player[Msg.Player], Agent := agent[Player]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (State := TowerDefenseController.States[Agent]):
                # Check if game running
                if (State.GameRunning = true):
                    Audio.RebirthFail.Play(Agent)
                    HUD.CannotRebirthDuringGameMessage.Show(Agent)
                    return
                
                # Get current route
                if (State.SelectedKingRoute < 0 or State.SelectedKingRoute >= State.Config.KingRoutes.Length):
                    HUD.NoRouteSelectedMessage.Show(Agent)
                    return
                
                if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                    # Check if rebirth exists in route
                    if (RebirthIdx < 0 or RebirthIdx >= Route.RouteRebirths.Length):
                        Audio.RebirthFail.Play(Agent)
                        HUD.RebirthFailMessage.Show(Agent)
                        return
                    
                    if (RebirthCfg := Route.RouteRebirths[RebirthIdx]):
                        # Check if can afford (future currency integration)
                        if (RebirthCfg.RebirthCost > 0.0):
                            # TODO: Check if player has enough currency
                            # For now, allow all rebirths (no additional check needed)
                            Print("Rebirth cost check bypassed for testing")
                        
                        # Check if unlocked (must be current + 1 or lower)
                        if (RebirthIdx > State.CurrentRebirthLevel + 1):
                            Audio.RebirthFail.Play(Agent)
                            HUD.RebirthFailMessage.Show(Agent)
                            return
                        
                        # Trigger rebirth manually via controller
                        spawn{TowerDefenseController.HandleRebirth(Agent, RebirthIdx)}

                        # ✅ ADD THIS - SAVE REBIRTH LEVEL TO PERSISTENCE
                        if (State.SelectedKingRoute >= 0):
                            TowerDefenseController.TDPersistenceManager.UpdateKingRouteProgress(
                                Player, 
                                State.SelectedKingRoute, 
                                RebirthIdx
                            )
                        
                        # Close UI after successful activation
                        Sleep(0.5)
                        RemoveUI(Player)
                        
                        Audio.RebirthSuccess.Play(Agent)
                        HUD.RebirthSuccessMessage.Show(Agent)
 
    BuildMainCanvas(Player:player, Agent:agent):canvas=
        if (not Player.IsActive[]):  # ← ADD THIS
            return canvas{}
        if (State := TowerDefenseController.States[Agent]):
            # Get current route name
            var RouteName : string = "Unknown Route"
            if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.KingRoutes.Length):
                if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                    set RouteName = Route.RouteName
            
            # Route header text
            RouteHeaderText := text_block{
                DefaultText := MakeMessage("{RouteHeader.HeaderPrefix}{RouteName}"),
                DefaultTextColor := RouteHeader.HeaderTextColor,
                DefaultTextSize := RouteHeader.HeaderTextSize,
                DefaultJustification := text_justification.Center,
                DefaultShadowColor := NamedColors.Black,
                DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
            }
            if (RouteHeader.ShowHeader = false):
                RouteHeaderText.SetVisibility(widget_visibility.Hidden)
            
            if (set PlayerRouteHeaders[Player] = RouteHeaderText) {}

            # Get route image based on selected route
            var RouteImageTexture : texture = MasterAssets.Placeholder
            var RouteImageSize : vector2 = vector2{X := 200.0, Y := 200.0}
            var RouteImagePosition : vector2 = vector2{X := 300.0, Y := 0.0}

            if (State.SelectedKingRoute >= 0):
                for (RouteImgCfg : RouteImages):
                    if (RouteImgCfg.RouteIndex = State.SelectedKingRoute):
                        set RouteImageTexture = RouteImgCfg.RouteImage
                        set RouteImageSize = RouteImgCfg.ImageSize
                        set RouteImagePosition = RouteImgCfg.ImagePosition

            RouteImageBlock := texture_block{
                DefaultImage := RouteImageTexture,
                DefaultDesiredSize := RouteImageSize
            }

            if (set PlayerRouteImageBlocks[Player] = RouteImageBlock) {}
            
            # Build rebirth slots
            StackBox := stack_box{ Orientation := orientation.Vertical }
            var AllSlotWidgets : []widget = array{}
            
            for (SlotIdx := 0..RebirthSlotTemplates.Length-1):
                Row := BuildRebirthSlot(Player, Agent, SlotIdx)
                StackBox.AddWidget(stack_box_slot{ Widget := Row, Padding := margin{Bottom := 10.0} })
                set AllSlotWidgets += array{ Row }
        
            # Scroller
            ScrollController := rebirth_scroll_controller{
                SlotWidgets := AllSlotWidgets,
                VisibleStart := 0,
                WindowSize := GetNumVisibleSlots()
            }
            ScrollController.Apply()
            if (set PlayerScrollControllers[Player] = ScrollController) {}
        
            # Control buttons
            UpBtn    := button_loud{ DefaultText := MakeMessage("▲") }
            DownBtn  := button_loud{ DefaultText := MakeMessage("▼") }
            CloseBtn := button_loud{ DefaultText := MakeMessage("Close") }
        
            UpBtn.OnClick().Subscribe(Self.UpPressed)
            DownBtn.OnClick().Subscribe(Self.DownPressed)
            CloseBtn.OnClick().Subscribe(Self.ClosePressed)
 
            # Background
            BgTex := texture_block{
                DefaultImage := Panel.Texture,
                DefaultDesiredSize := Panel.Size
            }
            BgSolid := color_block{
                DefaultColor := Panel.SolidColor,
                DefaultOpacity := 1.0,
                DefaultDesiredSize := Panel.Size
            }
            
            if (Panel.UseTexture?):
                BgSolid.SetVisibility(widget_visibility.Hidden)
            else:
                BgTex.SetVisibility(widget_visibility.Hidden)
        
            ButtonRow := stack_box{
                Orientation := orientation.Horizontal,
                Slots := array{
                    stack_box_slot{ Widget := UpBtn},
                    stack_box_slot{ Widget := CloseBtn, Padding := margin{ Left := 12.0, Right := 12.0 } },
                    stack_box_slot{ Widget := DownBtn }
                }
            }
 
            # Timer text
            var InitialSeconds:int = 0
            if (FloorResult := Floor[Timer.AutoCloseTime]):
                set InitialSeconds = FloorResult
 
            TimerText := text_block{
                DefaultText := MakeMessage("{Timer.TimerText} {InitialSeconds}..."),
                DefaultTextColor := Timer.TimerTextColor,
                DefaultTextSize := Timer.TimerTextSize,
                DefaultJustification := text_justification.Center,
                DefaultShadowColor := NamedColors.Black,
                DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
            }
            if (Timer.ShowTimer = false or Timer.EnableAutoClose = false):
                TimerText.SetVisibility(widget_visibility.Hidden)
 
            if (set PlayerTimerTexts[Player] = TimerText) {}
        
            # Content area
            AreaW := Panel.Size.X - (Panel.Padding.Left + Panel.Padding.Right)
            AreaH := Panel.Size.Y - (Panel.Padding.Top + Panel.Padding.Bottom + 80.0)
        
            ContentFrame := color_block{
                DefaultColor := NamedColors.Black,
                DefaultOpacity := 0.0,
                DefaultDesiredSize := vector2{ X := AreaW, Y := AreaH }
            }
            
            StackAreaOverlay := overlay{
                Slots := array{
                    overlay_slot{
                        Widget := ContentFrame,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment   := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget := StackBox,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment   := vertical_alignment.Top,
                        Padding := margin{Top := 20.0}
                    }
                }
            }
        
            # Panel overlay
            PanelOverlay := overlay{
                Slots := array{
                    overlay_slot{
                        Widget := BgSolid,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment   := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget := BgTex,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment   := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget := StackAreaOverlay,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment   := vertical_alignment.Center,
                        Padding := margin{ Top := Panel.Padding.Top }
                    },
                    overlay_slot{
                        Widget := ButtonRow,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment   := vertical_alignment.Bottom,
                        Padding := margin{ Bottom := -75.0 }
                    }
                }
            }
        
            # Canvas
            return canvas:
                Slots := array{
                    canvas_slot{
                        Widget := PanelOverlay,
                        Anchors := anchors{
                            Minimum := vector2{ X := 0.5, Y := 0.5 },
                            Maximum := vector2{ X := 0.5, Y := 0.5 }
                        },
                        Alignment := vector2{ X := 0.5, Y := 0.5 },
                        Offsets := margin{
                            Left   := Panel.Offset.X,
                            Top    := Panel.Offset.Y,
                            Right  := Panel.Size.X,
                            Bottom := Panel.Size.Y
                        }
                    },
                    canvas_slot{
                        Widget := RouteHeaderText,
                        Anchors := anchors{
                            Minimum := vector2{ X := 0.5, Y := 0.5 },
                            Maximum := vector2{ X := 0.5, Y := 0.5 }
                        },
                        Alignment := vector2{ X := 0.0, Y := 0.5 },
                        Offsets := margin{
                            Left := RouteHeader.HeaderPosition.X,
                            Top := RouteHeader.HeaderPosition.Y,
                            Right := 0.0,
                            Bottom := 0.0
                        },
                        SizeToContent := true
                    },
                    canvas_slot{
                        Widget := RouteImageBlock,
                        Anchors := anchors{
                            Minimum := vector2{X := 0.5, Y := 0.5},
                            Maximum := vector2{X := 0.5, Y := 0.5}
                        },
                        Alignment := vector2{X := 0.5, Y := 0.5},
                        Offsets := margin{
                            Left := RouteImagePosition.X,
                            Top := RouteImagePosition.Y,
                            Right := RouteImageSize.X,
                            Bottom := RouteImageSize.Y
                        }
                    },
                    canvas_slot{
                        Widget := TimerText,
                        Anchors := anchors{
                            Minimum := vector2{ X := 0.5, Y := 0.5 },
                            Maximum := vector2{ X := 0.5, Y := 0.5 }
                        },
                        Alignment := vector2{ X := 0.0, Y := 0.5 },
                        Offsets := margin{
                            Left := Timer.TimerPosition.X,
                            Top := Timer.TimerPosition.Y,
                            Right := 0.0,
                            Bottom := 0.0
                        },
                        SizeToContent := true
                    }
                }
        
        # Fallback if no state
        return canvas{}
 
    BuildRebirthSlot(Player:player, Agent:agent, SlotIdx:int):widget=
        if (not Player.IsActive[]):  # ← ADD THIS
            return stack_box{Orientation := orientation.Horizontal}
        if (State := TowerDefenseController.States[Agent]):
            if (SlotIdx < RebirthSlotTemplates.Length, SlotTemplate := RebirthSlotTemplates[SlotIdx]):
                RowW := SlotSize.X
                RowH := SlotSize.Y
                BtnW := 180.0
        
                # Get rebirth config from current route
                var RebirthName : string = SlotTemplate.RebirthName
                var RebirthDesc : string = SlotTemplate.RebirthDescription
                var RebirthCost : float = 0.0
                
                if (State.SelectedKingRoute >= 0, State.SelectedKingRoute < State.Config.KingRoutes.Length):
                    if (Route := State.Config.KingRoutes[State.SelectedKingRoute]):
                        if (SlotIdx < Route.RouteRebirths.Length):
                            if (RebirthCfg := Route.RouteRebirths[SlotIdx]):
                                set RebirthName = RebirthCfg.RebirthName
                                set RebirthCost = RebirthCfg.RebirthCost
        
                # Images
                AvailableImg := texture_block{
                    DefaultImage := SlotTemplate.AvailableImage,
                    DefaultDesiredSize := SlotTemplate.ImageSize
                }
                LockedImg := texture_block{
                    DefaultImage := SlotTemplate.LockedImage,
                    DefaultDesiredSize := SlotTemplate.ImageSize
                }
                CurrentImg := texture_block{
                    DefaultImage := SlotTemplate.CurrentImage,
                    DefaultDesiredSize := SlotTemplate.ImageSize
                }
                LockedImg.SetVisibility(widget_visibility.Hidden)
                CurrentImg.SetVisibility(widget_visibility.Hidden)
        
                # Rebirth name text
                NameText := text_block{
                    DefaultText := MakeMessage(RebirthName),
                    DefaultTextColor := SlotTemplate.RebirthNameTextColor,
                    DefaultTextSize := SlotTemplate.RebirthNameTextSize,
                    DefaultJustification := SlotTemplate.RebirthNameJustification,
                    DefaultShadowColor := NamedColors.Black,
                    DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
                }
        
                # Rebirth description text
                DescriptionText := text_block{
                    DefaultText := MakeMessage(RebirthDesc),
                    DefaultTextColor := SlotTemplate.RebirthDescriptionTextColor,
                    DefaultTextSize := SlotTemplate.RebirthDescriptionTextSize,
                    DefaultJustification := SlotTemplate.RebirthDescriptionJustification,
                    DefaultShadowColor := NamedColors.Black,
                    DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
                }
                if (SlotTemplate.ShowDescription = false):
                    DescriptionText.SetVisibility(widget_visibility.Hidden)
        
                # Cost text
                var CostInt : int = 0
                if (CostFloor := Floor[RebirthCost]):
                    set CostInt = CostFloor
                CostText := text_block{
                    DefaultText := MakeMessage("${CostInt}"),
                    DefaultTextColor := SlotTemplate.CostTextColor,
                    DefaultTextSize := SlotTemplate.CostTextSize,
                    DefaultJustification := SlotTemplate.CostJustification,
                    DefaultShadowColor := NamedColors.Black,
                    DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
                }
                if (SlotTemplate.ShowCost = false):
                    CostText.SetVisibility(widget_visibility.Hidden)
        
                # Image container using CANVAS for direct X/Y positioning
                ImageCanvas := canvas{
                    Slots := array{
                        canvas_slot{
                            Widget := AvailableImg,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.5, Y := 0.5},
                            Offsets := margin{Left := 0.0, Top := 0.0, Right := SlotTemplate.ImageSize.X, Bottom := SlotTemplate.ImageSize.Y}
                        },
                        canvas_slot{
                            Widget := LockedImg,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.5, Y := 0.5},
                            Offsets := margin{Left := 0.0, Top := 0.0, Right := SlotTemplate.ImageSize.X, Bottom := SlotTemplate.ImageSize.Y}
                        },
                        canvas_slot{
                            Widget := CurrentImg,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.5, Y := 0.5},
                            Offsets := margin{Left := 0.0, Top := 0.0, Right := SlotTemplate.ImageSize.X, Bottom := SlotTemplate.ImageSize.Y}
                        },
                        canvas_slot{
                            Widget := NameText,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.0, Y := 0.5},
                            Offsets := margin{Left := SlotTemplate.RebirthNamePosition.X, Top := SlotTemplate.RebirthNamePosition.Y, Right := 0.0, Bottom := 0.0}
                        },
                        canvas_slot{
                            Widget := DescriptionText,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.0, Y := 0.5},
                            Offsets := margin{Left := SlotTemplate.RebirthDescriptionPosition.X, Top := SlotTemplate.RebirthDescriptionPosition.Y, Right := 0.0, Bottom := 0.0}
                        },
                        canvas_slot{
                            Widget := CostText,
                            Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.5}, Maximum := vector2{X := 0.5, Y := 0.5}},
                            Alignment := vector2{X := 0.0, Y := 0.5},
                            Offsets := margin{Left := SlotTemplate.CostPosition.X, Top := SlotTemplate.CostPosition.Y, Right := 0.0, Bottom := 0.0}
                        }
                    }
                }
        
                ImageContainer := color_block{DefaultColor := NamedColors.Black, DefaultOpacity := 0.0, DefaultDesiredSize := vector2{X := RowW - BtnW, Y := RowH}}
                ImageArea := overlay{Slots := array{overlay_slot{Widget := ImageContainer, HorizontalAlignment := horizontal_alignment.Fill, VerticalAlignment := vertical_alignment.Fill}, overlay_slot{Widget := ImageCanvas, HorizontalAlignment := horizontal_alignment.Fill, VerticalAlignment := vertical_alignment.Fill}}}
        
                ActivateBtn := button_loud{DefaultText := MakeMessage("Activate")}
                LockedBtn := button_loud{DefaultText := MakeMessage("Locked")}
                CurrentBtn := button_loud{DefaultText := MakeMessage("Current")}
                LockedBtn.SetVisibility(widget_visibility.Hidden)
                CurrentBtn.SetVisibility(widget_visibility.Hidden)
        
                BtnBg := color_block{DefaultColor := NamedColors.Black, DefaultOpacity := 0.0, DefaultDesiredSize := vector2{X := BtnW, Y := RowH}}
                ButtonArea := overlay{
                    Slots := array{
                        overlay_slot{
                            Widget := BtnBg, 
                            HorizontalAlignment := horizontal_alignment.Fill, 
                            VerticalAlignment := vertical_alignment.Fill
                        }, 
                        overlay_slot{
                            Widget := ActivateBtn, 
                            HorizontalAlignment := horizontal_alignment.Center, 
                            VerticalAlignment := vertical_alignment.Center,
                            Padding := margin{Left := 10.0}
                        }, 
                        overlay_slot{
                            Widget := LockedBtn, 
                            HorizontalAlignment := horizontal_alignment.Center, 
                            VerticalAlignment := vertical_alignment.Center,
                            Padding := margin{Left := 10.0}
                        },
                        overlay_slot{
                            Widget := CurrentBtn, 
                            HorizontalAlignment := horizontal_alignment.Center, 
                            VerticalAlignment := vertical_alignment.Center,
                            Padding := margin{Left := 10.0}
                        }
                    }
                }
        
                if (ExistingContexts := PlayerSlotContexts[Player]):
                    var NewContexts : [int]tuple(texture_block, texture_block, texture_block, button_loud, button_loud, button_loud, text_block, text_block, text_block) = map{}
                    for (K -> V : ExistingContexts):
                        if (set NewContexts[K] = V) {}
                    if (set NewContexts[SlotIdx] = (AvailableImg, LockedImg, CurrentImg, ActivateBtn, LockedBtn, CurrentBtn, CostText, NameText, DescriptionText)) {}
                    if (set PlayerSlotContexts[Player] = NewContexts) {}
                else:
                    if (set PlayerSlotContexts[Player] = map{SlotIdx => (AvailableImg, LockedImg, CurrentImg, ActivateBtn, LockedBtn, CurrentBtn, CostText, NameText, DescriptionText)}) {}
        
                Handler := rebirth_activate_handler{Owner := Self, RebirthIdx := SlotIdx}
                ActivateBtn.OnClick().Subscribe(Handler.OnClick)
        
                return stack_box{Orientation := orientation.Horizontal, Slots := array{stack_box_slot{Widget := ImageArea}, stack_box_slot{Widget := ButtonArea}}}
        
        return stack_box{Orientation := orientation.Horizontal}
 
    MakeMessage<localizes>(Text:string):message = "{Text}"