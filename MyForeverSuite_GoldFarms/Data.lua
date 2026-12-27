local _, ns = ...
local D = ns.modules.GoldFarms.internal.D
-- Hand-written gold farm list for WoW: Forever, gathered from the web in December 2026. Not generated: edit by hand,
-- keep a source on every entry, and say when it's Classic-era info (classic = true) instead of Forever-checked.
-- Gold per hour (gph) is the source's own estimate in whole gold at auction prices: a guide, not a promise. Forever
-- changed a lot since launch (Nov 20: 5 dungeon entries an hour instead of 10; Dec 1: outdoor mobs hit 20% harder,
-- level 50+ dungeon mobs 10% harder; Dec 17: herb nodes give about twice the herbs, herb prices fell).
--
-- Fields: id, name, kind (solo, gather, dungeon, profession, other), min/max level, zone, classes (class tokens;
-- nil = every class), specs (class token -> talent tab numbers, 1-3 in talent-pane order; no entry = any spec),
-- gph, reports (player reports), group, route, drops, items (item ids priced live), needs, risks, warn (shown in red),
-- notes (class token -> class-specific tip), source (key into D.Sources), classic.

-- Talent tabs in the talent pane's order (the same order ns.Talents.Tabs returns).
D.Specs = {
DRUID = { "Balance", "Feral", "Restoration" },
HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
MAGE = { "Arcane", "Fire", "Frost" },
PALADIN = { "Holy", "Protection", "Retribution" },
PRIEST = { "Discipline", "Holy", "Shadow" },
ROGUE = { "Assassination", "Combat", "Subtlety" },
SHAMAN = { "Elemental", "Enhancement", "Restoration" },
WARLOCK = { "Affliction", "Demonology", "Destruction" },
WARRIOR = { "Arms", "Fury", "Protection" },
}
D.Classes = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
D.ClassNames = {
DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue",
SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior",
}

-- Where each entry comes from: URL and the date the page was read or last updated.
D.Sources = {
rb = "rankedboost.com/world-of-warcraft/forever/gold-farming/ (Forever; prices Dec 21 2026)",
rbMage = "rankedboost.com/world-of-warcraft/forever/gold-farming/mage/ (Forever; Dec 26 2026)",
rbRogue = "rankedboost.com/world-of-warcraft/forever/gold-farming/rogue/ (Forever; Dec 26 2026)",
rbHunter = "rankedboost.com/world-of-warcraft/forever/gold-farming/hunter/ (Forever; Dec 26 2026)",
rbWarlock = "rankedboost.com/world-of-warcraft/forever/gold-farming/warlock/ (Forever; Dec 26 2026)",
rbPaladin = "rankedboost.com/world-of-warcraft/forever/gold-farming/paladin/ (Forever; Dec 26 2026)",
rbWarrior = "rankedboost.com/world-of-warcraft/forever/gold-farming/warrior/ (Forever; Dec 26 2026)",
rbPriest = "rankedboost.com/world-of-warcraft/forever/gold-farming/priest/ (Forever; Dec 26 2026)",
rbDruid = "rankedboost.com/world-of-warcraft/forever/gold-farming/druid/ (Forever; Dec 26 2026)",
rbShaman = "rankedboost.com/world-of-warcraft/forever/gold-farming/shaman/ (Forever; Dec 26 2026)",
rbDungeon = "rankedboost.com/world-of-warcraft/forever/gold-farming/dungeon-farming/ (Forever; Dec 21 2026)",
rbCraft = "rankedboost.com/world-of-warcraft/forever/gold-farming/crafting-and-trading/ (Forever; Dec 21 2026)",
ts = "timesaver.gg/blog/wow-forever-best-class-for-gold-farming (Forever; Nov 9, updated Dec 26 2026)",
tsGather = "timesaver.gg/blog/wow-forever-herbalism-mining-routes (Forever; Nov 12, updated Dec 2 2026)",
lep = "leprestore.com/guides/world-of-warcraft-forever/wow-forever-mage-aoe-gold-farming-spots/ (Forever; Nov 30, updated Dec 26 2026)",
u4n = "u4n.com/news/wow-forever-mage-gold-farms-terrace-vs-blackmaw.html (Forever; Dec 1 2026)",
mein = "mein-mmo.de/en/up-to-150-gold-per-hour-in-wow-forever-classic-pro-finds-currently-the-best-gold-farm,1598935/ (Forever; Dec 4 2026)",
cc = "conquestcapped.com/guides/wow-forever/solo-dungeon-farming/ and /gold-farm-tier-list/ (Forever; Dec 2026, search summary)",
iv = "icy-veins.com/wow-forever/news/broke-before-level-30-try-these-easy-gold-farms-in-wow-forever/ (Forever; Dec 2026, search summary)",
wiki = "warcraft.wiki.gg/wiki/Guide_to_making_money (general WoW, not Forever-checked)",
}

