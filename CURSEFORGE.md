# My Forever Suite

**175 small modules for WoW Forever, in one addon. Turn on only the ones you want.**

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

## Every module (175)

Almost every module starts off. These are their names and descriptions as `/mfs` shows them.

### Interface (28)

- **Action Bar Glow**: Light up action buttons that want doing: a self buff you're missing, a weapon buff with nothing on your weapon, a reagent running low, a spell on an old rank, a long cooldown that just came back.
- **Action Bar Saver**: Keeps your action bars per spec: whatever you put on them is saved for the spec you're in, and when you change spec that spec's bars come back (after combat). Spells, items, macros, mounts and equipment sets. /barsaver saves or restores by hand.
- **Combat Alert**: Show a line of text for a moment when you enter or leave combat. Move and resize it in Edit Mode.
- **Compact Minimap**: A square minimap without its border and buttons, tucked into the corner, with every addon's minimap button gathered behind one small button.
- **Currency Bar**: Show your gold and the currencies you track in a small box, so they are always in view. Move and resize it in Edit Mode.
- **Edit Mode Glow**: Dim the blue and gold boxes Edit Mode draws over each frame, so their edges are easier to see and line up. The boxes of My Forever Suite's own frames dim too.
- **Expand LFG Window**: Allows more entries to be shown in the group browser
- **FPS & Latency**: A small box with your framerate and latency, which you can move in Layout Mode. The latency is the median of your home and world latency over the last minute, so it stays steady instead of jumping with every spike.
- **Group Finder Filters**: Filter Group Finder listings in a panel beside it: groups that need a tank, healer or damage dealer, players offering a role, players of the classes you pick. Only the matching listings are shown, in the suite's own list over the game's, split into Groups and Players sections you can fold. Alt-click a listing to whisper the leader, Ctrl-click a player's to invite them.
- **Group Finder Zones**: Shows the zone each group's leader is in on their Group Finder listing, so you can pick a group nearby.
- **Hide Bag and Menu Bars**: Hide the bag bar, the micro menu, the status bars or the stance bar until the mouse is over them. Their keys in Key Bindings still work, and they show in Edit Mode.
- **Hide Clutter**: Hide red error messages, boss banners, toasts, alerts, talking heads, portrait damage numbers, the resting animation, macro names and key bindings on the action bars, and the bag clean up button. Each has its own checkbox.
- **Hide Damage Meter**: Hide Blizzard's Damage Meter until the mouse is over it. Its Visibility setting in Edit Mode still decides when it can show, and it shows in Edit Mode.
- **Hide Zone Text**: Hide the names that appear at the top of the screen when you enter a zone or a place in it. The zone's name is still on the minimap.
- **Local Time**: Show the calendar's times in your own time instead of the realm's, while the clock uses local time. Guild events in the Communities window and Guild News, and when auction money arrives in the mail, follow too.
- **Loot Rolls**: Show Need, Greed, and Pass rolls in one compact window, with who picked what and their rolls, or keep Blizzard's roll frames and place them in Edit Mode.
- **Movable Framerate**: Move and resize the framerate text (Ctrl+R) in Edit Mode, like Blizzard's own frames. Until you move it, it stays where Blizzard puts it.
- **Movable Micro Menu And Bag Bar**: Move the micro menu and the bag bar anywhere on screen and scale them, like action bars: open Layout Mode (/mfs layout) and drag them. Reset puts a bar back in the game's place.
- **Movable Windows**: Hold the move key and drag Blizzard's windows, like your character, spellbook, professions, friends, and bags, to put them where you want.
- **Pet and Minimap Tweaks**: Pet keybinds that toggle autocast (/mfses petautocast picks the abilities), and hiding quest areas on the minimap.
- **Settings Backup**: Save your key bindings, macros and chat windows, and put them back later, on this character or another (/backup). Up to 10 backups are kept for the whole account. Restoring never deletes anything.
- **Short Keybinds**: Write the keys on your action buttons in short, so they fit: SC for Shift-C, MMB for the middle mouse button, N1 for number pad 1. On the action bars, the pet bar, and the extra action button.
- **Stance and Macro Keybinds**: Set keys for every stance and form in one window: each stance's bar side by side (drag spells onto any), the keys for the bar's columns, the stance switches and your macros. Optionally keeps separate keys for each spec, swapped when you change spec. /stancekeys opens it.
- **Suite Hotbar**: A small bar with a button for each suite window or tool that has a macro (Attunements, Reputation Planner, Bugs, Transport and the rest, for the modules you have on), so they don't take action bar slots. Right-click a button to pick which ones it shows; move it in Edit Mode.
- **Taller Loot Window**: Let the loot window grow to show every item at once instead of scrolling.
- **Tooltip Tweaks**: Show tooltips at the mouse, change their size, hide them in combat, color players' names by class, and add whom a player or NPC targets.
- **Wide Vendor Window**: Show 20 items on each page of a vendor's window instead of 10, in a window about twice as wide.
- **Window Extras**: Add a Wowhead link to the quest log, an Undress button to the dressing room, a Train All button to trainers, and make quest text larger.

