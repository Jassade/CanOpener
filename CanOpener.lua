local _, CanOpenerGlobal = ...;
local buttons = {};

------------------------------------------------
-- Slash Commands
------------------------------------------------
-- Display options live only in the settings panel, so there are no switches for them here.
local OPTIONS_COMMANDS = { [""] = true, options = true, settings = true, config = true, gui = true };

local function toggleAutoOpen()
	CanOpenerSavedVars.autoOpen = not CanOpenerSavedVars.autoOpen;
	CanOpenerGlobal.CanOut(": Auto-open is now " ..
		CanOpenerGlobal.PosOrNegColor(CanOpenerSavedVars.autoOpen, "On", "Off"));
	CanOpenerGlobal.ForceButtonRefresh();
end

-- Takes an item ID or an item link.
local function ignoreItem(text)
	local itemID = tonumber(text:match("^%d+$") or text:match("item:(%d+)"));
	if not itemID then
		CanOpenerGlobal.CanOut(": Use |cffffa500/co ignore|r with an item ID or an item link.");
		return;
	end
	local name = C_Item.GetItemNameByID(itemID);
	local label = name and (name .. " (" .. itemID .. ")") or ("item ID " .. itemID);
	-- The Items page is the only place to un-ignore, and it lists only supported items.
	if not CanOpenerGlobal.openables[itemID] then
		CanOpenerGlobal.CanOut(": Can Opener doesn't open " .. label .. ", so there is nothing to ignore.");
	elseif CanOpenerGlobal.IsIgnored(itemID) then
		CanOpenerGlobal.CanOut(": Already ignoring " .. label .. ". Undo it on the Items page (/co items).");
	else
		CanOpenerGlobal.SetIgnored(itemID, true);
		CanOpenerGlobal.CanOut(": Ignoring " .. label .. ". Undo it on the Items page (/co items).");
	end
end

local function printHelp()
	local function line(command, description)
		CanOpenerGlobal.CanOut("  |cffffa500/co" .. command .. "|r - " .. description);
	end
	CanOpenerGlobal.CanOut("Commands (|cffffa500/canopener|r works too):");
	line("", "Open the settings panel (also: options, settings, config, gui)");
	line(" items", "Open the Items page, to ignore items or set auto-open per item");
	line(" auto", "Toggle automatically opening containers (" ..
		CanOpenerGlobal.PosOrNegColor(CanOpenerSavedVars.autoOpen, "On", "Off") .. ")");
	line(" auto status", "Show what auto-open is waiting on and why each item is skipped");
	line(" ignore <item ID or link>", "Ignore an item");
	line(" reset", "Reset all settings!");
	line(" debug", "Toggle debug logging");
	line(" help", "Show this list");
end

local function slashHandler(msg)
	CanOpenerGlobal.DebugLog("slashHandler - Start");
	local command, rest = strtrim(msg):match("^(%S*)%s*(.-)$")
	command = command:lower()
	CanOpenerGlobal.DebugLog("slashHandler - Command " .. command);

	if OPTIONS_COMMANDS[command] then
		CanOpenerGlobal.OpenSettings();
	elseif command == "items" then
		CanOpenerGlobal.OpenItemsPage();
	elseif command == "auto" and rest:lower() == "status" then
		CanOpenerGlobal.AutoOpenStatus();
	elseif command == "auto" then
		toggleAutoOpen();
	elseif command == "ignore" then
		ignoreItem(rest);
	elseif command == "reset" then
		CanOpenerGlobal.CanOut(": Resetting settings and position.");
		CanOpenerGlobal.ResetSavedVariables();
	elseif command == "debug" then
		CanOpenerGlobal.CanOut(": Turning Debug Mode " .. (CanOpenerGlobal.DebugMode and "off" or "on") .. ".");
		CanOpenerGlobal.DebugMode = not CanOpenerGlobal.DebugMode;
	else
		printHelp();
	end
	CanOpenerGlobal.DebugLog("slashHandler - End");
end

SlashCmdList.CanOpener = function(msg) slashHandler(msg) end;
SLASH_CanOpener1 = "/CanOpener";
SLASH_CanOpener2 = "/CO";

------------------------------------------------
-- Main Frame
------------------------------------------------
local frame = CreateFrame("Frame", "CanOpener_Frame", UIParent);
frame.ButtonCount = 0;
CanOpenerGlobal.Frame = frame;

frame:Hide();
frame:SetWidth(120);
frame:SetHeight(38);
frame:SetClampedToScreen(true);
frame:SetFrameStrata("BACKGROUND");
frame:SetMovable(true);
frame:RegisterEvent("ADDON_LOADED");
frame:RegisterEvent("BAG_UPDATE");
frame:RegisterEvent("BAG_UPDATE_DELAYED");
frame:RegisterEvent("PLAYER_ENTERING_WORLD");
frame:RegisterEvent("PLAYER_LEAVING_WORLD");
frame:RegisterEvent("PLAYER_REGEN_DISABLED");
frame:RegisterEvent("PLAYER_REGEN_ENABLED");

frame:SetScript("OnEvent", function(self, event, ...)
	CanOpenerGlobal.DebugLog("OnEvent - Start");
	local eventAction = CanOpenerGlobal.Events[event];

	if (eventAction) then
		CanOpenerGlobal.DebugLog("OnEvent - Matched Event " .. event, ...);
		eventAction(...);
	end
	CanOpenerGlobal.DebugLog("OnEvent - End");
end);

