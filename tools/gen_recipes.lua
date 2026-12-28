-- Builds MyForeverSuite_RecipeSources/Data.lua from the installed ForeverDB (GPL-3.0).
-- usage: luajit gen_recipes.lua <AddOnsDir>
local dir = assert(arg[1], "usage: luajit gen_recipes.lua <AddOnsDir>")

for i = 1, 20 do
	local f = dir .. "/ForeverDB/ForeverDB" .. (i == 1 and "" or ("_" .. i)) .. ".lua"
	local fh = io.open(f, "rb")
	if not fh then break end
	fh:close()
	assert(loadfile(f))()
end
local D = assert(ForeverDB, "ForeverDB not found")
-- ForeverDB_Full (optional) has every spawn and the complete drop tables.
for i = 1, 20 do
	local f = dir .. "/ForeverDB_Full/ForeverDB_Full" .. (i == 1 and "" or ("_" .. i)) .. ".lua"
	local fh = io.open(f, "rb")
	if not fh then break end
	fh:close()
	assert(loadfile(f))()
end
local F = ForeverDBFull or {}
local function fuller(name)
	local t = F[name]
	if type(t) == "table" and next(t) then
		return t
	end
	return D[name] or {}
end
local DROP, ODROP, IDROP, SPOTS = fuller("drop"), fuller("odrop"), fuller("idrop"), fuller("spz")

local DROPS_KEPT = 6
local OBJECTS_KEPT = 4
local LINES = {
	[129] = true, [164] = true, [165] = true, [171] = true, [182] = true, [185] = true, [186] = true,
	[197] = true, [202] = true, [333] = true, [356] = true, [393] = true, [755] = true, [773] = true,
	[40] = true,
}

local function lineOf(spell)
	local rows = D.sla[spell]
	for _, row in ipairs(rows or {}) do
		if LINES[row[1]] then
			return row[1], row
		end
	end
end

-- recipe item -> recipe spell
local itemSpell = {}
for item, row in pairs(D.item) do
	if row[5] == 9 then
		for _, effect in ipairs(D.ieff[item] or {}) do
			local spell = effect[1]
			if effect[2] == 6 and spell ~= 483 and spell ~= 402265 then
				local learn = D.sla[spell] and spell or (D.tspell[spell] and D.tspell[spell].learn)
				if learn and lineOf(learn) then
					itemSpell[item] = learn
				end
			end
		end
	end
end

