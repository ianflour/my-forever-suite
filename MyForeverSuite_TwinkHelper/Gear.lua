local _, ns = ...
local _G, ipairs, pairs, type, format, tonumber, concat, setmetatable = _G, ipairs, pairs, type, string.format,
tonumber, table.concat, setmetatable
local L = ns.L
local module = ns.modules.TwinkHelper
local internal = module.internal
local D = internal.D
-- The gear model: picks the bracket, source and build, and turns every source into the same rows
-- { slot, label, id, name, enchant, enchantSpell, source, req, reqKind, cat, classic, warn, tip }.
-- Builds are compact strings ("SLOT \t label \t alliance ref \t horde ref", a ref being
-- "item[:enchant spell[:suffix]]", "=" for the same on both sides), read when first shown.

local LABEL = {
HEAD = "Head", NECK = "Neck", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest", WRIST = "Wrist",
HANDS = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet", FINGER = "Finger", TRINKET = "Trinket",
MAINHAND = "Main Hand", OFFHAND = "Off Hand", RANGED = "Ranged", AMMO = "Ammo", QUIVER = "Quiver",
}
local SLOT_IDS = {
HEAD = { 1 }, NECK = { 2 }, SHOULDER = { 3 }, CHEST = { 5 }, WAIST = { 6 }, LEGS = { 7 }, FEET = { 8 },
WRIST = { 9 }, HANDS = { 10 }, FINGER = { 11, 12 }, TRINKET = { 13, 14 }, BACK = { 15 },
MAINHAND = { 16 }, OFFHAND = { 17 }, RANGED = { 18 },
}
local ALL_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
internal.SOURCES = { FT = L.TWINKHELPER_SOURCE_FT, MOCHA = L.TWINKHELPER_SOURCE_MOCHA, FB = L.TWINKHELPER_SOURCE_FB }

