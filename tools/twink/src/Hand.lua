-- Hand-picked BiS lists from forevertwinking.com ("Hand-Picked Best in Slot Lists" on the bracket pages),
-- for brackets ForeverTwink otherwise fills from foreverbattlegrounds.com. Read Dec 18 2026: level 29 has none yet,
-- level 39 has one (Hunter, Beast Mastery Utility). Item IDs matched by name in the client's ItemSparse table.
-- Same layout as GearFB.lua; build.lua adds these builds after the foreverbattlegrounds.com ones.
local _, ns = ...
ns.Data.Hand = {
	[39] = {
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
