using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Simulation }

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


#THIS SCRIPT HOLDS & ADDS ALL PERSISTABLE VARIABLES FOR PLAYERS

#Stat type that is persistable
player_stat := class<final><persistable>:
    CurrentValue:int = 0
    SetHighestValue(NewValue:int)<transacts>:int=
        CurrentValue

#Makes a new stat based off of the current value
MakeUpdatedPlayerStat<constructor>(OldStats:player_stat, NewValue:int)<transacts> := player_stat:
    CurrentValue := NewValue

#Resource Persistable classes ---------------------------------------------------------------------------------------------------------------------
resource_data := class<final><persistable>:
    ResourceName : string
    ResourceCount : float
    ResourceBoost : float
    ResourceChance : float 
    ResourceVisibility : logic
MakeResourceData<constructor>(OldResourceData : resource_data)<transacts> := resource_data:
    ResourceName := OldResourceData.ResourceName
    ResourceCount := OldResourceData.ResourceCount
    ResourceBoost := OldResourceData.ResourceBoost
    ResourceChance := OldResourceData.ResourceChance
    ResourceVisibility := OldResourceData.ResourceVisibility

#RPG Persistable classes ---------------------------------------------------------------------------------------------------------------------

#Attributes
attribute_data := class<final><persistable>:
    AttributeName : string
    AttributeValue : float = 0.0
    AttributePoints : float = 0.0
    AttributeBoost : float = 1.0
    AttributeCriticalChance : float = 0.0
    AttributeCriticalMultiplier : float = 0.0
MakeAttributeData<constructor>(OldAttributeData : attribute_data)<transacts> := attribute_data:
    AttributeName := OldAttributeData.AttributeName
    AttributeValue := OldAttributeData.AttributeValue
    AttributePoints := OldAttributeData.AttributePoints
    AttributeBoost := OldAttributeData.AttributeBoost
    AttributeCriticalChance := OldAttributeData.AttributeCriticalChance
    AttributeCriticalMultiplier := OldAttributeData.AttributeCriticalMultiplier

#Stat Effectors
stat_effector_data := class<final><persistable>:
    StatIdx : int
    StatLevel : int
    StatUpgradeLevel : int   
MakeStatEffectorData<constructor>(OldEffectorData : stat_effector_data)<transacts> := stat_effector_data:
    StatIdx := OldEffectorData.StatIdx
    StatLevel := OldEffectorData.StatLevel
    StatUpgradeLevel := OldEffectorData.StatUpgradeLevel

#Pets
rpg_pet_data := class<final><persistable>:
    PetIdx : int
    OwnedCount : int
    PetLevel : int
MakeRPGPetData<constructor>(OldPetData : rpg_pet_data)<transacts> := rpg_pet_data:
    PetIdx := OldPetData.PetIdx
    OwnedCount := OldPetData.OwnedCount
    PetLevel := OldPetData.PetLevel

#Weapons
rpg_weapon_data := class<final><persistable>:
    WeaponIdx : int
    WeaponLevel : int
MakeRPGWeaponData<constructor>(OldWeaponData : rpg_weapon_data)<transacts> := rpg_weapon_data:
    WeaponIdx := OldWeaponData.WeaponIdx
    WeaponLevel := OldWeaponData.WeaponLevel

#Tycoon Persistable classes ---------------------------------------------------------------------------------------------------------------------
helper_data := class<final><persistable>:
    HelperIdx : int
    OwnedHelperCount : int
MakeHelperNPCData<constructor>(OldHelperData : helper_data)<transacts> := helper_data:
    HelperIdx := OldHelperData.HelperIdx
    OwnedHelperCount := OldHelperData.OwnedHelperCount

#RP Persistable classes ---------------------------------------------------------------------------------------------------------------------

#Props
rp_prop_data := class<final><persistable>:
    PropIDX : int
    PropStoredCount : int

MakePropData<constructor>(OldPropData : rp_prop_data)<transacts> := rp_prop_data:
    PropIDX := OldPropData.PropIDX
    PropStoredCount := OldPropData.PropStoredCount

#Houses
rp_house_data := class<final><persistable>:
    HousePlotType : string
    HouseSavedPropPositions : []vector3
    HouseSavedPropRotations : []vector3
    HouseSavedAssetsIDXs : []int
