local _, CanOpenerGlobal = ...

------------------------------------------------
-- Items Settings Page
------------------------------------------------
-- One row per supported item, with its Ignore checkbox and Auto-Open choice. Modeled on
-- LiteMount's Mounts panel.
--
-- There are over 3,600 items on retail, so the list is a ScrollBox (only the rows on screen
-- have frames) and the client is asked for an item's name only when its row is shown. Name
-- search can therefore only match names the client already has; the status line says how many
-- items that leaves out. Item IDs, icons and the filters work without loading anything.
--
-- Thresholds are shown but deliberately not editable: they are how many of an item it takes
-- to open it, so a different number would only make the open fail.

local ROW_HEIGHT = 44
local ICON_SIZE = 34
local CHOICE_WIDTH = 140
local CHOICE_RIGHT = -10      -- right edge of the Auto-Open column, from the row's right edge
local IGNORE_CENTER = -185    -- center of the Ignore column, from the row's right edge
local QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local FLAGS = {
	{ key = "lockbox", text = "Lockboxes", label = "Lockbox" },
	{ key = "noAutoOpen", text = "Not auto-opened by default", label = "Not auto-opened by default" },
}
-- Rousing elements are Dragonflight crafting reagents, so this filter is retail-only
if CanOpenerGlobal.IsRetail then
	table.insert(FLAGS, 2, { key = "isRousing", text = "Rousing", label = "Rousing" })
end

---@class CanOpenerItemEntry
---@field itemID number
---@field details table the item's entry in CanOpenerGlobal.openables
---@field name string? set once the client has loaded it

---@type CanOpenerItemEntry[]
local entries = {}
local rows = {}        -- every row frame ever created; the ScrollBox reuses them
local bagCounts = {}   -- [itemID] = how many are in the bags
local searchText = ""

-- In each group, nothing checked means no restriction.
local filters = { inBags = false, ignored = false, expansions = {}, flags = {} }

local panel = CreateFrame("Frame", "CanOpener_ItemsFrame", UIParent)
panel:Hide()
CanOpenerGlobal.ItemsPanel = panel

------------------------------------------------
-- Data
------------------------------------------------
local function buildEntries()
	local order = {}
	for index, expansion in ipairs(CanOpenerGlobal.openableExpansions) do
		order[expansion] = index
	end
	for itemID, details in pairs(CanOpenerGlobal.openables) do
		table.insert(entries, { itemID = itemID, details = details })
	end
	-- Items from an event module have no expansion; they go last.
	table.sort(entries, function(a, b)
		local orderA = order[a.details.expansion] or math.huge
		local orderB = order[b.details.expansion] or math.huge
		if orderA ~= orderB then return orderA < orderB end
		return a.itemID < b.itemID
	end)
end

local function scanBags()
	wipe(bagCounts)
	for bag = CanOpenerGlobal.BagIndicies.Backpack, CanOpenerGlobal.BagIndicies.ReagentBag do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				bagCounts[info.itemID] = (bagCounts[info.itemID] or 0) + (info.stackCount or 1)
			end
		end
	end
end

-- The item's name if the client already has it. Never asks the client to load it.
local function knownName(entry)
	if not entry.name and C_Item.IsItemDataCachedByID(entry.itemID) then
		entry.name = C_Item.GetItemNameByID(entry.itemID)
	end
	return entry.name
end

local function passesFilters(entry)
	local details = entry.details
	if filters.inBags and not bagCounts[entry.itemID] then return false end
	if filters.ignored and not CanOpenerGlobal.IsIgnored(entry.itemID) then return false end
	if next(filters.expansions) and not filters.expansions[details.expansion] then return false end
	if next(filters.flags) then
		for key in pairs(filters.flags) do
			if details[key] then return true end
		end
		return false
	end
	return true
end