frame:SetScript("OnShow", function(self, event, ...)
	CanOpenerGlobal.DebugLog("OnShow - Start");
	--Restore position
	self:ClearAllPoints();
	self:SetPoint(CanOpenerSavedVars.position[1], UIParent, CanOpenerSavedVars.position[2],
		CanOpenerSavedVars.position[3], CanOpenerSavedVars.position[4]);
	CanOpenerGlobal.DebugLog("OnShow - End");
end);

local function buttonOnLeave(btn)
	GameTooltip:Hide();
end

local function buttonOnEnter(btn)
	GameTooltip:SetOwner(btn, "ANCHOR_TOP");
	GameTooltip:SetItemByID(btn.itemID);
end

local function createButton(cacheDetails, id)
	CanOpenerGlobal.DebugLog("createButton - Start");
	CanOpenerGlobal.DebugLog("createButton - id " .. id);
	local btn = CreateFrame("Button", "CanOpener_" .. id, frame, "SecureActionButtonTemplate");
	cacheDetails.button = btn;
	btn.itemID = id;

	btn:Hide();
	btn:SetWidth(38);
	btn:SetHeight(38);
	btn:SetClampedToScreen(true);
	--Right click to drag
	btn:EnableMouse(true);
	btn:RegisterForDrag("RightButton");
	btn:SetMovable(true);
	btn:SetScript("OnDragStart", function(self) self:GetParent():StartMoving(); end);
	btn:SetScript("OnDragStop", function(self)
		self:GetParent():StopMovingOrSizing();
		self:GetParent():SetUserPlaced(false);
		local point, relativeTo, relativePoint, xOfs, yOfs = self:GetParent():GetPoint();
		CanOpenerSavedVars.position = { point, relativePoint, xOfs, yOfs };
	end);
	--Setup macro
	btn:SetAttribute("type", "macro");
	btn:SetAttribute("macrotext", format("/use item:%d", id));

	btn.countString = btn:CreateFontString(btn:GetName() .. "Count", "OVERLAY", "NumberFontNormal");
	btn.countString:SetPoint("BOTTOMRIGHT", btn, -0, 2);
	btn.countString:SetJustifyH("RIGHT");
	btn.icon = btn:CreateTexture(nil, "BACKGROUND");
	btn.icon:SetTexture(C_Item.GetItemIconByID(id));
	btn.texture = btn.icon;
	btn.texture:SetAllPoints();
	btn:RegisterForClicks("LeftButtonUp", "LeftButtonDown");

	--Tooltip
	btn:SetScript("OnEnter", buttonOnEnter);
	btn:SetScript("OnLeave", buttonOnLeave);

	-- Hook a shift-right click to add the item to the per–character ignore list.
	btn:HookScript("OnMouseUp", function(self, button)
		if button == "RightButton" and IsShiftKeyDown() then
			local itemID = self.itemID
			local itemName = C_Item.GetItemNameByID(itemID);
			-- If not already ignored, add it; otherwise notify the user.
			if not CanOpenerGlobal.IsIgnored(itemID) then
				CanOpenerGlobal.SetIgnored(itemID, true)
				CanOpenerGlobal.CanOut(itemName .. " added to your ignore list.")
			else
				CanOpenerGlobal.CanOut(itemName .. " is already in your ignore list.")
			end
			-- Prevent any further processing of the click.
			return
		end
	end)

	CanOpenerGlobal.DebugLog("createButton - End");
end

local RefreshButtons = function()
	CanOpenerGlobal.DebugLog("RefreshButtons - Start");
	-- Don't do anything if we are in combat. Daddy Blizz says so.
	if (CanOpenerGlobal.LockDown) then
		CanOpenerGlobal.DebugLog("RefreshButtons - LOCK DOWN");
		return;
	end

	-- Hide all existing buttons
	for _, tbl in ipairs(buttons) do
		tbl.button:Hide();
	end
	wipe(buttons);

	-- Scan bags for openable items
	local visibleItems = {};
	local seen = {};
	for bagID = CanOpenerGlobal.BagIndicies.Backpack, CanOpenerGlobal.BagIndicies.ReagentBag, 1 do
		for slot = 1, C_Container.GetContainerNumSlots(bagID) do
			local itemID = C_Container.GetContainerItemID(bagID, slot);
			local cacheDetails = CanOpenerGlobal.openables[itemID];
			if itemID and cacheDetails and not CanOpenerGlobal.IsIgnored(itemID) and not seen[itemID] then
				local count = C_Item.GetItemCount(itemID);
				if count > 0 and CanOpenerGlobal.CriteriaContext:evaluateAll(itemID, cacheDetails, count) then
					table.insert(visibleItems, itemID);
					seen[itemID] = true;
				end
			end
		end
	end

	-- Sort by item ID for stable ordering
	table.sort(visibleItems);

	-- Create/show buttons
	local buttonIndex = 0;
	for _, itemID in ipairs(visibleItems) do
		local cacheDetails = CanOpenerGlobal.openables[itemID];

		if not cacheDetails.button then
			createButton(cacheDetails, itemID);
		end

		local button = cacheDetails.button;
		button:ClearAllPoints();
		SetButton(button, buttonIndex, itemID);
		button:Show();

		table.insert(buttons, { button = button, itemID = itemID });

		if (CanOpenerSavedVars.showOnlyOneButton) then
			break;
		end

		buttonIndex = buttonIndex + 1;
	end
	CanOpenerGlobal.DebugLog("RefreshButtons - End");
end
CanOpenerGlobal.RefreshButtons = RefreshButtons;

function SetButton(button, buttonIndex, itemID)
	button:SetPoint("LEFT", frame, "LEFT", buttonIndex * 38, 0);
	local count = C_Item.GetItemCount(itemID) or 0;
	button.countString:SetText(tostring(count));
	button.texture:SetDesaturated(false);
end
