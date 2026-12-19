-- Extra picks per bracket, shown under the gear list on the Gear tab.
-- Sources:
--   xpoff "List WoWForever Twink Trinkets" (Anexa, Dec 2026) and Mocha's reply
--   xpoff "Collect books for powerful rings" (Anexa, Dec 2026)
--   xpoff "29s will be the most OP twink bracket in WoWForever?" (Anexa, Dec 1 2026)
-- tools/build.lua checks every id against ForeverDB, adds the source, required
-- level and faction (from the reputation an item needs), and drops items whose
-- required level is above the bracket.
local _, ns = ...

local INSIGNIA = {
	{ 274445, "PvP rank 2. Removes slows and loss-of-control effects." },
	{ 274444, "PvP rank 2. Removes slows and loss-of-control effects." },
}

local function with(list, extra)
	local out = {}
	for _, x in ipairs(extra) do out[#out + 1] = x end
	for _, x in ipairs(list) do out[#out + 1] = x end
	return out
end

local RINGS = {
	title = "Library rings (quest Greater Friend of the Library, from level 20)",
	note = "Collect the books in the world and turn them in. The rings have no level requirement, but the quest needs level 20. The Books on Map Forever and Books Forever addons, or Leatrix Maps, show where the books are.",
	items = { { 281634 }, { 281635 } },
}

ns.Data.PicksSrc = {
	[19] = {
		{ title = "Trinkets", items = with({
			{ 4381, "Engineering." },
		}, INSIGNIA) },
	},
	[29] = {
		{ title = "Trinkets", items = with({
			{ 10720, "Engineering." },
			{ 21566 }, { 21568 }, { 21120 },
			{ 4397, "Engineering." },
			{ 10716, "Can't be crafted right now, but it's BoE: check the Auction House." },
			{ 10577, "Engineering. Doesn't share a cooldown with Engineering dynamite." },
			{ 260802, "Mocha: not worth it. It shares a cooldown with Engineering bombs and takes a trinket slot." },
			{ 280766 },
			{ 276895, "Horde only." },
		}, INSIGNIA) },
		RINGS,
		{
			title = "Crafted Leatherworking helms",
			note = "Crafted level 29 gear is unusually strong (xpoff, Dec 2026). The patterns drop in the world; the Hood's pattern is also sold.",
			items = { { 252504 }, { 252512 }, { 252513 } },
		},
	},
	[39] = {
		{ title = "Trinkets", items = with({
			{ 1404 }, { 17774 }, { 274615 }, { 2820 }, { 1490 }, { 21118 },
			{ 5079, "Buffed in Forever." },
			{ 10577, "Engineering. Doesn't share a cooldown with Engineering dynamite." },
			{ 10716, "Can't be crafted right now, but it's BoE: check the Auction House." },
			{ 10725, "Engineering." },
			{ 18637, "Engineering." },
		}, INSIGNIA) },
		RINGS,
	},
	[49] = {
		{ title = "Trinkets", items = with({
			{ 270226 }, { 21115 }, { 21567 }, { 11122 }, { 274641 },
			{ 275009, "Like a weaker Tidal Charm: it stuns you too, but the stun on you can be dispelled." },
			{ 19120, "Horde quest." },
			{ 270275, "Alliance quest." },
		}, INSIGNIA) },
		RINGS,
	},
	[59] = {
		{ title = "Trinkets", items = with({
			{ 19024, "Now needs level 50." },
			{ 833, "Buffed in Forever; worth a look, though 59s have many strong trinkets." },
		}, INSIGNIA) },
		RINGS,
	},
}
