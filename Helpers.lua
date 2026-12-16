local _, CanOpenerGlobal = ...
local shouldUpdateBags = false;
local addonName = "Can Opener";

------------------------------------------------
-- Global Settings
------------------------------------------------
CanOpenerGlobal.DebugMode = false;

------------------------------------------------
-- Game Flavor
------------------------------------------------
-- WoW: Forever reports WOW_PROJECT_ID == WOW_PROJECT_MAINLINE just like retail, so the
-- interface number (select(4, GetBuildInfo())) is the only reliable way to tell them apart:
-- retail is 120000+, Forever is 16000-19999 (1.60.x).
local interfaceVersion = select(4, GetBuildInfo());
CanOpenerGlobal.InterfaceVersion = interfaceVersion;
CanOpenerGlobal.IsForever = interfaceVersion >= 16000 and interfaceVersion < 20000;
CanOpenerGlobal.IsRetail = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and interfaceVersion >= 120000;

------------------------------------------------
-- Debug Methods
------------------------------------------------
local canOut;
local canOutTable;

canOut = function(msg, premsg)
	premsg = premsg or "[Can Opener]";
	if type(msg) == "table" then
		canOutTable(msg, nil, premsg);
	else
		print("|cC0FFEE69" .. premsg .. "|r " .. msg);
	end
end
CanOpenerGlobal.CanOut = canOut;

canOutTable = function(table, indent, premsg)
	indent = indent or 0
	for key, value in pairs(table) do
		-- Format the indentation
		local formatting = string.rep("  ", indent) .. tostring(key) .. ": "

		-- If the value is a table, recursively call canOutTable
		if type(value) == "table" then
			canOut(formatting, premsg)
			canOutTable(value, indent + 1, premsg)
		else
			-- Otherwise, just print the value
			canOut(formatting .. tostring(value), premsg)
		end
	end
end

local function debugLog(...)
	if CanOpenerGlobal and CanOpenerGlobal.DebugMode and DLAPI and DLAPI.DebugLog then DLAPI.DebugLog(addonName, ...) end
end
CanOpenerGlobal.DebugLog = debugLog;

local colors = {
	LIGHTBLUE = 'ff00ccff',
	LIGHTRED = 'ffff6060',
	SPRINGGREEN = 'ff00FF7F',
	GREENYELLOW = 'ffADFF2F',
	BLUE = 'ff0000ff',
	PURPLE = 'ffDA70D6',
	GREEN = 'ff00ff00',
	RED = 'ffff0000',
	GOLD = 'ffffcc00',
	GOLD2 = 'ffFFC125',
	GREY = 'ff888888',
	WHITE = 'ffffffff',
	SUBWHITE = 'ffbbbbbb',
	MAGENTA = 'ffff00ff',
	YELLOW = 'ffffff00',
	ORANGEY = 'ffFF4500',
	CHOCOLATE = 'ffCD661D',
	CYAN = 'ff00ffff',
	IVORY = 'ff8B8B83',
	LIGHTYELLOW = 'ffFFFFE0',
	SEXGREEN = 'ff71C671',
	SEXTEAL = 'ff388E8E',
	SEXPINK = 'ffC67171',
	SEXBLUE = 'ff00E5EE',
	SEXHOTPINK = 'ffFF6EB4',
	CANOPENERBUMBER = 'c0ffee69'
};
CanOpenerGlobal.Colors = colors;

local function colorizeText(text, color)
	return "|c" .. colors[color] .. text .. "|r";
end
CanOpenerGlobal.ColorizeText = colorizeText;

local function posOrNegColor(test, positiveText, negativeText)
    local color = test and "SPRINGGREEN" or "LIGHTRED"
    local text = test and positiveText or negativeText
    return colorizeText(text, color)
end
CanOpenerGlobal.PosOrNegColor = posOrNegColor;

------------------------------------------------
-- Event Module Registration
------------------------------------------------
CanOpenerGlobal._eventStrategies = {};
CanOpenerGlobal._eventSettings = {};

function CanOpenerGlobal.RegisterStrategy(name, filterFn)
	table.insert(CanOpenerGlobal._eventStrategies, { name = name, filterFn = filterFn })
end

function CanOpenerGlobal.RegisterEventSetting(varName, displayName, tooltip, defaultValue)
	table.insert(CanOpenerGlobal._eventSettings, {
		varName = varName,
		displayName = displayName,
		tooltip = tooltip,
		defaultValue = defaultValue,
	})
end