MakeHouseData<constructor>(OldHouseData : rp_house_data)<transacts> := rp_house_data:
    HousePlotType := OldHouseData.HousePlotType
    HouseSavedPropPositions := OldHouseData.HouseSavedPropPositions
    HouseSavedPropRotations := OldHouseData.HouseSavedPropRotations
    HouseSavedAssetsIDXs := OldHouseData.HouseSavedAssetsIDXs

#Heists
rp_heist_data := class<final><persistable>:
    HeistAddedDuration : float = 0.0
    HeistIncreasedInteractionTime : float = 0.0
    HeistResourceBoost : float = 1.0
MakeHeistData<constructor>(OldHeistData : rp_heist_data)<transacts> := rp_heist_data:
    HeistAddedDuration := OldHeistData.HeistAddedDuration
    HeistIncreasedInteractionTime := OldHeistData.HeistIncreasedInteractionTime
    HeistResourceBoost := OldHeistData.HeistResourceBoost

#Pickaxes
owned_pickaxe_data := class<final><persistable>:
    PickaxeIdx : int
    LevelIdx : int
MakeOwnedPickaxeData<constructor>(OldPickaxeData : owned_pickaxe_data)<transacts> := owned_pickaxe_data:
    PickaxeIdx := OldPickaxeData.PickaxeIdx
    LevelIdx := OldPickaxeData.LevelIdx

#Steal classes ---------------------------------------------------------------------------------------------------------------------
owned_character_data := class<final><persistable>:
    CharacterName : string
    HeldValue : float
    Count : int
    Variant : string
MakeOwnedCharacterData<constructor>(OldCharacterData : owned_character_data)<transacts> := owned_character_data:
    CharacterName := OldCharacterData.CharacterName
    HeldValue := OldCharacterData.HeldValue
    Count := OldCharacterData.Count
    Variant := OldCharacterData.Variant


#Table holding all of the different persistable variables
player_stats_table := class<final><persistable>:

    StablePlayerID : string = ""
    FriendsList : []string = array{}
    CurrentBaseIndex : int = 0

#Resources Content -----------------------------------------------------------------------------------------------------------------------------
    ResourceCollection : []resource_data = array{}

#Tycoon Content -----------------------------------------------------------------------------------------------------------------------------
    BoughtPets : []int = array {}
    BoughtDoors : []int = array {}
    BoughtApparels : []int = array{}
    BoughtColors : []int = array{}
    ClaimedRewards : []int = array{}
    EquippedColors : []int = array {}
    EquippedPets : []int = array {}
    EquippedApparels : []int = array {0,0,0}
    Bar1Upgrades : []int = array {}
    Bar2Upgrades : []int = array {}
    Bar3Upgrades : []int = array{}
    CrateProgress : [][]int = array{}
    HelperNPCs : []helper_data = array{}
    Playtime : float = 0.0
    PlotID : int = 0

#Quest Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedIDXs : []int = array{}
    CompletedIDXs : []int = array{}
    AssignedIDXs : []int = array{}
    FailedIDXs : []int = array{}

#Ranked Content -------------------------------------------------------------------------------------------------------------------------------
    RankValue : float = 0.0
    Eliminations : float = 0.0
    Deaths : float = 0.0
    Wins : float = 0.0
    Loses : float = 0.0
    Prestiges : float = 0.0

#Finisher Content -------------------------------------------------------------------------------------------------------------------------------
    BoughtFinishers : []int = array {}
    EquippedFinisher : int = 0

#Daily Reward Content -------------------------------------------------------------------------------------------------------------------------------
    DRClaimedDays : int = 0
    DRTimeUntilNextClaim : int = 0
    DRHasPremium : int = 0

#RPG Content --------------------------------------------------------------------------------------------------------------------------------
    BoughtRPGZones : []int = array{}
    EquippedRPGPets : []int = array {}
    EquippedRPGWeapons : []int = array {}
    AttributeCollections : []attribute_data = array{}
    EffectorCollections : []stat_effector_data = array{}
    FortHealthAttributeCollection : []float = array{0.0,0.0,1.0}
    FortShieldAttributeCollection : []float = array{0.0,0.0,1.0}
    PrestigeCount : float = 0.0
    RPGMaxPetEquipCount : float = 1.0
    OwnedRPGPets : []rpg_pet_data = array{}
    OwnedRPGWeapons : []rpg_weapon_data = array{}