### Character (31)

- **AI Export**: Copy this character as text for ChatGPT, Claude or another AI assistant (/aiexport, or /aiexport <question>): race, class, level and spec, every stat, each equipped item with item level, stats and enchant, the talents by tree, and professions, in a layout assistants read well. It tells the assistant the game is WoW: Forever.
- **Auto Shot Timer**: Hunters: a bar for Auto Shot. Yellow while the bow reloads, when you can move; green for the last half second, the aim, when you must stand still; red if you're moving then and the shot waits. Place it in Edit Mode.
- **Battleground Reputation**: Tracks the reputation each battleground match gives you: a window after the match with your standings, what is left to the next one and roughly how many matches that takes, today's totals, your Marks of Honor, reputation, honor and XP per hour in each battleground (counting the wait between matches), how many matches to your next level, and your recent matches. Open it with /bgrep.
- **Buff Reminders**: Show an icon out of combat for each of your own class buffs you're missing or that runs out soon, a missing weapon imbue or poison, an unhappy pet, and unspent talent points. Place it in Edit Mode.
- **Buff Timers**: Show the time left on your buffs and debuffs as a clock, like 1:23, instead of rounded minutes like 2 m. It can also sort your buffs by time left and keep tracking buffs off the bar.
- **Character Window**: Tidy the Character window: side tabs for Equipment, Titles, and Pet, stats from the top, your level and name in your class color, and a durability bar beside each item.
- **Durability Warning**: Warn you once when your most worn equipped item drops below the durability you pick, and again when one breaks, so you repair in time. It warns again only after a repair.
- **Expanded Stats**: Many more stats in the Character window's own stats list: item level and durability, hit, crit and haste for melee, ranged and spells with the raid boss hit cap, DPS, weapon skill, regeneration, armor reduction and more. Click a header to fold it.
- **Feed Pet Button**: Hunters: one button, with a key if you like, that feeds your pet food from your bags. It learns which food each kind of pet eats and skips the rest; its ring shows how happy the pet is. Place it in Edit Mode.
- **Fishing Log**: Log your fishing for all your characters: casts, catches and fish that got away by zone and pool, skill-ups, and the best spot for each catch. Fish tooltips show where they bite best; /fishlog opens the log.
- **Five Second Rule**: Show a small bar for mana regeneration: it runs down for the five seconds after you spend mana, when Spirit regenerates nothing, and can then show when the next regeneration tick lands. Place it in Edit Mode.
- **Group Buffs**: Priests, mages and druids: a small list of who in your party or raid is missing your Fortitude, Divine Spirit, Shadow Protection, Arcane Intellect or Mark of the Wild, or has it running out. Click a name to buff them; right-click for the group version. Place it in Edit Mode.
- **Hunter Pet Tooltip**: For hunters: point at a beast to see it as a pet. Its family and attack speed, whether it's rare or elite, the pet ability ranks you learn by taming it, its family's ability and damage, armor and health bonus, and the level you need to tame it.
- **Macro Icon Search**: Add a search box to the macro window's icon picker. Type part of a spell's or item's name to see the icons of your spells and of the items you carry or wear that match.
- **Macros**: Macros My Forever Suite makes in your general macros and keeps up to date, each with its own checkbox, deleted when you turn it off. Drag one from the Macros window (/macro) or use its Pick Up button.
- **Pet Encyclopedia**: A window of every tameable beast and every pet ability rank (/pets). Pick a family, search for a beast, area or ability, or show only what you can tame at your level. Each beast shows its level, attack speed, area and what it teaches; each ability rank its pet level, training point cost and the beasts that teach it. From Petopia's WoW Forever pages.
- **Proc Windows**: Show an icon while Overpower, Revenge, Riposte, Counterattack or Mongoose Bite can be used, and Execute while the target is under 20% health (when the game shows addons its health), for the ones you know. Place it in Edit Mode.
- **Profession Cooldowns**: Tell you when a crafting cooldown, like a Transmute or Mooncloth, is ready again. It learns them as you craft or open a profession window, and keeps them for every character on your account.
- **Profession Leveling**: The cheapest way to level a crafting profession, from your skill to its cap or from 1 to 300: which recipe to craft at each skill and how many, what the materials cost at auction or a vendor, and what the crafts sell back for. A recipe that sells well, like a tailor's bags, is used where selling it makes it the cheaper skill-up. Open it with /skillup.
- **Professions**: Add to the professions window: recipes colored by your chance of a skill-up, how many skill-ups each has left, a bar of the levels a recipe changes color at, what a recipe costs to craft against what it makes, and the recipes you don't know yet. Each has its own checkbox.
- **Quest XP Bar**: Fill the experience bar in order, to scale: your XP in blue, then your rested XP in yellow, then in purple what your finished quests will give when you turn them in. The amount shows on the bar, and thin marks show where your XP and your finished quests end.
- **Recipe Sources**: Where every profession recipe comes from: trainers, vendors, drops, containers, quests, reputation and world events, nearest first, with waypoints. Shows which of your characters know a recipe or can learn it, who can craft an item, vendor pins on the world map, and a Recipe Finder (/recipes) for any character's professions.
- **Reputation Bar Text**: Show your reputation on the reputation bar all the time, with the percent and your standing. Its tooltip adds what's left to the next standing and what you've gained since you logged in.
- **Rotation**: A panel with the spell rotation for your class, your active spec and your level: the spells you know, in priority order, with the one to press now marked and a hint when each is used (keep it on the target, at 5 combo points, when it lights up). Spells still to come are listed greyed out with their level. Type /rotation to see it in chat. Place it in Edit Mode.
- **Spell Ranks**: Mark the spells on your action bars that have a higher rank you already know, and say the best rank in their tooltips. /mfs ranks lists them.
- **Talent Planner**: Add a Plan Talents button to the talent window: place talents freely, in order, up to the points you have at a level you choose, and follow the plan as you level.
- **Trinket Menu**: Two buttons with your trinkets: click one to use it, hover to pick another trinket from your bags. A trinket picked in combat is put on as soon as you leave combat. Can swap a used trinket for a ready one. Place it in Layout Mode.
- **Twink Helper**: For twinks: everything the ForeverTwink addon did, now in the suite. Warns before a quest reward or experience takes you past your battleground bracket's cap, and opens a guide (/twink) with gear builds for every class and bracket marked with what you own, PvP talent specs, enchants, a consumables kit with what stacks, Legacy points, rank and reputation goals, a roster of your twinks and preparation steps. Gear from ForeverTwink (MIT), foreverbattlegrounds.com, foreverupgrade.com and forevertwinking.com; talent specs from damagemeters.com.
- **What's Training**: A list of the class spells you can train now and what they cost (with your reputation discount), the ones coming in the next levels and the ones a talent would unlock; spells quests teach, warlock grimoires and hunter pet skills; and a Professions tab with the recipes your trainers teach for your skill. With a button on your spellbook, beside your trainer and /training. Data from the What's Training addon (MIT License).
- **WoWSims Export**: Copy this character for the WoWSims Forever simulator (/wowsims): race, level, talents, professions and equipped gear with enchants, in the format the sim's Import > Addon box reads (the same as the WoWSims Exporter addon). It names the sim page for your spec.
- **XP Bar Text**: Show your experience on the experience bar all the time, with the percent, your rested XP in yellow, and the XP your quests will give in purple, green once turning them in would level you.

