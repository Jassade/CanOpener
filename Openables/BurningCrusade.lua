local _, CanOpenerGlobal = ...
if not CanOpenerGlobal.IsRetail then return end -- Retail-only content; never registered on WoW: Forever
local openables = CanOpenerGlobal.OpenablesFor("Burning Crusade")

local tbcIDs = {
    22159,  -- Pledge of Friendship: Darnassus
    22160,  -- Pledge of Friendship: Ironforge
    22161,  -- Pledge of Friendship: Orgrimmar
    22162,  -- Pledge of Friendship: Thunder Bluff
    22163,  -- Pledge of Friendship: Undercity
    22167,  -- Gift of Friendship: Darnassus
    22168,  -- Gift of Friendship: Ironforge
    22169,  -- Gift of Friendship: Orgrimmar
    22170,  -- Gift of Friendship: Stormwind
    22172,  -- Gift of Friendship: Undercity
    22178,  -- Pledge of Friendship: Stormwind
    23846,  -- Nolkai's Box
    23921,  -- Bulging Sack of Silver
    24336,  -- Fireproof Satchel
    24402,  -- Package of Identified Plants
    24476,  -- Jaggal Clam
    27446,  -- Mr. Pinchy's Gift
    27511,  -- Inscribed Scrollcase
    30260,  -- Voren'thal's Package
    30320,  -- Bundle of Nether Spikes
    30650,  -- Dertrok's Wand Case
    31408,  -- Offering of the Sha'tar
    31522,  -- Primal Mooncloth Supplies
    31800,  -- Outcast's Cache
    31955,  -- Arelion's Knapsack
    32064,  -- Protectorate Treasure Cache
    32462,  -- Morthis' Materials
    32624,  -- Large Iron Metamorphosis Geode
    32625,  -- Small Iron Metamorphosis Geode
    32626,  -- Large Copper Metamorphosis Geode
    32627,  -- Small Copper Metamorphosis Geode
    32628,  -- Large Silver Metamorphosis Geode
    32629,  -- Large Gold Metamorphosis Geode
    32630,  -- Small Gold Metamorphosis Geode
    32631,  -- Small Silver Metamorphosis Geode
    32724,  -- Sludge-Covered Object
    32777,  -- Kronk's Grab Bag
    32835,  -- Ogri'la Care Package
    33045,  -- Renn's Supplies
    33844,  -- Barrel of Fish
    33857,  -- Crate of Meat
    33926,  -- Sealed Scroll Case
    33928,  -- Hollowed Bone Decanter
    34077,  -- Crudely Wrapped Gift
    34583,  -- Aldor Supplies Package
    34584,  -- Scryer Supplies Package
    34585,  -- Scryer Supplies Package
    34587,  -- Aldor Supplies Package
    34592,  -- Aldor Supplies Package
    34593,  -- Scryer Supplies Package
    34594,  -- Scryer Supplies Package
    34595,  -- Aldor Supplies Package
    34863,  -- Bag of Fishing Treasures
    35232,  -- Shattered Sun Supplies
    35286,  -- Bloated Giant Sunfish
    35313,  -- Bloated Barbed Gill Trout
    35348,  -- Bag of Fishing Treasures
    35512,  -- Pocket Full of Snow
    35945,  -- Brilliant Glass
    37586,  -- Handful of Treats
}
for _, id in ipairs(tbcIDs) do openables[id] = {} end

openables[29569] = { lockbox = true }  -- Strong Junkbox
openables[31952] = { lockbox = true }  -- Khorium Lockbox
openables[21979] = { noAutoOpen = true }  -- Gift of Adoration: Darnassus
openables[22156] = { noAutoOpen = true }  -- Pledge of Adoration: Orgrimmar
openables[22158] = { noAutoOpen = true }  -- Pledge of Adoration: Thunder Bluff
openables[22164] = { noAutoOpen = true }  -- Gift of Adoration: Orgrimmar
openables[22165] = { noAutoOpen = true }  -- Gift of Adoration: Thunder Bluff
openables[22166] = { noAutoOpen = true }  -- Gift of Adoration: Undercity
openables[27481] = { noAutoOpen = true }  -- Heavy Supply Crate
openables[27513] = { noAutoOpen = true }  -- Curious Crate
openables[34846] = { noAutoOpen = true }  -- Black Sack of Gems
openables[25419] = { noAutoOpen = true }  -- Unmarked Bag of Gems
openables[25422] = { noAutoOpen = true }  -- Bulging Sack of Gems
openables[25423] = { noAutoOpen = true }  -- Bag of Premium Gems
openables[25424] = { noAutoOpen = true }  -- Gem-Stuffed Envelope
openables[34426] = { noAutoOpen = true }  -- Winter Veil Gift
