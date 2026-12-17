local _, ns = ...
-- WoW Forever's secrets, from the community guides (wowclassicforever.info, warcraftmaps.com,
-- wowhandbook.com). Each step: text, zone (a map name, found in the game), x, y (0-100), and
-- what shows it done: quest = a quest you've handed in, item = an item you have. Steps without
-- either you tick off yourself. A step with spots but no zone: the guides don't say which map.
-- status: "solved", "partial" (the end isn't known yet) or "beta"
-- (only seen on the beta servers). note: where the guides disagree.
ns.SecretsData = {
{
key = "dawnwaker", name = "Dawn Waker", status = "partial", reward = 276188,
desc = "A long chain found by the community: from Zephras Isle north through the old night elf lands. Part one "
.. "gives the sword Eluvi'ana; the end of the chain isn't known yet.",
note = "The guides disagree on the end: Prince Tortheldrin in Dire Maul, or the Arcanum of Binding and back to Altairus.",
steps = {
{ "Get the Ancient Heirloom ring on Zephras Isle and keep it on.", "Zephras Isle" },
{ "Get the Night Watchman's Torch in Duskwood (see its own secret).", "Duskwood", item = 280612 },
{ "Light the torch at the Ruins of Ban'aethal to find the Ancient Hilt.", nil, 58.1, 24.1 },
{ "Talk to Ealaane Nimbuswalker.", nil, 65.9, 74.4 },
{ "Find the Ancient Skyborne Blade: it lies at one of four spots (this is one; the others are 50.4 44.3, "
.. "66.3 43.2 and 59.9 82.2).", nil, 48.9, 72.7, item = 276188 },
{ "Mordent Evenshade of the Shen'dralar.", nil, 35.1, 46.5 },
{ "Underwater chest in Azshara for the Abyssal Mote.", "Azshara", 66.0, 54.1 },
{ "Follow the clues north through Darkshore, Ashenvale, Azshara, Winterspring and Mount Hyjal.", "Darkshore" },
{ "Climb the Tower of Althalaxx and kill Athrikus Narassin at the top.", "Darkshore", 56.4, 26.5 },
{ "Star of Elune: a hidden Shen'dralar vault, ground floor of the ogre temple in southern Feralas.", "Feralas", 58.5, 71.6 },
{ "Dire Maul: the chain stops here for now.", "Feralas" },
},
},
{
key = "torch", name = "Night Watchman's Torch", status = "solved", reward = 280612, level = 1,
desc = "A dead Night Watch guard in western Duskwood gives a quest you hand straight back to him. The torch "
.. "lights hidden things for other secrets.",
note = "Datamined spots for the guard: 17.0 54.8, 17.2 54.4 and 23.4 33.4.",
steps = {
{ "Find the dead Night Watch guard in western Duskwood.", "Duskwood", 17.0, 54.8 },
{ "Take and hand in An Unfortunate End: you get the torch.", "Duskwood", 17.0, 54.8, quest = 98372, item = 280612 },
},
},
{
key = "cozybag", name = "Cozy Sleeping Bag", status = "solved", reward = 211527, level = 14,
desc = "A chain with no quest giver: you click your way across both continents to a reusable sleeping bag "
.. "that gives bonus experience like resting.",
steps = {
{ "\"...and that note you found\": click the Burned-Out Remains (Alliance: the wrecked cart at Alexston "
.. "Farmstead). You then visit the other side's spot too.", "Westfall", 37.0, 50.0, quest = 79007 },
{ "Horde: the burnt tower south of Camp Taurajo; the next quest is on a board nailed to it.", "The Barrens", 46.0, 74.0, quest = 79008 },
{ "Stepping Stones: the camp north-east of Sun Rock Retreat; click the Pocket Litter on a box.", "Stonetalon Mountains", 40.6, 52.4, quest = 79192 },
{ "Scramble: climb the hill north of the camp and jump to the Mound of Dirt.", "Stonetalon Mountains", 39.6, 49.8, quest = 79980 },
{ "Wet Job: drop onto the carved dwarf heads of Stonewrought Dam; the Eagle Figurine is on the easternmost.", "Loch Modan", 49.4, 12.9, quest = 79974 },
{ "Eagle's Fist: at Thoradin's Wall use the cart on the Hillsbrad side, go through the wall's room; the "
.. "Messenger Bag hangs on the right.", "Hillsbrad Foothills", 87.3, 49.6, quest = 79975 },
{ "This Must Be The Place: open the Hastily Rolled-Up Satchel below the bag.", "Hillsbrad Foothills", 87.3, 49.6, quest = 79976, item = 211527 },
},
},
{
key = "alcaz", name = "Alcaz Operative Insignia", status = "solved", reward = 279471, level = 48,
desc = "From Alcaz Prison to a toy that disguises you as a Defias for 10 minutes.",
note = "The guides disagree on The Questioner: most say leave him alive at first, Mason Connery needs his key.",
steps = {
{ "In Alcaz Prison take The Man in the Iron Chains from Mason Connery.", "Dustwallow Marsh", quest = 96335 },
{ "Don't kill The Questioner first; clear on, then get his Ornate Shackle Key.", "Dustwallow Marsh" },
{ "Bring the key back to Mason Connery.", "Dustwallow Marsh" },
{ "Mason's Note: the Moonbrook inn, upstairs under the loose floorboards: the Document Box.", "Westfall", 43.4, 67.8 },
{ "Gather six Fractured Insignias and put them together.", nil, item = 279471 },
},
},
{
key = "coldflame", name = "Coldflame Saber", status = "partial", class = "MAGE", reward = 276631, level = 21,
desc = "A mage sword: the Blade of Silverlaine and the Scroll of the Saber.",
note = "Where the Scroll of the Saber comes from isn't documented yet.",
steps = {
{ "Get the Blade of Silverlaine from Baron Silverlaine in Shadowfang Keep (it can take many runs).", "Silverpine Forest" },
{ "Find the Scroll of the Saber.", nil },
{ "Use the scroll on the blade.", nil, item = 276631 },
},
},
{
key = "lyn", name = "Lyn the Ignored", status = "solved",
desc = "A hidden rare necromancer in the City of Dalaran dungeon who only comes with the Tome of Dalaran.",
note = "The guides disagree where to use the tome: the purple rune in the tunnel, or the circle in the small room over the water.",
steps = {
{ "Shadowfang Keep: kill Archmage Arugal; the Black Tome lies on the table up the stairs behind him.", "Silverpine Forest", item = 276561 },
{ "Ambermill: use the Black Tome at the Ambermill Leyline Focus beside Archmage Ataeric.", "Silverpine Forest", 63.4, 64.3, item = 275989 },
{ "City of Dalaran dungeon: kill Atrexis the Grave Knight and go through the sewer.", nil },
{ "Where the sewer turns right to the surface, go straight into the tunnel and use the tome on the purple rune.", nil },
{ "Kill Lyn the Ignored.", nil },
},
},
{
key = "redbag", name = "Red Bag", status = "solved", level = 55,
desc = "Once a Season of Discovery warrior rune chain, now for everyone: a 16-slot bag, Sun Shades and a toy.",
steps = {
{ "Beach Bot: the Half-Buried Mech on Tanaris' south coast.", "Tanaris", 59.2, 91.5 },
{ "Mechanical Romance, Frosty Favors: Nami in Everlook.", "Winterspring", 61.2, 37.0 },
{ "Red Bag Blues: the Red Bag on the table at the remote camp.", "Burning Steppes", 53.0, 24.8 },
{ "Poachers Den, Bookin it Back, Rift Away.", nil },
{ "Beat Harvest Golem V000-A (elite) and loot the Mech Arm.", nil },
},
},
{
key = "silverwaves", name = "Silver of the Waves", status = "solved",
desc = "A hidden quest in Loch Modan for a Repurposed Hair Band.",
steps = {
{ "Dive to the Discarded Fishing Toolbox (the threshadons around are higher level).", "Loch Modan", 45.6, 43.4 },
{ "Loot the Monogrammed Silver Hair Clip (K.D.): it starts the quest.", "Loch Modan", 45.6, 43.4 },
{ "Bring it to Khara Deepwater, the fishing vendor.", "Loch Modan", 39.5, 39.2 },
},
},
{
key = "rotheap", name = "Malignant Root", status = "solved", faction = "Alliance", level = 31,
desc = "A ring for the innards of a wandering elite in the Wetlands.",
note = "Nightveiled Rotheap was also seen at 20.2 27.4, 29.8 23.2 and 26.8 41.8.",
steps = {
{ "Kill Nightveiled Rotheap (elite, wanders) for the Rotheap Innards.", "Wetlands", 19.6, 43.4 },
{ "Give the innards to Rethiel the Greenwarden.", "Wetlands", 56.2, 40.5 },
},
},
{
key = "banner", name = "Scarlet Banner", status = "solved", reward = 278030,
desc = "Four echoes for the busts in the Scarlet Monastery library: a banner for your campfire.",
steps = {
{ "Arathi Echo: behind the barn at Go'shek Farm.", "Arathi Highlands", 62.2, 54.5, item = 215427 },
{ "Theramore Echo: the Theramore graveyard.", "Dustwallow Marsh", 63.7, 42.4, item = 215428 },
{ "Swamp Echo: the tree at Splinterspear Junction.", "Swamp of Sorrows", 16.8, 53.6, item = 215425 },
{ "Graveyard Echo: the Scarlet Monastery graveyard.", "Tirisfal Glades", item = 215426 },
{ "In the library wing use the echoes on the busts in order: Blake Godwyn, Primwell Skye, Janet Kaitway, "
.. "Brother Paxwell.", "Tirisfal Glades", item = 278030 },
},
},
{
key = "tashkal", name = "Ta'shkal", status = "solved", class = "HUNTER", level = 57,
desc = "A hunter pet: a cat with the old corrupted cat look.",
steps = {
{ "Pick up the Corrupted Cat Figurine in the fel pool of Felblood Scar (it can be anywhere around the pool).", "Mount Hyjal", 47.0, 75.0, item = 276909 },
{ "Click the Lonely Lantern south of Mourning's Rest, when no other hunter is using it.", "Mount Hyjal", 26.5, 65.2 },
{ "Tame Ta'shkal.", nil },
},
},
{
key = "gustjumper", name = "Musical Gustjumper", status = "solved",
desc = "A frog pet on Zephras Isle that likes your singing.",
steps = {
{ "Go to the frogs on the log north-west of Valanaar, above the waterfall.", "Zephras Isle", 51.5, 72.3 },
{ "Target a frog and /sing.", "Zephras Isle", 51.5, 72.3 },
{ "Click the frog that hops onto the log and learn the pet.", "Zephras Isle", 51.5, 72.3 },
},
},
{
key = "slime", name = "Excitable Slime", status = "solved", faction = "Horde",
desc = "A pet from the Undercity canals that you dance with.",
steps = {
{ "Buy Nutritious Slime Sludge from Boyle by the Apothecarium.", "Undercity", 55.4, 64.1 },
{ "Stand on dry ground, find the slime in the canal and /dance at it until it's friendly.", "Undercity" },
{ "Take WRIGGLE quickly, hand in one sludge and learn the pet.", "Undercity" },
},
},
{
key = "crocolisk", name = "Baby Crocolisk", status = "beta", faction = "Alliance", level = 50,
desc = "A pet from the Sewer Beast in the Stormwind canals.",
steps = {
{ "Find the Sewer Beast (level 50 elite) in the Stormwind canals; bring a group.", "Stormwind City" },
{ "Loot the Baby Crocolisk and learn it.", nil },
},
},
{
key = "snake", name = "Embrace of the Viper", status = "solved", class = "DRUID", level = 20,
desc = "Five Wailing Caverns pieces; wearing all of them turns your Cat Form into a snake.",
steps = {
{ "Collect the five pieces: each drops from a different Wailing Caverns boss.", "The Barrens" },
{ "Wear all five and shift into Cat Form.", nil },
},
},
{
key = "strahnbrad", name = "Strahnbrad Mystery", status = "beta", reward = 277206, level = 25,
desc = "A note from the Syndicate in Alterac for a caster cloak.",
steps = {
{ "Kill Syndicate Wizards or Argus Shadow Mages until a Singed Note drops (about 1 in 10).", "Alterac Mountains", 60.0, 43.0, item = 213421 },
{ "Use the note to start Strahnbrad Mystery.", "Alterac Mountains", quest = 95534 },
{ "Kill the Ancient Fire Elemental in the ruined village.", "Alterac Mountains", 60.0, 45.5 },
{ "Hand in at Southshore (Alliance) or Tarren Mill (Horde).", "Hillsbrad Foothills", item = 277206 },
},
},
{
key = "relics", name = "Early Relics", status = "beta", faction = "Horde", level = 5,
desc = "A hidden Horde quest on Zephras Isle for a druid idol or shaman totem.",
steps = {
{ "Hand in Welcome to Shen'dar Village and talk to Illaya Amberwind and Coriella Calmbreeze.", "Zephras Isle" },
{ "Take Meddlesome Mages from Illaya Amberwind.", "Zephras Isle" },
},
},
{
key = "blackmarket", name = "Riverglades Black Market", status = "solved", level = 60,
desc = "Goblins in Powderfuse Port sell rare things at fixed prices, and run a black market auction.",
steps = {
{ "Mister Graphed in the striped tent: the Gift of Galloping (10% mount speed for 15 days) and rare materials.", "Riverglades", 78.2, 51.9 },
{ "Madam Swyndle: the Black Market Auction House.", "Riverglades" },
},
},
}