#Gun Game Content --------------------------------------------------------------------------------------------------------------------------------
    WeaponIDX : int = 0

#RP Content --------------------------------------------------------------------------------------------------------------------------------
    PropCollection : []rp_prop_data = array{}
    HouseCollection : []rp_house_data = array{}
    HeistData : rp_heist_data = rp_heist_data{}

#Blocks Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedPickaxes : []owned_pickaxe_data = array{}

#Steal Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedCharacters : []owned_character_data = array{}
    AddedTimerTime : float = 0.0
    OwnedSlapper : string = ""
    LastOnlineTime : float = 0.0
    SlotSets : []int = array{}


#Player map to connect all of the values to a player
var PlayerStatsMap:weak_map(player, player_stats_table) = map{}

#Makes a new stats table from the current/old table
MakePlayerStatsTable<constructor>(OldTable:player_stats_table)<transacts> := player_stats_table:
#Resources Content -----------------------------------------------------------------------------------------------------------------------------
    ResourceCollection := OldTable.ResourceCollection

#Tycoon Content -----------------------------------------------------------------------------------------------------------------------------
    BoughtPets := OldTable.BoughtPets
    BoughtDoors := OldTable.BoughtDoors
    BoughtApparels := OldTable.BoughtApparels
    BoughtColors := OldTable.BoughtColors
    ClaimedRewards := OldTable.ClaimedRewards
    EquippedColors := OldTable.EquippedColors
    EquippedPets := OldTable.EquippedPets
    EquippedApparels := OldTable.EquippedApparels
    Bar1Upgrades := OldTable.Bar1Upgrades
    Bar2Upgrades := OldTable.Bar2Upgrades 
    Bar3Upgrades := OldTable.Bar3Upgrades
    CrateProgress := OldTable.CrateProgress
    PlotID := OldTable.PlotID
    HelperNPCs := OldTable.HelperNPCs
    Playtime := OldTable.Playtime

#Ranked Content -------------------------------------------------------------------------------------------------------------------------------
    RankValue := OldTable.RankValue
    Eliminations := OldTable.Eliminations
    Deaths := OldTable.Deaths
    Wins := OldTable.Wins
    Loses := OldTable.Loses
    Prestiges := OldTable.Prestiges

#Finisher Content -------------------------------------------------------------------------------------------------------------------------------
    BoughtFinishers := OldTable.BoughtFinishers
    EquippedFinisher := OldTable.EquippedFinisher

#Daily Reward Content -------------------------------------------------------------------------------------------------------------------------------
    DRClaimedDays := OldTable.DRClaimedDays
    DRTimeUntilNextClaim := OldTable.DRTimeUntilNextClaim
    DRHasPremium := OldTable.DRHasPremium

#RPG Content --------------------------------------------------------------------------------------------------------------------------------
    BoughtRPGZones := OldTable.BoughtRPGZones
    EquippedRPGPets := OldTable.EquippedRPGPets
    EquippedRPGWeapons := OldTable.EquippedRPGWeapons
    AttributeCollections := OldTable.AttributeCollections
    EffectorCollections := OldTable.EffectorCollections
    FortShieldAttributeCollection := OldTable.FortShieldAttributeCollection
    FortHealthAttributeCollection := OldTable.FortHealthAttributeCollection
    PrestigeCount := OldTable.PrestigeCount
    RPGMaxPetEquipCount := OldTable.RPGMaxPetEquipCount
    OwnedRPGPets := OldTable.OwnedRPGPets
    OwnedRPGWeapons := OldTable.OwnedRPGWeapons

#Quest Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedIDXs := OldTable.OwnedIDXs
    CompletedIDXs := OldTable.CompletedIDXs
    AssignedIDXs := OldTable.AssignedIDXs
    FailedIDXs := OldTable.FailedIDXs

#Gun Game Content --------------------------------------------------------------------------------------------------------------------------------
    WeaponIDX := OldTable.WeaponIDX

#RP Content --------------------------------------------------------------------------------------------------------------------------------
    PropCollection := OldTable.PropCollection
    HouseCollection := OldTable.HouseCollection
    HeistData := OldTable.HeistData

#Blocks Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedPickaxes := OldTable.OwnedPickaxes

