using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Assets }

# Utility for string->message conversion (for text_block compatibility)
StringToMessage1<localizes>(InString : string) : message = "{InString}"



# ===== Helpers (put these near the top of the file) =====
# “+/-X -> Total” message for HUD
CurrencyHUDMsg<localizes>(Name : string, Sign : string, Delta : string, Total : string) : message =
    "{Total}"

# int -> string (we’ll keep it simple; no abbreviations needed)
IntToString(Value:int):string = "{Value}"

# Proxy for your Widget Blueprint. 
# In the WBP, expose the Text Block as a variable named `AmountText`.
currency_wbp := class:
    Root       : canvas     = canvas{}
    AmountText : text_block = text_block{}

CanvasTextWidget := class<concrete>:
    @editable Prefix : string = ""
    @editable Suffix : string = ""
    @editable Message : string = ""  
    @editable Color  : color = NamedColors.White
    @editable Justification : text_justification = text_justification.Left
    @editable TextSize : int = 22
    @editable Position : CanvasWidgetPosition = CanvasWidgetPosition{}


    GetNewWidget() : text_block =
        TB := text_block{
            DefaultText := StringToMessage1("{Prefix}{Message}{Suffix}")
            DefaultTextColor := Color
            DefaultTextSize := TextSize * 1.0
            DefaultJustification := Justification
        }
        return TB


CanvasWidgetPosition := class<concrete>:
    @editable MinimumAnchor : vector2 = vector2{X := 0.0, Y := 0.0}
    @editable MaximumAnchor : vector2 = vector2{X := 0.0, Y := 0.0}   # fixed px sizing
    @editable Alignment     : vector2 = vector2{X := 0.0, Y := 0.0}
    @editable Position      : vector2 = vector2{X := 0.0, Y := 0.0}   # Left/Top (px)
    @editable Size          : vector2 = vector2{X := 220.0, Y := 60.0}# Width/Height (px)
    @editable ZOrder        : type{_X : int where _X >= 0, _X <= 2147483647} = 0  

    MakeCanvasSlot(Widget : widget, UseNativeSize : logic) : canvas_slot =
        if (UseNativeSize = true):
            return canvas_slot{
                Widget := Widget
                Anchors := anchors{ Minimum := MinimumAnchor, Maximum := MaximumAnchor }
                Alignment := Alignment
                Offsets := margin{ Left := Position.X, Top := Position.Y }
                ZOrder := ZOrder  
            }
        else:
            return canvas_slot{
                Widget := Widget
                Anchors := anchors{ Minimum := MinimumAnchor, Maximum := MaximumAnchor }
                Alignment := Alignment
                Offsets := margin{
                    Left   := Position.X
                    Top    := Position.Y
                    Right  := Size.X
                    Bottom := Size.Y
                }
                ZOrder := ZOrder  
            }
    

CanvasImageWidget := class<concrete>:
    @editable Image    : texture = MasterAssets.Placeholder
    @editable Position : CanvasWidgetPosition = CanvasWidgetPosition{}

    GetNewWidget() : texture_block =
        TB := texture_block{ DefaultImage := Image }
        TB.SetDesiredSize(Position.Size)
        return TB

        
# === end helpers ===

# UI configuration for currency display
currency_ui_config := class<concrete>:
    @editable
    ShowAmount : logic = true
    @editable
    ShowBoostAmount : logic = false
    @editable
    ShowPopupImage : logic = false
    @editable BG : ?CanvasImageWidget = false
    @editable AmountText : ?CanvasTextWidget = false
    @editable HUDDevice : ?hud_message_device = false
    @editable PopupHUDDevice : ?hud_message_device = false 
    AmountText2 : text_block = text_block{}

currency := class<concrete>:
    @editable
    Name : string = ""
    @editable
    Prefix : string = ""
    @editable
    ShowOnStart : logic = false
    @editable
    BaseCollectionChance : float = 1.0
    @editable
    MinAmount : int = 0
    @editable
    MaxAmount : int = 100
    @editable
    UIConfig : currency_ui_config = currency_ui_config{}
    

player_currency_data := class:
    var Amount : int = 0
    var BoostAmount : int = 0
    var ChanceBonus : int = 0
    var PlayerCompletedTimes : [player][]float = map{}
    
    # ADD THESE NEW LINES:
    var EconomyManager : ?economy_manager = false
    
    # Room reward configuration
    var RoomRewards : []tuple(string, int, int) = array{
        ("Gold", 10, 25),      # Room 1: Gold 10-25
        ("Gold", 20, 40),      # Room 2: Gold 20-40
        ("Gold", 30, 60)       # Room 3: Gold 30-60
        # Add more as needed for your rooms
    }

    # Currency effect types for shop transactions
