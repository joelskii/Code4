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
using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Random }
using { /Verse.org/Math }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/UI}
using { /Verse.org/Colors/NamedColors }
using { /Verse.org/Simulation/Tags }

# PROPS AREAS MANAGER - A system for managing props in different areas with specific rarities
# This combines elements from Steal_Manager and Farm_Manager to create a new gameplay mechanic

# Enums from Master_Helper
BannerType := enum{Text_an_Numbers, Text, Numbers}
FaceCamera := enum{Face_Camera, Face_Camera_On_Axis}
MaterialType := enum{Regular, Advance_Controls}

# Rarity definition (similar to Steal_Manager)
CustomRarity := class<concrete>:
    @editable RarityName : string = ""
    @editable DisplayName : string = ""
    @editable Color : color = NamedColors.White
    @editable Weight : float = 1.0
    @editable DisplayMaterial : material_instance = MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters{}

# Prop definition
PropPreset := class<concrete>:
    @editable PropName : string = ""
    @editable DisplayName : string = ""
    @editable PropAsset : creative_prop_asset = DefaultCreativePropAsset
    @editable BaseValue : float = 1.0
    @editable AllowedRarities : []string = array{}
    @editable PickupSound : audio_player_device = audio_player_device{}
    @editable PlaceSound : audio_player_device = audio_player_device{}

# Area definition - defines a specific area where props can spawn
PropsArea := class<concrete>:
    @editable AreaName : string = ""
    @editable AreaPositions : []transform = array{}  # Array of exact positions using transforms
    @editable AllowedRarities : []string = array{}  # Which rarities are allowed in this area
    @editable MaxProps : int = 10
    @editable RespawnTime : float = 30.0
    @editable AreaDisplayProp : creative_prop = creative_prop{}
    @editable AreaDisplayText : Text_Banner = Text_Banner{}
    
    var CurrentProps : []DynamicProp = array{}
    var TimeSinceLastSpawn : float = 0.0
    var PropsManager : Props_Areas_Manager = Props_Areas_Manager{}

# Dynamic prop instance (similar to DynamicCharacter from Steal_Manager)
DynamicProp := class<concrete>:
    var PropsManager : Props_Areas_Manager = Props_Areas_Manager{}
    var Preset : PropPreset = PropPreset{}
    var CurrentProp : creative_prop = creative_prop{}
    var CurrentRarity : CustomRarity = CustomRarity{}
    var CurrentPosition : transform = transform{}
    var IsCarried : logic = false
    var CarryingPlayer : ?agent = false
    
    # Initialize a new prop at a specific position
    Spawn(Position : transform, Rarity : CustomRarity) : void =
        set CurrentPosition = Position
        set CurrentRarity = Rarity
        
        # Spawn the prop
        if(Preset.PropAsset.IsValid[]):
            set CurrentProp = creative_prop{Asset := Preset.PropAsset}
            if(CurrentProp.TeleportTo[Position]):
                CurrentProp.Show()
                
        # Set up pickup interaction
        SetupPickup()

    # Set up pickup functionality (similar to Farm_Manager carrying)
    SetupPickup() : void =
        if(CurrentProp.IsValid[]):
            # Use the same carrying mechanic as Farm_Manager
            CurrentProp.SetInteraction(
                interaction{ 
                    Label := StringToMessage("Pick Up"),
                    Action := interaction_action{ 
                        OnBegin := { (Agent) => 
                            Pickup(Agent)
                        }
                    }
                }
            )

    # Pickup the prop (similar to Farm_Manager)
    Pickup(Agent : agent) : void =
        if(not IsCarried):
            set IsCarried = true
            set CarryingPlayer = option{Agent}
            
            # Hide the prop from world
            CurrentProp.Hide()
            
            # Play pickup sound
            if(Preset.PickupSound.IsValid[]):
                Preset.PickupSound.Play(Agent)
            
            # Add to player's inventory
            if(PA := PropsManager.PlayersAreaMap[Agent]):
                set PA.CarriedProps += array{Self}
                PropsManager.UpdatePlayerInventoryDisplay(Agent)

    # Place the prop back in the world
    Place(Position : transform) : void =
        if(IsCarried):
            set IsCarried = false
            set CarryingPlayer = false
            
            # Show the prop at new position
            CurrentProp.Show()
            CurrentProp.TeleportTo[Position]
            
            # Play place sound
            if(Preset.PlaceSound.IsValid[]):
                Preset.PlaceSound.Play(CarryingPlayer?)
            
            # Remove from player's inventory
            if(PA := PropsManager.PlayersAreaMap[CarryingPlayer?]):
                NewCarriedProps := array{}
                for(Prop : PA.CarriedProps):
                    if(Prop <> Self):
                        set NewCarriedProps += array{Prop}
                set PA.CarriedProps = NewCarriedProps
                PropsManager.UpdatePlayerInventoryDisplay(CarryingPlayer?)

    # Reset the prop
    Reset() : void =
        if(CurrentProp.IsValid[]):
            CurrentProp.Dispose()
        set CurrentProp = creative_prop{}

