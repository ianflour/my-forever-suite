-- Hand-curated reference data. Every block names its source; values marked
-- "beta" come from WoW: Forever beta client data and may change.
local _, ns = ...
local D = ns.Data

---------------------------------------------------------------------------
-- XP facts for WoW: Forever (Mocha's guide, forevertwinking.com, foreverupgrade.com)
---------------------------------------------------------------------------
D.XPRules = {
	{ ok = false, text = "There is NO XP-off NPC or toggle in WoW: Forever. Staying at your level is entirely on you - this addon warns, it cannot block server XP." },
	{ ok = true,  text = "Battleground matches themselves give no XP." },
	{ ok = false, text = "Battleground MARK turn-in quests DO give XP below 60 - never turn marks in on a twink." },
	{ ok = false, text = "Quest turn-ins give XP (Twink Helper asks before any turn-in that gives experience at your cap)." },
	{ ok = false, text = "Discovering new areas gives exploration XP - explore travel routes and world PvP spots BEFORE you hit your cap." },
	{ ok = false, text = "Killing non-grey mobs gives XP. 'Curiously Tasty Omelet' and some foods ADD kill XP - only eat them once geared." },
	{ ok = true,  text = "Dungeon rule: with a party member 13+ levels above the strongest enemy you kill, kills award no XP (e.g. level 43 helper for a level 30 boss). Quests and exploration still give XP." },
	{ ok = true,  text = "Do gear quests at the minimum level, save dungeon turn-ins for planned levelling, and leave XP room for the level-cap quests you still need." },
}

---------------------------------------------------------------------------
-- Legacy system (Blizzard Legacy article Sep 2026 via wowforevertierlist.com,
-- foreverupgrade.com, xpoff.com). Account-wide points, up to 16 spent per
-- character, respec at a class trainer. Beta listings, values checked against
-- the live client's perk spells (build 71309, Dec 8 2026).
---------------------------------------------------------------------------
D.Legacy = {
	maxPoints = 16,
	trees = {
		{
			name = "Adventure",
			perks = {
				{ name = "Well Rested", ranks = 5, effect = "+4% rested XP build-up and cap per rank", twink = "Required gate: 5/5 unlocks Talented." },
				{ name = "Talented", ranks = 5, effect = "Talent points start 1 level earlier per rank (level 5 at 5/5)", req = "Well Rested 5/5", twink = "THE twink perk: +5 talent points at 19/29/39/49 (+1 at 59)." },
				{ name = "Thrill of Adventure", ranks = 5, effect = "Regain 1% health/mana over 10s after a non-trivial kill", bgOff = true },
				{ name = "High Alert", ranks = 2, effect = "Detect stealth as if 1 level higher per rank", bgOff = true, twink = "Disabled in battlegrounds - world PvP only." },
				{ name = "Field Guide", ranks = 3, effect = "8% shorter camp-feature cooldown per rank" },
				{ name = "Field Medicine", ranks = 2, effect = "Recently Bandaged 5s shorter per rank", bgOff = true },
				{ name = "Frequent Flier", ranks = 1, effect = "Flight paths 50% cheaper, 20% faster", req = "Field Guide 3/3 (10 pts in tree, beta)" },
			},
		},
		{
			name = "Resourcefulness",
			perks = {
				{ name = "For Great Honor", ranks = 5, effect = "+2% Honor per rank", twink = "Faster honor/rank - Rank 2 unlocks the Greater Insignia trinket." },
				{ name = "Diplomat", ranks = 5, effect = "+2% reputation per rank", twink = "Faster Honored/Revered with Silverwing Sentinels / Warsong Outriders for WSG gear." },
				{ name = "Gourmand", ranks = 3, effect = "Food buffs last longer: +100% at 3/3 (live client)", twink = "Longer Stamina food in BGs." },
				{ name = "Permanence", ranks = 2, effect = "Long buffs last 100% longer and camp benefits 50% longer at 2/2 (live client)", req = "Gourmand 3/3" },
				{ name = "The Quick and the Dead", ranks = 2, effect = "+5% speed while dead per rank; helpful spells free for 1 min per rank after you resurrect", twink = "Free heals after every graveyard rez - great for healers." },
				{ name = "Reagent Economy", ranks = 1, effect = "Class abilities need no vendor reagents; tier 1 camp features free" },
				{ name = "Reinforce", ranks = 5, effect = "20% less durability lost on death at 5/5 (live client)" },
			},
		},
		{
			name = "Professions",
			perks = {
				{ name = "Working Overtime", ranks = 5, effect = "+2% skill-up chance per rank (10% at 5/5, live client; beta listings said 20%)", twink = "Useful while levelling Engineering/LW/Tailoring/Fishing for twink gear." },
				{ name = "Bountiful Harvest", ranks = 5, effect = "+20% Scarce materials per rank" },
				{ name = "Bartering", ranks = 2, effect = "5% lower vendor prices per rank (single beta source)" },
				{ name = "Performance Bonus", ranks = 3, effect = "5% chance of double Merchant's Favor per rank" },
				{ name = "Master Chef", ranks = 5, effect = "6% chance of an extra Cooking result per rank (30% at 5/5, live client)" },
				{ name = "Luremaster", ranks = 2, effect = "25% chance of an extra fish per rank (with lure)", twink = "STV Fishing Extravaganza (Lucky Fishing Hat / Nat Pagle's boots)." },
				{ name = "Dedicated Study", ranks = 1, effect = "Daily +1 to your lowest tradeskill" },
			},
		},
	},
	-- Suggested twink builds. Core = Well Rested 5 + Talented 5 (10 points) on every twink.
	builds = {
		{
			role = "HEALER", name = "Twink Healer",
			points = { ["Well Rested"] = 5, ["Talented"] = 5, ["The Quick and the Dead"] = 2, ["Gourmand"] = 3, ["Reagent Economy"] = 1 },
			why = "15 talents at 19, free heals after each graveyard resurrection, longer food buffs.",
		},
		{
			role = "DAMAGE", name = "Twink Damage / Ranking",
			points = { ["Well Rested"] = 5, ["Talented"] = 5, ["For Great Honor"] = 5, ["Reagent Economy"] = 1 },
			why = "15 talents at 19 and +10% honor to reach Rank 2 (Greater Insignia) faster. Swap For Great Honor into Gourmand 3 + Quick and the Dead 2 once ranked.",
		},
		{
			role = "TANK", name = "Twink Flag Carrier",
			points = { ["Well Rested"] = 5, ["Talented"] = 5, ["Gourmand"] = 3, ["Permanence"] = 2, ["Reagent Economy"] = 1 },
			why = "15 talents at 19, longer Stamina food and party buffs while holding the flag.",
		},
		{
			role = "GEARING", name = "Gearing Up (pre-cap)",
			points = { ["Well Rested"] = 5, ["Talented"] = 5, ["Diplomat"] = 5, ["Reagent Economy"] = 1 },
			why = "While farming WSG reputation for Honored/Revered vendor gear. Respec at a class trainer when done.",
		},
	},
	-- Fast route to 10 account points (xpoff.com, "Guide for 10+ Legacy Points for Forever Twinks")
	earnRoute = {
		"1st character to level 25+",
		"Run that character through all low-level dungeons",
		"1st non-gathering primary profession to 150, then 225 (2 points)",
		"2nd non-gathering primary profession to 150, then 225 (2 points)",
		"3rd, 4th, 5th, 6th non-gathering primaries to 150 on alts (1 point each)",
		"PvP Honor Rank 3 (easy point while twinking)",
		"Dropping a 150+ profession keeps the point - train, level, drop, repeat.",
	},
}

---------------------------------------------------------------------------
-- Races (forevertwinking.com "Racial Traits for Twinks", Mocha's guide).
---------------------------------------------------------------------------
D.Races = {
	Alliance = {
		{ race = "Human", key = "Human", traits = "Ruthless +1% crit; Will to Survive breaks stuns; Perception vs stealth; +10% Spirit" },
		{ race = "Dwarf", key = "Dwarf", traits = "Artisan's Precision +1% hit; Stoneform (bleed/poison/disease removal, -10% physical dmg)" },
		{ race = "Night Elf", key = "NightElf", traits = "Quickness +2% move speed (stacks with boots) & +1% dodge; Elune's Light +10% crit; Shadowmeld" },
		{ race = "Gnome", key = "Gnome", traits = "Escape Artist (root/snare break); Eureka!; +5% max mana/rage/energy" },
		{ race = "High Order Skyborne", key = "Skyborne", traits = "Wind Blessed +2% haste; Walk on Air glide" },
	},
	Horde = {
		{ race = "Undead", key = "Scourge", traits = "Will of the Forsaken (fear/charm/sleep break); Cannibalize; Touch of the Grave" },
		{ race = "Orc", key = "Orc", traits = "Blood Fury +10% AP/SP; Hardiness -20% stun duration; Shatter Curse" },
		{ race = "Troll", key = "Troll", traits = "Berserking +10% haste; Rapid Regeneration; in-combat Regeneration" },
		{ race = "Tauren", key = "Tauren", traits = "Endurance +5% health; War Stomp; Plainsrunning" },
		{ race = "Windshaper Skyborne", key = "Skyborne", traits = "Wind Blessed +2% haste; Skysight +15% speed; Walk on Air" },
	},
}

-- Race each forevertwinking.com level 19 build was simulated / planned with.
D.ClassRaces = {
	DRUID   = { Alliance = "Night Elf / Skyborne", Horde = "Windshaper Skyborne" },
	HUNTER  = { Alliance = "Dwarf",               Horde = "Troll (top sims) / Orc" },
	MAGE    = { Alliance = "Gnome",               Horde = "Undead / Troll / Orc" },
	PALADIN = { Alliance = "Human (Holy) / Dwarf", Horde = "Undead" },
	PRIEST  = { Alliance = "Dwarf / Night Elf (Shadow)", Horde = "Undead / Troll" },
	ROGUE   = { Alliance = "Night Elf / Dwarf",   Horde = "Undead / Orc" },
	SHAMAN  = { Alliance = "Dwarf",               Horde = "Orc / Troll (Enh)" },
	WARLOCK = { Alliance = "Gnome",               Horde = "Undead / Orc" },
	WARRIOR = { Alliance = "Dwarf / Human",       Horde = "Undead / Orc" },
}

---------------------------------------------------------------------------
-- Warsong Gulch vendors & insignia (Mocha's guide)
---------------------------------------------------------------------------
D.WSGVendors = {
	Alliance = { faction = "Silverwing Sentinels", vendor = "Illiyana Moonblaze (Ashenvale)", insignia = "Greater Insignia of the Alliance", insigniaRank = "Corporal (Rank 2)", insigniaVendor = "Master Sergeant Biggins" },
	Horde    = { faction = "Warsong Outriders",    vendor = "Kelm Hargunth (Northern Barrens)", insignia = "Greater Insignia of the Horde", insigniaRank = "Grunt (Rank 2)", insigniaVendor = "Brave Stonehide" },
	items = {
		{ A = "Caretaker's Cape", H = "Battle Healer's Cloak", req = "Honored", cost = "~40s" },
		{ A = "Sentinel's Medallion", H = "Scout's Medallion", req = "Honored", cost = "~2g" },
		{ A = "Lorekeeper's Ring", H = "Advisor's Ring", req = "Honored", cost = "~2g" },
		{ A = "Protector's Band", H = "Legionnaire's Band", req = "Honored", cost = "~2g" },
		{ A = "Outrunner's Bow", H = "Outrider's Bow", req = "Revered", cost = "~1g" },
	},
}

---------------------------------------------------------------------------
-- Level 19 consumables & engineering (Mocha's guide, section 13/14)
---------------------------------------------------------------------------
-- "for" lists class tokens (or ALL); "role" narrows to builds (CASTER, MELEE,
-- FC, HEAL). Item list and effects from Mocha's guide; class assignment follows
-- each item's stat and Mocha's class notes.
local MANA = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "SHAMAN", "WARLOCK" }
local CASTER = { "DRUID", "MAGE", "PALADIN", "PRIEST", "SHAMAN", "WARLOCK" }
local MELEE19 = { "WARRIOR", "ROGUE", "PALADIN", "SHAMAN", "HUNTER", "DRUID" }
D.Consumables19 = {
	{ name = "Frog Leg Stew", note = "Restores 1054 health over 27 sec, seated. The best food at 19: buy from the Auction House", ["for"] = { "ALL" } },
	{ name = "Discombobulator Ray", note = "20 yards: -40 damage and -20% movement for 12 sec, 1-min cooldown, 5 charges. Buy finished rays (Engineering 160 to craft, none to use)", ["for"] = { "ALL" } },
	{ name = "Healing Potion", note = "Lvl 12 - emergency healing", ["for"] = { "ALL" } },
	{ name = "Lesser Mana Potion", note = "Lvl 14 - mana", ["for"] = MANA },
	{ name = "Swiftness Potion", note = "Lvl 5 - movement burst (flag runs, escapes)", ["for"] = { "ALL" } },
	{ name = "Lesser Frenzy Potion", note = "Lvl 15 - +18 attack power for 30 sec", ["for"] = MELEE19, role = "MELEE" },
	{ name = "Shadow Protection Potion", note = "Lvl 17 - absorbs 675-1125 Shadow damage for up to 2 min", ["for"] = { "ALL" } },
	{ name = "Minor Magic Resistance Potion", note = "Lvl 12 - +25 magic resistances for 3 min", ["for"] = { "ALL" } },
	{ name = "Elixir of Minor Fortitude", note = "Lvl 2 - +27 maximum health for 1 hour", ["for"] = { "ALL" } },
	{ name = "Rumsey Rum Black Label", note = "No req - +15 Stamina (225 HP)", ["for"] = { "ALL" } },
	{ name = "Curiously Tasty Omelet", note = "Lvl 15 - +5 Stamina. ADDS KILL XP: only once geared", xp = true, ["for"] = { "ALL" } },
	{ name = "Magic Dust", note = "Lvl 10 - sleep, damage breaks it. Limited drops from Dust Devils in Westfall; can be traded", ["for"] = { "ALL" } },
	{ name = "Strong Anti-Venom", note = "Removes poisons up to level 35, for higher-rank poisons on twinks", ["for"] = { "ALL" } },
	{ name = "Really Sticky Glue", note = "Root. 10 charges from the quest A Solvent Spirit (Min 5), Durotar; they don't come back, so save them for important peels and returns", side = "H", ["for"] = { "ALL" } },
	{ name = "Heavy Runecloth Bandage", note = "First Aid 225 to use; buy finished bandages", ["for"] = { "ALL" } },
	{ name = "Minor Recombobulator", note = "Engineering 140 - breaks Polymorph, restores HP/mana", ["for"] = { "ALL" } },
	{ name = "Big Bronze Bomb", note = "Engineering 140 - AoE damage + short stun", ["for"] = { "ALL" } },
	{ name = "Explosive Sheep", note = "Engineering 150 - chasing explosive", ["for"] = { "ALL" } },
	{ name = "Elixir of Lesser Agility", note = "Lvl 18 - +8 Agility", ["for"] = { "HUNTER", "ROGUE", "DRUID", "SHAMAN", "WARRIOR" }, role = "MELEE" },
	{ name = "Elixir of Minor Strength", note = "No req - +4 Strength", ["for"] = { "WARRIOR", "PALADIN", "SHAMAN", "DRUID" }, role = "MELEE" },
	{ name = "Elixir of Lesser Defense", note = "Lvl 16 - +150 Armor (flag carriers)", ["for"] = { "WARRIOR", "PALADIN", "DRUID", "HUNTER", "MAGE", "SHAMAN" }, role = "FC" },
	{ name = "Lesser Spellblasting Potion", note = "Lvl 15 - +11 spell damage for 30 sec", ["for"] = CASTER, role = "CASTER" },
	{ name = "Minor Wizard Oil", note = "Lvl 5 - +8 spell damage/healing, 30 min (weapon ilvl 5+)", ["for"] = CASTER, role = "CASTER" },
	{ name = "Heavy Sharpening Stone", note = "Lvl 15 - +4 damage on swords/daggers/axes, 30 min", ["for"] = { "WARRIOR", "ROGUE", "PALADIN", "SHAMAN", "HUNTER" }, role = "MELEE" },
	{ name = "Heavy Weightstone", note = "Lvl 15 - +4 damage on maces/staves, 30 min", ["for"] = { "WARRIOR", "PALADIN", "SHAMAN", "DRUID", "ROGUE" }, role = "MELEE" },
	{ name = "Thistle Tea", note = "Lvl 5 - +100 Energy", ["for"] = { "ROGUE" } },
	{ name = "Feathered Arrow", note = "Best level 19 arrows (Mocha) - plus pet food", ["for"] = { "HUNTER" } },
}
-- Higher brackets (My Forever Suite): the classic consumables for levels 20-39, each kept to its bracket by
-- the level ForeverDB gives it (build.lua drops one whose level is over the cap, and names it). The Superior
-- Healing Draught and Combat Healing Potion are foreverbattlegrounds.com's (see BracketPrep).
local MELEE = { "WARRIOR", "ROGUE", "PALADIN", "SHAMAN", "HUNTER", "DRUID" }
D.ConsumablesBracket = {
	[29] = {
		{ name = "Greater Healing Potion", note = "Emergency healing", ["for"] = { "ALL" } },
		{ name = "Mana Potion", note = "Mana", ["for"] = MANA },
		{ name = "Swiftness Potion", note = "Movement burst (flag runs, escapes)", ["for"] = { "ALL" } },
		{ name = "Free Action Potion", note = "Immune to stuns and movement impairing effects for 30s", ["for"] = { "ALL" } },
		{ name = "Rumsey Rum Black Label", note = "+15 Stamina", ["for"] = { "ALL" } },
		{ name = "Elixir of Lesser Fortitude", note = "Maximum health", ["for"] = { "ALL" } },
		{ name = "Elixir of Defense", note = "Armor (flag carriers)", ["for"] = { "ALL" }, role = "FC" },
		{ name = "Elixir of Agility", note = "+15 Agility", ["for"] = { "HUNTER", "ROGUE", "DRUID", "SHAMAN", "WARRIOR" }, role = "MELEE" },
		{ name = "Elixir of Ogre Strength", note = "Strength", ["for"] = { "WARRIOR", "PALADIN", "SHAMAN", "DRUID" }, role = "MELEE" },
		{ name = "Elixir of Fire Power", note = "Fire spell damage", ["for"] = { "MAGE", "WARLOCK" }, role = "CASTER" },
		{ name = "Elixir of Frost Power", note = "Frost spell damage", ["for"] = { "MAGE" }, role = "CASTER" },
		{ name = "Elixir of Lesser Intellect", note = "Intellect", ["for"] = CASTER, role = "CASTER" },
		{ name = "Minor Mana Oil", note = "Mana every 5 seconds on the weapon, 30 min", ["for"] = CASTER, role = "CASTER" },
		{ name = "Solid Sharpening Stone", note = "+6 damage on blades, 30 min", ["for"] = MELEE, role = "MELEE" },
		{ name = "Solid Weightstone", note = "+6 damage on blunt weapons, 30 min", ["for"] = MELEE, role = "MELEE" },
		{ name = "Silk Bandage", note = "First Aid", ["for"] = { "ALL" } },
		{ name = "Heavy Silk Bandage", note = "First Aid", ["for"] = { "ALL" } },
	},
	[39] = {
		{ name = "Superior Healing Draught", note = "Battlegrounds only, once Friendly with the battleground faction (560-720 health)", ["for"] = { "ALL" } },
		{ name = "Combat Healing Potion", note = "Battlegrounds, PvP rank 5 (700-900 health)", ["for"] = { "ALL" } },
		{ name = "Superior Healing Potion", note = "Emergency healing", ["for"] = { "ALL" } },
		{ name = "Greater Mana Potion", note = "Mana", ["for"] = MANA },
		{ name = "Swiftness Potion", note = "Movement burst (flag runs, escapes)", ["for"] = { "ALL" } },
		{ name = "Free Action Potion", note = "Immune to stuns and movement impairing effects for 30s", ["for"] = { "ALL" } },
		{ name = "Rumsey Rum Black Label", note = "+15 Stamina", ["for"] = { "ALL" } },
		{ name = "Elixir of Lesser Fortitude", note = "Maximum health", ["for"] = { "ALL" } },
		{ name = "Elixir of Defense", note = "Armor (flag carriers)", ["for"] = { "ALL" }, role = "FC" },
		{ name = "Lesser Stoneshield Potion", note = "+1000 armor for 90s (flag carriers)", ["for"] = { "ALL" }, role = "FC" },
		{ name = "Elixir of Greater Agility", note = "+25 Agility", ["for"] = { "HUNTER", "ROGUE", "DRUID", "SHAMAN", "WARRIOR" }, role = "MELEE" },
		{ name = "Elixir of Ogre Strength", note = "Strength", ["for"] = { "WARRIOR", "PALADIN", "SHAMAN", "DRUID" }, role = "MELEE" },
		{ name = "Arcane Elixir", note = "Spell damage", ["for"] = CASTER, role = "CASTER" },
		{ name = "Elixir of Fire Power", note = "Fire spell damage", ["for"] = { "MAGE", "WARLOCK" }, role = "CASTER" },
		{ name = "Elixir of Frost Power", note = "Frost spell damage", ["for"] = { "MAGE" }, role = "CASTER" },
		{ name = "Elixir of Greater Intellect", note = "Intellect", ["for"] = CASTER, role = "CASTER" },
		{ name = "Elixir of the Sages", note = "Intellect and Spirit", ["for"] = CASTER, role = "CASTER" },
		{ name = "Lesser Wizard Oil", note = "Spell damage and healing on the weapon, 30 min", ["for"] = CASTER, role = "CASTER" },
		{ name = "Minor Mana Oil", note = "Mana every 5 seconds on the weapon, 30 min", ["for"] = CASTER, role = "CASTER" },
		{ name = "Dense Sharpening Stone", note = "+8 damage on blades, 30 min", ["for"] = MELEE, role = "MELEE" },
		{ name = "Dense Weightstone", note = "+8 damage on blunt weapons, 30 min", ["for"] = MELEE, role = "MELEE" },
		{ name = "Mageweave Bandage", note = "First Aid", ["for"] = { "ALL" } },
		{ name = "Heavy Mageweave Bandage", note = "First Aid", ["for"] = { "ALL" } },
	},
}
D.ConsumableNotes = {
	ALL = "One stone or oil per weapon. Permanent enchants stay on underneath.",
	ROGUE = "Poisons stack with a sharpening stone / weightstone.",
	SHAMAN = "Weapon imbues (Rockbiter / Flametongue) stack with a stone or oil.",
	HUNTER = "Bring arrows and pet food; Feathered Arrows go with the Venomstrike / WSG bow.",
	WARLOCK = "Life Tap for mana between fights; potions for burst windows.",
	PRIEST = "Mana potions + Minor Wizard Oil on the staff for healing.",
	MAGE = "Mana potions; FC set swaps Spellblasting for Elixir of Lesser Defense + Stamina food.",
	PALADIN = "Ret: Strength elixir + stone; Holy: Wizard Oil + mana potions; FC: Defense elixir.",
	DRUID = "Resto: Wizard Oil + mana potions; FC: Defense elixir + Rumsey Rum.",
	WARRIOR = "Hamstring kiter: Agility/Strength elixirs; FC: Defense elixir + Rumsey Rum.",
}

-- Brackets above 19: battleground facts from foreverbattlegrounds.com
-- ("How to queue", Dec 8 2026). Gear for these brackets is on the Gear tab.
D.BracketPrep = {
	[29] = {
		"Arathi Basin opens at level 20 (Warsong Gulch from 10).",
	},
	[39] = {
		"Darkspear Islands opens at level 30, beside Warsong Gulch (10+) and Arathi Basin (20+). Alterac Valley stays 51+.",
		"Superior Healing Draught (level 35, 560-720 health) works in battlegrounds once you're Friendly with the battleground faction.",
		"Combat Healing Potion heals 700-900 from level 35 and unlocks at PvP rank 5.",
		"Forever Twinking's level 39 page has no curated builds yet: it ranks items by your stat weights and approximates crit and dodge with level 19's rates.",
	},
}

D.Prep19 = {
	"Level Fishing before the Stranglethorn Fishing Extravaganza: Lucky Fishing Hat (Keefer's Angelfish) and Nat Pagle's Extreme Anglin' Boots (Brownell's Blue Striped Racer).",
	"Level Leatherworking / Tailoring / Blacksmithing for your class's BoP crafted pieces, craft them, then drop it for Engineering 150 (goggles + Recombobulator).",
	"You can still wear crafted LW/Tailoring gear after dropping the profession. Engineering must be KEPT to wear goggles and use devices.",
	"First Aid 225 for Heavy Runecloth Bandages.",
	"Reach PvP Rank 2 for the Greater Insignia trinket (every build uses it).",
	"Enchants from other players go in the trade window's 'Will not be traded' slot. Ring/necklace enchants and belt buckles need YOUR OWN profession.",
	"Armor kits, oils and scopes depend on the ITEM's level, not yours (e.g. Thick Armor Kit needs item level 25).",
	"Hit caps vs players: 5% melee/ranged, 3% spells (24% dual-wield auto attacks - unreachable).",
	"Stamina gives 15 health per point above 20 (Dec 1 2026 hotfix); food, bandages and potions heal 25% more.",
}

---------------------------------------------------------------------------
-- PvP ranks (foreverbattlegrounds.com "PvP ranks and rewards", updated 3 Dec 2026, checked 8 Dec)
-- Rank Points per match: 100 for a win, 25 for a loss (measured at level 49).
-- Alterac Valley pays no Rank Points. Ranks reset every season.
---------------------------------------------------------------------------
D.Ranks = {
	insigniaHonor = 5250,
	list = {
		{ rank = 1, A = "Private", H = "Scout", total = 750, reward = "Faction tabard" },
		{ rank = 2, A = "Corporal", H = "Grunt", total = 1650, reward = "PvP trinket (Greater Insignia) - every twink build uses it", key = true },
		{ rank = 3, A = "Sergeant", H = "Sergeant", total = 2700, reward = "Faction cloak + 1 Legacy point", legacy = true, key = true },
		{ rank = 4, A = "Master Sergeant", H = "Senior Sergeant", total = 3900, reward = "Faction necklace" },
		{ rank = 5, A = "Sergeant Major", H = "First Sergeant", total = 5250, reward = "Combat potions" },
		{ rank = 6, A = "Knight", H = "Stone Guard", total = 6750, reward = "Elite faction tabard" },
		{ rank = 7, A = "Knight-Lieutenant", H = "Blood Guard", total = 8400, reward = "Battle Standard + 1 Legacy point", legacy = true },
		{ rank = 8, A = "Knight-Captain", H = "Legionnaire", total = 10200, reward = "Epic wrist and waist upgrades" },
		{ rank = 9, A = "Knight-Champion", H = "Centurion", total = 12150, reward = "Epic boot upgrade" },
		{ rank = 10, A = "Lieutenant Commander", H = "Champion", total = 14250, reward = "Epic glove upgrade + 1 Legacy point", legacy = true },
		{ rank = 11, A = "Commander", H = "Lieutenant General", total = 16600, reward = "Black war mount" },
		{ rank = 12, A = "Marshal", H = "General", total = 19100, reward = "Epic leg and shoulder upgrades" },
		{ rank = 13, A = "Field Marshal", H = "Warlord", total = 21750, reward = "Epic chest and helm upgrades + 1 Legacy point", legacy = true },
		{ rank = 14, A = "Grand Marshal", H = "High Warlord", total = 24750, reward = "Weapon arsenal + 1 Legacy point", legacy = true },
	},
	notes = {
		"The Greater Insignia costs 5,250 Honor, has no level requirement and removes slows and every loss-of-control effect (5 min cooldown).",
		"Warsong Gulch, Arathi Basin and Darkspear Islands pay Rank Points at match end; Alterac Valley pays none right now.",
		"There is a weekly Rank Point cap: past it, matches only pay Honor and marks. A missed week is not lost - the cap is on your total.",
		"Your real rank, Rank Points and cap are on the Player vs. Player tab of the character window.",
	},
}

---------------------------------------------------------------------------
-- Macros. Rogue macro: Mocha's guide. Arathi Basin / Darkspear Islands calls:
-- foreverbattlegrounds.com "PvP macros". Warsong Gulch calls: common EFC
-- callouts. Addons cannot send battleground chat, macros can.
---------------------------------------------------------------------------
D.Macros = {
	{ group = "Warsong Gulch (EFC calls)", name = "EFC TUN", body = "/i EFC tunnel" },
	{ group = "Warsong Gulch (EFC calls)", name = "EFC RAMP", body = "/i EFC ramp" },
	{ group = "Warsong Gulch (EFC calls)", name = "EFC ROOF", body = "/i EFC roof" },
	{ group = "Warsong Gulch (EFC calls)", name = "EFC MID", body = "/i EFC midfield" },
	{ group = "Warsong Gulch (EFC calls)", name = "EFC GY", body = "/i EFC at their graveyard" },
	{ group = "Warsong Gulch (EFC calls)", name = "FR INC", body = "/i inc our flag room" },
	{ group = "Arathi Basin", name = "ST", body = "/i st inc" },
	{ group = "Arathi Basin", name = "GM", body = "/i gm inc" },
	{ group = "Arathi Basin", name = "BS", body = "/i bs inc" },
	{ group = "Arathi Basin", name = "LM", body = "/i lm inc" },
	{ group = "Arathi Basin", name = "FA", body = "/i farm inc" },
	{ group = "Darkspear Islands", name = "SC", body = "/i ship inc" },
	{ group = "Darkspear Islands", name = "AT", body = "/i tower inc" },
	{ group = "Darkspear Islands", name = "CA", body = "/i camp inc" },
	{ group = "Darkspear Islands", name = "RU", body = "/i ruins inc" },
	{ group = "Darkspear Islands", name = "MID", body = "/i mid inc" },
	{ group = "Rogue (Mocha)", class = "ROGUE", name = "SS RIP", body = "#showtooltip Sinister Strike\n/startattack\n/cast riposte\n/equipslot 16 Shadowfang\n/equipslot 17 Butcher's Slicer\n/cast Sinister Strike" },
}

---------------------------------------------------------------------------
-- Recent changes that matter to twinks, and data freshness
---------------------------------------------------------------------------
D.Hotfixes = {
	{ date = "Dec 7 2026", text = "Rogues hit much harder (Eviscerate +11%, Deadly Poison +35%, Instant Poison +20%, Garrote/Rupture +18%, Aggression doubled, Hemorrhage and Mutilate up). Holy Shock +20%, Oath of Light about 50% stronger; Protection Paladins deal about 18% less damage but Seal of Fury absorbs 100%. Druid Natural Reaction doubled, Thick Hide 3 armor per level in forms. Shaman Call of Thunder halves Lightning Bolt / Chain Lightning cost, Maelstrom Weapon adds spell hit. Shadow Weaving 3% per stack. Priest and Hunter leftover talents were removed and refunded - check for unspent points." },
	{ date = "Dec 1 2026", text = "Stamina gives 15 health per point above 20 (was 10); food, bandages and healing potions heal 25% more." },
	{ date = "Nov 25 2026", text = "Alterac Valley adjustments - AV awards Honor but no Rank Points." },
}
D.DataDates = {
	{ source = "Forever Twinking (level 19 builds)", date = "Dec 3 2026", note = "live game data, build 71309; rechecked Dec 8" },
	{ source = "Mocha's level 19 guide (xpoff)", date = "Dec 7 2026", note = "Patch 1.60.1 + Dec 1 hotfixes; rechecked Dec 8" },
	{ source = "Forever Battlegrounds (19-59 gear, races, ranks, WSG playbooks)", date = "Dec 8 2026", note = "client 1.60.1.71309 + Dec 7 hotfixes" },
	{ source = "xpoff trinket list, library rings, crafted 29 helms", date = "Dec 2026", note = "community picks per bracket on the Gear tab, checked against ForeverDB" },
	{ source = "Talent specs 19-59 (damagemeters.com, Forever's trees, foreverupgrade.com key talents)", date = "Dec 27 2026", note = "every build checked against Forever's talent trees (client 1.60.1.71619)" },
	{ source = "Wuber guides (summoner Warlock, Wuber Eats Mage)", date = "Dec 27 2026", note = "client data 1.60.1.71619 with hotfixes, Wuber 2.9.25, timesaver.gg price survey" },
	{ source = "Legacy perks", date = "Oct 31 2026", note = "beta listings, values checked against the live client's perk spells (build 71309)" },
}
