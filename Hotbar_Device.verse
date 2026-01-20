using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /Verse.org/Assets }
using { /UnrealEngine.com/Temporary/SpatialMath }

# Helper function to convert string to message
S2M<localizes>(InString : string) : message = "{InString}"

# Side images configuration class
side_images_config := class:
    @editable
    LeftImage : texture = MasterAssets.Hotbar_NextItemImage  # Left side decorative image
    @editable
    RightImage : texture = MasterAssets.Hotbar_ShootImage  # Right side decorative image
    @editable
    LeftText : string = "L"  # Text displayed on left side
    @editable
    RightText : string = "R"  # Text displayed on right side
    @editable
    TextColor : color = NamedColors.White  # Color for both text blocks
    @editable
    TextSize : float = 44.0  # Font size for both text blocks
    @editable
    ShadowOffset : vector2 = vector2{X := 1.0, Y := 1.0}  # Shadow offset for text
    @editable
    ShadowOpacity : float = 1.0
    @editable
    ShadowColor : color = NamedColors.Black  # Shadow color for text

slot_unlock_helper := class:
    PlayerSlot : player_slot
    PlayerHotbar : player_hotbar
    Manager : hotbar_ui_manager
    Player : player

 
    OnUnlockTriggered(Agent:?agent):void =
        set PlayerSlot.Unlocked = true
        
        # If no current slot is selected (CurrentSlot = -1), make this the current slot
        if (PlayerHotbar.CurrentSlot = -1):
            var Found : logic = false
            for (Index -> Slot : PlayerHotbar.Slots):
                if (Found = false and Slot.Unlocked = true):
                    set PlayerHotbar.CurrentSlot = Index
                    set Found = true
                    # ADD THESE LINES:
                    if (Agent1 := Agent?):
                        if (Player1 := player[Agent1]):
                            Manager.HandleSlotChange(Player1, PlayerHotbar, -1, Index)
        
        Manager.UpdatePlayerSlots(PlayerHotbar)
        Manager.UpdateSlotInputRegistration(Player, PlayerHotbar)
        
        # If no current slot is selected (CurrentSlot = -1), make this the current slot
        if (PlayerHotbar.CurrentSlot = -1):
            var Found : logic = false
            for (Index -> Slot : PlayerHotbar.Slots):
                if (Found = false and Slot.Unlocked = true):
                    set PlayerHotbar.CurrentSlot = Index
                    set Found = true
        
        Manager.UpdatePlayerSlots(PlayerHotbar)
        Manager.UpdateSlotInputRegistration(Player, PlayerHotbar)

      # Handler class for switch ON events
switch_on_handler := class:
    Player : player
    SlotIndex : int
    Manager : hotbar_ui_manager
    
    OnSwitchTurnedOn(Agent : agent) : void =
        # CRITICAL: Only process if the agent triggering this IS our player
        if (AgentPlayer := player[Agent]):
            if (AgentPlayer = Player):
                if (Hotbar := Manager.PlayerHotbars[Player]):
                    if (SlotIndex < Hotbar.Slots.Length):
                        if (PlayerSlot := Hotbar.Slots[SlotIndex]):
                            set PlayerSlot.Unlocked = true
                            Print("Switch ON: Slot {SlotIndex} unlocked for player")
                            
                            if (Hotbar.CurrentSlot = -1):
                                set Hotbar.CurrentSlot = SlotIndex
                                Manager.HandleSlotChange(Player, Hotbar, -1, SlotIndex)
                            
                            Manager.UpdatePlayerSlots(Hotbar)
                            Manager.UpdateSlotInputRegistration(Player, Hotbar)

# Handler class for switch OFF events
switch_off_handler := class:
    Player : player
    SlotIndex : int
    Manager : hotbar_ui_manager
    
    OnSwitchTurnedOff(Agent : agent) : void =
        # CRITICAL: Only process if the agent triggering this IS our player
        if (AgentPlayer := player[Agent]):
            if (AgentPlayer = Player):
                if (Hotbar := Manager.PlayerHotbars[Player]):
                    if (SlotIndex < Hotbar.Slots.Length):
                        if (PlayerSlot := Hotbar.Slots[SlotIndex]):
                            set PlayerSlot.Unlocked = false
                            Print("Switch OFF: Slot {SlotIndex} locked for player")
                            
                            if (Hotbar.CurrentSlot = SlotIndex):
                                set Hotbar.CurrentSlot = Manager.FindNextUnlockedRight(Hotbar, SlotIndex, Player)
                            
                            Manager.UpdatePlayerSlots(Hotbar)
                            Manager.UpdateSlotInputRegistration(Player, Hotbar)

# Individual slot configuration - each slot can have unique images and cooldown
slot_config := class:
    @editable
    LockedImage : texture = MasterAssets.Locked  # Image when slot is locked
    @editable
    OnImage : texture = MasterAssets.Placeholder     # Image when slot is selected/active
    @editable
    OffImage : texture = MasterAssets.Placeholder  # Image when slot is inactive
    @editable
    SlotName : string = "Slot"              # Optional name for the slot
    @editable
    UnlockTrigger : trigger_device = trigger_device{}   # Trigger that Unlocks the Slot
    @editable
    SwitchDevice : switch_device = switch_device{}  # Switch that locks/unlocks the slot
    @editable
    CooldownTime : float = 5.0              # Cooldown time in seconds

    @editable
    MovementModulator : movement_modulator_device = movement_modulator_device{}  # Movement modulator for this slot
    @editable
    ItemGranter : item_granter_device = item_granter_device{}  # Grants item when slot is selected
    @editable
    ItemRemover : item_remover_device = item_remover_device{}  # Removes item when leaving slot

    # ADD THESE TWO LINES:
    @editable
    HasSlapper : logic = false  # Check this box if this slot has a slapper
    