-- Returns true or false, or nil when the item's name isn't loaded so there is nothing to compare.
local function matchesSearch(entry)
	if searchText == "" then return true end
	if tostring(entry.itemID):find(searchText, 1, true) == 1 then return true end
	local name = knownName(entry)
	if not name then return nil end
	return name:lower():find(searchText, 1, true) ~= nil
end

------------------------------------------------
-- Rows
------------------------------------------------
local function describe(entry)
	local details = entry.details
	local parts = { details.expansion or "Event", "ID " .. entry.itemID }
	for _, flag in ipairs(FLAGS) do
		if details[flag.key] then
			table.insert(parts, flag.label)
		end
	end
	if details.threshold then
		table.insert(parts, "Needs " .. details.threshold .. " to open")
	end
	return table.concat(parts, "  -  ")
end

local function updateName(row)
	local entry = row.entry
	row.name:SetText(knownName(entry) or ("Item " .. entry.itemID))
end

-- Everything that can change while the row stays on the same item.
local function updateRow(row)
	local itemID = row.entry.itemID
	local ignored = CanOpenerGlobal.IsIgnored(itemID)
	local count = bagCounts[itemID]
	updateName(row)
	row.name:SetFontObject(ignored and "GameFontDisable" or "GameFontNormal")
	row.icon.texture:SetDesaturated(ignored)
	row.icon.count:SetText(count and tostring(count) or "")
	row.ignore:SetChecked(ignored)
	-- An ignored item is never opened, so its Auto-Open choice has no effect until it is un-ignored.
	row.choice:SetEnabled(not ignored)
	if not row.choice:IsMenuOpen() then
		row.choice:GenerateMenu()
	end
end

local function generateChoiceMenu(row, rootDescription)
	local entry = row.entry
	if not entry then return end
	local function isSelected(choice)
		return (CanOpenerGlobal.GetAutoOpenChoice(entry.itemID) or "default") == choice
	end
	local function setSelected(choice)
		CanOpenerGlobal.SetAutoOpenChoice(entry.itemID, choice ~= "default" and choice or nil)
	end
	local default = CanOpenerGlobal.DefaultAutoOpenBlock(entry.details) and "Never" or "Always"
	rootDescription:CreateRadio("Default (" .. default .. ")", isSelected, setSelected, "default")
	rootDescription:CreateRadio("Always", isSelected, setSelected, "always")
	rootDescription:CreateRadio("Never", isSelected, setSelected, "never")
end

local function createRowContents(row)
	row.icon = CreateFrame("Frame", nil, row)
	row.icon:SetSize(ICON_SIZE, ICON_SIZE)
	row.icon:SetPoint("LEFT", 4, 0)
	row.icon:EnableMouse(true)
	row.icon:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(row.entry.itemID)
		GameTooltip:Show()
	end)
	row.icon:SetScript("OnLeave", GameTooltip_Hide)

	row.icon.texture = row.icon:CreateTexture(nil, "ARTWORK")
	row.icon.texture:SetAllPoints()

	row.icon.count = row.icon:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	row.icon.count:SetPoint("BOTTOMRIGHT", -1, 2)

	row.choice = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
	row.choice:SetWidth(CHOICE_WIDTH)
	row.choice:SetPoint("RIGHT", CHOICE_RIGHT, 0)
	row.choice:SetupMenu(function(_, rootDescription)
		generateChoiceMenu(row, rootDescription)
	end)

	row.ignore = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	row.ignore:SetSize(26, 26)
	row.ignore:SetPoint("CENTER", row, "RIGHT", IGNORE_CENTER, 0)
	row.ignore:SetScript("OnClick", function(self)
		-- The row stays put even if it no longer matches an "Ignored" filter, so a misclick
		-- can be undone. It goes the next time the list is filtered.
		CanOpenerGlobal.SetIgnored(row.entry.itemID, self:GetChecked())
	end)

	row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	row.name:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", 8, 1)
	row.name:SetPoint("RIGHT", row, "RIGHT", IGNORE_CENTER - 24, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)

	row.info = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.info:SetPoint("TOPLEFT", row.icon, "RIGHT", 8, -3)
	row.info:SetPoint("RIGHT", row, "RIGHT", IGNORE_CENTER - 24, 0)
	row.info:SetJustifyH("LEFT")
	row.info:SetWordWrap(false)

	local line = row:CreateTexture(nil, "BACKGROUND")
	line:SetColorTexture(1, 1, 1, 0.08)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT")
	line:SetPoint("BOTTOMRIGHT")
