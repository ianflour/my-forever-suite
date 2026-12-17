local _, ns = ...
-- Ways to raise each faction that aren't quests in QuestieDB (kills, item turn-ins, raids,
-- battlegrounds, writs), from community guides read on 2026-12-13 (patch 1.60.1). Quests come
-- from QuestieDB in the game. Texts are kept in English like the guides; numbers are the guides'
-- base reputation, before Diplomat (+2% a rank) or racial bonuses.
--
-- Each method: kind ("kill", "turnin", "raid", "battleground", "writ", "quests", "other"),
-- text, amount (rep each time, when a guide gives one), item and per (items a turn-in takes),
-- cap (the standing it stops at: 5 Friendly, 6 Honored, 7 Revered, 8 Exalted), side
-- ("Alliance" / "Horde" when only one side gets it), unsure (true when the guides disagree or
-- call it unconfirmed), src (which guides said it).
local module = ns.modules.RepPlanner
local internal = module.internal
local FRIENDLY, HONORED = 5, 6

internal.SOURCES = {
CC = { "Conquest Capped", "conquestcapped.com/guides/wow-forever/wow-forever-reputations", "13 Dec 2026" },
ZK = { "Zockify", "zockify.com/forever/reputation", "9 Dec 2026" },
WM = { "Warcraft Maps", "warcraftmaps.com/guides/reputation-farming", "11 Dec 2026, patch 1.60.1" },
BT = { "Byte Tavern", "bytetavern.com/wow-forever-hyjal-reputation-guide", "10 Dec 2026" },
SC = { "Skycoach", "skycoach.gg/blog/wow-forever/articles/watchers-reputation-guide", "9 Dec 2026" },
LP = { "Leprestore", "leprestore.com/guides/world-of-warcraft-forever/wow-forever-supply-faction-reputation-guide",
"8 Dec 2026" },
}

local writs = {
{ kind = "quests", text = "Shipping Label: 2,000 reputation and 50 Favor, once per character.", amount = 2000,
src = "LP" },
{ kind = "quests", text = "You're Hired!: 3,000 reputation for stocking 3 Waylaid Crates, once.", amount = 3000,
src = "LP" },
{ kind = "quests", text = "Special Deliveries: 4,000 reputation for 3 fulfilled Craftsman's Writs, once.",
amount = 4000, src = "LP" },
{ kind = "writ", text = "Craftsman's Writs, each one once (daily before 8 Dec): Journeyman (level 10) 175, "
.. "Expert (20) 225, Artisan (35) 300. Older guides' 75/125/200 are out of date.", src = "LP" },
{ kind = "turnin", text = "From Friendly: buy a Forged Delivery Receipt for 15 Favor, use it on an empty "
.. "Waylaid Crate, and turn the Notarized Shipping Container in.", amount = 50, src = "ZK, LP" },
{ kind = "other", text = "Filled crates give Favor, not reputation.", src = "ZK, WM, LP" },
}
local runecloth = function(npc, where)
return { kind = "turnin", item = "Runecloth", per = 20, amount = 50,
text = "After the first cloth donations to " .. npc .. " (" .. where .. "), repeat Additional Runecloth.",
src = "ZK" }
end
local motes = { kind = "turnin", item = "Mote of Unstable Magic", per = 5, amount = 150, cap = HONORED,
text = "From level 48: More Unstable Magic (the motes are soulbound).", src = "ZK" }

