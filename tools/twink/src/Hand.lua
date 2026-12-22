-- Hand-picked BiS lists from forevertwinking.com ("Hand-Picked Best in Slot Lists" on the bracket pages),
-- for brackets ForeverTwink otherwise fills from foreverbattlegrounds.com. Read Dec 18 2026: level 29 has none yet,
-- level 39 has one (Hunter, Beast Mastery Utility). Item IDs matched by name in the client's ItemSparse table.
-- Level 29 Discipline priest: datamined Dec 21 2026 (best per slot among atlas1000's items a level 29 can get,
-- stats from WoWSims Forever's item database). Levels 29 and 39 Retribution and Holy paladin: datamined the same way Dec 22 2026,
-- with drops from monsters of any level and Naxxramas left out. Same layout as GearFB.lua; build.lua adds these builds after the foreverbattlegrounds.com ones.
local _, ns = ...
ns.Data.Hand = {
	[29] = {
		PALADIN = {
			builds = {
				{
					name = "Retribution Battleground (datamined)",
					summary = "The best item each faction can get at this level in every slot, from atlas1000's loot lists and WoWSims Forever's item stats (Dec 22). Scored for battlegrounds with Seal of Command: a slow two-hander's damage counts most, then Stamina, Strength, hit, crit and Agility. Drops from monsters of any level were checked; raids that aren't open (Naxxramas) were left out.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 252455,
								name = "Defender's Leather Helm",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							A = {
								id = 7746,
								name = "Explorers' League Commendation",
							},
							H = {
								id = 19537,
								name = "Scout's Medallion",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							A = {
								id = 279839,
								name = "Spellguard Pauldrons",
							},
							H = {
								id = 279842,
								name = "Battle Spaulders",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							A = {
								id = 6751,
								name = "Mourning Shawl",
							},
							H = {
								id = 4643,
								name = "Grimsteel Cape",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 1488,
								name = "Avenger's Armor",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 3228,
								name = "Jimmied Handcuffs",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 6906,
								name = "Algae Fists",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							A = {
								id = 20126,
								name = "Highlander's Plate Girdle",
							},
							H = {
								id = 20207,
								name = "Defiler's Plate Girdle",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							both = {
								id = 250523,
								name = "Veteran's Silvered Chain Leggings",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							A = {
								id = 20129,
								name = "Highlander's Plate Greaves",
							},
							H = {
								id = 20210,
								name = "Defiler's Plate Greaves",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 19517,
								name = "Protector's Band",
							},
							H = {
								id = 272067,
								name = "Insurgent's Band",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 9538,
								name = "Talvash's Gold Ring",
							},
							H = {
								id = 19513,
								name = "Legionnaire's Band",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21119,
								name = "Talisman of Arathor",
							},
							H = {
								id = 21120,
								name = "Defiler's Talisman",
							},
						},
						{
							slot = "MAINHAND",
							label = "Two-Hand",
							A = {
								id = 279841,
								name = "Defender of Dalaran",
							},
							H = {
								id = 6687,
								name = "Corpsemaker",
							},
						},
					},
				},
				{
					name = "Holy Battleground Healer (datamined)",
					summary = "The best item each faction can get at this level in every slot, from atlas1000's loot lists and WoWSims Forever's item stats (Dec 22). Scored for battlegrounds: Stamina weighs more than healing, then mana per 5 sec, Intellect and armor; a one-hander and shield beat the two-handers here. Drops from monsters of any level were checked; raids that aren't open (Naxxramas) were left out.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 250501,
								name = "Acolyte's Chain Helm",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							A = {
								id = 7746,
								name = "Explorers' League Commendation",
							},
							H = {
								id = 272075,
								name = "Darkspear Warding Pendant",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							A = {
								id = 279839,
								name = "Spellguard Pauldrons",
							},
							H = {
								id = 4197,
								name = "Berylline Pads",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							A = {
								id = 19533,
								name = "Caretaker's Cape",
							},
							H = {
								id = 19529,
								name = "Battle Healer's Cloak",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 250521,
								name = "Acolyte's Silvered Chain Shirt",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 9448,
								name = "Spidertank Oilrag",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 888,
								name = "Naga Battle Gloves",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							A = {
								id = 20099,
								name = "Highlander's Cloth Girdle",
							},
							H = {
								id = 20164,
								name = "Defiler's Cloth Girdle",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							both = {
								id = 250526,
								name = "Acolyte's Silvered Chain Leggings",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							both = {
								id = 9450,
								name = "Gnomebot Operating Boots",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 19525,
								name = "Lorekeeper's Ring",
							},
							H = {
								id = 19521,
								name = "Advisor's Ring",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							both = {
								id = 273806,
								name = "Dark Horde Band",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21119,
								name = "Talisman of Arathor",
							},
							H = {
								id = 21120,
								name = "Defiler's Talisman",
							},
						},
						{
							slot = "MAINHAND",
							label = "Main Hand",
							both = {
								id = 2816,
								name = "Death Speaker Scepter",
							},
						},
						{
							slot = "OFFHAND",
							label = "Shield",
							A = {
								id = 274290,
								name = "Painwalker Buckler",
							},
							H = {
								id = 17508,
								name = "Forcestone Buckler",
							},
						},
					},
				},
			},
		},
		PRIEST = {
			builds = {
				{
					name = "Discipline Battleground Healer (datamined)",
					summary = "The best item a level 29 can get in each slot, from atlas1000's loot lists and WoWSims Forever's item stats (Dec 21). Scored for battlegrounds: Stamina weighs more than healing, then Intellect, Spirit and armor. Drops from monsters of any level were checked: the only better one, Glacial Mantle, drops from Grobbulus in Naxxramas, which isn't open.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 253975,
								name = "Filigreed Pristine Circlet",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							A = {
								id = 7746,
								name = "Explorers' League Commendation",
							},
							H = {
								id = 272075,
								name = "Darkspear Warding Pendant",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							both = {
								id = 4197,
								name = "Berylline Pads",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							A = {
								id = 19533,
								name = "Caretaker's Cape",
							},
							H = {
								id = 19529,
								name = "Battle Healer's Cloak",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 9623,
								name = "Civinad Robes",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 9448,
								name = "Spidertank Oilrag",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 253913,
								name = "Pristine Gloves",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							A = {
								id = 20099,
								name = "Highlander's Cloth Girdle",
							},
							H = {
								id = 20164,
								name = "Defiler's Cloth Girdle",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							both = {
								id = 253987,
								name = "Pristine Leggings",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							A = {
								id = 20096,
								name = "Highlander's Cloth Boots",
							},
							H = {
								id = 279843,
								name = "Enchanted Sandals",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							both = {
								id = 9447,
								name = "Electrocutioner Lagnut",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 19525,
								name = "Lorekeeper's Ring",
							},
							H = {
								id = 19521,
								name = "Advisor's Ring",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21119,
								name = "Talisman of Arathor",
							},
							H = {
								id = 21120,
								name = "Defiler's Talisman",
							},
						},
						{
							slot = "MAINHAND",
							label = "Main Hand",
							both = {
								id = 271767,
								name = "Healer's Staff",
							},
						},
						{
							slot = "RANGED",
							label = "Ranged",
							A = {
								id = 7001,
								name = "Gravestone Scepter",
							},
							H = {
								id = 6806,
								name = "Dancing Flame",
							},
						},
					},
				},
			},
		},
	},
	[39] = {
		PALADIN = {
			builds = {
				{
					name = "Retribution Battleground (datamined)",
					summary = "The best item each faction can get at this level in every slot, from atlas1000's loot lists and WoWSims Forever's item stats (Dec 22). Scored for battlegrounds with Seal of Command: a slow two-hander's damage counts most, then Stamina, Strength, hit, crit and Agility. Drops from monsters of any level were checked; raids that aren't open (Naxxramas) were left out.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 7719,
								name = "Raging Berserker's Helm",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							both = {
								id = 7731,
								name = "Ghostshard Talisman",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							both = {
								id = 10774,
								name = "Fleshhide Shoulders",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							both = {
								id = 10776,
								name = "Silky Spider Cape",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 10328,
								name = "Scarlet Chestpiece",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 272186,
								name = "Overgrown Cuffs",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 250566,
								name = "Officer's Gauntlet",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							both = {
								id = 10329,
								name = "Scarlet Belt",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							both = {
								id = 10330,
								name = "Scarlet Leggings",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							A = {
								id = 20113,
								name = "Highlander's Leather Boots",
							},
							H = {
								id = 20187,
								name = "Defiler's Leather Boots",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 271910,
								name = "Theramore Signet",
							},
							H = {
								id = 272066,
								name = "Insurgent's Band",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 19515,
								name = "Protector's Band",
							},
							H = {
								id = 19512,
								name = "Legionnaire's Band",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21118,
								name = "Talisman of Arathor",
							},
							H = {
								id = 21116,
								name = "Defiler's Talisman",
							},
						},
						{
							slot = "MAINHAND",
							label = "Two-Hand",
							A = {
								id = 6830,
								name = "Bonebiter",
							},
							H = {
								id = 7723,
								name = "Mograine's Might",
							},
						},
					},
				},
				{
					name = "Holy Battleground Healer (datamined)",
					summary = "The best item each faction can get at this level in every slot, from atlas1000's loot lists and WoWSims Forever's item stats (Dec 22). Scored for battlegrounds: Stamina weighs more than healing, then mana per 5 sec, Intellect and armor; a one-hander and shield beat the two-handers here. Drops from monsters of any level were checked; raids that aren't open (Naxxramas) were left out.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 250501,
								name = "Acolyte's Chain Helm",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							both = {
								id = 10769,
								name = "Glowing Eye of Mordresh",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							both = {
								id = 19507,
								name = "Inquisitor's Shawl",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							A = {
								id = 19532,
								name = "Caretaker's Cape",
							},
							H = {
								id = 19528,
								name = "Battle Healer's Cloak",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 250521,
								name = "Acolyte's Silvered Chain Shirt",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 279883,
								name = "Mutinous Cuffs",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 250569,
								name = "Prefect's Gauntlet",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							both = {
								id = 250559,
								name = "Prefect's Belt",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							both = {
								id = 250526,
								name = "Acolyte's Silvered Chain Leggings",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							both = {
								id = 254001,
								name = "Gilded Slippers",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 19524,
								name = "Lorekeeper's Ring",
							},
							H = {
								id = 19520,
								name = "Advisor's Ring",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							A = {
								id = 271915,
								name = "Militant's Band",
							},
							H = {
								id = 272070,
								name = "Darkspear Signet",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21118,
								name = "Talisman of Arathor",
							},
							H = {
								id = 21116,
								name = "Defiler's Talisman",
							},
						},
						{
							slot = "MAINHAND",
							label = "Main Hand",
							both = {
								id = 7721,
								name = "Hand of Righteousness",
							},
						},
						{
							slot = "OFFHAND",
							label = "Shield",
							A = {
								id = 7726,
								name = "Aegis of the Scarlet Commander",
							},
							H = {
								id = 17508,
								name = "Forcestone Buckler",
							},
						},
					},
				},
			},
		},
		HUNTER = {
			builds = {
				{
					name = "Beast Mastery Utility (forevertwinking.com)",
					summary = "Hand-picked by forevertwinking.com: two Nordic Longshanks, Bow of Searing Arrows and Explosive Arrows.",
					gear = {
						{
							slot = "HEAD",
							label = "Head",
							both = {
								id = 10504,
								name = "Green Lens of Stamina",
								source = "Engineering 245",
							},
						},
						{
							slot = "NECK",
							label = "Neck",
							A = {
								id = 19540,
								name = "Sentinel's Medallion",
								source = "Illiyana Moonblaze, Silverwing Sentinels vendor in Ashenvale",
							},
							H = {
								id = 19536,
								name = "Scout's Medallion",
								source = "Kelm Hargunth, Warsong Outriders vendor in the Barrens",
							},
						},
						{
							slot = "SHOULDER",
							label = "Shoulder",
							A = {
								id = 279879,
								name = "Rune-Etched Epaulets",
								source = "Quest: The Web of Magic, Hillsbrad Foothills",
							},
							H = {
								id = 10774,
								name = "Fleshhide Shoulders",
								source = "Glutton, Razorfen Downs",
							},
						},
						{
							slot = "BACK",
							label = "Back",
							both = {
								id = 274612,
								name = "Waterlogged Burial Shroud",
								source = "Primeval Elemental, The Drowned City",
							},
						},
						{
							slot = "CHEST",
							label = "Chest",
							both = {
								id = 14601,
								name = "Warden's Wraps",
								source = "World drop",
							},
						},
						{
							slot = "WRIST",
							label = "Wrist",
							both = {
								id = 272186,
								name = "Overgrown Cuffs",
								source = "Quest: Rot and Regret, Shen'dralas",
							},
						},
						{
							slot = "HANDS",
							label = "Hands",
							both = {
								id = 10777,
								name = "Arachnid Gloves of the Monkey",
								source = "Tuten'kash, Razorfen Downs",
							},
						},
						{
							slot = "WAIST",
							label = "Waist",
							both = {
								id = 13117,
								name = "Ogron's Sash",
								source = "Small Locked Chest",
							},
						},
						{
							slot = "LEGS",
							label = "Legs",
							A = {
								id = 270115,
								name = "Leggings of Freedom and Sorrow",
								source = "Quest: Jammal'an the Prophet, The Hinterlands",
							},
							H = {
								id = 270115,
								name = "Leggings of Freedom and Sorrow",
								source = "Quest: Return to Fel'Zerul, The Hinterlands",
							},
						},
						{
							slot = "FEET",
							label = "Feet",
							both = {
								id = 9398,
								name = "Worn Running Boots",
								source = "Baelog, Uldaman",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							both = {
								id = 285190,
								name = "Wyvern Heart Band",
								source = "Heartrazor, Thousand Needles",
							},
						},
						{
							slot = "FINGER",
							label = "Finger",
							both = {
								id = 285190,
								name = "Wyvern Heart Band",
								source = "Heartrazor, Thousand Needles",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 21118,
								name = "Talisman of Arathor",
								source = "Samuel Hawke, League of Arathor vendor in Arathi Highlands",
							},
							H = {
								id = 1490,
								name = "Guardian Talisman",
								source = "Quest: The Temple of Atal'Hakkar, Swamp of Sorrows",
							},
						},
						{
							slot = "TRINKET",
							label = "Trinket",
							A = {
								id = 274445,
								name = "Greater Insignia of the Alliance",
								source = "Master Sergeant Biggins, Stormwind City",
							},
							H = {
								id = 274444,
								name = "Greater Insignia of the Horde",
								source = "Brave Stonehide",
							},
						},
						{
							slot = "MAINHAND",
							label = "Main Hand",
							both = {
								id = 9401,
								name = "Nordic Longshank",
								source = "Baelog, Uldaman",
							},
						},
						{
							slot = "OFFHAND",
							label = "Off Hand",
							both = {
								id = 9401,
								name = "Nordic Longshank",
								source = "Baelog, Uldaman",
							},
						},
						{
							slot = "RANGED",
							label = "Ranged",
							both = {
								id = 2825,
								name = "Bow of Searing Arrows",
								source = "World drop",
							},
						},
						{
							slot = "AMMO",
							label = "Ammo",
							both = {
								id = 10579,
								name = "Explosive Arrow",
								source = "Engineering",
							},
						},
						{
							slot = "QUIVER",
							label = "Quiver",
							A = {
								id = 3573,
								name = "Hunting Quiver",
								source = "Quest: Vyrin's Revenge, Loch Modan",
							},
							H = {
								id = 5439,
								name = "Small Quiver",
								source = "Zendo'jian, Orgrimmar",
							},
						},
					},
				},
			},
		},
	},
}