### Units (22)

- **Battleground Timers**: A small panel in battlegrounds: the countdown to the spirit healer's next resurrection while you're dead, the time left on each base, tower or graveyard being captured, when the Warsong Gulch flags come back, and in Arathi Basin who wins at the current pace and with what score.
- **Class Colors**: Show players' health bars and names in their class color on the player, target, focus, party, and target-of-target frames, NPCs' bars by reaction, and names in the friends and who lists.
- **Danger Alerts**: A sound when you stand in something bad: fire, lava or slime, a ground effect ticking on you, or damage from your own group. Works on any fight without a spell list; ignore a false alarm with one click.
- **Druid Mana Bar**: Show your mana under the energy or rage bar on the player frame while in Cat or Bear Form, in the frame's own slot for a third bar. Its text follows the game's Status Text setting, like the other bars.
- **Flag Carriers**: Warsong Gulch: who carries each flag, in their class color, with their health when the game shows them to you. Click a name to target the carrier. During combat a new carrier's name shows at once, but the click follows them only after combat, a rule of the game.
- **Gear Score**: Other players' Gear Score and average item level, to check people for a raid: in their tooltip, next to Group Finder listings, and for your whole group with /gs. The game only lets an addon inspect a player within about 28 yards, so players are inspected as you point at them and as your group's members come close, and every score is remembered.
- **Hide Elite Border**: Show the normal border on the target, focus and boss frames for elite and rare units, without the gold or silver dragon.
- **Hide Player and Target Frames**: Hide Blizzard's player and target frames until the mouse is over them. A hidden frame can still be clicked, and both show in Edit Mode.
- **Minimal Status Text**: Health and power bars show only the current value
- **Mob Type Nameplate Colors**: Color the health bar of an enemy NPC's nameplate by what it is: a boss, a rare, an elite, or a caster, each in a color you pick.
- **NPC Nameplates**: Always show friendly NPCs' names, with their title. Their health bar appears only when they're hurt or in combat, unless you change Health Bar.
- **Nameplate Combo Points**: Show your combo points on your target's nameplate, one dot for each point and nothing with none. For Rogues, and Druids in Cat Form.
- **Nameplate Threat**: Your threat on each enemy as a percent beside its Blizzard nameplate, while you're on its threat list: 100% means you pull it or hold it. Gray below the tank, yellow about to pull, orange losing it, red holding it.
- **Party Frames**: Options for Blizzard's own party frames, the regular ones with portraits: the size of the text on their health and mana bars.
- **Player Nameplates**: Always show friendly players' names, with their guild. Their health bar appears only when they're hurt or in combat, unless you change Health Bar.
- **Queue Helper**: Battleground queues on screen: how long you've waited, the game's estimate and your own usual wait. When a battleground is ready: a sound, even with game sounds off, the taskbar icon flashing, and a countdown until the invite runs out, with a warning before it does.
- **Range Finder**: A movable dot that indicates when the target is out of range
- **Range Text**: Text on your screen that says whether you reach it in melee or with your ranged weapon, and how many yards away it is. The game gives addons no exact distance, so the yards are a band, like 13–23 yd, from the same checks DBM uses (DBM's own when it's loaded). Like DBM's /range, /yards 10 shows whether your target is within 10 yards. Place it in Layout Mode.
- **Simplified Dungeon Nameplates**: Turn on the game's Simplified nameplates only inside dungeons and raids, for the kinds you pick, so a crowded fight is easier to read. Everywhere else your own nameplate settings apply.
- **Target Markers**: Hold a key and a ring of the raid icons opens at your mouse. Point toward one and let go to mark your target, or let go in the middle to clear it. Hold Shift as you let go to place a world marker instead. Works in combat.
- **Threat Meter**: A list of your group's threat on your target, as a share of the tank's, with a warning sound before you pull aggro (110% in melee range, 130% at range) while you play damage or healer: no warning while you tank. Place it in Layout Mode.
- **Totem Timers**: Move and size the totem timers under the player frame in Edit Mode. Hunters' hawks show there too.