# Per-player slot instance
player_slot := class:
    Config : slot_config
    ImageBlock : texture_block
    BorderImageBlock : texture_block
    CooldownText : text_block
    CooldownOverlay : color_block           # Dark overlay for cooldown
    var Unlocked : logic = false
    var OnCooldown : logic = false
    var CooldownRemaining : float = 0.0

        # Update the visual state of this slot
    UpdateVisual(IsCurrent : logic) : void =
        if (Unlocked = false):
            ImageBlock.SetImage(Config.LockedImage)
            ImageBlock.SetDesiredSize(vector2{X := 90.0, Y := 90.0})
            ImageBlock.SetTint(NamedColors.Gray)
            CooldownOverlay.SetOpacity(0.0)
            CooldownText.SetVisibility(widget_visibility.Hidden)
            BorderImageBlock.SetVisibility(widget_visibility.Hidden)
        else if (OnCooldown = true):
            # During cooldown - darken the slot
            if (IsCurrent = true):
                ImageBlock.SetImage(Config.OnImage)
                ImageBlock.SetDesiredSize(vector2{X := 110.0, Y := 110.0})
                BorderImageBlock.SetDesiredSize(vector2{X := 130.0, Y := 130.0})
                BorderImageBlock.SetVisibility(widget_visibility.Visible)
            else:
                ImageBlock.SetImage(Config.OffImage)
                ImageBlock.SetDesiredSize(vector2{X := 90.0, Y := 90.0})
                BorderImageBlock.SetVisibility(widget_visibility.Hidden)
            ImageBlock.SetTint(NamedColors.DarkGray)
            CooldownOverlay.SetOpacity(0.6)
            CooldownText.SetVisibility(widget_visibility.Visible)
        else:
            # Normal unlocked state
            CooldownOverlay.SetOpacity(0.0)
            CooldownText.SetVisibility(widget_visibility.Hidden)
            if (IsCurrent = true):
                ImageBlock.SetImage(Config.OnImage)
                ImageBlock.SetDesiredSize(vector2{X := 110.0, Y := 110.0})
                ImageBlock.SetTint(NamedColors.White)
                BorderImageBlock.SetDesiredSize(vector2{X := 130.0, Y := 130.0})
                BorderImageBlock.SetVisibility(widget_visibility.Visible)
            else:
                ImageBlock.SetImage(Config.OffImage)
                ImageBlock.SetDesiredSize(vector2{X := 90.0, Y := 90.0})  # ADD THIS - Reset size
                ImageBlock.SetTint(NamedColors.Gray)
                BorderImageBlock.SetDesiredSize(vector2{X := 130.0, Y := 130.0})  # ADD THIS - Keep consistent
                BorderImageBlock.SetVisibility(widget_visibility.Hidden)  # ADD THIS - Hide border
    
    UpdateCooldownDisplay(CooldownRemaining1 : float, CooldownText1 : text_block) : void =
        if (CooldownRemaining > 0.0):
            # Get integer part using Floor in a failure context
            if (IntegerPart := Floor[CooldownRemaining]):
                # Calculate decimal part and use Floor in a failure context
                if (DecimalPart := Floor[(CooldownRemaining - IntegerPart * 1.0) * 10.0]):
                    # Format as "X.Y" string
                    FormattedTime := "{IntegerPart}.{DecimalPart}"
                    CooldownText.SetText(S2M(FormattedTime))
                else:
                    # Fallback if decimal calculation fails
                    CooldownText.SetText(S2M("{IntegerPart}.0"))
            else:
                # Fallback if integer calculation fails
                CooldownText.SetText(S2M("0.0"))
        else:
            # Clear text when no cooldown
            CooldownText.SetText(S2M(""))

# Per-player hotbar instance
player_hotbar := class:
    var CurrentSlot : int = -1  # CHANGE THIS FROM 0 TO -1
    var Slots : []player_slot = array{}
    var Canvas : canvas = canvas{}
    var PlayerUI : ?player_ui = false
    var IsVFXActive : logic = false

# Handler class for unlock events (captures context)
unlock_handler := class:
    Player : player
    SlotIndex : int
    PlayerHotbars : [player]player_hotbar
    Manager : hotbar_ui_manager

    OnUnlockTriggered(Agent:?agent):void =
        Print("Unlock trigger for slot {SlotIndex} by player")
        if (Hotbar := PlayerHotbars[Player]):
            if (SlotIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[SlotIndex]):
                    set Slot.Unlocked = true
                    Manager.UpdatePlayerSlots(Hotbar)