#Steal Content -------------------------------------------------------------------------------------------------------------------------------
    OwnedCharacters := OldTable.OwnedCharacters
    AddedTimerTime := OldTable.AddedTimerTime
    OwnedSlapper := OldTable.OwnedSlapper
    LastOnlineTime := OldTable.LastOnlineTime
    SlotSets := OldTable.SlotSets

    StablePlayerID := OldTable.StablePlayerID
    FriendsList := OldTable.FriendsList
    CurrentBaseIndex := OldTable.CurrentBaseIndex

#Base stat type for each resource
stat_type := class<computes><abstract> :
    Name : string


#Classes of all different stat types
StatType := module:
#Resources Content -----------------------------------------------------------------------------------------------------------------------------
    resource_collection<public> := class<computes>(stat_type):
    ResourceCollection <public>:resource_collection = resource_collection{Name := "ResourceCollection"}

#Tycoon Content -----------------------------------------------------------------------------------------------------------------------------
    doors<public> := class<computes>(stat_type):
    pets<public> := class<computes>(stat_type):
    apparels<public> := class<computes>(stat_type):
    colors<public> := class<computes>(stat_type):
    rewards<public> := class<computes>(stat_type):
    equippedcolors<public> := class<computes>(stat_type):
    equippedpets<public> := class<computes>(stat_type):
    equippedapparels<public> := class<computes>(stat_type):
    crateprogress<public> := class<computes>(stat_type):
    playtime<public> := class<computes>(stat_type):
    bar1upgrades<public> := class<computes>(stat_type):
    bar2upgrades<public> := class<computes>(stat_type):
    bar3upgrades<public> := class<computes>(stat_type):
    plotid<public> := class<computes>(stat_type):
    helper_npc_data<public> := class<computes>(stat_type):
    Doors <public>:doors = doors{Name := "Doors"}
    Pets <public>:pets = pets{Name := "Pets"}
    Apparels <public>:apparels = apparels{Name := "Apparels"}
    Colors <public>:colors = colors{Name := "Colors"}
    ClaimedRewards<public>:rewards = rewards{Name := "ClaimedRewards"}
    EquippedColours <public>:equippedcolors = equippedcolors{Name := "EquippedColors"}
    EquippedPets <public>:equippedpets = equippedpets{Name := "EquippedPets"}
    EquippedApparels <public>:equippedapparels = equippedapparels{Name := "EquippedApparels"}
    CrateProgress <public>:crateprogress = crateprogress{Name := "CrateProgress"}
    Playtime <public>:playtime = playtime{Name := "Playtime"}
    Bar1Upgrades <public>:bar1upgrades = bar1upgrades{Name := "Bar1Upgrades"}
    Bar2Upgrades <public>:bar2upgrades = bar2upgrades{Name := "Bar2Upgrades"}
    Bar3Upgrades <public>:bar3upgrades = bar3upgrades{Name := "Bar3Upgrades"}
    PlotID<public>:plotid = plotid{Name := "PlotID"}
    HelperNPCs<public>:helper_npc_data = helper_npc_data{Name := "HelperNPCs"}
    
#Ranked Content -------------------------------------------------------------------------------------------------------------------------------
    rankvalue_stat<public> := class<computes>(stat_type):
    eliminations_stat<public> := class<computes>(stat_type):
    deaths_stat<public> := class<computes>(stat_type):
    wins_stat<public> := class<computes>(stat_type):
    loses_stat<public> := class<computes>(stat_type):
    prestiges_stat<public> := class<computes>(stat_type):
    RankValue<public>:rankvalue_stat = rankvalue_stat{Name := "RankValue"}
    Eliminations<public>:eliminations_stat = eliminations_stat{Name := "Eliminations"}
    Deaths<public>:deaths_stat = deaths_stat{Name := "Deaths"}
    Wins<public>:wins_stat = wins_stat{Name := "Wins"}
    Loses<public>:loses_stat = loses_stat{Name := "Loses"}
    Prestiges<public>:prestiges_stat = prestiges_stat{Name := "Prestiges"}
       
#Finisher Content -------------------------------------------------------------------------------------------------------------------------------
    boughtfinishers<public> := class<computes>(stat_type):
    equippedfinisher<public> := class<computes>(stat_type):
    BoughtFinishers <public>:boughtfinishers = boughtfinishers{Name := "BoughtFinishers"}
    EquippedFinisher <public>:equippedfinisher = equippedfinisher{Name := "EquippedFinisher"}

