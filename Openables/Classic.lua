local _, CanOpenerGlobal = ...
-- Shared by retail and WoW: Forever: vanilla-era items exist on both flavors with the same item IDs.
local openables = CanOpenerGlobal.OpenablesFor("Classic")

local classicIDs = {
    5335,  -- A Sack of Coins
    5523,  -- Small Barnacled Clam
    5524,  -- Thick-Shelled Clam
    5738,  -- Covert Ops Pack
    6307,  -- Message in a Bottle
    6351,  -- Dented Crate
    6353,  -- Small Chest
    6356,  -- Battered Chest
    6357,  -- Sealed Crate
    6643,  -- Bloated Smallfish
    6645,  -- Bloated Mud Snapper
    6647,  -- Bloated Catfish
    6715,  -- Ruined Jumper Cables
    6755,  -- A Small Container of Gems
    6827,  -- Box of Supplies
    7190,  -- Scorched Rocket Boots
    7870,  -- Thaumaturgy Vessel Lockbox
    7973,  -- Big-Mouth Clam
    8366,  -- Bloated Trout
    8484,  -- Gadgetzan Water Co. Care Package
    8647,  -- Egg Crate
    9265,  -- Cuergo's Hidden Treasure
    9363,  -- Sparklematic-Wrapped Box
    9539,  -- Box of Rations
    9540,  -- Box of Spells
    9541,  -- Box of Goodies
    10456,  -- A Bulging Coin Purse
    10479,  -- Kovic's Trading Satchel
    10569,  -- Hoard of the Black Dragonflight
    10695,  -- Box of Empty Vials
    10752,  -- Emerald Encrusted Chest
    10773,  -- Hakkari Urn
    10834,  -- Felhound Tracker Kit
    11024,  -- Evergreen Herb Casing
    11107,  -- A Small Pack
    11422,  -- Goblin Engineer's Renewal Gift
    11423,  -- Gnome Engineer's Renewal Gift
    11568,  -- Torwa's Pouch
    11617,  -- Eridan's Supplies
    11883,  -- A Dingy Fanny Pack
    11887,  -- Cenarion Circle Cache
    11912,  -- Package of Empty Ooze Containers
    11955,  -- Bag of Empty Ooze Containers
    11966,  -- Small Sack of Coins
    12122,  -- Kum'isha's Junk
    12339,  -- Vaelan's Gift
    12849,  -- Demon Kissed Sack
    13881,  -- Bloated Redgill
    13891,  -- Bloated Salmon
    15102,  -- Un'Goro Tested Sample
    15103,  -- Corrupt Tested Sample
    15699,  -- Small Brown-Wrapped Package
    15874,  -- Soft-Shelled Clam
    15876,  -- Nathanos' Chest
    15902,  -- A Crazy Grab Bag
    18804,  -- Lord Grayson's Satchel
    19035,  -- Lard's Special Picnic Basket
    19150,  -- Sentinel Basic Care Package
    19151,  -- Sentinel Standard Care Package
    19152,  -- Sentinel Advanced Care Package
    19153,  -- Outrider Advanced Care Package
    19154,  -- Outrider Basic Care Package
    19155,  -- Outrider Standard Care Package
    19296,  -- Greater Darkmoon Prize
    19297,  -- Lesser Darkmoon Prize
    19298,  -- Minor Darkmoon Prize
    19422,  -- Darkmoon Faire Fortune
    19425,  -- Mysterious Lockbox
    20228,  -- Defiler's Advanced Care Package
    20229,  -- Defiler's Basic Care Package
    20230,  -- Defiler's Standard Care Package
    20231,  -- Arathor Advanced Care Package
    20233,  -- Arathor Basic Care Package
    20236,  -- Arathor Standard Care Package
    20469,  -- Decoded True Believer Clippings
    20805,  -- Followup Logistics Assignment
    20808,  -- Combat Assignment
    20809,  -- Tactical Assignment
    21042,  -- Narain's Special Kit
    21131,  -- Followup Combat Assignment
    21132,  -- Logistics Assignment
    21133,  -- Followup Tactical Assignment
    21156,  -- Scarab Bag
    21164,  -- Bloated Rockscale Cod
    21266,  -- Logistics Assignment
    21386,  -- Followup Logistics Assignment
    21509,  -- Ahn'Qiraj War Effort Supplies
    21510,  -- Ahn'Qiraj War Effort Supplies
    21511,  -- Ahn'Qiraj War Effort Supplies
    21512,  -- Ahn'Qiraj War Effort Supplies
    21513,  -- Ahn'Qiraj War Effort Supplies
    21528,  -- Colossal Bag of Loot
    21640,  -- Lunar Festival Fireworks Pack
    21740,  -- Small Rocket Recipes
    21741,  -- Cluster Rocket Recipes
    21742,  -- Large Rocket Recipes
    21743,  -- Large Cluster Rocket Recipes
    21812,  -- Box of Chocolates
    22137,  -- Ysida's Satchel
    22171,  -- Gift of Friendship: Thunder Bluff
    22320,  -- Mux's Quality Goods
    22568,  -- Sealed Craftsman's Writ
    22648,  -- Hive'Ashi Dossier
    22649,  -- Hive'Regal Dossier
    22650,  -- Hive'Zora Dossier
    22746,  -- Buccaneer's Uniform
    23022,  -- Curmudgeon's Payoff
}
for _, id in ipairs(classicIDs) do openables[id] = {} end

