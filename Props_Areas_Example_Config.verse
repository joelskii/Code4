# PROPS AREAS EXAMPLE CONFIGURATION
# This file shows how to configure the Props Areas Manager system

# Example usage in your game:
#
# 1. Create a Props_Areas_Manager device
# 2. Create a Props_Areas_Persistence_Manager device
# 3. Configure the rarities, prop presets, and areas
# 4. Link the persistence manager to the main manager

# Example Rarities Configuration:
# Common (most frequent, lowest value multiplier)
# Uncommon 
# Rare
# Epic
# Legendary (least frequent, highest value multiplier)

# Example Prop Presets:
# - Wood Log: Common rarity, base value 10
# - Stone: Common/Uncommon, base value 15  
# - Metal Scrap: Uncommon/Rare, base value 25
# - Gem: Rare/Epic, base value 50
# - Diamond: Epic/Legendary, base value 100

# Example Areas Configuration:
# - Forest Area: Only Common props, many spawn points
# - Cave Area: Common/Uncommon props, moderate spawn points  
# - Mountain Area: Uncommon/Rare props, fewer spawn points
# - Volcano Area: Rare/Epic/Legendary props, very few spawn points

# Gameplay Flow:
# 1. Props spawn in designated areas based on rarity rules
# 2. Players can pick up props (like Farm Manager carrying)
# 3. Players can carry props to collection points
# 4. When collected, props are converted to currency via Economy Manager
# 5. Different areas have different rarity distributions
# 6. Player progress is saved via Persistence Manager