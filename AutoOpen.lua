local addonName, CanOpenerGlobal = ...

------------------------------------------------
-- Auto-Open
------------------------------------------------
-- Opens containers from the openables lists on its own, one at a time, out of combat.
-- C_Container.UseContainerItem needs no click for items that open a loot window, so this
-- uses no secure frames. Items whose use casts a spell (learning a pet, combining Rousing
-- elements) do need a click, so only items whose bag tooltip says "<Right Click to Open>"
-- (ITEM_OPENABLE) are opened; everything else is left to the buttons.
--
-- Not ContainerItemInfo.hasLoot: despite the name, the client reports it false for plain
-- containers such as Big-Mouth Clam and true only for lockbox-style items (Baganator and
-- Syndicator use it as their lockbox test). Gating on it skipped every ordinary container.
-- It is still accepted as a second signal, so an unlocked lockbox opens either way.
--
-- Flow: bag events schedule a tick. Each tick finds the first eligible item, checks it is
-- safe to open, opens it, and waits for the loot window to open and close (or for a
-- timeout) before the next one. The chain stops when nothing is left, in combat, or when
-- bags are nearly full; bag, combat-end, loot and settings events start it again.

local TICK_INTERVAL = 0.25     -- seconds between checks while an open is in flight
local HOLD_RETRY = 1           -- seconds between checks while something blocks opening
local SCAN_DELAY = 0.5         -- debounce after bag events
local ANSWER_TIMEOUT = 1.5     -- seconds an open waits for its loot window before it counts as refused
local LOOT_SETTLE = 1          -- seconds after the loot window closes before the bag count is trusted
local REFUSAL_LIMIT = 3        -- refused opens in a row before an item is set aside
local UNLOCK_RESCAN_DELAY = 0.5 -- a picked lock takes a moment to reach the tooltip
local LOGIN_DELAY = 5          -- give the client time to load bags and item data after login
local ZONE_DELAY = 2

-- The button filters for level and lockboxes are display choices ("show them anyway").
-- Auto-open replaces both with strict checks: never open above your level, never open a
-- box that is still locked, and do open one that has been unlocked, whoever unlocked it.
local SKIP_STRATEGIES = { levelRequirement = true, lockbox = true }

-- Instance types "Pause in Instances" covers (delves are scenarios). An allow list, so anything
-- else the client calls an instance, such as player housing, doesn't pause opening.
local PAUSE_INSTANCE_TYPES = { party = true, raid = true, scenario = true, pvp = true, arena = true }

-- Windows where using a bag item does something other than open it: sell it, bank it,
-- attach it to mail, trade it, list it, scrap it, socket it. Looked up by name at check
-- time because several of these load on demand. Interaction-manager events (below) cover
-- the same windows when a bag or bank addon replaces the Blizzard frame.
local BLOCKING_FRAMES = {
	"MerchantFrame", "MailFrame", "TradeFrame", "BankFrame", "GuildBankFrame",
	"AuctionHouseFrame", "AuctionFrame", "VoidStorageFrame", "ScrappingMachineFrame",
	"ItemInteractionFrame", "ItemSocketingFrame", "ItemUpgradeFrame", "LootFrame",
}

-- Only these interaction-manager windows hold auto-open. Tracking every type let one that
-- never sends its HIDE event (gossip, taxi, quest givers and the like) hold it for good.
local BLOCKING_INTERACTIONS = {}
if Enum and Enum.PlayerInteractionType then
	for _, key in ipairs({
		"TradePartner", "Merchant", "Vendor", "Banker", "CharacterBanker", "AccountBanker",
		"GuildBanker", "VoidStorageBanker", "MailInfo", "Auctioneer", "BlackMarketAuctioneer",
		"ScrappingMachine", "ItemInteraction", "ItemUpgrade",
	}) do
		local value = Enum.PlayerInteractionType[key]
		if value then
			BLOCKING_INTERACTIONS[value] = key
		end
	end
end

---@class CanOpenerPendingOpen
---@field itemID number
---@field count number the stack size before the open, so a drop means it worked
---@field at number when the open was sent, for the answer timeout
---@field answered boolean? a loot window opened for it
---@field closedAt number? when that loot window closed

