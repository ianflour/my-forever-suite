local _, ns = ...
-- WoW Forever's world events, how to get the most out of each, from the community guides
-- (warcraftmaps.com, wofwforever.com, wowforever.be, warcrafttavern.com, loreforeverwow.com,
-- azeroth.wiki). Same shape as the secrets (see Data.lua), plus: when (the dates as the game files
-- give them: Blizzard hasn't announced a calendar for Forever), reset (when your ticks clear:
-- "year", "month" or "week"; a year starting in December counts on into January), and per step
-- h = { zone, x, y }: the Horde spot where it differs from the Alliance one.
ns.SecretsEvents = {
{
key = "darkmoon", name = "Darkmoon Faire", status = "event", reset = "month", reward = 19291,
when = "Monthly for a week from the Monday after the first Saturday, 04:00 realm time; Elwynn Forest and Mulgore in turn (4–10 January 2027 in Elwynn, not confirmed)",
desc = "The cheapest 14-slot bag in the game, a 10% damage buff, and level 60 trinkets from card decks. "
.. "Tickets come from turn-ins: get them done in as few, high-tier turn-ins as you can.",
note = "Guides disagree on reputation per turn-in (100 or 250). Mini-games give nothing.",
steps = {
{ "Before it opens, pick the turn-in with the most tickets per item you can supply: level 30+: 1 Big Black Mace "
.. "(Kerri Hicks) or 1 Turtle Scale Leggings (Chronos) = 12 tickets. Level 40+: 6 Thorium Widgets = 20. Skip "
.. "Green Fireworks and Coarse Weightstones." },
{ "No profession? Yebb Neblegear takes animal parts: 5 Small Furry Paws, Torn Bear Pelts, Soft Bushy Tails or "
.. "Vibrant Plumes, or (level 40+) 10 Evil Bat Eyes for 20 tickets. Farm or buy them early: prices rise in Faire week." },
{ "Free 5 tickets per character: the Faire's barker quest from Melnan Darkstone (Ironforge) or Kruban "
.. "Darkblade (Orgrimmar). Do it on every alt that goes.", "Ironforge", h = { "Orgrimmar" } },
{ "The Faire in Elwynn Forest: just south of Goldshire.", "Elwynn Forest", 42, 70 },
{ "The Faire in Mulgore: at the foot of the Thunder Bluff lift.", "Mulgore", 37, 38 },
{ "Sayge: answer 1, then 1 for Dark Fortune of Damage (+10% damage, 2 hours, lost on death, every 4 hours). "
.. "1 then 2 gives +25 to all resistances." },
{ "50 tickets to Gelvas Grimegate: the Darkmoon Storage Box, a 14-slot bag from level 6. Get this first on every "
.. "character. After that, Greater Darkmoon Prize (40) for level 46–50 gear or recipes.", item = 19291 },
{ "Level 45–60 creatures drop Darkmoon cards. A full deck to Professor Thaddeus Paleo gives a level 60 trinket "
.. "(Blue Dragon, Maelstrom, Twisting Nether, Heroism); the Aces drop from dungeon bosses. Sell loose cards otherwise." },
{ "Pets: Wood Frog and Tree Frog Boxes from Flik (limited stock: come early). Jubling from Morja for 2 Dark Iron "
.. "Ale Mugs (Plugger Spazzring, Blackrock Depths)." },
},
},
{
key = "winterveil", name = "Feast of Winter Veil", status = "event", reset = "year",
when = "15 December 2026 to 2 January 2027; presents under the tree from 25 December",
desc = "Two short chains (one ends in a random profession recipe), a lot of experience at level 10, reputation, "
.. "and presents for every character. Do the Greench chain on every alt of 30 and up: each one rolls another recipe.",
note = "Metzen is held at one of two camps (Searing Gorge or Tanaris). The Hero of the Day needs 300 Cooking.",
steps = {
{ "Buy Recipe: Gingerbread Cookie and Holiday Spices from the Smokywood Pastures goblins (Wulmort Jinglepocket, "
.. "Kaymard Copperpinch). You also need 5 Small Eggs (birds in Westfall and Loch Modan, or the auction house: buy "
.. "them early) and 1 Ice Cold Milk from an innkeeper. Wrapping paper is only sold now.",
"Ironforge", 33.5, 66.6, h = { "Orgrimmar", 53.2, 66.5 } },
{ "Greatfather Winter is Here! (level 10, from the goblins), then Treats for Greatfather Winter: 5 Gingerbread "
.. "Cookies and the milk for a Gift Pack (10 Light Leather, Mageroyal or Copper Bars, or 4 Linen), about 1,650 "
.. "experience and Steamwheedle reputation.", "Ironforge", 32.9, 65.5, h = { "Orgrimmar", 52.4, 68.9 } },
{ "The Reason for the Season (level 10): Goli Krumn sends you to Historian Karnik in the Hall of Explorers "
.. "(Horde: Furmund to Sagorne Creststrider in the Valley of Wisdom). Each character needs its own book.",
"Ironforge", 29.9, 60.3, h = { "Orgrimmar", 50.7, 65.3 } },
{ "The Feast of Winter Veil: take the book to King Magni Bronzebeard (Horde: Cairne Bloodhoof in Thunder Bluff) "
.. "for Ironforge or Thunder Bluff reputation.", "Ironforge", 39.6, 55.5, h = { "Thunder Bluff", 59.6, 51.5 } },
{ "Stolen Winter Veil Treats (level 30, from the goblins) sends you to the Strange Snowman by Growless Cave. "
.. "You're a Mean One...: kill The Abominable Greench (level 36 elite: the kill counts for the whole group).",
"Alterac Mountains", 35.5, 72.4, quest = 6983 },
{ "A Smokywood Pastures' Thank You! to Greatfather Winter: the Special Gift, one random recipe (about 1 in 6 "
.. "each): Green Holiday Shirt, Edge of Winter, Winter's Might, Snowmaster 9000, Gloves of the Greatfather, Elixir "
.. "of Frost Power. Keep yours, sell the rest.", "Ironforge", 32.9, 65.5, h = { "Orgrimmar", 52.4, 68.9 } },
{ "Metzen the Reindeer (level 40, from the goblins: you get a satchel with Reindeer Dust). Free him at the Dark "
.. "Iron camp in Searing Gorge, or at the Southsea camp in Tanaris (73.2, 48.0). Reward: 5 Preserved Holly, "
.. "Steamwheedle reputation, and 20 fruitcakes by mail.", "Searing Gorge", 68.5, 34.6 },
{ "With 300 Cooking: The Hero of the Day. The Holly Preserver also swaps 1 Deeprock Salt (rock elementals in "
.. "the Badlands) and 5 gold for 5 Preserved Holly: check the auction house price first.",
"Ironforge", 34.7, 68.5, h = { "Orgrimmar", 53.4, 67.3 } },
{ "Extras: /kiss a Winter Reveler in an inn once an hour (Mistletoe, Fresh Holly or Snowflakes). The PX-238 Winter "
.. "Wondervolts (by the Ironforge gates, Orgrimmar zeppelin tower, Booty Bay docks...) give a 30-minute costume. "
.. "Red Winter Hats drop in Blackrock Depths, Lower Blackrock Spire and Stratholme, Green ones in Dire Maul West, "
.. "Scholomance and Upper Blackrock Spire: they sell.", "Dun Morogh", 53.2, 35.7, h = { "Durotar", 50.0, 13.5 } },
{ "From 25 December, under the tree: every character gets 2 presents (food), 3 at level 10 (Wand of Holiday "
.. "Cheer), 4 at level 20 (a pet), all 5 at level 40 (Ticking Present: Mechanical Greench, 5 Preserved Holly, "
.. "maybe a recipe). Log in every alt.", "Ironforge", 32.9, 65.5, h = { "Orgrimmar", 52.4, 68.9 } },
},
},
{
key = "lunar", name = "Lunar Festival", status = "event", reset = "year",
when = "2 to 15 February 2027 (from the game files)",
desc = "Visit the Elders across the world for Coins of Ancestry; 50 coins buy every reward.",
steps = {
{ "The Lunar Festival (level 1) from the Lunar Festival Emissary or Herald.", "Stormwind City", 61.7, 75.7,
h = { "Orgrimmar", 51.0, 70.5 } },
{ "Visit the capital Elders first (Elder Bronzebeard in Ironforge, Elder Hammershout in Stormwind, Elder Darkcore "
.. "in the Undercity), then those along the zones you're levelling in. Each gives a coin." },
{ "Elune's Blessing (level 40) from Valadar Starsong in Moonglade: Elune's Lantern and a fireworks pack.",
"Moonglade", 53.6, 35.3 },
{ "Spend the coins on the recipes first (Pattern: Festival Dress and Festival Suit, Schematic: Cluster Launcher, "
.. "rocket schematics from Fariel Starsong): they're the ones that sell.", "Moonglade", 53.8, 35.3 },
},
},
{
key = "noblegarden", name = "Noblegarden", status = "event", reset = "year",
when = "29 March 2027 (from the game files)",
desc = "Brightly Colored Eggs in the starting zones hold candy and the tuxedo and dress pieces.",
note = "Sources disagree on how long it lasts (one day or more).",
steps = {
{ "Loot Brightly Colored Eggs in Elwynn Forest, Dun Morogh, Teldrassil, Tirisfal Glades, Durotar or Mulgore: "
.. "pick a quiet zone.", "Elwynn Forest", h = { "Durotar" } },
{ "Keep or sell the White Tuxedo Shirt, Black Tuxedo, Black Tuxedo Pants and Elegant Dress: tailored ones "
.. "sell for 1–2 gold, so these do too." },
},
},
{
key = "childrensweek", name = "Children's Week", status = "event", reset = "year",
when = "A week, date not in the game files yet (May in past years)",
desc = "Take an orphan around the world for a pet (Alliance: Piglet's Collar, Rat Cage, Turtle Box or "
.. "Curmudgeon's Payoff) and an autograph.",
steps = {
{ "Before you start: buy Tigule's Strawberry Ice Cream (one per orphan) from the vendor.",
"Stormwind City", 61.3, 75.0, h = { "Orgrimmar", 52.2, 69.1 } },
{ "Children's Week (level 10) from the Orphan Matron, then your orphan's chain from the orphan next to her.",
"Stormwind City", 56.3, 54.0, h = { "Orgrimmar", 70.7, 25.2 } },
{ "Alliance tour: Spooky Lighthouse, The Bough of the Eternals, The Stonewrought Dam, Jaina's Autograph, You "
.. "Scream, I Scream... Horde: Down at the Docks, Gateway to the Frontier." },
{ "Hand in for the pet: A Warden of the Alliance (Alliance). Do it on alts for the other pets." },
},
},
{
key = "hallowsend", name = "Hallow's End", status = "event", reset = "year",
when = "Every year from 18 October, for 15 days",
desc = "Quick innkeeper candy quests in every capital and Pumpkin Treats from a few quests.",
steps = {
{ "Chicken Clucking for a Mint (level 10) from the innkeeper.", "Ironforge", 18.1, 51.5,
h = { "Undercity", 67.7, 38.2 } },
{ "Flexing for Nougat (level 10) from the innkeeper.", "Stormwind City", 60.4, 75.2, h = { "Orgrimmar", 54.2, 68.5 } },
{ "Dancing for Marzipan (Darnassus or Thunder Bluff innkeeper) and Incoming Gumdrop (Talvash del Kissel in "
.. "Ironforge or Kali Remik in Durotar).", "Ironforge", 36.4, 3.6, h = { "Durotar", 56.1, 74.2 } },
{ "Hallow's End Treats for Jesper! or for Spoops!: 30 Pumpkin Treats.", "Stormwind City", 56.5, 51.8,
h = { "Orgrimmar", 71.4, 22.8 } },
{ "Level 25: Crashing the Wickerman Festival and The Power of Pine (Sergeant Hartman), or Stinking Up "
.. "Southshore (Darkcaller Yanka): 15 treats each.", "Hillsbrad Foothills", 50.0, 57.4, h = { "Tirisfal Glades", 55.6, 69.9 } },
},
},
{
key = "fishing", name = "Stranglethorn Fishing Extravaganza", status = "event", reset = "week",
when = "Every Sunday, for 2 hours",
desc = "The first to bring 40 Speckled Tastyfish wins; rare fish trade for fishing gear any time in the contest.",
steps = {
{ "Once: Could I get a Fishing Flier? (level 35) from Barrus or Grinkle.", "Ironforge", 28.2, 75.0,
h = { "Orgrimmar", 53.2, 70.7 } },
{ "Before Sunday: stock lures (Aquadynamic Fish Attractors or Bright Baubles) and stand at a coastal pool when it starts." },
{ "40 Speckled Tastyfish to Riggle Bassbait in Booty Bay: first one wins the grand prize.", "Stranglethorn Vale", 27.4, 76.9 },
{ "Rare fish to Fishbot 5000: Brownell's Blue Striped Racer (Nat Pagle's Extreme Anglin' Boots), Keefer's "
.. "Angelfish (Lucky Fishing Hat), Dezian Queenfish (fishing line).", "Stranglethorn Vale", 26.8, 76.5 },
},
},
}
