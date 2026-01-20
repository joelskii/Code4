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
using { /Verse.org/Random }
using { /Verse.org/Assets }
using { /Fortnite.com/UI }


timer_direction := enum:
    Countdown
    Countup

re_trigger_behavior := enum:
    Restart
    Ignore

timer_scope := enum:
    Global
    Individual

timer_display_type := enum:
    H_M_S
    M_S
    S

(Wrapper : timer_display_type).GetString():string=
    case(Wrapper):
        timer_display_type.H_M_S => return "HH:MM:SS"
        timer_display_type.M_S => return "MM:SS"
        timer_display_type.S => return "SS"

Timer_Data := class:

    # Not assigning a player to the timer yet, maybe it'll be needed later
    #Player : player

    Duration : float = 0.0
    Direction : timer_direction = timer_direction.Countdown
    
    var CurrentTime : float = 0.0
    var IsRunning : logic = false

    var IsDisposed : logic = false

    TimerCompletedEvent : event() = event(){}
    TimerPausedEvent : event() = event(){}
    TimerCancelledEvent : event() = event(){}

    #Sent on each tick of the timer
    TimerTickEvent : event(float) = event(float){}


    TimerTickRate : float = 1.0

    GetTime()<decides><transacts>:int=
        return Round[CurrentTime]

    #Starts/resumes the timer
    StartTimer()<suspends>:void=

        if(IsRunning = true):
            return

        CurrentLimit := if(Direction = timer_direction.Countdown) {0.0} else {Duration}
        set IsRunning = true
        race:
            block:
                TimerPausedEvent.Await()

            block:
                TimerCancelledEvent.Await()

            block:
                loop:
                    if(IsRunning = false):
                        break

                    if(Direction = timer_direction.Countdown): #Countdown timer
                        set CurrentTime = CurrentTime - TimerTickRate
                        if(CurrentTime <= CurrentLimit):
                            set IsRunning = false
                            set IsDisposed = true
                            TimerCompletedEvent.Signal()
                            break
                    
                    else: #Countup timer
                        set CurrentTime = CurrentTime + TimerTickRate
                        if(CurrentTime >= CurrentLimit):
                            set IsRunning = false
                            set IsDisposed = true
                            TimerCompletedEvent.Signal()
                            break

                    TimerTickEvent.Signal(CurrentTime)

                    #Sleep for the tick rate
                    Sleep(TimerTickRate)

    #Pauses the timer
    PauseTimer():void=
        set IsRunning = false
        TimerPausedEvent.Signal()

    #Cancels the timer
    CancelTimer():void=
        set IsRunning = false
        TimerCancelledEvent.Signal()
        set IsDisposed = true
    #Resets the timer
    ResetTimer()<transacts>:void=
        set IsRunning = false
        set CurrentTime = if(Direction = timer_direction.Countdown) {Duration} else {0.0}


