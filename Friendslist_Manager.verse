using { /Fortnite.com/Devices }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Simulation }
using { /Verse.org/Colors }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Characters }
using { /Verse.org/Random }

# Persistable player profile with stable ID
player_profile_data := class<final><persistable>:
    StableId : string = ""
    Friends : []string = array{}  # Store friend IDs
    PendingRequests : []string = array{}
    CurrentBase : int = 0

    # Add this right after player_profile_data class definition
MakePlayerProfileData<constructor>(OldProfile : player_profile_data)<transacts> := player_profile_data:
    StableId := OldProfile.StableId
    Friends := OldProfile.Friends
    PendingRequests := OldProfile.PendingRequests
    CurrentBase := OldProfile.CurrentBase

# Represents a single class/base entry
class_entry := class<concrete>:
    @editable
    ClassSelector : class_and_team_selector_device = class_and_team_selector_device{}
    @editable
    BaseZone : mutator_zone_device = mutator_zone_device{}
    @editable
    Barriers : []barrier_device = array{} 
    @editable
    BaseIndex : int = 0

    # Wrapper so a button can call a void method with the correct (:widget_message)->void signature
remove_handler_wrapper := class:
    Owner : player
    FriendID : string
    Manager : player_base_manager   # instance that has MakeRemoveHandler

    OnClickHandler(Msg : widget_message) : void =
        Manager.MakeRemoveHandler(Owner, FriendID)

add_handler_wrapper := class:
    Owner : player
    TargetId : string
    Manager : player_base_manager
    OnClickHandler(Msg : widget_message) : void =
        Manager.MakeAddHandler(Owner, TargetId)
        