# Player area data
Player_Area_Data := class<concrete>:
    var Player : agent = agent{}
    var PropsManager : Props_Areas_Manager = Props_Areas_Manager{}
    var CarriedProps : []DynamicProp = array{}
    var CollectedProps : []PropCollectionData = array{}
    var InventoryDisplay : ?hud_message_device = false
    var LastOnlineTime : float = 0.0

# Prop collection data
PropCollectionData := class<concrete>:
    var PropName : string = ""
    var RarityName : string = ""
    var Amount : int = 1
    var CollectionTime : float = 0.0

# Text banner settings (from Master_Helper)
Text_Banner := class<concrete>:
    @editable FontTextureIndex : int = 0
    @editable FirstLineLetterColor : color = NamedColors.White
    @editable SecondLineLetterColor : color = NamedColors.White
    @editable ThirdLineLetterColor : color = NamedColors.White
    @editable EmissiveIntensity : float = 0.0
    @editable FirstLineIconBeforeText : int = -1
    @editable FirstLineIconAfterText : int = -1
    @editable SecondLineIconBeforeText : int = -1
    @editable SecondLineIconAfterText : int = -1
    @editable ThirdLineIconBeforeText : int = -1
    @editable ThirdLineIconAfterText : int = -1
    @editable BannerType : BannerType = BannerType.Text_an_Numbers
    @editable FaceCamera : FaceCamera = FaceCamera.Face_Camera
    @editable MaterialType : MaterialType = MaterialType.Regular

