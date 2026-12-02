# CanOpener
Adds buttons for items that can be opened, learned, etc. Very small and responsive.

# Features
- Optional auto-open: containers open themselves in the background, no clicking (off by default, see below)
- Movable button (hold right click and drag)
- Automatically adds items as they get looted
- Hides in combat
- Per-character settings
- Lightweight, low memory footprint
- Suppresses items the character can't yet use (level-gated, quest-gated)
- Auto-hides lockboxes for characters without Pick Lock (Rogue) or Skeleton Pinkie (Mechagnome)
- Shift + right click a button to add that item to the ignore list
- In-game settings panel (Escape → Options → AddOns → CanOpener) with an Ignore List sub-panel

# Auto-Open
Turn it on with `/co auto` or the **Auto-Open Containers** checkbox in the settings panel. Can Opener then opens clams, sacks, caches and unlocked lockboxes from its lists on its own, one at a time. It works on both retail and WoW: Forever, and coming from Open Sesame should feel familiar.

It only opens when that's safe, and waits otherwise:
- Not in combat, stealthed, casting, dead, or in a pet battle
- No vendor, bank, guild bank, mail, trade, auction house, scrapper or similar window open (using a bag item there would sell, deposit, attach or list it instead of opening it), and no loot window or confirmation popup up
- At least 4 free bag slots
- The item isn't on your ignore list, isn't above your level, and isn't still locked. Once a lockbox is unlocked, by you or by a rogue through trade, it opens itself.

Some items are never auto-opened and keep their buttons:
- Items that need a click to use, such as learnable items or Rousing elements
- Containers worth more unopened, such as raid gem sacks and boxes holding a Bind on Pickup recipe or holiday gift
- Anything that didn't open after 3 tries, or that still has loot in it after its loot window closes (for example a unique item you already own). Can Opener tells you in chat when it skips one; these get another try after a level-up or `/reload`.

If something isn't opening, `/co auto status` shows why.

Turn on Auto Loot (Options → Controls) so containers open back to back. With it off, each one waits for you to close its loot window.

# Supported Game Versions
- World of Warcraft (retail, 12.x)
- World of Warcraft: Forever (1.60.x) — same package; retail-only options (e.g. Rousing elements) are hidden automatically

# Chat Commands
Use `/co` or `/canopener` followed by a command:
- `auto` - Toggle automatically opening containers
- `auto status` - Show what auto-open is waiting on and why each item in your bags is skipped
- `rousing` - Toggle showing Rousing elements
- `levelrestricted` - Toggle showing level-restricted items
- `lockbox` - Toggle showing lockboxes regardless of class (enable this if you open them another way, e.g. Blacksmithing skeleton keys)
- `single` - Toggle showing only one button at a time
- `ignore <itemID>` - Add an item to the ignore list
- `unignore <itemID>` - Remove an item from the ignore list
- `list` - Show all ignored items
- `reset` - Reset the addon to the default settings

# Missing Items
To request adding any missing items, open an issue or make a Pull Request.

# Planned Upgrades
- Localizations