end

-- Called by the ScrollBox each time a row frame is put on an item.
local function initRow(row, entry)
	if not row.icon then
		createRowContents(row)
		table.insert(rows, row)
	end
	if row.choice:IsMenuOpen() then
		row.choice:CloseMenu() -- it belongs to the item this row showed before
	end
	row.entry = entry
	row.icon.texture:SetTexture(C_Item.GetItemIconByID(entry.itemID) or QUESTION_MARK_ICON)
	row.info:SetText(describe(entry))
	updateRow(row)
	if not entry.name then
		C_Item.RequestLoadItemDataByID(entry.itemID) -- answered by ITEM_DATA_LOAD_RESULT
	end
end

local function updateVisibleRows()
	for _, row in ipairs(rows) do
		if row:IsVisible() then
			updateRow(row)
		end
	end
end

------------------------------------------------
-- List
------------------------------------------------
local function refreshList(retainScrollPosition)
	local shown, unnamed = {}, 0
	for _, entry in ipairs(entries) do
		if passesFilters(entry) then
			local match = matchesSearch(entry)
			if match then
				table.insert(shown, entry)
			elseif match == nil then
				unnamed = unnamed + 1
			end
		end
	end
	panel.scrollBox:SetDataProvider(CreateDataProvider(shown), retainScrollPosition)

	local status = "Showing " .. #shown .. " of " .. #entries .. " items."
	-- A number is an ID search, so unloaded names don't matter to it.
	if unnamed > 0 and not tonumber(searchText) then
		status = status .. " " .. unnamed ..
			" more can't be searched by name until they have been scrolled into view; search by item ID instead."
	end
	panel.status:SetText(status)
end

local function isFiltered()
	return filters.inBags or filters.ignored or next(filters.expansions) ~= nil or next(filters.flags) ~= nil
end

local function clearFilters()
	filters.inBags = false
	filters.ignored = false
	wipe(filters.expansions)
	wipe(filters.flags)
	refreshList()
end

local function generateFilterMenu(_, rootDescription)
	local function addCheckbox(parent, text, group, key)
		parent:CreateCheckbox(text,
			function() return group[key] or false end,
			function()
				-- nil, not false: an empty group means no restriction (see passesFilters)
				group[key] = not group[key] or nil
				refreshList()
			end)
	end

	addCheckbox(rootDescription, "In my bags", filters, "inBags")
	addCheckbox(rootDescription, "Ignored", filters, "ignored")

	local expansionMenu = rootDescription:CreateButton("Expansion")
	for _, expansion in ipairs(CanOpenerGlobal.openableExpansions) do
		addCheckbox(expansionMenu, expansion, filters.expansions, expansion)
	end

	local flagMenu = rootDescription:CreateButton("Type")
	for _, flag in ipairs(FLAGS) do
		addCheckbox(flagMenu, flag.text, filters.flags, flag.key)
	end
end

