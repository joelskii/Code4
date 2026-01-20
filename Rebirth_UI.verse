using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath}
using { /Fortnite.com/UI}
using { /Verse.org/Assets }


slot_data := struct<concrete>:
    @editable
    OffImage : texture = MasterAssets.Placeholder
    @editable
    OnImage : texture = MasterAssets.Placeholder
    @editable
    OffImageSize : vector2 = vector2{X := 100.0, Y := 100.0}
    @editable
    OnImageSize : vector2 = vector2{X := 100.0, Y := 100.0}
    @editable
    SwitchDevice : switch_device = switch_device{}
    @editable
    TriggerDevice : trigger_device = trigger_device{}
    @editable
    TrackerIndex : int = 0
    @editable
    RequiredAmount : int = 1
    @editable
    TextPosition : vector2 = vector2{X := 150.0, Y := -30.0}  # offset from slot center
    @editable
    TextSize : float = 32.0
    @editable
    ShowTrackerText : logic = true

slot_scroll_controller := class:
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

            # Simple per-slot click wrapper that forwards to the manager with SlotIdx
slot_click_wrapper := class:
    @editable
    Owner : custom_ui_manager = custom_ui_manager{}  # set at runtime
    @editable
    SlotIdx : int = 0

    OnClick(Msg : widget_message) : void =
        Owner.ActivateSlot(Msg, SlotIdx)


# Editable wrapper for padding
padding_config := struct<concrete>:
    @editable Left   : float = 24.0
    @editable Right  : float = 24.0
    @editable Top    : float = 28.0
    @editable Bottom : float = 36.0

# Panel/background config
panel_config := class:
    @editable Texture : texture = MasterAssets.Placeholder         # your art
    @editable Size    : vector2 = vector2{ X := 900.0, Y := 600.0 }# W x H (px)
    @editable Offset  : vector2 = vector2{ X := 0.0,  Y := 0.0 }   # from screen center (px)
    @editable Padding : padding_config = padding_config{}          # editable padding

    # NEW:

    @editable UseTexture     : logic = true
    @editable SolidColor     : color = NamedColors.Black
    @editable SolidOpacity   : float = 0.86
    @editable UseContentArea : logic = false                 # false = fill with Padding, true = use Content area
    @editable Content        : content_area_config = content_area_config{}

    # Where the StackBox should live (inside the panel)
content_area_config := struct<concrete>:
    @editable Position : vector2 = vector2{ X := 0.0,  Y := 0.0 }  # offset from panel center (px)
    @editable Size     : vector2 = vector2{ X := 820.0, Y := 420.0 }# fixed area for the list (px)

    
audio_config := class:
    @editable OpenUI : audio_player_device = audio_player_device{}
    @editable CloseUI : audio_player_device = audio_player_device{}
    @editable UpDown : audio_player_device = audio_player_device{}
    @editable ButtonSuccess : audio_player_device = audio_player_device{}
    @editable ButtonFailSwitch : audio_player_device = audio_player_device{}
    @editable ButtonFailUsed : audio_player_device = audio_player_device{}

# HUD message config
hud_config := class:
    @editable SuccessMessage : hud_message_device = hud_message_device{}
    @editable FailSwitchMessage : hud_message_device = hud_message_device{}
    @editable FailUsedMessage : hud_message_device = hud_message_device{}



