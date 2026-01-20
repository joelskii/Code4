# Props Areas System

## Overview

The Props Areas System is a new gameplay mechanic that combines elements from the Steal Manager and Farm Manager to create a resource collection system where:

- Props spawn in specific areas with defined positions
- Each area can have different rarity restrictions
- Players can pick up and carry props (like Farm Manager)
- Props can be collected for currency (using Economy Manager)
- Player progress is persisted

## Key Features

### 1. Area-Based Spawning
- Define specific areas with exact transform positions
- Each area can restrict which prop rarities can spawn there
- Configurable spawn rates and maximum props per area

### 2. Rarity System
- Customizable rarities with different weights/values
- Props can be restricted to specific rarities
- Areas can allow only certain rarities

### 3. Carrying Mechanics (from Farm Manager)
- Players can pick up props with a simple interaction
- Props are hidden when carried and shown when placed
- Carry capacity limits
- Visual inventory display

### 4. Economy Integration
- Props have base values that are multiplied by rarity weights
- Collected props convert to currency via Economy Manager
- Visual feedback when collecting props

### 5. Persistence
- Tracks collected props across sessions
- Saves player progress and last online time
- Restores state when players return

## Files Created

### 1. Props_Areas_Manager.verse
The main system that handles:
- Area management and prop spawning
- Player inventory and carrying
- Economy integration
- Core gameplay logic

### 2. Props_Areas_Persistence.verse  
Handles data persistence:
- Saves and loads player progress
- Tracks collected props
- Manages online/offline time

### 3. Props_Areas_Example_Config.verse
Example configuration showing how to set up:
- Rarity tiers (Common, Uncommon, Rare, Epic, Legendary)
- Prop presets with different values
- Area configurations with different rarity restrictions

## Configuration Guide

### Step 1: Set Up Rarities
```verse
# Example rarity configuration
Rarities := array{
    CustomRarity{
        RarityName := "Common",
        DisplayName := "Common", 
        Color := NamedColors.White,
        Weight := 1.0  # Base multiplier
    },
    CustomRarity{
        RarityName := "Uncommon",
        DisplayName := "Uncommon",
        Color := NamedColors.Green,
        Weight := 1.5  # 1.5x value
    },
    CustomRarity{
        RarityName := "Rare", 
        DisplayName := "Rare",
        Color := NamedColors.Blue,
        Weight := 2.0  # 2x value
    }
}
```

### Step 2: Create Prop Presets
```verse
PropPresets := array{
    PropPreset{
        PropName := "WoodLog",
        DisplayName := "Wood Log",
        PropAsset := WoodLogAsset,
        BaseValue := 10,
        AllowedRarities := array{"Common"},
        PickupSound := WoodPickupSound,
        PlaceSound := WoodPlaceSound
    },
    PropPreset{
        PropName := "Stone", 
        DisplayName := "Stone",
        PropAsset := StoneAsset,
        BaseValue := 15,
        AllowedRarities := array{"Common", "Uncommon"},
        PickupSound := StonePickupSound,
        PlaceSound := StonePlaceSound
    }
}
```

### Step 3: Define Areas
```verse
PropsAreas := array{
    PropsArea{
        AreaName := "Forest",
        AreaPositions := array{
            transform{Translation := vector3{X := 100, Y := 200, Z := 50}},
            transform{Translation := vector3{X := 150, Y := 250, Z := 50}},
            # Add more positions...
        },
        AllowedRarities := array{"Common"},
        MaxProps := 10,
        RespawnTime := 30.0,
        AreaDisplayProp := ForestSignProp,
        AreaDisplayText := ForestTextBanner
    },
    PropsArea{
        AreaName := "Cave", 
        AreaPositions := array{
            transform{Translation := vector3{X := 500, Y := 300, Z := 100}},
            # Add more positions...
        },
        AllowedRarities := array{"Common", "Uncommon"},
        MaxProps := 5,
        RespawnTime := 60.0,
        AreaDisplayProp := CaveSignProp,
        AreaDisplayText := CaveTextBanner
    }
}
```

### Step 4: Connect Managers
1. Create a `Props_Areas_Manager` device
2. Create a `Props_Areas_Persistence_Manager` device  
3. Link the persistence manager to the main manager
4. Link the Economy Manager to the main manager
5. Configure all the arrays (Rarities, PropPresets, PropsAreas)

## Gameplay Flow

1. **Spawning**: Props automatically spawn in designated areas based on rarity rules
2. **Discovery**: Players explore areas to find props
3. **Collection**: Players pick up props when near them
4. **Carrying**: Players can carry multiple props (up to MaxCarryCapacity)
5. **Deposit**: Players take props to collection points to convert to currency
6. **Progression**: Different areas offer different rarity props with higher values

## Migration from Steal Manager

This system replaces the "falling from sky" mechanic with:
- **Precise positioning**: Uses transform arrays for exact placement
- **Area-based rarity control**: Each area defines which rarities can spawn
- **Farm Manager carrying**: Uses the same pickup/carry mechanics
- **Economy Manager integration**: Replaces Resource Manager with Economy Manager

## Technical Notes

- The system uses the same persistence pattern as other managers
- All player data is saved when they leave
- Props are dynamically created and destroyed to manage performance
- Distance-based interaction ensures players can only pick up nearby props

## Future Enhancements

- Add prop decay/despawn timers
- Implement area ownership or team-based collection
- Add special "golden" props with higher values
- Create crafting system using collected props
- Add visual effects for rare prop spawning