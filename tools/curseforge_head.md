# My Forever Suite

**%d small modules for WoW Forever, in one addon. Turn on only the ones you want.**

My Forever Suite adds to the game's own interface instead of replacing it. Each module does one
thing: a quest pin on the map, a tidier minimap, a farm tracker, your spell rotation, junk sold at
the vendor. Pick the ones you like in one settings window and leave the rest off.

## Why one addon instead of fifty

- **Only what you turn on is loaded.** Every module is its own small addon inside the suite, and
  one that's off is never loaded. A handful of modules costs about as much memory as a handful
  of small addons.
- **One settings window** (`/mfs`) for all of them, with search, presets and a short
  description of every module.
- **Profiles:** each character gets its own setup by default, or share one between characters.
  Copy, import and export them.
- **Layout Mode** (`/mfs layout`): drag and size the suite's bars and panels, plus the micro
  menu and bag bar, the same way you place frames in Edit Mode.
- **Gets out of the way:** when another addon you run already does a module's job (Leatrix Plus,
  Questie's automation, Prat, SexyMap, TipTac and others), that module turns itself off and says so in chat.
- **Built for WoW Forever:** its library books, secrets, Waylaid Crates, Craftsman's Writs,
  the 5-instances-an-hour limit, the Forever quests and holidays.

## Highlights

**Quests**
- **Quest Pins:** quests you can pick up *right now* on the zone map and minimap, plus where your
  quests' kills and items are. Finished chains, quests for other classes, holiday quests out of
  season and quests that aren't in the game stay hidden.
- **Quest Lines:** every quest chain of a zone, with each quest's prerequisites in order (even
  from other zones), what you've done and what's still locked and why.
- **Attunements:** raid attunements, class quest chains, and every dungeon with its quest chains
  and key, step by step with waypoints.
- **Secrets and World Events:** WoW Forever's hidden quest chains, plus how to make the most of
  the Darkmoon Faire, Winter Veil, Hallow's End and the other holidays.
- **Library Books:** all 32 books, which you've handed in and where the rest are.
- **Quest Nameplates:** a mark on every mob and NPC your quests need, and on a mob's tooltip the
  quest items it drops with their drop chance.
- **Quest Items at Auction:** an auction house category with the quest items you can buy instead of farm.
- **Quest Tracker, Quest Log Guide, Quest Automation** and more.

**Your character**
- **Rotation:** what to press next for your class, spec and level.
- **What's Training:** spells you can train now and soon, with costs.
- **Situation Gear:** the Argent Dawn Commission where kills still give reputation, your
  profession gear when you gather, your fishing gear while you fish. It always puts your own
  gear back afterwards.
- **Action Bar Saver:** separate action bars for each spec.
- **Twink Helper:** best gear, enchants, consumables and talents for every class and spec in the 19 to 59
  PvP brackets, with where each item comes from (quest, dungeon, Auction House) and your XP kept in check.
  Its Wuber tab has guides for a level 20 summoning Warlock and a Wuber Eats Mage.
- **Hunter pets:** Pet Tooltip shows any beast's family, attack speed and taught abilities as you point at
  it; Pet Encyclopedia (`/pets`) lists every tameable beast and pet ability rank. Twink Helper adds the best
  pet and training plan for your bracket.
- **AI Export and WoWSims Export:** copy your gear, stats, talents and professions for ChatGPT, Claude or
  another assistant (`/aiexport`), or for the WoWSims Forever simulator (`/wowsims`).
- **Hunters, priests, mages and druids:** Auto Shot timer, a Feed Pet button, a group buff list.

**Battlegrounds and groups**
- **Battleground Timers:** base, tower and graveyard captures, flag returns, the spirit healer's
  next wave, and a predicted Arathi Basin score.
- **Flag Carriers, Queue Helper** (sound and countdown when your battleground is ready),
  **Battleground Reputation** (reputation and honor per match and per hour).
- **Gear Score:** other players' gear score and item level, in tooltips, the Group Finder and for your group.
- **Group Finder Filters:** only the groups and players you want, by role and class.

**Items and gold**
- **Gold Farms:** good gold farms for your class, spec and level.
- **Profession Leveling:** the cheapest way to level a crafting profession, with what the crafts sell back for.
- **Farm:** time, gold and loot value per hour, and the instance limit with a reset button.
- **Sell or Keep:** beside the auction house, every item in your bags marked Sell, Vendor or Keep,
  with the reason.
- **Undercut Scan, Waylaid Crates, Wishlist** (with an alert when a wanted item drops),
  **Alt Items, Item Uses, Upgrade Arrows**.

**Map and interface**
- **Compact Minimap** with every addon's minimap button in one drawer, **Map Points**, **Map
  Reveal**, **Transport Timers** for boats and zeppelins, **Flight Times**, **Waypoints**.
- **Range Text:** whether your target is in melee or ranged reach, and about how many yards away.
- **Quick Fix** (`/fix`) for a stuck camera, missing textures or a frozen combat log; **Settings
  Backup** for key bindings, macros and chat windows; **Mute Sounds**.
- **Hide Clutter, Movable Menu and Bag Bars, Tooltip Tweaks, Chat Tweaks** and many small fixes.

## Getting started

1. Install with the CurseForge app. Keep every `MyForeverSuite` folder: they're one addon.
2. Log in, type **`/mfs`** and tick the modules you want. Each has its options on its own page.
3. Type **`/mfs layout`** to place the suite's bars and panels.

The minimap button (or the addon compartment) opens every window and lists every module under
All Modules, so you can turn them on and off there too.

**After an update that adds modules, restart the game once** (not just `/reload`) so it sees the
new folders.

## Works with

- **QuestieDB** (separate download) powers the quest features: pins, quest lines, attunements,
  secrets, nameplate marks. **Questie itself doesn't need to be running**; the suite brings
  Questie's lists of hidden and holiday quests along.
- **Auctionator** prices are used when it's installed; otherwise the suite scans what it needs.
- **ElvUI and EllesmereUI:** modules find their frames, and step aside where those UIs already do the same job.

## Bugs and ideas

Type `/mfsbug` to see the suite's own errors, ready to copy. Please report problems and ideas on
GitHub: https://github.com/ianflour/my-forever-suite/issues

## Credits

Open source under GPL-3.0. Some parts come from ExtraSausage, Forever Loot Sparkles,
Voyager: Forever, Auxy Loot, ForeverDB, Questie, What's Training, Crate-O-Matic,
CommerceAuthority, ForeverTwink and the WoWSims Exporter; pet data from Petopia. Thank you to their authors. Details are in CREDITS.md
in the source.

Source code: https://github.com/ianflour/my-forever-suite

## Every module (%d)

Almost every module starts off. These are their names and descriptions as `/mfs` shows them.