-- Item names for the live price lines (ids checked against the Forever 1.60.1 client's ItemSparse).
D.Items = {
[2589] = "Linen Cloth", [2592] = "Wool Cloth", [4306] = "Silk Cloth", [4338] = "Mageweave Cloth",
[14047] = "Runecloth", [14256] = "Felcloth",
[2318] = "Light Leather", [2319] = "Medium Leather", [4234] = "Heavy Leather", [4304] = "Thick Leather",
[8170] = "Rugged Leather", [15417] = "Devilsaur Leather", [15419] = "Warbear Leather", [15422] = "Frostsaber Leather",
[8154] = "Scorpid Scale", [8167] = "Turtle Scale", [15416] = "Black Dragonscale",
[2775] = "Silver Ore", [2772] = "Iron Ore", [2776] = "Gold Ore", [3858] = "Mithril Ore", [7911] = "Truesilver Ore",
[11370] = "Dark Iron Ore", [10620] = "Thorium Ore", [12363] = "Arcane Crystal",
[2450] = "Briarthorn", [785] = "Mageroyal", [2452] = "Swiftthistle", [3358] = "Khadgar's Whisker",
[3357] = "Liferoot", [3818] = "Fadeleaf", [8839] = "Blindweed", [8846] = "Gromsblood", [13463] = "Dreamfoil",
[13464] = "Golden Sansam", [13466] = "Plaguebloom", [13467] = "Icecap", [13465] = "Mountain Silversage",
[13468] = "Black Lotus", [8845] = "Ghost Mushroom",
[7069] = "Elemental Air", [7067] = "Elemental Earth", [7068] = "Elemental Fire", [7070] = "Elemental Water",
[7077] = "Heart of Fire", [7079] = "Globe of Water", [7080] = "Essence of Water", [7082] = "Essence of Air",
[7081] = "Breath of Wind", [7075] = "Core of Earth", [12808] = "Essence of Undeath", [7972] = "Ichor of Undeath",
[12803] = "Living Essence", [10286] = "Heart of the Wild",
[6522] = "Deviate Fish", [21071] = "Raw Sagefish", [7973] = "Big-mouth Clam", [12207] = "Giant Egg",
[12804] = "Powerful Mojo", [8152] = "Flask of Big Mojo", [1520] = "Troll Sweat", [7910] = "Star Ruby",
[8396] = "Vulture Gizzard", [8394] = "Basilisk Brain", [8392] = "Blasted Boar Lung", [16885] = "Heavy Junkbox",
[13491] = "Recipe: Elixir of the Mongoose", [252893] = "Pattern: Timbermaw Tunic",
[287020] = "Defias Enforcer's Chest", [17032] = "Rune of Portals",
}

local list = {}
D.Farms = list
local function F(t)
list[#list + 1] = t
end
local ALL_BUT_MAGE = { "DRUID", "HUNTER", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

-- Level 60 solo dungeon runs (rankedboost class pages, Dec 26 2026; every class page lists the first two).
F{ id = "zf_bosses", name = "Zul'Farrak solo boss run", kind = "dungeon", min = 60, max = 60, zone = "Zul'Farrak, Tanaris",
classes = ALL_BUT_MAGE, specs = { WARRIOR = { 2 }, PRIEST = { 3 }, DRUID = { 1, 2 }, SHAMAN = { 1, 2 },
WARLOCK = { 1, 2 }, PALADIN = { 2, 3 } },
gph = 48, reports = "40-80g an hour; 95g in one hour with rares and Enchanting",
route = "Antu'sul in the cave, Theka the Martyr, Witch Doctor Zum'rah, Ruuzlu and Chief Ukorz Sandscalp on the pyramid, then Gahz'rilla. About 4 runs an hour.",
drops = "Coin, boss greens and blues to vendor, Mageweave Cloth.", items = { 4338 },
needs = "Mallet of Zul'Farrak for Gahz'rilla (from Qiaga the Keeper, The Hinterlands), a mount, healing potions.",
risks = "Theka turns immune to physical and Shadow damage near 30% health: stun or burst her first. 5 dungeon entries an hour.",
warn = "Players asked Blizzard to weaken this run on Dec 20; it still worked on Dec 23. If it's nerfed, switch to Maraudon.",
notes = {
WARRIOR = "Fury with two weapons, Gore Drinker, about 5000 health; Intercept Theka near 30%.",
PRIEST = "Shadow with Twilight Focus and Devouring Contagion; finish Theka with Smite or a non-Shadow wand.",
DRUID = "Bash Theka before 30%; Frenzied Regeneration on Antu'sul. Feral 8/33/10 or Balance 33/0/18.",
SHAMAN = "Enhancement (Elemental works); Cure Disease on Theka.",
WARLOCK = "Affliction with Demonic Sacrifice and Wrack; finish Theka with Searing Pain. Kill Antu'sul fast.",
HUNTER = "Beast Mastery is easiest; a mouseover macro for totems.",
ROGUE = "Evasion on Antu'sul's servants, Vanish after Ruuzlu and Ukorz; keep a stun for Theka.",
PALADIN = "Protection or Retribution in normal dungeon tank gear.",
}, source = "rb" }
F{ id = "mara_scepter", name = "Maraudon scepter run", kind = "dungeon", min = 60, max = 60, zone = "Maraudon, Desolace",
classes = ALL_BUT_MAGE, gph = 42, reports = "about 45-50g an hour",
route = "Use the Scepter of Celebras to reach the waterfall; kill Tinkerer Gizlock, Rotgrip and Princess Theradras (some routes add Landslide), then reset. About 4 runs an hour.",
drops = "Coin and boss items to vendor (Princess Theradras' Scepter, Gatorbite Axe).", items = { 4338 },
needs = "Scepter of Celebras; Luffa for Rotgrip's bleed; a speed enchant helps.",
risks = "Princess Theradras is immune to Nature, bleeds and poisons. Dungeon mobs hit 10% harder since Dec 1.",
notes = {
WARLOCK = "Affliction with Wrack, Demonic Sacrifice and Grim Reach (needed to reach Rotgrip); Bane of Doom Rotgrip from the ledge.",
HUNTER = "Kite all three bosses; Improved Stings, Pathfinding, 5 points in Endurance Training. Stings do nothing to the Princess.",
PRIEST = "Fear Ward on the Princess; Devouring Plague fails on her.",
DRUID = "Feral can do four bosses, Balance three (Starfire and Moonfire on the Princess).",
SHAMAN = "Flametongue and Flame Shock for the Princess; Tremor Totem for her fear; Fire Resistance Totem for Gizlock.",
WARRIOR = "Fury/Protection with a shield; Gizlock's fire spray blocks Revenge for 8 seconds.",
ROGUE = "Careful: the Princess is immune to bleeds and poisons.",
PALADIN = "Templar's Bulwark or Divine Shield against Rotgrip's bleed.",
}, source = "rb" }
F{ id = "dme_books", name = "Dire Maul East bosses and books", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul East, Feralas (62, 33)", classes = { "WARLOCK", "PRIEST", "ROGUE" },
specs = { WARLOCK = { 1 }, PRIEST = { 3 } }, gph = 34, reports = "warlocks: 54-97g an hour over long sessions",
route = "Ledge bosses plus three book spots: the garden, the tree Old Ironbark, beside Lethtendris. Up to 5 runs an hour.",
drops = "Essence of Water (1 in 9 runs), Runecloth, Felcloth, class books.", items = { 7080, 14047, 14256 },
needs = "Speed enchant, Powerful Anti-Venom, a Swiftness Potion; warlocks Subjugate Demon rank 3 and Amplify Curse; priests Light Feathers.",
risks = "Stealthed satyrs poison you. Safe spots at Alzzin reportedly no longer work.", source = "rbWarlock" }
F{ id = "dme_satyrs", name = "Dire Maul East satyrs and imps", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul East, Feralas (62, 33)", classes = { "WARLOCK" }, specs = { WARLOCK = { 1 } }, gph = 44,
reports = "50g an hour or more",
route = "Hellcaller and its imps, Hydrospawn in the pool, Zevrim Thornhoof, Lethtendris and Pimgib; control an imp pack with an enslaved demon. About 4 runs an hour.",
drops = "Felcloth, lots of Runecloth, Essence and Globe of Water, vendor blues.", items = { 14256, 14047, 7080 },
needs = "Subjugate Demon rank 3 (level 58), Soul Shards, Powerful Anti-Venom, a mount. Affliction with Demonic Sacrifice.",
risks = "If the controlled demon breaks during a boss, the boss vanishes. Hungering Felhounds can't be enslaved or feared since Dec 16.",
source = "rbWarlock" }
F{ id = "dmn_hunter", name = "Dire Maul North solo tribute (hunter)", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul North, Feralas (62.6, 24.9)", classes = { "HUNTER" }, specs = { HUNTER = { 2 } }, gph = 82,
reports = "about 75-92g an hour",
route = "Pit wall ogre, Fengus's chest and courtyard key, pet pulls, Wandering Eye, Slip'kik's room, Seaforium door, Kromcrush reset, King Gordok and Cho'Rush, then the tribute chest. About 3 runs an hour.",
drops = "Coin and tribute chest items to vendor (Barbarous Blade, Band of the Ogre King, Leggings of Destruction).",
needs = "Engineering 200, Crescent Key, a Large Seaforium Charge and a Lesser Invisibility Potion per run, Iron Grenades. Marksmanship (Scatter Shot).",
risks = "Pulling a guard or killing Mizzle first costs a chest item. No drinking during the king. Tribute buffs end on death; bound loot only for players at the kill (Dec 7).",
source = "rbHunter" }
F{ id = "dmn_rogue", name = "Dire Maul North solo tribute (rogue)", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul North, Feralas", classes = { "ROGUE" }, gph = 124,
route = "Sap and sneak past the guards to King Gordok for a full tribute.",
drops = "Coin and tribute chest items to vendor.",
needs = "Good stealth gear, Crescent Key, Lockpicking 300 or a Seaforium Charge.",
warn = "Players report Cho'Rush can't be Sapped since Dec 22: the rogue route may be broken.", source = "rb" }
F{ id = "brd_rogue", name = "Blackrock Depths pockets and two bosses", kind = "dungeon", min = 58, max = 60,
zone = "Blackrock Depths (Searing Gorge 35, 85)", classes = { "ROGUE" }, specs = { ROGUE = { 3 } }, gph = 51,
reports = "50-80g an hour; 112g in one timed hour",
route = "Shadowforge Lock, Ring of Law gallery, Technicians' hall, Grim Guzzler; pick every pocket on the way.",
drops = "Coin (most of it), Heavy Junkboxes, vendor loot.", items = { 16885 },
needs = "Lockpicking 250, speed enchant, Flash Powder; level 60 blues for the bosses. Subtlety.",
risks = "5 entries an hour per dungeon.", source = "rbRogue" }
F{ id = "brd_druid", name = "Blackrock Depths stealth four-boss run", kind = "dungeon", min = 60, max = 60,
zone = "Blackrock Depths (Searing Gorge 35, 85)", classes = { "DRUID" }, specs = { DRUID = { 2 } }, gph = 37,
reports = "60-71g an hour in top gear",
route = "Prowl in by the left wall; Bael'Gar, Shadowforge Lock, Plugger Spazzring (buy 7 Dark Iron Ale Mugs), Phalanx, jump to the vault, Warder Stilgiss and Verek, Dark Keeper Portrait. About 13 minutes.",
drops = "Boss items to vendor: Force of Magma, Rubidium Hammer, Bloodfist, Arbiter's Blade.",
needs = "Shadowforge Key, very strong gear, world buffs, Feral Instinct 3/3, Nature Protection Potion.",
risks = "Only for very well geared bears.", source = "rbDruid" }
F{ id = "sm_armory", name = "Scarlet Monastery Armory pull and Cathedral", kind = "dungeon", min = 60, max = 60,
zone = "Scarlet Monastery, Tirisfal Glades (85, 31)", classes = { "PALADIN" }, specs = { PALADIN = { 2 } }, gph = 38,
route = "Pull the Armory packs onto your shield, kill Herod, then the Cathedral courtyard. About 2.5 runs an hour.",
drops = "Herod's Ravager, Scarlet Leggings, Herod's Shoulder, cloth, coin.",
needs = "Four Krol'dok Warplate pieces (helmet from Nar'gurk, Krol'dok Stronghold), Thorium Shield Spike, two shields, Scarlet Key. Block build.",
risks = "A broken shield ends the next pull; no blocks from behind; repair trips.", source = "rbPaladin" }
F{ id = "strat_skeletons", name = "Stratholme skeleton pulls", kind = "dungeon", min = 60, max = 60,
zone = "Stratholme (undead side), Eastern Plaguelands", classes = { "PALADIN" }, specs = { PALADIN = { 2 } }, gph = 20,
route = "Main gate, then small skeleton groups through King's Square, Market Row and Festival Lane; leave and reset.",
drops = "Runecloth, Essence of Undeath, Ichor of Undeath.", items = { 14047, 12808, 7972 },
needs = "Protection with a shield; Exorcism and Holy Wrath.",
risks = "Consecration only hits the first 4 targets fully in Forever. Elite cadavers and ghouls join pulls.", source = "rbDungeon" }
F{ id = "blackmaw", name = "Blackmaw Hold boar boss and four druids", kind = "dungeon", min = 60, max = 60,
zone = "Blackmaw Hold, Azshara", classes = { "WARRIOR" }, reports = "80-90g an hour with full consumables",
route = "Boar boss and the four druids.",
drops = "Pattern: Timbermaw Tunic, Traveler's Backpack, Blackmaw Pouch, Fel-Tainted Flesh.", items = { 252893 },
needs = "Well geared with a shield; Powerful Anti-Venom, Elixirs of the Mongoose, Swiftness and Free Action Potions.",
risks = "Blizzard ended the Devotee farm here on Nov 17 and suspended players: don't exploit pathing.",
notes = { WARRIOR = "Thorium Shield Spike helps." }, source = "rbWarrior" }
F{ id = "alcaz", name = "Alcaz Prison full clear", kind = "dungeon", min = 60, max = 60, zone = "Alcaz Prison, Dustwallow Marsh",
classes = { "WARRIOR" }, reports = "60g an hour unlucky, 90-100g lucky",
route = "Clear the whole prison.",
drops = "Defias Enforcer set pieces (chest, mask, prowlers) sell well.", items = { 287020 },
needs = "Strong gear, all buffs, Surgical Tourniquet, Powerful Anti-Venom; shield, or Fury with Darkmoon Card: Heroism.",
risks = "Luck-based pay.", source = "rbWarrior" }
F{ id = "kroldok_mage", name = "Krol'dok Stronghold ogre kite", kind = "dungeon", min = 60, max = 60,
zone = "Krol'dok Stronghold, Riverglades (37, 37)", classes = { "MAGE" }, specs = { MAGE = { 3 } },
reports = "80-100g an hour (one recording, before a hotfix)",
route = "Clear the wolf-rider pack in the ogre room, pull only ogres from range, kite them around the mountain, finish with Blizzard and Flamestrike, leave by the waterfall with Slow Fall and reset. Aim for loops under 12 minutes.",
drops = "Ogre loot, cloth, coin.",
needs = "Blink, Frost Nova, Cone of Cold, Blizzard, Flamestrike, Slow Fall.",
risks = "Every orc has a ranged attack since a hotfix; ogres may walk back. Players report holds on gold from pathing farms.",
source = "rbMage" }
F{ id = "st_dragonkin", name = "Sunken Temple dragonkin AoE", kind = "dungeon", min = 52, max = 60,
zone = "Sunken Temple, Swamp of Sorrows", classes = { "MAGE" }, specs = { MAGE = { 3 } },
reports = "71g in one hour (Nov 17, before the Revelation fix); later reports lower",
route = "Pull the Nightmare dragonkin to a ledge and AoE them.",
drops = "Leather (with Skinning), vendor loot, tradeable drops.", items = { 4304, 8170 },
needs = "Frost AoE talents; Skinning optional.",
risks = "Technical route; geometry-dependent pulls; chain deaths; 5 entries an hour.", source = "lep" }
F{ id = "dme_lashers", name = "Dire Maul East whip lashers", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul East, Feralas (62, 33)", classes = { "MAGE" }, specs = { MAGE = { 3 } }, gph = 34,
route = "East portal from the arena courtyard, drop from the balcony corner, pull a 10-lasher garden pack, Blizzard, then Arcane Explosion and Cone of Cold. Push south, loop the west side; reset every 2-3 minutes.",
drops = "Lasher Root, Heart of the Wild, Living Essence, herbs.", items = { 10286, 12803 },
needs = "Improved Blizzard, Ice Barrier, Blink, conjured water.",
risks = "A Death Lash elite can join; a broken freeze lets packs reach you. Blizzard breaks Frost Nova in Forever.",
source = "rbMage" }
F{ id = "dmn_mastiffs", name = "Dire Maul North Gordok mastiffs", kind = "dungeon", min = 60, max = 60,
zone = "Dire Maul North courtyard, Feralas", classes = { "MAGE" }, specs = { MAGE = { 3 } }, reports = "35-70g an hour",
route = "AoE the Gordok Mastiff packs in the courtyard.", drops = "Leather (with Skinning), coin.", items = { 8170 },
needs = "Frost AoE; Skinning adds a lot.", risks = "Pay depends on Skinning and the 5-entry limit.", source = "cc" }
F{ id = "shapers_terrace", name = "Shaper's Terrace AoE loop", kind = "dungeon", min = 60, max = 60, zone = "Shaper's Terrace",
classes = { "MAGE" }, specs = { MAGE = { 3 } }, reports = "about 40g in a 24-minute run (one run, about 100g an hour)",
route = "A loop around a crystal: pick a kill spot, Blizzard where the pack walks, finish on open ground. A good place to learn AoE pulls.",
drops = "Ordinary loot; leather with Skinning.",
needs = "Blink, Ice Block, Blizzard; Skinning optional. The source gives no level: assumed 60.",
risks = "Losing the tail of the pack, the AoE target cap, long corpse walks.", source = "u4n" }
F{ id = "zf_mage", name = "Zul'Farrak area farm with a tank", kind = "dungeon", min = 48, max = 60, zone = "Zul'Farrak, Tanaris",
classes = { "MAGE" }, gph = 13, group = "Duo with a tank (a healer for the pyramid)",
route = "South portal: troll packs, Antu'sul's basilisks, the Shallow Graves and Zum'rah, then the pyramid. About an hour a clear.",
drops = "About 69 Mageweave and 52 Silk a clear, Troll Sweat, Flask of Mojo, basilisk parts.", items = { 4338, 4306, 1520 },
needs = "A tank; conjured food and water for both.", risks = "Frost Nova not holding; pyramid waves overrunning the stairs.",
source = "rbMage" }

-- Group dungeon clears (rankedboost dungeon page, Dec 21 2026; gold per player).
F{ id = "brs_clear", name = "Blackrock Spire full clear", kind = "dungeon", min = 52, max = 60, zone = "Blackrock Spire, Burning Steppes",
gph = 23, group = "Group of 5 (10 for Upper Spire)",
route = "Lower Spire bosses, then Seal of Ascension into Upper Spire: Pyroguard Emberseer, Rend and The Beast, Drakkisath. About 3 hours.",
drops = "Runecloth, Formula: Enchant Weapon - Superior Striking, Star Ruby, Ironweb Spider Silk, Major Mana Potion.",
items = { 14047, 7910 }, needs = "Agree on a loot split first; one Seal of Ascension holder.",
risks = "Upper Spire health and damage changed on Nov 17: older reports may not apply.", source = "rbDungeon" }
F{ id = "dm_clear", name = "Dire Maul full clear", kind = "dungeon", min = 54, max = 60, zone = "Dire Maul, Feralas", gph = 22,
group = "Group of 5",
route = "East (Pusillin for the Crescent Key), West (Immol'thar, Tortheldrin), North (guards, Kromcrush, King Gordok). About 2.5 hours.",
drops = "Runecloth, Felcloth, Living Essence, Demonic Rune.", items = { 14047, 14256, 12803 },
needs = "Crescent Key; a herbalist and a miner in the group; Lockpicking 300 or a Seaforium Charge.",
risks = "A long clear can outlast the 2-hour respawn.", source = "rbDungeon" }

-- Open-world mobs at 50-60 (any class unless noted; class pages mark some Careful for immunities).
F{ id = "zulmashar", name = "Zul'Mashar trolls", kind = "solo", min = 57, max = 60, zone = "Zul'Mashar, Eastern Plaguelands (north-east)",
gph = 12, reports = "50-100g an hour (Frostadamus); up to 150g with an epic drop",
route = "Farm the outskirts: shadow hunters, cannibals and scouts; open the unlocked chests. Skip the zombies in the centre.",
drops = "Runecloth, Powerful Mojo, potions, greens, Darkmoon cards, rare world drops.", items = { 14047, 12804 },
needs = "World buffs, buff food and elixirs raise the rate. Mining and Herbalism add Thorium and Plaguebloom.",
risks = "Don't pull several cannibals (they hex you); scouts call help from nearby packs: keep crowd control ready.",
notes = { PALADIN = "Retribution with a slow two-hander." }, source = "mein" }
F{ id = "twilight_silithus", name = "Twilight camps", kind = "solo", min = 58, max = 60, zone = "Silithus (Twilight Post, Base Camp, Outpost)",
gph = 14, reports = "7-8 silver a kill",
route = "Pull 3-4 cultists at a time, casters first. About 90 kills an hour, no entry limit.",
drops = "Runecloth, Twilight Cultist pieces.", items = { 14047 }, needs = "Empty bags.",
risks = "Another player may clear the camp.", notes = { MAGE = "Frost small-pack pulls: about 17g an hour.",
PRIEST = "Healing gear with Shadow as second spec works." }, source = "rbPriest" }
F{ id = "plague_lake", name = "Plague Lake water elementals", kind = "solo", min = 54, max = 60, zone = "Plague Lake, Eastern Plaguelands",
gph = 17, route = "Kill the water elementals around the lake: about 90 kills an hour, no entry limit.",
drops = "Essence of Water, Globe of Water, Elemental Water.", items = { 7080, 7079, 7070 },
needs = "Water or mana potions; Water Walking helps.",
notes = { PRIEST = "Fear Ward stops the Blighted Horror.", ROGUE = "Careful: elementals may be bleed-immune." },
source = "rbPriest" }
F{ id = "scourge_warders", name = "Scourge Warders", kind = "solo", min = 55, max = 56, zone = "Eastern Plaguelands", gph = 19,
drops = "Runecloth, Essence of Undeath, Heavy Junkboxes (rogues).", items = { 14047, 12808, 16885 },
notes = { ROGUE = "About 10 Heavy Junkboxes per 100 pockets.", WARLOCK = "Careful: Fear may fail; shield against Shadow." },
source = "rbRogue" }
F{ id = "toxic_horrors", name = "Toxic Horrors", kind = "solo", min = 53, max = 54, zone = "Irontree Woods, Felwood", gph = 26,
reports = "one player got 11 essences in an hour",
drops = "Elemental essences and parts.", risks = "Careful: may resist Shadow and Arcane; the poison can't be cured by all classes; the lake is crowded.",
notes = { DRUID = "Lead with Wrath (they may resist Arcane).", SHAMAN = "Cure Poison helps." }, source = "rbWarlock" }
F{ id = "dust_stormers", name = "Dust Stormers and Desert Rumblers", kind = "solo", min = 55, max = 58, zone = "North-west Silithus",
gph = 19, drops = "Essence of Air, Elemental Air, Elemental Earth.", items = { 7082, 7069, 7067 },
risks = "Careful: kill the Rumblers; elementals may be bleed-immune.", source = "rbWarlock" }
F{ id = "warpwood", name = "Warpwood Shredders", kind = "solo", min = 52, max = 54, zone = "Irontree Woods, Felwood", gph = 14,
notes = { WARLOCK = "Banish holds one for a second." }, source = "rbWarlock" }
F{ id = "tar_pits", name = "Tar Pits elementals", kind = "solo", min = 50, max = 54, zone = "Un'Goro Crater", gph = 14,
risks = "Bring cures for poison and disease.", notes = { WARLOCK = "Banish holds one for a second." }, source = "rbWarlock" }
F{ id = "fire_plume", name = "Fire Plume Ridge elementals", kind = "solo", min = 53, max = 55, zone = "Un'Goro Crater", gph = 12,
classes = { "PRIEST", "DRUID", "WARLOCK", "SHAMAN" }, drops = "Elemental Fire, Heart of Fire.", items = { 7068, 7077 },
risks = "Careful: may be immune to Fire and resist bleeds.", source = "rbPriest" }
F{ id = "entropic", name = "Entropic Horrors and beasts", kind = "solo", min = 51, max = 54, zone = "Felwood", gph = 12,
classes = { "PRIEST", "DRUID", "WARLOCK" }, specs = { DRUID = { 1 } }, risks = "May be immune to bleeds.", source = "rbPriest" }
F{ id = "jadefire", name = "Jadefire satyrs", kind = "solo", min = 50, max = 54, zone = "Felwood", gph = 10,
route = "About 90 kills an hour.", drops = "Felcloth, Mageweave, Recipe: Elixir of the Mongoose (about 1 every 3 hours), coin.",
items = { 14256, 4338, 13491 }, needs = "Empty bags.",
notes = { WARLOCK = "Demonology with Voidwalker: Searing Pain with Demonic Brand makes the Voidwalker tank.",
PRIEST = "Devouring Plague can jump between satyrs.", PALADIN = "Exorcism and Holy Wrath work on demons.",
ROGUE = "Sap doesn't work on demons." }, source = "rbWarlock" }
F{ id = "legashi", name = "Legashi satyrs", kind = "solo", min = 51, max = 53, zone = "Azshara", gph = 9,
needs = "Empty bags; about 90 kills an hour.", notes = { DRUID = "Feral: they may resist Arcane." }, source = "rbRogue" }
F{ id = "winterfall", name = "Winterfall furbolgs", kind = "solo", min = 53, max = 58, zone = "Winterspring", gph = 13,
drops = "Runecloth, coin.", items = { 14047 }, notes = { ROGUE = "Kick stops the healer; pick their pockets." },
source = "rbRogue" }
F{ id = "deadwind_ogres", name = "Deadwind ogres", kind = "solo", min = 55, max = 58, zone = "Deadwind Pass", gph = 7,
drops = "Runecloth, coin.", items = { 14047 }, source = "rbRogue" }
F{ id = "spellbinders", name = "Scarlet Spellbinders", kind = "solo", min = 57, max = 58, zone = "Hearthglen, Western Plaguelands", gph = 7,
drops = "Runecloth, coin.", items = { 14047 }, risks = "Casters stay at range.",
notes = { ROGUE = "Kick stops Frostbolt." }, source = "rbRogue" }
F{ id = "fungal_vale", name = "Fungal Vale cultists", kind = "solo", min = 57, max = 60, zone = "Eastern Plaguelands", gph = 9,
drops = "Runecloth, Major Healing Potion, Recipe: Greater Shadow Protection Potion.", items = { 14047 },
needs = "Mining 275 adds Rich Thorium veins.", risks = "Luck-heavy; few spawns; some resist Shadow.",
notes = { PALADIN = "Retribution." }, source = "rbPaladin" }
F{ id = "felstone", name = "Felstone Field and Andorhal undead", kind = "solo", min = 50, max = 54, zone = "Western Plaguelands", gph = 7,
drops = "Runecloth, Ichor of Undeath, Recipe: Gift of Arthas.", items = { 14047, 7972 },
notes = { PALADIN = "Protection with a spiked shield; Holy Wrath from 50.", ROGUE = "Sap doesn't work on undead.",
WARLOCK = "Fear may fail." }, source = "rbPaladin" }
F{ id = "blasted_beasts", name = "Blasted Lands beasts", kind = "solo", min = 48, max = 60, zone = "Blasted Lands",
reports = "40-110g an hour", route = "Tag every vulture, basilisk and boar you can.",
drops = "Vulture Gizzard, Basilisk Brain, Blasted Boar Lung (quest items for the Blasted Lands buffs).",
items = { 8396, 8394, 8392 }, needs = "A throwing weapon or ranged pull to tag mobs.", source = "rbWarrior" }
F{ id = "felguard_sentries", name = "Felguard Sentries", kind = "solo", min = 54, max = 55, zone = "Blasted Lands", gph = 4,
drops = "Felcloth, Runecloth.", items = { 14256, 14047 }, notes = { WARLOCK = "Subjugate them from level 58." }, source = "rb" }

-- Open-world mobs below 50.
F{ id = "whirlwind", name = "Whirlwind elementals", kind = "solo", min = 32, max = 37, zone = "Desolace", gph = 72,
drops = "Elemental Air, Breath of Wind.", items = { 7069, 7081 },
notes = { WARLOCK = "They may resist Shadow a little.", ROGUE = "Careful: elementals may be bleed-immune." }, source = "rb" }
F{ id = "swirling_vortex", name = "Swirling Vortexes", kind = "solo", min = 33, max = 34, zone = "Thousand Needles", gph = 52,
drops = "Elemental Air, Breath of Wind.", items = { 7069, 7081 }, source = "rb" }
F{ id = "tn_elementals", name = "Mixed elementals", kind = "solo", min = 27, max = 34, zone = "Thousand Needles", gph = 15,
drops = "Elemental Earth, Elemental Air.", items = { 7067, 7069 }, notes = { WARLOCK = "Banish from 28." }, source = "rb" }
F{ id = "exile_camps", name = "Exile camps", kind = "solo", min = 38, max = 39, zone = "Arathi Highlands", gph = 16,
drops = "Elemental Air, Water and Fire.", items = { 7069, 7070, 7068 }, source = "rbWarlock" }
F{ id = "lesser_rock", name = "Lesser Rock Elementals", kind = "solo", min = 37, max = 40, zone = "Badlands", gph = 13,
drops = "Elemental Earth.", items = { 7067 }, notes = { WARLOCK = "Banish holds one for a second." }, source = "rbWarlock" }
F{ id = "greater_rock", name = "Greater and Enraged Rock Elementals", kind = "solo", min = 42, max = 44, zone = "Badlands", gph = 9,
drops = "Elemental Earth, Core of Earth.", items = { 7067, 7075 }, risks = "Very high armor; some may be Nature-immune.",
source = "rbWarlock" }
F{ id = "sg_elementals", name = "Fire and water elementals", kind = "solo", min = 45, max = 49, zone = "Searing Gorge", gph = 6,
drops = "Elemental Fire, Heart of Fire, Elemental Water.", items = { 7068, 7077, 7070 }, source = "rb" }
F{ id = "surf_gliders", name = "Surf Glider turtles", kind = "solo", min = 48, max = 50, zone = "Tanaris coast", gph = 6,
drops = "Turtle Meat, Big-mouth Clam, Turtle Scale (with Skinning 250: about 11g an hour).", items = { 7973, 8167 },
notes = { PRIEST = "Shadow ignores their armor." }, source = "rb" }
F{ id = "dunemaul", name = "Dunemaul ogres", kind = "solo", min = 45, max = 48, zone = "Tanaris", gph = 4,
drops = "Mageweave Cloth.", items = { 4338 }, source = "rb" }
F{ id = "spitelash", name = "Spitelash naga", kind = "solo", min = 47, max = 55, zone = "Azshara coast", gph = 4,
drops = "Big-mouth Clam.", items = { 7973 }, risks = "Kill the silencing Screamers first.", source = "rb" }
F{ id = "rocs", name = "Rocs", kind = "solo", min = 41, max = 49, zone = "North of Gadgetzan, Tanaris", gph = 4,
drops = "Giant Egg, Vibrant Plume, Buzzard Wing.", items = { 12207 }, source = "rb" }
F{ id = "gordunni", name = "Gordunni ogres", kind = "solo", min = 42, max = 47, zone = "Feralas", gph = 3,
drops = "Mageweave, Silk.", items = { 4338, 4306 }, notes = { ROGUE = "Kick stops the shaman heals." }, source = "rb" }
F{ id = "jaguars", name = "Jaguars and panthers", kind = "solo", min = 36, max = 40, zone = "Swamp of Sorrows", gph = 4,
drops = "Long Soft Tail, Bristly Whisker, Wicked Claw (vendor); leather with Skinning 200.", items = { 4234 }, source = "rb" }
F{ id = "stv_cats", name = "Tigers and panthers", kind = "solo", min = 30, max = 35, zone = "Northern Stranglethorn Vale", gph = 5,
drops = "Bristly Whisker, Retractable Claw, Tiger Meat; leather with Skinning 175.", items = { 4234, 2319 },
risks = "More tigers, panthers and raptors spawn since Nov 13.", source = "rbHunter" }
F{ id = "sm_graveyard", name = "Scarlet Monastery graveyard and rares", kind = "dungeon", min = 30, max = 34,
zone = "Scarlet Monastery, Tirisfal Glades", gph = 5, drops = "Silk Cloth, coin, chests.", items = { 4306 },
needs = "Healing potions; Lockpicking 70 for chests.",
notes = { ROGUE = "Combat; don't wear the Scarlet disguise or the chests won't show.", PRIEST = "Careful: one rare may be Shadow-immune." },
source = "rbRogue" }
F{ id = "gritjaw", name = "Gritjaw basilisks", kind = "solo", min = 31, max = 36, zone = "Desolace", gph = 3,
drops = "Basilisk Tail, Intact Spine, Curved Claw (vendor).", source = "rb" }
F{ id = "hyenas", name = "Pesterhide hyenas", kind = "solo", min = 26, max = 29, zone = "Thousand Needles", gph = 3,
drops = "Soft Patch of Fur, Sharp Canine, Sharp Claw; leather with Skinning 145.", items = { 2319 },
notes = { WARLOCK = "Voidwalker holds them." }, source = "rb" }
F{ id = "dun_modr", name = "Dark Iron dwarves at Dun Modr", kind = "solo", min = 27, max = 31, zone = "Wetlands", gph = 2,
drops = "Silk, Wool, Formula: Enchant Gloves.", items = { 4306, 2592 }, source = "rb" }
F{ id = "witherbark_trolls", name = "Witherbark trolls", kind = "solo", min = 30, max = 36, zone = "Arathi Highlands", gph = 1,
drops = "Silk Cloth.", items = { 4306 }, notes = { WARLOCK = "Kill the Shadow Hunters first." }, source = "rb" }
F{ id = "drywhisker", name = "Drywhisker kobolds", kind = "solo", min = 35, max = 38, zone = "Arathi Highlands", gph = 2,
drops = "Silk, Mageweave.", items = { 4306, 4338 }, source = "rb" }
F{ id = "crushridge", name = "Crushridge ogres and ore caves", kind = "solo", min = 34, max = 36, zone = "Alterac Mountains", gph = 2,
drops = "Silk, Wool, ore.", items = { 4306 }, source = "rb" }
F{ id = "dire_wolves", name = "Dire wolves", kind = "solo", min = 19, max = 21, zone = "Duskwood", gph = 2,
drops = "Dire Wolf Fang, Soft Patch of Fur, Sharp Canine.", source = "rb" }
F{ id = "mogrosh", name = "Mo'grosh ogres", kind = "solo", min = 18, max = 20, zone = "Loch Modan", gph = 2,
drops = "Wool, Linen.", items = { 2592, 2589 }, risks = "Elite.", source = "rb" }
F{ id = "mosshide", name = "Mosshide gnolls", kind = "solo", min = 16, max = 21, zone = "Wetlands (62, 60)", drops = "Wool Cloth.",
items = { 2592 }, notes = { MAGE = "Good small pulls for low-level AoE." }, source = "iv" }
F{ id = "plainstriders", name = "Ornery plainstriders", kind = "gather", min = 16, max = 17, zone = "Southern Barrens", gph = 2,
drops = "Light and Medium Leather.", items = { 2318, 2319 }, needs = "Skinning 70.", source = "rb" }

-- Class methods (Timesaver class ranking, Nov 9/Dec 26 2026; Leprestore mage AoE spots, Dec 26 2026).
F{ id = "paladin_camps", name = "Consecration humanoid camps", kind = "solo", min = 20, max = 60, zone = "Any humanoid camp at your level",
classes = { "PALADIN" }, specs = { PALADIN = { 2, 3 } },
route = "Pull 3-4 humanoids, Consecration, loot cloth; pair it with a gathering profession. Timesaver ranks Paladin the best solo farmer.",
drops = "Cloth for your level band.", items = { 4306, 4338, 14047 },
needs = "Consecration is baseline in Forever (level 20); Holy Conduit cuts its mana cost.",
risks = "Consecration hits only 4 targets fully; popular camps are crowded.", source = "ts" }
F{ id = "hunter_skinning", name = "Beast grinding with Skinning", kind = "solo", min = 10, max = 60, zone = "Beast camps at your level",
classes = { "HUNTER" }, route = "Kill and skin beasts in your level range; Medium and Heavy Leather sell for 4-7 times Light.",
drops = "Leather and hides.", items = { 2319, 4234, 4304, 8170 }, needs = "Skinning.",
risks = "Pet health was cut from a bugged 150% to 115% (Nov 10); pets have 25% more health but hit 20% softer (Dec 8).",
source = "ts" }
F{ id = "warlock_drain", name = "Affliction drain-tank grinding", kind = "solo", min = 10, max = 60, zone = "Any camp at your level",
classes = { "WARLOCK" }, specs = { WARLOCK = { 1 } },
route = "DoT several mobs and Drain Life to stay up; loot cloth.", items = { 4306, 4338, 14047 },
needs = "Improved Drains (up to 20% more healing from drains).",
risks = "Voidwalker health is 2 per Stamina in Forever: it's not a full tank.", source = "ts" }
F{ id = "shaman_firenova", name = "Fire Nova small packs", kind = "solo", min = 12, max = 60, zone = "Any camp at your level",
classes = { "SHAMAN" }, route = "Drop a Fire Totem and Fire Nova small packs: Fire Nova is a spell in Forever (the totem was removed). Chain Lightning was buffed Nov 2.",
items = { 4306, 4338, 14047 }, source = "ts" }
F{ id = "rogue_pockets", name = "Pick Pocket plus humanoid grinding", kind = "solo", min = 11, max = 60, zone = "Humanoid camps at your level",
classes = { "ROGUE" },
route = "Pick every pocket, then kill. Good spots: Defias camps in Westfall (11-15), Kolkar centaurs in the Barrens (12-16), Shadowhide gnolls in Redridge (22-26, about 17 Battered Junkboxes per 100 pockets).",
drops = "Coin, junkboxes, cloth.", items = { 16885 },
risks = "Pick Pocket fails if you move; beasts, elementals and golems have no pockets. Lockpicking caps at 5 times your level.",
source = "rbRogue" }
F{ id = "mage_hillsbrad", name = "Hillsbrad farm workers", kind = "solo", min = 20, max = 30, zone = "Hillsbrad Fields (33, 43)",
classes = { "MAGE" }, route = "Pull 2-3 melee workers into open ground and AoE them. Alliance: Mosshide gnolls (Wetlands) or Duskwood undead.",
drops = "Cloth, coin, vendor items.", items = { 2592 }, risks = "Competition at low levels.", source = "lep" }
F{ id = "mage_goshek", name = "Go'Shek Farm peons", kind = "solo", min = 30, max = 37, zone = "Arathi Highlands (60, 55)",
classes = { "MAGE" }, specs = { MAGE = { 3 } },
route = "Group Hammerfall Peons: Frost Nova, Flamestrike, Cone of Cold, Arcane Explosion while moving. Horde: Dabyrie's Farmstead (55, 39).",
drops = "Silk Cloth, coin, vendor items.", items = { 4306 }, source = "lep" }
F{ id = "mage_kurzen", name = "Kurzen's Compound small pulls", kind = "solo", min = 34, max = 38, zone = "Stranglethorn Vale",
classes = { "MAGE" }, specs = { MAGE = { 3 } }, gph = 4,
route = "Pull 3-4 Kurzen humanoids, casters first; don't pull the whole camp.", drops = "Silk Cloth (about 30% a kill).",
items = { 4306 }, risks = "Outdoor mobs hit 20% harder since Dec 1.", source = "rbMage" }
F{ id = "mage_rigger", name = "Lost Rigger Cove pirates", kind = "solo", min = 44, max = 49, zone = "Tanaris (73, 45)",
classes = { "MAGE" }, specs = { MAGE = { 3 } }, route = "Pull a few melee pirates from the outside edge.",
drops = "Mageweave, coin, greens.", items = { 4338 }, risks = "Ranged pirates, PvP traffic.", source = "lep" }
F{ id = "mage_deadwood", name = "Deadwood Village furbolgs", kind = "solo", min = 48, max = 50, zone = "Felwood",
classes = { "MAGE" }, specs = { MAGE = { 3 } }, gph = 8, route = "Small pulls of Deadwood warriors, gardeners and pathfinders.",
drops = "Mageweave (about 35% a kill).", items = { 4338 }, source = "rbMage" }
F{ id = "mage_wpl", name = "Dalson's Tears undead", kind = "solo", min = 53, max = 60, zone = "Western Plaguelands (45, 53)",
classes = { "MAGE" }, specs = { MAGE = { 3 } }, route = "Small undead pack in an open lane with few patrols.",
drops = "Coin, vendor trash, Runecloth.", items = { 14047 }, risks = "Patrol chains.", source = "lep" }

-- Gathering (rankedboost estimates at auction prices; herb prices fell after the Dec 17 double-yield change).
F{ id = "mine_azshara", name = "Rich Thorium veins", kind = "gather", min = 45, max = 60, zone = "Azshara", gph = 75,
drops = "Thorium Ore, Dense Stone, Arcane Crystal, gems.", items = { 10620, 12363 }, needs = "Mining 275.",
reports = "class pages: about 45g an hour", source = "rb" }
F{ id = "mine_darkiron", name = "Dark Iron deposits", kind = "gather", min = 45, max = 58, zone = "Searing Gorge", gph = 62,
drops = "Dark Iron Ore.", items = { 11370 }, needs = "Mining 230.", reports = "warrior page: about 38g an hour", source = "rb" }
F{ id = "mine_winterspring", name = "Winterspring Rich Thorium", kind = "gather", min = 55, max = 60, zone = "Winterspring", gph = 55,
route = "Start at Everlook, work the east ridge, then the middle hills; Darkwhisper Gorge is optional. Gather Silversage and Icecap on the way.",
drops = "Thorium Ore, Arcane Crystal.", items = { 10620, 12363, 13465 }, needs = "Mining 275.", source = "tsGather" }
F{ id = "mine_silithus", name = "Ooze Covered Rich Thorium", kind = "gather", min = 58, max = 60, zone = "Silithus hives", gph = 27,
drops = "Thorium Ore, Arcane Crystal.", items = { 10620, 12363 }, needs = "Mining 275.", source = "rbPaladin" }
F{ id = "mine_ungoro", name = "Thorium lap", kind = "gather", min = 48, max = 60, zone = "Un'Goro Crater", gph = 22,
items = { 10620 }, needs = "Mining 275 (Small Thorium from 245).", source = "rbWarrior" }
F{ id = "mine_epl", name = "Eastern Plaguelands Rich Thorium", kind = "gather", min = 57, max = 60, zone = "Eastern Plaguelands", gph = 21,
route = "Rich veins sit mostly in the north-east and east.", items = { 10620, 12363 }, needs = "Mining 275.", source = "rbPaladin" }
F{ id = "mine_badlands", name = "Mithril ring", kind = "gather", min = 40, max = 50, zone = "Badlands", gph = 19,
items = { 3858, 7911 }, needs = "Mining 230 (Mithril from 175).", risks = "Avoid the rock elementals.", source = "rb" }
F{ id = "mine_hinterlands", name = "Mithril and Truesilver", kind = "gather", min = 40, max = 50, zone = "The Hinterlands", gph = 17,
items = { 3858, 7911 }, needs = "Mining 230.", source = "rb" }
F{ id = "mine_arathi", name = "Iron and Gold ring", kind = "gather", min = 30, max = 45, zone = "Arathi Highlands", gph = 14,
items = { 2772, 2776, 2775 }, needs = "Mining 175.", notes = { SHAMAN = "Ghost Wolf between veins." }, source = "rb" }
F{ id = "mine_tn", name = "Silver, Iron and Gold", kind = "gather", min = 25, max = 40, zone = "Thousand Needles", gph = 11,
items = { 2775, 2772, 2776 }, needs = "Mining 155.", source = "rb" }
F{ id = "mine_stv", name = "Gold and Iron hills", kind = "gather", min = 30, max = 45, zone = "Stranglethorn Vale", gph = 10,
items = { 2776, 2772 }, needs = "Mining 155.", source = "rb" }
F{ id = "mine_dme", name = "Dire Maul East thorium jump run", kind = "gather", min = 60, max = 60, zone = "Dire Maul East, Feralas", gph = 25,
route = "Drop into the east wing, kill Zevrim, open the north door at Old Ironbark, defeat Alzzin, mine the veins.",
items = { 10620, 12363 }, needs = "Mining 275.", warn = "Players report the safe spots at Alzzin are gone: careful.",
source = "rbDungeon" }
F{ id = "herb_felwood", name = "Gromsblood and Dreamfoil", kind = "gather", min = 46, max = 60, zone = "Felwood", gph = 59,
items = { 8846, 13463 }, needs = "Herbalism 285 for Dreamfoil.", reports = "druid page: about 52g an hour", source = "rb" }
F{ id = "herb_bs", name = "Burning Steppes Dreamfoil", kind = "gather", min = 48, max = 60, zone = "Burning Steppes", gph = 34,
items = { 13463, 13468 }, needs = "Herbalism 270.", source = "rbDruid" }
F{ id = "herb_azshara", name = "Dreamfoil and Golden Sansam", kind = "gather", min = 43, max = 60, zone = "Azshara", gph = 32,
items = { 13463, 13464 }, needs = "Herbalism 270.", notes = { SHAMAN = "Cure Poison near Blackmaw Hold." }, source = "rbPaladin" }
F{ id = "herb_epl", name = "Plaguebloom and Dreamfoil", kind = "gather", min = 53, max = 60, zone = "Eastern Plaguelands", gph = 19,
items = { 13466, 13463 }, needs = "Herbalism 285.", warn = "Herb prices crashed on Dec 18 after the double-yield change.",
source = "rbPaladin" }
F{ id = "herb_icecap", name = "Icecap and Mountain Silversage", kind = "gather", min = 55, max = 60, zone = "Winterspring", gph = 18,
items = { 13467, 13465 }, needs = "Herbalism 280-290.", source = "rbDruid" }
F{ id = "herb_blindweed", name = "Blindweed loop", kind = "gather", min = 33, max = 50, zone = "Swamp of Sorrows", gph = 18,
items = { 8839 }, needs = "Herbalism 235.", source = "rbPaladin" }
F{ id = "herb_arathi", name = "Witherbark Village circuit", kind = "gather", min = 28, max = 38, zone = "Arathi Highlands", gph = 5,
items = { 3357, 3358, 3818 }, needs = "Herbalism 185.", source = "rb" }
F{ id = "herb_stv", name = "Khadgar's Whisker circle", kind = "gather", min = 30, max = 45, zone = "Northern Stranglethorn Vale", gph = 4,
items = { 3358, 3357 }, needs = "Herbalism 185.", source = "rb" }
F{ id = "herb_barrens", name = "Briarthorn and Swiftthistle", kind = "gather", min = 10, max = 30, zone = "The Barrens", gph = 1,
items = { 2450, 785, 2452 }, needs = "Herbalism 70.", source = "rb" }
F{ id = "mara_princess_gather", name = "Princess Theradras herb and ore run", kind = "gather", min = 51, max = 60, zone = "Maraudon, Desolace",
gph = 11, items = { 8845, 3858 }, needs = "Herbalism 245 and Mining 175.", risks = "The Princess is immune to Nature, bleeds and Devouring Plague.",
source = "rbPaladin" }
F{ id = "skin_stonelash", name = "Stonelash scorpids", kind = "gather", min = 54, max = 58, zone = "Silithus", gph = 25,
items = { 8170, 8154 }, needs = "Skinning 290.", notes = { SHAMAN = "Cure Poison for Venom Sting." }, source = "rbHunter" }
F{ id = "skin_firetail", name = "Firetail scorpids", kind = "gather", min = 52, max = 57, zone = "Burning Steppes", gph = 24,
items = { 8170, 8154 }, needs = "Skinning 285.", source = "rbHunter" }
F{ id = "skin_rugged", name = "Rugged Leather (bats and beasts)", kind = "gather", min = 55, max = 58, zone = "Eastern Plaguelands and Silithus",
gph = 25, items = { 8170 }, needs = "Skinning 290.", risks = "Plaguebats silence.", source = "rbWarlock" }
F{ id = "skin_frostsaber", name = "Frostsaber cats", kind = "gather", min = 56, max = 60, zone = "Winterspring", gph = 22,
items = { 15422, 8170 }, needs = "Skinning 300.", source = "rbHunter" }
F{ id = "skin_warbear", name = "Shardtooth bears", kind = "gather", min = 57, max = 60, zone = "Winterspring", gph = 19,
items = { 15419, 8170 }, needs = "Skinning 300.", notes = { SHAMAN = "Cure Disease for Rabies." }, source = "rbHunter" }
F{ id = "skin_devilsaur", name = "Devilsaurs", kind = "gather", min = 54, max = 56, zone = "Un'Goro Crater", gph = 18,
reports = "up to 30g an hour", items = { 15417 }, needs = "Skinning 280.",
risks = "Strong elites; only six spawns and every skinner farms them.", source = "rbHunter" }
F{ id = "skin_wpl_bears", name = "Diseased bears", kind = "gather", min = 51, max = 56, zone = "Western Plaguelands", gph = 18,
items = { 8170 }, needs = "Skinning 280.", source = "rbHunter" }
F{ id = "skin_dragonkin", name = "Black dragonkin camps", kind = "gather", min = 50, max = 54, zone = "Burning Steppes", gph = 12,
drops = "About 5 Black Dragonscale, 27 Rugged and 17 Thick Leather an hour.", items = { 15416, 8170, 4304 },
needs = "Skinning 270.", risks = "Elite, few spawns; the Black Drake may be immune to Fire.",
notes = { SHAMAN = "Enhancement with a Dense Weightstone; Elemental should use lightning, not Flame Shock." }, source = "rbShaman" }
F{ id = "skin_tanaris", name = "Scorpid Scale", kind = "gather", min = 40, max = 47, zone = "Tanaris", gph = 10,
items = { 8154 }, needs = "Skinning 235.", source = "rbHunter" }
F{ id = "fish_deviate", name = "School of Deviate Fish", kind = "gather", min = 11, max = 20, zone = "The Barrens (oasis pools)", gph = 5,
items = { 6522 }, needs = "A fishing pole.", risks = "Kolkar centaurs at the pools.", source = "rb" }
F{ id = "fish_sagefish", name = "Sagefish schools", kind = "gather", min = 11, max = 40, zone = "Silverpine Forest to Stranglethorn Vale", gph = 1,
items = { 21071 }, needs = "Fishing 130.", source = "rb" }
F{ id = "fish_water", name = "Patch of Elemental Water", kind = "gather", min = 41, max = 60, zone = "Azshara", gph = 28,
items = { 7070 }, needs = "Fishing 300.", notes = { SHAMAN = "Water Walking at the pool." }, source = "rbShaman" }
F{ id = "fish_wreckage", name = "Floating Wreckage", kind = "gather", min = 28, max = 60, zone = "Tanaris, Feralas and Azshara coasts",
reports = "about 91g in 4 hours; 100g in 5 hours", needs = "Fishing 205.", source = "rbDruid" }

-- Professions, services and other (rankedboost crafting page, Dec 21 2026).
F{ id = "writs", name = "Craftsman's Writs", kind = "profession", min = 10, max = 60, zone = "Capital cities",
route = "Turn in writs for gold and reputation; sell spares. Journeyman up to 1g, Expert (level 20) 2g 50s, Artisan (level 35) 6g.",
needs = "Alchemy, Blacksmithing, Engineering, Leatherworking or Tailoring.",
risks = "One-time per character since Dec 8. Waylaid Crates (from level 10) pay out similarly: see the Waylaid Crates module.",
source = "rbCraft" }
F{ id = "flasks", name = "Raid flasks and protection potions", kind = "profession", min = 60, max = 60, zone = "Any city",
route = "Brew Flasks and Greater Fire Protection Potions and sell them to raiders.", items = { 13468 },
needs = "Alchemy 290-300; recipes from Blackrock Spire, Scholomance and Stratholme bosses. A flask needs a Black Lotus.",
source = "rbCraft" }
F{ id = "chimaerok", name = "Dirge's Kickin' Chimaerok Chops", kind = "profession", min = 60, max = 60, zone = "Isle of Dread, Feralas",
route = "Kill the Chimaerok elites (10-minute respawn): one round gives about 12 meat, about 60 chops. Sell to raiders.",
needs = "Cooking 300 and the recipe chain from Tanaris.", source = "rbCraft" }
F{ id = "disenchant", name = "Disenchant greens and Arcane Salvager", kind = "profession", min = 10, max = 60, zone = "Anywhere",
route = "Disenchant unwanted greens and sell the dust, essences and shards. Arcane Salvager (Enchanting 140, Runed Golden Rod) runs 15 minutes on a 1-hour cooldown.",
needs = "Enchanting.", source = "rbCraft" }
F{ id = "vendor_recipes", name = "Resell limited vendor recipes", kind = "other", min = 10, max = 60, zone = "Recipe vendors",
route = "Buy limited-supply recipes (Free Action Potion, Superior Mana Potion) and resell them on the auction house. Vendors restock one every 1-2.5 hours.",
needs = "Starting gold.", risks = "Skip recipes that bind on pickup.", source = "rbCraft" }
F{ id = "lockpicking", name = "Lockpicking chests and lockboxes", kind = "other", min = 14, max = 60, zone = "Five chest zones; capital cities",
classes = { "ROGUE" }, route = "Open world chests (about 9 silver each at auction) and charge players to open their lockboxes in a city.",
needs = "Lockpicking 70-225.", source = "rbCraft" }
F{ id = "mage_portals", name = "Sell city portals", kind = "other", min = 40, max = 60, zone = "Capital cities", classes = { "MAGE" },
route = "Offer portals in Trade, agree a fee, invite, cast, disband. Portals at 40 (two capitals) and 50 (the third).",
items = { 17032 }, needs = "Portal spells and Runes of Portals (20 silver each).", risks = "Charge more than the rune.",
source = "rbMage" }
F{ id = "warlock_summons", name = "Summoning for tips", kind = "other", min = 20, max = 60, zone = "Dungeon and raid entrances",
classes = { "WARLOCK" }, route = "Offer Ritual of Summoning (learned at 20) to groups that need a member at the door.",
needs = "Ritual of Summoning, Soul Shards, two helpers to click the portal.", source = "wiki", classic = true }
