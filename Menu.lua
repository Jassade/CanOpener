local _, CanOpenerGlobal = ...;

-- Category IDs for Settings.OpenToCategory, set by InitSettingsMenu
local settingsCategoryID, itemsCategoryID

local function RegisterSetting(category, varName, varType, displayName, defaultValue)
    return Settings.RegisterProxySetting(
        category,
        "CanOpener_" .. varName,
        varType,
        displayName,
        defaultValue,
        function() return CanOpenerSavedVars[varName] end,
        function(value)
            CanOpenerSavedVars[varName] = value
            CanOpenerGlobal.ForceButtonRefresh()
        end
    )
end

local function RegisterBooleanSetting(category, varName, displayName, tooltip, defaultValue)
    local setting = RegisterSetting(category, varName, Settings.VarType.Boolean, displayName, defaultValue)
    return Settings.CreateCheckbox(category, setting, tooltip)
end

local function RegisterSliderSetting(category, varName, displayName, tooltip, defaultValue, minValue, maxValue)
    local setting = RegisterSetting(category, varName, Settings.VarType.Number, displayName, defaultValue)
    local options = Settings.CreateSliderOptions(minValue, maxValue, 1)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    return Settings.CreateSlider(category, setting, options, tooltip)
end

-- Combat is deliberately not a setting here: auto-open never runs in combat.
local function InitAutoOpenCategory(parentCategory)
    local category = Settings.RegisterVerticalLayoutSubcategory(parentCategory, "Auto-Open")

    local autoOpen = RegisterBooleanSetting(category, "autoOpen", "Auto-Open Containers",
        "If Checked, containers from Can Opener's lists (sacks, caches, unlocked lockboxes) are opened automatically when it is safe: out of combat, with no vendor, bank, mail, trade or auction window open, and with enough free bag slots. Items you ignore are never opened. Items that need a click, like learnable pets or, on retail, Rousing elements and clams, keep their buttons. Set single items to Always or Never on the Items page.", false)

    -- The rest only matter while auto-open is on, so they grey out with it.
    local function isAutoOpenOn() return CanOpenerSavedVars.autoOpen end

    RegisterSliderSetting(category, "autoOpenFreeSlots", "Free Bag Slots to Keep",
        "Auto-open pauses when you have fewer free bag slots than this, and carries on once you make room. At 0 it keeps opening with full bags, and loot that doesn't fit stays in the loot window.", 4, 0, 20)
        :SetParentInitializer(autoOpen, isAutoOpenOn)

    RegisterBooleanSetting(category, "autoOpenPauseInInstances", "Pause in Instances",
        "If Checked, nothing is opened automatically in dungeons, raids, scenarios, delves, battlegrounds or arenas. It carries on when you leave.", false)
        :SetParentInitializer(autoOpen, isAutoOpenOn)

    RegisterBooleanSetting(category, "autoOpenLockboxes", "Open Unlocked Lockboxes",
        "If Checked, lockboxes are opened automatically once they have been unlocked. A lockbox set to Always on the Items page is opened either way.", true)
        :SetParentInitializer(autoOpen, isAutoOpenOn)

    RegisterBooleanSetting(category, "autoOpenAnnounce", "Announce Opens in Chat",
        "If Checked, each container that is opened automatically is named in your chat window. Only you see it.", false)
        :SetParentInitializer(autoOpen, isAutoOpenOn)
end

-- Initialize the settings for the addon
function InitSettingsMenu()
    local category = Settings.RegisterVerticalLayoutCategory("CanOpener")

    -- Rousing elements are Dragonflight crafting reagents, so this option is retail-only
    if CanOpenerGlobal.IsRetail then
        RegisterBooleanSetting(category, "showRousing", "Show Rousing Items",
            "If Checked, Rousing Elements will be shown.", true)
    end

    RegisterBooleanSetting(category, "showLevelRestrictedItems", "Show Level-Restricted Items",
        "If Checked, items with a level requirement higher than your character's level will be shown.", true)

    RegisterBooleanSetting(category, "showLockboxes", "Show Lockboxes",
        "If Checked, locked items will always be shown. Otherwise they only show for characters with Pick Lock (Rogue) or Skeleton Pinkie (Mechagnome). Enable this if you open lockboxes another way (e.g. Blacksmithing skeleton keys).", false)

    RegisterBooleanSetting(category, "showOnlyOneButton", "Show Single Item At A Time",
        "If Checked, only one item will be shown at a time.", false)

    -- Drain event-registered settings
    for _, setting in ipairs(CanOpenerGlobal._eventSettings) do
        RegisterBooleanSetting(category, setting.varName, setting.displayName,
            setting.tooltip, setting.defaultValue)
    end

    InitAutoOpenCategory(category)
    local itemsCategory = Settings.RegisterCanvasLayoutSubcategory(category, CanOpenerGlobal.ItemsPanel, "Items")

    Settings.RegisterAddOnCategory(category)
    settingsCategoryID = category:GetID()
    itemsCategoryID = itemsCategory:GetID()
end

-- The game doesn't let addons open the settings panel in combat.
local function openCategory(categoryID)
    if InCombatLockdown() then
        CanOpenerGlobal.CanOut(": The settings panel can't be opened in combat. Try again when combat ends.")
        return
    end
    Settings.OpenToCategory(categoryID)
end

function CanOpenerGlobal.OpenSettings()
    openCategory(settingsCategoryID)
end

function CanOpenerGlobal.OpenItemsPage()
    openCategory(itemsCategoryID)
end