### Items (33)

- **Already Known**: Mark recipes, mounts, pets, toys, and other items you already know or have with a green check on their icon.
- **Alt Items**: Remember what all your characters carry in bags, bank, mail and worn, name in item tooltips who has how many, find an item across them with /alts, and give each kind of item a banker: at the mailbox one button addresses a letter to the banker and attaches what's theirs.
- **Appearance Icons**: Mark gear whose appearance you haven't collected yet with the transmogrifier icon, so you know to wear it once before you sell it, and the recipes that make it. It goes by the "You haven't collected this appearance" line in the item's tooltip.
- **Auction Totals**: On the auction house's Auctions page, show next to Cancel Auction what your auctions are listed for in all, and how much has sold and is on its way.
- **Auto Vendor**: Sell your gray items and repair your gear when you open a vendor, from guild funds if you like. Hold a key to skip it.
- **Bag Options**: Small and simple tweaks to bags
- **Bag Slot Counter**: Show how many bag slots are free on the bag buttons, in orange when few are left and red when none are.
- **Bulk Buy**: Shift+click an item at a merchant for a bigger buying popup: type how many, or pick a stack or the most you can afford and carry, and buy more than one stack at a time.
- **Darkmoon Decks**: Beside the auction house: what each Darkmoon Card trinket (Blue Dragon, Heroism, Maelstrom, Twisting Nether) costs you now, the cheaper of the finished deck or the cards you're missing. Cards and decks on any of your characters count. Click one to put what to buy on an Auctionator shopping list.
- **Disenchant Button**: For an Enchanter: a Disenchant button beside the bags' Clean Up Bags button, or at the top of a bag addon's window. Click it, then the item to disenchant.
- **Disenchant Icons**: Mark the items you can disenchant with the Disenchant icon: green, blue, and purple weapons and armor, as the game decides, less any whose tooltip says it can't be disenchanted.
- **Enchants**: A window of every enchant by gear slot (Enchanting, armor kits, scopes, spikes, arcanums, stones and oils), filtered by profession skill, character level and item level, with the materials, their auction and vendor prices and the total cost. /enchants opens it.
- **Equipment Set Bags**: Add your Equipment Manager sets to a bag's Assign To menu, so each set's gear is kept in its own bag: after Clean Up Bags, and as your bags change, a set's items are moved into its bag. Works with bag addons too; there, use Assign Sets below.
- **Farm**: A small panel for farming sessions: time, gold and items looted with what they're worth (auction house or vendor), all per hour, kills, and the instances you've entered against WoW Forever's limit of 5 an hour, with a reset button. Starts in instances by itself; the last sessions are kept. /farm
- **Gathering Skill Tooltips**: Show the skill a herb, ore, skinnable creature, or locked box or chest needs, colored by how hard it is for you, like recipes at a trainer.
- **Gold Farms**: A list of good gold farms on WoW Forever for every class and spec: solo mobs, dungeon solo runs, gathering, professions and services, filtered to your class, spec and level. Each shows the zone, route, what drops and sells, what you need, the risks, a rough gold per hour with its source, and what the key drops sell for right now. /goldfarms
- **Instance Limit**: Counts the dungeons and raids you've entered against WoW Forever's limit of 5 an hour, for all your characters together, on a small panel: how many count, when the next one frees up, and each run with its own countdown. Like Nova Instance Tracker, a run's hour counts from when you leave it, and going back into the same copy of a dungeon doesn't count again (read from the creatures you target or see). Warns in chat at your 4th and 5th.
- **Item Levels**: Show the level of weapons and armor on their icons, in the color of their quality. Shirts and tabards aren't marked.
- **Item Lock**: Lock items in your bags so an absent-minded click can't sell, destroy, or disenchant them. Right-click an item with the modifier below to lock or unlock it; a padlock marks it, in Blizzard's bags and in bag addons.
- **Item Tooltips**: Add to item tooltips: the stack's sell price, the repair cost of damaged gear, how many you own, what disenchanting gives, and the lowest auction buyout, color each stat, and compare crafted gear. Each has its own checkbox.
- **Item Uses**: Show in item tooltips what an item is for: the recipes it goes into (by profession, Shift for each one), class spells it is a reagent for, Craftsman's Writs that want it, Waylaid Crates it fills and factions that take it for reputation. Recipe data from the game client's own tables; reputation turn-ins from ForeverDB (GPL-3.0).
- **Junk Delete Button**: While your bags are full, show a button on the loot window that destroys your gray stack worth least to a vendor, to make room for the loot. Its tooltip names the stack and its value.
- **Loot Log**: Show what you loot in a few lines on screen, each with its icon, that go one at a time, like a small chat window of loot alone. Move it in Edit Mode.
- **Mail Characters**: Beside the Send Mail tab, a list of your own characters of your faction, highest level first. Click one to address the letter. A character shows up once you've logged into it with My Forever Suite.
- **Net Worth**: Your gold plus what a vendor pays for everything in your bags, on the backpack button's tooltip, with your whole account's if you like.
- **Quest Items at Auction**: A Quest Items category in the auction house: the items your quests still need that can be traded, how many you're missing and their auction price. Click it to search for all of them. Needs QuestieDB.
- **Required Levels**: Show on an item's icon the level a character needs to use it, in red while yours is too low.
- **Sell or Keep**: Beside the auction house, every tradeable item in your bags marked Sell, Vendor or Keep, with why and what it's worth. Keep: a quest in your log needs it, a recipe you know uses it, a Waylaid crate or writ you hold takes it, or a faction you aren't Exalted with takes it. Sell: the auction pays more than a vendor. Uses Item Uses' data and your auction prices (Auctionator or Item Tooltips').
- **Undercut Scan**: A window listing your auctions with when you posted each one, when it runs out and when it was last checked, and a scan that searches the auction house for each item you have up and marks the ones someone else now sells for less. Open it with /undercut, or the Undercut Scan button under the auction house.
- **Unusable Items Tint**: Tint red the items you can't use, because of your class, armor or weapon skill, level, or profession, in your bags, the bank, and at merchants, going by the red lines in their tooltip.
- **Upgrade Arrows**: Put Blizzard's green arrow on gear that beats what you wear, judged by stat weights for your class and talent tree, in your bags, at merchants, on loot, on quest rewards, and in the auction house.
- **Waylaid Crates**: Help fill your Waylaid Crates: what each bundle a crate takes costs at auction, and an auction house category listing every item your crates still need, priced by Auction Prices; whether a Craftsman's Writ or a Forged Delivery Receipt buys reputation more cheaply; and a panel beside the auction house listing the cheapest writs and crates, with a scan for their prices when Auctionator isn't installed.
- **Wishlist**: Keep a list of the items each of your characters wants, in a window with a tab for every character you've played with this on. Shift-click or drag an item in to add it. Open it with /wishlist.

