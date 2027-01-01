-- Builds Twink Helper's compact gear data from the guide sources in src/ (first written for the
-- ForeverTwink addon, MIT License, Copyright (c) 2026 ForeverTwink contributors)
-- and the installed ForeverDB addon (item names, required levels and sources
-- from the WoW: Forever client tables and drop / vendor / quest data).
--
-- Usage: luajit tools/twink/build.lua ["<AddOns folder>"] (tools/gen_twink.lua runs it for you)
-- Default AddOns folder: D:/World of Warcraft/_forever_/Interface/AddOns
--
-- Writes out/Data.lua next to this file, which tools/gen_twink.lua turns into Twink Helper's data.
-- Edit the sources in src (and the tables below), never the generated files.
local ADDONS = arg[1] or "D:/World of Warcraft/_forever_/Interface/AddOns"
local HERE = (arg[0]:gsub("[^/\\]+$", ""))
local SRC, OUT = HERE .. "src/", HERE .. "out/"

---------------------------------------------------------------------------
-- Hand notes shown on an item's row (source in each note).
---------------------------------------------------------------------------
-- Sources ForeverDB lacks, from the guides.
local MANUAL_SOURCE = {
	[282283] = "Rotheap Innards exchange with Rethiel the Greenwarden, Wetlands (Mocha)",
}

local WARN = {
	[2231] = "Mocha (Nov 15 2026): Inferno Robe isn't obtainable for level 19 twinks right now.",
	[284386] = "Mocha (Dec 6 2026): the tooltip is probably wrong (16-26 Fire); the guide no longer recommends these daggers.",
}

local SKILL = {
	[164] = "Blacksmithing", [165] = "Leatherworking", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting",
	[171] = "Alchemy", [185] = "Cooking", [129] = "First Aid", [755] = "Jewelcrafting", [356] = "Fishing",
}
local STANDING = { [0] = "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local DEFAULT_LABEL = {
	HEAD = "Head", NECK = "Neck", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest", WRIST = "Wrist", HANDS = "Hands",
	WAIST = "Waist", LEGS = "Legs", FEET = "Feet", FINGER = "Finger", TRINKET = "Trinket", MAINHAND = "Main Hand",
	OFFHAND = "Off Hand", RANGED = "Ranged", AMMO = "Ammo", QUIVER = "Quiver",
}
local ALLI, HORDE = 1 + 4 + 8 + 64, 2 + 16 + 32 + 128

---------------------------------------------------------------------------
-- Load sources
---------------------------------------------------------------------------
local ns = { Data = {} }
for _, f in ipairs({ "Builds19", "GearFB", "Mocha19", "FBExtra", "Picks", "Hand", "FU", "Static", "Wuber" }) do
	assert(loadfile(SRC .. f .. ".lua"))("ForeverTwink", ns)
end
local S = ns.Data

-- Every data file the addon's TOC lists (ForeverDB adds files over time), not its API.
local function loadAddon(dir)
	local toc = assert(io.open(ADDONS .. "/" .. dir .. "/" .. dir .. ".toc")):read("*a")
	for f in toc:gmatch("([%w_]+)%.lua") do
		if not f:find("_API$") then assert(loadfile(ADDONS .. "/" .. dir .. "/" .. f .. ".lua"))(dir, {}) end
	end
end
loadAddon("ForeverDB")
local F = assert(ForeverDB, "ForeverDB not found")
local fdbVersion = io.open(ADDONS .. "/ForeverDB/ForeverDB.toc"):read("*a"):match("## Version:%s*(%S+)")
loadAddon("ForeverDB_Full")
local FF = ForeverDBFull or {}
local IINFO = FF.iinfo or F.iinfo or {}

---------------------------------------------------------------------------
-- ForeverDB lookups
---------------------------------------------------------------------------
local function npcName(id) local n = F.npc[id] return n and n[1] end

