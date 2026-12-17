local _, ns = ...
local pairs, ipairs, type, next, tonumber, tostring = pairs, ipairs, type, next, tonumber, tostring
local pcall, assert, setmetatable = pcall, assert, setmetatable
local match, sort = string.match, table.sort
local GameData = {}
ns.GameData = GameData
local sets, order = {}, {}
local singles = {}
local EXISTS = {
item = function(id)
return C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(id) ~= nil
end,
spell = function(id)
if C_Spell and C_Spell.DoesSpellExist then
return C_Spell.DoesSpellExist(id)
end
return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) ~= nil
end,
map = function(id)
return C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id) ~= nil
end,
}
local function build()
if GetBuildInfo then
local _, number = GetBuildInfo()
return number
end
end
local function same(a, b)
if a == b then
return true
end
if type(a) ~= "table" or type(b) ~= "table" then
return false
end
for key, value in pairs(a) do
if b[key] ~= value then
return false
end
end
for key in pairs(b) do
if a[key] == nil then
return false
end
end
return true
end
local Set = {}
Set.__index = Set
local EMPTY = {}
local function store(set, create)
local db = ns.db
if not db then
return set.early
end
local all = db.gameData
local saved = type(all) == "table" and type(all[set.name]) == "table" and all[set.name] or nil
if not saved and (create or next(set.early)) then
if type(all) ~= "table" then
all = {}
db.gameData = all
end
saved = { values = {} }
all[set.name] = saved
end
if not saved then
return EMPTY
end
if type(saved.values) ~= "table" then
saved.values = {}
end
if next(set.early) then
for key, value in pairs(set.early) do
saved.values[key] = value
end
set.early = {}
saved.build = build()
end
return saved.values, saved
end
function GameData.New(name, seed, options)
assert(not sets[name], "GameData set made twice: " .. tostring(name))
options = options or {}
local set = setmetatable({
name = name,
seed = seed or {},
kind = options.kind,
label = options.label or name,
early = {},
}, Set)
sets[name] = set
order[#order + 1] = name
return set
end
function Set:Get(key)
local learned = store(self)[key]
if learned ~= nil then
return learned
end
return self.seed[key]
end
function Set:Learn(key, value)
if key == nil or value == nil then
return false
end
local values, saved = store(self, true)
local before = self:Get(key)
if same(value, self.seed[key]) then
values[key] = nil
else
values[key] = value
if saved then
saved.build = build()
end
end
return not same(before, value)
end
function Set:Forget()
local values = store(self)
for k in pairs(values) do
values[k] = nil
end
end
function Set:Pairs()
local merged = {}
for key, value in pairs(self.seed) do
merged[key] = value
end
for key, value in pairs(store(self)) do
merged[key] = value
end
return next, merged
end
function Set:Learned()
local count = 0
for _ in pairs(store(self)) do
count = count + 1
end
return count
end
local function single(kind, id, label)
for _, entry in ipairs(singles) do
if entry.kind == kind and entry.id == id then
return id
end
end
singles[#singles + 1] = { kind = kind, id = id, label = label }
return id
end
function GameData.Item(id, label)
return single("item", id, label)
end
function GameData.Spell(id, label)
return single("spell", id, label)
end
function GameData.Map(id, label)
return single("map", id, label)
end
local requires
function GameData.Requires(text)
if type(text) ~= "string" then
return nil
end
if not requires then
requires = "^%s*" .. ns.Text.FormatPattern(ITEM_MIN_SKILL or "Requires %s (%d)", true) .. "%s*$"
end
local skill, rank = match(text, requires)
rank = tonumber(rank)
if skill and rank then
return skill, rank
end
end
function GameData.TooltipRequires(data)
local lines = data and ns.IsReadable(data.lines) and data.lines
if type(lines) ~= "table" then
return nil
end
for i = 2, #lines do
local text = lines[i] and lines[i].leftText
if ns.IsText(text) then
local skill, rank = GameData.Requires(ns.Text.Plain(text))
if skill then
return skill, rank, i
end
end
end
end
local function exists(kind, id)
local check = EXISTS[kind]
if not check or type(id) ~= "number" then
return nil
end
local ok, found = pcall(check, id)
if not ok or not ns.IsReadable(found) then
return nil
end
return found and true or false
end
function GameData.Audit()
local report = {}
for _, name in ipairs(order) do
local set = sets[name]
local missing, size = {}, 0
for key in pairs(set.seed) do
size = size + 1
if set.kind and exists(set.kind, key) == false then
missing[#missing + 1] = key
end
end
sort(missing)
local _, saved = store(set)
report[#report + 1] = {
label = set.label, kind = set.kind, size = size, learned = set:Learned(),
build = saved and saved.build, missing = missing,
}
end
local ids = {}
for _, entry in ipairs(singles) do
ids[#ids + 1] = { kind = entry.kind, id = entry.id, label = entry.label,
found = exists(entry.kind, entry.id) }
end
return report, ids
end
function GameData.Prune(db)
if type(db.gameData) ~= "table" then
return
end
for name in pairs(db.gameData) do
if not sets[name] then
db.gameData[name] = nil
end
end
end
function GameData.ForgetAll()
for _, name in ipairs(order) do
sets[name]:Forget()
end
if ns.db then
ns.db.gameData = nil
end
end