# MODIFIED: Cooldown handler class - now includes Player reference
cooldown_handler := class:
    PlayerSlot : player_slot
    PlayerHotbar : player_hotbar
    Manager : hotbar_ui_manager
    Player : player  # ADDED: Player reference to manage input

    StartCooldown()<suspends> : void =
        # Only initialize if not already locked by OnActivate
        if (PlayerSlot.OnCooldown = false):
            set PlayerSlot.OnCooldown = true
            set PlayerSlot.CooldownRemaining = PlayerSlot.Config.CooldownTime

        Manager.UpdatePlayerSlots(PlayerHotbar)
        
        # ADDED: Unregister the player from ActivateSlotInput during cooldown
        if (Agent := agent[Player]):
            Manager.ActivateSlotInput.Unregister(Agent)
            Print("Unregistered player from activation input during cooldown")
        
        # Cooldown timer loop
        loop:
            if (PlayerSlot.CooldownRemaining <= 0.0):
                break
    
            # Pass tuple (CooldownRemaining, CooldownText) as argument
            PlayerSlot.UpdateCooldownDisplay((PlayerSlot.CooldownRemaining, PlayerSlot.CooldownText))
            Sleep(0.1)
            set PlayerSlot.CooldownRemaining = PlayerSlot.CooldownRemaining - 0.1
        
        # Cooldown finished
        set PlayerSlot.OnCooldown = false
        set PlayerSlot.CooldownRemaining = 0.0
        PlayerSlot.UpdateCooldownDisplay((PlayerSlot.CooldownRemaining, PlayerSlot.CooldownText))
        Manager.UpdatePlayerSlots(PlayerHotbar)
        Manager.UpdateSlotInputRegistration(Player, PlayerHotbar)
        
        # ADDED: Re-register the player for ActivateSlotInput after cooldown
        if (Agent := agent[Player]):
            Manager.ActivateSlotInput.Register(Agent)
            Print("Re-registered player for activation input after cooldown")
        
        Print("Cooldown finished for slot")