TT_TMD_TimerDuration<localizes>:message = "The duration of the timer"
TT_TMD_TimerDirection<localizes>:message = "The direction of the timer (Countdown or Countup)"
TT_TMD_TimerDisplayType<localizes>:message = "The display type of the timer (HH:MM:SS, MM:SS, or SS)"
TT_TMD_ReTriggerBehavior<localizes>:message = "What happens when the timer is triggered while it is already running (Restart or Ignore)"
TT_TMD_TimerScope<localizes>:message = "Whether the timer is different per player or one shared global timer"
TT_TMD_StartTimerTrigger<localizes>:message = "A trigger that starts the timer"
TT_TMD_CancelTimerTrigger<localizes>:message = "A trigger that cancels the timer"
TT_TMD_TogglePauseTimerTrigger<localizes>:message = "A trigger that toggles the pause state of the timer"
TT_TMD_CompletedTrigger<localizes>:message = "A trigger that is activated when the timer completes" 
Timer_Manager := class(creative_device):
    @editable{ToolTip := TT_TMD_TimerDuration} TimerDuration : float = 0.0
    @editable{ToolTip := TT_TMD_TimerDirection} TimerDirection : timer_direction = timer_direction.Countdown
    @editable{ToolTip := TT_TMD_TimerDisplayType} TimerDisplayType : timer_display_type = timer_display_type.H_M_S
    @editable{ToolTip := TT_TMD_ReTriggerBehavior} ReTriggerBehavior : re_trigger_behavior = re_trigger_behavior.Restart
    @editable{ToolTip := TT_TMD_TimerScope} TimerScope : timer_scope = timer_scope.Global
    @editable{ToolTip := TT_TMD_StartTimerTrigger} StartTimerTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_TMD_CancelTimerTrigger} CancelTimerTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_TMD_TogglePauseTimerTrigger} TogglePauseTimerTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_TMD_CompletedTrigger} CompletedTrigger : trigger_device = trigger_device{}
    var PlayerTimers<public> : [player]Timer_Data = map{}
    var MaybeGlobalTimer : ?Timer_Data = false


    OnBegin<override>()<suspends>:void=
        StartTimerTrigger.TriggeredEvent.Subscribe(OnTimerStart)
        CancelTimerTrigger.TriggeredEvent.Subscribe(OnTimerCancel)
        TogglePauseTimerTrigger.TriggeredEvent.Subscribe(OnTimerTogglePause)



    #Constructs a new timer with the current settings
    ConstructTimer()<transacts>:Timer_Data=
        return Timer_Data{
            Duration := TimerDuration
            Direction := TimerDirection
        }


    #Handles the starting of a timer
    OnTimerStart(MaybeAgent : ?agent):void=
        if:
            Agent := MaybeAgent?
            Player := player[Agent]
        then:
            if(TimerScope = timer_scope.Individual):
                if:
                    CurrentTimer := GetPlayerTimer[Player]
                then:
                    if(CurrentTimer.IsRunning = false or ReTriggerBehavior = re_trigger_behavior.Restart):
                        CurrentTimer.PauseTimer()
                        CurrentTimer.ResetTimer()
                        spawn{StartTimer(CurrentTimer, ?MaybePlayer := option{Player})}

                else:
                    if:
                        AssignTimer[Player]
                        PlayerTimer := GetPlayerTimer[Player]
                    then:
                        PlayerTimer.ResetTimer()
                        spawn{StartTimer(PlayerTimer, ?MaybePlayer := option{Player})}

            else:
                if(CurrentGlobalTimer := MaybeGlobalTimer?):
                    if(CurrentGlobalTimer.IsRunning = false or ReTriggerBehavior = re_trigger_behavior.Restart):
                        CurrentGlobalTimer.PauseTimer()
                        CurrentGlobalTimer.ResetTimer()
                        spawn{StartTimer(CurrentGlobalTimer)}
                else:
                    NewGlobalTimer := ConstructTimer()
                    if:
                        AssignGlobalTimer[NewGlobalTimer]
                        set MaybeGlobalTimer = option{NewGlobalTimer}
                    then:
                        NewGlobalTimer.ResetTimer()
                        spawn{StartTimer(NewGlobalTimer)}
                        

    #Handles the cancellation of a timer
    OnTimerCancel(MaybeAgent : ?agent):void=
        if:
            Agent := MaybeAgent?
            Player := player[Agent]
        then:
            if(TimerScope = timer_scope.Individual):
                if(PlayerTimer := GetPlayerTimer[Player]):
                    PlayerTimer.CancelTimer()
                    if(UpdatedTimerMap := PlayerTimers.WithRemovedKey(Player)?){set PlayerTimers = UpdatedTimerMap}

            else:
                if(GlobalTimer := MaybeGlobalTimer?):
                    GlobalTimer.CancelTimer()
                    set MaybeGlobalTimer = false

    #Handles timer pause/resume
    OnTimerTogglePause(MaybeAgent : ?agent):void=
        if:
            Agent := MaybeAgent?
            Player := player[Agent]
        then:
            if(TimerScope = timer_scope.Individual):
                if(PlayerTimer := GetPlayerTimer[Player]):
                    if(PlayerTimer.IsRunning = true):
                        PlayerTimer.PauseTimer()
                    else:
                        spawn{StartTimer(PlayerTimer, ?MaybePlayer := option{Player})}

            else:
                if(GlobalTimer := MaybeGlobalTimer?):
                    if(GlobalTimer.IsRunning = true):
                        GlobalTimer.PauseTimer()
                    else:
                        spawn{StartTimer(GlobalTimer)}
                        
                        
    #Assigns a new timer to a player
    AssignTimer(Player : player)<decides><transacts>:void=
        if(CurrentTimer := PlayerTimers[Player]):
            if(ReTriggerBehavior = re_trigger_behavior.Restart):
                CurrentTimer.ResetTimer() #Resets the timer if it is already assigned and the behavior is to restart
        else:
            NewTimer := ConstructTimer()
            set PlayerTimers[Player] = NewTimer

    #Assigns a new timer to all players
    AssignGlobalTimer(GlobalTimer : Timer_Data)<decides><transacts>:void=
        AllPlayers := GetPlayspace().GetPlayers()
        for(P : AllPlayers):
            set PlayerTimers[P] = GlobalTimer

        Print("Assigned global timer to {AllPlayers.Length} players")
        Print("NOW THERE ARE {PlayerTimers.Length} player timers")
    
    #Gets a player's timer
    GetPlayerTimer(Player : player)<decides><transacts>:Timer_Data=
        Print("Theres {PlayerTimers.Length} player timers")
        return PlayerTimers[Player]

    #Gets the map of all player timers
    GetTimersMap()<transacts>:[player]Timer_Data=
        return PlayerTimers

    #Removes disposed timers
    RemoveTimers():void=
        for(P -> T : PlayerTimers):
            if(T.IsRunning = false and T.IsDisposed = true):
                if(TimerScope = timer_scope.Individual):
                    if(PlayerTimer := GetPlayerTimer[P]):
                        PlayerTimer.CancelTimer()
                        if(UpdatedTimerMap := PlayerTimers.WithRemovedKey(P)?){set PlayerTimers = UpdatedTimerMap}
    
                else:
                    if(GlobalTimer := MaybeGlobalTimer?):
                        GlobalTimer.CancelTimer()
                        set MaybeGlobalTimer = false
                        if(UpdatedTimerMap := PlayerTimers.WithRemovedKey(P)?){set PlayerTimers = UpdatedTimerMap}

    #Starts a timer
    StartTimer(Timer : Timer_Data, ?MaybePlayer : ?player = false)<suspends>:void=
        Print("SPAWNED TIMER")
        race:
            block:
                Timer.TimerCancelledEvent.Await()

            block:
                Timer.TimerPausedEvent.Await()
            
            block:
                Print("WAITING FOR COMPLETION")
                sync:
                    Timer.StartTimer()
                    Timer.TimerCompletedEvent.Await()
                Print("COMPLETED")
                if(Player := MaybePlayer?):
                    CompletedTrigger.Trigger(Player)
                else:
                    CompletedTrigger.Trigger()

                RemoveTimers()






        



    