### Quests (15)

- **Attunements**: A guide to the raid attunements (Molten Core, Onyxia's Lair, Blackwing Lair, Naxxramas, Upper Blackrock Spire, Scholomance), your class's quest chains and character milestones: every step with who gives it and where, what to kill, collect or use and where that is (drop chances, vendors), what each step rewards (XP, money, reputation, items and item choices), the quest's objective text from QuestieDB when it's installed, and who to turn it in to. Click a step for a waypoint. Every dungeon and raid too: its levels, entrance, key, attunement and quests for your character (from QuestieDB). Dungeon keys and your other characters' progress too. Quest data from ForeverDB (GPL-3.0). /attune opens it.
- **Best Quest Reward**: Mark the quest reward choice that sells to a vendor for the most with a gold coin, in the quest window and the quest log. It doesn't choose it for you.
- **Forever Quest Icons**: Mark quests that are new to Forever, the ones that weren't in original Classic, with an icon after their name in the quest log, the objective tracker, quest givers' lists, and the quest's details and turn-in windows.
- **Library Books**: A window for WoW Forever's library books (both librarians' sets): which you've handed in, which are in your quest log and where the rest lie, with a waypoint on a click, the Friend of the Library rewards and map pins on the books.
- **Quest Automation**: Accept quests and turn them in for you, and open them when you talk to an NPC. Never hands in gold or trade goods, nor picks a reward for you. Hold a key to pause it.
- **Quest Item Button**: A key that uses the item of the quest you're closest to, and a button showing which item that is. Choose the key in Key Bindings, under My Forever Suite, and move the button in Edit Mode.
- **Quest Levels**: Show a quest's level before its name, like the quest log's [12], in a quest giver's list and at the top of the quest's details and turn-in windows.
- **Quest Lines**: A window with every zone's quests for your character, as quest lines: each quest with everything it needs first, in order, also from other zones. See which lines you've finished, what's in your log, what you can pick up now, and what's still locked and why (level, a quest before it). Click a step for a waypoint to its giver. From QuestieDB. /questlines opens it.
- **Quest Log Guide**: Beside a quest's details in the quest log, a panel from QuestieDB: who gives the quest and where, where to find each thing to kill, loot or use, and who to turn it in to, with map spots. Click a line for a waypoint. Needs QuestieDB.
- **Quest Nameplates**: From QuestieDB and your quest log, an icon on the nameplates your quests care about: a ? on who takes in a finished quest, a skull or a bag with your progress on what you still have to kill or loot, and a ! on who has a quest for you. NPCs only show one with friendly NPC nameplates on. A mob's tooltip lists the quest items it drops with their drop chance.
- **Quest Pins**: Pins from QuestieDB on the zone map and the minimap: a ! on quests you can pick up, skulls, bags and gears where your quests' work is, and a ? on who takes in the ones you've finished. Leave Questie's own map pins off, or you'll see both.
- **Quest Reputation**: Show the reputation a quest gives, and with which faction, in the quest log. A major faction's renown is Blizzard's own, so it isn't repeated.
- **Quest Tracker**: Restyle Blizzard's quest tracker: its font, a box behind it that fits what it shows. It can also sort tracked quests, show only the current zone's, hide completed ones, color objectives by progress, and track quests by zone from its Quests header. Its own quest list groups quests by zone, folds zones and quests, and scrolls when it gets long.
- **Reputation Planner**: A window for every faction you can raise: where you stand, how far to the next standing and to Exalted, the ways to farm it from community guides (with what the items in your bags are worth), and from QuestieDB the quests that give it: in your log, ready to pick up now with where they start, and for later. /reps opens it.
- **Secrets**: WoW Forever's hidden quest chains, pets and toys from the community guides, step by step: which steps you've done, a waypoint for each spot, and what's still unsolved. Also guides for the world events (Darkmoon Faire, Winter Veil, Lunar Festival, Hallow's End and more): how to get the most out of each. /events opens them.

