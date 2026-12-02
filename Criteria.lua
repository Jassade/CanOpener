local _, CanOpenerGlobal = ...

local function createStrategy(name, filterFn)
    return { name = name, shouldFilter = filterFn }
end

local CriteriaContext = {}
CriteriaContext.__index = CriteriaContext

-- skip (optional) is a set of strategy names to leave out, e.g. { lockbox = true }.
-- Auto-open uses it to replace the button filters with stricter checks of its own.
function CriteriaContext:evaluateAll(itemID, cacheDetails, count, skip)
    for _, strategy in ipairs(self.strategies) do
        if not (skip and skip[strategy.name]) and strategy.shouldFilter(itemID, cacheDetails, count) then
            return false
        end
    end
    return true
end

-- Define filter strategies
local skipRousing = createStrategy("skipRousing", function(itemID, cacheDetails, count)
    return not CanOpenerSavedVars.showRousing and cacheDetails.isRousing
end)

local threshold = createStrategy("threshold", function(itemID, cacheDetails, count)
    return (cacheDetails.threshold or 1) > count
end)

local levelRequirement = createStrategy("levelRequirement", function(itemID, cacheDetails, count)
    local _,_,_,_,itemMinLevel = C_Item.GetItemInfo(itemID)
    if not itemMinLevel then
        return false
    end
    CanOpenerGlobal.DebugLog("LevelRequirement - itemMinLevel: " .. tostring(itemMinLevel) .. ", playerLevel: " .. tostring(UnitLevel("player")))
    return not CanOpenerSavedVars.showLevelRestrictedItems and itemMinLevel > UnitLevel("player")
end)

local questTimeGate = createStrategy("questTimeGate", function(itemID, cacheDetails, count)
    return cacheDetails.questId and C_QuestLog.IsQuestFlaggedCompleted(cacheDetails.questId)
end)

-- 1804 = Pick Lock (Rogue), 312916 = Skeleton Pinkie (Mechagnome)
-- C_SpellBook.IsSpellKnown replaced the global IsSpellKnown, which is deprecated. The
-- spell bank argument defaults to Player, which is what both of these are.
local lockbox = createStrategy("lockbox", function(itemID, cacheDetails, count)
    if not cacheDetails.lockbox then return false end
    if CanOpenerSavedVars.showLockboxes then return false end
    return not (C_SpellBook.IsSpellKnown(1804) or C_SpellBook.IsSpellKnown(312916))
end)

-- Build strategy list
local strategies = { skipRousing, threshold, levelRequirement, questTimeGate, lockbox }

-- Drain event-registered strategies
for _, entry in ipairs(CanOpenerGlobal._eventStrategies) do
    table.insert(strategies, createStrategy(entry.name, entry.filterFn))
end

CanOpenerGlobal.CriteriaContext = setmetatable({ strategies = strategies }, CriteriaContext)