-- Instance map -> its name (top-level area of that map), continents have UI map bounds.
local continent, instanceName = {}, {}
for _, r in pairs(F.umaa) do continent[r[2]] = true end
do
	local flagsOf = {}
	for _, a in pairs(F.area) do
		local map = a[2]
		if map and not continent[map] and (a[3] or 0) == 0 and a[1] and not a[1]:find("^%*") then
			local fl = a[6] or 0
			if not flagsOf[map] or fl < flagsOf[map] then instanceName[map], flagsOf[map] = a[1], fl end
		end
	end
end

-- Event / summoned bosses ForeverDB has no spawn point for.
local BOSS_ZONE = {
	[9030] = "Blackrock Depths", [9032] = "Blackrock Depths", [9027] = "Blackrock Depths", -- Ring of Law
	[9029] = "Blackrock Depths", [9031] = "Blackrock Depths", [9028] = "Blackrock Depths",
	[10506] = "Scholomance", -- Kirtonos the Herald
}

-- Zone / dungeon of a creature from its first spawn. Returns name, isDungeon.
local zoneCache = {}
-- Exact zone from the terrain: Leatrix Maps ships the area ID of every 33 yard
-- square of ground (its MinimapAreaGrid, from the game's ADT files). Zone map
-- rectangles overlap (Durotar's covers part of the Barrens), so this goes first.
local areaGrid
do
	local f = loadfile(ADDONS .. "/Leatrix_Maps/Leatrix_Maps_Discovery.lua")
	if f then
		local t = {}
		if pcall(f, "Leatrix_Maps", t) then areaGrid = t.MinimapAreaGrid end
	end
	print(areaGrid and "zones: terrain area grid from Leatrix Maps" or "zones: Leatrix Maps not found, using zone map rectangles")
end
local TILE = 1600 / 3
local tiles = {}
local function tileSquares(map, key)
	local id = map .. ":" .. key
	local sq = tiles[id]
	if sq ~= nil then return sq end
	local s = areaGrid[map] and areaGrid[map][key]
	sq = false
	if s then
		sq = {}
		for area, n in s:gmatch("(%d+)%*(%d+)") do
			for _ = 1, tonumber(n) do sq[#sq + 1] = tonumber(area) end
		end
	end
	tiles[id] = sq
	return sq
end
local function areaAt(map, x, y)
	local gx, gy = 32 - y / TILE, 32 - x / TILE -- grid units: tiles from the north west corner
	local tx, ty = math.floor(gx), math.floor(gy)
	local sq = tileSquares(map, ty * 64 + tx)
	if not sq then return nil end
	local col, row = math.floor((gx - tx) * 16), math.floor((gy - ty) * 16)
	local a = sq[row * 16 + col + 1]
	return a and a > 0 and a or nil
end
-- top-level zone of an area (follow parents)
local function zoneArea(a)
	for _ = 1, 8 do
		local r = F.area[a]
		if not r then return nil end
		if (r[3] or 0) == 0 then return r[1] end
		a = r[3]
	end
end
local terrainCache = {}
local function terrainZone(map, x, y)
	if not areaGrid or not x then return nil end
	local k = map .. ":" .. x .. ":" .. y
	if terrainCache[k] ~= nil then return terrainCache[k] or nil end
	-- the grid keeps only discovery areas: look outward up to ~300 yards for the nearest one
	local res
	for r = 0, 9 do
		local counts = {}
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local a = areaAt(map, x + dx * TILE / 16, y + dy * TILE / 16)
					local z = a and zoneArea(a)
					if z then counts[z] = (counts[z] or 0) + 1 end
				end
			end
		end
		local best, n = nil, 0
		for z, c in pairs(counts) do if c > n then best, n = z, c end end
		if best then res = best break end
	end
	terrainCache[k] = res or false
	return res
end

local function zoneOf(kind, id)
	local key = kind .. id
	local c = zoneCache[key]
	if c ~= nil then if c then return c[1], c[2] end return nil end
	local res, dungeon
	if kind == "c" and BOSS_ZONE[id] then zoneCache[key] = { BOSS_ZONE[id], true } return BOSS_ZONE[id], true end
	local spw = F.spw[key] or (FF.spw and FF.spw[key])
	local p = spw and spw[1]
	if p and not continent[p[1]] and instanceName[p[1]] then
		res, dungeon = instanceName[p[1]], true
	elseif p and terrainZone(p[1], p[2], p[3]) then
		res = terrainZone(p[1], p[2], p[3])
	elseif p then
		local map, x, y = p[1], p[2], p[3]
		local best, bestArea
		for _, r in pairs(F.umaa) do
			if r[2] == map and x then
				local u = F.umap[r[1]]
				if u and (u[3] == 3 or u[3] == 4) and x >= r[8] and x <= r[11] and y >= r[9] and y <= r[12] then
					local area = (r[11] - r[8]) * (r[12] - r[9])
					if not bestArea or area < bestArea then best, bestArea = u, area end
				end
			end
		end
		if best then res, dungeon = best[1], best[3] == 4 end
	end
	if not res and F.spm[key] then
		for ui in pairs(F.spm[key]) do local u = F.umap[ui] if u then res, dungeon = u[1], u[3] == 4 break end end
	end
	zoneCache[key] = res and { res, dungeon } or false
	return res, dungeon
end

local function questSide(q)
	local x = F.qx[q]
	local m = x and x[1]
	if type(m) ~= "number" or m <= 0 or m >= 4294967295 then return nil end
	local a, h = m % 2048, m % 2048
	local isA, isH = false, false
	for _, bit in ipairs({ 1, 4, 8, 64 }) do if math.floor(a / bit) % 2 == 1 then isA = true end end
	for _, bit in ipairs({ 2, 16, 32, 128 }) do if math.floor(h / bit) % 2 == 1 then isH = true end end
	if isA and not isH then return "A" end
	if isH and not isA then return "H" end
end

local function rewardQuests(id)
	local out, seen = {}, {}
	for _, q in ipairs(F.rew[id] or {}) do
		local qq = F.quest[q]
		if qq and not (F.qreplaced and F.qreplaced[q]) and not seen[qq[1]] then
			seen[qq[1]] = true
			out[#out + 1] = { id = q, title = qq[1], level = qq[2], min = qq[3], side = questSide(q) }
		end
	end
	table.sort(out, function(a, b) return (a.min or 99) < (b.min or 99) end)
	return out
end

local madeBy = {}
for sp, it in pairs(F.smake or {}) do madeBy[it] = madeBy[it] or {} table.insert(madeBy[it], sp) end

local function craftInfo(id)
	for _, sp in ipairs(madeBy[id] or {}) do
		local sla = F.sla[sp]
		local line = sla and sla[1]
		local skill = line and SKILL[line[1]]
		if skill then
			local rank = (F.skt and F.skt[sp] and F.skt[sp][2]) or line[2] or 0
			return skill, rank
		end
	end
end

-- Generated "where to get it" text and shopping-list group.
local function genSource(id)
	local it = F.item[id]
	local qs = rewardQuests(id)
	if #qs > 0 then
		local parts = {}
		for i = 1, math.min(2, #qs) do
			local q = qs[i]
			parts[#parts + 1] = (q.side and (q.side .. ": ") or "") .. q.title .. (q.min and q.min > 0 and (" (min level " .. q.min .. ")") or "")
		end
		return "Quest: " .. table.concat(parts, " / "), "Quests"
	end
	local skill, rank = craftInfo(id)
	if skill then
		local bind = IINFO[id] and IINFO[id][1]
		return skill .. (rank and rank > 0 and (" " .. rank) or "") .. (bind == 1 and " (bind on pickup)" or ", or the Auction House"), "Crafting & Auction House"
	end
	local fac, stand = it and it[13], it and it[14]
	local v = F.vend[id]
	if v and v[1] then
		-- up to two vendors, so items sold on both sides name both
		local names = {}
		for i = 1, math.min(#v, 2) do
			local zone = zoneOf("c", v[i])
			names[#names + 1] = (npcName(v[i]) or "vendor") .. (zone and (" in " .. zone) or "")
		end
		local who = table.concat(names, " or ")
		if fac and fac > 0 and F.rfac[fac] then
			return ("%s %s, vendor %s"):format(F.rfac[fac], STANDING[stand or 0] or "", who), "Reputation & vendors"
		end
		return "Vendor: " .. who, "Reputation & vendors"
	end
	local d = F.drop[id]
	if d and d[1] then
		local n = #d / 2
		local best, chance = d[1], d[2] or 0
		local zones, zoneDungeon, top, topN = {}, {}, nil, 0
		for i = 1, #d, 2 do
			if (d[i + 1] or 0) > chance then best, chance = d[i], d[i + 1] end
			local z, dun = zoneOf("c", d[i])
			if z then
				zones[z] = (zones[z] or 0) + 1
				zoneDungeon[z] = dun
				if zones[z] > topN then top, topN = z, zones[z] end
			end
		end
		local rank = F.npc[best] and F.npc[best][5] or 0
		-- many mobs: name the place, not one mob
		if n > 3 and rank == 0 then
			if top and topN >= n / 2 then
				if zoneDungeon[top] then return "Drops in " .. top, "Dungeon: " .. top end
				return "Drops from mobs in " .. top, "World drops"
			end
			local lv = F.world[id]
			return "World drop" .. (lv and (" (mobs level %d+)"):format(lv) or ""), "World drops"
		end
		local zone, dungeon = zoneOf("c", best)
		local pct = ""
		if chance > 0 then
			local v = chance / 100
			pct = v >= 1 and (" (%d%%)"):format(math.floor(v + 0.5)) or v >= 0.1 and (" (%.1f%%)"):format(v) or " (<0.1%)"
		end
		local txt = (npcName(best) or "a creature") .. (zone and (", " .. zone) or "") .. pct
		if dungeon and zone then return txt, "Dungeon: " .. zone end
		return "Drops from " .. txt, "World drops"
	end
	local od = F.odrop[id]
	if od and od[1] then
		local o = F.obj[od[1]]
		return "From " .. ((o and o[1]) or "an object"), "Other"
	end
	local idr = F.idrop[id]
	if idr and idr[1] then
		local c = F.item[idr[1]]
		return "Inside " .. ((c and c[1]) or "a container"), "Other"
	end
	if F.world[id] then return ("World drop (mobs level %d+)"):format(F.world[id]), "World drops" end
end

-- Group for hand-written source text (same rules the addon used at runtime).
local PROF = { "Leatherworking", "Tailoring", "Blacksmithing", "Engineering", "Enchanting", "Alchemy", "Fishing", "Cooking", "Auction House" }
local dungeonNames, npcByName = {}, {}
do
	local seen = {}
	for _, n in pairs(instanceName) do if not seen[n] then seen[n] = true dungeonNames[#dungeonNames + 1] = n end end
	table.sort(dungeonNames, function(a, b) return #a > #b end)
	for id, n in pairs(F.npc) do if n[1] and (not npcByName[n[1]] or (F.spw["c" .. id] and not F.spw["c" .. npcByName[n[1]]])) then npcByName[n[1]] = id end end
end
local function category(source)
	if not source or source == "" then return "Unknown source" end
	if source:find("^Quest") or source:find("Reward from") or source:find("Fishing Extravaganza") then return "Quests" end
	if source:find("PvP rank") or source:find("PvP quartermaster") then return "PvP rank" end
	if source:find("vendor") or source:find("Honored") or source:find("Revered") or source:find("Friendly") or source:find("exchange") then return "Reputation & vendors" end
	for _, p in ipairs(PROF) do if source:find(p) then return "Crafting & Auction House" end end
	local plain = source:gsub("%s*%b()", ""):gsub("%s+$", "")
	-- a known dungeon named anywhere in the text
	for _, dn in ipairs(dungeonNames) do
		local short = dn:gsub("^The ", "")
		if plain:find(dn, 1, true) or plain:find(short, 1, true) then return "Dungeon: " .. dn end
	end
	-- a bare creature name: look up where it lives
	local npcId = npcByName[plain:match("^([^,;]+)")]
	if npcId then
		local z, dun = zoneOf("c", npcId)
		if z and dun then return "Dungeon: " .. z end
		if z then return "World drops" end
	end
	if plain:find("^Drops") or plain:find("World drop") then return "World drops" end
	return "Other"
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local items, curated, classic = {}, {}, {}
local function want(id) if id then items[id] = true end end
for id, s in pairs(S.ItemSources or {}) do
	curated[id] = s.source
	if s.classic then classic[id] = true end
end
local function noteEntry(e)
	want(e.id)
	if e.source and not curated[e.id] then curated[e.id] = e.source end
	if e.classic then classic[e.id] = true end
end
for _, c in pairs(S.FT19) do for _, b in ipairs(c.builds) do for _, g in ipairs(b.gear) do
	for _, side in ipairs({ "both", "A", "H" }) do if g[side] then noteEntry(g[side]) end end
end end end
for _, t in pairs(S.FB) do for _, c in pairs(t) do for _, b in ipairs(c.builds) do for _, g in ipairs(b.gear) do
	for _, side in ipairs({ "both", "A", "H" }) do if g[side] then noteEntry(g[side]) end end
end end end end
for _, src in ipairs({ S.Hand or {}, S.FU or {} }) do for _, t in pairs(src) do for _, c in pairs(t) do for _, b in ipairs(c.builds) do for _, g in ipairs(b.gear) do
	for _, side in ipairs({ "both", "A", "H" }) do if g[side] then noteEntry(g[side]) end end
end end end end end

-- Extra picks per bracket (trinkets, rings, crafted helms): faction from the
-- reputation an item needs, left out when its required level is over the bracket.
local REP_SIDE = { [509] = "A", [890] = "A", [730] = "A", [510] = "H", [889] = "H", [729] = "H" }
local PICK_SIDE = { [274445] = "A", [274444] = "H", [276895] = "H", [19120] = "H", [270275] = "A" }
local Picks, picksDropped = {}, {}
for br, groups in pairs(S.PicksSrc) do
	local out = {}
	for _, g in ipairs(groups) do
		local list = {}
		for _, x in ipairs(g.items) do
			local id = x[1]
			local it = assert(F.item[id], "pick " .. id .. " is not in ForeverDB")
			assert(not (F.nyi and F.nyi["i" .. id]), "pick " .. id .. " is not in the game")
			if (it[3] or 0) <= br then
				want(id)
				local side = PICK_SIDE[id] or REP_SIDE[it[13] or 0] or ""
				list[#list + 1] = table.concat({ id, side, x[2] or "" }, "\t")
			else
				picksDropped[#picksDropped + 1] = ("%s (req %d) at %d"):format(it[1], it[3], br)
			end
		end
		out[#out + 1] = { title = g.title, note = g.note, items = list }
	end
	Picks[br] = out
end

-- The Wuber guides' items (src/Wuber.lua): in the game and usable at the guide's level.
for class, guide in pairs(S.Wuber) do
	for _, g in ipairs(guide.items) do
		for _, x in ipairs(g.items) do
			local it = assert(F.item[x[1]], class .. " Wuber item " .. x[1] .. " is not in ForeverDB")
			assert(not (F.nyi and F.nyi["i" .. x[1]]), class .. " Wuber item " .. x[1] .. " is not in the game")
			assert((it[3] or 0) <= guide.level, class .. " Wuber item " .. x[1] .. " needs level " .. tostring(it[3]))
			want(x[1])
		end
	end
end

-- Mocha's guide names items only in text: resolve every [Name] to an id.
local byName = {}
for id, it in pairs(F.item) do
	if it[1] and not (F.nyi and F.nyi["i" .. id]) then byName[it[1]] = byName[it[1]] or {} table.insert(byName[it[1]], id) end
end
local function hasSource(id) return F.rew[id] or madeBy[id] or F.vend[id] or F.drop[id] or F.odrop[id] or F.idrop[id] or F.world[id] end
local function resolve(name)
	local list = byName[name] or byName[(name:gsub(" of [%w' ]+$", ""))]
	if not list then return nil end
	for _, id in ipairs(list) do if items[id] then return id end end
	table.sort(list)
	for _, id in ipairs(list) do if hasSource(id) then return id end end
	return list[1]
end
local ItemIDs, unresolved = {}, {}
for _, c in pairs(S.Mocha19) do
	for _, g in ipairs(c.gear or {}) do for _, s in ipairs(g.slots) do
		for n in s.text:gmatch("%[(.-)%]") do
			local id = resolve(n)
			if id then ItemIDs[n] = id want(id) else unresolved[#unresolved + 1] = n end
		end
	end end
end

-- Consumables, by name: their ids (for the counts in your bags and the tooltips), dropping any whose level
-- is over its bracket's cap.
local ConsumableIDs, overLevel = {}, {}
local function consumable(c, cap)
	local id = resolve(c.name)
	if not id then unresolved[#unresolved + 1] = c.name return end
	local req = F.item[id] and tonumber(F.item[id][3])
	if req and req > cap then overLevel[#overLevel + 1] = c.name .. " (" .. req .. " > " .. cap .. ")" c.over = true return end
	ConsumableIDs[c.name] = id
	want(id)
end
for _, c in ipairs(S.Consumables19) do consumable(c, 19) end
for cap, list in pairs(S.ConsumablesBracket) do
	for _, c in ipairs(list) do consumable(c, cap) end
end

local function clean(s) return (tostring(s or ""):gsub("[\t\n]", " ")) end
-- How you can get an item, for the marks on each gear row: Q = a quest reward, D = drops in a dungeon,
-- A = can be bought on the Auction House (it doesn't bind on pickup and isn't a quest item).
-- Binding: ForeverDB's iinfo covers only some items, so fall back to the client's own item data, datamined
-- by forever-datamine (ItemSparse.csv in its newest dump, written by `fdm.py csv ItemSparse`; Bonding: 0 none,
-- 1 on pickup, 2 on equip, 3 on use, 4 quest item). ITEMSPARSE names another file.
local BONDING = {}
do
	local path = os.getenv("ITEMSPARSE")
	if not path then
		local latest = io.open(HERE .. "../../../forever-datamine/dumps/LATEST")
		local dir = latest and latest:read("*a"):gsub("%s+$", "")
		if latest then latest:close() end
		path = dir and dir ~= "" and (dir .. "/ItemSparse.csv") or ""
	end
	local fh = io.open(path)
	if fh then
		local function fields(line)
			local out, i, n = {}, 1, #line
			while i <= n + 1 do
				if line:sub(i, i) == '"' then
					local j, buf = i + 1, {}
					while true do
						local q = line:find('"', j, true)
						if not q then buf[#buf + 1] = line:sub(j) i = n + 2 break end
						buf[#buf + 1] = line:sub(j, q - 1)
						if line:sub(q + 1, q + 1) == '"' then buf[#buf + 1] = '"' j = q + 2
						else i = q + 2 break end
					end
					out[#out + 1] = table.concat(buf)
				else
					local c = line:find(",", i, true) or (n + 1)
					out[#out + 1] = line:sub(i, c - 1)
					i = c + 1
				end
			end
			return out
		end
		local head = fields(fh:read("*l"))
		local idCol, bondCol
		for k, v in ipairs(head) do if v == "ID" then idCol = k elseif v == "Bonding" then bondCol = k end end
		for line in fh:lines() do
			local f = fields(line)
			local id = tonumber(f[idCol])
			if id then BONDING[id] = tonumber(f[bondCol]) end
		end
		fh:close()
	else
		print("note: " .. path .. " not found, Auction House marks use ForeverDB only")
	end
end

-- A also covers items ForeverDB has seen listed on any realm's Auction House.
local markStats = { Q = 0, D = 0, A = 0, noBind = 0, seen = 0 }
local seenAH = {}
for _, t in ipairs({ FF.ahprice or {}, F.ahprice or {} }) do
	for _, house in pairs(t) do for id in pairs(house) do seenAH[id] = true end end
end
local function marks(id, cat)
	local m = ""
	if rewardQuests(id)[1] or cat == "Quests" then m = m .. "Q" end
	local dun = cat and cat:find("^Dungeon") and true
	local d = F.drop[id]
	if not dun and d then
		for i = 1, #d, 2 do
			local _, isDun = zoneOf("c", d[i])
			if isDun then dun = true break end
		end
	end
	if dun then m = m .. "D" end
	local bind = BONDING[id] or (IINFO[id] and IINFO[id][1])
	if seenAH[id] then m = m .. "A" markStats.seen = markStats.seen + 1
	elseif bind == nil then markStats.noBind = markStats.noBind + 1
	elseif bind ~= 1 and bind ~= 4 then m = m .. "A" end
	for c in m:gmatch(".") do markStats[c] = markStats[c] + 1 end
	return m
end
local Items, stats = {}, { gen = 0, curated = 0, none = 0, reqq = 0 }
for id in pairs(items) do
	local it = F.item[id]
	local name = it and it[1] or "?"
	local req = it and it[3] or 0
	local reqq = ""
	local src, cat = curated[id] or MANUAL_SOURCE[id], nil
	if src then
		cat = category(src)
		stats.curated = stats.curated + 1
		if cat == "Other" then local _, c2 = genSource(id) if c2 then cat = c2 end end
	else
		src, cat = genSource(id)
		if src then stats.gen = stats.gen + 1 else stats.none = stats.none + 1 end
	end
	if not src then src = "Source not confirmed in ForeverDB" end
	if (req or 0) == 0 then
		local qs = rewardQuests(id)
		if qs[1] and qs[1].min and qs[1].min > 0 then req, reqq = qs[1].min, "q" stats.reqq = stats.reqq + 1 end
	end
	Items[id] = table.concat({ clean(name), req and req > 0 and req or "", reqq, clean(src), cat or "Unknown source", classic[id] and "1" or "", clean(WARN[id]), marks(id, cat) }, "\t")
end

---------------------------------------------------------------------------
-- Builds: one string per build, "SLOT\tlabel\trefA\trefH" lines.
-- ref = id[:enchantSpell[:suffix]], refH "=" = same item for both factions.
---------------------------------------------------------------------------
local Enchants = {}
local function ref(e)
	if not e then return "" end
	local base = F.item[e.id] and F.item[e.id][1]
	local suffix = ""
	if base and e.name and e.name ~= base and e.name:sub(1, #base) == base then suffix = e.name:sub(#base + 1):gsub("^%s+", "") end
	if e.enchantSpell then
		local prev = Enchants[e.enchantSpell]
		assert(not prev or prev == e.enchant, "enchant name differs for spell " .. e.enchantSpell)
		Enchants[e.enchantSpell] = e.enchant
	end
	local r = tostring(e.id)
	if e.enchantSpell or suffix ~= "" then r = r .. ":" .. (e.enchantSpell or "") end
	if suffix ~= "" then r = r .. ":" .. suffix end
	return r
end
local function encodeGear(gear)
	local lines = {}
	for _, g in ipairs(gear) do
		local label = g.label ~= DEFAULT_LABEL[g.slot] and g.label or ""
		local a, h
		if g.both then a, h = ref(g.both), "=" else a, h = ref(g.A), ref(g.H) end
		lines[#lines + 1] = table.concat({ g.slot, label, a, h }, "\t")
	end
	return table.concat(lines, "\n")
end
local function packBuild(b)
	return { name = b.name, gear = encodeGear(b.gear), summary = b.summary, engineering = b.engineering, statPriority = b.statPriority }
end

local FT19 = {}
for class, c in pairs(S.FT19) do
	local o = { builds = {}, howToGear = c.howToGear, statPriority = c.statPriority, talents = c.talents }
	for _, b in ipairs(c.builds) do o.builds[#o.builds + 1] = packBuild(b) end
	FT19[class] = o
end
local FB = {}
for br, t in pairs(S.FB) do
	FB[br] = {}
	for class, c in pairs(t) do
		local o = { builds = {} }
		for _, b in ipairs(c.builds) do o.builds[#o.builds + 1] = packBuild(b) end
		FB[br][class] = o
	end
end
-- Hand-picked lists (tools/src/Hand.lua), then foreverupgrade.com's outfits (tools/src/FU.lua), go after a
-- bracket's foreverbattlegrounds.com builds.
for _, src in ipairs({ S.Hand or {}, S.FU or {} }) do
for br, t in pairs(src) do
	for class, c in pairs(t) do
		FB[br] = FB[br] or {}
		FB[br][class] = FB[br][class] or { builds = {} }
		for _, b in ipairs(c.builds) do table.insert(FB[br][class].builds, packBuild(b)) end
	end
end
end

---------------------------------------------------------------------------
-- Serialise
---------------------------------------------------------------------------
local function q(s) return ("%q"):format(s):gsub("\\\n", "\\n") end
local function ser(v, ind)
	ind = ind or ""
	local t = type(v)
	if t == "string" then return q(v) end
	if t ~= "table" then return tostring(v) end
	local n, out = #v, {}
	local inner = ind .. "\t"
	for i = 1, n do out[#out + 1] = inner .. ser(v[i], inner) end
	local keys = {}
	for k in pairs(v) do if not (type(k) == "number" and k >= 1 and k <= n and k % 1 == 0) then keys[#keys + 1] = k end end
	table.sort(keys, function(a, b)
		if type(a) == type(b) then return a < b end
		return type(a) == "number"
	end)
	for _, k in ipairs(keys) do
		local ks = type(k) == "string" and k:match("^[%a_][%w_]*$") and k or ("[" .. (type(k) == "string" and q(k) or tostring(k)) .. "]")
		out[#out + 1] = inner .. ks .. " = " .. ser(v[k], inner)
	end
	if #out == 0 then return "{}" end
	return "{\n" .. table.concat(out, ",\n") .. ",\n" .. ind .. "}"
end
-- flat "[k] = v," map, one entry per line (sorted)
local function flatMap(t)
	local keys = {}
	for k in pairs(t) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = ("\t[%s] = %s,"):format(type(k) == "string" and q(k) or k, type(t[k]) == "number" and t[k] or q(t[k])) end
	return "{\n" .. table.concat(out, "\n") .. "\n}"
end

local HEAD = "-- GENERATED by tools/build.lua - edit tools/src or tools/build.lua, not this file.\nlocal ns = ForeverTwink\nlocal D = ns.Data\n"
local f = assert(io.open(OUT .. "Data.lua", "w"))
f:write(HEAD)
f:write(("D.Meta = { foreverDB = %q, built = %q }\n\n"):format(fdbVersion or "?", os.date("%Y-%m-%d")))
f:write("-- item id = \"name \\t required level \\t q (quest minimum level) \\t source \\t shopping group \\t classic \\t note \\t marks (Q quest, D dungeon, A Auction House)\"\n")
f:write("D.Items = " .. flatMap(Items) .. "\n\n")
f:write("D.Enchants = " .. flatMap(Enchants) .. "\n\n")
f:write("-- Mocha's item names -> item id\n")
f:write("D.ItemIDs = " .. flatMap(ItemIDs) .. "\n\n")
f:write("D.FT19 = " .. ser(FT19) .. "\n\n")
f:write("D.FB = " .. ser(FB) .. "\n\n")
f:write("-- Extra picks per bracket: each item is \"id \\t A / H / empty for both \\t note\"\n")
f:write("D.Picks = " .. ser(Picks) .. "\n")
f:write("-- Consumable names -> item id\n")
f:write("D.ConsumableIDs = " .. flatMap(ConsumableIDs) .. "\n")
f:close()

print(("marks: quest %d, dungeon %d, Auction House %d (seen listed %d), no bind info %d"):format(markStats.Q, markStats.D, markStats.A, markStats.seen, markStats.noBind))
print(("items %d (curated sources %d, from ForeverDB %d, none %d, quest min levels %d), enchants %d, Mocha names %d, unresolved %d")
	:format(stats.curated + stats.gen + stats.none, stats.curated, stats.gen, stats.none, stats.reqq, (function() local n = 0 for _ in pairs(Enchants) do n = n + 1 end return n end)(),
	(function() local n = 0 for _ in pairs(ItemIDs) do n = n + 1 end return n end)(), #unresolved))
if #unresolved > 0 then print("unresolved: " .. table.concat(unresolved, ", ")) end
if #overLevel > 0 then print("consumables over their bracket (left out): " .. table.concat(overLevel, ", ")) end
if #picksDropped > 0 then print("picks over their bracket (left out): " .. table.concat(picksDropped, "; ")) end
