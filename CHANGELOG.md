# My Forever Suite

## 1.53.1

- **Data:** refreshed from WoW Forever client build 1.60.1.71619 and ForeverDB 2027-01-01.

## 1.53.0

- **Instance Limit:** the panel has a close button. Closing it turns off the new "Show Panel" option (turn it back
  on in the module's settings); the chat warning keeps working without the panel.
- **Mail Characters and other panels beside the mailbox:** they now line up to the right of BankDistro's Send panel
  while it's open, instead of drawing on top of it.

## 1.52.2

- **Data:** refreshed from WoW Forever client build 1.60.1.71619 and ForeverDB 2027-01-01.

## 1.52.1

- **Group Finder Filters:** no error when a frame next to the Group Finder has a position the game keeps hidden;
  the panel skips that frame when it looks for free space.

## 1.52.0

- **Darkmoon Decks (new, off by default):** a panel beside the auction house showing what each Darkmoon Card
  trinket (Blue Dragon, Heroism, Maelstrom, Twisting Nether) costs you now: the cheaper of the finished deck or
  the cards you're missing. Cards and decks on any of your characters count as free. Hover for each card's price
  or who has it; click to put what to buy on an Auctionator shopping list.

## 1.51.2

- **Action Bar Glow:** no error in combat from the reagent check when "Glow in Combat" is on (the game can
  hide that answer in combat); your weapon's coating is checked once per refresh instead of once per button.

## 1.51.1

- **Battleground Reputation:** the close button (X) closed only the window's text and left the background,
  and the text never came back. It now closes the whole window, and opening it always shows the text.
- **Battleground Reputation, Battleground Timers, Instance Limit, Mail Characters, Queue Helper:** the text
  is kept well above the background, so the background can't cover it.

## 1.51.0

- **Quest Automation, repeatable quests:** at an NPC with several repeatables, only those you have the items for are picked. What each one asks for (item and count) is learned the first time its window opens; before that, Questie's item list is used. The same one is handed in again while you have enough, then the next one.
- **Quest Automation:** new option **Hand In Items for Repeatables** (off by default) for repeatables that take trade goods, like cloth donations.

## 1.50.1

- **Battleground Timers:** a **Post** button above the panel sends the running captures to instance chat ("Stonehearth Bunker: Horde capture, falls ~21:36"). It's a secure macro button, so it works all through a battleground, where the game blocks addon chat; its text updates out of combat.
- **Battleground Timers:** fixed the copy box never showing when a capture was clicked while chat was blocked.

## 1.50.0

- **New: Instance Limit** (off by default): counts the dungeons and raids you've entered against WoW Forever's limit of 5 an hour, for all your characters together, on a small panel: how many count, when the next frees up, and each run with its countdown. Works like Nova Instance Tracker: a run's hour counts from when you leave it, and going back into the same copy of a dungeon doesn't count again (read from the creatures you target, mouse over or see). Warns in chat at the 4th and 5th.
- **Minimap button menu:** the suite's windows and commands are grouped by category in submenus, one short entry per module (no more long command descriptions or duplicates).
- **Suite Hotbar:** a **Buttons** option in its settings to choose which buttons the bar shows, with Show All and Hide All (the bar's right-click menu has the same list).

## 1.49.6

- **Battleground Timers:** "Post Captures in Instance Chat" posts on its own again, done the way
  BigWigs does it: only while the game allows addon chat (C_ChatInfo.InChatMessagingLockdown). While
  it doesn't, nothing is sent, so no more blocked-action errors. Long captures only, once, and not when
  someone already posted it. Clicking a capture posts it, or while chat is locked shows the line to copy.

## 1.49.5

- **Battleground Timers:** a clicked capture now shows its "/i ..." line selected in a small box under
  the panel, to copy (Ctrl+C) and paste in chat. In a battleground the game blocks every chat line an
  addon sends or puts in the chat box, so 1.49.4's chat-box line was blocked on Enter too.

## 1.49.4

- **Battleground Timers:** clicking a capture now puts its line in your chat box after /i, and Enter
  sends it. The game blocks addons from sending chat in a battleground even on a click
  (ADDON_ACTION_BLOCKED in 1.49.2). Option renamed "Click a Capture for Instance Chat".

## 1.49.3

- **Profession Leveling:** much less work while you craft. The game reports a recipe-list update for
  every craft; the module read all recipes of the open profession and searched all 8 professions'
  data each time. Now it reads them when the professions window opens and again only when the number
  of recipes changes, and looks each one up in an index made once. The open profession's recipes
  stay parsed instead of being rebuilt after every memory cleanup.

## 1.49.2

- **Battleground Timers:** posting captures in instance chat is now done by clicking the capture's
  line on the panel (option "Click a Capture to Post It"). The game blocked the automatic post from
  1.49.0 (ADDON_ACTION_BLOCKED): addons may only send chat on a click or key press.

## 1.49.1

- **Profession Leveling:** no longer freezes the game. Each recipe and item price is worked out once
  per plan (it was looked up again at every skill point, hundreds of thousands of Auctionator calls),
  the plan is reused until something it depends on changes, and bursts of events (item names loading,
  the recipe list updating while you craft) cause one redraw instead of one each.
- **Battleground Reputation, Battleground Timers, Queue Helper, Mail Characters:** the window's
  background could draw over its text after the game brought the window to the front, so it looked
  empty. The text now sits inside the background frame.

## 1.49.0

- **Battleground Timers:** new option "Post Captures in Instance Chat" (off by default). When a tower,
  bunker or graveyard starts being captured, it posts once in /instance, e.g. "Stonehearth Bunker: Horde
  capture in 5:01 (falls ~21:36)". Only long captures like Alterac Valley's, and not when someone already
  posted that node, so several players with the suite don't repeat each other.

## 1.48.7

- **Battleground Timers, Alterac Valley:** capture timers now start when a tower, bunker or graveyard's
  map icon turns to "In Conflict", which is how Forever shows an attack (the herald messages and a map
  countdown weren't there, so no timer showed). Capture time 301 s, as on Forever (was 4 minutes).

## 1.48.6

- **Settings:** the "Reload (N off)" button no longer covers the module search box: the search box moves
  left of it while it shows, and the button is as wide as its text.

## 1.48.5

- **Fix: layout not kept after logging off.** Loading settings at login removed every saved value a
  module had no default for, which wiped positions and sizes set in the suite's layout mode for Feed Pet
  Button, Group Buffs, Rotation, Farm and the Suite Bar, a moved Compact Minimap, the Quest Tracker list's
  position, Action Bar Saver's backup and Profession Leveling's chosen profession. They're kept now.

## 1.48.4

- **Settings:** a module's description is no longer cut off after four lines: the space grows with the
  text (up to ten lines), e.g. Battleground Timers'.
- **Settings:** AI Export and WoWSims Export are listed under Character > Character window; Pet Tooltip
  is listed with the other hunter pet modules; Gold Farms with Farm under Items > Loot.

## 1.48.3

- **Compact Minimap:** a mail icon in the minimap's top-right corner while you have unread mail. The
  game's own icon could end up hidden with the rest of the minimap cluster; ours shows only when it isn't
  visible, so you never get two.

## 1.48.2

- **Battleground Timers, Alterac Valley:** capture timers now also come from the map, so a tower or
  graveyard being captured shows even when you came in late or missed the herald's message.
- A tower or graveyard the defenders win back no longer counts as a finished capture, which made
  later timers too short. Only a capture by the side that started it sets the capture time.

## 1.48.1

- **Data:** refreshed from WoW Forever client build 1.60.1.71619 and ForeverDB 2026-12-29.

## 1.48.0

- **Works with Completao!!** (when it's installed): Alt-click a quest step in **Quest Lines** or
  **Attunements**, or a quest in the **Quest Tracker** list, to open that quest in Completao's chain tree.
  The Quest Tracker's right-click menu also gets "Show in Completao!!". Only shown for quests Completao knows.

## 1.47.0

- **Attunements: step rewards.** Every step now shows what the quest gives: XP, money and reputation on one line
  with the items you always get (like the Seal of Ascension or the Drakefire Amulet), and the items you choose from
  on a second line.
- **Attunements:** data rebuilt from ForeverDB 2026-12-28.

## 1.46.3

- **Wishlist: add items by name.** Type an item's name (any case, with or without brackets) even if your game
  hasn't seen the item yet: names come from atlas1000's item data when it's installed (loaded only the first time
  it's needed). Part of a name works when only one item matches; with several, the error lists the first ones.
  Shift-clicking an item and typing an ID work as before.

## 1.46.2

- **Data:** refreshed from WoW Forever client build 1.60.1.71619 and ForeverDB 2026-12-28.

## 1.46.1

- **XP Bar Text: realistic XP per hour.** The rate now counts your last hour of play, not everything since you
  logged in: time away (AFK, a break, logged out) no longer drags it down, and a new zone or running out of
  rested XP shows within the hour. It carries over a reload or relog. Time to level now subtracts the quests you
  can turn in right away.

## 1.46.0

- **Battleground Reputation: realistic per-hour rates.** Rep and honor per hour now count the whole time a match
  costs: the match plus the queue and loading before it, measured from your own history (the time from one match's
  end to the next one's start; a gap over 20 minutes counts as a break and gets your usual gap instead). Only the
  last 20 matches of each battleground count, and matches left within a minute are ignored. Your Alterac Valley
  rate drops from about 3,770 to about 2,350 rep/h, which is what an evening of queueing really gives.
- **Battleground Reputation: hours to the next standing** now come from that faction's own full-cost rate instead
  of today's in-match pace.
- **Battleground Reputation: XP.** Each match now saves the XP it gave (across a level-up too). The window shows XP
  per hour per battleground, with the same math, and "Next level: X XP · ~N matches · ~H h". Characters that earn
  no XP (twinks, level 60) don't show it.

## 1.45.9

- **Queue Helper:** shorter queue line: "Alterac Valley 0:02 · est. 6:58 · usual 7:05".

## 1.45.8

- **Battleground Reputation:** more compact window: a shorter summary line, one line per battleground (rep and
  honor per hour, wins), the last 5 matches instead of 8 (today's with the time, older ones with the date), and
  no repeat of today's gain under the faction after a match.

## 1.45.7

- **Battleground Reputation:** after a match the window lists only that battleground's faction (and any other
  faction that gained rep), so it stays small. Opened by hand it still lists them all.

## 1.45.6

- **Battleground Reputation:** the match summary and each faction's "to go" line no longer wrap into the next row;
  the window grows to the longest line (up to 600 px) so nothing is cut off.

## 1.45.5

- **Queue Helper:** the box now fits the length of its text instead of a fixed width.
- **Long texts no longer spill out or overlap.** Boxes now grow to fit their text: Farm panel and its buttons,
  Combat Logging badge, Battleground Timers, Battleground Reputation, Transport Timers' timetable and Rotation's
  empty note. Single-line labels that can't grow end in "..." instead of wrapping into the next row: Threat Meter,
  Flag Carriers, Quest XP Bar, GearScore, Sell or Keep, Recipe Sources, Rep Planner, Controller Mode, Upgrade
  Arrows, Range Finder, Auction Totals, and the headings of Quest Lines, Attunements and Rep Planner.
- **Edit Mode settings:** option names no longer cover their sliders and dropdowns; the dialog widens for long
  names. The "Click to edit" hint stays inside small frames.
- **Twink Helper:** the class, bracket and build pickers cut long build names off instead of running over each
  other, and their menus open at the button.
- **Waypoints, Wishlist:** long quest titles and name lists wrap to at most two lines. Wishlist no longer stores
  its label on the game's loot roll frames.
- **Stance Keybinds:** key names fit their small buttons. **Feed Pet Button:** long key names stay on the icon.

## 1.45.4

- **Quest Nameplates:** the drop chance in a mob's tooltip is now added in brackets to the end of the quest objective line, instead of on its right where it could cover the item name.

## 1.45.3

- **Enchants:** shift-click an enchant to put the materials you're still missing on Auctionator's shopping list "Enchants - MFS". More shift-clicks add to the same list, so you can shop for several enchants at once.

## 1.45.2

- **Enchants:** every material now shows your count, also when it's 0, so you can see the counts are read. Other characters' counts come from Syndicator (Baganator) first, and from Alt Items only when Syndicator isn't installed.

## 1.45.1

- **Enchants:** each material shows how many you have, and how many your other characters have (from Alt Items when it's on, otherwise Syndicator/Baganator), with their names. A check mark on a row means you carry everything for it; a waiting mark means your characters have it together. New filter: Materials on Hand (all on this character, or across your characters).

## 1.45.0

- **Enchants (new, off by default):** a window of every enchant by gear slot: Enchanting recipes, armor kits, scopes, shield spikes, arcanums, Zul'Gurub and Naxxramas shoulder enchants, sharpening stones, weightstones and oils. Filter by slot, profession, permanent or temporary, character level, item level and profession skill ("what I can make"), search by name, stat or material, and sort by cost. Each enchant shows its materials with auction and vendor prices and the total, and whether buying the finished item is cheaper. `/enchants` opens it.

## 1.44.3

- **Compact Minimap:** the clock now draws over the minimap and the addon buttons on its edge, so they no longer cover it.

## 1.44.2

- **Nameplate Threat:** new options to move the percent sideways and up or down, an outline (on by default) so it stays readable, show it everywhere, only in a group or only in dungeons and raids, and hide it below a chosen threat percent. Percents over 100 are shown as 100.

## 1.44.1

- **Quest Nameplates:** the drop chance now sits on the right of the quest objective line the game already shows in a mob's tooltip, instead of repeating the item on a line of its own.

## 1.44.0

Performance update: less memory, less work at login and during play. Nothing should look different.

- **Core:** the hidden and holiday quest lists, the settings search text and the saved player list no longer build big tables at every login; the shared timer and combat log handling create far less garbage.
- **Less memory:** Recipe Sources (about half), Attunements, Professions, Item Uses, Profession Leveling (about a third), What's Training (only your class's trainer data is built), Townsfolk's map index, and Item Tooltips' New Item list keep their data compact and unpack what they need when they need it.
- **Built on first use instead of at login:** Group Finder Filters' panel, the Character Window's tabs, durability bars and item levels, and Expanded Stats' list.
- **Less work during play:** Hide Chat (no more check every frame), Threat Meter (redraws at most 10 times a second), Rotation, Compass Bar, Nameplate Threat, Nameplate Combo Points, friendly nameplates, Buff Timers, Group Buffs, Alt Items' tooltips, Proc Windows, Trinket Menu, Druid Mana Bar, Hide Unit Frames and Hide Damage Meter.
- **Quest Pins and Quest Tracker:** no longer keep every map's quest data for the whole session.
- Data regenerated from today's ForeverDB (a few drop chances and recipe sources changed).

## 1.43.0

- **New module, Nameplate Threat** (off by default): your threat on each enemy as a percent beside its Blizzard nameplate, while you're on its threat list. 100% means you pull it or hold it; gray below the tank, yellow about to pull, orange losing it, red holding it. Text side and size can be changed.

## 1.42.1

- **Hide Elite Border:** rebuilt to do one thing: the target, focus and boss frames show the normal border for elite and rare units. It hides only the dragon over the portrait and swaps an elite or rare border for the normal one; no other art is touched. The per-frame options are gone.

## 1.42.0

- **Loot Rolls:** the roll window shows each player's choice and rolled number as soon as the game's loot history has them, instead of waiting for the chat lines, and settles the roll when the history names the winner.
- **Hide Elite Border:** the quest boss icon and icon ring on the target's portrait are no longer hidden with the dragon, and Forever's own dragon art is matched by name. On the classic-style target frame the elite, rare and rare elite dragon is now swapped for the plain frame.

## 1.41.1

- **Settings:** Gold Farms and Pet Encyclopedia showed a raw text key (like GOLDFARMS_OPEN) as their name while turned off. They show their names again.
- **CurseForge description:** updated with the battleground modules, Gold Farms, Profession Leveling, Twink Helper's brackets up to 59 and Wuber guides, quest drop chances, Quest Items at Auction, and ElvUI/EllesmereUI support.

## 1.41.0

- **New module, Quest Items at Auction** (off by default): a Quest Items category in the auction house lists the items your quests still need that can be traded, how many you're missing (what you hold counts once across quests) and their auction price. Click it to search the auction house for all of them. Needs QuestieDB.
- **Waylaid Crates:** its auction house category now shares the suite's category rows, so it and Quest Items stack instead of covering each other.

## 1.40.0

- **Quest Nameplates:** a mob's tooltip now lists each item it drops that your quests still need, with your progress and its drop chance from that mob (QuestieDB's Wowhead and CMaNGOS drop rates). New option "Drop Chances in Tooltip", on by default; it works even with the quest mob icons off.

## 1.39.0

- **Twink Helper:** talent specs for every class and every talent tree at levels 29, 39, 49 and 59, plus new level 19 specs. damagemeters.com's level 19 and 49 builds were added; the rest are built from Forever's own talent trees around foreverupgrade.com's key PvP talents, and every build is checked against those trees.
- **Twink Helper:** new Wuber tab. Warlocks get a level 20 summoner guide for the Wuber addon (ritual needs, prices, where to stand, staying at 20, Soul Shards, talents, gear, kit, safety and dirty-gold warnings) with your Soul Shard count.
- **Twink Helper:** new Bracket Cap choice "20 (summoner)": the XP guard holds a summoner Warlock at level 20.
- **Twink Helper:** Mages get a Wuber Eats guide on the Wuber tab: why level 60 (rank 7 water and food, 10 per cast), deliveries and fees, portals and teleports, talents, gear and kit.
- **ElvUI and EllesmereUI:** modules now work with them out of the box. Junk Delete shows on ElvUI's loot window; Range Finder and Totem Timers follow their unit frames; Map Windows leaves the map's size to ElvUI's smaller world map; map pins stay inside EllesmereUI's rectangular minimap. Modules that copy one of their features step aside only while that feature is on: XP and rep bar text, Quest XP Bar, Loot Rolls, Totem Timers, Bag Options, Hide Unit Frames, and Movable Windows (EllesmereUI's window mover).
- **Rivals:** Auto Decline steps aside while Leatrix Plus declines duels, Auto Release while Leatrix Plus releases in PvP, and Library while Forever Library Scout runs.
- **Auto Decline:** join requests to your group are declined again (they were missed on this client) and show who asked.
- **Alt Items:** bank items are counted from the right bank tabs (the keyring no longer counts as bank), the reagent bag counts, and characters saved with a spaced realm name are merged.
- **Auto Gossip:** Ctrl+clicking an option in the gossip window remembers it again.
- **Battleground Reputation:** tracks Darkspear Islands (Theramore Expeditionary Force / Darkspear Raiders) and its Mark of Honor.
- **Bug Tracker:** the taint probe no longer errors on protected frames.
- **Console Variables:** popular settings use the names this client has (combat text, world text, nameplate insets and stacking, status text); settings the game no longer has are removed.
- **Attunements:** data updated to the latest ForeverDB; turning the module off stops its background indexing.
- **Bag Options:** bag order and reagent bag no longer store data on the game's bag frames.
- **Action Bar Glow:** the weapon oil/poison glow also checks your off-hand weapon.
- **Auto Vendor:** sells junk first, then repairs with the money it made.
- **Auto Dismount:** standing up no longer shows a movement error.
- **Auto Shot Timer, Auto Weapon Buff, Character Window:** listen only to your own and your pet's events (less work in groups).
- **Combat Logging:** the start announcement uses a raid warning only in a raid, party chat in a party.
- **Required Levels:** no more error when opening the merchant's Buyback tab or with the merchant place turned off.
- **Quest Tracker:** keeping your focused quest and sorting the tracker wait until the world map is closed and you're out of combat, avoiding blocked-action errors.
- **Range Finder:** no errors when the game hides unit or range info; resetting position and size works without reloading the UI.
- **Quest Reputation:** reputation rewards on the map's quest details show in their own box instead of resizing the game's rewards panel (avoids taint).
- **Totem Timers:** totem buttons are rearranged only out of combat; totems dropped in combat move into place when combat ends.
- **Threat Meter:** says "The game hides threat here." instead of an empty list when threat is hidden.
- **Queue Helper:** uses no CPU while you're not queued.
- **Trinket Menu:** listens only to your own casts.
- **Set Bags:** never tries to put set items into quivers, soul bags or other special bags; refused moves aren't counted or retried over and over.
- **What's Training:** trainer data updated from What's Training 12.1.1.
- **Rotation, Stance Keybinds, Settings Backup, Rep Planner, Situation Gear:** removed old code paths for functions this client doesn't have.
- **Group Finder Filters:** no more "secret table" errors in instances; listings whose details the game hides stay in the list.
- **Item Uses, Recipe Sources, Profession Leveling:** data from ForeverDB 2026.12.27 (Item Uses now reads every ForeverDB file).
- **Item Tooltips:** quest lines leave out quests that aren't in the game; quests not shown count into "+N more".
- **Junk Delete:** never deletes items you locked with Item Lock.
- **Item Lock:** locked items are also protected while the trade, mail or auction house window is open.
- **Gathering Tracking:** stops swapping as soon as the game blocks it.
- **Bag Clicks:** no error when a bag addon leaves gaps in its buttons.
- **Feed Pet Button:** feeds the right food even after your bags change in combat.
- **Farm:** counts kills again once the game opens the combat log to addons.
- **Hide Chat:** works right away when turned on, without a reload.
- **Expand LFG Window:** resizes as soon as you turn it on or off.
- **Group Buffs:** no errors where buffs are hidden; updates only for your group's buffs.
- **Flag Carriers:** the target button works on players from other realms.
- **Fishing Cast, Fishing Log, Five Second Rule:** only your own casts are watched; no errors from hidden values.
- **Hide Elite Border:** turning it off puts the elite and rare borders back.
- **Controller Mode:** switches setups when you pick up or put down the controller, not only at login.
- **Gear Score:** no errors in instances where player IDs are hidden.
- **Druid Mana Bar:** updates on every mana tick instead of polling.
- **Map Windows:** opening the World Map in combat no longer gets blocked. The battlefield map's opacity no longer changes the game's own setting; the dark backdrop is only made see-through and still catches clicks. The player arrow and group icon size options are removed (they caused the block).
- **Library Books:** adds the second set of 8 books (Oran Snakewrithe in Undercity / Jennea Cannon in Stormwind) and its milestone quest, and shows each tier's rewards. Two books that aren't on WoW Forever are marked and left out of the totals, route and map.
- **Quest data:** quests WoW Forever really has (library books and their milestones, among others) are no longer kept off the map; updated from the latest Questie lists.
- **Profession Cooldowns:** only looks at crafting casts (and the Salt Shaker), never in combat; lighter.
- **Minimal Status Text:** no errors or extra work when health or power values are hidden in combat.
- **Pet and Minimap Tweaks:** hidden quest areas stay hidden after a zone change or picking another quest.
- **Proc Windows:** shows Execute while your target is under 20% health (when the game lets addons read it).
- **Net Worth:** the backpack tooltip no longer scans your bags on every hover.
- **Nameplate Combo Points:** for druids, points only show in Cat Form or while points are still on the target.
- **Mute Sounds:** mount sound list rebuilt from the current client.

## 1.38.0

- **New module: Gold Farms** (off by default, Loot group). `/goldfarms` lists 118 gold farms for WoW Forever, for every class and spec from level 10 to 60: solo dungeon runs (Zul'Farrak, Maraudon, Dire Maul, Blackrock Depths), mage AoE spots, rogue pockets, hunter and warlock tribute and satyr runs, open-world mobs, mining, herbalism, skinning and fishing routes, professions and services. It opens on your class, spec and level; filter by type and sort by gold per hour. Hover a farm for its route, drops, needs, risks, a tip for your class, a rough gold per hour with its source, and what the key drops sell for right now (Auctionator or the suite's own scan).

## 1.37.0

- **New module: AI Export** (off by default, Combat group). `/aiexport` (or `/aiexport <question>`) shows this character as text to paste into ChatGPT, Claude or another AI assistant: race, class, level and spec, all stats, every equipped item with item level, stats and enchant from the game's tooltip, talents by tree, and professions. It tells the assistant the game is WoW: Forever. Options: item IDs, and gear in your bags as possible swaps.
- **New module: WoWSims Export** (off by default, Combat group). `/wowsims` shows the text the WoWSims Forever simulator imports (Import > Addon): race, level, talents, professions and equipped gear with enchants and random suffixes, in the same format as the WoWSims Exporter addon (MIT). It names the sim page for your spec.

## 1.36.0

- **New module: Pet Encyclopedia** (off by default, Character group). A window of every tameable beast and every pet ability rank, opened with `/pets` (or `/pets <name>` to search). Pick a family to see its ability, damage, armor and health bonuses and diet; search by beast, area, look or ability; show only beasts you can tame at your level, rares, or beasts outside dungeons; sort by level, attack speed or name. The Abilities view lists each rank with its pet level, training point cost (or "not known yet" for the abilities new in Forever) and the beasts that teach it. Hover any row for the details. Data from Petopia's WoW Forever pages: 745 beasts, 18 families, 31 abilities.

## 1.35.0

- **New module: Hunter Pet Tooltip** (off by default, Units group). Point at a beast to see it as a pet: its family, how fast it attacks, whether it's rare, elite or a dungeon boss, its look, the ability ranks it teaches when tamed, Petopia's note on where to find it, the family ability and its damage, armor and health bonuses, what the family eats, and the level you need to tame it. Covers all 745 tameable beasts Petopia lists for WoW Forever, found by NPC ID. Options: show to every class, not just hunters; show the family details.
- **Twink Helper, hunter pets:** the best normal and rare tames now come from Petopia's full beast list (every family and look page), not only its attack speed table.

## 1.34.1

- **Twink Helper, hunter pets: Zephras Isle counts.** Its beasts can be picked for both factions, so a Horde level 29 Bird of Prey is now a Shadowgale Shriekling there. When a picked beast doesn't know its family's ability, the line says which beast teaches it, for example Mine! from a Child of Jai'vhanel in Darkshore.

## 1.34.0

- **Twink Helper, hunter pets: best normal and rare tame at every bracket.** Levels 29, 39, 49 and 59 now show them too, for each faction, like level 19 did. They're picked from Petopia's Forever attack speeds: a beast you can tame by the bracket, the fastest first, then one that already knows the family ability, then the highest level, open world before a dungeon. Rares stay within 15 levels of the bracket. Where your faction has no such beast on its side, the section names the nearest one across the line.

## 1.33.1

- **Twink Helper, hunter pets: Horde tames.** The pet section follows the faction picker. Horde gets its own best normal and rare pets at level 19, for example Deepmoss Venomspitter in Stonetalon and the rare Sri'Skulk in Tirisfal for a Beast Mastery spider. It also gets Horde-side tames where the usual beast lives deep in Alliance land, like a Wildthorn Lurker in Ashenvale for a level 29 spider. Where the Horde side has no teacher, the section says where to go: Dismember from Loch Modan, Mine! from Darkshore.

## 1.33.0

- **Twink Helper, hunter pets: training within your pet's points.** Each pet family now has a training plan for your bracket that fits the pet's training points (level x 5 at full loyalty). In order: its family ability, Bite or Claw, Growl, Great Stamina, Natural Armor, Dash or Dive from 30, Cower, then the resistances with what's left. Each rank shows its pet level and its cost in training points, and the abilities new in Forever say "cost not known yet". Ranks, costs and teacher beasts now come from Petopia's Forever pages.
- **Level 19: the best normal and the best rare tame** for each family the specs use, for example Pygmy Venom Web Spider and Shanda the Spinner for a Beast Mastery spider.
- The taming tips say you can own 3 pets and how to learn a rank faster (turn off the beast's other abilities, fight easy mobs).

## 1.32.0

- **Twink Helper, hunters: a Pet section on the Gear tab.** It shows the pet family for your build's spec (Spider or Crocolisk for Beast Mastery, Crocolisk or Bat for Marksmanship, Bird of Prey or Spider for Survival) and where to tame one for your bracket. It also lists what to train: the highest rank of the family ability, Bite or Claw, Cower and Dash or Dive your pet can use at the bracket, with the beasts that teach each rank, and the pet trainer's ranks. Pet picks and tames come from Forever Battlegrounds; which beast teaches each rank comes from Talents Forever.

## 1.31.0

- **Twink Helper: how to get each item.** Every gear row now starts with marks for the ways you can get the item: **Quest** (a quest reward), **Dungeon** (drops in a dungeon) and **AH** (you can buy it on the Auction House). The tooltip explains each mark. AH means the item doesn't bind on pickup, or it has been seen listed on a realm's Auction House.
- Twink Helper's data build reads every ForeverDB file again. ForeverDB moved its item binding data into a new file, so the "(bind on pickup)" note on crafted gear had stopped appearing.

## 1.30.4

- **Twink Helper, level 19 hunter:** three new builds from Forever Twinking's guide, each with gear and talents:
  - Marksmanship Max DPS: Segmented Spider Leg and Venomstrike, 171.8 damage per second.
  - Beast Mastery Max DPS: Segmented Spider Leg and Venomstrike, 166.5 damage per second.
  - Survival Max DPS: Twisted Chanter's Staff and Lil Timmy's Peashooter, 137.3 damage per second.

## 1.30.3

- **Twink Helper, level 19 hunter:** updated from Forever Twinking's guide.
  - Beast Mastery, Marksmanship and Survival Utility now all come with their talent builds.
  - Ranged weapons take Sniper Scope instead of Accurate Scope.
  - Chests use Greater Stats. Beast Mastery and Survival keep Major Stamina on the Alliance side.
  - Furbolg Medicine Pouch is listed for Alliance only: the Horde builds use a staff.
  - New damage numbers: Beast Mastery 135.0, Marksmanship 135.8, Survival 101.9 per second.

## 1.30.2

- **Twink Helper, level 19 Protection paladin:** updated from Forever Twinking's guide (simulated 24 December 2026).
  - Protection Utility, Prot SP and Flag Carrier now come with their talent builds.
  - Prot SP's chest enchant is Greater Stats; Protection Utility's Horde neck gets Spell Power.
  - Flag Carrier's neck is Tarnished Locket with Deflection (Alliance) or Erudite's Amulet (Horde).
  - New damage numbers: Protection Utility 57.1, Prot SP 51.8 per second.

## 1.30.1

- **Group Finder Filters: collapsible Groups and Players.** The suite's list is split into a Groups and a Players section, your own listing on top. Click a section's header (with its count) to fold it away or open it again; folded sections stay folded. With this on, the suite's list is shown even without a filter. Turn it off with **Collapsible Groups and Players**.

## 1.30.0

- **New module, Mail Characters (Items › Vendors):** beside the Send Mail tab, a list of your own characters of your faction, in their class colors, highest level first. Click one to address the letter with their full name (on Forever characters share first names, so "Alt-Main", not "Alt"). An option also lists your characters of the other faction, marked, though the game doesn't deliver mail between factions.
- **Your character list now saves each character's full name and faction** when you log in or out. A character shows up in Mail Characters once you've logged into it with this version.

## 1.29.1

- **Data from ForeverDB 2026.12.23 and today's client hotfixes:** Twink Helper's drop chances, Recipe Sources, Item Uses and the Attunements guide's quests. ForeverDB now marks more quests as class-only, so each class has about 13 more class quests in the Attunements guide, such as the warriors' Conqueror's Spaulders.

## 1.29.0

New battleground modules, under Units › Battlegrounds:

- **Battleground Timers:** a small panel in battlegrounds. While you're dead, the time to the spirit healer's next resurrection. The time left on each base, tower or graveyard being captured, in the color of the side taking it: read from the battleground's messages, using the map's own timer when it has one, and learning the real capture time from each capture that goes through. When the Warsong Gulch flags come back after a capture. In Arathi Basin, who wins at the current pace, how soon and with what score, from the bases and resources at the top of the screen; the resource rates are learned as you play.
- **Flag Carriers:** Warsong Gulch flag carriers in their class color, with their health when the game shows them to you. Click a name to target the carrier. During combat the name updates at once, but the click follows the new carrier only after combat, a rule of the game.
- **Queue Helper:** your battleground queues on screen with the time waited, the game's estimate and your own usual wait (the median of your last 10 waits there). When one is ready: a sound that plays even with game sounds off, the taskbar icon flashing, and a countdown to enter, with a warning sound shortly before the invite runs out.
- **Battleground Reputation: honor.** Each match now records the honor and honorable kills it gave. The window shows honor per hour under each battleground's reputation per hour, and the recent matches show their honor.

## 1.28.1

- **Battleground Reputation: rep per battleground.** The window has a new "Rep per Battleground" section: reputation per hour in each battleground, best first, with matches played, matches won and the average per match.
- **Battleground Reputation: the right battleground name.** Matches are saved under the battleground's own name. Before, they were saved under the zone you queued from (for example "Orgrimmar"), because the zone text hadn't changed yet while the battleground loaded. Older matches are named by the battleground faction that gained reputation, or "Unknown battleground" if none did.

## 1.28.0

- **Group Finder Filters: only the matching listings.** While a filter is on, the suite's own list covers the Group Finder's list and shows only the listings that match, in the game's order. Each row shows the leader, the activity, the roles (a group's against what it wants, a player's offered roles) and the comment. It has a whisper button and, for players you can invite, an invite button. Pointing at a row shows the game's own listing tooltip. The game's list is never changed, so its buttons keep working. Turn it off with **Show Only Matching** to go back to dimming.
- **Group Finder Filters: safer whispers.** Alt-click and the whisper button now type "/w Name" into the chat box instead of setting its whisper target, which could break later whispers.

## 1.27.0

- **New: Quick Fix** (System). `/fix` opens a menu of fixes; `/fix camera`, `graphics`, `windows`, `cursor`, `combatlog` or `chat` runs one: stuck camera, missing or green textures (graphics restart), windows that won't close, an item stuck on the cursor, a frozen combat log, and resetting the chat windows (asks first).
- **New: Mute Sounds** (System). Pet sounds (the game's setting), mount sounds (466 files from the client's mount data, creature sounds only) and crafting sounds, each on its own. Undone when turned off.
- **New: Settings Backup** (Interface, next to Action Bar Saver). `/backup` saves key bindings, macros and chat windows (chat types, channels, font size, colour); restore all or one part, on any character. Keeps the newest 10 for the account. Restoring never deletes.
- **Talent Planner: Learn Plan.** A button on the talent window (and in the plan menu) spends your unspent points on the plan's next talents in order and applies them, e.g. after a respec. Stops and says where if your talents differ from the plan.
- **Chat Tweaks: Never Save Chat.** Keeps the game's chat log file (/chatlog) off and saves no chat history.

## 1.26.2

Checked every game function the suite calls against a dump of the Forever client's functions. Where a module only used an old function the client no longer has, it now uses the current one first and keeps the old one as a fallback:

- **Twink Helper:** the Talents tab shows your own talent ranks again (read from the talent tree).
- **Buff Reminders:** the pet happiness and unspent talent point reminders work again.
- **Feed Pet Button:** the happiness ring and the tooltip's happiness and diet lines work again.
- **Better Stats:** the repair cost line shows again.
- **Threat Meter:** reads your spec's role again.
- **Attunements:** reads profession ranks from the skill list again.
- **Local Time:** raid lockout tooltips in the calendar can't error when the dungeon name function is missing.
- **Group Finder Filters:** `/lfgfilter` opens the Group Finder even without the old toggle function.
- **Farm:** can't error if the combat log function is missing.

## 1.26.1

- **Twink Helper, level 19 paladin:** updated to Mocha's newest guide. A new "Ret Spell Power" set (Crusader's crafted chain, Feyscale Cloak, Dark Ritual Leggings); the old Ret set is now "Ret Strength / AP". Holy lists Gold-plated Buckler and Redbeard Crest as shields and Taskmaster Axe for more healing; flag carriers use Trogg Scepter or Goblin Hammer. Enchants are listed by name, the quest route and professions have the new pieces, and a level 19 class note sums up the paladin.

## 1.26.0

- **Twink Helper, paladin at levels 29 and 39:** two new battleground lists per level, "Retribution Battleground (datamined)" and "Holy Battleground Healer (datamined)". They pick the best item each faction can get in every slot from atlas1000's loot lists, scored with WoWSims Forever's item stats: Retribution for a slow two-hander with Seal of Command, Holy for Stamina, healing and mana with a one-hander and shield. Drops from monsters of any level count; Naxxramas, which isn't open, doesn't.

## 1.25.4

- **Professions window: fixed "C stack overflow" and the half-built recipe view.** Recipe Sources hooked the recipe form again on every profession list update, each time with a new function, so the game's function got one more layer per update until its stack ran out. It now hooks once.
- **Hooks in every module are kept to one per line of code:** asking again from the same line only swaps the function that runs, so this can't build up anywhere else.

## 1.25.3

- **Professions: the recipe header no longer goes blank.** When the game's own list came up empty under a search or filter, it cleared the recipe form while the suite's list still showed recipes; the first one is now picked again.

## 1.25.2

- **Professions: no more "There are no results" over a list that has recipes.** With a filter or search on, the game set that text from its own list after the suite's list took over; it now follows the list on screen.

## 1.25.1

- **Twink Helper, level 29 Discipline list:** checked against drops from monsters of any level. Nothing changes: the only better item, Glacial Mantle, drops from Grobbulus in Naxxramas, which isn't open. The list says so.

## 1.25.0

- **New module, Profession Leveling** (`/skillup`, Character › Professions): the cheapest way to level Tailoring, Alchemy, Blacksmithing, Leatherworking, Engineering, Enchanting, Cooking or First Aid, from your skill to its cap or from 1 to 300. For each skill point it takes the recipe with the lowest expected cost per skill-up: materials at auction or vendor prices, less what the craft sells back for, divided by the chance of a skill-up. It lists each step with how many to craft, its materials, what the crafts sell for and the cost, and says how much selling the crafts saves. Recipes come with the profession, from trainers, from vendor patterns or, optionally, from patterns at auction; recipes you already know always count. The data covers 2,463 recipes from ForeverDB and the game's own reagent tables.

## 1.24.0

- **Twink Helper, level 29 priest:** a new Discipline Battleground Healer gear list, datamined from atlas1000's loot lists with WoWSims Forever's item stats. It's the best item a level 29 can get in each slot, scored for battlegrounds (Stamina first).
- **Waylaid Crates, best buy per bracket:** the window names the cheapest writ in each writ tier (with the level it needs) and the cheapest crate in each crate tier.
- **Waylaid Crates, compact tooltip:** a crate's tooltip puts Favor and cashback on one line, each way to fill it on one line with what you have and its price, and the cost per Favor with the best crate on one line. A writ's tooltip puts what you have next to what it wants.

## 1.23.0

- **Twink Helper, level 19 priest:** Bloody Apron is now the chest choice for more health, with a note on what it trades against Filigreed Pristine Gown. Enchants are listed by name, and the head and legs enchant is Lesser Arcane Amalgamation.
- **Twink Helper, level 19 consumables:** added Frog Leg Stew, Discombobulator Ray, Lesser Frenzy Potion, Shadow Protection Potion, Minor Magic Resistance Potion, Elixir of Minor Fortitude, Magic Dust and, for Horde, Really Sticky Glue. Strong Anti-Venom replaces Anti-Venom. Items used on an enemy no longer count as buffs on you.

## 1.22.5

- **Twink Helper: the window's tabs no longer overlap.** They were placed for the old tab art, which overlaps by design; they now sit side by side, and get narrower when the window is too narrow for all nine.

## 1.22.4

- **Action Bar Saver places spells again.** It used the game's old spell pickup function, which this client doesn't have, so no spell could be put on a bar: not by the Fury preset, and not when your bars came back after a spec change. It now uses the client's current one, and picks spells up by name, so you get your highest rank.
- **The Fury preset works with Action Bar Saver off.** It turns the module on first (it needs the module's saved data for Undo) and says so in chat.

## 1.22.3

- **Action Bar Saver: the Fury Warrior preset uses your keys and macros.** The bottom-left bar (the main bar's keys with Shift) now holds Death Wish, your RECK macro, your CLEAVE macro, Battle Stance, Berserker Stance, Berserker Rage, Sweeping Strikes, Pummel, Piercing Howl, your racial, your VRUSH macro and your CHARGE macro. A macro you don't have falls back to its spell (Recklessness, Cleave, Charge).
- **Action Bar Saver saves action bars 6, 7 and 8 too.** Before, only the first 120 slots were saved and restored, so those bars were left out. The preset leaves them alone.

## 1.22.2

- **Rotation, Fury: Death Wish waits for the execute phase.** It now comes up when the target drops under 20%, followed by Recklessness, as Marrow's Fury compendium recommends (+7.7% over using neither). Before, it came up whenever it was ready.

## 1.22.1

- **Rotation, Fury: Heroic Strike in the execute phase.** Under 20% it now comes up at 60+ rage while Bloodthirst and Whirlwind are on cooldown, as both the WoWSims chart and Marrow's Fury compendium say. Before, it never showed under 20%.

## 1.22.0

- **Rotation: Fury follows WoWSims Forever's Fury preset** (its rotation as of 18 Dec), with Forever's own spells:
  - **Order:** Sunder Armor to 5, Death Wish, Recklessness in the execute phase, Overpower when it procs at 40 rage or less, Spearing Strike, Whirlwind, Execute, Bloodthirst, Rend, back to Berserker Stance, Hamstring with Windfury Totem, Reckless Swings, Berserker Rage with its talent, Battle Shout with 10 s or less left. Whirlwind comes before Execute, as WoWSims changed on 18 Dec.
  - **Stance swaps:** a step cast from Battle Stance shows as "Battle Stance, then Overpower" while you're in Berserker Stance.
  - **Fillers wait:** Spearing Strike, Rend, Hamstring, Berserker Rage and Battle Shout only come up while Bloodthirst and Whirlwind are a global cooldown or more away, so they never delay them.
  - **Off the global cooldown:** Heroic Strike (40+ rage above 20%), Bloodrage (under 90 rage) and Blood Fury or Berserking glow blue beside the step to press.
- **Action Bar Saver: Fury Warrior preset.** Puts the Fury rotation on your bars: the same 12 buttons on the main bar in no stance, Battle Stance and Berserker Stance, so a swap moves nothing, and cooldowns, stances and utility on the bottom-left bar. Your bars are saved first: Undo puts them back. In the module's settings, or `/barsaver fury` and `/barsaver undo`.

## 1.21.0

- **New module: Range Text.** A line of text that says whether your target is in melee range, in your ranged weapon's range or too close to shoot, and how far away it is.
  - **Yards:** the game gives addons no exact distance, so it shows a band such as 13–23 yd. With DBM loaded it asks DBM; without it, it uses the same item checks DBM measured on Forever.
  - **Range check, like DBM's /range:** `/yards 10` shows in green or red whether your target is within 10 yards; `/yards` alone turns it off. A distance without its own check goes up to the next one (10 becomes 13), as in DBM.
  - Options: hide the yards, skip friendly targets, show it only in combat. Place it in Layout Mode. It's off by default: turn it on under Combat in the settings.

## 1.20.0

- **New module: Gear Score.** Other players' Gear Score and average item level, to check people for a raid.
  - **In player tooltips:** pointing at a player close by inspects them, and the score appears in their tooltip.
  - **For your whole group:** `/gs` opens a list of your party or raid, best score first, with each player's item level and when they were checked. Out of combat, members are inspected one by one as they come close; Inspect Again checks everyone again.
  - **In the Group Finder:** each listing shows the remembered score of its player or leader.
  - Scores are remembered by name, so a player you checked once still shows later; scores older than 60 days are forgotten. The game only lets an addon inspect a player within about 28 yards, so someone who was never close by has no score.
  - The score uses GearScoreLite's formula, the one most Gear Score addons use. It's off by default: turn it on under Combat in the settings.

## 1.19.5

- **Trinket Menu shows no tooltips at all.** The two buttons with your worn trinkets no longer open one either, and the Tooltips option is gone.

## 1.19.4

- **Trinket Menu: no tooltips in the menu of bag trinkets.** Pointing at a trinket there no longer opens a tooltip over the menu. The Tooltips option now only covers the two buttons with your worn trinkets.

## 1.19.3

- **Trinket Menu puts trinkets on again:** picking a trinket from the menu, a queued trinket after combat and the automatic rotation did nothing, because this game client has no equip-by-name function for addons. The trinket is now moved with the cursor, as ForeverTrinketMenu does: from your bags, or from the other trinket slot. The trinket it replaces goes into the bag slot the new one came from.

## 1.19.2

- **No change in game.** Releases no longer rewrite the version in all 161 TOC files: each now says `@project-version@` and the release packager fills in the tag. A copy taken straight from the repository shows its version as "dev".

## 1.19.1

- **Battleground Reputation, readable again:** the window's title, summary, Marks of Honor and Recent Matches lines were drawn under its own background and looked faded. They're on top now, and the notes under each bar are a lighter grey.
- **The same fix for other windows** with that background: Combat Logging, Performance, Sell or Keep, Waylaid Crates and What's Training had the same faded text.

## 1.19.0

- **Works with atlas1000:** the loot browser now shows what the suite knows on its item rows: a mark on items on your Wishlist (Ctrl-right-click adds or removes them), which of your other characters carries an item (Alt Items), and the green arrow on upgrades (Upgrade Arrows). Its minimap button goes into the suite's minimap drawer like any other.
- **For addon authors:** the public API (`MyForeverSuiteAPI.v1`) gained `GetItemHolders` (Alt Items), `IsOnWishlist`, `AddToWishlist` and `RemoveFromWishlist`, and the `WISHLIST_CHANGED` event.

## 1.18.1

- **Twink Helper, moving from ForeverTwink:** the copy of ForeverTwink's roster, cap, battleground record and XP log now actually happens. ForeverTwink keeps Twink Helper off while it runs, so the suite saves a copy of its data then, and Twink Helper takes it in once you turn ForeverTwink off.

## 1.18.0

- **Twink Helper now does everything ForeverTwink did:** its data, guide window and logic moved into the suite, so the ForeverTwink addon can be turned off. /twink opens the guide.
  - **Guide tabs:** Twink (your cap, hit, races, XP rules, hotfixes, recent XP gains), Gear (every build for levels 19 to 59 from forevertwinking.com, Mocha's guide, foreverbattlegrounds.com and foreverupgrade.com, marked with what you have equipped, in your bags or on an alt, plus a shopping list), Talents (PvP specs and the level 19 builds against your own ranks), Enchants, Consumables, Legacy, PvP (rank progress, reputation goals, the Warsong Gulch playbook, macros), Roster and Prep.
  - **New: Consumables tab** for levels 19, 29 and 39: the kit for your class, how many you carry, and what stacks: potions share one cooldown, one oil or stone per weapon, one bandage a minute, and which elixirs change the same thing and don't stack. Worked out from the game's own spell data.
  - **XP guard:** asks before a quest turn-in at your cap, alerts on any XP gained there, shows the quest's XP on the quest window, warns on monsters, items and buffs that give XP, and as the bar fills.
  - **Battlegrounds:** records your wins and losses for the Rank Point estimate.
  - **Moving from ForeverTwink:** each character's roster, cap, battleground record and XP log are copied in once.
  - Not carried over: ForeverTwink's floating XP widget and minimap button. XP Bar Text's twink cap and the suite's own button do the same.
- **XP Bar Text** and **Reputation Bar Text** read the twink cap and reputation goals from Twink Helper instead of ForeverTwink.

## 1.17.0

- **Waylaid Crates, best buy:** the auction house panel now opens with the cheapest reputation you can buy right now, in green: the best writ, or Forged Delivery Receipts from the best crate.
  - **Writs are priced with the writ itself:** a Craftsman's Writ costs its own auction price plus the goods it wants. A writ that isn't listed (and isn't in your bags) has no price and drops to the bottom, so the top of the list is always something you can buy. The Scan button now prices the writs too.
  - **What you have is free:** a writ or crate in your bags, and goods in your bags and bank, aren't counted again; only what you'd still have to buy is. A crate's cheapest fill is picked the same way.
  - Writ rows and tooltips show the writ's price (or "in your bags" / "not listed") and how many of the goods you'd buy. Clicking a writ row searches for the writ and its goods.

## 1.16.2

- **Quest XP Bar, finished quests only:** the bar and its tooltip now show only the XP of quests you can turn in right now. The faint segment for unfinished quests and its option (Show Unfinished Quests) are gone.

## 1.16.1

- **Quest XP Bar, filled in order:** the bar now fills one part after the other, each at full height and to scale: your XP (blue), then your rested XP (yellow), then your quest XP (purple, fainter for unfinished quests). What doesn't fit before the end of the bar is cut off; the label and tooltip still give the full amount.
  - Rested XP is now a solid yellow instead of see-through.
  - The Quest XP Below Rested XP option is gone: the quest XP no longer shares space with the rested XP.
- **XP Bar Text:** its own purple quest fill (used when Quest XP Bar is off) also starts after the rested XP, at full height.

## 1.16.0

- **Quest XP Bar, easier to read:** each part of the experience bar has its own color: your XP **blue**, rested XP **yellow**, quest XP **purple** (fainter for quests you haven't finished).
  - **Quest XP below rested XP:** the quest XP fills the lower half of the bar, so the rested XP stays visible above it instead of being covered.
  - **Marks:** thin lines show where your XP ends and where your finished quests would take you.
  - New options: Color the Bar, Quest XP Below Rested XP and Mark Where Your XP Ends, all on by default. Near a twink cap, XP Bar Text's orange or red warning still colors the bar.
- **XP Bar Text:** the text uses the same colors: XP blue, rested yellow, quests purple (green once turning them in would level you). Its own quest fill, used when Quest XP Bar is off, is purple and in the lower half too.
- **Twink Helper, levels 29 and 39:**
  - **More gear builds:** foreverupgrade.com's optimizer outfit for every spec, with Alliance and Horde items and enchants.
  - **PvP talent specs:** under the gear, a full PvP talent build for your class (damagemeters.com, Dec 17 game data; every talent checked against Forever's own talent trees).
  - **Class notes for 29:** a short note on how the class does in the bracket, from a pre-launch WoW Forever forum post (theory, not tested yet).

## 1.15.2

- **Twink Helper, gear builds updated:**
  - **Level 39:** a new Hunter build, Beast Mastery Utility, from forevertwinking.com's hand-picked list (two Nordic Longshanks, Bow of Searing Arrows, Explosive Arrows). The other level 29 and 39 builds were checked against foreverbattlegrounds.com and are still current; forevertwinking.com has no hand-picked level 29 lists yet.
  - **Levels 49 and 59:** foreverbattlegrounds.com redid its lists on the newest game client (Dec 17 hotfixes): new level 49 trinkets for most classes, and new Hunter, Paladin, Rogue, Shaman and caster pieces at 59.

## 1.15.1

- **Profession Cooldowns:** back to counting only cooldowns of 3 hours or more.

## 1.15.0

- **Quest Tracker: quest item buttons.** Each quest in the list with an item you use for it gets a button beside its title, on the side of the list facing the middle of the screen. It shows the item's count and cooldown, and its tooltip names the quest.
  - **Items:** the quest log's own quest item, an item a quest objective has you use, or a usable quest item in your bags for that quest.
  - **In combat:** the buttons keep working but can't move (the game doesn't allow it), so they line up again when combat ends.
  - **On by default;** turn it off with the new Quest Item Buttons option. The game needs a full restart once for this version.

## 1.14.4

- **Profession Cooldowns:** every recipe cooldown longer than 5 minutes counts now (it was 3 hours), from your casts and from the profession window.

## 1.14.3

- **Profession Cooldowns:**
  - Recipes that share one cooldown (on WoW Forever there can be hundreds) are saved and announced once, not once per recipe.
  - Only your own professions and recipes you've learned count; another player's linked profession and recipes you haven't learned are skipped.
  - Cooldowns shorter than 3 hours aren't saved from the profession window.
  - Ended cooldowns are dropped a few days after they were announced. Existing saves shrink the next time the module checks.

## 1.14.2

- **Less memory:** Recipe Sources and Item Uses keep each repeated list once instead of thousands of copies, about 1 MB less with both on.
- **Minimap quest pins:** the zone's pins are only sorted again when they change, not on every frame while you move.

## 1.14.1

- **Loot Rolls:** the roll window sits on the game windows' layer instead of above all of them.
  A new roll brings it to the front, and clicking your bags or another window brings that one
  forward, so it no longer covers your bags.

## 1.14.0

- **ElvUI and EllesmereUI:** modules step aside only for the parts of ElvUI or EllesmereUI that
  are on, read from their own settings: action bars, unit frames, party frames, nameplates, chat,
  minimap, tooltips, buffs, data bars, quest tracker, and EllesmereUI's Forever Essentials and
  Quality of Life features (flight timer, map reveal, threat meter, loot rolls, /way and more).
  Item marks, tooltips and quest help keep working alongside them.
- **Bags:** ElvUI, EllesmereUI and AdiBags bags are supported like Baganator and Bagnon: item
  levels, marks, tints and every other bag module find their slots.
- **Disenchant Button:** with a bag addon it sits just above the bag window's corner, clear of
  the addon's own buttons.
- **Action bars:** Action Bar Glow, Spell Ranks, Auto Weapon Buff, Macros and Short Keybinds find
  the buttons of ElvUI, EllesmereUI, Bartender4 and Dominos.
- **Nameplates:** with ElvUI, EllesmereUI, Plater or another nameplate addon, Quest Nameplates'
  icons go on that addon's plates.
- **Quest Nameplates:** switches for NPC and enemy nameplates, with a notice when one is off:
  quest givers only get their icon when the game shows NPC nameplates.
- Shadowed Unit Frames, PitBull4 and Kaliel's Tracker are recognized too.
## 1.13.2

- **Quest Tracker:** the game's quest tracker no longer gets blocked in combat. "At Login" now
  folds the suite's quest list only; collapsing the game's own tracker from an addon tainted it
  for the whole session.
- **Map Window:** opening the map in combat no longer gets its pins blocked. "Follow Zone
  Changes" is gone: switching the open map from an addon tainted it, and the map already opens
  on your zone.
- **Map pins:** refreshing the suite's map pins redraws only the suite's own pins, not the
  game's.
## 1.13.1

- **Rotation:** no more errors in combat when the game hides your Rage, Energy or combo points.
  Steps that need them wait until they can be read.
- **Party Frames** and **Professions** show their own names in the settings again.

## 1.13.0

First public release, on CurseForge and GitHub.

- **155 modules** for the interface, quests, map, items, chat, your character and automation.
  See MODULES.md in the repository for the full list.
- **Only what you use is loaded:** a module that's off isn't loaded at all, not even when you open
  the settings.
- **Quests without Questie running:** quest pins, nameplate quest marks, Quest Lines and Rep
  Planner hide quests you've finished or moved past, holiday quests outside their holiday and
  quests that aren't in the game. Only the QuestieDB addon is needed.
- **New modules:** Quest Lines, Secrets and World Events, Library Books, Farm, Rotation,
  Situation Gear, Action Bar Saver, Auto Shot Timer, Feed Pet Button and Group Buffs.
- **Fixes:** panels beside the auction house no longer overlap, minimap buttons in the drawer are
  no longer dimmed, and suite windows no longer sit above the game's own windows.
