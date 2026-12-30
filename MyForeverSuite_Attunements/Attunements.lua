local _, ns = ...
local _G, ipairs, pairs, type, tostring, tonumber = _G, ipairs, pairs, type, tostring, tonumber
local format, concat, sort, max, min, floor = string.format, table.concat, table.sort, math.max, math.min, math.floor
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
-- Attunements: a guide to the raid attunement chains (Molten Core, Onyxia's Lair, Blackwing Lair,
-- Naxxramas, Upper Blackrock Spire, Scholomance), your class's quest chains and your character's
-- milestones, with every step: who gives it and where, what to kill, collect or use and where
-- that is, the quest's own objective text (from QuestieDB when it's installed) and who takes it
-- in. Dungeon keys and your other characters' progress too. Chains, places and drops from
-- ForeverDB (GPL-3.0, Data.lua).
local module = ns.NewModule("Attunements", L.ATTUNEMENTS_DESC, {
enabled = false,
chars = {},
window = {},
-- Window state: the selected entry, folded groups, done steps shown, finished class chains hidden.
view = {},
})
module.title = L.ATTUNEMENTS_TITLE
module.category = "quests"
module.added = "1.12.0"
module.internal = {}
local internal = module.internal

-- Progress.
local function done(quest)
local Q = _G.C_QuestLog
return Q and Q.IsQuestFlaggedCompleted and ns.IsTrue(Q.IsQuestFlaggedCompleted(quest)) or false
end
local function stepDone(step)
if done(step[1]) then
return true
end
for i = 4, #step do
if done(step[i]) then
return true
end
end
return false
end
internal.StepDone = stepDone
local function has(item)
return item and (_G.C_Item.GetItemCount(item, true) or 0) > 0 or false
end
local function mySide()
local side = _G.UnitFactionGroup("player")
return side == "Horde" and "H" or side == "Alliance" and "A" or ""
end
local function myClass()
local _, class = _G.UnitClass("player")
return class
end
-- In the quest log: "active", or "ready" when it can be handed in.
local function logState(quest)
local Q = _G.C_QuestLog
local index = Q and Q.GetLogIndexForQuestID and Q.GetLogIndexForQuestID(quest)
if not ns.IsNumber(index) or index <= 0 then
return nil
end
if Q.ReadyForTurnIn and ns.IsTrue(Q.ReadyForTurnIn(quest)) or Q.IsComplete and ns.IsTrue(Q.IsComplete(quest)) then
return "ready"
end
return "active"
end
-- One chain's progress: steps done, steps, finished, the next step.
function internal.ChainProgress(a)
local got, nextStep = 0, nil
for _, step in ipairs(a.steps) do
if stepDone(step) then
got = got + 1
elseif not nextStep then
nextStep = step
end
end
local complete = got == #a.steps or has(a.item)
return complete and #a.steps or got, #a.steps, complete, not complete and nextStep or nil
end
-- The chains this character can do in a group ("raid" or "class").
function internal.Chains(group, side, class)
local list = {}
for _, a in ipairs(internal.attunements) do
if (a.group or "raid") == group and (a.side == "" or a.side == side) and (not a.class or a.class == class) then
list[#list + 1] = a
end
end
return list
end
-- This character's raid attunements: [i] = { key, name, got, of, complete, next = step }.
function internal.Progress(side)
local result = {}
for _, a in ipairs(internal.Chains("raid", side)) do
local got, of, complete, nextStep = internal.ChainProgress(a)
result[#result + 1] = {
key = a.key, name = a.name, got = got, of = of, complete = complete,
next = nextStep and { nextStep[1], nextStep[2], nextStep[3] } or nil,
}
end
return result
end
function internal.Keys()
local result = {}
for _, k in ipairs(internal.keys) do
result[#result + 1] = { item = k[1], dungeon = k[2], has = has(k[1]) }
end
return result
end

-- Character milestones: level, statistics and profession ranks, each with goals to reach.
local STATS = {
{ "kills", 1198, { 1000, 5000, 10000, 25000 } },
{ "quests", 98, { 100, 250, 500, 1000 } },
{ "honor", 588, { 100, 1000, 5000, 10000 } },
{ "dungeons", 932, { 10, 50, 100, 250 } },
{ "camped", 64222, { 10, 50, 100 } },
}
local SKILL_GOALS = { 75, 150, 225, 300 }
-- Skill lines: { line, English name, secondary }.
local LINES = {
{ 171, "Alchemy" }, { 164, "Blacksmithing" }, { 333, "Enchanting" }, { 202, "Engineering" },
{ 182, "Herbalism" }, { 165, "Leatherworking" }, { 186, "Mining" }, { 393, "Skinning" }, { 197, "Tailoring" },
{ 755, "Jewelcrafting" }, { 185, "Cooking", true }, { 356, "Fishing", true }, { 129, "First Aid", true },
}
local BY_NAME = {}
for _, entry in ipairs(LINES) do
BY_NAME[entry[2]] = entry
end
local function statistic(id)
local get = _G.GetStatistic
if type(get) ~= "function" then
return nil
end
local ok, value = pcall(get, id)
if not ok then
return nil
end
if type(value) == "string" then
return tonumber((value:gsub("[^%d]", "")))
end
return ns.IsNumber(value) and value or nil
end
-- Your profession ranks: [English name] = { rank, shown name }. From the suite's profession
-- reader (GetProfessions), and the old skill list where the game still has it.
function internal.Skills()
local list = {}
local SK = _G.C_SkillInfo
local modern = SK and SK.GetNumSkillLines and SK.GetSkillLineInfo
local count = modern and SK.GetNumSkillLines() or type(_G.GetNumSkillLines) == "function" and _G.GetNumSkillLines() or 0
for i = 1, ns.IsNumber(count) and count or 0 do
local name, header, rank
if modern then
local info = SK.GetSkillLineInfo(i)
if type(info) == "table" then
name, header, rank = info.skillName or info.name, info.isHeader, info.skillRank or info.rank
end
else
name, header, _, rank = _G.GetSkillLineInfo(i)
end
if not header and ns.IsText(name) and ns.IsNumber(rank) and BY_NAME[name] then
list[name] = { rank, name }
end
end
local P = ns.Professions
for _, entry in ipairs(LINES) do
local ok, rank, name = pcall(P.Rank, entry[1])
if ok and ns.IsNumber(rank) then
list[entry[2]] = { rank, ns.IsText(name) and name or entry[2] }
end
end
return list
end
-- { { key, name, value, goals, got (goals reached) }, ... }
function internal.Milestones()
local list = {}
local function add(key, name, value, goals)
local got = 0
for _, goal in ipairs(goals) do
if value and value >= goal then
got = got + 1
end
end
list[#list + 1] = { key = key, name = name, value = value, goals = goals, got = got }
end
local level = _G.UnitLevel("player")
add("level", L.ATTUNEMENTS_M_LEVEL, ns.IsNumber(level) and level or nil, { 10, 20, 30, 40, 50, 60 })
for _, s in ipairs(STATS) do
local value = statistic(s[2])
if value or s[1] ~= "camped" then
add(s[1], L["ATTUNEMENTS_M_" .. s[1]:upper()], value, s[3])
end
end
local ranks = internal.Skills()
for _, entry in ipairs(LINES) do
local known = ranks[entry[2]]
if known or entry[3] then
add((entry[3] and "" or "prof") .. entry[2]:lower():gsub(" ", ""), known and known[2] or entry[2],
known and known[1] or 0, SKILL_GOALS)
end
end
sort(list, function(a, b)
if (a.key == "level") ~= (b.key == "level") then
return a.key == "level"
end
return a.name < b.name
end)
return list
end

-- Places: a creature or object's zone and map spot. Those with only a world position are placed
-- by the game, whose zone borders are right where the database's boxes overlap.
local placeCache = {}
function internal.Place(key)
local cached = placeCache[key]
if cached ~= nil then
return cached or nil
end
local p = internal.places[key]
if not p then
placeCache[key] = false
return nil
end
local place = { name = p[1], zone = p[2] ~= "" and p[2] or nil, map = p.map, inside = p.inside }
if p.map then
place.x, place.y = p.x, p.y
elseif p.wm then
local M = _G.C_Map
pcall(function()
local vector = _G.CreateVector2D(p.wx, p.wy)
local continent, pos = M.GetMapPosFromWorldPos(p.wm, vector)
if not (continent and pos) then
return
end
local info = M.GetMapInfoAtPosition(continent, pos:GetXY())
if info and info.mapID and info.mapID ~= continent then
local _, zonePos = M.GetMapPosFromWorldPos(p.wm, vector, info.mapID)
if zonePos then
local x, y = zonePos:GetXY()
place.map, place.zone, place.x, place.y = info.mapID, info.name, x * 100, y * 100
end
end
end)
end
placeCache[key] = place
return place
end
local function placeText(key)
local place = internal.Place(key)
if not place then
return nil
end
local where = place.zone or ""
if place.x and place.y then
where = format("%s (%.1f, %.1f)", where, place.x, place.y)
end
return place.name, where
end
internal.PlaceText = placeText

-- QuestieDB, when installed: each quest's own objective text (through the suite's QuestieDB helper).
local QuestieDB = ns.QuestieDB
local function questieDB()
return QuestieDB.IsReady()
end
internal.QuestieDB = questieDB
function internal.ObjectiveText(quest)
if not QuestieDB.IsReady() then
return nil
end
local info = QuestieDB.Quest(quest)
local text = info and info.objectivesText
if type(text) ~= "table" or #text == 0 then
return nil
end
return concat(text, " ")
end

-- One step, as lines of text, and the place a click goes to.
local function gray(text)
return "|cff9d9d9d" .. text .. "|r"
end
local function gold(text)
return "|cffffd200" .. text .. "|r"
end
local function green(text)
return "|cff40ff40" .. text .. "|r"
end
local function itemName(id)
local info = internal.items[id]
local C = _G.C_Item
local name = C and C.GetItemNameByID and C.GetItemNameByID(id)
return ns.IsText(name) and name or info and info[1] or ("#" .. id)
end
-- A faction's name in the game's language; rewards keyed by name (no ID known) keep it.
local function factionName(key)
if type(key) == "string" then
return key
end
local R = _G.C_Reputation
if R and R.GetFactionDataByID then
local data = R.GetFactionDataByID(key)
if type(data) == "table" and ns.IsText(data.name, true) then
return data.name
end
end
local GetFactionInfoByID = _G.GetFactionInfoByID
local name = GetFactionInfoByID and GetFactionInfoByID(key)
return ns.IsText(name, true) and name or format(L.ATTUNEMENTS_FACTION, key)
end
-- What a quest gives: XP, money and reputation on one line, items you get, items to choose from.
function internal.RewardLines(q)
local lines = {}
local parts = {}
if q.xp then
parts[#parts + 1] = format(L.ATTUNEMENTS_XP, ns.Text.Number(q.xp))
end
local money = q.m and ns.MoneyShort(q.m)
if type(money) == "string" then
parts[#parts + 1] = money
end
if q.f then
local keys = {}
for key in pairs(q.f) do
keys[#keys + 1] = key
end
table.sort(keys, function(a, b)
return tostring(a) < tostring(b)
end)
for _, key in ipairs(keys) do
local amount = q.f[key]
parts[#parts + 1] = format("%s%d %s", amount >= 0 and "+" or "", amount, factionName(key))
end
end
local items = {}
for _, id in ipairs(q.r or {}) do
items[#items + 1] = itemName(id)
end
if #items > 0 then
parts[#parts + 1] = concat(items, ", ")
end
if #parts > 0 then
lines[#lines + 1] = { L.ATTUNEMENTS_REWARD, concat(parts, gray(" · ")) }
end
local choices = {}
for _, id in ipairs(q.c or {}) do
choices[#choices + 1] = itemName(id)
end
if #choices > 0 then
lines[#lines + 1] = { L.ATTUNEMENTS_CHOICE, concat(choices, gray(L.ATTUNEMENTS_OR)) }
end
return lines
end
local function chanceText(chance)
if not chance or chance <= 0 then
return ""
end
return " " .. (chance >= 10 and format("%d%%", floor(chance + 0.5)) or format("%.1f%%", chance))
end
function internal.SourceText(id)
local info = internal.items[id]
if not info then
return nil
end
local parts = {}
for _, src in ipairs(info.src or {}) do
local name, where = placeText(src[1])
if name then
parts[#parts + 1] = format(L.ATTUNEMENTS_FROM, name .. chanceText(src[2]), where)
end
end
for _, key in ipairs(info.vendors or {}) do
local name, where = placeText(key)
if name then
parts[#parts + 1] = format(L.ATTUNEMENTS_SOLD_BY, name, where)
end
end
if info.crafted then
parts[#parts + 1] = L.ATTUNEMENTS_CRAFTED
end
for _, q in ipairs(info.quests or {}) do
parts[#parts + 1] = format(L.ATTUNEMENTS_QUEST_REWARD, q)
end
return #parts > 0 and concat(parts, "; ") or nil
end
local function people(list)
local parts = {}
for _, key in ipairs(list or {}) do
local name, where = placeText(key)
if name then
parts[#parts + 1] = where ~= "" and format("%s %s", name, gray("- " .. where)) or name
end
end
return concat(parts, gray(L.ATTUNEMENTS_OR))
end
local function firstPlaced(list)
for _, key in ipairs(list or {}) do
local place = internal.Place(key)
if place and place.map and place.x then
return key
end
end
end
-- state ("done", "ready", "active", "next", "todo"), lines, target (place key or { map, x, y, name })
function internal.StepInfo(step, isNext)
local quest = step[1]
local q = internal.quests[quest] or {}
local state = stepDone(step) and "done" or logState(quest) or (isNext and "next" or "todo")
local lines = {}
local function add(label, text)
if text and text ~= "" then
lines[#lines + 1] = gold(label) .. " " .. text
end
end
if q.s then
local from = internal.SourceText(q.s)
add(L.ATTUNEMENTS_STARTS_ITEM, itemName(q.s) .. (from and gray(" - " .. from) or ""))
end
add(L.ATTUNEMENTS_GIVER, people(q.g))
local objective = internal.ObjectiveText(quest)
if objective then
lines[#lines + 1] = "|cffd8d8d8" .. objective .. "|r"
end
add(L.ATTUNEMENTS_KILL, people(q.k))
for _, id in ipairs(q.i or {}) do
local from = internal.SourceText(id)
add(L.ATTUNEMENTS_COLLECT, itemName(id) .. (from and gray(" - " .. from) or ""))
end
add(L.ATTUNEMENTS_USE, people(q.u))
if q.x then
add(L.ATTUNEMENTS_GO, format("%s (%.1f, %.1f)", q.x[4], q.x[2], q.x[3]))
end
add(L.ATTUNEMENTS_ENDER, people(q.e))
for _, line in ipairs(internal.RewardLines(q)) do
add(line[1], line[2])
end
-- Where a click goes: the giver before you have it, the work while you do it, the ender after.
local target
if state == "active" then
target = q.x and { q.x[1], q.x[2], q.x[3], step[2] } or firstPlaced(q.k) or firstPlaced(q.u)
for _, id in ipairs(q.i or {}) do
if target then
break
end
local info = internal.items[id] or {}
local src = {}
for _, s in ipairs(info.src or {}) do
src[#src + 1] = s[1]
end
target = firstPlaced(src) or firstPlaced(info.vendors)
end
target = target or firstPlaced(q.e)
elseif state == "ready" then
target = firstPlaced(q.e)
elseif state ~= "done" then
target = firstPlaced(q.g)
end
return state, lines, target
end
function internal.GoTo(target)
if type(target) == "table" then
return ns.WorldMap.SetWaypoint(target[1], target[2] / 100, target[3] / 100, target[4])
end
local place = target and internal.Place(target)
if place and place.map and place.x then
return ns.WorldMap.SetWaypoint(place.map, place.x / 100, place.y / 100, place.name)
end
return false
end

-- Saving this character for the alts list.
local function charKey()
local name, realm = _G.UnitFullName("player")
if not ns.IsText(name, true) then
return nil
end
return name .. "-" .. (ns.IsText(realm, true) and realm or (_G.GetRealmName() or "?"))
end
internal.CharKey = charKey
function internal.Save()
local key = charKey()
if not key then
return
end
local classProgress = {}
for _, a in ipairs(internal.Chains("class", mySide(), myClass())) do
local got, of, complete = internal.ChainProgress(a)
classProgress[#classProgress + 1] = { key = a.key, got = got, of = of, complete = complete }
end
module.db.chars[key] = {
class = myClass(), level = _G.UnitLevel("player"), side = mySide(),
progress = internal.Progress(mySide()), classProgress = classProgress, keys = internal.Keys(), at = _G.time(),
}
end
local save = ns.Frames.Coalesce(function()
internal.Save()
if internal.Redraw then
internal.Redraw()
end
end, 1, module)

-- This character in short and every other one, for the Characters page.
function internal.Lines()
local lines = {}
local me = charKey()
local mine = module.db.chars[me]
if mine then
lines[#lines + 1] = gold(L.ATTUNEMENTS_YOURS)
for _, p in ipairs(mine.progress) do
if p.complete then
lines[#lines + 1] = format("%s  %s", p.name, green(L.ATTUNEMENTS_DONE))
else
lines[#lines + 1] = format("%s  %d/%d", p.name, p.got, p.of)
if p.next then
lines[#lines + 1] = gray(format(L.ATTUNEMENTS_NEXT, p.next[2], p.next[3]))
end
end
end
lines[#lines + 1] = " "
lines[#lines + 1] = gold(L.ATTUNEMENTS_KEYS)
for _, k in ipairs(mine.keys) do
lines[#lines + 1] = format("%s  %s", k.dungeon, k.has and green(L.ATTUNEMENTS_HAVE) or gray(L.ATTUNEMENTS_MISSING))
end
end
local names = {}
for key in pairs(module.db.chars) do
if key ~= me then
names[#names + 1] = key
end
end
sort(names)
if #names > 0 then
lines[#lines + 1] = " "
lines[#lines + 1] = gold(L.ATTUNEMENTS_ALTS)
end
for _, key in ipairs(names) do
local char = module.db.chars[key]
local parts = {}
for _, p in ipairs(char.progress or {}) do
parts[#parts + 1] = p.complete and green(p.name) or gray(format("%s %d/%d", p.name, p.got, p.of))
end
local classDone, classAll = 0, 0
for _, p in ipairs(char.classProgress or {}) do
classAll = classAll + 1
if p.complete then
classDone = classDone + 1
end
end
if classAll > 0 then
parts[#parts + 1] = format(L.ATTUNEMENTS_CLASS_SHORT, classDone, classAll)
end
local color = _G.RAID_CLASS_COLORS and char.class and _G.RAID_CLASS_COLORS[char.class]
local name = color and color.WrapTextInColorCode and color:WrapTextInColorCode(key) or key
lines[#lines + 1] = format("%s (%s): %s", name, tostring(char.level or "?"), concat(parts, ", "))
end
return lines
end

-- The list on the left: groups that fold, and their entries.
-- { kind = "group", key, name, count, collapsed } / { kind = "entry", key, name, sub, done }
function internal.NavItems()
local view = module.db.view
view.collapsed = type(view.collapsed) == "table" and view.collapsed or {}
local side, class = mySide(), myClass()
local items = {}
local function group(key, name, entries)
local doneCount = 0
for _, e in ipairs(entries) do
if e.done then
doneCount = doneCount + 1
end
end
local collapsed = view.collapsed[key] and true or false
items[#items + 1] = { kind = "group", key = key, name = name, collapsed = collapsed,
count = format("%d/%d", doneCount, #entries) }
if not collapsed then
for _, e in ipairs(entries) do
e.kind = "entry"
items[#items + 1] = e
end
end
end
local function chains(list)
local entries = {}
for _, a in ipairs(list) do
local got, of, complete = internal.ChainProgress(a)
local last = a.steps[#a.steps]
entries[#entries + 1] = { key = a.key, name = a.name, done = complete, level = last and last[3] or 0,
sub = complete and green(L.ATTUNEMENTS_DONE) or format("%d/%d", got, of) }
end
return entries
end
group("raid", L.ATTUNEMENTS_GROUP_RAIDS, chains(internal.Chains("raid", side)))
group("dungeons", L.ATTUNEMENTS_GROUP_DUNGEONS, internal.DungeonEntries())
local classEntries = chains(internal.Chains("class", side, class))
sort(classEntries, function(a, b)
if a.level ~= b.level then
return a.level < b.level
end
return a.name < b.name
end)
if view.hideDone then
local open = {}
for _, e in ipairs(classEntries) do
if not e.done then
open[#open + 1] = e
end
end
classEntries = open
end
local names = _G.LOCALIZED_CLASS_NAMES_MALE
local className = class and (type(names) == "table" and names[class] or class) or "?"
group("class", format(L.ATTUNEMENTS_GROUP_CLASS, className), classEntries)
local milestones = {}
for _, m in ipairs(internal.Milestones()) do
milestones[#milestones + 1] = { key = "m:" .. m.key, name = m.name, done = m.got == #m.goals,
sub = m.value and tostring(m.value) or "?" }
end
group("character", L.ATTUNEMENTS_GROUP_CHARACTER, milestones)
local keys = {}
for _, k in ipairs(internal.Keys()) do
keys[#keys + 1] = { key = "k:" .. k.item, name = k.dungeon, done = k.has,
sub = k.has and green(L.ATTUNEMENTS_HAVE) or gray(L.ATTUNEMENTS_MISSING) }
end
group("keys", L.ATTUNEMENTS_KEYS, keys)
items[#items + 1] = { kind = "entry", key = "alts", name = L.ATTUNEMENTS_ALTS, top = true }
return items
end
function internal.ChainByKey(key)
for _, a in ipairs(internal.attunements) do
if a.key == key then
return a
end
end
end
function internal.Toggle(groupKey)
local view = module.db.view
view.collapsed = type(view.collapsed) == "table" and view.collapsed or {}
view.collapsed[groupKey] = not view.collapsed[groupKey] or nil
end

-- The window.
local NAV_WIDTH, NAV_ROW = 240, 18
local window
local navRows, cards = {}, {}
local navOffset = 0
local function selected()
local view = module.db.view
if not (view.selected and (internal.ChainByKey(view.selected) or view.selected:find("^[mkd]:")
or view.selected == "alts")) then
view.selected = nil
for _, p in ipairs(internal.Progress(mySide())) do
if not p.complete then
view.selected = p.key
break
end
end
view.selected = view.selected or "alts"
end
return view.selected
end
local function navVisible()
return window and max(1, floor((window.nav:GetHeight() or 0) / NAV_ROW)) or 0
end
local drawNav, drawDetail
local function onNavClick(row)
local item = row.item
if not item then
return
end
if item.kind == "group" then
internal.Toggle(item.key)
else
module.db.view.selected = item.key
drawDetail()
end
drawNav()
end
local function newNavRow(i)
local row = CreateFrame("Button", nil, window.nav)
row:SetHeight(NAV_ROW)
row:SetPoint("TOPLEFT", 0, -(i - 1) * NAV_ROW)
row:SetPoint("RIGHT", window.nav, "RIGHT", 0, 0)
row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
row.mark = row:CreateTexture(nil, "BACKGROUND")
row.mark:SetAllPoints()
row.mark:SetColorTexture(1, 0.82, 0, 0.18)
row.fold = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.fold:SetPoint("LEFT", 2, 0)
row.fold:SetWidth(12)
row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.sub:SetPoint("RIGHT", -4, 0)
row.sub:SetJustifyH("RIGHT")
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetPoint("RIGHT", row.sub, "LEFT", -4, 0)
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row:SetScript("OnClick", onNavClick)
return row
end
function drawNav()
if not (window and window:IsShown()) then
return
end
local items = internal.NavItems()
local shown = navVisible()
navOffset = max(0, min(navOffset, #items - shown))
local current = selected()
for i = 1, max(shown, #navRows) do
local row = navRows[i]
if not row and i <= shown then
row = newNavRow(i)
navRows[i] = row
end
local item = i <= shown and items[navOffset + i] or nil
if row then
row.item = item
row:SetShown(item and true or false)
if item then
local isGroup = item.kind == "group"
row.fold:SetText(isGroup and (item.collapsed and "+" or "-") or "")
row.text:SetFontObject(isGroup and "GameFontNormal" or "GameFontHighlightSmall")
row.text:SetPoint("LEFT", (isGroup or item.top) and 16 or 26, 0)
row.text:SetText(isGroup and item.name or (item.done and green(item.name) or item.name))
row.sub:SetText(isGroup and gray(item.count) or item.sub or "")
row.mark:SetShown(not isGroup and item.key == current)
end
end
end
end

-- The detail pane: a card per step, stacked in a scroll frame.
local MARK = {
done = "|cff40ff40[x]|r", ready = "|cff40ff40[!]|r", active = "|cffffd200[>]|r",
next = "|cffffd200[ ]|r", todo = "|cff808080[ ]|r",
}
local function onCardClick(c)
if _G.IsAltKeyDown() and ns.Quests.ShowInCompletao(c.quest) then
return
end
if c.target and not internal.GoTo(c.target) then
module:Print(L.ATTUNEMENTS_NO_WAYPOINT)
end
end
local function onCardEnter(c)
local inCompletao = ns.Quests.InCompletao(c.quest)
if not (c.target or inCompletao) then
return
end
GameTooltip:SetOwner(c, "ANCHOR_CURSOR")
if c.target then
local name = type(c.target) == "table" and c.target[4] or (internal.Place(c.target) or {}).name
GameTooltip:SetText(format(L.ATTUNEMENTS_CLICK_WAYPOINT, name or "?"), 1, 1, 1, 1, true)
else
GameTooltip:SetText(L.QUESTS_ALT_COMPLETAO, 1, 1, 1, 1, true)
end
if c.target and inCompletao then
GameTooltip:AddLine(L.QUESTS_ALT_COMPLETAO, 0.6, 0.6, 0.6, true)
end
GameTooltip:Show()
end
local function card(i)
local c = cards[i]
if not c then
c = CreateFrame("Button", nil, window.child)
c:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
c.title = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
c.title:SetPoint("TOPLEFT", 4, -4)
c.title:SetPoint("RIGHT", -4, 0)
c.title:SetJustifyH("LEFT")
c.body = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
c.body:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 26, -3)
c.body:SetPoint("RIGHT", -4, 0)
c.body:SetJustifyH("LEFT")
c.body:SetSpacing(2)
c:SetScript("OnClick", onCardClick)
c:SetScript("OnEnter", onCardEnter)
c:SetScript("OnLeave", function() GameTooltip:Hide() end)
cards[i] = c
end
return c
end
-- The heading stays on one line inside the window (nav, gaps and the scroll bar take NAV_WIDTH + 52):
-- the title takes what it needs, the line after it gets the rest and ends in "...".
local function fitHead()
local room = window:GetWidth() - NAV_WIDTH - 52
local head, sub = window.head, window.headSub
head:SetWidth(max(1, min(ns.Text.Width(head) + 1, room)))
sub:SetWidth(max(1, min(ns.Text.Width(sub) + 1, room - head:GetWidth() - 10)))
end
local function layoutCards(list)
-- every detail page ends here, right after its heading is set
fitHead()
local y, width = 0, max(200, window.child:GetWidth() or 200)
for i, entry in ipairs(list) do
local c = card(i)
c:ClearAllPoints()
c:SetPoint("TOPLEFT", 0, -y)
c:SetWidth(width)
c.title:SetText(entry.title)
local body = entry.body or ""
c.body:SetText(body)
c.body:SetShown(body ~= "")
c.target = entry.target
c.quest = entry.quest
local h = 8 + (c.title:GetStringHeight() or 12)
if body ~= "" then
h = h + (c.body:GetStringHeight() or 0) + 4
end
c:SetHeight(h)
c:Show()
y = y + h + 4
end
for i = #list + 1, #cards do
cards[i]:Hide()
end
window.child:SetHeight(max(10, y))
end
-- The cards of a chain: { title, body, target }.
function internal.ChainCards(a, showDone)
local list = {}
local _, _, complete, nextStep = internal.ChainProgress(a)
for i, step in ipairs(a.steps) do
local state, lines, target = internal.StepInfo(step, step == nextStep)
if complete then
state = "done"
end
local title = format("%s %d. %s %s", MARK[state], i, state == "done" and gray(step[2]) or step[2],
gray(format(L.ATTUNEMENTS_LEVEL, step[3])))
-- Done steps fold to their title, unless shown in full.
local body = (state ~= "done" or showDone) and concat(lines, "\n") or nil
list[#list + 1] = { title = title, body = body, target = state ~= "done" and target or nil, state = state,
quest = type(step[1]) == "number" and step[1] or nil }
end
if a.item then
list[#list + 1] = { title = format(L.ATTUNEMENTS_KEY_ITEM, itemName(a.item),
has(a.item) and green(L.ATTUNEMENTS_HAVE) or gray(L.ATTUNEMENTS_MISSING)) }
end
return list
end
local function milestoneCards(key)
local list = {}
for _, m in ipairs(internal.Milestones()) do
if "m:" .. m.key == key then
window.head:SetText(m.name)
window.headSub:SetText(format(L.ATTUNEMENTS_STEPS, m.got, #m.goals))
for i, goal in ipairs(m.goals) do
local reached = m.value and m.value >= goal
local current = not reached and i == m.got + 1
list[#list + 1] = {
title = format("%s %d. %s", reached and MARK.done or current and MARK.next or MARK.todo, i,
format(L.ATTUNEMENTS_REACH, goal)),
body = current and m.value and format(L.ATTUNEMENTS_TO_GO, goal - m.value) or nil,
}
end
end
end
return list
end
function drawDetail()
if not (window and window:IsShown()) then
return
end
local key = selected()
local list
local a = internal.ChainByKey(key)
if a then
local got, of, complete = internal.ChainProgress(a)
window.head:SetText(a.name)
window.headSub:SetText(complete and green(L.ATTUNEMENTS_DONE) or format(L.ATTUNEMENTS_STEPS, got, of))
list = internal.ChainCards(a, module.db.view.showDone)
elseif key:find("^d:") then
local d = internal.DungeonByKey(key)
if d then
local got, of = internal.DungeonProgress(d)
window.head:SetText(d.name)
window.headSub:SetText(of > 0 and format(L.ATTUNEMENTS_QUESTS_DONE, got, of) or "")
list = internal.DungeonCards(d, module.db.view.showDone)
else
list = {}
end
elseif key:find("^m:") then
list = milestoneCards(key)
elseif key:find("^k:") then
local item = tonumber(key:sub(3))
local dungeon
for _, k in ipairs(internal.keys) do
if k[1] == item then
dungeon = k[2]
end
end
window.head:SetText(format(L.ATTUNEMENTS_KEY_HEAD, dungeon or L.ATTUNEMENTS_KEYS))
window.headSub:SetText("")
list = item and internal.KeyCards(item, module.db.view.showDone) or {}
else
window.head:SetText(L.ATTUNEMENTS_ALTS)
window.headSub:SetText("")
list = { { title = "", body = concat(internal.Lines(), "\n") } }
end
layoutCards(list)
end
local function redraw()
drawNav()
drawDetail()
end
internal.Redraw = redraw
local function checkbox(text, get, set)
local box = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
box:SetSize(22, 22)
local label = box.Text or box.text
if label then
label:SetText(text)
label:SetFontObject("GameFontHighlightSmall")
end
box:SetScript("OnShow", function(self) self:SetChecked(get() and true or false) end)
box:SetScript("OnClick", function(self)
set(self:GetChecked() and true or nil)
redraw()
end)
return box
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteAttunements", L.ATTUNEMENTS_TITLE, {
width = 800, height = 540, resize = { 580, 320, 1400, 1100 },
layout = function() return module.db.window end,
})
local view = module.db.view
window.navInset = ns.Frames.Inset(window)
window.navInset:SetPoint("TOPLEFT", 10, -64)
window.navInset:SetPoint("BOTTOMLEFT", 10, 34)
window.navInset:SetWidth(NAV_WIDTH)
window.nav = CreateFrame("Frame", nil, window.navInset)
window.nav:SetPoint("TOPLEFT", 4, -4)
window.nav:SetPoint("BOTTOMRIGHT", -4, 4)
window.nav:EnableMouseWheel(true)
window.nav:SetScript("OnMouseWheel", function(_, delta)
navOffset = navOffset - delta * 3
drawNav()
end)
window.head = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
window.head:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 12, -2)
window.headSub = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.headSub:SetPoint("LEFT", window.head, "RIGHT", 10, 0)
window.head:SetWordWrap(false)
window.headSub:SetWordWrap(false)
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", window.navInset, "TOPRIGHT", 8, -26)
scroll:SetPoint("BOTTOMRIGHT", -30, 34)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(400, 10)
scroll:SetScrollChild(window.child)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
drawDetail()
end
end)
window.hideDone = checkbox(L.ATTUNEMENTS_HIDE_DONE_CLASS, function() return view.hideDone end,
function(v) view.hideDone = v end)
window.hideDone:SetPoint("BOTTOMLEFT", 12, 6)
window.showDone = checkbox(L.ATTUNEMENTS_SHOW_DONE, function() return view.showDone end,
function(v) view.showDone = v end)
window.showDone:SetPoint("BOTTOMLEFT", window.navInset, "BOTTOMRIGHT", 8, -28)
window.source = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
window.source:SetPoint("BOTTOMRIGHT", -24, 12)
-- at narrow widths the note ends in "..." instead of running over the checkbox's label
local doneLabel = window.showDone.Text or window.showDone.text
if doneLabel then
window.source:SetPoint("LEFT", doneLabel, "RIGHT", 12, 0)
end
window.source:SetJustifyH("RIGHT")
window.source:SetWordWrap(false)
window:SetScript("OnShow", function()
window.source:SetText(questieDB() and L.ATTUNEMENTS_WITH_QUESTIE or L.ATTUNEMENTS_NO_QUESTIE)
redraw()
end)
window:SetScript("OnSizeChanged", function()
if window:IsShown() then
redraw()
end
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
if window:IsShown() then
window:Hide()
else
internal.Save()
window:Show()
end
end
local function slash()
module.Toggle()
end
module.actions = {
{ name = L.ATTUNEMENTS_OPEN, button = L.ATTUNEMENTS_OPEN_BUTTON, description = L.ATTUNEMENTS_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.ATTUNEMENTS_MACRO_WHAT, "Attune - MFS", "INV_Misc_Key_14", "/attune"),
{ name = L.ATTUNEMENTS_FORGET, button = L.ATTUNEMENTS_FORGET_BUTTON, description = L.ATTUNEMENTS_FORGET_DESC,
confirm = L.ATTUNEMENTS_FORGET_CONFIRM, fn = function()
_G.wipe(module.db.chars)
internal.Save()
redraw()
end },
}
function module:OnEnable()
self:On("PLAYER_ENTERING_WORLD", save)
self:On("QUEST_TURNED_IN", save)
self:On("QUEST_ACCEPTED", save)
self:On("QUEST_LOG_UPDATE", save)
self:On("PLAYER_LEVEL_UP", save)
self:On("BAG_UPDATE_DELAYED", save)
self:On("SKILL_LINES_CHANGED", save)
ns.Slash.Add("MFSATTUNE", "/attune", slash, L.ATTUNEMENTS_SLASH_HELP)
save()
end
function module:OnDisable()
ns.Slash.Remove("MFSATTUNE", "/attune")
if internal.StopIndexing then
internal.StopIndexing()
end
if window then
window:Hide()
end
end