local tickScheduled = false
local lootOpen = false
local openInteractions = {}   -- [interactionType] = true while that NPC/object window is up
---@type CanOpenerPendingOpen?
local opening = nil           -- the open in flight
local refusalCounts = {}      -- [itemID] = unanswered opens in a row
local setAside = {}           -- [itemID] = true: skipped until level-up or reload
local sawLockedBox = false    -- the last scan passed over a box that is still locked
local spaceNoticeShown = false
local autoLootTipShown = false

local function isEnabled()
	return CanOpenerSavedVars ~= nil and CanOpenerSavedVars.autoOpen
end

local function itemName(itemID)
	return C_Item.GetItemNameByID(itemID) or ("item " .. itemID)
end

------------------------------------------------
-- Safety Checks
------------------------------------------------
local function isCasting()
	-- Cast info can be secret on the 12.x client, and comparing a secret value (even with
	-- nil) errors. A plain truth test is allowed on any non-boolean secret, and the cast
	-- name is a string or nil, so this never compares. (This used to ask
	-- C_Secrets.ShouldUnitSpellCastingBeSecret first and treat "yes" as busy; that reports
	-- the general rule, not whether the player is casting, so it could hold forever.)
	if UnitCastingInfo("player") then return true end
	if UnitChannelInfo("player") then return true end
	return false
end

-- Returns the name of the first blocking window that is on screen, or nil.
-- IsVisible, not IsShown: bag addons such as Baganator reparent BankFrame and
-- GuildBankFrame to a hidden frame, where IsShown can stay true after the window closed.
-- Those replaced windows are covered by the interaction-manager events instead.
local function blockingFrameShown()
	for _, name in ipairs(BLOCKING_FRAMES) do
		local f = _G[name]
		if f and f.IsVisible and f:IsVisible() then
			return name
		end
	end
	return nil
end

local function blockingInteraction()
	local interactionType = next(openInteractions)
	return interactionType and BLOCKING_INTERACTIONS[interactionType] or nil
end

local function popupShown()
	if StaticPopup_HasDisplayedFrames then
		return StaticPopup_HasDisplayedFrames()
	end
	return StaticPopup1 ~= nil and StaticPopup1:IsShown()
end

-- Returns a reason string when opening must wait, nil when it is safe.
-- Combat is checked separately by the tick, since combat ends the chain instead of waiting.
local function holdReason()
	if UnitIsDeadOrGhost("player") then return "dead" end
	if lootOpen then return "loot window" end
	local window = blockingInteraction() or blockingFrameShown()
	if window then return "window open (" .. window .. ")" end
	if C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() then return "pet battle" end
	if IsStealthed() then return "stealth" end
	if isCasting() then return "casting" end
	if SpellIsTargeting() or CursorHasItem() then return "cursor" end
	if popupShown() then return "popup" end
	return nil
end

local function freeBagSlots()
	local free = 0
	for bag = CanOpenerGlobal.BagIndicies.Backpack, CanOpenerGlobal.BagIndicies.Bag_4 do
		local slots, family = C_Container.GetContainerNumFreeSlots(bag)
		if slots and (family == nil or family == 0) then
			free = free + slots
		end
	end
	return free
end

-- The free bag slots setting; below it, opening pauses.
local function minFreeSlots()
	return CanOpenerSavedVars.autoOpenFreeSlots
end

local function pausedByInstance()
	if not CanOpenerSavedVars.autoOpenPauseInInstances then return false end
	local _, instanceType = IsInInstance()
	return PAUSE_INSTANCE_TYPES[instanceType] or false
end

------------------------------------------------
-- Eligibility
------------------------------------------------
-- Reads the bag tooltip once. Returns openable ("<Right Click to Open>" line present) and
-- locked ("Locked" line present); openable is nil when the tooltip can't be read at all.
local function readTooltip(bag, slot)
	if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return nil, false end
	local data = C_TooltipInfo.GetBagItem(bag, slot)
	if not (data and data.lines) then return nil, false end
	-- Some client versions hand back lines whose text is still in .args; SurfaceArgs moves it
	-- to .leftText and does nothing once surfaced.
	if TooltipUtil and TooltipUtil.SurfaceArgs then
		TooltipUtil.SurfaceArgs(data)
		for _, line in ipairs(data.lines) do
			TooltipUtil.SurfaceArgs(line)
		end
	end
	-- Each constant is checked before comparing: matching against a nil constant would read
	-- every line that has no text as a hit.
	local openable, locked = false, false
	for _, line in ipairs(data.lines) do
		local text = line.leftText
		if text then
			if ITEM_OPENABLE and text == ITEM_OPENABLE then
				openable = true
			elseif LOCKED and text == LOCKED then
				locked = true
			end
		end
	end
	return openable, locked