#Daily Reward Content -------------------------------------------------------------------------------------------------------------------------------
    daysclaimed<public> := class<computes>(stat_type):
    timetilnextclaim<public> := class<computes>(stat_type):
    drhaspremium<public> := class<computes>(stat_type):    
    DRClaimedDays <public>:daysclaimed = daysclaimed{Name := "ClaimedDays"}
    DRTimeUntilNextClaim <public>:timetilnextclaim = timetilnextclaim{Name := "TimeUntilNextClaim"}
    DRHasPremium <public>:drhaspremium = drhaspremium{Name := "DRHasPremium"}
    
#RPG Content --------------------------------------------------------------------------------------------------------------------------------
    boughtrpgzones<public> := class<computes>(stat_type):
    equippedrpgpets<public> := class<computes>(stat_type):
    equippedrpgweapons<public> := class<computes>(stat_type):
    attribute_collection<public> := class<computes>(stat_type):
    effector_collection<public> := class<computes>(stat_type):
    fortschildattributecollection<public> := class<computes>(stat_type):
    forthealthattributecollection<public> := class<computes>(stat_type):
    prestigecount<public> := class<computes>(stat_type):
    rpgmaxpetequipcount<public> := class<computes>(stat_type):
    ownedrpgpets<public> := class<computes>(stat_type):
    ownedrpgweapons<public> := class<computes>(stat_type):
    collectionchance<public> := class<computes>(stat_type):
    BoughtRPGZones <public>:boughtrpgzones = boughtrpgzones{Name := "BoughtRPGZones"}
    EquippedRPGPets <public>:equippedrpgpets = equippedrpgpets{Name := "EquippedRPGPets"}
    EquippedRPGWeapons <public>:equippedrpgweapons = equippedrpgweapons{Name := "EquippedRPGWeapons"}
    AttributeCollection <public>:attribute_collection = attribute_collection{Name := "AttributeCollection"}
    EffectorCollection <public>:effector_collection = effector_collection{Name := "EffectorCollection"}
    FortShieldAttributeCollection <public>:fortschildattributecollection = fortschildattributecollection{Name := "FortShieldAttributeCollection"}
    FortHealthAttributeCollection <public>:forthealthattributecollection = forthealthattributecollection{Name := "FortHealthAttributeCollection"}
    PrestigeCount <public>:prestigecount = prestigecount{Name := "PrestigeCount"}
    RPGMaxPetEquipCount <public>:rpgmaxpetequipcount = rpgmaxpetequipcount{Name := "RPGMaxPetEquipCount"}
    OwnedRPGPets <public>:ownedrpgpets = ownedrpgpets{Name := "OwnedRPGPets"}
    OwnedRPGWeapons <public>:ownedrpgweapons = ownedrpgweapons{Name := "OwnedRPGWeapons"}
    CollectionChance <public>:collectionchance = collectionchance{Name := "CollectionChance"}

#Quest Content -------------------------------------------------------------------------------------------------------------------------------
    ownedidxs<public> := class<computes>(stat_type):
    completedidxs<public> := class<computes>(stat_type):
    assignedidxs<public> := class<computes>(stat_type):
    failedidxs<public> := class<computes>(stat_type):
    OwnedIDXs <public>:ownedidxs = ownedidxs{Name := "OwnedIDXs"}
    CompletedIDXs <public>:completedidxs = completedidxs{Name := "CompletedIDXs"}
    AssignedIDXs <public>:assignedidxs = assignedidxs{Name := "AssignedIDXs"}
    FailedIDXs <public>:failedidxs = failedidxs{Name := "FailedIDXs"}

#Gun Game Content --------------------------------------------------------------------------------------------------------------------------------
    weaponidx<public> := class<computes>(stat_type):
    WeaponIDX <public>:weaponidx = weaponidx{Name := "WeaponIDX"}

#RP Content --------------------------------------------------------------------------------------------------------------------------------
    propcollection<public> := class<computes>(stat_type):
    housecollection<public> := class<computes>(stat_type):
    heistdata<public> := class<computes>(stat_type):
    PropCollection <public>:propcollection = propcollection{Name := "PropCollection"}
    HouseCollection <public>:housecollection = housecollection{Name := "HouseCollection"}
    HeistData <public>:heistdata = heistdata{Name := "HeistData"}