local function split(text, sep)
local out, from = {}, 1
while true do
local at = text:find(sep, from, true)
if not at then
out[#out + 1] = text:sub(from)
return out
end
out[#out + 1] = text:sub(from, at - 1)
from = at + #sep
end
end

-- What the window shows: your class and faction unless you pick others.
local function view()
return module.db.view
end
function internal.ViewClass()
local _, class = _G.UnitClass("player")
return view().class or class
end
function internal.OwnClass()
local _, class = _G.UnitClass("player")
return internal.ViewClass() == class
end
function internal.ViewFaction()
return view().faction or _G.UnitFactionGroup("player") or "Alliance"
end
-- Brackets with gear, lowest first; the one shown (your cap's, unless you picked one).
function internal.GearBrackets()
local out = {}
for _, b in ipairs(D.Brackets) do
if b.cap == 19 or D.FB[b.cap] then
out[#out + 1] = b.cap
end
end
return out
end
function internal.Bracket()
local picked = view().bracket
if picked then
return picked
end
local cap = internal.Cap()
for _, b in ipairs(internal.GearBrackets()) do
if b == cap then
return cap
end
end
return 19
end
function internal.SourcesFor(bracket)
if bracket == 19 then
return { "FT", "MOCHA", "FB" }
end
return { "FB" }
end
function internal.Source(bracket)
local list = internal.SourcesFor(bracket or internal.Bracket())
for _, s in ipairs(list) do
if s == view().source then
return s
end
end
return list[1]
end
local function classData(source, bracket, class)
if source == "FT" then
return D.FT19[class]
elseif source == "MOCHA" then
return D.Mocha19 and D.Mocha19[class]
end
return D.FB[bracket] and D.FB[bracket][class]
end
internal.ClassData = classData
function internal.BuildsFor(source, class, bracket)
local data = classData(source, bracket, class)
local out = {}
if source == "MOCHA" then
for _, b in ipairs(data and data.gear or {}) do
out[#out + 1] = b.spec
end
else
for _, b in ipairs(data and data.builds or {}) do
out[#out + 1] = b.name
end
end
return out
end
function internal.SelectedBuild(source, class, bracket)
local list = internal.BuildsFor(source, class, bracket)
local picked = module.db.build[source .. ":" .. bracket]
for _, name in ipairs(list) do
if name == picked then
return picked
end
end
return list[1]
end
function internal.SetBuild(source, bracket, name)
module.db.build[source .. ":" .. bracket] = name
end

-- Item facts: "name \t req \t reqKind \t source \t group \t classic \t note \t marks" (marks: Q quest reward,
-- D dungeon drop, A can be bought on the Auction House).
local facts = {}
function internal.Item(id)
if facts[id] then
return facts[id]
end
local text = id and D.Items[id]
if not text then
return nil
end
local f = split(text, "\t")
local fact = {
name = f[1], req = tonumber(f[2]), reqKind = f[3] ~= "" and f[3] or nil,
source = f[4] ~= "" and f[4] or nil, cat = f[5] ~= "" and f[5] or L.TWINKHELPER_UNKNOWN_SOURCE,
classic = f[6] == "1", warn = f[7] ~= "" and f[7] or nil, marks = f[8] ~= "" and f[8] or nil,
}
facts[id] = fact
return fact
end
function internal.ItemIDByName(name)
if name then
return D.ItemIDs[name] or D.ItemIDs[(name:gsub(" of [%w' ]+$", ""))]
end
end
-- Shopping groups in the order you'd usually get them.
local GROUP_ORDER = { { "^Quests", 1 }, { "^Dungeon", 2 }, { "^Crafting", 3 }, { "^Reputation", 4 }, { "^PvP", 5 },
{ "^World", 6 }, { "^Other", 8 } }
function internal.GroupSort(cat)
for _, g in ipairs(GROUP_ORDER) do
if cat:find(g[1]) then
return g[2]
end
end
return 9
end

local function parseRef(ref)
if not ref or ref == "" then
return nil
end
local parts = split(ref, ":")
return tonumber(parts[1]), tonumber(parts[2]), parts[3]
end
local function makeRow(slot, label, id, spell, suffix)
local f = internal.Item(id) or {}
local name = f.name or ("item " .. id)
if suffix and suffix ~= "" then
name = name .. " " .. suffix
end
return {
slot = slot, label = label, id = id, name = name,
enchant = spell and (D.Enchants[spell] or "enchant"), enchantSpell = spell,
source = f.source, req = f.req, reqKind = f.reqKind, cat = f.cat or L.TWINKHELPER_UNKNOWN_SOURCE,
classic = f.classic, warn = f.warn, marks = f.marks, tip = {},
}
end
internal.MakeRow = makeRow
local function refText(ref)
local id, spell, suffix = parseRef(ref)
if not id then
return "-"
end
local f = internal.Item(id) or {}
local text = (f.name or ("item " .. id)) .. (suffix and suffix ~= "" and (" " .. suffix) or "")
if spell then
text = text .. " (" .. (D.Enchants[spell] or "enchant") .. ")"
end
if f.source then
text = text .. " - " .. f.source
end
return text
end
local parsed = setmetatable({}, { __mode = "k" })
local function gearRows(gear, faction)
local byFaction = parsed[gear] or {}
parsed[gear] = byFaction
if byFaction[faction] then
return byFaction[faction]
end
local rows = {}
for line in gear:gmatch("[^\n]+") do
local f = split(line, "\t")
local slot, label, a, h = f[1], f[2] or "", f[3] or "", f[4] or ""
if label == "" then
label = LABEL[slot] or slot
end
local both = h == "="
local ref = (both or faction ~= "Horde") and (a ~= "" and a or h) or (h ~= "" and h or a)
local id, spell, suffix = parseRef(ref)
if id then
local row = makeRow(slot, label, id, spell, suffix)
if not both and a ~= "" and h ~= "" and a ~= h then
row.tip[1] = format(L.TWINKHELPER_ALLIANCE, refText(a))
row.tip[2] = format(L.TWINKHELPER_HORDE, refText(h))
end
rows[#rows + 1] = row
end
end
byFaction[faction] = rows
return rows
end
-- Where an item comes from when Mocha names it only in text.
local function mochaSource(name, class)
local m = class and D.Mocha19[class]
if not (m and name) then
return nil
end
for _, q in ipairs(m.quests or {}) do
if q:find("[" .. name .. "]", 1, true) then
return (q:gsub("^%u? ?/? ?%u?:? ?%b[]%s*", ""))
end
end
for _, p in ipairs(m.professions or {}) do
if p:find("[" .. name .. "]", 1, true) then
return (p:gsub("^%b[]%s*·?%s*", ""))
end
end
end
local function mochaItem(text, faction)
local tag = faction == "Horde" and "H" or "A"
local sides = {}
for t, rest in text:gmatch("(%u):%s*(%b[])") do
sides[t] = rest
end
local chosen = sides[tag] or text:match("%b[]")
if not chosen then
return nil
end
local name = chosen:sub(2, -2)
return name, internal.ItemIDByName(name)
end
-- Rows for a class, source and build: rows, and the build's notes.
function internal.Rows(class, source, buildName, bracket, faction)
local data = classData(source, bracket, class)
if not data then
return {}, nil
end
if source == "MOCHA" then
local gear
for _, g in ipairs(data.gear or {}) do
if g.spec == buildName then
gear = g
end
end
if not gear then
return {}, nil
end
local enchants = {}
for _, set in ipairs(data.enchants or {}) do
if set.spec == gear.spec then
for _, s in ipairs(set.slots) do
enchants[s.label] = s.text
end
end
end
local rows = {}
for _, s in ipairs(gear.slots) do
local name, id = mochaItem(s.text, faction)
local row = id and makeRow(s.slot, s.label, id)
or { slot = s.slot, label = s.label, name = name or s.text, cat = L.TWINKHELPER_UNKNOWN_SOURCE, tip = {} }
if name then
row.name = name
end
row.enchant = enchants[s.label] or (s.label == "Weapon" and enchants["Main Hand"])
or (s.label == "Main Hand" and enchants.Weapon)
row.enchantSpell = nil
if not row.source or row.cat == L.TWINKHELPER_UNKNOWN_SOURCE then
row.source = mochaSource(name, class) or row.source
end
row.tip = { s.text }
rows[#rows + 1] = row
end
return rows, { title = gear.spec, notes = gear.notes }
end
local build
for _, b in ipairs(data.builds or {}) do
if b.name == buildName then
build = b
end
end
if not build then
return {}, nil
end
return gearRows(build.gear, faction), {
title = build.name, summary = build.summary, engineering = build.engineering,
statPriority = build.statPriority or data.statPriority, howToGear = data.howToGear,
}
end
-- Community picks for a bracket: { { title, note, rows } }.
local picksCache = {}
function internal.Picks(bracket, faction)
local key = bracket .. faction
if picksCache[key] then
return picksCache[key]
end
local side = faction == "Horde" and "H" or "A"
local out = {}
for _, g in ipairs(D.Picks[bracket] or {}) do
local rows = {}
for _, s in ipairs(g.items) do
local f = split(s, "\t")
if (f[2] or "") == "" or f[2] == side then
local row = makeRow(nil, nil, tonumber(f[1]))
row.note = f[3] ~= "" and f[3] or nil
rows[#rows + 1] = row
end
end
out[#out + 1] = { title = g.title, note = g.note, rows = rows }
end
picksCache[key] = out
return out
end

-- Status of a row: EQUIPPED, NEEDS_ENCHANT, BAGS or MISSING.
function internal.EquippedLink(slot, id)
for _, sid in ipairs(slot and SLOT_IDS[slot] or ALL_SLOTS) do
if _G.GetInventoryItemID("player", sid) == id then
return _G.GetInventoryItemLink("player", sid) or true
end
end
end
local function hasEnchant(link)
if type(link) ~= "string" then
return false
end
local enchant = link:match("item:%d+:(%d*)")
return enchant ~= nil and enchant ~= "" and enchant ~= "0"
end
function internal.Status(row)
if not row.id then
return nil
end
local link = internal.EquippedLink(row.slot, row.id)
if link then
if row.enchant and not hasEnchant(link) then
return "NEEDS_ENCHANT"
end
return "EQUIPPED"
end
if (_G.C_Item.GetItemCount(row.id, true) or 0) > 0 then
return "BAGS"
end
return "MISSING"
end
-- Who else on the account has an item (Syndicator): "Name (bank), Other (mail)".
local function syndicator()
local S = _G.Syndicator
local api = S and S.API
return api and api.GetInventoryInfoByItemID and (not api.IsReady or api.IsReady()) and api or nil
end
function internal.HasSyndicator()
return syndicator() ~= nil
end
function internal.AltHolders(id)
local api = id and syndicator()
if not api then
return nil
end
local ok, info = pcall(api.GetInventoryInfoByItemID, id, true, false)
if not (ok and type(info) == "table" and info.characters) then
return nil
end
local me, out = _G.UnitName("player"), {}
for _, c in ipairs(info.characters) do
if c.character ~= me then
local where = {}
for _, k in ipairs({ "bags", "bank", "mail", "equipped" }) do
if (c[k] or 0) > 0 then
where[#where + 1] = k == "equipped" and "worn" or k
end
end
if #where > 0 then
out[#out + 1] = format("%s (%s)", c.character, concat(where, ", "))
end
end
if #out >= 3 then
break
end
end
return #out > 0 and concat(out, ", ") or nil
end

-- This character's build, for the roster and Rep Bar Text: written whenever the window works it out.
function internal.WriteCache(rows, build, bracket, source)
local parts = {}
for _, r in ipairs(rows) do
if r.id then
parts[#parts + 1] = format("%s:%d:%s", r.slot or "", r.id, r.enchant and "1" or "")
end
end
local cache = module.db.gearCache
cache.build, cache.bracket, cache.source, cache.items = build, bracket, source, concat(parts, ";")
local goals = {}
for _, g in ipairs(internal.RepGoals(rows, _G.UnitFactionGroup("player"))) do
goals[#goals + 1] = { faction = g.faction, need = g.need, items = concat(g.items, ", ") }
end
module.db.repGoals = goals
end
function internal.CachedProgress()
local cache = module.db.gearCache
if not cache.items then
return nil
end
local p = { have = 0, total = 0, enchants = 0, build = cache.build, source = cache.source, bracket = cache.bracket }
local row = {}
for slot, id, enchanted in cache.items:gmatch("(%u*):(%d+):(%d?)") do
row.slot, row.id, row.enchant = slot ~= "" and slot or nil, tonumber(id), enchanted == "1"
local status = internal.Status(row)
p.total = p.total + 1
if status == "EQUIPPED" or status == "NEEDS_ENCHANT" then
p.have = p.have + 1
end
if status == "NEEDS_ENCHANT" then
p.enchants = p.enchants + 1
end
end
return p
end
-- Your own build at your bracket, its rows written to the cache.
function internal.Progress()
local _, class = _G.UnitClass("player")
local bracket = internal.Bracket()
local source = internal.Source(bracket)
local build = internal.SelectedBuild(source, class, bracket)
local rows = internal.Rows(class, source, build, bracket, _G.UnitFactionGroup("player"))
internal.WriteCache(rows, build, bracket, source)
return rows
end
-- For the tooltip: the builds of your class and cap that use an item, and the cap.
function internal.BuildsUsing(item)
if not (item and D.Items[item]) then
return nil
end
local cap = internal.Cap() or 19
local _, class = _G.UnitClass("player")
local faction = _G.UnitFactionGroup("player")
local names = {}
for _, source in ipairs(internal.SourcesFor(cap)) do
for _, name in ipairs(internal.BuildsFor(source, class, cap)) do
for _, row in ipairs((internal.Rows(class, source, name, cap, faction))) do
if row.id == item then
names[#names + 1] = name
break
end
end
end
end
return names, cap
end