### Map (9)

- **Compass Bar**: A compass across the top of the screen that turns as you turn, with your selected quest, your map pin, and more on it in the direction they are, and how far away. Move and resize it in Edit Mode.
- **Flight Times**: Learn how long each flight takes, show it on the flight map, and show a bar of the time left while you fly.
- **Gathering Map**: Remember every herb, vein, treasure chest, and fishing pool you gather, open, or fish, for all your characters, and show them on the world map and the minimap. Gathering one again moves its icon closer to where it really is. Shift+right-click a node's icon to forget it.
- **Map Points**: Show dungeon and raid entrances, flight masters, spirit healers and the piers of boats, zeppelins and trams on the World Map, with their levels and where each transport goes.
- **Map Reveal**: Show the parts of the World Map you haven't explored yet, tinted so you can still tell them apart, and the level range of each zone when you point at it on a continent map.
- **Map Windows**: Options for the World Map and the battlefield map (Shift-M): size, no dark backdrop, coordinates, and the battlefield map's size and opacity.
- **Townsfolk**: Icons on the world map for innkeepers, mailboxes, bankers, auctioneers, your class trainers, the trainers of your professions, and more, from the QuestieDB addon's data.
- **Transport Timers**: Show when the next boat, zeppelin, airship or Deeprun Tram comes: a bar on the pier (one for each boat at a busy one), a countdown on board, and a timetable of every route (/transport). Timetables come from riding: one ride settles a route, and every timing you learn is kept for all your characters, so later the timetable still knows it (marked "learned"). Place the bar in Edit Mode.
- **Waypoints**: Put the game's map pin on a spot with /way, and follow it with an arrow on screen that turns toward it as you turn.

