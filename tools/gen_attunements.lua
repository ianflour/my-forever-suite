-- Builds MyForeverSuite_Attunements/Data.lua from ForeverDB (GPL-3.0; the pack carries its
-- licence as LICENSE-ForeverDB.txt):
--   * each raid attunement's quest chain, walked back from its last quest through the
--     prerequisites, and every class's quest chains (level 10 and up);
--   * for every quest in them: who gives it and takes it in, what to kill / collect / use / where
--     to go, and the item it starts from;
--   * where each of those creatures and objects is (zone and map spot), and where each item
--     comes from (drops with chances, objects, vendors, crafting, quests).
-- Fields used (ForeverDB README "Tables"): quest[id] = { title, level, min level };
-- qx[id] = { races, classes, preSingle, preGroup, exclusiveTo, breadcrumbFor, next, creature
-- objectives, object objectives, item objectives, zoneOrSort, ..., [16] exploration spots,
-- [18] source item, [21] required source items, [23] extra targets }; qg/qe "c123"/"o45";
-- spm[key] = { [uiMap] = { x, y, ... } } (0-1000); spwz[key] = { { map, x, y, ... } };
-- area[id] = { name, continent, parent }; umap[id] = { name, parent, type }.
-- Usage: luajit gen_attunements.lua <AddOns dir>
local addons = arg[1]
ForeverDB = {}
for _, f in ipairs({ "ForeverDB.lua", "ForeverDB_2.lua", "ForeverDB_3.lua", "ForeverDB_4.lua", "ForeverDB_5.lua",
  "ForeverDB_6.lua" }) do
  local fn = loadfile(addons .. "/ForeverDB/" .. f)
  if fn then pcall(fn, "ForeverDB", {}) end
end
local D = ForeverDB
local ALLIANCE, HORDE = 4294967373, 8589934770
-- { key, raid or dungeon name, side ("" both, "A", "H"), last quests (any one finishes it), key item }
local ATTUNEMENTS = {
  { "mc", "Molten Core", "", { 7848 } },
  { "onyA", "Onyxia's Lair", "A", { 6502 }, 16309 },
  { "onyH", "Onyxia's Lair", "H", { 6602 }, 16309 },
  { "bwl", "Blackwing Lair", "", { 7761 } },
  { "naxx", "Naxxramas", "", { 9121, 9122, 9123 } },
  { "ubrs", "Upper Blackrock Spire", "", { 4743 }, 12344 },
  { "scholoA", "Scholomance", "A", { 5505 }, 13704 },
  { "scholoH", "Scholomance", "H", { 5511 }, 13704 },
}
-- Dungeon keys you either have or don't.
local KEYS = {
  { 11000, "Blackrock Depths" }, { 12382, "Stratholme" }, { 18249, "Dire Maul" }, { 9240, "Zul'Farrak" },
  { 6893, "Gnomeregan" }, { 7146, "Scarlet Monastery" }, { 277136, "Barrow Deeps" },
}
-- Class bits in qx[2].
local CLASSES = { { 1, "WARRIOR" }, { 2, "PALADIN" }, { 4, "HUNTER" }, { 8, "ROGUE" }, { 16, "PRIEST" },
  { 64, "SHAMAN" }, { 128, "MAGE" }, { 256, "WARLOCK" }, { 1024, "DRUID" } }
local CLASS_MIN_LEVEL = 10

local function band(a, b) return bit.band(a, b) ~= 0 end
local function side(id)
  local x = D.qx[id]
  local races = x and x[1] or 0
  if races == ALLIANCE then return "A" elseif races == HORDE then return "H" end
  if races > 0 and races < 4294967295 then
    local a, h = false, false
    for _, b in ipairs({ 1, 4, 8, 64 }) do if band(races, b) then a = true end end
    for _, b in ipairs({ 2, 16, 32, 128 }) do if band(races, b) then h = true end end
    if a and not h then return "A" elseif h and not a then return "H" end
  end
  return ""
end
local function gone(id)
  local flags = D.qflag and D.qflag[id] or ""
  return flags:find("u") or (D.qgone and D.qgone[id]) or (D.qreplaced and D.qreplaced[id]) or not D.quest[id]
end

-- Where things are.
local instanceName = {}
for _, r in pairs(D.area) do
  if (r[3] or 0) == 0 and r[2] and r[2] > 1 and not instanceName[r[2]] then instanceName[r[2]] = r[1] end
end
local function mapScore(uiMap)
  local u = D.umap[uiMap]
  if not u then return 0 end
  return (u[3] == 3 or u[3] == 4) and 2 or 1
