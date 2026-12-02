local _, CanOpenerGlobal = ...;

local function RegisterBooleanSetting(category, varName, displayName, tooltip, defaultValue)
    local setting = Settings.RegisterProxySetting(
        category,
        "CanOpener_" .. varName,
        Settings.VarType.Boolean,
        displayName,
        defaultValue,
        function() return CanOpenerSavedVars[varName] end,
        function(value)
            CanOpenerSavedVars[varName] = value
            CanOpenerGlobal.ForceButtonRefresh()
        end
    )
    Settings.CreateCheckbox(category, setting, tooltip)
end

-- Initialize the settings for the addon
function InitSettingsMenu()
    local category = Settings.RegisterVerticalLayoutCategory("CanOpener")

    RegisterBooleanSetting(category, "autoOpen", "Auto-Open Containers",
        "If Checked, containers from Can Opener's lists (clams, sacks, caches, unlocked lockboxes) are opened automatically when it is safe: out of combat, with no vendor, bank, mail, trade or auction window open, and with at least 4 free bag slots. Items on your ignore list are never opened. Items that need a click, like learnable pets or Rousing elements, keep their buttons.", false)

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

    local ignoreFrame = CreateFrame("Frame", "CanOpener_IgnoreFrame", UIParent)
    ignoreFrame:Hide()
    ignoreFrame.name = "Ignore Lists"

    Settings.RegisterCanvasLayoutSubcategory(category, ignoreFrame, "Ignore Lists")

    do
        local title = ignoreFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 10, -10)
        title:SetText("Ignore Lists")

        local charHeader = ignoreFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        charHeader:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -15)
        charHeader:SetText("This Character's Ignore List")

        local charScroll = CreateFrame("ScrollFrame", "CanOpener_CharacterIgnoreScroll", ignoreFrame,
            "UIPanelScrollFrameTemplate")
        charScroll:SetSize(300, 200)
        charScroll:SetPoint("TOPLEFT", charHeader, "BOTTOMLEFT", 0, -10)

        local charContent = CreateFrame("Frame", "CanOpener_CharacterIgnoreContent", charScroll)
        charContent:SetSize(300, 200)
        charScroll:SetScrollChild(charContent)

        local rowPool = {}

        local function RefreshCharIgnoreList()
            -- Return existing rows to pool
            for _, child in ipairs({ charContent:GetChildren() }) do
                child:Hide()
                table.insert(rowPool, child)
            end

            local y = -10
            for itemID in pairs(CanOpenerSavedVars.excludedItems or {}) do
                local row = table.remove(rowPool)
                if not row then
                    row = CreateFrame("Frame", nil, charContent)
                    row:SetSize(280, 30)

                    row.icon = row:CreateTexture(nil, "ARTWORK")
                    row.icon:SetSize(30, 30)
                    row.icon:SetPoint("LEFT")

                    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                    row.label:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)

                    row.removeBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                    row.removeBtn:SetSize(60, 20)
                    row.removeBtn:SetPoint("RIGHT")
                    row.removeBtn:SetText("Remove")
                end

                row:SetPoint("TOPLEFT", 10, y)
                row.icon:SetTexture(C_Item.GetItemIconByID(itemID) or "Interface\\Icons\\INV_Misc_QuestionMark")
                local itemName = C_Item.GetItemNameByID(itemID) or ("Item " .. itemID)
                row.label:SetText(itemName)
                row.removeBtn:SetScript("OnClick", function()
                    CanOpenerSavedVars.excludedItems[itemID] = nil
                    RefreshCharIgnoreList()
                    CanOpenerGlobal.CanOut("Removed item " .. itemID .. " from your ignore list.")
                    CanOpenerGlobal.ForceButtonRefresh()
                end)
                row:Show()

                y = y - 35
            end
        end
        RefreshCharIgnoreList()
    end
    Settings.RegisterAddOnCategory(category)
end