### Chat (8)

- **Chat Arrow Keys**: While you type in chat, Up and Down bring back what you sent before, and Left and Right move through the text, without holding Alt. The arrow keys don't move your character while the chat box is open.
- **Chat Filters**: Keep kinds of the game's own chat noise out of your chat windows, each with its own checkbox. Lines are found in your game's language.
- **Chat Link Tooltips**: Show the tooltip of an item, spell, quest, or other link in chat while the mouse is over it, without clicking it.
- **Chat Sounds**: Play a sound when someone writes in guild, officer, party, or raid chat. Each kind of chat has its own checkbox and sound, and your own messages play nothing.
- **Chat Tweaks**: Hide the chat buttons, move the box you type in to the top, keep messages from fading, Ctrl-click a tab to copy its chat, and keep the chat after a reload.
- **Hide Chat**: Fades the chat out after a timer or on click
- **Quest Links**: Make the quests players with Questie link in chat, like [[34] A Grim Task (304)], into quest links you can click to see the quest, as if they'd linked it from their quest log.
- **Undimmed Edit Box**: Keep the box you type chat in at full strength while you aren't typing, instead of dimmed.

### Automation (18)

- **Auto Accept**: Accept summons and resurrections, join groups your friends and guildmates invite you to, and invite players who whisper you "inv". Each has its own checkbox.
- **Auto Confirm**: Answer Yes to the popup that asks before an enchant replaces the one an item has, so leveling Enchanting takes one click per enchant. It can also confirm equipping an item that binds to you when it's worn.
- **Auto Decline**: Turn down duel requests, and optionally party invites, guild invites, and guild charters, as they arrive, so the popup never gets in your way.
- **Auto Dismount**: Get off your mount or stand up when something fails because you're mounted or sitting, like casting a spell, taking a flight, or looting.
- **Auto Gossip**: Choose an NPC's only dialogue option for you, and remember the option you pick at an NPC when you hold Ctrl, to choose it there from then on. Hold Shift to choose yourself.
- **Auto Open Containers**: Open the containers in your bags, such as clams, sacks, and lockboxes once they're unlocked, by themselves. It waits out combat, stealth, casting, and any loot, merchant, mail, bank, trade, or auction window.
- **Auto Release**: Release your spirit when you die in a battleground, unless you can resurrect yourself or someone is resurrecting you.
- **Auto Screenshot**: Take a screenshot when you level up, earn an achievement, or defeat a boss, and at other moments worth keeping.
- **Auto Stow**: Put your weapons away once they've been out for a few seconds out of combat, whether a fight left them out or you drew them yourself.
- **Auto Weapon Buff**: Right-click a sharpening stone, weightstone, oil, poison, or lure in your bags, or use one from an action bar, to put it straight on your weapon: the main hand, or the off hand when only it fits.
- **Combat Logging**: Run the game's combat log for Warcraft Logs: start it in the raids, dungeons and battlegrounds you pick (by difficulty), with Advanced Combat Logging on, keep it through corpse runs, warn at ready checks and pulls when it's off, and show a recording badge. A log you start or stop yourself is left alone.
- **Comprehend Scrolls**: Right-click a Mage's scroll in your bags to cast Comprehend Scroll on it, without opening the spellbook first.
- **Fishing Cast**: Double right-click in the world with a fishing pole equipped to cast Fishing.
- **Fishing Key**: A fishing mode you turn on and off with one key, set in Key Bindings under My Forever Suite. On, it puts a fishing pole from your bags in your hands, and the key picked here casts Fishing and loots your bobber. Off, that key does what it did before, and your own weapons and gear go back on.
- **Gathering Tracking**: Keep Find Minerals or Find Herbs on: turn it back on after logging in, zoning, or dying, and swap between the two if you like. A Dwarf can add Find Treasure.
- **Mount Speed Gear**: When you mount up, put on the gear in your bags that makes your mount faster, and put your own gear back on when you get off. Your own gear is remembered through a reload or logout.
- **Situation Gear**: Put on the gear a situation calls for, and your own back afterwards: the Argent Dawn Commission where undead kills still give Argent Dawn reputation; your Mining, Herbalism or Skinning gear when you point at something you can gather (never while mounted); your fishing gear while a fishing pole is in your hands. Only gear that's better than yours and already bound to you, never in combat.
- **Skip Cinematics**: Skip the game's cinematics and movies, every one or only ones you've already seen.

