local _, CanOpenerGlobal = ...
-- Populated by Openables/*.lua. Each file gates itself on the game flavor (CanOpenerGlobal.IsRetail /
-- CanOpenerGlobal.IsForever) so retail and Forever items are never registered on the other flavor.
-- Classic.lua is the one shared file: vanilla-era items exist on both.
CanOpenerGlobal.openables = {}

-- Expansion names in load order, only for the files that apply to this flavor.
CanOpenerGlobal.openableExpansions = {}

-- Returns the table an Openables file writes its items to. Writes land in
-- CanOpenerGlobal.openables with the expansion name added to the item's details, which is
-- what the Items settings page shows and filters on.
function CanOpenerGlobal.OpenablesFor(expansion)
	table.insert(CanOpenerGlobal.openableExpansions, expansion)
	return setmetatable({}, {
		__index = CanOpenerGlobal.openables,
		__newindex = function(_, itemID, details)
			details.expansion = expansion
			CanOpenerGlobal.openables[itemID] = details
		end,
	})
end