openables[4632] = { lockbox = true }  -- Ornate Bronze Lockbox
openables[4633] = { lockbox = true }  -- Heavy Bronze Lockbox
openables[4634] = { lockbox = true }  -- Iron Lockbox
openables[4636] = { lockbox = true }  -- Strong Iron Lockbox
openables[4637] = { lockbox = true }  -- Steel Lockbox
openables[4638] = { lockbox = true }  -- Reinforced Steel Lockbox
openables[5758] = { lockbox = true }  -- Mithril Lockbox
openables[5759] = { lockbox = true }  -- Thorium Lockbox
openables[5760] = { lockbox = true }  -- Eternium Lockbox
openables[6354] = { lockbox = true }  -- Small Locked Chest
openables[6355] = { lockbox = true }  -- Sturdy Locked Chest
openables[7209] = { lockbox = true }  -- Tazan's Satchel
openables[12033] = { lockbox = true }  -- Thaurissan Family Jewels
openables[13875] = { lockbox = true }  -- Ironbound Locked Chest
openables[13918] = { lockbox = true }  -- Reinforced Locked Chest
openables[16882] = { lockbox = true }  -- Battered Junkbox
openables[16883] = { lockbox = true }  -- Worn Junkbox
openables[16884] = { lockbox = true }  -- Sturdy Junkbox
openables[16885] = { lockbox = true }  -- Heavy Junkbox
openables[6352] = { noAutoOpen = true }  -- Waterlogged Crate
openables[8049] = { noAutoOpen = true }  -- Gnarlpine Necklace
openables[9276] = { noAutoOpen = true }  -- Pirate's Footlocker
openables[11937] = { noAutoOpen = true }  -- Fat Sack of Coins
openables[13874] = { noAutoOpen = true }  -- Heavy Crate
openables[17962] = { noAutoOpen = true }  -- Blue Sack of Gems
openables[17963] = { noAutoOpen = true }  -- Green Sack of Gems
openables[17964] = { noAutoOpen = true }  -- Gray Sack of Gems
openables[17965] = { noAutoOpen = true }  -- Yellow Sack of Gems
openables[17969] = { noAutoOpen = true }  -- Red Sack of Gems
openables[20708] = { noAutoOpen = true }  -- Tightly Sealed Trunk
openables[20767] = { noAutoOpen = true }  -- Scum Covered Bag
openables[21113] = { noAutoOpen = true }  -- Watertight Trunk
openables[21150] = { noAutoOpen = true }  -- Iron Bound Trunk
openables[21228] = { noAutoOpen = true }  -- Mithril Bound Trunk
openables[21975] = { noAutoOpen = true }  -- Pledge of Adoration: Stormwind
openables[21980] = { noAutoOpen = true }  -- Gift of Adoration: Ironforge
openables[21981] = { noAutoOpen = true }  -- Gift of Adoration: Stormwind
openables[22154] = { noAutoOpen = true }  -- Pledge of Adoration: Ironforge
openables[22155] = { noAutoOpen = true }  -- Pledge of Adoration: Darnassus
openables[22157] = { noAutoOpen = true }  -- Pledge of Adoration: Undercity
openables[11938] = { noAutoOpen = true }  -- Sack of Gems
openables[17685] = { noAutoOpen = true }  -- Smokywood Pastures Sampler
openables[17726] = { noAutoOpen = true }  -- Smokywood Pastures Special Gift
openables[17727] = { noAutoOpen = true }  -- Smokywood Pastures Gift Pack
openables[20601] = { noAutoOpen = true }  -- Sack of Spoils
openables[20602] = { noAutoOpen = true }  -- Chest of Spoils
openables[20603] = { noAutoOpen = true }  -- Bag of Spoils
openables[20766] = { noAutoOpen = true }  -- Slimy Bag
openables[20768] = { noAutoOpen = true }  -- Oozing Bag
openables[21191] = { noAutoOpen = true }  -- Carefully Wrapped Present
openables[21216] = { noAutoOpen = true }  -- Smokywood Pastures Extra-Special Gift
openables[21270] = { noAutoOpen = true }  -- Gently Shaken Gift
openables[21271] = { noAutoOpen = true }  -- Gently Shaken Gift
openables[21310] = { noAutoOpen = true }  -- Gaily Wrapped Present
openables[21315] = { noAutoOpen = true }  -- Smokywood Satchel
openables[21327] = { noAutoOpen = true }  -- Ticking Present
openables[21363] = { noAutoOpen = true }  -- Festive Gift
openables[21746] = { noAutoOpen = true }  -- Lucky Red Envelope