#Blocks Content -------------------------------------------------------------------------------------------------------------------------------
    ownedpickaxes<public> := class<computes>(stat_type):
    OwnedPickaxes <public>:ownedpickaxes = ownedpickaxes{Name := "OwnedPickaxes"}

#Steal Content -------------------------------------------------------------------------------------------------------------------------------
    ownedcharacters<public> := class<computes>(stat_type):
    addedtimertime<public> := class<computes>(stat_type):
    ownedslapper<public> := class<computes>(stat_type):
    lastonlinetime<public> := class<computes>(stat_type):
    slotsets<public> := class<computes>(stat_type):
    OwnedCharacters <public>:ownedcharacters = ownedcharacters{Name := "OwnedCharacters"}
    AddedTimerTime <public>:addedtimertime = addedtimertime{Name := "AddedTimerTime"}
    OwnedSlapper <public>:ownedslapper = ownedslapper{Name := "OwnedSlapper"}
    LastOnlineTime <public>:lastonlinetime = lastonlinetime{Name := "LastOnlineTime"}
    SlotSets <public>:slotsets = slotsets{Name := "SlotSets"}

    # ADD THESE 6 LINES:
    stableplayerid<public> := class<computes>(stat_type):
    friendslist<public> := class<computes>(stat_type):
    currentbaseindex<public> := class<computes>(stat_type):
    StablePlayerID <public>:stableplayerid = stableplayerid{Name := "StablePlayerID"}
    FriendsList <public>:friendslist = friendslist{Name := "FriendsList"}
    CurrentBaseIndex <public>:currentbaseindex = currentbaseindex{Name := "CurrentBaseIndex"}

#Persistence Manager interface
Persistence_Manager := interface():
    InitializePlayer(Player:player):void

    GetPlayerStats(Agent:agent)<decides><transacts>:player_stats_table

    RecordPlayerStat(Agent:agent, Stat:stat_type, ?Score:float = 0.0):void

    SetPlayerStat(Agent:agent, Stat:stat_type, ?Score:float = 0.0):void

    RecordPlayerArrStat(Agent:agent, Stat:stat_type, ?Score:int = 0):void

    SetPlayerArrStat(Agent:agent, Stat:stat_type, ?Score:[]int):void

    ResetPlayerArrStat(Agent:agent, Stat:stat_type):void

    RemovePlayerArrStat(Agent:agent, Stat:stat_type, ?Score:int = 0):void

    ReplacePlayerArrStat(Agent:agent, Stat:stat_type, ?ReplaceInt:int = 0 , ?Score:int = 0):void

#A base persistence manager class that can be used for other persistence managers
Base_Persistence_Manager := class(Persistence_Manager):

    #Initializes a player into the player map
    InitializePlayer<override>(Player:player):void=
        if:
            Player.IsActive[]
            not PlayerStatsMap[Player]
            set PlayerStatsMap[Player] = player_stats_table{}

    #Gets the players current stats
    GetPlayerStats<override>(Agent:agent)<decides><transacts>:player_stats_table=
        var PlayerStats:player_stats_table = player_stats_table{}
        if:
            Player := player[Agent]
            Player.IsActive[]
            PlayerStatsTable := PlayerStatsMap[Player]
            set PlayerStats = MakePlayerStatsTable(PlayerStatsTable)
        PlayerStats


    RecordPlayerStat<override>(Agent:agent, Stat:stat_type, ?Score:float = 0.0):void=
        return

    SetPlayerStat<override>(Agent:agent, Stat:stat_type, ?Score:float = 0.0):void=
        return

    RecordPlayerArrStat<override>(Agent:agent, Stat:stat_type, ?Score:int = 0):void=
        return

    SetPlayerArrStat<override>(Agent:agent, Stat:stat_type, ?Score:[]int):void=
        return

    ResetPlayerArrStat<override>(Agent:agent, Stat:stat_type):void=
        return

    RemovePlayerArrStat<override>(Agent:agent, Stat:stat_type, ?Score:int = 0):void=
        return

    ReplacePlayerArrStat<override>(Agent:agent, Stat:stat_type, ?ReplaceInt:int = 0 , ?Score:int = 0):void=
        return