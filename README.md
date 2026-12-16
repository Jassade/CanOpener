# CanOpener
Adds buttons for items that can be opened, learned, etc. Very small and responsive.

# Features
- Optional auto-open: containers open themselves in the background, no clicking (off by default, see below)
- Movable button (hold right click and drag)
- Automatically adds items as they get looted
- Hides in combat
- Per-character settings
- Lightweight, low memory footprint
- Hides profession knowledge items whose quest is already done, and can hide items above your level
- Hides lockboxes for characters without Pick Lock (Rogue) or Skeleton Pinkie (Mechagnome), unless you choose to show them
- Shift + right click a button to add that item to the ignore list
- In-game settings panel, including a searchable list of every supported item

# Auto-Open
Turn it on with `/co auto` or the **Auto-Open Containers** checkbox on the Auto-Open settings page. Can Opener then opens sacks, caches, unlocked lockboxes and other containers from its lists on its own, one at a time. It works on both retail and WoW: Forever, and coming from Open Sesame should feel familiar.

It only opens when that's safe, and waits otherwise:
- Not in combat, stealthed, casting, dead, or in a pet battle
- No vendor, bank, guild bank, mail, trade, auction house, scrapper or similar window open (using a bag item there would sell, deposit, attach or list it instead of opening it), and no loot window or confirmation popup up
- Enough free bag slots: 4 by default, adjustable from 0 to 20 with **Free Bag Slots to Keep**
- Not in a dungeon, raid, scenario, delve, battleground or arena, if you turn on **Pause in Instances** (off by default)
- The item isn't on your ignore list, isn't above your level, and isn't still locked. Once a lockbox is unlocked, by you or by a rogue through trade, it opens itself.

Some items are never auto-opened and keep their buttons:
- Items the game only opens with a click, such as learnable items, Rousing elements and, on retail, clams. Clams do open themselves on WoW: Forever.
- Containers worth more unopened, such as raid gem sacks and boxes holding a Bind on Pickup recipe or holiday gift (set one to **Always** on the Items page to open it anyway)
- Gear caches from Midnight and The War Within that give an item for your loot specialization, such as Nebulous Voidcaches and Caches of Void-Touched Armaments. Click the button once you're in the right spec, or set one to **Always**.
- Items you set to **Never** on the Items page, and lockboxes if you turn off **Open Unlocked Lockboxes**
- Anything that didn't open after 3 tries, or that still has loot in it after its loot window closes (for example a unique item you already own). Can Opener tells you in chat when it skips one; these get another try after a level-up or `/reload`.

If something isn't opening, `/co auto status` shows why. Turn on **Announce Opens in Chat** to see what was opened.

Turn on Auto Loot (Options → Controls) so containers open back to back. With it off, each one waits for you to close its loot window.

# Settings
Open the settings panel with `/co`, or through Escape → Options → AddOns → CanOpener. Everything is saved per character.

The main page controls which buttons show:
- **Show Rousing Items** (retail only, on by default)
- **Show Level-Restricted Items** (on by default) - items that need a higher level than yours
- **Show Lockboxes** (off by default) - show them on any character, for example if you open them with Blacksmithing skeleton keys
- **Show Single Item At A Time** (off by default)

The **Auto-Open** page turns auto-open on and holds its options:
- **Free Bag Slots to Keep** (4 by default)
- **Pause in Instances** (off by default)
- **Open Unlocked Lockboxes** (on by default)
- **Announce Opens in Chat** (off by default)

The **Items** page lists every supported item:
- Search by name or item ID. The game only knows the names of items it has already loaded, so use the ID if a name finds nothing.
- Filter by what's in your bags, ignored items, expansion or type
- **Ignore** hides an item's button and stops it from being auto-opened
- **Auto-Open** is Default, Always or Never for each item. Always still waits until it's safe, and can't open items that need a click.
- Items that take several to open show how many. This can't be changed.

# Supported Game Versions
- World of Warcraft (retail, 12.x)
- World of Warcraft: Forever (1.60.x) — same package; retail-only options (e.g. Rousing elements) are hidden automatically

# Chat Commands
`/co` (or `/canopener`) opens the settings panel. Display options, such as showing lockboxes or level-restricted items, are set there. The other commands:
- `/co options` - Same as `/co`; `settings`, `config` and `gui` work too
- `/co items` - Open the Items page, to ignore or un-ignore items and set auto-open per item
- `/co auto` - Toggle automatically opening containers
- `/co auto status` - Show what auto-open is waiting on and why each item in your bags is skipped
- `/co ignore <item ID or link>` - Add a supported item to the ignore list
- `/co reset` - Reset everything for this character: settings, button position, ignored items and per-item auto-open choices
- `/co debug` - Toggle debug logging
- `/co help` - List these commands

The settings panel can't be opened in combat.

# Missing Items
To request adding any missing items, open an issue or make a Pull Request.

# Planned Upgrades
- Localizations