end
local locs, items = {}, {}
local function loc(key)
  if locs[key] ~= nil then return locs[key] and key or nil end
  local kind, id = key:sub(1, 1), tonumber(key:sub(2))
  local row = kind == "c" and D.npc[id] or kind == "o" and D.obj[id]
  if not row then locs[key] = false return nil end
  local l = { name = row[1] }
  local spm = D.spm[key]
  if spm then
    local best, score
    for uiMap, spots in pairs(spm) do
      local s = mapScore(uiMap)
      if spots[1] and (not best or s > score or (s == score and uiMap < best)) then best, score = uiMap, s end
    end
    if best then
      l.map, l.x, l.y = best, spm[best][1] / 10, spm[best][2] / 10
      l.zone = D.umap[best] and D.umap[best][1]
    end
  end
  local w = D.spwz and D.spwz[key] and D.spwz[key][1]
  if w then
    if w[1] <= 1 then
      -- On a continent: the zone and map spot are worked out in game (zone borders aren't boxes).
      if not l.map then l.wm, l.wx, l.wy = w[1], w[2], w[3] end
    else
      l.zone = instanceName[w[1]] or l.zone
      l.inside = true
    end
  end
  locs[key] = l
  return key
end
local function locList(list, most)
  local out = {}
  for _, key in ipairs(list or {}) do
    if #out >= (most or 3) then break end
    if loc(key) then out[#out + 1] = key end
  end
  return out
end
-- Where an item comes from: { name, src = { { "c123", chance % }, ... }, vendors, crafted, quests }.
local function item(id)
  if items[id] ~= nil then return items[id] and id or nil end
  local row = D.item[id]
  if not row then items[id] = false return nil end
  local it = { name = row[1], src = {} }
  local drops = {}
  for tname, kind in pairs({ drop = "c", odrop = "o" }) do
    local r = D[tname] and D[tname][id]
    if type(r) == "table" then
      for i = 1, #r - 1, 2 do drops[#drops + 1] = { kind .. r[i], (r[i + 1] or 0) / 100 } end
    end
  end
  table.sort(drops, function(a, b) return a[2] > b[2] end)
  for _, d in ipairs(drops) do
    if #it.src >= 3 then break end
    if loc(d[1]) then it.src[#it.src + 1] = d end
  end
  local vendors = {}
  for _, npc in ipairs(D.vend[id] or {}) do vendors[#vendors + 1] = "c" .. npc end
  it.vendors = locList(vendors, 2)
  it.crafted = D.rmade[id] and #D.rmade[id] > 0 or nil
  local quests = {}
  for _, q in ipairs(D.rew[id] or {}) do if not gone(q) and #quests < 2 then quests[#quests + 1] = q end end
  it.quests = quests
  items[id] = it
  return id
end
local startedBy = {}
for itemID, q in pairs(D.start) do startedBy[q] = itemID end

-- What each quest asks.
local quests = {}
local function questInfo(id)
  if quests[id] then return end
  local x = D.qx[id] or {}
  local q = { lvl = D.quest[id][2] }
  q.g = locList(D.qg[id], 2)
  q.e = locList(D.qe[id], 2)
  local kill = {}
  for _, npc in ipairs(x[8] or {}) do kill[#kill + 1] = "c" .. npc end
  q.k = locList(kill, 6)
  local use = {}
  for _, obj in ipairs(x[9] or {}) do use[#use + 1] = "o" .. obj end
  for _, key in ipairs(x[23] or {}) do use[#use + 1] = key end
  q.u = locList(use, 6)
  q.i = {}
  for _, it in ipairs(x[10] or {}) do if item(it) then q.i[#q.i + 1] = it end end
  for uiMap, spot in pairs(x[16] or {}) do
    if spot[1] then q.x = { uiMap, spot[1] / 10, spot[2] / 10, D.umap[uiMap] and D.umap[uiMap][1] } break end
  end
  local from = startedBy[id]
  if from and item(from) then q.s = from end
  -- Rewards: qrw[id] = { money (copper), XP, { items to choose from }, { items you always get } },
  -- qrep[id] = { [faction] = reputation }.
  local rw = D.qrw and D.qrw[id]
  if rw then
    if (rw[1] or 0) > 0 then q.m = rw[1] end
    if (rw[2] or 0) > 0 then q.xp = rw[2] end
    q.c, q.r = {}, {}
    for _, it in ipairs(rw[3] or {}) do if item(it) then q.c[#q.c + 1] = it end end
    for _, it in ipairs(rw[4] or {}) do if item(it) then q.r[#q.r + 1] = it end end
  end
  local rep = D.qrep and D.qrep[id]
  if type(rep) == "table" and next(rep) then q.f = rep end
  quests[id] = q
end

-- A chain: walk back from its last quest through the prerequisites.
local function chain(last, chainSide, limit)
  local order, seen = {}, {}
  local function walk(id, depth)
    if seen[id] or depth > 40 then return end
    seen[id] = true
    local x = D.qx[id] or {}
    local alts = x[5] or {}
    for _, alt in ipairs(alts) do seen[alt] = true end
    for _, field in ipairs({ 4, 3 }) do
      for _, pre in ipairs(x[field] or {}) do
        if not seen[pre] and (not limit or limit(pre)) then walk(pre, depth + 1) end
      end
    end
    order[#order + 1] = { id, alts }
  end
  for i = 2, #last do seen[last[i]] = true end
  walk(last[1], 0)
  order[#order][2] = { unpack(last, 2) }
  local steps = {}
  for _, step in ipairs(order) do
    local q = D.quest[step[1]]
    local stepSide = side(step[1])
    if q and not gone(step[1]) and (chainSide == "" or stepSide == "" or stepSide == chainSide) then
      questInfo(step[1])
      local parts = { tostring(step[1]), string.format("%q", q[1]), tostring(q[3] or 0) }
      for _, alt in ipairs(step[2]) do parts[#parts + 1] = tostring(alt) end
      steps[#steps + 1] = "{ " .. table.concat(parts, ", ") .. " }"
    end
  end
  return steps
end

local out = {
  "-- Generated by tools/gen_attunements.lua: don't edit.",
  "-- Quest chains, quest givers, objectives and places from ForeverDB (GPL-3.0), see LICENSE-ForeverDB.txt.",
  "local _, ns = ...",
  "local internal = ns.modules.Attunements.internal",
  "-- { key, name, side, key item, group, class, steps = { { quest, name, min level, stand-ins... }, ... } }",
  "internal.attunements = {",
}
local function emit(key, name, chainSide, keyItem, group, class, steps)
  out[#out + 1] = string.format("{ key = %q, name = %q, side = %q, item = %s, group = %q,%s steps = {", key, name,
    chainSide, tostring(keyItem or "nil"), group, class and string.format(" class = %q,", class) or "")
  for _, s in ipairs(steps) do out[#out + 1] = s .. "," end
  out[#out + 1] = "} },"
end
for _, a in ipairs(ATTUNEMENTS) do
  local steps = chain(a[4], a[3])
  emit(a[1], a[2], a[3], a[5], "raid", nil, steps)
  print(a[1], #steps .. " steps")
end
-- Class chains: the class quests (flag c) of each class; a chain ends at a quest no other quest of
-- that class follows.
for _, c in ipairs(CLASSES) do
  local mine = {}
  for id, flags in pairs(D.qflag) do
    local x = D.qx[id]
    if flags:find("c") and x and x[2] and band(x[2], c[1]) and not gone(id) then mine[id] = true end
  end
  local followed = {}
  for id in pairs(mine) do
    local x = D.qx[id]
    for _, field in ipairs({ 3, 4 }) do for _, pre in ipairs(x[field] or {}) do followed[pre] = true end end
    if x[7] and mine[x[7]] then followed[id] = true end
  end
  local ends = {}
  for id in pairs(mine) do
    local q = D.quest[id]
    if not followed[id] and (q[3] or 0) >= CLASS_MIN_LEVEL then ends[#ends + 1] = id end
  end
  table.sort(ends, function(a, b)
    local qa, qb = D.quest[a], D.quest[b]
    if (qa[3] or 0) ~= (qb[3] or 0) then return (qa[3] or 0) < (qb[3] or 0) end
    return a < b
  end)
  local n = 0
  for _, id in ipairs(ends) do
    local chainSide = side(id)
    local steps = chain({ id }, chainSide, function(pre) return mine[pre] end)
    if #steps > 0 then
      n = n + 1
      emit(c[2]:lower() .. id, D.quest[id][1], chainSide, nil, "class", c[2], steps)
    end
  end
  print(c[2], n .. " chains")
end
out[#out + 1] = "}"
out[#out + 1] = "-- { item, dungeon }"
out[#out + 1] = "internal.keys = {"
for _, k in ipairs(KEYS) do
  out[#out + 1] = string.format("{ %d, %q },", k[1], k[2])
end
out[#out + 1] = "}"

-- The details, sorted for stable output.
local function sortedKeys(t)
  local list = {}
  for k, v in pairs(t) do if v then list[#list + 1] = k end end
  table.sort(list, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  return list
end
local function strList(list)
  local parts = {}
  for _, v in ipairs(list) do parts[#parts + 1] = type(v) == "string" and string.format("%q", v) or tostring(v) end
  return "{ " .. table.concat(parts, ", ") .. " }"
end
local function num(v)
  return (string.format("%.1f", v):gsub("%.0$", ""))
end
out[#out + 1] = "-- [quest] = { lvl, g = givers, e = enders, k = kill, u = use / interact, i = items to collect,"
out[#out + 1] = "-- x = { uiMap, x, y, zone } a place to go, s = the item it starts from, m = money (copper), xp,"
out[#out + 1] = "-- r = items you get, c = items to choose from, f = { [faction] = reputation } }"
out[#out + 1] = "internal.quests = {"
for _, id in ipairs(sortedKeys(quests)) do
  local q = quests[id]
  local parts = { "lvl = " .. tostring(q.lvl or 0) }
  for _, f in ipairs({ "g", "e", "k", "u", "i" }) do
    if #q[f] > 0 then parts[#parts + 1] = f .. " = " .. strList(q[f]) end
  end
  if q.x then
    parts[#parts + 1] = string.format("x = { %d, %s, %s, %q }", q.x[1], num(q.x[2]), num(q.x[3]), q.x[4] or "?")
  end
  if q.s then parts[#parts + 1] = "s = " .. q.s end
  if q.m then parts[#parts + 1] = "m = " .. q.m end
  if q.xp then parts[#parts + 1] = "xp = " .. q.xp end
  for _, f in ipairs({ "r", "c" }) do
    if q[f] and #q[f] > 0 then parts[#parts + 1] = f .. " = " .. strList(q[f]) end
  end
  if q.f then
    local reps = {}
    -- keyed by faction ID, or by the faction's name where ForeverDB has no ID
    local keys = {}
    for k in pairs(q.f) do keys[#keys + 1] = k end
    table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
    for _, k in ipairs(keys) do
      reps[#reps + 1] = string.format(type(k) == "number" and "[%d] = %d" or "[%q] = %d", k, q.f[k])
    end
    parts[#parts + 1] = "f = { " .. table.concat(reps, ", ") .. " }"
  end
  out[#out + 1] = string.format("[%d] = { %s },", id, table.concat(parts, ", "))
end
out[#out + 1] = "}"
out[#out + 1] = "-- [\"c123\"/\"o45\"] = { name, zone, map, x, y (0-100) or wm, wx, wy (world, converted in game), inside }"
out[#out + 1] = "internal.places = {"
for _, key in ipairs(sortedKeys(locs)) do
  local l = locs[key]
  local parts = { string.format("%q", l.name or "?"), string.format("%q", l.zone or "") }
  if l.map then
    parts[#parts + 1] = string.format("map = %d, x = %s, y = %s", l.map, num(l.x), num(l.y))
  elseif l.wm then
    parts[#parts + 1] = string.format("wm = %d, wx = %s, wy = %s", l.wm, num(l.wx), num(l.wy))
  end
  if l.inside then parts[#parts + 1] = "inside = true" end
  out[#out + 1] = string.format("[%q] = { %s },", key, table.concat(parts, ", "))
end
out[#out + 1] = "}"
out[#out + 1] = "-- [item] = { name, src = { { \"c123\", chance % }, ... }, vendors, crafted, quests }"
out[#out + 1] = "internal.items = {"
for _, id in ipairs(sortedKeys(items)) do
  local it = items[id]
  local parts = { string.format("%q", it.name) }
  if #it.src > 0 then
    local s = {}
    for _, d in ipairs(it.src) do s[#s + 1] = string.format("{ %q, %s }", d[1], num(d[2])) end
    parts[#parts + 1] = "src = { " .. table.concat(s, ", ") .. " }"
  end
  if #it.vendors > 0 then parts[#parts + 1] = "vendors = " .. strList(it.vendors) end
  if it.crafted then parts[#parts + 1] = "crafted = true" end
  if #it.quests > 0 then parts[#parts + 1] = "quests = " .. strList(it.quests) end
  out[#out + 1] = string.format("[%d] = { %s },", id, table.concat(parts, ", "))
end
out[#out + 1] = "}"
local n = 0
for _ in pairs(quests) do n = n + 1 end
print(n .. " quests described")

local f = assert(io.open(addons .. "/MyForeverSuite_Attunements/Data.lua", "w"))
f:write(table.concat(out, "\n"), "\n")
f:close()
-- quests, places and items: a string per row, read on use (a table per row costs several times more memory)
dofile((arg[0]:gsub("[^/\\]+$", "")) .. "compact_rows.lua")(addons .. "/MyForeverSuite_Attunements/Data.lua",
  { "internal.quests", "internal.places", "internal.items" })
local lic = assert(io.open(addons .. "/ForeverDB/LICENSE-GPL.txt", "rb")):read("*a")
f = assert(io.open(addons .. "/MyForeverSuite_Attunements/LICENSE-ForeverDB.txt", "wb"))
f:write(lic)
f:close()