player_base_manager := class(creative_device):
    @editable
    ClassEntries : []class_entry = array{}
    
    @editable
    OpenUITrigger : trigger_device = trigger_device{}

    PersistenceManager : Base_Persistence_Manager = Base_Persistence_Manager{}
    
    # Maps for runtime data
    var PlayerProfiles : [player]player_profile_data = map{}
    var PlayersByID : [string]player = map{}  # ID -> Player lookup
    var PlayerUIs : [player]widget = map{}
    var PlayerClasses : [player]int = map{}
    var LastEnteredZone : [player]int = map{}

    OnBegin<override>()<suspends> : void =
        OpenUITrigger.TriggeredEvent.Subscribe(OnTriggerActivated)
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        
        # Initialize existing players
        for (Player : GetPlayspace().GetPlayers()):
            InitializePlayer(Player)
        
        # Subscribe to class selectors
        for (Entry : ClassEntries):
            Entry.ClassSelector.ClassSwitchedEvent.Subscribe(OnClassChanged)

        for (Entry : ClassEntries):
            Entry.BaseZone.AgentEntersEvent.Subscribe(OnPlayerEntersZone)

                
        # Handler that checks which zone was entered
    OnPlayerEntersZone(Agent : agent) : void =
        if (Player := player[Agent]):
            # Check each zone to see if this player is in it
            for (Entry : ClassEntries):
                AgentsInZone := Entry.BaseZone.GetAgentsInVolume()
                
                # Check if our player is in this zone
                var PlayerInThisZone : logic = false
                for (ZoneAgent : AgentsInZone):
                    if (ZonePlayer := player[ZoneAgent]):
                        if (ZonePlayer = Player):
                            set PlayerInThisZone = true
                
                if (PlayerInThisZone = true):
                    # This is the zone they entered!
                    # Remove from all barriers
                    for (E : ClassEntries):
                        for (Barrier : E.Barriers):  # Loop through barrier array
                            Barrier.RemoveFromIgnoreList(Player)
                    
                    # Add to this specific base's barriers
                    for (Barrier : Entry.Barriers):  # Loop through barrier array
                        Barrier.AddToIgnoreList(Player)
                    
                    # Update tracking
                    if (set PlayerClasses[Player] = Entry.BaseIndex):
                        # Update profile
                        if (Profile := PlayerProfiles[Player]):
                            var NewProfile : player_profile_data = player_profile_data{
                                StableId := Profile.StableId
                                Friends := Profile.Friends
                                PendingRequests := Profile.PendingRequests
                                CurrentBase := Entry.BaseIndex
                            }
                            if (set PlayerProfiles[Player] = NewProfile):
                                Print("Player {Profile.StableId} entered base {Entry.BaseIndex}")
                            
                            # Grant friends access
                            for (FriendID : Profile.Friends):
                                if (FriendPlayer := PlayersByID[FriendID]):
                                    for (Barrier : Entry.Barriers):  # Loop through barrier array
                                        Barrier.AddToIgnoreList(FriendPlayer)
                    
                    return  # Found the zone, exit
    
    MakeAddHandler(Owner : player, TargetId : string) : void =
        if (OwnerProfile := Self.PlayerProfiles[Owner]):
            MyId := OwnerProfile.StableId
            if (TargetId = "" or TargetId = MyId):
                return
    
            for (F : OwnerProfile.Friends):
                if (F = TargetId):
                    return
    
            # Use the constructor pattern like the steal manager
            if (set Self.PlayerProfiles[Owner] = player_profile_data{
                Friends := OwnerProfile.Friends + array{TargetId}
                MakePlayerProfileData<constructor>(OwnerProfile)
            }):
                # Save to persistence
                if (PlayerStatsTable := PlayerStatsMap[Owner]):
                    if (set PlayerStatsMap[Owner] = player_stats_table{
                        FriendsList := OwnerProfile.Friends + array{TargetId}
                        MakePlayerStatsTable<constructor>(PlayerStatsTable)
                    }):
                        Print("Friends list saved")
                
                if (FriendPlayer := PlayersByID[TargetId]):
                    GrantFriendAccess(Owner, FriendPlayer)
                
                Self.ShowPlayerUI(Owner)
            
    GrantFriendAccess(Owner : player, Friend : player) : void =
        # Friend gets access to Owner's base
        if (OwnerProfile := PlayerProfiles[Owner]):
            for (Entry : ClassEntries):
                if (Entry.BaseIndex = OwnerProfile.CurrentBase):
                    for (Barrier : Entry.Barriers):  # Loop through barrier array
                        Barrier.AddToIgnoreList(Friend)
        
        # Owner gets access to Friend's base (mutual access)
        if (FriendProfile := PlayerProfiles[Friend]):
            for (Entry : ClassEntries):
                if (Entry.BaseIndex = FriendProfile.CurrentBase):
                    for (Barrier : Entry.Barriers):  # Loop through barrier array
                        Barrier.AddToIgnoreList(Owner)
                    
    
    # Generates a unique ID string for a player
    GeneratePlayerID(Player : player) : string =
        # Get current simulation time
        TimeStamp : float = GetSimulationElapsedTime()
        # Get a random number between 1000 and 9999
        RandomNum : int = GetRandomInt(1000, 9999)
        # Combine timestamp and random number for uniqueness
        return "Player_{TimeStamp}_{RandomNum}"
        
    
    InitializePlayer(Player : player) : void =
        # Check if player already has a profile
        if (ExistingProfile := PlayerProfiles[Player]):
            # Player reconnected, update ID map
            if (set PlayersByID[ExistingProfile.StableId] = Player):
                Print("Player reconnected with ID: {ExistingProfile.StableId}")
        else:
            # New player, create profile
            NewID := GeneratePlayerID(Player)
            NewProfile := player_profile_data{
                StableId := NewID
                Friends := array{}
                PendingRequests := array{}
                CurrentBase := 0
            }
            if (set PlayerProfiles[Player] = NewProfile):
                if (set PlayersByID[NewID] = Player):
                    Print("New player initialized with ID: {NewID}")
    
    OnPlayerAdded(Player : player) : void =
        InitializePlayer(Player)
    
    OnPlayerRemoved(Player : player) : void =
        # Remove from online map but keep profile
        if (Profile := PlayerProfiles[Player]):
            # Check if the player ID exists in the map in a failure context
            if (ExistingPlayer := PlayersByID[Profile.StableId]):
                # Create a new map without the removed player
                var NewPlayersByID : [string]player = map{}
                for (ID -> CurrentPlayer : PlayersByID):
                    if (ID <> Profile.StableId):
                        if (set NewPlayersByID[ID] = CurrentPlayer) {}
                set PlayersByID = NewPlayersByID
    
    RemoveKeyFromMap(OldMap : [string]player, Key : string) : [string]player =
        var NewMap : [string]player = map{}
        for (K -> V : OldMap):
            if (K <> Key):
                if (set NewMap[K] = V) {}
        return NewMap
    
    OnTriggerActivated(Agent : ?agent) : void =
        if (Player := player[Agent?]):
            ShowPlayerUI(Player)
    
    ShowPlayerUI(Player : player) : void =
        if (PlayerUI := GetPlayerUI[Player]):
            # Remove existing UI if open
            if (ExistingWidget := PlayerUIs[Player]):
                PlayerUI.RemoveWidget(ExistingWidget)
            
            NewUI := CreateFriendsUI(Player)
            if (set PlayerUIs[Player] = NewUI):
                PlayerUI.AddWidget(NewUI, player_ui_slot{
                    InputMode := ui_input_mode.All
                    ZOrder := 10
                })
                
                # Lock player movement
                if (Character := Player.GetFortCharacter[]):
                    Character.PutInStasis(stasis_args{
                        AllowTurning := false
                        AllowFalling := false
                        AllowEmotes := false

                        
                    })
    

                    # Safely render a player's display name (message, not string)
    PlayerNameMsg<localizes>(P:player) : message = "{P}"

    # Build as string, convert to message at the end
    FormatFriendsListMsg(Profile : player_profile_data) : message =
        if (Profile.Friends.Length = 0):
            return StringToMessage("Friends: (none)")

        var outStr : string = "Friends:\n"
        for (Id : Profile.Friends):
            if (PlayersByID[Id]):
                # Friend online — we show the StableId here; real name is shown in the Online Players list
                set outStr = outStr + "• " + Id + " [ONLINE]\n"
            else:
                set outStr = outStr + "• " + Id + " [OFFLINE]\n"

        return StringToMessage(outStr)

    IsAlreadyFriend(Profile : player_profile_data, TargetId : string) : logic =
        for (F : Profile.Friends):
            if (F = TargetId):
                return true
        return false

    
    CreateFriendsUI(Player : player) : widget =
        MainCanvas := canvas{}
    
        # --- Dim background ---
        FullScreenBG := color_block{ 
            DefaultColor := NamedColors.Black
            DefaultOpacity := 0.6 
        }
        MainCanvas.AddWidget(canvas_slot{
            Widget := FullScreenBG
            Anchors := anchors{ Minimum := vector2{X := 0.0, Y := 0.0}, Maximum := vector2{X := 1.0, Y := 1.0} }
        })
    
        # --- Profile + Close button ---
        Profile := if (P := PlayerProfiles[Player]) then P else player_profile_data{}
        CloseButton := button_loud{ DefaultText := StringToMessage("CLOSE") }
        CloseButton.OnClick().Subscribe(OnCloseButtonClicked)
    
        # ================= LEFT: Players in Lobby =================
        LeftPanel := CreateCardPanel(NamedColors.DarkBlue, NamedColors.White, 0.01)
    
        # Header centered inside the card
        PlayersOnlineText := text_block{
            DefaultText := StringToMessage("Players Online: {GetPlayspace().GetPlayers().Length}")
            DefaultTextColor := NamedColors.White
            DefaultTextSize := 42.0
        }
        LeftPanel.AddWidget(canvas_slot{
            Widget := PlayersOnlineText,
            Anchors := anchors{ Minimum := vector2{X := 0.50, Y := 0.08}, Maximum := vector2{X := 0.50, Y := 0.08} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
    
        # Title above the card
        LeftTitleShadow := text_block{
            DefaultText := StringToMessage("Players in Lobby")
            DefaultTextColor := NamedColors.Black
            DefaultTextSize := 72.0
        }
        LeftTitle := text_block{
            DefaultText := StringToMessage("Players in Lobby")
            DefaultTextColor := NamedColors.White
            DefaultTextSize := 72.0
        }
        LeftTitleCenterX := 0.29
        LeftTitleCenterY := 0.14
    
        MainCanvas.AddWidget(canvas_slot{
            Widget := LeftTitleShadow,
            Anchors := anchors{ Minimum := vector2{X := LeftTitleCenterX, Y := LeftTitleCenterY + 0.005},
                                Maximum := vector2{X := LeftTitleCenterX, Y := LeftTitleCenterY + 0.005} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
        MainCanvas.AddWidget(canvas_slot{
            Widget := LeftTitle,
            Anchors := anchors{ Minimum := vector2{X := LeftTitleCenterX, Y := LeftTitleCenterY},
                                Maximum := vector2{X := LeftTitleCenterX, Y := LeftTitleCenterY} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
    
        # Place LEFT card
        MainCanvas.AddWidget(canvas_slot{
            Widget := LeftPanel,
            Anchors := anchors{ Minimum := vector2{X := 0.12, Y := 0.18}, Maximum := vector2{X := 0.46, Y := 0.68} }
        })
    
                # --- Online players (names + "ADD FRIEND"/"ADDED") on the LEFT ---
        var Y : float = 0.20
        Step := 0.08

        for (P2 : GetPlayspace().GetPlayers()):
            # name (shows everyone, including yourself)
            NameRow := text_block{
                DefaultText := PlayerNameMsg(P2),
                DefaultTextColor := NamedColors.White
            }
            LeftPanel.AddWidget(canvas_slot{
                Widget := NameRow,
                Anchors := anchors{
                    Minimum := vector2{X := 0.10, Y := Y},
                    Maximum := vector2{X := 0.62, Y := Y + Step - 0.01}
                }
            })

            # only show a button for OTHER players
            if (P2 <> Player):
                TargetId := if (Prof2 := Self.PlayerProfiles[P2]) then Prof2.StableId else ""

                # inline friend check (no function call => no 'no_rollback' issues)
                var AlreadyFriend : logic = false
                if (OwnerProf := Self.PlayerProfiles[Player]):
                    for (F : OwnerProf.Friends):
                        if (F = TargetId):
                            set AlreadyFriend = true


                AddBtn := button_quiet{}  # same button; text depends on state
                if (AlreadyFriend = true):
                    AddBtn.SetText(StringToMessage("ADDED"))
                    # no click subscription => inert
                else:
                    AddBtn.SetText(StringToMessage("ADD FRIEND"))
                    AddWrap := add_handler_wrapper{ Owner := Player, TargetId := TargetId, Manager := Self }
                    AddBtn.OnClick().Subscribe(AddWrap.OnClickHandler)

                LeftPanel.AddWidget(canvas_slot{
                    Widget := AddBtn,
                    Anchors := anchors{
                        Minimum := vector2{X := 0.66, Y := Y},
                        Maximum := vector2{X := 0.92, Y := Y + Step - 0.01}
                    }
                })

            set Y = Y + Step


    
        # ================= RIGHT: Friends List =================
        RightPanel := CreateCardPanel(NamedColors.DarkRed, NamedColors.White, 0.01)
    
        RightHeader := text_block{
            DefaultText := StringToMessage("Friends")
            DefaultTextColor := NamedColors.White
            DefaultTextSize := 42.0
        }
        RightPanel.AddWidget(canvas_slot{
            Widget := RightHeader,
            Anchors := anchors{ Minimum := vector2{X := 0.50, Y := 0.08}, Maximum := vector2{X := 0.50, Y := 0.08} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
    
        RightTitleShadow := text_block{
            DefaultText := StringToMessage("Friends List")
            DefaultTextColor := NamedColors.Black
            DefaultTextSize := 72.0
        }
        RightTitle := text_block{
            DefaultText := StringToMessage("Friends List")
            DefaultTextColor := NamedColors.White
            DefaultTextSize := 72.0
        }
        RightTitleCenterX := 0.71
        RightTitleCenterY := 0.14
    
        MainCanvas.AddWidget(canvas_slot{
            Widget := RightTitleShadow,
            Anchors := anchors{ Minimum := vector2{X := RightTitleCenterX, Y := RightTitleCenterY + 0.005},
                                Maximum := vector2{X := RightTitleCenterX, Y := RightTitleCenterY + 0.005} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
        MainCanvas.AddWidget(canvas_slot{
            Widget := RightTitle,
            Anchors := anchors{ Minimum := vector2{X := RightTitleCenterX, Y := RightTitleCenterY},
                                Maximum := vector2{X := RightTitleCenterX, Y := RightTitleCenterY} },
            Alignment := vector2{X := 0.5, Y := 0.5},
            SizeToContent := true
        })
    
        # Place RIGHT card
        MainCanvas.AddWidget(canvas_slot{
            Widget := RightPanel,
            Anchors := anchors{ Minimum := vector2{X := 0.54, Y := 0.18}, Maximum := vector2{X := 0.88, Y := 0.68} }
        })
    
        # --- Friends list (aligned with left list start) ---
        var FY : float = 0.20
        FStep := 0.08
    
        if (Profile.Friends.Length = 0):
            RightPanel.AddWidget(canvas_slot{
                Widget := text_block{
                    DefaultText := StringToMessage("No Current Friends"),
                    DefaultTextColor := NamedColors.White
                },
                Anchors := anchors{
                    Minimum := vector2{X := 0.10, Y := FY},
                    Maximum := vector2{X := 0.90, Y := FY + FStep - 0.01}
                }
            })
        else:
            for (FriendID : Profile.Friends):
                if (FP := PlayersByID[FriendID]):
                    RightPanel.AddWidget(canvas_slot{
                        Widget := text_block{
                            DefaultText := PlayerNameMsg(FP),
                            DefaultTextColor := NamedColors.White
                        },
                        Anchors := anchors{
                            Minimum := vector2{X := 0.10, Y := FY},
                            Maximum := vector2{X := 0.60, Y := FY + FStep - 0.01}
                        }
                    })
                else:
                    RightPanel.AddWidget(canvas_slot{
                        Widget := text_block{
                            DefaultText := StringToMessage("(offline)"),
                            DefaultTextColor := NamedColors.White
                        },
                        Anchors := anchors{
                            Minimum := vector2{X := 0.10, Y := FY},
                            Maximum := vector2{X := 0.60, Y := FY + FStep - 0.01}
                        }
                    })
    
                RmBtn := button_quiet{ DefaultText := StringToMessage("Remove") }
                Wrapper := remove_handler_wrapper{ Owner := Player, FriendID := FriendID, Manager := Self }
                RmBtn.OnClick().Subscribe(Wrapper.OnClickHandler)
    
                RightPanel.AddWidget(canvas_slot{
                    Widget := RmBtn,
                    Anchors := anchors{
                        Minimum := vector2{X := 0.65, Y := FY},
                        Maximum := vector2{X := 0.92, Y := FY + FStep - 0.01}
                    }
                })
    
                set FY = FY + FStep
    
        # --- Close button ---
        MainCanvas.AddWidget(canvas_slot{
            Widget := CloseButton,
            Anchors := anchors{ Minimum := vector2{X := 0.40, Y := 0.75}, Maximum := vector2{X := 0.60, Y := 0.82} }
        })
    
        return MainCanvas
        
        
    
    CreatePanel(BGColor : color) : canvas =
        Panel := canvas{}
        BG := color_block{DefaultColor := BGColor, DefaultOpacity := 0.9}
        Panel.AddWidget(canvas_slot{
            Widget := BG
            Anchors := anchors{Minimum := vector2{X := 0.0, Y := 0.0}, Maximum := vector2{X := 1.0, Y := 1.0}}
        })
        return Panel

    CreateCardPanel(BGColor : color, BorderColor : color, Thick : float) : canvas =
        # A panel with a visible border (BorderColor) and an inner background (BGColor)
        P := canvas{}
    
        # Border (full size)
        Border := color_block{ DefaultColor := BorderColor, DefaultOpacity := 1.0 }
        P.AddWidget(canvas_slot{
            Widget := Border
            Anchors := anchors{
                Minimum := vector2{X := 0.0, Y := 0.0}
                Maximum := vector2{X := 1.0, Y := 1.0}
            }
        })
    
        # Inner background (slightly inset to reveal border)
        Inner := color_block{ DefaultColor := BGColor, DefaultOpacity := 0.90 }
        P.AddWidget(canvas_slot{
            Widget := Inner
            Anchors := anchors{
                Minimum := vector2{X := Thick, Y := Thick}
                Maximum := vector2{X := 1.0 - Thick, Y := 1.0 - Thick}
            }
        })
    
        return P
        
    
    FormatFriendsList(Profile : player_profile_data) : string =
        if (Profile.Friends.Length = 0):
            return "Friends: (none)"
        
        var FormattedList : string = "Friends:\n"
        for (FriendID : Profile.Friends):
            # Check if friend is online
            if (PlayersByID[FriendID]):
                set FormattedList = FormattedList + "• {FriendID} [ONLINE]\n"
            else:
                set FormattedList = FormattedList + "• {FriendID} [OFFLINE]\n"
        
        return FormattedList
    

    
    OnCloseButtonClicked(Message : widget_message) : void =
        if (Player := player[Message.Player]):
            CloseUI(Player)
    
    CloseUI(Player : player) : void =
        if (PlayerUI := GetPlayerUI[Player], Widget := PlayerUIs[Player]):
            PlayerUI.RemoveWidget(Widget)
            if (set PlayerUIs[Player] = canvas{}):
                # Unlock player
                if (Character := Player.GetFortCharacter[]):
                    Character.ReleaseFromStasis()

    # Removes CapturedId from Owner's friends and refreshes the UI
    MakeRemoveHandler(Owner : player, CapturedId : string) : void =
        if (OwnerProfile := Self.PlayerProfiles[Owner]):
            var NewFriends : []string = array{}
            for (ID : OwnerProfile.Friends):
                if (ID <> CapturedId):
                    set NewFriends = NewFriends + array{ID}
            
            if (set Self.PlayerProfiles[Owner] = player_profile_data{
                Friends := NewFriends
                MakePlayerProfileData<constructor>(OwnerProfile)
            }):
                # Save to persistence
                if (PlayerStatsTable := PlayerStatsMap[Owner]):
                    if (set PlayerStatsMap[Owner] = player_stats_table{
                        FriendsList := NewFriends
                        MakePlayerStatsTable<constructor>(PlayerStatsTable)
                    }):
                        Print("Friend removed and saved")
                
                Self.ShowPlayerUI(Owner)

    OnClassChanged(Agent : agent) : void =
        if (Player := player[Agent]):
            # Just clear their access when they change class
            for (Entry : ClassEntries):
                for (Barrier : Entry.Barriers):  # Loop through barrier array
                    Barrier.RemoveFromIgnoreList(Player)
            
            # Optional: Reset their base tracking
            if (set PlayerClasses[Player] = -1):
                Print("Class changed - select a base")
                        
    
 