------------------------------------------------
-- Saved Variable Management
------------------------------------------------
local function initSavedVariables()
	CanOpenerSavedVars = {
		enable = true,
		showRousing = true,
		showLevelRestrictedItems = true,
		showLockboxes = false,
		showOnlyOneButton = false,
		autoOpen = false,
		autoOpenFreeSlots = 4,
		autoOpenPauseInInstances = false,
		autoOpenLockboxes = true,
		autoOpenAnnounce = false,
		position = { "CENTER", "CENTER", 0, 0 },
		-- [itemID] = { ignore = true, autoOpen = "always" | "never" }, only for items the player changed
		itemSettings = { },
	};
end
local function UpdateSavedVars()
	if CanOpenerSavedVars.itemSettings == nil then
		CanOpenerSavedVars.itemSettings = {};
	end
	-- Up to 1.3.0 the ignore list was excludedItems = { [itemID] = true }. Move it into
	-- itemSettings. Checked on every load, so going back to 1.3.0 and up again merges too.
	if CanOpenerSavedVars.excludedItems ~= nil then
		for itemID, ignored in pairs(CanOpenerSavedVars.excludedItems) do
			if ignored then
				local settings = CanOpenerSavedVars.itemSettings[itemID] or {};
				settings.ignore = true;
				CanOpenerSavedVars.itemSettings[itemID] = settings;
			end
		end
		CanOpenerSavedVars.excludedItems = nil;
	end
	if CanOpenerSavedVars.showLockboxes == nil then
		CanOpenerSavedVars.showLockboxes = false;
	end
	if CanOpenerSavedVars.autoOpen == nil then
		CanOpenerSavedVars.autoOpen = false;
	end
	if CanOpenerSavedVars.autoOpenFreeSlots == nil then
		CanOpenerSavedVars.autoOpenFreeSlots = 4;
	end
	if CanOpenerSavedVars.autoOpenPauseInInstances == nil then
		CanOpenerSavedVars.autoOpenPauseInInstances = false;
	end
	if CanOpenerSavedVars.autoOpenLockboxes == nil then
		CanOpenerSavedVars.autoOpenLockboxes = true;
	end
	if CanOpenerSavedVars.autoOpenAnnounce == nil then
		CanOpenerSavedVars.autoOpenAnnounce = false;
	end
	-- Apply defaults for any event-registered settings
	for _, setting in ipairs(CanOpenerGlobal._eventSettings) do
		if CanOpenerSavedVars[setting.varName] == nil then
			CanOpenerSavedVars[setting.varName] = setting.defaultValue
		end
	end
end
local function resetSavedVariables()
	debugLog(CanOpenerGlobal.Frame);
	CanOpenerGlobal.DebugLog("resetSavedVariables - Start");
	initSavedVariables();
	CanOpenerGlobal.DebugLog(CanOpenerSavedVars);
	CanOpenerGlobal.Frame:Hide();
	CanOpenerGlobal.Frame:Show();
	CanOpenerGlobal.ForceButtonRefresh();
	CanOpenerGlobal.DebugLog("resetSavedVariables - End");
end
CanOpenerGlobal.ResetSavedVariables = resetSavedVariables;

------------------------------------------------
-- Per-Item Settings
------------------------------------------------
-- value nil clears the key, and an item with nothing left set is dropped from the table.
local function setItemSetting(itemID, key, value)
	local settings = CanOpenerSavedVars.itemSettings[itemID] or {};
	settings[key] = value;
	CanOpenerSavedVars.itemSettings[itemID] = next(settings) and settings or nil;
end

function CanOpenerGlobal.IsIgnored(itemID)
	local settings = CanOpenerSavedVars.itemSettings[itemID];
	return settings ~= nil and settings.ignore == true;
end

function CanOpenerGlobal.SetIgnored(itemID, ignored)
	setItemSetting(itemID, "ignore", ignored and true or nil);
	CanOpenerGlobal.ForceButtonRefresh();
end

