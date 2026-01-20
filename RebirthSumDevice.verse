using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Class to encapsulate a set of trackers, main tracker, switch, and target sum
tracker_set := class<concrete>:
    @editable
    Trackers : []tracker_device = array{}

    @editable
    MainTracker : tracker_device = tracker_device{}

    @editable
    Switch : switch_device = switch_device{}

    @editable
    TargetSum : int = 10

# Main device to manage multiple tracker sets
multi_tracker_manager := class(creative_device):
    @editable
    TrackerSets : []tracker_set = array{}

    # Track switch states per player per tracker set
    var SwitchStates : [agent][int]logic = map{}

    OnBegin<override>()<suspends> : void =
        Playspace := Self.GetPlayspace()
        Playspace.PlayerAddedEvent().Subscribe(OnPlayerAdded)
        Playspace.PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

        # Initialize for existing players
        for (Player : Playspace.GetPlayers()):
            OnPlayerAdded(Player)

                # Start polling loop
        spawn{ UpdateTrackersLoop() }

    UpdateTrackersLoop()<suspends> : void =
        loop:
            Sleep(0.1)  # Check every 0.1 seconds
            for (Player : GetPlayspace().GetPlayers()):
                if (Agent := agent[Player]):
                    UpdateAllTrackers(Agent)
    
    UpdateAllTrackers(Agent : agent) : void =
        for (SetIndex -> TrackerSet : TrackerSets):
            var CurrentSum : int = 0
            
            for (Tracker : TrackerSet.Trackers):
                set CurrentSum += Tracker.GetValue(Agent)
            
            TrackerSet.MainTracker.SetValue(Agent, CurrentSum)
            
            # Switch logic
            if (PlayerStates := SwitchStates[Agent]):
                # Get current switch state (default to false if not found)
                var IsSwitchOn : logic = false
                if (State := PlayerStates[SetIndex]):
                    set IsSwitchOn = State
                
                # Turn switch ON if sum reached and currently OFF
                if (CurrentSum >= TrackerSet.TargetSum, IsSwitchOn = false):
                    var UpdatedStates : [int]logic = map{}
                    for (K -> V : PlayerStates):
                        if (set UpdatedStates[K] = V) {}
                    if (set UpdatedStates[SetIndex] = true):
                        if (set SwitchStates[Agent] = UpdatedStates):
                            TrackerSet.Switch.TurnOn(Agent)
                
                # Turn switch OFF if sum dropped below and currently ON
                else if (CurrentSum < TrackerSet.TargetSum, IsSwitchOn = true):
                    var UpdatedStates : [int]logic = map{}
                    for (K -> V : PlayerStates):
                        if (set UpdatedStates[K] = V) {}
                    if (set UpdatedStates[SetIndex] = false):
                        if (set SwitchStates[Agent] = UpdatedStates):
                            TrackerSet.Switch.TurnOff(Agent)

    OnPlayerAdded(Player : player) : void =
        if (Agent := agent[Player]):
            var PlayerStates : [int]logic = map{}
            # Initialize all tracker sets to false
            for (SetIndex -> TrackerSet : TrackerSets):
                if (set PlayerStates[SetIndex] = false) {}
            # Now set the initialized map
            if (set SwitchStates[Agent] = PlayerStates) {}

    OnPlayerRemoved(Player : player) : void =
        if (Agent := agent[Player]):
            if (set SwitchStates[Agent] = map{}):
                Print("Player removed from switch state tracking")