end

-- Returns nil when the item in bag:slot can be opened now, otherwise a short reason it is
-- skipped (shown by /co auto status).
local function skipReason(bag, slot, info)
	local itemID = info.itemID
	local cacheDetails = itemID and CanOpenerGlobal.openables[itemID]
	if not cacheDetails then return "not on Can Opener's lists" end
	if CanOpenerGlobal.IsIgnored(itemID) then return "on your ignore list" end
	-- The per-item choice replaces the list flags and the lockbox setting, and nothing else:
	-- every check below still applies to an item set to Always.
	local choice = CanOpenerGlobal.GetAutoOpenChoice(itemID)
	if choice == "never" then return "set to Never on the Items page, use its button" end
	local block = choice ~= "always" and CanOpenerGlobal.DefaultAutoOpenBlock(cacheDetails)
	if block then return block .. ", use its button" end
	if setAside[itemID] then return "set aside until you level up or reload" end
	if info.isLocked then return "being moved" end -- picked up or mid-move, not lock-and-key locked

	-- The tooltip is empty until the client has the item's data; ITEM_DATA_LOAD_RESULT
	-- schedules another scan once it arrives.
	if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(itemID) then
		if C_Item.RequestLoadItemDataByID then
			C_Item.RequestLoadItemDataByID(itemID)
		end
		return "item data still loading"
	end

	local openable, locked = readTooltip(bag, slot)
	if locked then
		sawLockedBox = true
		return "still locked"
	end
	if not (openable or info.hasLoot) then
		return "needs a click (no \"<Right Click to Open>\" on it), use its button"
	end

	local _, _, _, _, minLevel = C_Item.GetItemInfo(itemID)
	if minLevel and minLevel > UnitLevel("player") then
		return "requires level " .. minLevel
	end

	local count = C_Item.GetItemCount(itemID) or 0
	if not CanOpenerGlobal.CriteriaContext:evaluateAll(itemID, cacheDetails, count, SKIP_STRATEGIES) then
		return "filtered out (not enough to combine, quest already done, or a Rousing item with Rousing hidden)"
	end
	return nil
end

local function findNextItem()
	sawLockedBox = false
	for bag = CanOpenerGlobal.BagIndicies.Backpack, CanOpenerGlobal.BagIndicies.ReagentBag do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID and CanOpenerGlobal.openables[info.itemID]
				and not skipReason(bag, slot, info) then
				return bag, slot, info.itemID
			end
		end
	end
	return nil
end

------------------------------------------------
-- Open Tracking
------------------------------------------------
local function putAside(itemID, why)
	setAside[itemID] = true
	refusalCounts[itemID] = nil
	CanOpenerGlobal.CanOut(": " .. itemName(itemID) .. " " .. why ..
		", so auto-open will skip it until you level up or reload. Its button still works.")
end

-- Settles the open in flight. answered: a loot window opened for it.
local function finishOpening(answered)
	local o = opening
	opening = nil
	if not o then return end
	if (C_Item.GetItemCount(o.itemID) or 0) < o.count then
		refusalCounts[o.itemID] = nil
		if CanOpenerSavedVars.autoOpenAnnounce then
			CanOpenerGlobal.CanOut(": Opened " .. (select(2, C_Item.GetItemInfo(o.itemID)) or itemName(o.itemID)))
		end
		return
	end
	if answered then
		-- The loot window came and went but the container is still there: it holds loot
		-- that can't be taken (unique item, full bags) or the player closed it on purpose.
		-- Opening it again would only pop the same window back up.
		putAside(o.itemID, "still has loot in it")
		return
	end
	local n = (refusalCounts[o.itemID] or 0) + 1
	refusalCounts[o.itemID] = n
	if n >= REFUSAL_LIMIT then
		putAside(o.itemID, "did not open after " .. REFUSAL_LIMIT .. " tries")
	end
end

------------------------------------------------
-- Tick
------------------------------------------------
local tick

local function schedule(delay)
	if tickScheduled then return end
	tickScheduled = true
	C_Timer.After(delay, tick)
end