# Main Props Areas Manager class
Props_Areas_Manager := class(creative_device):
    @editable PersistenceManager : Props_Areas_Persistence_Manager = Props_Areas_Persistence_Manager{}
    @editable EconomyManager : Economy_Manager = Economy_Manager{}
    @editable Rarities : []CustomRarity = array{}
    @editable PropPresets : []PropPreset = array{}
    @editable PropsAreas : []PropsArea = array{}
    @editable ShowLogs : logic = false
    @editable InventoryDisplayHUD : hud_message_device = hud_message_device{}
    @editable PickupHUD : hud_message_device = hud_message_device{}
    @editable PlaceHUD : hud_message_device = hud_message_device{}
    @editable MaxCarryCapacity : int = 5
    
    var PlayersAreaMap : [agent]Player_Area_Data = map{}
    var ActiveProps : []DynamicProp = array{}
    var IsInitialized : logic = false

    # Initialize the system
    OnBegin<override>()<suspends>:void =
        if(ShowLogs?):
            Log("Props Areas Manager Initializing...")
            
        # Set up props areas
        for(Area : PropsAreas):
            set Area.PropsManager = Self
            
        # Initialize for existing players
        for(Player : GetPlayspace().GetPlayers()):
            InitializePlayer(Player)
            
        # Set up player events
        GetPlayspace().PlayerAddedEvent().Subscribe(InitializePlayer)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        
        # Start spawn loop
        spawn{PropsSpawnLoop()}
        
        set IsInitialized = true
        
        if(ShowLogs?):
            Log("Props Areas Manager Initialized")

    # Initialize a player
    InitializePlayer(InAgent : agent) : void=
        if(not PlayersAreaMap[InAgent]):
            set PlayersAreaMap[InAgent] = Player_Area_Data{
                Player := InAgent,
                PropsManager := Self,
                InventoryDisplay := option{InventoryDisplayHUD}
            }
            
            # Initialize persistence for this player
            PersistenceManager.InitializePlayer(InAgent)
            
        # Start area update loop for this player
        spawn{PlayerAreaUpdateLoop(InAgent)}

    # Handle player removal
    OnPlayerRemoved(InPlayer : player) : void=
        if(PA := PlayersAreaMap[InPlayer]):
            # Clean up carried props
            for(Prop : PA.CarriedProps):
                Prop.Reset()
            
            # Save last online time
            CurrentTime := GetSecondsSinceEpoch()
            PersistenceManager.UpdatePlayerOnlineTime(InPlayer, CurrentTime)
            
            # Remove from map
            NewMap := PlayersAreaMap.WithRemovedKey(InPlayer)?
            set PlayersAreaMap = NewMap

    # Main spawn loop
    PropsSpawnLoop()<suspends> : void =
        loop:
            Sleep(1.0)
            
            if(not IsInitialized):
                continue
                
            # Update each area
            for(Area : PropsAreas):
                UpdateArea(Area)

    # Update a specific area
    UpdateArea(Area : PropsArea) : void =
        set Area.TimeSinceLastSpawn += 1.0
        
        # Check if we need to spawn new props
        if(Area.CurrentProps.Length < Area.MaxProps and Area.TimeSinceLastSpawn >= Area.RespawnTime):
            SpawnPropsInArea(Area)
            set Area.TimeSinceLastSpawn = 0.0

    # Spawn props in an area
    SpawnPropsInArea(Area : PropsArea) : void =
        # Calculate how many props to spawn
        PropsToSpawn := if(Area.MaxProps - Area.CurrentProps.Length < Area.AreaPositions.Length, 
                          Area.MaxProps - Area.CurrentProps.Length, 
                          Area.AreaPositions.Length)
        
        for(i := 0, i < PropsToSpawn, i += 1):
            if(Area.AreaPositions.Length > 0):
                # Get a random position
                RandomIndex := RandomInteger(0, Area.AreaPositions.Length - 1)
                Position := Area.AreaPositions[RandomIndex]
                
                # Get a random prop preset that matches allowed rarities
                AvailablePresets := array{}
                for(Preset : PropPresets):
                    # Check if any of this preset's allowed rarities match the area's allowed rarities
                    for(PresetRarity : Preset.AllowedRarities):
                        for(AreaRarity : Area.AllowedRarities):
                            if(PresetRarity = AreaRarity):
                                set AvailablePresets += array{Preset}
                                break
                
                if(AvailablePresets.Length > 0):
                    RandomPresetIndex := RandomInteger(0, AvailablePresets.Length - 1)
                    SelectedPreset := AvailablePresets[RandomPresetIndex]
                    
                    # Get a random rarity from the area's allowed rarities that the preset supports
                    AvailableRarities := array{}
                    for(Rarity : Rarities):
                        if(Area.AllowedRarities.Find[Rarity.RarityName] and SelectedPreset.AllowedRarities.Find[Rarity.RarityName]):
                            set AvailableRarities += array{Rarity}
                    
                    if(AvailableRarities.Length > 0):
                        RandomRarityIndex := RandomInteger(0, AvailableRarities.Length - 1)
                        SelectedRarity := AvailableRarities[RandomRarityIndex]
                        
                        # Create and spawn the prop
                        NewProp := DynamicProp{
                            PropsManager := Self,
                            Preset := SelectedPreset,
                            CurrentRarity := SelectedRarity
                        }
                        
                        NewProp.Spawn(Position, SelectedRarity)
                        set Area.CurrentProps += array{NewProp}
                        set ActiveProps += array{NewProp}

    # Update player inventory display
    UpdatePlayerInventoryDisplay(Agent : agent) : void =
        if(PA := PlayersAreaMap[Agent]):
            if(PA.InventoryDisplay?):
                CarriedCount := PA.CarriedProps.Length
                Message := "Carrying: {CarriedCount}/{MaxCarryCapacity}"
                PA.InventoryDisplay?.SetMessage(StringToMessage(Message))
                PA.InventoryDisplay?.Show(Agent)

    # Player area update loop
    PlayerAreaUpdateLoop(Agent : agent)<suspends> : void =
        loop:
            Sleep(0.1)
            
            if(not PlayersAreaMap[Agent]):
                break
                
            # Check if player is near any props they can pick up
            CheckNearbyProps(Agent)

    # Check for nearby props
    CheckNearbyProps(Agent : agent) : void =
        if(PA := PlayersAreaMap[Agent]):
            PlayerPosition := Agent.GetTransform().Translation
            
            for(Area : PropsAreas):
                for(Prop : Area.CurrentProps):
                    if(not Prop.IsCarried):
                        PropPosition := Prop.CurrentPosition.Translation
                        Distance := Vector3Distance(PlayerPosition, PropPosition)
                        
                        # If player is close enough (within 200 units)
                        if(Distance <= 200.0):
                            # They can see the pickup interaction
                            Prop.SetupPickup()

    # Handle prop collection (when player sells/collects a prop)
    CollectProp(Agent : agent, Prop : DynamicProp) : void =
        if(PA := PlayersAreaMap[Agent]):
            # Find the preset to get the value
            Value := Prop.Preset.BaseValue
            
            # Apply rarity multiplier (find rarity by name)
            for(Rarity : Rarities):
                if(Rarity.RarityName = Prop.CurrentRarity.RarityName):
                    # Use rarity weight as multiplier
                    Value *= Rarity.Weight
                    break
            
            # Add to economy
            if(EconomyManager.IsValid[]):
                # For now, add to a generic "Gold" currency
                # This would need to be configured based on your Economy_Manager setup
                EconomyManager.AddCurrency(Agent, "Gold", Value)
            
            # Add to collected props
            CollectionData := PropCollectionData{
                PropName := Prop.Preset.PropName,
                RarityName := Prop.CurrentRarity.RarityName,
                Amount := 1,
                CollectionTime := GetSecondsSinceEpoch()
            }
            set PA.CollectedProps += array{CollectionData}
            
            # Save to persistence
            PersistenceManager.UpdatePlayerCollectedProps(InPlayer, PA.CollectedProps)
            
            # Remove the prop
            Prop.Reset()
            
            # Update display
            UpdatePlayerInventoryDisplay(Agent)
            
            # Show collection HUD
            if(PickupHUD.IsValid[]):
                PickupHUD.SetMessage(StringToMessage("+{Value} Gold"))
                PickupHUD.Show(Agent)

    # Utility function for string to message conversion
    StringToMessage(Text : string) : message = "{Text}"

    # Generate random integer in range
    RandomInteger(Min : int, Max : int) : int =
        return Min + Floor[RandomFloat() * (Max - Min + 1)]
    
    # Calculate distance between two 3D points
    Vector3Distance(A : vector3, B : vector3) : float =
        DX := B.X - A.X
        DY := B.Y - A.Y
        DZ := B.Z - A.Z
        return Sqrt[DX*DX + DY*DY + DZ*DZ]
    
    # Get current time in seconds since epoch
    GetSecondsSinceEpoch() : float =
        # This would typically come from a time service
        # For now, return current simulation time
        return GetSimulationTime()
    
    # Log function
    Log(Message : string) : void =
        if(ShowLogs?):
            Print("{Message}")