currency_effect_type := enum:
    Amount
    Boost
    Chance

# Define what player gains from shop
currency_gain := class<concrete>:
    @editable CurrencyName : string = ""
    @editable Amount : int = 1
    @editable Type : currency_effect_type = currency_effect_type.Amount

# Define what player must pay in shop
currency_cost := class<concrete>:
    @editable CurrencyName : string = ""
    @editable Amount : int = 1

currency_modifier := class<concrete>:
    var Manager : ?economy_manager = false  # Keep it optional
    
    @editable
    ActivateTrigger : trigger_device = trigger_device{}
    
    @editable
    SuccessTrigger : trigger_device = trigger_device{}
    
    @editable
    FailureTrigger : trigger_device = trigger_device{}
    
    @editable
    CurrencyGains : []currency_gain = array{}
    
    @editable
    CurrencyCosts : []currency_cost = array{}
    
    
    SetManager(EconManager : economy_manager):void =
        set Manager = option{EconManager}
        ActivateTrigger.TriggeredEvent.Subscribe(OnTriggered)
    
    OnTriggered(MAgent : ?agent):void =
        if(Agent := MAgent?):
            spawn{ProcessModification(Agent)}
    
    ProcessModification(Agent : agent)<suspends>:void =
        if (Player := player[Agent]):
            if (not Player.IsActive[]):  # ← ADD THIS
                return
            if (M := Manager?):
                CanAffordResult := M.CanAfford(Player, CurrencyCosts)
                if(CanAffordResult = true):
                    M.SpendCurrencies(Player, CurrencyCosts)
                    M.ApplyGains(Player, CurrencyGains)
                    SuccessTrigger.Trigger(Agent)
                else:
                    FailureTrigger.Trigger(Agent)

