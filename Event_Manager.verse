using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Struct for editable time components
time_components := struct<concrete>:
    @editable
    Year : int = 2024
    @editable
    Month : int = 1
    @editable
    Day : int = 1
    @editable
    Hour : int = 0
    @editable
    Minute : int = 0
    @editable
    Second : int = 0

event_config := class<concrete>:
    @editable
    EventName : string = "Event"
    @editable
    Time : time_components = time_components{}
    @editable
    EventStartedTrigger : trigger_device = trigger_device{}
    @editable
    EventBillboard : billboard_device = billboard_device{}
    @editable
    IsRecurring : logic = false
    @editable
    MaxRecurrences : int = 0
    @editable
    RecurrenceIntervalSeconds : float = 86400.0
    @editable
    CanReset : logic = false
    @editable
    StartOnJoin : logic = false
    @editable
    AnticipationSeconds : float = 0.0
    @editable
    AnticipationTimer : timer_device = timer_device{}
    @editable
    AnticipationHUD : hud_message_device = hud_message_device{}
    @editable
    EventDurationMinutes : int = 60  # How many minutes the event lasts
    @editable
    EventDurationSeconds : int = 0   # Additional seconds
    @editable
    ResetEventTrigger : trigger_device = trigger_device{}
    @editable
    EventCinematic : cinematic_sequence_device = cinematic_sequence_device{}
    

# Handler class for reset trigger
reset_handler := class:
    Event : event_config
    Device : realtime_count

    OnResetTriggered(Agent : ?agent) : void =
        if (Event.CanReset = true):
            Event.AnticipationTimer.Reset()
            Event.AnticipationHUD.Hide()
            spawn { Device.EventLoop(Event) }

# Main device class
realtime_count := class(creative_device):

    @editable
    var Events : []event_config = array{}

    # Helper function to check if a year is a leap year
    IsLeapYear(Year : int)<transacts><decides> : void =
        if (Year = 0):
            false?
        else if (Year = 4 * Floor[Year * 1.0 / 4.0]):
            if (Year = 100 * Floor[Year * 1.0 / 100.0]):
                if (Year = 400 * Floor[Year * 1.0 / 400.0]):
                    true?
                else:
                    false?
            else:
                true?
        else:
            false?

    # Convert time_components to seconds since epoch
    TimeToEpoch(Time : time_components) : float =
        var TotalSeconds : float = 0.0

        # Calculate seconds for years
        for (Year := 1970..Time.Year - 1):
            if (IsLeapYear[Year]):
                set TotalSeconds += 31622400.0 # 366 days
            else:
                set TotalSeconds += 31536000.0 # 365 days

        # Days in each month
        DaysInMonth : []int = array{31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}

        # Calculate seconds for months
        for (Month := 1..Time.Month - 1):
            if (Days := DaysInMonth[Month - 1]):
                if (Month = 2 and IsLeapYear[Time.Year]):
                    set TotalSeconds += 29.0 * 86400.0
                else:
                    set TotalSeconds += Days * 1.0 * 86400.0

        # Add days, hours, minutes, and seconds
        set TotalSeconds += (Time.Day - 1) * 86400.0
        set TotalSeconds += Time.Hour * 3600.0
        set TotalSeconds += Time.Minute * 60.0
        set TotalSeconds += Time.Second * 1.0

        return TotalSeconds

    EventLoop(Event : event_config)<suspends> : void =
        var RecurrenceCount : int = 0
        var CurrentTargetEpoch : float = TimeToEpoch(Event.Time)
        var EventDurationTotal : float = (Event.EventDurationMinutes * 60.0) + Event.EventDurationSeconds * 1.0
        
        loop:
            CurrentEpoch := GetSecondsSinceEpoch()
            RemainingSeconds := CurrentTargetEpoch - CurrentEpoch
            EventEndTime := CurrentTargetEpoch + EventDurationTotal
    
            if (RemainingSeconds <= 0.0):
                # Check if we're still within event duration
                if (CurrentEpoch < EventEndTime):
                    Event.EventBillboard.SetText(StringToMessage("{Event.EventName}\nHappening Now!"))
                    
                    # Only trigger once at the start
                    if (CurrentEpoch < CurrentTargetEpoch + 1.0):
                        Event.EventStartedTrigger.Trigger()
                        Event.EventCinematic.Play()
                        Print("Event started!")
                else:
                    # Event has ended, process recurrence
                    set RecurrenceCount += 1
                    if (Event.IsRecurring = true and (Event.MaxRecurrences = 0 or RecurrenceCount < Event.MaxRecurrences)):
                        set CurrentTargetEpoch = CurrentTargetEpoch + Event.RecurrenceIntervalSeconds
                    else:
                        Event.EventBillboard.SetText(StringToMessage("{Event.EventName}\nCompleted!"))
                        break
            else:
                # Show countdown
                if (RemainingSeconds <= Event.AnticipationSeconds):
                    Event.AnticipationTimer.Start()
                    Event.AnticipationHUD.Show()
                
                Days := Floor[RemainingSeconds / 86400.0] or 0
                Hours := Floor[(RemainingSeconds - (Days * 86400.0)) / 3600.0] or 0
                Minutes := Floor[(RemainingSeconds - (Days * 86400.0) - (Hours * 3600.0)) / 60.0] or 0
                Seconds := Floor[RemainingSeconds - (Days * 86400.0) - (Hours * 3600.0) - (Minutes * 60.0)] or 0
                
                var CountdownText : string = ""
                if (Days > 0):
                    set CountdownText = "{Days}d {Hours}h {Minutes}m {Seconds}s"
                else if (Hours > 0):
                    set CountdownText = "{Hours}h {Minutes}m {Seconds}s"
                else if (Minutes > 0):
                    set CountdownText = "{Minutes}m {Seconds}s"
                else:
                    set CountdownText = "{Seconds}s"
                
                Event.EventBillboard.SetText(StringToMessage("{Event.EventName}\n{CountdownText}"))
    
            Sleep(1.0)

    # Handle player join events
    OnPlayerJoined(Player : player) : void =
        for (Event : Events):
            if (Event.StartOnJoin = true):
                # Start the event for this player only
                Event.EventStartedTrigger.Trigger(Player)
                Event.EventCinematic.Play(Player)
            else:
                # Sync player to current event state if needed
                CurrentEpoch := GetSecondsSinceEpoch()
                TargetEpoch := TimeToEpoch(Event.Time)
                if ((CurrentEpoch >= TargetEpoch and Event.IsRecurring = true) or (TargetEpoch - CurrentEpoch <= Event.AnticipationSeconds)):
                    Event.EventCinematic.Play(Player)

    OnBegin<override>()<suspends> : void =
        # Start a separate loop for each event and subscribe to reset triggers
        for (Event : Events):
            spawn { EventLoop(Event) }
            if (Event.CanReset = true):
                Handler := reset_handler{Event := Event, Device := Self}
                Event.ResetEventTrigger.TriggeredEvent.Subscribe(Handler.OnResetTriggered)
        # Subscribe to player join event for sync
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerJoined)