------------------------------------------------
-- Layout
------------------------------------------------
local function createColumnHeader(text, centerX, tooltip)
	local header = CreateFrame("Frame", nil, panel)
	header:SetSize(90, 20)
	header:SetPoint("BOTTOM", panel.scrollBox, "TOPRIGHT", centerX, 4)
	header:EnableMouse(true)
	header:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(text)
		GameTooltip:AddLine(tooltip, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	header:SetScript("OnLeave", GameTooltip_Hide)

	local label = header:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	label:SetPoint("CENTER")
	label:SetText(text)
end

local function createContents()
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	title:SetPoint("TOPLEFT", 10, -16)
	title:SetText("Items")

	local search = CreateFrame("EditBox", nil, panel, "SearchBoxTemplate")
	search:SetSize(200, 22)
	search:SetPoint("TOPLEFT", 18, -46)
	search:SetAutoFocus(false)
	search.Instructions:SetText("Name or item ID")
	search:HookScript("OnTextChanged", function(self)
		local text = strtrim(self:GetText()):lower()
		if text ~= searchText then
			searchText = text
			refreshList()
		end
	end)

	local filter = CreateFrame("DropdownButton", nil, panel, "WowStyle1FilterDropdownTemplate")
	filter:SetPoint("LEFT", search, "RIGHT", 14, 0)
	filter:SetIsDefaultCallback(function() return not isFiltered() end)
	filter:SetDefaultCallback(clearFilters)
	filter:SetupMenu(generateFilterMenu)

	panel.scrollBox = CreateFrame("Frame", nil, panel, "WowScrollBoxList")
	panel.scrollBox:SetPoint("TOPLEFT", 10, -96)
	panel.scrollBox:SetPoint("BOTTOMRIGHT", -30, 44)

	local scrollBar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
	scrollBar:SetPoint("TOPLEFT", panel.scrollBox, "TOPRIGHT", 8, 0)
	scrollBar:SetPoint("BOTTOMLEFT", panel.scrollBox, "BOTTOMRIGHT", 8, 0)

	createColumnHeader("Ignore", IGNORE_CENTER,
		"Ignored items get no button and are never opened automatically.")
	createColumnHeader("Auto-Open", CHOICE_RIGHT - CHOICE_WIDTH / 2,
		"Default follows Can Opener's lists: containers that are worth more unopened, or whose loot depends on your specialization, are left alone, lockboxes follow Open Unlocked Lockboxes, and everything else is opened.\n\n" ..
		"Always and Never override that for one item. Always still waits for combat to end, for enough of an item to open it, " ..
		"and for every other safety check. It can't open items the game only opens with a click; those keep their buttons.\n\n" ..
		"Has no effect while Auto-Open Containers is off.")

	panel.status = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	panel.status:SetPoint("TOPLEFT", panel.scrollBox, "BOTTOMLEFT", 4, -8)
	panel.status:SetPoint("RIGHT", -10, 0)
	panel.status:SetJustifyH("LEFT")

	local view = CreateScrollBoxListLinearView()
	view:SetElementExtent(ROW_HEIGHT)
	view:SetElementInitializer("Frame", initRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(panel.scrollBox, scrollBar, view)
end

------------------------------------------------
-- Updates
------------------------------------------------
-- Called after any forced refresh (see ForceButtonRefresh), which includes /co ignore,
-- shift-right-clicking a button and /co reset.
CanOpenerGlobal.UpdateItemsPanel = function()
	if panel:IsVisible() then
		updateVisibleRows()
	end
end

-- Nothing is built until the page is first opened.
panel:SetScript("OnShow", function(self)
	if not self.scrollBox then
		buildEntries()
		createContents()
	end
	self:RegisterEvent("BAG_UPDATE_DELAYED")
	self:RegisterEvent("ITEM_DATA_LOAD_RESULT")
	scanBags()
	refreshList(true)
end)

panel:SetScript("OnHide", function(self)
	self:UnregisterAllEvents()
end)

panel:SetScript("OnEvent", function(_, event, itemID)
	if event == "ITEM_DATA_LOAD_RESULT" then
		for _, row in ipairs(rows) do
			if row:IsVisible() and row.entry.itemID == itemID then
				updateName(row)
			end
		end
		return
	end
	scanBags()
	if filters.inBags then
		refreshList(true)
	else
		updateVisibleRows()
	end
end)
