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

using { /Fortnite.com }
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /Verse.org }

# PROPS AREAS PERSISTENCE MANAGER
# Handles saving and loading player data for the Props Areas system

# Persistable prop collection data
persistable_prop_collection := class<final><persistable>:
    PropName : string = ""
    RarityName : string = ""
    Amount : int = 1
    CollectionTime : float = 0.0

# Persistable player area data
persistable_player_area_data := class<final><persistable>:
    PlayerID : int = 0
    CollectedProps : []persistable_prop_collection = array{}
    LastOnlineTime : float = 0.0

# Props Areas Persistence Manager
Props_Areas_Persistence_Manager := class(creative_device):
    @editable PropsAreasManager : Props_Areas_Manager = Props_Areas_Manager{}
    @editable ShowLogs : logic = false
    
    var PlayerDataMap : weak_map(player, persistable_player_area_data) = map{}

    # Initialize persistence for a player
    InitializePlayer(InPlayer : player) : void=
        if(not PlayerDataMap[InPlayer]):
            # Try to load existing data
            if(LoadedData := LoadPlayerData(InPlayer)):
                set PlayerDataMap[InPlayer] = LoadedData
                Log("Loaded existing player data for {InPlayer}")
            else:
                # Create new data
                NewData := persistable_player_area_data{
                    PlayerID := InPlayer.GetPlayerID(),
                    LastOnlineTime := GetSecondsSinceEpoch()
                }
                set PlayerDataMap[InPlayer] = NewData
                Log("Created new player data for {InPlayer}")
                
            # Apply loaded data to the manager
            ApplyLoadedData(InPlayer)

    # Load player data from persistence
    LoadPlayerData(InPlayer : player) : ?persistable_player_area_data =
        # This would be implemented based on your persistence system
        # For now, return false to indicate no existing data
        return false

    # Save player data to persistence
    SavePlayerData(InPlayer : player) : void=
        if(Data := PlayerDataMap[InPlayer]):
            # This would be implemented based on your persistence system
            Log("Saving player data for {InPlayer}")

    # Apply loaded data to the props areas manager
    ApplyLoadedData(InPlayer : player) : void=
        if(Data := PlayerDataMap[InPlayer], PA := PropsAreasManager.PlayersAreaMap[InPlayer]):
            # Restore collected props
            for(CollectedProp : Data.CollectedProps):
                PropData := PropCollectionData{
                    PropName := CollectedProp.PropName,
                    RarityName := CollectedProp.RarityName,
                    Amount := CollectedProp.Amount,
                    CollectionTime := CollectedProp.CollectionTime
                }
                set PA.CollectedProps += array{PropData}
            
            # Update last online time
            set PA.LastOnlineTime = Data.LastOnlineTime

    # Update player data when they collect a prop
    UpdatePlayerCollectedProps(InPlayer : player, CollectedProps : []PropCollectionData) : void=
        if(Data := PlayerDataMap[InPlayer]):
            NewPersistableProps := array{}
            for(Prop : CollectedProps):
                PersistableProp := persistable_prop_collection{
                    PropName := Prop.PropName,
                    RarityName := Prop.RarityName,
                    Amount := Prop.Amount,
                    CollectionTime := Prop.CollectionTime
                }
                set NewPersistableProps += array{PersistableProp}
            
            set Data.CollectedProps = NewPersistableProps
            SavePlayerData(InPlayer)

    # Update player's last online time
    UpdatePlayerOnlineTime(InPlayer : player, Time : float) : void=
        if(Data := PlayerDataMap[InPlayer]):
            set Data.LastOnlineTime = Time
            SavePlayerData(InPlayer)

    # Log function
    Log(Message : string) : void =
        if(ShowLogs?):
            Print("[Props Areas Persistence] {Message}")