# Main hotbar UI manager with customizable slots
hotbar_ui_manager := class(creative_device):
    # Editable configurations for UI and input
    @editable
    Slot1 : slot_config = slot_config{}
    @editable
    Slot2 : slot_config = slot_config{}
    @editable
    Slot3 : slot_config = slot_config{}
    @editable
    Slot4 : slot_config = slot_config{}
    @editable
    Slot5 : slot_config = slot_config{}

    # ADD THIS LINE:
    @editable
    var MySlapController : ?SlapController = false

    # Side images configuration
    @editable
    SideImages : side_images_config = side_images_config{}
    
    @editable
    SlotLeftInput : input_trigger_device = input_trigger_device{}
    @editable
    SlotRightInput : input_trigger_device = input_trigger_device{}
    @editable
    ActivateSlotInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot1ActivateInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot2ActivateInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot3ActivateInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot4ActivateInput : input_trigger_device = input_trigger_device{}
    @editable
    Slot5ActivateInput : input_trigger_device = input_trigger_device{}
    @editable
    ResetMovementModulator : movement_modulator_device = movement_modulator_device{}  # Reset to normal movement

        @editable
    SwitchCooldownSeconds : float = 0.12   # tweak 0.08–0.20 as needed

    var SwitchLocked : [player]logic = map{}
    var PlayerSwitchStates : [player][int]logic = map{}  # Track switch states per player per slot

    LockSwitch(Player: player) : void =
        if (set SwitchLocked[Player] = true) {}
        spawn{UnlockSwitchAfterDelay(Player)}

    UnlockSwitchAfterDelay(Player:player)<suspends>:void =
        Sleep(SwitchCooldownSeconds)
        # Immediate assignment in failure context
        if (set SwitchLocked[Player] = false) {}

    OnSwitchOn_Slot0(Agent : agent) : void = HandleSwitchOn(Agent, 0)
    OnSwitchOff_Slot0(Agent : agent) : void = HandleSwitchOff(Agent, 0)
    OnSwitchOn_Slot1(Agent : agent) : void = HandleSwitchOn(Agent, 1)
    OnSwitchOff_Slot1(Agent : agent) : void = HandleSwitchOff(Agent, 1)
    OnSwitchOn_Slot2(Agent : agent) : void = HandleSwitchOn(Agent, 2)
    OnSwitchOff_Slot2(Agent : agent) : void = HandleSwitchOff(Agent, 2)
    OnSwitchOn_Slot3(Agent : agent) : void = HandleSwitchOn(Agent, 3)
    OnSwitchOff_Slot3(Agent : agent) : void = HandleSwitchOff(Agent, 3)
    OnSwitchOn_Slot4(Agent : agent) : void = HandleSwitchOn(Agent, 4)
    OnSwitchOff_Slot4(Agent : agent) : void = HandleSwitchOff(Agent, 4)

    HandleSwitchOn(Agent : agent, SlotIndex : int) : void =
        if (Player := player[Agent]):
            if (Hotbar := PlayerHotbars[Player]):
                if (SlotIndex < Hotbar.Slots.Length):
                    if (PlayerSlot := Hotbar.Slots[SlotIndex]):
                        set PlayerSlot.Unlocked = true
                        
                        if (Hotbar.CurrentSlot = -1):
                            set Hotbar.CurrentSlot = SlotIndex
                            HandleSlotChange(Player, Hotbar, -1, SlotIndex)
                        
                        UpdatePlayerSlots(Hotbar)
                        UpdateSlotInputRegistration(Player, Hotbar)

    HandleSwitchOff(Agent : agent, SlotIndex : int) : void =
        if (Player := player[Agent]):
            if (Hotbar := PlayerHotbars[Player]):
                if (SlotIndex < Hotbar.Slots.Length):
                    if (PlayerSlot := Hotbar.Slots[SlotIndex]):
                        set PlayerSlot.Unlocked = false
                        
                        if (Hotbar.CurrentSlot = SlotIndex):
                            set Hotbar.CurrentSlot = FindNextUnlockedRight(Hotbar, SlotIndex, Player)
                        
                        UpdatePlayerSlots(Hotbar)
                        UpdateSlotInputRegistration(Player, Hotbar)


    # Store all slot configs in array for easy access
    var SlotConfigs : []slot_config = array{}
    # Map to store each player's hotbar
    var PlayerHotbars : [player]player_hotbar = map{}

    OnBegin<override>()<suspends> : void =
        Print("Hotbar UI Manager Starting...")

        if (SC := MySlapController?):
            Print("SlapController reference found!")
        else:
            Print("WARNING: SlapController not set in editor!")
        
        # Enable input devices first
        SlotLeftInput.Enable()
        SlotRightInput.Enable()
        ActivateSlotInput.Enable()
        Slot1ActivateInput.Enable()
        Slot2ActivateInput.Enable()
        Slot3ActivateInput.Enable()
        Slot4ActivateInput.Enable()
        Slot5ActivateInput.Enable()

        Slot1.MovementModulator.Disable()
        Slot2.MovementModulator.Disable()
        Slot3.MovementModulator.Disable()
        Slot4.MovementModulator.Disable()
        Slot5.MovementModulator.Disable()

        # Enable all switch devices
        Slot1.SwitchDevice.Enable()
        Slot2.SwitchDevice.Enable()
        Slot3.SwitchDevice.Enable()
        Slot4.SwitchDevice.Enable()
        Slot5.SwitchDevice.Enable()
        
        # Cache configs
        set SlotConfigs = array{Slot1, Slot2, Slot3, Slot4, Slot5}
    
        # Subscribe to input events
        SlotLeftInput.PressedEvent.Subscribe(OnSlotLeft)
        SlotRightInput.PressedEvent.Subscribe(OnSlotRight)
        ActivateSlotInput.PressedEvent.Subscribe(OnActivate)
        Slot1ActivateInput.PressedEvent.Subscribe(OnActivateSlot1)
        Slot2ActivateInput.PressedEvent.Subscribe(OnActivateSlot2)
        Slot3ActivateInput.PressedEvent.Subscribe(OnActivateSlot3)
        Slot4ActivateInput.PressedEvent.Subscribe(OnActivateSlot4)
        Slot5ActivateInput.PressedEvent.Subscribe(OnActivateSlot5)
    
        # Subscribe to join/leave BEFORE touching current players
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
    
        # Let controllers/UI exist (prevents "registered too early")
        Sleep(0.1)
    
        # Now set up and register any players already here
        for (Player : GetPlayspace().GetPlayers()):
            SetupPlayer(Player)
    
        for (Player : GetPlayspace().GetPlayers()):
            if (Agent := agent[Player]):
                SlotLeftInput.Register(Agent)
                SlotRightInput.Register(Agent)
                ActivateSlotInput.Register(Agent)

        Slot1.SwitchDevice.TurnedOnEvent.Subscribe(OnSwitchOn_Slot0)
        Slot1.SwitchDevice.TurnedOffEvent.Subscribe(OnSwitchOff_Slot0)
        Slot2.SwitchDevice.TurnedOnEvent.Subscribe(OnSwitchOn_Slot1)
        Slot2.SwitchDevice.TurnedOffEvent.Subscribe(OnSwitchOff_Slot1)
        Slot3.SwitchDevice.TurnedOnEvent.Subscribe(OnSwitchOn_Slot2)
        Slot3.SwitchDevice.TurnedOffEvent.Subscribe(OnSwitchOff_Slot2)
        Slot4.SwitchDevice.TurnedOnEvent.Subscribe(OnSwitchOn_Slot3)
        Slot4.SwitchDevice.TurnedOffEvent.Subscribe(OnSwitchOff_Slot3)
        Slot5.SwitchDevice.TurnedOnEvent.Subscribe(OnSwitchOn_Slot4)
        Slot5.SwitchDevice.TurnedOffEvent.Subscribe(OnSwitchOff_Slot4)
    
        Print("Hotbar UI Manager Ready!")

    OnActivateSlot1(Agent: agent) : void = SetAndActivate(Agent, 0)
    OnActivateSlot2(Agent: agent) : void = SetAndActivate(Agent, 1)
    OnActivateSlot3(Agent: agent) : void = SetAndActivate(Agent, 2)
    OnActivateSlot4(Agent: agent) : void = SetAndActivate(Agent, 3)
    OnActivateSlot5(Agent: agent) : void = SetAndActivate(Agent, 4)

    SetAndActivate(Agent: agent, Index: int) : void =
        if (Player := player[Agent], Hotbar := PlayerHotbars[Player]):
            if (Index >= 0 and Index < Hotbar.Slots.Length):
                OldSlot := Hotbar.CurrentSlot  # ADD THIS LINE
                set Hotbar.CurrentSlot = Index
                UpdatePlayerSlots(Hotbar)
                HandleSlotChange(Player, Hotbar, OldSlot, Index)  # ADD THIS LINE
                UpdateSlotInputRegistration(Player, Hotbar)
                OnActivate(Agent)  # reuse your existing activation (cooldown checks, etc.)

    UpdateSlotInputRegistration(Player: player, Hotbar: player_hotbar) : void =
        if (Agent := agent[Player]):
            # Unregister ALL per-slot inputs for this player
            Slot1ActivateInput.Unregister(Agent)
            Slot2ActivateInput.Unregister(Agent)
            Slot3ActivateInput.Unregister(Agent)
            Slot4ActivateInput.Unregister(Agent)
            Slot5ActivateInput.Unregister(Agent)
    
            # Register ONLY the current slot (if valid & unlocked & not on cooldown)
            if (Hotbar.CurrentSlot >= 0 and Hotbar.CurrentSlot < Hotbar.Slots.Length):
                if (Cur := Hotbar.Slots[Hotbar.CurrentSlot]):
                    if (Cur.Unlocked = true and Cur.OnCooldown = false):
                        case (Hotbar.CurrentSlot):
                            0 => Slot1ActivateInput.Register(Agent)
                            1 => Slot2ActivateInput.Register(Agent)
                            2 => Slot3ActivateInput.Register(Agent)
                            3 => Slot4ActivateInput.Register(Agent)
                            4 => Slot5ActivateInput.Register(Agent)
                            _ => {}
                

    
    
    OnPlayerAdded(Player : player) : void =
        SetupPlayer(Player)
        if (Agent := agent[Player]):
            SlotLeftInput.Register(Agent)
            SlotRightInput.Register(Agent)
            ActivateSlotInput.Register(Agent)
        
    
    OnPlayerRemoved(Player : player) : void =
        if (Hotbar := PlayerHotbars[Player]):
            # Clear VFX before removing
            if(SC := MySlapController?):
                SC.ClearVFXTrigger.Trigger(Player)
            
            # Disable current slot's movement modulator before removing player
            if (Hotbar.CurrentSlot >= 0 and Hotbar.CurrentSlot < Hotbar.Slots.Length):
                if (CurrentSlot := Hotbar.Slots[Hotbar.CurrentSlot]):
                    if (CurrentSlot.Unlocked = true):
                        CurrentSlot.Config.MovementModulator.Disable()
            
            # Unregister from all inputs
            if (Agent := agent[Player]):
                SlotLeftInput.Unregister(Agent)
                SlotRightInput.Unregister(Agent)
                ActivateSlotInput.Unregister(Agent)
                Slot1ActivateInput.Unregister(Agent)
                Slot2ActivateInput.Unregister(Agent)
                Slot3ActivateInput.Unregister(Agent)
                Slot4ActivateInput.Unregister(Agent)
                Slot5ActivateInput.Unregister(Agent)
            
            if (UI := Hotbar.PlayerUI?):
                UI.RemoveWidget(Hotbar.Canvas)
            if (set PlayerHotbars[Player] = player_hotbar{}) {}
    
    SetupPlayer(Player : player) : void =
        Print("Setting up hotbar for player")
        NewHotbar := player_hotbar{}
        CreatePlayerUI(NewHotbar)
        if (set PlayerHotbars[Player] = NewHotbar):
            if (Agent := agent[Player]):
                SlotLeftInput.Register(Agent)
                SlotRightInput.Register(Agent)
                ActivateSlotInput.Register(Agent)
            if (PlayerUI := GetPlayerUI[Player]):
                PlayerUI.AddWidget(NewHotbar.Canvas)
                set NewHotbar.PlayerUI = option{PlayerUI}
            UpdatePlayerSlots(NewHotbar)
        
            for (SlotIndex -> PlayerSlot : NewHotbar.Slots):
                PlayerSlot.Config.UnlockTrigger.Enable()
            
                Helper := slot_unlock_helper{
                    Manager := Self,
                    PlayerSlot := PlayerSlot,
                    PlayerHotbar := NewHotbar,
                    Player := Player
                }
            
                PlayerSlot.Config.UnlockTrigger.TriggeredEvent.Subscribe(Helper.OnUnlockTriggered)
            
            # Subscribe to switch events for each slot
            for (SlotIndex -> PlayerSlot : NewHotbar.Slots):
                if (Config := SlotConfigs[SlotIndex]):
                    # Create handler for switch ON
                    OnHandler := switch_on_handler{
                        Player := Player,
                        SlotIndex := SlotIndex,
                        Manager := Self
                    }
                    Config.SwitchDevice.TurnedOnEvent.Subscribe(OnHandler.OnSwitchTurnedOn)
                    
                    # Create handler for switch OFF
                    OffHandler := switch_off_handler{
                        Player := Player,
                        SlotIndex := SlotIndex,
                        Manager := Self
                    }
                    Config.SwitchDevice.TurnedOffEvent.Subscribe(OffHandler.OnSwitchTurnedOff)
            
            # ADD THIS: Spawn async initialization to avoid race condition
            spawn{InitializePlayerSwitchStates(Player, NewHotbar)}

    # ADD THIS NEW FUNCTION:
    InitializePlayerSwitchStates(Player : player, NewHotbar : player_hotbar)<suspends> : void =
        # Wait for switch devices to be ready for this player
        Sleep(0.2)
        
        # Check initial switch states for this player
        for (SlotIndex -> PlayerSlot : NewHotbar.Slots):
            if (Config := SlotConfigs[SlotIndex]):
                if (Config.SwitchDevice.GetCurrentState[Player]):
                    set PlayerSlot.Unlocked = true
                    Print("Initial state: Slot {SlotIndex} UNLOCKED for player")
                else:
                    set PlayerSlot.Unlocked = false
                    Print("Initial state: Slot {SlotIndex} LOCKED for player")
        
        # If no slots are unlocked and CurrentSlot is -1, try to find first unlocked slot
        if (NewHotbar.CurrentSlot = -1):
            var Found : logic = false
            for (Index -> Slot : NewHotbar.Slots):
                if (Found = false and Slot.Unlocked = true):
                    set NewHotbar.CurrentSlot = Index
                    set Found = true
                    # Apply movement modulator and items for initial slot
                    if (Agent := agent[Player]):
                        if (SlotData := NewHotbar.Slots[Index]):
                            SlotData.Config.MovementModulator.Enable()
                            SlotData.Config.MovementModulator.Activate(Agent)
                            SlotData.Config.ItemGranter.GrantItem(Agent)
                            
                            # Show VFX/slapper if this slot has one
                            if (SlotData.Config.HasSlapper = true):
                                if (SC := MySlapController?):
                                    SC.ShowHandVFX(Player, true)
                                    set NewHotbar.IsVFXActive = true
                                    Print("Initial setup: Showed hand VFX")
                            
                            Print("Initial setup: Applied movement modulator and granted item for slot {Index}")
        
        # Update visuals after setting initial states
        UpdatePlayerSlots(NewHotbar)
        UpdateSlotInputRegistration(Player, NewHotbar)
            

            # UI construction logic
    CreatePlayerUI(Hotbar : player_hotbar) : void =
        # Create left side image
        LeftImage := texture_block{
            DefaultImage := SideImages.LeftImage,
            DefaultDesiredSize := vector2{X := 200.0, Y := 64.0}
        }
        
        # Create right side image  
        RightImage := texture_block{
            DefaultImage := SideImages.RightImage,
            DefaultDesiredSize := vector2{X := 90.0, Y := 64.0}
        }
        
        # Create left side text
        LeftText := text_block{
            DefaultText := S2M(SideImages.LeftText),
            DefaultTextColor := SideImages.TextColor,
            DefaultShadowColor := SideImages.ShadowColor,
            DefaultShadowOffset := option{SideImages.ShadowOffset},
            DefaultShadowOpacity := 1.0,                # ← add this
            DefaultTextOpacity := 1.0,
            DefaultTextSize := SideImages.TextSize
        }
        
        # Create right side text
        RightText := text_block{
            DefaultText := S2M(SideImages.RightText),
            DefaultTextColor := SideImages.TextColor,
            DefaultShadowColor := SideImages.ShadowColor,
            DefaultShadowOpacity := 1.0,                # ← add this
            DefaultShadowOffset := option{SideImages.ShadowOffset},
            DefaultTextOpacity := 1.0,
            DefaultTextSize := SideImages.TextSize
        }
        
        # Create left side overlay (image with text on top)
        LeftSideWidget := overlay{
            Slots := array{
                overlay_slot{
                    Widget := LeftImage,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment := vertical_alignment.Center
                },
                overlay_slot{
                    Widget := LeftText,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment := vertical_alignment.Top,  # Changed to Top
                    Padding := margin{Top := -45.0}  # Add some padding from top edge
                }
            }
        }
        
        # Create right side overlay (image with text on top)
        RightSideWidget := overlay{
            Slots := array{
                overlay_slot{
                    Widget := RightImage,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment := vertical_alignment.Center
                },
                overlay_slot{
                    Widget := RightText,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment := vertical_alignment.Top,  # Changed to Top
                    Padding := margin{Top := -45.0}  # Add some padding from top edge
                }
            }
        }
        
        # Create main horizontal container that includes images and slots
        MainContainer := stack_box{
            Orientation := orientation.Horizontal,
            Slots := array{
                # Left side widget (image + text)
                stack_box_slot{
                    Widget := LeftSideWidget,
                    HorizontalAlignment := horizontal_alignment.Center,
                    VerticalAlignment := vertical_alignment.Center,
                    Padding := margin{Right := -10.0}  # Small gap between image and slots
                }
            }
        }
    
        # Create player slots with cooldown UI elements
        set Hotbar.Slots = for (Config : SlotConfigs):
            ImageBlock := texture_block{
                DefaultImage := Config.OffImage
                DefaultDesiredSize := vector2{X := 100.0, Y := 100.0}  # ADD THIS BACK
            }
            BorderImageBlock := texture_block{
                DefaultImage := MasterAssets.SlotBorder
                #DefaultDesiredSize := vector2{X := 130.0, Y := 130.0}  # ADD THIS TOO
            }
            CooldownText := text_block{
                DefaultText := S2M(""),
                DefaultTextColor := NamedColors.White,
                DefaultShadowColor := NamedColors.Black,
                DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}},
                DefaultShadowOpacity := 1.0,                # ← add this
                DefaultTextOpacity := 1.0
            }
            CooldownOverlay := color_block{
                DefaultColor := NamedColors.Black,
                DefaultOpacity := 0.0
            }
            NewSlot := player_slot{
                Config := Config,
                ImageBlock := ImageBlock,
                BorderImageBlock := BorderImageBlock,
                CooldownText := CooldownText,
                CooldownOverlay := CooldownOverlay
            }
            # Set initial size to locked state
            NewSlot.ImageBlock.SetDesiredSize(vector2{X := 90.0, Y := 90.0})
            NewSlot.BorderImageBlock.SetVisibility(widget_visibility.Hidden)
            NewSlot
        
        # Build UI widgets for each slot and add to main container
        for (Index -> PlayerSlot : Hotbar.Slots):
            Background := color_block{
                DefaultColor := NamedColors.Black,
                DefaultOpacity := 0.5,
                DefaultDesiredSize := vector2{X := 110.0, Y := 110.0}
            }
            
            # Create overlay with background, border, image, cooldown overlay, and text
            SlotWidget := overlay{
                Slots := array{
                    overlay_slot{
                        Widget := Background,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget := PlayerSlot.BorderImageBlock,  # Add border layer here (behind image)
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Center
                    },
                    overlay_slot{
                        Widget := PlayerSlot.ImageBlock,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Center
                    },
                    overlay_slot{
                        Widget := PlayerSlot.CooldownOverlay,
                        HorizontalAlignment := horizontal_alignment.Fill,
                        VerticalAlignment := vertical_alignment.Fill
                    },
                    overlay_slot{
                        Widget := PlayerSlot.CooldownText,
                        HorizontalAlignment := horizontal_alignment.Center,
                        VerticalAlignment := vertical_alignment.Center
                    }
                }
            }
            
            # Add each slot widget to the main container
            MainContainer.AddWidget(stack_box_slot{
                Widget := SlotWidget,
                HorizontalAlignment := horizontal_alignment.Center,
                VerticalAlignment := vertical_alignment.Center,
                Padding := margin{Left := 5.0, Right := 5.0}
            })
        
        # Add right side widget to the container at the end
        MainContainer.AddWidget(stack_box_slot{
            Widget := RightSideWidget,
            HorizontalAlignment := horizontal_alignment.Center,
            VerticalAlignment := vertical_alignment.Center,
            Padding := margin{Left := 0.0}  # Small gap between slots and image
        })
        
        # Set the canvas with the complete container
        set Hotbar.Canvas = canvas{
            Slots := array{
                canvas_slot{
                    Widget := MainContainer,
                    Anchors := anchors{
                        Minimum := vector2{X := 0.5, Y := 0.9},
                        Maximum := vector2{X := 0.5, Y := 0.9}
                    },
                    Alignment := vector2{X := 0.5, Y := 0.5},
                    ZOrder := 100
                }
            }
        }

    UpdatePlayerSlots(Hotbar : player_hotbar) : void =
        for (Index -> PlayerSlot : Hotbar.Slots):
            IsCurrent := logic{Index = Hotbar.CurrentSlot}
            PlayerSlot.UpdateVisual(IsCurrent)

                            # Handle slot change effects (movement modulators and items)
    HandleSlotChange(Player : player, Hotbar : player_hotbar, OldSlot : int, NewSlot : int) : void =
        Print("Handling slot change from {OldSlot} to {NewSlot}")
        spawn{HandleSlotChangeAsync(Player, Hotbar, OldSlot, NewSlot)}

    HandleSlotChangeAsync(Player : player, Hotbar : player_hotbar, OldSlot : int, NewSlot : int)<suspends> : void =
        if (Agent := agent[Player]):
            # First, reset movement to default
            ResetMovementModulator.Enable()
            ResetMovementModulator.Activate(Agent)
            Print("Reset movement to default")
            
            # Remove old slot's item
            if (OldSlot >= 0 and OldSlot < Hotbar.Slots.Length):
                if (OldSlotData := Hotbar.Slots[OldSlot]):
                    if (OldSlotData.Unlocked = true):
                        OldSlotData.Config.ItemRemover.Remove(Agent)
            
            # Apply new slot's movement modulator and grant item
            if (NewSlot >= 0 and NewSlot < Hotbar.Slots.Length):
                if (NewSlotData := Hotbar.Slots[NewSlot]):
                    if (NewSlotData.Unlocked = true):
                        NewSlotData.Config.MovementModulator.Enable()
                        NewSlotData.Config.MovementModulator.Activate(Agent)
                        NewSlotData.Config.ItemGranter.GrantItem(Agent)
                        Print("Activated movement modulator for slot {NewSlot}")
    
            # Handle slapper VFX - ONLY if actually changing slots AND VFX was already active
            if (OldSlot <> NewSlot):
                if(SC := MySlapController?):
                    # ALWAYS clear ALL VFX first
                    SC.ClearVFXTrigger.Trigger(Player)
                    
                    # Wait for clear to process
                    Sleep(0.1)
                    
                    # Then show hand for new slot if it has a slapper AND VFX was previously active
                    if (NewSlot >= 0 and NewSlot < Hotbar.Slots.Length):
                        if (NewSlotData := Hotbar.Slots[NewSlot]):
                            if (NewSlotData.Config.HasSlapper = true):
                                SC.ShowHandVFX(Player, true)
                                set Hotbar.IsVFXActive = true

    # Helper function to find the next unlocked slot to the left
    FindNextUnlockedLeft(Hotbar : player_hotbar, StartIndex : int, Player : player) : int =
        var NewIndex : int = StartIndex
        var Checked : int = 0
        
        loop:
            # Move left (with wrap-around)
            if (NewIndex > 0):
                set NewIndex = NewIndex - 1
            else:
                set NewIndex = SlotConfigs.Length - 1
            
            # Check if this slot is unlocked
            if (NewIndex >= 0 and NewIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[NewIndex]):
                    if (Slot.Unlocked = true):
                        if (Slot.Config.SwitchDevice.GetCurrentState[Player]):
                            return NewIndex
            
            # Increment check counter to avoid infinite loop
            set Checked = Checked + 1
            if (Checked >= SlotConfigs.Length):
                # No unlocked slots found, return original
                return StartIndex
                
            # Continue searching
            
    # Helper function to find the next unlocked slot to the right
    FindNextUnlockedRight(Hotbar : player_hotbar, StartIndex : int, Player : player) : int =
        var NewIndex : int = StartIndex
        var Checked : int = 0
        
        loop:
            # Move right (with wrap-around)
            if (NewIndex < SlotConfigs.Length - 1):
                set NewIndex = NewIndex + 1
            else:
                set NewIndex = 0
            
            # Check if this slot is unlocked
            if (NewIndex >= 0 and NewIndex < Hotbar.Slots.Length):
                if (Slot := Hotbar.Slots[NewIndex]):
                    if (Slot.Unlocked = true):
                        if (Slot.Config.SwitchDevice.GetCurrentState[Player]):
                            return NewIndex
            
            # Increment check counter to avoid infinite loop
            set Checked = Checked + 1
            if (Checked >= SlotConfigs.Length):
                # No unlocked slots found, return original
                return StartIndex
                
            # Continue searching

    OnSlotLeft(Agent : agent) : void =
        if (Player := player[Agent], Hotbar := PlayerHotbars[Player]):
            if (L := SwitchLocked[Player], L = true): 
                return
            LockSwitch(Player)
    
            OldSlot := Hotbar.CurrentSlot
            NextSlot := FindNextUnlockedLeft(Hotbar, OldSlot, Player)
            if (NextSlot = OldSlot): 
                return
            set Hotbar.CurrentSlot = NextSlot
            UpdatePlayerSlots(Hotbar)                       # keep your existing call
            HandleSlotChange(Player, Hotbar, OldSlot, NextSlot)
            UpdateSlotInputRegistration(Player, Hotbar)
            
    
    OnSlotRight(Agent : agent) : void =
        if (Player := player[Agent], Hotbar := PlayerHotbars[Player]):
            if (L := SwitchLocked[Player], L = true):
                return
            LockSwitch(Player)
            OldSlot := Hotbar.CurrentSlot
            NextSlot := FindNextUnlockedRight(Hotbar, OldSlot, Player)
            if (NextSlot = OldSlot):
                return
            set Hotbar.CurrentSlot = NextSlot
            UpdatePlayerSlots(Hotbar)
            HandleSlotChange(Player, Hotbar, OldSlot, NextSlot)
            UpdateSlotInputRegistration(Player, Hotbar)
                

    # MODIFIED: OnActivate now passes Player to cooldown handler
    OnActivate(Agent : agent) : void =
        if (Player := player[Agent]):
            if (Hotbar := PlayerHotbars[Player]):
                if (Hotbar.CurrentSlot >= 0 and Hotbar.CurrentSlot < Hotbar.Slots.Length):
                    if (CurrentSlot := Hotbar.Slots[Hotbar.CurrentSlot]):
                        # Check if the current slot is unlocked
                        if (CurrentSlot.Unlocked = false):
                            Print("Cannot activate locked slot {Hotbar.CurrentSlot}")
                            return
                        
                        # Check if slot is on cooldown
                        if (CurrentSlot.OnCooldown = true):
                            Print("Slot {Hotbar.CurrentSlot} is on cooldown")
                            return
                        
                                                # Slot is unlocked and not on cooldown - activate it
                        if (CurrentConfig := SlotConfigs[Hotbar.CurrentSlot]):
                            Print("Player activated: {CurrentConfig.SlotName}")
                            ValidSlot := Hotbar.CurrentSlot

                            # LOCK NOW (prevents second press)
                            set CurrentSlot.OnCooldown = true
                            set CurrentSlot.CooldownRemaining = CurrentSlot.Config.CooldownTime
                            UpdatePlayerSlots(Hotbar)
                            UpdateSlotInputRegistration(Player, Hotbar)
                            if (Agent1 := agent[Player]):
                                ActivateSlotInput.Unregister(Agent1)

                            HandleSlotActivation(Player, ValidSlot)
                            
                            # MODIFIED: Start cooldown with Player reference
                            CooldownHandler := cooldown_handler{
                                PlayerSlot := CurrentSlot,
                                PlayerHotbar := Hotbar,
                                Manager := Self,
                                Player := Player  # ADDED: Pass the player
                            }
                            spawn{CooldownHandler.StartCooldown()}
            
    # Handle what happens when a slot is activated
    HandleSlotActivation(Player : player, SlotIndex : int) : void =
        if (Hotbar := PlayerHotbars[Player]):
            set Hotbar.IsVFXActive = true

        if (Config := SlotConfigs[SlotIndex]):
            # Check if this slot has a slapper
            if (Config.HasSlapper = true):
                # Call the slap controller's input function
                if(SC := MySlapController?):
                    if(Agent := agent[Player]):
                        SC.OnInputPressed(Agent)  # Manually trigger slap

        if (Config := SlotConfigs[SlotIndex]):
            # Example activation logic based on slot
            case (SlotIndex):
                0 =>
                    Print("Slot 1 activated: {Config.SlotName}")
                    # Add slot 1 specific logic
                1 =>
                    Print("Slot 2 activated: {Config.SlotName}")
                    # Add slot 2 specific logic
                2 =>
                    Print("Slot 3 activated: {Config.SlotName}")
                    # Add slot 3 specific logic
                3 =>
                    Print("Slot 4 activated: {Config.SlotName}")
                    # Add slot 4 specific logic
                4 =>
                    Print("Slot 5 activated: {Config.SlotName}")
                    # Add slot 5 specific logic
                _ =>
                    Print("Unknown slot")