tick = function()
	tickScheduled = false
	if not isEnabled() then
		opening = nil
		return
	end
	-- Combat ends the chain; PLAYER_REGEN_ENABLED starts it again.
	if InCombatLockdown() then return end

	local hold = holdReason()

	if opening then
		local now = GetTime()
		if opening.answered then
			-- LOOT_CLOSED schedules the next tick, then the bag count needs a moment to settle.
			if lootOpen then return end
			opening.closedAt = opening.closedAt or now
			if now - opening.closedAt < LOOT_SETTLE then
				schedule(TICK_INTERVAL)
				return
			end
			finishOpening(true)
		elseif hold then
			-- A cast bar or confirmation popup: the open is still being answered.
			opening.at = now
		elseif now - opening.at >= ANSWER_TIMEOUT then
			finishOpening(false)
		else
			schedule(TICK_INTERVAL)
			return
		end
	end

	-- Ends the chain like combat does; leaving an instance fires PLAYER_ENTERING_WORLD.
	if pausedByInstance() then return end

	local bag, slot, itemID = findNextItem()
	if not (bag and slot and itemID) then return end

	-- Re-read it: the block above can sit through LOOT_SETTLE, so a vendor or trade window may
	-- have opened since this tick started, and a hold that was up then may be gone.
	hold = holdReason()
	if hold then
		CanOpenerGlobal.DebugLog("AutoOpen - holding: " .. hold)
		schedule(HOLD_RETRY)
		return
	end
	if opening then
		-- An open that was held a moment ago is still unsettled; don't start a second one.
		schedule(TICK_INTERVAL)
		return
	end

	-- Below the floor, stop; BAG_UPDATE_DELAYED restarts once slots free up.
	if freeBagSlots() < minFreeSlots() then
		if not spaceNoticeShown then
			spaceNoticeShown = true
			CanOpenerGlobal.CanOut(": Auto-open paused. Keep at least " .. minFreeSlots() ..
				" bag slots free and it will pick up again.")
		end
		return
	end
	spaceNoticeShown = false

	if not autoLootTipShown and C_CVar and not C_CVar.GetCVarBool("autoLootDefault") then
		autoLootTipShown = true
		CanOpenerGlobal.CanOut(": Tip: turn on Auto Loot (Options > Controls) so containers open back to back." ..
			" With it off, each one waits for you to close its loot window.")
	end

	CanOpenerGlobal.DebugLog("AutoOpen - opening " .. itemID .. " at " .. bag .. ":" .. slot)
	opening = { itemID = itemID, count = C_Item.GetItemCount(itemID) or 0, at = GetTime() }
	C_Container.UseContainerItem(bag, slot)
	schedule(TICK_INTERVAL)
end

-- Called after settings, ignore-list and other forced refreshes (see ForceButtonRefresh).
CanOpenerGlobal.ScheduleAutoOpen = function()
	if isEnabled() then
		schedule(SCAN_DELAY)
	end
end

-- /co auto status: everything that decides whether the next container opens, in chat.
-- Waits and skips are otherwise silent (DebugLog only reaches DevTool/DLAPI).
CanOpenerGlobal.AutoOpenStatus = function()
	local out = CanOpenerGlobal.CanOut
	out(": Auto-open is " .. CanOpenerGlobal.PosOrNegColor(isEnabled(), "On", "Off") ..
		(isEnabled() and "" or " (turn it on with /co auto)"))

	if InCombatLockdown() then
		out("  Waiting: in combat")
	end
	local hold = holdReason()
	if hold then
		out("  Waiting: " .. hold)
	end
	local inInstance = pausedByInstance()
	if inInstance then
		out("  Paused: in an instance (Pause in Instances is on)")
	end
	local free, needed = freeBagSlots(), minFreeSlots()
	if free < needed then
		out("  Paused: " .. free .. " free bag slots, needs " .. needed)
	end
	if opening then
		out("  Waiting for " .. itemName(opening.itemID) .. " to open")
	end
	if not (InCombatLockdown() or hold or opening or inInstance or free < needed) then
		out("  Nothing is holding it")
	end

	local seen, any = {}, false
	for bag = CanOpenerGlobal.BagIndicies.Backpack, CanOpenerGlobal.BagIndicies.ReagentBag do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local itemID = info and info.itemID
			if itemID and CanOpenerGlobal.openables[itemID] and not seen[itemID] then
				seen[itemID] = true
				any = true
				local reason = skipReason(bag, slot, info)
				out("  " .. itemName(itemID) .. " (" .. itemID .. "): " ..
					(reason or CanOpenerGlobal.ColorizeText("ready to open", "SPRINGGREEN")))
			end
		end
	end
	if not any then
		out("  No items from Can Opener's lists in your bags")
	end

	-- A status check is a good moment to retry anything that is now ready.
	CanOpenerGlobal.ScheduleAutoOpen()
