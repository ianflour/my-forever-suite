-- Wuber service guides, shown on Twink Helper's Wuber tab for the class you look at:
-- WARLOCK: a level 20 Warlock who stays at 20 and sells summons with the Wuber addon.
-- MAGE: a level 60 Mage who delivers conjured food and water with Wuber Eats and sells portals.
-- Warlock sources, read Dec 27 2026:
--   Client data (build 1.60.1.71619, forever-datamine): Ritual of Summoning (spell 698) is learned at level 20 and costs
--     one Soul Shard (item 6265); soul bag sizes from ItemSparse.
--   Wuber 2.9.25 (installed addon, GPL-3.0): the lowest fare is 50 silver (W.MIN_PRICE), a Warlock needs two other
--     players in the group to click the portal, riders pay by trade after the summon, the place list, crews that share
--     shards, "Take turns", the low shard warning and the Earnings page.
--   timesaver.gg "WoW Forever Wuber summon prices" (https://timesaver.gg/blog/wow-forever-wuber-summon-prices): player
--     reported prices, the ritual's 300 mana and 5 second cast, the gold per hour model, the ban and dirty gold warnings.
--     The site sells gold and boosts itself; its prices are forum and Reddit posts, not checked.
--   warcraft.wiki.gg "Warlock abilities (Forever)": what a Warlock knows at 20 (Demon Armor, Ritual of Summoning,
--     Succubus/Incubus quests; Eye of Kilrogg is 22, Sense Demons 24).
-- Talents: Forever's own Demonology tree (damagemeters.com's talent calculator data), checked like Specs.lua.
-- Mage sources, read Dec 27 2026:
--   Client data (build 1.60.1.71619 with the newest hotfixes, forever-datamine): the Conjure Water / Conjure Food ranks
--     (learned at 4-60 and 6-60), the items they make, their level, how many per cast (2 for ranks 1-6, 10 for rank 7),
--     their mana costs (rank 7: 780 / 705 mana, 3 second cast), each drink's and food's restore value after the December
--     hotfix (about 25% more), portals (Stormwind, Ironforge, Orgrimmar, Undercity at 40; Darnassus, Thunder Bluff at 50;
--     850 mana, 10 second cast, Rune of Portals), Teleport: Dalaran at 50. No Ritual of Refreshment in Forever's client.
--     A further "Conjure Water" makes Mountain Spring Water (needs 55, 20 per cast); how it is learned isn't known.
--   Wuber 2.9.25 (installed addon, GPL-3.0) Eats files: the default fee (50 silver, one per order), stacks of 20, the
--     order flow (accept, travel, trade; the buyer types the fee), orders that run out after 30 minutes, two missed orders
--     switching Delivering off, conjured stock gone after about 15 minutes logged out, the Scroll of Liminal Passage.
--   curseforge.com/wow/addons/wuber (Wuber Eats: Start delivering, Order water / Order food, 2.9.2 invites with the
--     buyer's zone, direction and distance; 2.9.5 the scroll). No price survey for food, water or portals was found.
-- Talents: Forever's own trees (damagemeters.com's talent calculator data), checked like Specs.lua.
-- tools/twink/build.lua checks every item id against ForeverDB and that none needs more than the guide's level.
local _, ns = ...