custom_ui_manager := class(creative_device):
    @editable
    MainCanvasMin : vector2 = vector2{X := 0.15, Y := 0.15}
    @editable
    MainCanvasMax : vector2 = vector2{X := 0.85, Y := 0.80}
    @editable
    SlotSize : vector2 = vector2{X := 400.0, Y := 100.0}
    @editable
    SlotsData : []slot_data = array{}
    @editable
    TrackerDevices : []tracker_device = array{}
    @editable
    OpenUITrigger : trigger_device = trigger_device{}
    
    @editable
    CloseUITrigger : trigger_device = trigger_device{}

    @editable
    Panel : panel_config = panel_config{}

    @editable
    Audio : audio_config = audio_config{}

    @editable
    HUD : hud_config = hud_config{}



    var PlayerCanvas : [player]canvas = map{}
    var PlayerCurrentIndex : [player]int = map{}
    var NumSlotsVisible : int = 1 # Will be recalculated per UI build
    var PlayerButtonContextMap : [player][int]tuple(player, slot_data, texture_block, texture_block, button_loud, button_loud) = map{}
    var PlayerUsedSlots : [player][int]logic = map{}
    var ButtonTextMap : [int]text_block = map{}
    var PlayerScrollControllers : [player]slot_scroll_controller = map{}
    var TrackerTextBlocks : [int]text_block = map{}

    OnBegin<override>()<suspends>:void=
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        for (Player : GetPlayspace().GetPlayers()):
            InitializePlayer(Player)

        OpenUITrigger.TriggeredEvent.Subscribe(OnOpenTriggerActivated)

        spawn{ UpdateAllTrackerTexts() }

    UpdateAllTrackerTexts()<suspends> : void =
        loop:
            Sleep(0.5)
            for (PlayerKey -> Canvas : PlayerCanvas):
                if (Agent := agent[PlayerKey]):
                    for (Index -> SlotData : SlotsData):
                        if (TextBlock := TrackerTextBlocks[Index]):
                            # Accessing the TrackerIndex field using failure context
                            if (TrackerIndex := SlotData.TrackerIndex, TrackerDevice := TrackerDevices[TrackerIndex]):
                                CurrentValue := TrackerDevice.GetValue(Agent)
                                NewText := "{CurrentValue}/{SlotData.RequiredAmount}"
                                TextBlock.SetText(MakeMessage(NewText))


    OnOpenTriggerActivated(MaybeAgent : ?agent):void=
        if (Agent := MaybeAgent?, Player := player[Agent]):
            ShowUI(Player)
    
    OnCloseTriggerActivated(MaybeAgent : ?agent):void=
        if (Agent := MaybeAgent?, Player := player[Agent]):
            RemoveUI(Player)

        
    OnPlayerAdded(Player:player):void =
        InitializePlayer(Player)

    OnPlayerRemoved(Player:player):void=
        RemoveUI(Player)

    InitializePlayer(Player:player):void =
        # Check all switch states at game start
        for (Index -> SlotData : SlotsData):
            if (SlotData.SwitchDevice.GetCurrentState[Player]):
                # Mark as already used if switch is ON
                if (ExistingSlots := PlayerUsedSlots[Player]):
                    var NewSlots : [int]logic = map{}
                    for (K -> V : ExistingSlots):
                        if (set NewSlots[K] = V) {}
                    if (set NewSlots[Index] = true) {}
                    if (set PlayerUsedSlots[Player] = NewSlots) {}
                else:
                    if (set PlayerUsedSlots[Player] = map{Index => true}) {}

    ShowUI(Player:player):void=
        if (Agent := agent[Player]):
            Audio.OpenUI.Play(Agent)
        if (PlayerUI := GetPlayerUI[Player]):
            Canvas := BuildMainCanvas(Player)
            PlayerUI.AddWidget(Canvas, player_ui_slot{InputMode := ui_input_mode.All})
            if (set PlayerCanvas[Player] = Canvas):
                if (set PlayerCurrentIndex[Player] = 0):
                    UpdateSlotVisuals(Player)  # Add this line

    RemoveUI(Player:player):void=
        if (Agent := agent[Player]):
            Audio.CloseUI.Play(Agent)
        if (Canvas := PlayerCanvas[Player], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(Canvas)
        var TmpCanvas:[player]canvas = map{}
        for (K->V:PlayerCanvas, K <> Player):
            if (set TmpCanvas[K] = V) {}
        set PlayerCanvas = TmpCanvas
        var TmpIndex:[player]int = map{}
        for (K->V:PlayerCurrentIndex, K <> Player):
            if (set TmpIndex[K] = V) {}
        set PlayerCurrentIndex = TmpIndex

    UpdateSlotVisuals(Player:player):void=
        for (Index -> SlotData : SlotsData):
            if (SlotData.SwitchDevice.GetCurrentState[Player]):
                if (PlayerSlots := PlayerUsedSlots[Player], PlayerSlots[Index] = true):
                    # NEW: Get THIS player's contexts
                    if (PlayerContexts := PlayerButtonContextMap[Player], Context := PlayerContexts[Index]):
                        OffImg := Context(2)
                        OnImg := Context(3)
                        OffImg.SetVisibility(widget_visibility.Hidden)
                        OnImg.SetVisibility(widget_visibility.Visible)

    # Compute number of visible slots per build, uses failure context for Int[]
    # Exactly 3 visible (or fewer if there aren't 3)
    GetNumVisibleSlots():int=
        Count := SlotsData.Length
        if (Count >= 3):
            3
        else:
            Count

    var LastActivePlayer:[player]player = map{}

    UpPressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            if (Agent := agent[Player]):
                Audio.UpDown.Play(Agent)
            if (Controller := PlayerScrollControllers[Player]):
                Controller.OnUp()
    
    DownPressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            if (Agent := agent[Player]):
                Audio.UpDown.Play(Agent)
            if (Controller := PlayerScrollControllers[Player]):
                Controller.OnDown()
    
    ClosePressed(Msg:widget_message):void=
        if (Player := player[Msg.Player]):
            RemoveUI(Player)

    
    # Find the ENTIRE ActivateSlot function and REPLACE it with:

    ActivateSlot(Msg : widget_message, SlotIdx : int) : void =
        if (Player := player[Msg.Player], Agent := agent[Player]):
            # Pull this slot's context once
            if (PlayerContexts := PlayerButtonContextMap[Player], Ctx := PlayerContexts[SlotIdx]):
                SlotData   := Ctx(1)
                OffImg     := Ctx(2)
                OnImg      := Ctx(3)
                RebirthBtn := Ctx(4)
                DoneBtn    := Ctx(5)
    
                # Check if switch is OFF first
                if (not SlotData.SwitchDevice.GetCurrentState[Player]):
                    Audio.ButtonFailSwitch.Play(Agent)
                    HUD.FailSwitchMessage.Show(Agent)
                    return
    
                # Switch is ON - check if already used
                if (Used := PlayerUsedSlots[Player], Used[SlotIdx] = true):
                    Audio.ButtonFailUsed.Play(Agent)
                    HUD.FailUsedMessage.Show(Agent)
                    return
    
                # SUCCESS - Mark used
                if (Existing := PlayerUsedSlots[Player]):
                    var NewMap : [int]logic = map{}
                    for (K -> V : Existing):
                        if (set NewMap[K] = V) {}
                    if (set NewMap[SlotIdx] = true) {}
                    if (set PlayerUsedSlots[Player] = NewMap) {}
                else:
                    if (set PlayerUsedSlots[Player] = map{ SlotIdx => true }) {}
    
                # Trigger, play success audio/HUD, and flip visuals
                SlotData.TriggerDevice.Trigger(Player)
                Audio.ButtonSuccess.Play(Agent)
                HUD.SuccessMessage.Show(Agent)
                OffImg.SetVisibility(widget_visibility.Hidden)
                OnImg.SetVisibility(widget_visibility.Visible)
                RebirthBtn.SetVisibility(widget_visibility.Hidden)
                DoneBtn.SetVisibility(widget_visibility.Visible)
                        
                if (TextBlock := TrackerTextBlocks[SlotIdx]):
                    spawn{ FadeOutTrackerText(TextBlock) }

    FadeOutTrackerText(TextBlock : text_block)<suspends> : void =
        var Steps : int = 10
        loop:
            if (Steps <= 0):
                TextBlock.SetVisibility(widget_visibility.Hidden)
                break
        
            # Convert Steps to float and calculate opacity
            CurrentOpacity : float = (Steps * 1.0) * 0.1
            # Clamp opacity between 0.0 and 1.0
            ClampedOpacity : float = if (CurrentOpacity < 0.0) { 0.0 } else { if (CurrentOpacity > 1.0) { 1.0 } else { CurrentOpacity } }
            # Set text color with clamped opacity
            TextBlock.SetTextColor(MakeColorFromSRGB(1.0, 1.0, 1.0))  # Set text color to white
            set Steps -= 1
            Sleep(0.03)  # 30ms per step = ~300ms total fade

    BuildMainCanvas(Player:player):canvas=
        # Track owner
        if (set LastActivePlayer[Player] = Player) {}
    
        # Build rows
        StackBox := stack_box{ Orientation := orientation.Vertical }
        var AllSlotWidgets : []widget = array{}
        for (SlotIdx := 0..SlotsData.Length-1):
            Row := BuildSlotWidget(Player, SlotIdx)
            StackBox.AddWidget(stack_box_slot{ Widget := Row })
            set AllSlotWidgets += array{ Row }
    
        # Scroller (Collapsed for hidden rows)
        ScrollController := slot_scroll_controller{
            SlotWidgets := AllSlotWidgets,
            VisibleStart := 0,
            WindowSize := GetNumVisibleSlots()
        }
        ScrollController.Apply()
        if (set PlayerScrollControllers[Player] = ScrollController) {}
    
        # Controls
        UpBtn    := button_loud{ DefaultText := MakeMessage("Up") }
        DownBtn  := button_loud{ DefaultText := MakeMessage("Down") }
        CloseBtn := button_loud{ DefaultText := MakeMessage("Close") }
    
        UpBtn.OnClick().Subscribe(Self.UpPressed)
        DownBtn.OnClick().Subscribe(Self.DownPressed)
        CloseBtn.OnClick().Subscribe(Self.ClosePressed)

    
        # --- Background: create both, toggle visibility (no then/else expr) ---
        BgTex := texture_block{
            DefaultImage := Panel.Texture,
            DefaultDesiredSize := Panel.Size
        }
        BgSolid := color_block{
            DefaultColor := Panel.SolidColor,
            DefaultOpacity := 0.9,
            DefaultDesiredSize := Panel.Size
        }
        if (Panel.UseTexture = true):
            BgSolid.SetVisibility(widget_visibility.Hidden)
        else:
            BgTex.SetVisibility(widget_visibility.Hidden)
    
        # Bottom button row inside the panel
        ButtonRow := stack_box{
            Orientation := orientation.Horizontal,
            Slots := array{
                stack_box_slot{ Widget := UpBtn,    Padding := margin{ Right := 12.0 } },
                stack_box_slot{ Widget := CloseBtn, Padding := margin{ Right := 12.0 } },
                stack_box_slot{ Widget := DownBtn }
            }
        }
    
        # --- Compute explicit content area (so we can avoid conditional overlay trees) ---
        AreaW : float =
            if (Panel.UseContentArea = true) then Panel.Content.Size.X
            else Panel.Size.X - (Panel.Padding.Left + Panel.Padding.Right)
        AreaH : float =
            if (Panel.UseContentArea = true) then Panel.Content.Size.Y
            else Panel.Size.Y - (Panel.Padding.Top + Panel.Padding.Bottom + 60.0)  # leave space for buttons
        AreaX : float =
            if (Panel.UseContentArea = true) then Panel.Content.Position.X else 0.0
        AreaY : float =
            if (Panel.UseContentArea = true) then Panel.Content.Position.Y else 0.0
    
        # Single container that always holds the StackBox, sized/positioned by Area*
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
                    VerticalAlignment   := vertical_alignment.Fill
                }
            }
        }
    
        # Final panel overlay: solid bg (maybe hidden), texture bg (maybe hidden), content area, buttons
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
                    Padding := margin{ Left := AreaX, Top := AreaY }
                },
                overlay_slot{
                    Widget := ButtonRow,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment   := vertical_alignment.Bottom,
                    Padding := margin{
                        Left   := Panel.Padding.Left,
                        Right  := Panel.Padding.Right,
                        Bottom := Panel.Padding.Bottom
                    }
                }
            }
        }
    
        # Place the whole panel at screen center with editable size/offset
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
                        Left   := Panel.Offset.X,   # X offset from center (px)
                        Top    := Panel.Offset.Y,   # Y offset from center (px)
                        Right  := Panel.Size.X,     # width (px)
                        Bottom := Panel.Size.Y      # height (px)
                    }
                }
            }
                    
                    
                    
                        

    BuildSlotWidget(Player:player, SlotIdx:int):widget=
        if (SlotIdx < SlotsData.Length, Slot := SlotsData[SlotIdx]):
            # Fixed row sizing so it won't move when text flips
            RowW := SlotSize.X
            RowH := SlotSize.Y
            BtnW := 220.0                      # <- lock the button area width

            # Images (stacked, we toggle visibility)
            OffImg := texture_block{
                DefaultImage := Slot.OffImage,
                DefaultDesiredSize := Slot.OffImageSize
            }
            OnImg := texture_block{
                DefaultImage := Slot.OnImage,
                DefaultDesiredSize := Slot.OnImageSize
            }
            OnImg.SetVisibility(widget_visibility.Hidden)

                        # Tracker text
            # Tracker text
            TrackerText := text_block{
                DefaultText := MakeMessage("0/{Slot.RequiredAmount}"),
                DefaultTextColor := NamedColors.White,
                DefaultShadowColor := NamedColors.Black,
                DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}},
                DefaultTextSize := Slot.TextSize  # ADD THIS LINE
            }
            if (Slot.ShowTrackerText = false):
                TrackerText.SetVisibility(widget_visibility.Hidden)

            if (set TrackerTextBlocks[SlotIdx] = TrackerText) {}

            # Image container with fixed width
            ImgBg := color_block{
                DefaultColor := NamedColors.Black,
                DefaultOpacity := 0.0,
                DefaultDesiredSize := vector2{ X := RowW - BtnW, Y := RowH }
            }
            ImageOverlay := overlay{
                Slots := array{
                    overlay_slot{ Widget := ImgBg, HorizontalAlignment := horizontal_alignment.Fill, VerticalAlignment := vertical_alignment.Fill },
                    overlay_slot{ Widget := OffImg, HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center },
                    overlay_slot{ Widget := OnImg,  HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center },
                    overlay_slot{ 
                        Widget := TrackerText, 
                        HorizontalAlignment := horizontal_alignment.Center, 
                        VerticalAlignment := vertical_alignment.Center,
                        Padding := margin{ Left := Slot.TextPosition.X, Top := Slot.TextPosition.Y }
                    }
                }
            }

            # Two same-size buttons stacked; we only show one at a time
            RebirthBtn := button_loud{ DefaultText := MakeMessage("Rebirth") }
            DoneBtn    := button_loud{ DefaultText := MakeMessage("Done") }
            DoneBtn.SetVisibility(widget_visibility.Hidden)

            BtnBg := color_block{
                DefaultColor := NamedColors.Black,
                DefaultOpacity := 0.0,
                DefaultDesiredSize := vector2{ X := BtnW, Y := RowH }
            }
            ButtonArea := overlay{
                Slots := array{
                    overlay_slot{ Widget := BtnBg, HorizontalAlignment := horizontal_alignment.Fill, VerticalAlignment := vertical_alignment.Fill },
                    overlay_slot{ Widget := RebirthBtn, HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center },
                    overlay_slot{ Widget := DoneBtn,    HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center }
                }
            }

            # Save full context (player, slot data, offImg, onImg, rebirthBtn, doneBtn)
            if (ExistingContexts := PlayerButtonContextMap[Player]):
                var NewContexts : [int]tuple(player, slot_data, texture_block, texture_block, button_loud, button_loud) = map{}
                for (K -> V : ExistingContexts):
                    if (set NewContexts[K] = V) {}
                if (set NewContexts[SlotIdx] = (Player, Slot, OffImg, OnImg, RebirthBtn, DoneBtn)) {}
                if (set PlayerButtonContextMap[Player] = NewContexts) {}
            else:
                if (set PlayerButtonContextMap[Player] = map{ SlotIdx => (Player, Slot, OffImg, OnImg, RebirthBtn, DoneBtn) }) {}

            # Per-slot click wrapper -> calls ActivateSlot with this SlotIdx
            Clicker := slot_click_wrapper{ Owner := Self, SlotIdx := SlotIdx }
            RebirthBtn.OnClick().Subscribe(Clicker.OnClick)
            DoneBtn.OnClick().Subscribe(Clicker.OnClick)

            # If already used, show ON state immediately (unchanged)
            if (PlayerSlots := PlayerUsedSlots[Player], PlayerSlots[SlotIdx] = true):
                OffImg.SetVisibility(widget_visibility.Hidden)
                OnImg.SetVisibility(widget_visibility.Visible)
                RebirthBtn.SetVisibility(widget_visibility.Hidden)
                DoneBtn.SetVisibility(widget_visibility.Visible)


            # Final row: image area + fixed-width button area
            return stack_box{
                Orientation := orientation.Horizontal,
                Slots := array{
                    stack_box_slot{ Widget := ImageOverlay },
                    stack_box_slot{ Widget := ButtonArea }
                }
            }

        # Fallback
        return stack_box{ Orientation := orientation.Horizontal }
            
            

    RefreshUI(Player:player):void=
        RemoveUI(Player)
        ShowUI(Player)
        UpdateSlotVisuals(Player)

    MakeMessage<localizes>(Text:string):message = "{Text}"