internal.METHODS = {
-- The Watchers
[2819] = {
{ kind = "raid", text = "Barrow Deeps trash: 5 to 40 a kill.", cap = FRIENDLY, src = "BT" },
{ kind = "raid", text = "Barrow Deeps bosses: 770 each (one guide; another says boss reputation isn't confirmed).",
amount = 770, unsure = true, src = "BT; SC disagrees" },
{ kind = "turnin", item = "Unsullied Owl Statuette", per = 1, amount = 1500,
text = "Drops from Barrow Deeps trash and starts a level 60 quest (turned in to Thera Duskwhisper, per one "
.. "guide). Whether it repeats isn't confirmed.", unsure = true, src = "ZK, BT, SC" },
{ kind = "other", text = "Honored opens the Vord'anaar section (Brooch of the Wardens).", src = "BT, CC" },
},
-- Guardians of Hyjal
[2765] = {
{ kind = "quests", text = "The Mount Hyjal chain from Ketharas (level 57-60): 650 in all.", amount = 650, src = "BT" },
{ kind = "raid", text = "The Gods of the Summit, inside Hyjal Summit: 200 (and 200 Cenarion Circle).", amount = 200,
src = "BT" },
{ kind = "other", text = "No repeatable source known yet, so Revered (Rousing Seed Pod) may be out of reach for now.",
unsure = true, src = "BT, ZK" },
},
-- Barkskin Burrow
[2747] = {
{ kind = "quests", text = "Barkskin quest chain from Brerufa (south-west Mount Hyjal, level 54-58): about 5,450 "
.. "in all, starting from Hostile.", amount = 5450, src = "BT" },
{ kind = "turnin", item = "Deadwood Tribal Beads", per = 8, amount = 150,
text = "Beads for Brerufa. The beads drop from Deadwood Den furbolgs (about half the kills). Players report it "
.. "works up to Exalted; one guide calls that unconfirmed.", src = "ZK, BT" },
},
-- Nightclaw Druids
[2758] = {
{ kind = "quests", text = "The Nightclaw quests in the Shadowgale Forest, Zephras Isle.", src = "ZK" },
{ kind = "turnin", item = "Al'Aketh Ear", text = "More Al'Aketh Ears, repeatable (no amount given; another guide "
.. "calls them cultist ears).", unsure = true, src = "ZK, CC" },
},
[2778] = { { kind = "quests", text = "Windshaper quests on Zephras Isle.", src = "ZK" },
runecloth("Oura Stormspinner", "Mulgore") },
[2779] = { { kind = "quests", text = "High Order quests on Zephras Isle.", src = "ZK" },
runecloth("Belanaa Windveil", "Dalaran") },
-- Kirin Tor, Earthen Ring
[2740] = { { kind = "quests", text = "Kirin Tor quests in Dalaran, and dungeon quests from its mages.", src = "ZK" },
motes, { kind = "other", text = "Horde no longer gain it (fixed 16 October).", src = "WM" } },
[2787] = { { kind = "quests", text = "Earthen Ring quests, Blackfathom Deeps quests among them.", src = "ZK" }, motes,
{ kind = "other", text = "One update says it's capped at 12,500 in the live game.", unsure = true, src = "search" } },
-- Riverglades
[2782] = { { kind = "quests", text = "Bolder'ok quests, the Bloodmaster's Ring questline among them. One guide says "
.. "the Riverglades factions only reach Friendly.", unsure = true, src = "ZK, CC" } },
[2826] = { { kind = "quests", text = "Brotherhood quests around Sunnyglade. One guide says it only reaches Friendly.",
unsure = true, src = "ZK, CC" } },
[2827] = { { kind = "quests", text = "Quests around Powderfuse Port. It shares Steamwheedle Cartel reputation.",
src = "ZK" } },
-- Supply factions
[2586] = writs,
[2587] = writs,
-- Darkspear Islands
[2798] = { { kind = "battleground", text = "Darkspear Islands: victory quests and Mark of Honor turn-ins.",
src = "ZK" } },
[2799] = { { kind = "battleground", text = "Darkspear Islands: victory quests and Mark of Honor turn-ins.",
src = "ZK" } },
-- Classic factions
[529] = { { kind = "kill", text = "Undead in the Plaguelands and their dungeons; Scourgestones (Minion's, Invader's, "
.. "Corruptor's) turned in, with an Argent Dawn Commission worn.", src = "ZK, WM" } },
[576] = { { kind = "kill", text = "Deadwood (Felwood) and Winterfall (Winterspring) furbolgs, and their beads and "
.. "feathers turned in.", src = "ZK, WM" } },
[59] = { { kind = "turnin", text = "Thorium Point turn-ins: Dark Iron Residue, then Molten Core materials (guides "
.. "differ on the exact items).", unsure = true, src = "WM, CC" } },
[609] = { { kind = "quests", text = "Cenarion quests in Silithus and Moonglade. Encrypted Twilight Texts: one guide "
.. "says turned off, another says they go to Exalted.", unsure = true, src = "ZK, CC" },
{ kind = "raid", text = "Ve'han's Fall (150) and The Gods of the Summit (200) also give Cenarion Circle.",
src = "BT" } },
[270] = { { kind = "raid", text = "Zul'Gurub kills, coins and bijous (the Classic route; not confirmed for Forever).",
unsure = true, src = "ZK" } },
[910] = { { kind = "raid", text = "Ahn'Qiraj raids and turn-ins (the Classic route; not confirmed for Forever).",
unsure = true, src = "ZK" } },
[749] = { { kind = "kill", text = "Elementals and Molten Core (the Classic route; not confirmed for Forever).",
unsure = true, src = "ZK" } },
[589] = { { kind = "quests", text = "Repeatable quests from Rivern Frostwind, Winterspring: about 840 to Exalted.",
side = "Alliance", src = "ZK, CC" } },
[630] = { { kind = "turnin", text = "Ravasaur Provisions for Mor'vek (from level 58): 5 Diemetradon and 5 "
.. "Pterrordax Meat.", amount = 50, side = "Horde", src = "ZK" } },
[730] = { { kind = "battleground", text = "Alterac Valley: kill enemy NPCs, hold graveyards and mines, turn in. "
.. "Long matches give bonus reputation.", src = "ZK" } },
[729] = { { kind = "battleground", text = "Alterac Valley: kill enemy NPCs, hold graveyards and mines, turn in. "
.. "Long matches give bonus reputation.", src = "ZK" } },
[890] = { { kind = "battleground", text = "Warsong Gulch: flags, quests and Mark of Honor turn-ins; one guide adds two "
.. "1,000 daily quests in Ashenvale.", unsure = true, src = "ZK, CC" } },
[889] = { { kind = "battleground", text = "Warsong Gulch: flags, quests and Mark of Honor turn-ins; one guide adds two "
.. "1,000 daily quests in Ashenvale.", unsure = true, src = "ZK, CC" } },
[509] = { { kind = "battleground", text = "Arathi Basin: hold bases, quests and Mark of Honor turn-ins.", src = "ZK" } },
[510] = { { kind = "battleground", text = "Arathi Basin: hold bases, quests and Mark of Honor turn-ins.", src = "ZK" } },
[92] = { { kind = "kill", text = "Kill Magram centaurs, do Gelkis quests, turn in Carved Centaur Totems. Lowers "
.. "Magram standing.", src = "ZK" } },
[93] = { { kind = "kill", text = "Kill Gelkis centaurs and do Magram quests. Lowers Gelkis standing.", src = "ZK" } },
[349] = { { kind = "kill", text = "Kill Syndicate members in Alterac and Hillsbrad; rogues can also turn in Heavy "
.. "Junkboxes.", src = "ZK" } },
[471] = { { kind = "kill", text = "Kill Witherbark or Vilebranch trolls in the Hinterlands.", side = "Alliance",
src = "ZK" } },
[21] = { { kind = "kill", text = "Kill Bloodsail pirates. Killing Booty Bay guards costs Steamwheedle standing.",
src = "ZK" } },
[470] = { { kind = "kill", text = "Kill Southsea pirates near Ratchet.", src = "ZK" } },
[369] = { { kind = "kill", text = "Kill the pirates near Gadgetzan.", src = "ZK" } },
}
-- Everything above shares the Diplomat note.
internal.DIPLOMAT = 0.02