-- recipe spell -> trainers
local trainers = {}
for npc, trainer in pairs(D.trainer) do
	for teach, row in pairs(trainer.s or {}) do
		local learn = D.sla[teach] and teach or (D.tspell[teach] and D.tspell[teach].learn)
		if learn and lineOf(learn) then
			local list = trainers[learn] or {}
			trainers[learn] = list
			list[#list + 1] = { npc = npc, cost = row[1] or 0, need = row[3] or 0 }
		end
	end
end

-- every recipe spell: taught by an item or a trainer, or it makes something
local spells = {}
local function spellEntry(spell)
	local line = lineOf(spell)
	-- profession ranks (Apprentice Tailoring ...) have no skill-up range and make nothing
	if not line or not (D.skt[spell] or D.smake[spell]) then
		return nil
	end
	local entry = spells[spell]
	if not entry then
		local skt = D.skt[spell]
		entry = { line = line, made = D.smake[spell], items = {}, skt = skt }
		spells[spell] = entry
	end
	return entry
end
for item, spell in pairs(itemSpell) do
	local entry = spellEntry(spell)
	if entry then
		entry.items[#entry.items + 1] = item
	end
end
for spell in pairs(trainers) do
	spellEntry(spell)
end
for spell in pairs(D.sla) do
	if D.smake[spell] then
		spellEntry(spell)
	end
end

-- recipe item -> drop sources (D.drop is npc -> item, chance pairs)
local drops = {}
for npc, list in pairs(DROP) do
	for i = 1, #list, 2 do
		local item = list[i]
		if itemSpell[item] then
			local found = drops[item] or {}
			drops[item] = found
			found[#found + 1] = { npc, list[i + 1] or 0 }
		end
	end
end
for item, list in pairs(IDROP) do
	if itemSpell[item] and not drops[item] then
		local found = {}
		for i = 1, #list, 2 do
			found[#found + 1] = { list[i], list[i + 1] or 0 }
		end
		drops[item] = found
	end
end

-- recipe item -> reputation needed
local reputation = {}
for faction, standings in pairs(D.repitem) do
	for standing, list in pairs(standings) do
		for _, item in ipairs(list) do
			if itemSpell[item] then
				reputation[item] = { faction, standing }
			end
		end
	end
end

local npcsUsed, objectsUsed, questsUsed, factionsUsed = {}, {}, {}, {}

local function sideOf(npc)
	local side = D.nfac[npc]
	if side == "A" then return 1 elseif side == "H" then return 2 elseif side == "AH" then return 3 end
	return 0
end

-- The map where something has the most spawns, and its first spawn there.
local function bestSpot(key)
	local maps = SPOTS[key] or D.spm[key]
	if not maps then return nil end
	local best, most
	for map, xy in pairs(maps) do
		if type(xy) == "table" and xy[2] and (not most or #xy > most or (#xy == most and map < best)) then
			best, most = map, #xy
		end
	end
	return best and { best, maps[best][1], maps[best][2] }
end

local itemsOut = {}
for item, spell in pairs(itemSpell) do
	local out = { spell = spell }
	local vendors = {}
	for _, npc in ipairs(D.vend[item] or {}) do
		if D.npc[npc] then
			vendors[#vendors + 1] = npc
			npcsUsed[npc] = true
		end
	end
	table.sort(vendors)
	out.vendors = vendors
	local limited = {}
	for _, npc in ipairs(vendors) do
		local lim = D.vlim[npc] and D.vlim[npc][item]
		if lim then
			limited[#limited + 1] = npc
			limited[#limited + 1] = lim[1] or 1
		end
	end
	out.limited = limited
	local found = drops[item] or {}
	table.sort(found, function(a, b)
		if a[2] ~= b[2] then return a[2] > b[2] end
		return a[1] < b[1]
	end)
	out.dropCount = #found
	out.drops = {}
	for i = 1, math.min(DROPS_KEPT, #found) do
		local npc = found[i][1]
		if D.npc[npc] then
			out.drops[#out.drops + 1] = npc
			out.drops[#out.drops + 1] = found[i][2]
			npcsUsed[npc] = true
		end
	end
	local objects = {}
	local list = ODROP[item] or {}
	for i = 1, #list, 2 do
		objects[#objects + 1] = { list[i], list[i + 1] or 0 }
	end
	table.sort(objects, function(a, b)
		if a[2] ~= b[2] then return a[2] > b[2] end
		return a[1] < b[1]
	end)
	out.objectCount = #objects
	out.objects = {}
	for i = 1, math.min(OBJECTS_KEPT, #objects) do
		local obj = objects[i][1]
		if D.obj[obj] then
			out.objects[#out.objects + 1] = obj
			out.objects[#out.objects + 1] = objects[i][2]
			objectsUsed[obj] = true
		end
	end
	out.quests = {}
	for _, quest in ipairs(D.rew[item] or {}) do
		if D.quest[quest] and not (D.qgone and D.qgone[quest]) then
			out.quests[#out.quests + 1] = quest
			questsUsed[quest] = true
		end
	end
	table.sort(out.quests)
	out.price = D.iprice[item] and D.iprice[item][1] or 0
	out.rep = reputation[item]
	if out.rep then
		factionsUsed[out.rep[1]] = true
	end
	out.need = D.item[item][11] or 0
	itemsOut[item] = out
end

local spellsOut = {}
for spell, entry in pairs(spells) do
	local list = trainers[spell] or {}
	table.sort(list, function(a, b) return a.npc < b.npc end)
	local flat = {}
	local need = 0
	for _, t in ipairs(list) do
		if D.npc[t.npc] then
			flat[#flat + 1] = t.npc
			flat[#flat + 1] = t.cost
			npcsUsed[t.npc] = true
			if t.need > need then need = t.need end
		end
	end
	table.sort(entry.items)
	for _, item in ipairs(entry.items) do
		local itemNeed = itemsOut[item] and itemsOut[item].need or 0
		if itemNeed > need then need = itemNeed end
	end
	if need == 0 and entry.skt and entry.skt[2] then
		need = entry.skt[2]
	end
	local skt = entry.skt or {}
	spellsOut[spell] = {
		line = entry.line, need = need, made = entry.made or 0, items = entry.items, trainers = flat,
		yellow = skt[4] and skt[3] or 0, green = skt[4] or 0, gray = skt[5] or 0,
	}
end

-- quest givers (for location)
local questGiver = {}
for quest in pairs(questsUsed) do
	local giver = D.qg[quest] and D.qg[quest][1]
	local npc = type(giver) == "string" and tonumber(giver:match("^c(%d+)$"))
	if npc and D.npc[npc] then
		questGiver[quest] = npc
		npcsUsed[npc] = true
	end
end

-- The instance (dungeon or raid map) of something with no zone spot; 0 if none or on a continent.
local CONTINENTS = { [0] = true, [1] = true, [530] = true, [571] = true }
local function instanceOf(key)
	local spawns = (F.spw and F.spw[key]) or D.spw[key]
	local first = spawns and spawns[1]
	local map = first and first[1]
	if map and not CONTINENTS[map] then
		return map
	end
	return 0
end

-- ---------------------------------------------------------------- output
local out = {}
local function w(s) out[#out + 1] = s end
local function q(s) return string.format("%q", s or ""):gsub("\\\n", "\\n") end
local function list(t)
	local parts = {}
	for i, v in ipairs(t) do parts[i] = tostring(v) end
	return "{" .. table.concat(parts, ",") .. "}"
end
local function keys(t)
	local k = {}
	for key in pairs(t) do k[#k + 1] = key end
	table.sort(k)
	return k
end

w("-- Generated by mfs-tools/gen_recipes.lua from ForeverDB " .. tostring(D.meta and D.meta.build)
	.. (next(F) and " + ForeverDB_Full" or "") .. " (GPL-3.0;")
w("-- QuestieDB, VMaNGOS, cMaNGOS, pfQuest, AllTheThings, Drop Tables and in-game recordings). Do not edit.")
w("local _, ns = ...")
w("local internal = ns.modules.RecipeSources.internal")
w("internal.dataBuild = " .. q(tostring(D.meta and D.meta.build)))

-- spells: [spell] = { line, need, made, yellow, green, gray, items, trainers }
w("internal.spells = {")
for _, spell in ipairs(keys(spellsOut)) do
	local s = spellsOut[spell]
	w(string.format("[%d]={%d,%d,%d,%d,%d,%d,%s,%s},", spell, s.line, s.need, s.made, s.yellow, s.green, s.gray,
		list(s.items), list(s.trainers)))
end
w("}")

-- items: [item] = { spell, need, price, vendors, limited, drops, dropCount, objects, objectCount, quests, faction, standing }
w("internal.items = {")
for _, item in ipairs(keys(itemsOut)) do
	local i = itemsOut[item]
	w(string.format("[%d]={%d,%d,%d,%s,%s,%s,%d,%s,%d,%s,%d,%d},", item, i.spell, i.need, i.price, list(i.vendors),
		list(i.limited), list(i.drops), i.dropCount, list(i.objects), i.objectCount, list(i.quests),
		i.rep and i.rep[1] or 0, i.rep and i.rep[2] or 0))
end
w("}")

-- npcs: [npc] = { name, title, side, minLevel, maxLevel, map, x, y, event, instance }
w("internal.npcs = {")
local npcCount = 0
for _, npc in ipairs(keys(npcsUsed)) do
	local n = D.npc[npc]
	local spot = bestSpot("c" .. npc)
	local event = D.nevent and D.nevent[npc] and D.nevent[npc][1] or 0
	npcCount = npcCount + 1
	w(string.format("[%d]={%s,%s,%d,%d,%d,%d,%d,%d,%d,%d},", npc, q(n[1]), q(n[2]), sideOf(npc), n[3] or 0,
		n[4] or 0, spot and spot[1] or 0, spot and spot[2] or 0, spot and spot[3] or 0, event,
		spot and 0 or instanceOf("c" .. npc)))
end
w("}")

w("internal.objects = {")
for _, obj in ipairs(keys(objectsUsed)) do
	local spot = bestSpot("o" .. obj)
	w(string.format("[%d]={%s,%d,%d,%d,%d},", obj, q(D.obj[obj][1]), spot and spot[1] or 0, spot and spot[2] or 0,
		spot and spot[3] or 0, spot and 0 or instanceOf("o" .. obj)))
end
w("}")

w("internal.quests = {")
for _, quest in ipairs(keys(questsUsed)) do
	local row = D.quest[quest]
	w(string.format("[%d]={%s,%d,%d},", quest, q(row[1]), row[2] or 0, questGiver[quest] or 0))
end
w("}")

w("internal.factions = {")
for _, faction in ipairs(keys(factionsUsed)) do
	w(string.format("[%d]=%s,", faction, q(D.rfac[faction])))
end
w("}")

w("internal.events = {")
for id, name in pairs(D.gevent or {}) do
	w(string.format("[%d]=%s,", id, q(name)))
end
w("}")

local path = dir .. "/MyForeverSuite_RecipeSources/Data.lua"
local fh = assert(io.open(path, "wb"))
fh:write(table.concat(out, "\n"), "\n")
fh:close()
-- repeated lists become one shared table each (saves about 800 KB in game)
dofile((arg[0]:gsub("[^/\\]+$", "")) .. "share_lists.lua")(path)
-- every row a string, read on use (about 1.6 MB less in game than a table per row)
dofile((arg[0]:gsub("[^/\\]+$", "")) .. "compact_rows.lua")(path, { "internal.spells", "internal.items", "internal.npcs",
	"internal.objects", "internal.quests" })
local n = function(t) local c = 0 for _ in pairs(t) do c = c + 1 end return c end
print(string.format("spells %d, recipe items %d, npcs %d, objects %d, quests %d -> %s", n(spellsOut), n(itemsOut),
	npcCount, n(objectsUsed), n(questsUsed), path))