-- "always", "never", or nil for Default (follow the item's list flags).
function CanOpenerGlobal.GetAutoOpenChoice(itemID)
	local settings = CanOpenerSavedVars.itemSettings[itemID];
	return settings and settings.autoOpen;
end

function CanOpenerGlobal.SetAutoOpenChoice(itemID, choice)
	setItemSetting(itemID, "autoOpen", choice);
	CanOpenerGlobal.ScheduleAutoOpen();
end

-- What Default means for an item: nil when auto-open may open it, otherwise why it won't.
function CanOpenerGlobal.DefaultAutoOpenBlock(cacheDetails)
	if cacheDetails.noAutoOpen then
		return "not auto-opened by default (worth more unopened, or the loot depends on your spec)";
	end
	if cacheDetails.lockbox and not CanOpenerSavedVars.autoOpenLockboxes then
		return "a lockbox, and Open Unlocked Lockboxes is off";
	end
	return nil;
end

------------------------------------------------
-- Event actions
------------------------------------------------
local function addon_Loaded(addOnName)
	CanOpenerGlobal.DebugLog("resetSavedVariables - Start");
	if addOnName == "CanOpener" then
		CanOpenerGlobal.DebugLog("0 - Addon Loaded");
		CanOpenerGlobal.Frame:UnregisterEvent("ADDON_LOADED");
		if CanOpenerSavedVars == nil then
			initSavedVariables();
		end
		UpdateSavedVars();
        InitSettingsMenu();
	end
	CanOpenerGlobal.DebugLog("resetSavedVariables - End");
end

local function bag_update(bagID)
	CanOpenerGlobal.DebugLog("bag_update - Start");
	CanOpenerGlobal.DebugLog("bag_update - bagID " .. bagID);
	if (CanOpenerGlobal.BagIndicies.Backpack <= bagID and bagID <= CanOpenerGlobal.BagIndicies.ReagentBag) then
		shouldUpdateBags = true;
	end
	CanOpenerGlobal.DebugLog("bag_update - End");
end

local function bag_update_delayed()
	CanOpenerGlobal.DebugLog("bag_update_delayed - Start");
	if not CanOpenerGlobal.LockDown and shouldUpdateBags then
		shouldUpdateBags = false;
		CanOpenerGlobal.RefreshButtons();
	end
	CanOpenerGlobal.DebugLog("bag_update_delayed - End");
end

local function player_entering_world(isInitialLogin, isReloadingUi)
	CanOpenerGlobal.DebugLog("player_entering_world - Start");
	CanOpenerGlobal.DebugLog(
		"player_entering_world - isInitialLogin " ..
		tostring(isInitialLogin) .. " | isReloadingUi " .. tostring(isReloadingUi));

	CanOpenerGlobal.Frame:Show();
	CanOpenerGlobal.DebugLog("player_entering_world - End");
end

local function player_leaving_world()
	CanOpenerGlobal.DebugLog("player_leaving_world - Start");
	CanOpenerGlobal.DebugLog("player_leaving_world - End");
end

local function player_regen_disabled()
	CanOpenerGlobal.DebugLog("player_regen_disabled - Start");
	CanOpenerGlobal.Frame:Hide();
	CanOpenerGlobal.LockDown = true;
	CanOpenerGlobal.DebugLog("player_regen_disabled - End");
end

local function player_regen_enabled()
	CanOpenerGlobal.DebugLog("player_regen_enabled - Start");
	CanOpenerGlobal.LockDown = false;
	bag_update_delayed();
	CanOpenerGlobal.Frame:Show();
	CanOpenerGlobal.DebugLog("player_regen_enabled - End");
end

CanOpenerGlobal.Events = {
	["ADDON_LOADED"] = addon_Loaded,
	["BAG_UPDATE"] = bag_update,
	["BAG_UPDATE_DELAYED"] = bag_update_delayed,
	["PLAYER_ENTERING_WORLD"] = player_entering_world,
	["PLAYER_LEAVING_WORLD"] = player_leaving_world,
	["PLAYER_REGEN_DISABLED"] = player_regen_disabled,
	["PLAYER_REGEN_ENABLED"] = player_regen_enabled,
};

CanOpenerGlobal.ForceButtonRefresh = function()
	shouldUpdateBags = true;
	bag_update_delayed();
	-- Settings, ignore-list and reset changes can make an item eligible for auto-open (AutoOpen.lua)
	if CanOpenerGlobal.ScheduleAutoOpen then
		CanOpenerGlobal.ScheduleAutoOpen();
	end
	-- Keep the Items settings page in step when something else changed an item (ItemsPanel.lua)
	if CanOpenerGlobal.UpdateItemsPanel then
		CanOpenerGlobal.UpdateItemsPanel();
	end
end
------------------------------------------------
-- Enums
------------------------------------------------
CanOpenerGlobal.BagIndicies = {
	["Backpack"] = 0,
	["Bag_1"] = 1,
	["Bag_2"] = 2,
	["Bag_3"] = 3,
	["Bag_4"] = 4,
	["ReagentBag"] = 5, -- Exists on both retail and Forever
};