### System (11)

- **AddOns List**: Show the AddOns list without category headers, with enabled addons first.
- **Bug Tracker**: Catch My Forever Suite's errors and the actions the game blocked for it, with where they happened, kept across sessions in a window you can copy from (/mfsbug). A taint check names the addon behind broken Edit Mode, game menu or settings windows.
- **Console Variables**: Browse the game's console variables (CVars) on a page in Settings, change them, lock the ones you want kept, even those the game puts back at every login, and save them all to put back later.
- **Controller Mode**: Keep one setup for the controller interface and one for keyboard and mouse: a My Forever Suite profile, an Edit Mode layout, and a set of addons each. Logging in on the other interface switches to its setup.
- **Game Tweaks**: Turn off screen effects and weather, zoom the camera out farther, loot faster, show enemy nameplates only in combat, skip typing DELETE and loot bind questions, and allow low-level raids.
- **Keep Audio Synced**: When your computer's default sound device changes, as when you plug in headphones, restart the game's sound so it plays on the new device instead of the old one.
- **Minimap Button**: A My Forever Suite button on the minimap, in the addon compartment, or both: click it for quick toggles (Quick Toggles, below, picks which modules they offer), right-click it for settings, and Shift+click it for caught errors.
- **Mute Sounds**: Turn off pet sounds, mount sounds (snorts, roars, engines) and crafting sounds, each on its own.
- **Quick Fix**: One command for things that get stuck: /fix opens a menu, or /fix camera, graphics, windows, cursor, combatlog or chat runs one fix. Stuck camera, missing or green textures (restarts the graphics), windows that won't close, an item stuck on the cursor, a frozen combat log, and resetting the chat windows.
- **Slash Commands**: Add short slash commands: /rl to reload the UI, /clear to empty a chat window, /kb to bind keys, and /pull to start a pull timer. /way is in Waypoints.
- **Sticky Note**: A small notepad window, kept for your whole account. Open it with /note.
