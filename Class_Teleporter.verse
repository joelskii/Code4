using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }

# Main device class
class_teleport_manager := class(creative_device):
    @editable
    Trigger : trigger_device = trigger_device{}

    @editable
    ClassSelectors : []class_and_team_selector_device = array{}

    @editable
    Teleporters : []teleporter_device = array{}

    var PlayerClassIndex : [player]int = map{}

    OnBegin<override>()<suspends>:void =
        Trigger.TriggeredEvent.Subscribe(OnTriggerActivated)
        
        Playspace := GetPlayspace()
        Playspace.PlayerAddedEvent().Subscribe(OnPlayerAdded)
        Playspace.PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

        # Subscribe to class switched events for each selector device
        for (ClassIndex -> ClassSelector : ClassSelectors):
            if (ClassIndex = 0):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched0)
            else if (ClassIndex = 1):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched1)
            else if (ClassIndex = 2):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched2)
            else if (ClassIndex = 3):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched3)
            else if (ClassIndex = 4):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched4)
            else if (ClassIndex = 5):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched5)
            else if (ClassIndex = 6):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched6)
            else if (ClassIndex = 7):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched7)
            else if (ClassIndex = 8):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched8)
            else if (ClassIndex = 9):
                ClassSelector.ClassSwitchedEvent.Subscribe(OnClassSwitched9)

    # Per-class event handlers (expand/reduce as needed for your number of classes)
    OnClassSwitched0(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 0) {}

    OnClassSwitched1(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 1) {}

    OnClassSwitched2(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 2) {}

    OnClassSwitched3(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 3) {}

    OnClassSwitched4(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 4) {}

    OnClassSwitched5(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 5) {}

    OnClassSwitched6(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 6) {}

    OnClassSwitched7(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 7) {}

    OnClassSwitched8(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 8) {}

    OnClassSwitched9(Agent : agent) : void =
        if (Player := player[Agent]):
            if (set PlayerClassIndex[Player] = 9) {}

    OnPlayerAdded(Player : player) : void =
        Print("Player added")

    OnPlayerRemoved(Player : player) : void =
        Print("Player removed")
        # Remove from map for clean-up
        var NewMap : [player]int = map{}
        for (Key -> Value : PlayerClassIndex, Key <> Player):
            if (set NewMap[Key] = Value) {}
        set PlayerClassIndex = NewMap

    OnTriggerActivated(Agent : ?agent) : void =
        if (Player := Agent?, Character := Player.GetFortCharacter[]):
            if (ClassIndex := PlayerClassIndex[Player], Teleporter := Teleporters[ClassIndex]):
                TeleporterTransform := Teleporter.GetTransform()
                if (Character.TeleportTo[TeleporterTransform.Translation, TeleporterTransform.Rotation]) {}