ns.Data.Wuber = {
	WARLOCK = {
		level = 20,
		cap = "20",
		title = "Summoner: a level 20 Warlock who sells summons with Wuber",
		intro = "A level 20 Warlock is the cheapest summoner there is: Ritual of Summoning comes at 20 and never gets better with levels. Keep the character at 20, stand where people want to go, and let Wuber list you with your place and price.",
		sections = {
			{
				title = "How a summon works",
				lines = {
					"Ritual of Summoning: learned from your trainer at level 20. Each summon costs one Soul Shard, 300 mana and a 5 second cast.",
					"Two other players in your group must click the portal (out of combat, next to it). They don't need to be Warlocks: friends, guildmates, or a crew in Wuber.",
					"In Wuber: set your price and your place, then Open. It invites riders, answers \"WTB summon\" lines in chat, opens the trade after the summon and thanks them. It never puts gold in a trade for you.",
					"Riders pay after they land. About one in ten may not pay (timesaver.gg): Wuber's reminder whisper and block list help.",
				},
			},
			{
				title = "Prices",
				lines = {
					"Wuber's lowest fare is 50 silver; riders never see a cheaper driver.",
					"Capital cities with clickers ready: 50 silver to 1 gold. Far zones and dungeon or raid entrances: 2 to 4 gold (Dire Maul 2-4g, Kargath 2g, Winterspring 1-5g, players' posts, Nov-Dec 2026).",
					"Summons sell best where riders don't have the flight path yet. Wuber's Demand line shows which places riders are asking for right now.",
					"Real income is set by riders, not casts: roughly 40 rides an hour is the ceiling with a full queue. Wuber's Earnings page shows your own gold per hour and your best hours.",
				},
			},
			{
				title = "Where to stand",
				lines = {
					"Safest: your capital city, or the neutral goblin towns (Booty Bay, Gadgetzan, Ratchet, Everlook), where guards protect you.",
					"Best paid: dungeon and raid entrances (Blackrock Mountain, Dire Maul, Stratholme, Scholomance, Zul'Farrak, Maraudon, Sunken Temple) and far zones (Winterspring, Silithus, Un'Goro Crater, Felwood). At level 20 those are full of elites and enemy players: stand somewhere quiet, with your clickers.",
					"Getting there at 20: have another Warlock summon you, or a friend carry you through. Then set your Hearthstone at the nearest inn so you can come back.",
					"Watch out: arriving in a new zone discovers areas, and exploration gives experience. Travel your routes before you ding 20, or budget for it.",
				},
			},
			{
				title = "Staying at level 20",
				lines = {
					"Forever has no way to turn experience off. Set Twink Helper's cap to \"20 (summoner)\" so it asks before quest turn-ins at 20, warns on monsters that give experience and alerts on every gain.",
					"No quest turn-ins, no kills of monsters that give experience, no exploring new areas at 20. Battlegrounds give no experience.",
					"The whole level 20 bar is your budget: any experience you do take (a few kills for shards, a new area) only matters if it fills the bar.",
				},
			},
			{
				title = "Soul Shards",
				lines = {
					"Shards don't stack: one per bag slot. Stock up while you level from 18 to 20 (Drain Soul on every kill) and keep spares in the bank.",
					"Soul bags hold only shards and leave your normal bags free (client data): Small Soul Pouch 14 slots, Soul Pouch 24, Felcloth Bag 32. All are made by Tailors and sold on the Auction House.",
					"At 20, Drain Soul gives a shard only from a target that gives experience or honor. Honor works: in battlegrounds (level 20-29) finish enemy players with Drain Soul. Battlegrounds give no experience.",
					"Killing monsters for shards spends your experience budget; with a player 13 or more levels above the monster in your group, kills give no experience. Whether the shard still drops then isn't confirmed for Forever: try one and watch the bar.",
					"Don't spend shards on Healthstones or Soulstones while selling. In a Wuber crew, \"Take turns\" lets the Warlock with the most shards cast next, and Wuber warns when you're low (3).",
				},
			},
			{
				title = "Gear, professions and safety",
				lines = {
					"Gear: wear your level 19 Warlock twink set (Gear tab, level 19): Stamina first, then Intellect for mana. Enchant boots with Minor Speed if you can.",
					"Pet: the Voidwalker (Sacrifice shield) to survive, or the Succubus/Incubus (quest at 20) to Seduce a ganker. Keep Demon Armor up.",
					"Professions: Engineering (Gnomish Cloaking Device, Goblin Rocket Boots) to escape gankers; Tailoring for your own soul bags; First Aid for bandages.",
					"Use friends or guildmates as clickers. Don't multibox with software that copies key presses: Blizzard says that may be penalised. Some players reported bans after summon runs (unconfirmed).",
					"Dirty gold: Blizzard can remove illicitly gained gold and suspend accounts that receive it. Refuse odd payments, like 12 gold for a 2 gold ride, and never sell summons for gold bought with real money.",
				},
			},
		},
		-- Points at 20: 11, or 16 with Legacy Talented 5/5. Demonology for Stamina, armor and a sturdier pet.
		talents = {
			{ points = 11, spec = "Demonology", talents = "Demonic Embrace 5/5, Demonic Aegis 2/2, Fel Vitality 3/3, Improved Voidwalker 1/3",
				note = "15% more Stamina, a stronger Demon Armor, 15% more mana (more casts between drinks) and a tougher Voidwalker." },
			{ points = 16, spec = "Demonology", talents = "Improved Health Funnel 1/2, Demonic Embrace 5/5, Demonic Aegis 2/2, Improved Voidwalker 3/3, Fel Vitality 3/3, Master Summoner 2/2",
				note = "With Talented: Master Summoner puts a dead pet back in seconds, Improved Voidwalker makes Sacrifice absorb more." },
		},
		-- { title, note, items = { { id, note } } }
		items = {
			{ title = "Soul bags", items = {
				{ 22243, "14 slots, shards only." }, { 21340, "24 slots, shards only." }, { 21341, "32 slots, shards only." },
			} },
			{ title = "Getting away", items = {
				{ 4397, "Engineering. Vanish when a ganker shows up." },
				{ 7189, "Engineering. A burst of speed." },
				{ 2459 },
				{ 5634, "Needs level 20: breaks roots and stuns." },
				{ 274445, "PvP rank 2. Breaks stuns and slows." },
				{ 274444, "PvP rank 2. Breaks stuns and slows." },
			} },
			{ title = "Staying alive", items = {
				{ 929, "Cheaper than a Healthstone, which costs a Soul Shard." },
			} },
		},
		sources = "Sources: the game's own data (level 20, one Soul Shard), Wuber 2.9.25, timesaver.gg's Wuber price survey (player posts, Nov-Dec 2026) and warcraft.wiki.gg. Prices change: check what other drivers ask in Wuber.",
	},
	MAGE = {
		level = 60,
		cap = "off",
		title = "Wuber Eats: a level 60 Mage who delivers food and water",
		intro = "Wuber Eats lets Mages sell conjured food and water: buyers order in Wuber, you bring it and trade. Stop at 60: the best water and food, ten per cast, and every portal come at the top level, so there is no cheaper level to park a delivery Mage at.",
		sections = {
			{
				title = "Which level",
				lines = {
					"Level 60: Conjure Water and Conjure Food rank 7 make Conjured Crystal Water and Conjured Cinnamon Roll (they need level 55), 10 per cast. Every lower rank makes 2 per cast (client data).",
					"Crystal Water restores about 43% more than Sparkling Water (rank 6), and the December hotfix raised every drink and food by about 25%. Most buyers are level 60s: they want rank 7.",
					"Rank 6 (water at 50, food at 52) makes Sparkling Water and Sweet Roll for levels 45 and up. Stopping at 52 only serves levellers and leaves out the 60s, so it isn't worth it.",
					"There is no Ritual of Refreshment (mage table) in Forever. The client also has a stronger Conjure Water (Mountain Spring Water, 20 per cast, needs 55), but how to learn it isn't known yet.",
					"At 60 experience doesn't matter: set Twink Helper's Bracket Cap to Off on this character.",
				},
			},
			{
				title = "How Wuber Eats works",
				lines = {
					"In Wuber press Start delivering, set your fee and keep stock in your bags. Buyers press Order water or Order food; you accept, Wuber invites them and shows their zone, direction and distance.",
					"Go to the buyer and open a trade. The buyer types the fee: Wuber never puts gold in a trade. Food and water come in stacks of 20.",
					"An accepted order runs out after 30 minutes, and two orders in a row left unanswered switch Delivering off. Turn it off before you go AFK.",
					"Conjured items vanish after about 15 minutes logged out: conjure fresh stock after each login. Rank 7 costs 780 mana (water) and 705 (food) per 10 items, 3 second casts.",
					"With a Scroll of Liminal Passage ready, Wuber tells your buyers to wait at an inn or in a city, where it can take you.",
				},
			},
			{
				title = "Prices",
				lines = {
					"Wuber's default fee is 50 silver per order, and you can set your own. No price survey for Forever food and water was found: start at 50 silver and raise it when buyers wait or are far away.",
					"Portals: Wuber has no portal orders (its Warlock drivers can take \"portal\" requests as summons). Sell portals in Trade chat or to raid groups; each one costs you a Rune of Portals.",
					"Busy times sell best: before raid nights at Blackrock Mountain and other raid entrances, and evenings in the capitals.",
				},
			},
			{
				title = "Where to stand and travel",
				lines = {
					"Wait in your capital near the bank, auction house or flight master, or at an inn. Teleport home from anywhere (Stormwind, Ironforge, Undercity, Orgrimmar at 20; Darnassus, Thunder Bluff at 30; Dalaran at 50).",
					"Portals for your groups: Stormwind, Ironforge, Undercity and Orgrimmar at 40, Darnassus and Thunder Bluff at 50 (850 mana, 10 second cast).",
					"Raid and dungeon entrances are where water runs out: Blackrock Mountain, Dire Maul, Stratholme, Scholomance. Expect enemy players there on PvP realms.",
				},
			},
			{
				title = "Gear, consumables and safety",
				lines = {
					"Gear: Intellect for a deep mana pool, Spirit for refilling between conjures (you drink your own water anyway), then Stamina to survive the trip. Any level 60 cloth set works; damage doesn't matter.",
					"Carry Runes of Teleportation and Runes of Portals (reagent vendors), Major Mana Potions and your own mana gems. Talents below: Arcane Meditation keeps mana coming while you cast, Frost gives Ice Block and Ice Barrier for the trip.",
					"Dirty gold: Blizzard can remove illicitly gained gold and suspend accounts that receive it. Refuse odd payments, like a big overpayment for one stack. Don't automate with key-copying software.",
				},
			},
		},
		-- Points at 60: 51.
		talents = {
			{ points = 51, spec = "Frost", talents = "Improved Channeling 2/5, Arcane Resilience 3/3, Magic Absorption 2/2, Arcane Concentration 5/5, Arcane Geometry 2/2, Arcane Impact 1/3, Improved Counterspell 2/2, Arcane Meditation 3/3, Frost Warding 2/2, Improved Frostbolt 3/5, Improved Frost Nova 2/2, Permafrost 3/3, Frost Channeling 3/3, Improved Blizzard 1/3, Ice Lance 1/1, Arctic Reach 2/2, Ice Block 1/1, Shatter 2/3, Improved Cone of Cold 3/3, Cold Snap 1/1, Fingers of Frost 1/2, Winter's Chill 5/5, Ice Barrier 1/1",
				note = "Arcane Meditation and Arcane Concentration for mana between conjures; Ice Block, Ice Barrier and Frost Nova to get away from gankers on the way to a buyer." },
		},
		items = {
			{ title = "Reagents", items = {
				{ 17032, "One per portal." }, { 17031, "One per teleport." }, { 17020, "Arcane Brilliance for your raid customers." },
			} },
			{ title = "Mana and travel", items = {
				{ 13444 }, { 213548, "Wuber uses it to send buyers to an inn or a city." }, { 2459 }, { 5634, "Breaks roots and stuns." },
			} },
		},
		sources = "Sources: the game's own data (conjure ranks, items per cast, mana costs, December hotfix values, portals), Wuber 2.9.25 and its CurseForge page. No price survey for food, water or portals was found: check what other Mages charge in Wuber.",
	},
}