PopUpCreator := class():
    var PopUpCanvas : canvas = canvas{}

    InitializePopUp(Agent : agent) : void =
        if (Player := player[Agent], PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(PopUpCanvas)

    ShowCurrencyPopUp(Player : player, Manager : economy_manager, CurrencyName : string, Amount : float, HUD : hud_message_device) : void =
        if (Amount = 0.0):
            return

        Sign : string = if (Amount >= 0.0) { "+" } else { "-" }
        AbsF  : float  = if (Amount < 0.0) { -Amount } else { Amount }

        if (AbsInt := Int[AbsF]):
            # Call GetCurrencyByName OUTSIDE the if condition
            MaybeCur := Manager.GetCurrencyByName(CurrencyName)
            if (Cur := MaybeCur?):
                Msg := StringToMessage1("{Sign}{Cur.Prefix}{Manager.FormatNumberIntWithSuffix(AbsInt)}")
                HUD.SetText(Msg)
                HUD.SetDisplayTime(Manager.PopupDisplayTime)
                HUD.Show(Player)
        
                
economy_manager := class(creative_device):

    @editable
    var Currencies : []currency = array{}

    @editable
    ShopModifiers : []currency_modifier = array{}  # Make it an array with 's' at the end

    @editable
    CurrencyWidgetClass : currency_wbp = currency_wbp{}

    @editable
    PopupHUDPool : []hud_message_device = array{}   # <- assign 3–5 popup devices in UEFN
    
    @editable
    PopupDisplayTime : float = 0.9                  # seconds; tweak in Details panel

    @editable
    TDPersistenceManager : Base_TD_Persistence_Manager = Base_TD_Persistence_Manager{}



    var PlayerCurrencyData : [player][string]player_currency_data = map{}
    var PlayerCurrencyWidgets : [player][string]tuple(canvas, text_block) = map{}

    var PlayerCurrencyWBPText : [player][string]text_block = map{}

    # Pop-up system
    var PlayerPopUps : [player]PopUpCreator = map{}

    var NextPopupIdx : [player]int = map{}          # per-player index for pool rotation

    OnBegin<override>()<suspends>:void =
        for (Shop : ShopModifiers):
            Shop.SetManager(Self)  # Initialize each shop
        for (Player : GetPlayspace().GetPlayers()):
            if (Player.IsActive[]):
                InitializePlayer(Player)
        GetPlayspace().PlayerAddedEvent().Subscribe(InitializePlayer)
        GetPlayspace().PlayerRemovedEvent().Subscribe(CleanupPlayer)

    GetPopupHUD(Player : player, Cur : currency) : ?hud_message_device =
        # Prefer the pool if provided; else fall back to the per-currency PopupHUDDevice
        Len : int = PopupHUDPool.Length
        if (Len > 0):
            # read current per-player index (default 0)
            var idx : int = 0
            if (Prev := NextPopupIdx[Player]):
                set idx = Prev
    
            # wrap without modulus
            if (idx >= Len):
                set idx = 0
    
            # ARRAY ACCESS MUST BE IN A FAILURE CONTEXT (decides):
            if (Dev := PopupHUDPool[idx]):
                # advance & wrap for next time
                var next : int = idx + 1
                if (next >= Len):
                    set next = 0
                if (set NextPopupIdx[Player] = next) {}
    
                return option{Dev}
        
        # ✅ ONLY use PopupHUDDevice - don't fall back to main HUD
        if (D := Cur.UIConfig.PopupHUDDevice?):
            return option{D}
    
        # ❌ REMOVED THE FALLBACK TO HUDDevice - this was causing the bug!
        return false
        
    
        
    

    ShowDeltaPopup(Player : player, Cur : currency, Delta : int) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (Delta = 0):
            return
    
        DevOpt : ?hud_message_device = Self.GetPopupHUD(Player, Cur)   # <- call OUTSIDE failure context
        if (Dev := DevOpt?):                                           # <- now safe to unwrap
            if (PopUp := PlayerPopUps[Player]):
                PopUp.ShowCurrencyPopUp(Player, Self, Cur.Name, Delta * 1.0, Dev)
        
        

        
    ShowTotalHUD(Player : player, Cur : currency) : void =
        if (not Player.IsActive[]):
            return
        if (Dev := Cur.UIConfig.HUDDevice?):
            Total : int = Self.GetCurrencyAmount(Player, Cur.Name)
            # ADD Currency.Prefix HERE:
            Dev.SetText(StringToMessage1("{Cur.Prefix}{Self.FormatNumberIntWithSuffix(Total)}"))
            Dev.Show(Player)
                

    InitializePlayer(Player : player) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        var CurrencyMap : [string]player_currency_data = map{}
        
        for (Currency : Currencies):
            if (set CurrencyMap[Currency.Name] = player_currency_data{}) {}
        
        # Set player data first
        if (set PlayerCurrencyData[Player] = CurrencyMap) {}

        # Load saved currency data from persistence
        TDPersistenceManager.InitializePlayer(Player)
        SavedCurrencies := TDPersistenceManager.LoadCurrencyData(Player)
        for (SavedCurrency : SavedCurrencies):
            if (var PlayerData : [string]player_currency_data = PlayerCurrencyData[Player]):
                if (CurrencyData := PlayerData[SavedCurrency.CurrencyName]):
                    # Restore saved values
                    NewData := player_currency_data{
                        Amount := SavedCurrency.Amount
                        BoostAmount := SavedCurrency.BoostAmount
                        ChanceBonus := SavedCurrency.ChanceBonus
                    }
                    if (set PlayerData[SavedCurrency.CurrencyName] = NewData) {}
                    if (set PlayerCurrencyData[Player] = PlayerData) {}
        
        # Initialize pop-up system
        NewPopUp := PopUpCreator{}
        if (set PlayerPopUps[Player] = NewPopUp) {}
        NewPopUp.InitializePopUp(Player)
        # Initialize empty widget map
        if (set PlayerCurrencyWidgets[Player] = map{}) {}
        
        # Now create UI for each currency
        for (Currency : Currencies):
            if (Currency.ShowOnStart = true):
                CreateCurrencyUI(Player, Currency)
                Self.ShowTotalHUD(Player, Currency)
                # Show HUD on spawn with initial value of 0

    CreateCurrencyUI(Player : player, Currency : currency) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (PlayerUI := GetPlayerUI[Player]):
            MainCanvas := canvas{}
    
                        # --- Optional BG ---
            if (Bg := Currency.UIConfig.BG?):
                BgWidget := Bg.GetNewWidget()
                MainCanvas.AddWidget(Bg.Position.MakeCanvasSlot(BgWidget, false))

                    # ----- Spawn your custom WBP and keep the text handle -----
            # (This gives you a second, designer-made place to show the amount)
            W := currency_wbp{}                              # instance of your WBP
            WText := W.AmountText                                    # exposed text_block from WBP

            # You can place the WBP anywhere; simplest is just add it as-is:
            PlayerUI.AddWidget(W.Root)

            # --- Amount text ---
            if (TextCfg := Currency.UIConfig.AmountText?):
                AmountTB := TextCfg.GetNewWidget()
                Alignment := vector2{X := 0.5, Y := 0.5}
                AmountTB.SetJustification(TextCfg.Justification)

                # decide which rect to use for the text box
                PosSrc : CanvasWidgetPosition =
                    if (Bg := Currency.UIConfig.BG?) { Bg.Position } else { TextCfg.Position }

                # ensure the slot has a real box (we keep the user’s anchors/alignment/position)
                SlotPos : CanvasWidgetPosition = CanvasWidgetPosition{
                    MinimumAnchor := PosSrc.MinimumAnchor
                    MaximumAnchor := PosSrc.MaximumAnchor
                    Alignment     := PosSrc.Alignment
                    Position      := PosSrc.Position
                    Size          := if (Bg := Currency.UIConfig.BG?) { Bg.Position.Size } else { PosSrc.Size }
                }

                MainCanvas.AddWidget(SlotPos.MakeCanvasSlot(AmountTB, false))  # false => use Size as the box

                # store refs
                if (var WM : [string]tuple(canvas, text_block) = PlayerCurrencyWidgets[Player]):
                    if (set WM[Currency.Name] = (MainCanvas, AmountTB)) {}
                    if (set PlayerCurrencyWidgets[Player] = WM) {}
                else:
                    if (set PlayerCurrencyWidgets[Player] = map{Currency.Name => (MainCanvas, AmountTB)}) {}

                        # also keep the WBP text ref per currency
            if (var WMap : [string]text_block = PlayerCurrencyWBPText[Player]):
                if (set WMap[Currency.Name] = WText) {}
                if (set PlayerCurrencyWBPText[Player] = WMap) {}
            else:
                if (set PlayerCurrencyWBPText[Player] = map{Currency.Name => WText}) {}

    
            # attach canvas
            PlayerUI.AddWidget(MainCanvas)
                
                
                
    

    UpdateCurrencyUI(Player : player, CurrencyName : string) : void =
        if (not Player.IsActive[]):
            return
        if (WidgetMap := PlayerCurrencyWidgets[Player]):
            if (Widgets := WidgetMap[CurrencyName]):
                AmountText := Widgets(1)
                if (PlayerData := PlayerCurrencyData[Player]):
                    if (CurrencyData := PlayerData[CurrencyName]):
                        MaybeCurrency := GetCurrencyByName(CurrencyName)
                        if (Currency := MaybeCurrency?):
                            if (TextCfg := Currency.UIConfig.AmountText?):
                                # CHANGE THIS LINE to use Currency.Prefix instead of TextCfg.Prefix:
                                DisplayText : string = "{Currency.Prefix}{TextCfg.Prefix}{FormatNumberIntWithSuffix(CurrencyData.Amount)}{TextCfg.Suffix}"
                                AmountText.SetText(StringToMessage1(DisplayText))
    
                                if (WMap := PlayerCurrencyWBPText[Player]):
                                    if (WText2 := WMap[CurrencyName]):
                                        WText2.SetText(StringToMessage1(DisplayText))


    RemoveCurrencyUI(Player : player, CurrencyName : string) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (WidgetMap := PlayerCurrencyWidgets[Player]):
            if (Widgets := WidgetMap[CurrencyName]):
                Canvas := Widgets(0)
                if (PlayerUI := GetPlayerUI[Player]):
                    PlayerUI.RemoveWidget(Canvas)
            # Build a new map without CurrencyName
            var NewWidgetMap : [string]tuple(canvas, text_block) = map{}
            for (Key -> Value : WidgetMap, Key <> CurrencyName):
                if (set NewWidgetMap[Key] = Value) {}
            if (set PlayerCurrencyWidgets[Player] = NewWidgetMap) {}

    # Remove all currency UIs for a player (on leave, or by trigger)
    CleanupPlayer(Player : player) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (WidgetMap := PlayerCurrencyWidgets[Player]):
            for (CurrencyName -> Widgets : WidgetMap):
                Canvas := Widgets(0)
                if (PlayerUI := GetPlayerUI[Player]):
                    PlayerUI.RemoveWidget(Canvas)
            if (set PlayerCurrencyWidgets[Player] = map{}) {} # Clear reference

    AddCurrency(Player : player, CurrencyName : string, Amount : int) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        if (var PlayerData : [string]player_currency_data = PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                # Create new data
                NewData := player_currency_data{
                    Amount := CurrencyData.Amount + Amount
                    BoostAmount := CurrencyData.BoostAmount  
                    ChanceBonus := CurrencyData.ChanceBonus
                }
                # Update the inner map
                if (set PlayerData[CurrencyName] = NewData) {}
                # Update the outer map
                if (set PlayerCurrencyData[Player] = PlayerData) {}
                
                # ✅ SAVE TO PERSISTENCE
                TDPersistenceManager.SaveCurrency(Player, CurrencyName, NewData.Amount, NewData.BoostAmount, NewData.ChanceBonus)
                
                # Now update UI
                UpdateCurrencyUI(Player, CurrencyName)
    
                MaybeCur := GetCurrencyByName(CurrencyName)  # returns ?currency
                if (Cur := MaybeCur?):
                    Self.ShowDeltaPopup(Player, Cur, Amount)
                    Self.ShowTotalHUD(Player, Cur)
                    
    # Safely get player's currency amount
    GetCurrencyAmount(Player : player, CurrencyName : string) : int =
        if (PlayerData := PlayerCurrencyData[Player]):
            if (CurrencyData := PlayerData[CurrencyName]):
                return CurrencyData.Amount
        return 0
    # Check if player can afford multiple currency costs
    CanAfford(Player : player, Costs : []currency_cost) : logic =
        for (Cost : Costs):
            CurrentAmount := GetCurrencyAmount(Player, Cost.CurrencyName)
            if (CurrentAmount < Cost.Amount):
                return false
        return true

    # Spend currencies (subtract amounts)
    SpendCurrencies(Player : player, Costs : []currency_cost) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        for (Cost : Costs):
            AddCurrency(Player, Cost.CurrencyName, -Cost.Amount)

    # Apply currency gains (add amounts)
    ApplyGains(Player : player, Gains : []currency_gain) : void =
        if (not Player.IsActive[]):  # ← ADD THIS
            return
        for (Gain : Gains):
            AddCurrency(Player, Gain.CurrencyName, Gain.Amount)

                # Helper to get currency configuration by name
    GetCurrencyByName(Name : string) : ?currency =
        for (Currency : Currencies):
            if (Currency.Name = Name):
                return option{Currency}
        return false

# ---------- Number formatting helpers ----------
    FormatNumberWithSuffix(Number : float) : string =
        # Show 0 exactly
        if (Number = 0.0):
            return "0"

        # Handle negatives while keeping suffix logic simple
        Sign := if (Number < 0.0){ "-"} else { "" }
        var NormalizedNumber : float = Abs(Number)
        var SuffixIndex : int = 0

        # Calculate suffix index using logarithm (more efficient than loop)
        if (NormalizedNumber >= 1000.0):
            if (Magnitude := Floor[Log(10.0, NormalizedNumber) / 3.0]):
                set SuffixIndex = Magnitude
                if (SuffixIndex >= Suffixes.Length):
                    set SuffixIndex = Suffixes.Length - 1
                set NormalizedNumber = NormalizedNumber / Pow(10.0, Magnitude * 3.0)

        # ✅ FIXED: Only show decimal if < 100 AND decimal part is NOT zero
        var FormattedNumber : string = ""
        if (NormalizedNumber < 100.0):
            if (IntPart := Int[NormalizedNumber]):
                if (DecimalPart := Int[(NormalizedNumber - (IntPart * 1.0)) * 10.0]):
                    # ✅ Only add decimal if it's NOT zero
                    if (DecimalPart > 0):
                        set FormattedNumber = "{IntPart}.{DecimalPart}"
                    else:
                        set FormattedNumber = "{IntPart}"
                else:
                    set FormattedNumber = "{IntPart}"
            else:
                set FormattedNumber = "0"
        else:
            # Whole numbers for 100K+, 1M+, 999M+, etc.
            if (IntPart := Int[NormalizedNumber]):
                set FormattedNumber = "{IntPart}"
            else:
                set FormattedNumber = "0"

        if (Suffix := Suffixes[SuffixIndex]):
            return "{Sign}{FormattedNumber}{Suffix}"
        else:
            return "{Sign}{FormattedNumber}"

    FormatNumberIntWithSuffix(N : int) : string = FormatNumberWithSuffix(N * 1.0)

    