end

------------------------------------------------
-- Events
------------------------------------------------
local function rescanAfterUnlock()
	if not sawLockedBox or not isEnabled() then return end
	C_Timer.After(UNLOCK_RESCAN_DELAY, function() schedule(0) end)
end

local events = {}

events.BAG_UPDATE_DELAYED = function()
	CanOpenerGlobal.ScheduleAutoOpen()
end

events.PLAYER_REGEN_ENABLED = function()
	CanOpenerGlobal.ScheduleAutoOpen()
end

-- An item's tooltip is empty until its data arrives (see skipReason).
-- Fires for every item the client loads, so only openables trigger a scan.
events.ITEM_DATA_LOAD_RESULT = function(itemID, success)
	if success and itemID and CanOpenerGlobal.openables[itemID] then
		CanOpenerGlobal.ScheduleAutoOpen()
	end
end

events.PLAYER_ENTERING_WORLD = function(isInitialLogin, isReloadingUi)
	-- A loading screen closes every window, so nothing tracked before it is still open.
	wipe(openInteractions)
	lootOpen = false
	opening = nil
	if isEnabled() then
		schedule((isInitialLogin or isReloadingUi) and LOGIN_DELAY or ZONE_DELAY)
	end
end

events.PLAYER_INTERACTION_MANAGER_FRAME_SHOW = function(interactionType)
	if interactionType and BLOCKING_INTERACTIONS[interactionType] then
		openInteractions[interactionType] = true
	end
end

events.PLAYER_INTERACTION_MANAGER_FRAME_HIDE = function(interactionType)
	if interactionType then
		openInteractions[interactionType] = nil
	end
	CanOpenerGlobal.ScheduleAutoOpen()
	-- Another player may have picked a lock through the trade window.
	rescanAfterUnlock()
end

-- True unless the loot window plainly comes from something other than an item (a corpse
-- or chest looted while an open was in flight). Unreadable sources count as the item.
local function lootIsFromItem()
	if not GetLootSourceInfo or GetNumLootItems() == 0 then return true end
	local guid = GetLootSourceInfo(1)
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return true end
	return guid:find("^Item%-") ~= nil
end

local function lootAnswered()
	if opening and not opening.answered and lootIsFromItem() then
		opening.answered = true
	end
end

events.LOOT_READY = lootAnswered

events.LOOT_OPENED = function()
	lootOpen = true
	lootAnswered()
end

events.LOOT_CLOSED = function()
	lootOpen = false
	if opening and opening.answered then
		opening.closedAt = GetTime()
	end
	if isEnabled() then
		schedule(TICK_INTERVAL)
	end
end

-- Pick Lock, Skeleton Pinkie, Blacksmithing keys: any of our own casts may have unlocked a
-- box. The payload is never read, so a secret spell ID can't cause an error.
events.UNIT_SPELLCAST_SUCCEEDED = function()
	if InCombatLockdown() then return end
	rescanAfterUnlock()
end

-- A level-up can lift a level requirement, so set-aside items get another try.
events.PLAYER_LEVEL_UP = function()
	wipe(setAside)
	wipe(refusalCounts)
	CanOpenerGlobal.ScheduleAutoOpen()
end

-- If the game ever blocks the call for an item, stop trying that item for the session
-- instead of raising the same error on every bag update.
local function actionBlocked(blockedAddon)
	if blockedAddon == addonName and opening then
		local itemID = opening.itemID
		opening = nil
		putAside(itemID, "needs to be opened with a click")
	end
end
events.ADDON_ACTION_BLOCKED = actionBlocked
events.ADDON_ACTION_FORBIDDEN = actionBlocked

local eventFrame = CreateFrame("Frame")
for event in pairs(events) do
	if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then
		if event == "UNIT_SPELLCAST_SUCCEEDED" then
			eventFrame:RegisterUnitEvent(event, "player")
		else
			eventFrame:RegisterEvent(event)
		end
	end
end
eventFrame:SetScript("OnEvent", function(_, event, ...)
	events[event](...)
end)
