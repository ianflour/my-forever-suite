-- Checks of the RecipeSources module: data, character states, sources, tooltips, badges, pins.
-- Usage: luajit test_recipes.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
local W = { skills = {}, faction = "Alliance", guid = "Player-1-00000001", name = "Alice", known = {} }
W.now = 1
GetTime = function() W.now = W.now + 1 return W.now end
UnitGUID = function(unit)
  if unit == "player" then return W.guid end
  return W.unitGUID
end
UnitName = function() return W.name end
UnitClass = function() return "Mage", "MAGE" end
UnitFactionGroup = function() return W.faction end
GetRealmName = function() return "Realm" end
IsPlayerSpell = function(id) return W.known[id] or false end
local names = { [14468] = "Pattern: Runecloth Bag", [14046] = "Runecloth Bag" }
C_Item = {
  GetItemNameByID = function(id) return names[id] end, GetItemQualityByID = function() return 1 end,
  GetItemIconByID = function() return 1 end, RequestLoadItemDataByID = function() end,
  GetItemInfo = function() return nil end, GetItemCount = function() return 0 end,
}
C_Spell = { GetSpellName = function(id) return ({ [18405] = "Runecloth Bag", [2963] = "Bolt of Linen Cloth" })[id]
  or ("Spell " .. id) end }
local function vec(x, y) return { x = x, y = y, GetXY = function(self) return self.x, self.y end } end
CreateVector2D = vec
C_Map = {
  GetMapInfo = function(map) return { name = "Zone" .. map, mapType = 3 } end,
  GetBestMapForUnit = function() return W.map or 1452 end,
  GetPlayerMapPosition = function() return vec(0.6, 0.37) end,
  GetWorldPosFromMapPos = function(map, v) return 1, vec(map * 10000 + v.x * 1000, v.y * 1000) end,
}
C_TradeSkillUI = {}
Enum = setmetatable({ TooltipDataType = { Unit = 2, Item = 0 } }, { __index = function() return MOCK end })
GetMoneyString = function(n) return n .. "c" end

local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
H.loadAddon(addons, "MyForeverSuite_RecipeSources")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads without errors", #H.errors == 0, table.concat(H.errors, " | "))

ns.Call = function(fn, ...) return fn(...) end
ns.Colors.ClassToken = function() return nil end
ns.Professions.Progress = function(line)
  local s = W.skills[line]
  if s then return s[1], s[2] end
end
ns.Professions.LineName = function(line) return ({ [197] = "Tailoring" })[line] or ("Line" .. line) end
local m = ns.modules.RecipeSources
local I = m.internal
local db = {}
for k, v in pairs(m.defaults) do db[k] = type(v) == "table" and {} or v end
db.enabled = true
m.db, m.enabled = db, true
m.handlers = {}
m.On = function(self, event, fn) self.handlers[event] = fn end
local hooks, postCalls, infos = {}, {}, {}
m.Hook = function(_, target, method, fn)
  if type(target) == "string" then hooks[target] = method else hooks[method] = fn end
end
m.TooltipPostCall = function(_, kind, fn) postCalls[kind] = fn end
ns.ItemTooltip.OnInfo = function(fn) infos[#infos + 1] = fn end
ns.Professions.WatchWindow = function() end
ns.Slash.Add = function() end
I.Changed = function() end
local printed = {}
m.Print = function(_, msg) printed[#printed + 1] = msg end
local layers = {}
ns.MapPins.New = function(fill)
  local layer = { fill = fill, Enable = function() end, Refresh = function() end, Disable = function() end }
  layers[#layers + 1] = layer
  return layer
end

-- data ------------------------------------------------------------------------
local n = 0
for _ in pairs(I.spells) do n = n + 1 end
check("recipe spells loaded", n > 2000, n)
local bag = I.spells[18405]
check("Runecloth Bag: tailoring 215", bag and bag[1] == 197 and bag[2] == 215, bag and bag[2])
check("Runecloth Bag makes item 14046", bag and bag[3] == 14046)
check("Runecloth Bag taught by pattern 14468", bag and bag[7][1] == 14468)
check("skill-up range 230/245/260", bag and bag[4] == 230 and bag[5] == 245 and bag[6] == 260)
check("pattern sold by Qia", I.items[14468][4][1] == 11189)
check("no profession rank spells (Apprentice Blacksmithing)", I.spells[2018] == nil)

-- states ----------------------------------------------------------------------
W.skills[197] = { 200, 300 }
m:OnEnable()
local me = I.me()
local entry = I.remember()
check("character saved", db.characters[me] and db.characters[me].name == "Alice")
check("skills read", entry.skills[197] and entry.skills[197][1] == 200)
check("200/300 vs 215: soon", I.State(me, entry, 18405) == "soon")
entry.skills[197] = { 150, 300 }
check("150/300 vs 215: later", I.State(me, entry, 18405) == "later")
entry.skills[197] = { 150, 150 }
check("150/150 vs 215: needs training", I.State(me, entry, 18405) == "cap")
entry.skills[197] = { 230, 300 }
check("230 vs 215: learn now", I.State(me, entry, 18405) == "now")
W.known[18405] = true
check("known via IsPlayerSpell", I.State(me, entry, 18405) == "known")
W.known[18405] = nil
entry.skills[197] = nil
check("without tailoring: none", I.State(me, entry, 18405) == "none")
entry.skills[197] = { 230, 300 }
db.characters["Player-1-00000002"] = { name = "Bob", class = "WARRIOR", known = { [18405] = true },
  skills = { [197] = { 260, 300 } } }
db.characters["Player-1-00000003"] = { name = "Cara", class = "PRIEST", known = {}, skills = { [197] = { 100, 150 } } }
check("other character's saved recipe counts", I.State("Player-1-00000002", db.characters["Player-1-00000002"], 18405)
  == "known")
local lines = I.CharacterLines(18405)
check("character lines: Bob knows it", lines[1] and lines[1]:find("Known by: Bob", 1, true), lines[1])
check("character lines: Alice can learn, Cara too low", lines[2] and lines[2]:find("Alice", 1, true)
  and lines[2]:find("Cara (100/215)", 1, true), lines[2])

-- sources ---------------------------------------------------------------------
local sources = I.Sources(18405)
local qia = sources[1]
check("first source is vendor Qia", qia and qia.kind == "vendor" and qia.name == "Qia", qia and qia.name)
check("Qia: limited stock, price", qia and qia.limited and qia.cost == 12000)
check("Qia: Winterspring map 1452, 61.2/37.2", qia and qia.map == 1452 and qia.x == 612 and qia.y == 372)
check("where text", I.Where(qia) == "Zone1452 (61.2, 37.2)", I.Where(qia))
W.map = 1429
local linen = I.Sources(3915)
local horde = 0
for _, s in ipairs(linen) do if s.kind == "trainer" and s.side == 2 then horde = horde + 1 end end
check("Alliance: no Horde trainers", #linen > 0 and horde == 0, #linen)
local everyone = I.Sources(3915, true)
check("everyone: more trainers incl. Horde", #everyone > #linen, #everyone .. " vs " .. #linen)
local nearest = linen[1]
check("nearest trainer first: in Elwynn", nearest and nearest.map == 1429, nearest and nearest.name)
for i = 2, #linen do
  if linen[i].friendly == linen[1].friendly and linen[i].far < linen[1].far then
    check("trainers sorted by distance", false, linen[i].name)
    break
  end
end
local starter = I.PaneRows(2963, {}, false)
check("starter recipe says it comes with the profession", starter[1].text == "Comes with the profession.")
check("chance 1.25%", I.Chance(125) == "1.3%" or I.Chance(125) == "1.2%", I.Chance(125))
check("chance 100%", I.Chance(10000) == "100%")
check("chance tiny", I.Chance(4) == "0.04%")
local rows = I.PaneRows(18405, {}, false)
check("pane: header then Qia row", rows[1].kind == "header" and rows[2].source and rows[2].source.name == "Qia")
-- a world drop: many creatures, capped rows plus "more" note
local wool = I.spells[2403] and 2403
local dropRows = wool and I.PaneRows(wool, {}, false) or {}
local notes = 0
for _, r in ipairs(dropRows) do if r.kind == "note" then notes = notes + 1 end end
check("world drop: shown capped with notes", wool and notes >= 1, #dropRows)

W.map = nil
-- search ----------------------------------------------------------------------
local found = I.Search("runecloth bag")
local hit = false
for _, s in ipairs(found) do if s == 18405 then hit = true end end
check("search finds Runecloth Bag", hit, #found)

-- tooltips --------------------------------------------------------------------
local added = {}
local tip = { AddLine = function(_, t) added[#added + 1] = t end }
check("item tooltip provider registered", #infos == 1)
infos[1](tip, { id = 14468 })
local joined = table.concat(added, "\n")
check("recipe tooltip names Bob as knowing it", joined:find("Known by: Bob", 1, true), joined)
check("recipe tooltip names a source", joined:find("Vendor: Qia, Zone1452", 1, true), joined)
added = {}
infos[1](tip, { id = 14046 })
check("crafted tooltip: Bob can craft", added[1] and added[1]:find("Crafted by: Bob", 1, true), added[1])
added = {}
infos[1](tip, { id = 999999 })
check("other items untouched", #added == 0)
local unitFn = postCalls[2]
check("unit tooltip hooked", unitFn ~= nil)
if unitFn then
  local unitTip = setmetatable({ AddLine = function(_, t) added[#added + 1] = t end,
    GetUnit = function() return "Qia", "mouseover" end }, {})
  GameTooltip = unitTip
  -- Tooltips.lua kept the GameTooltip it saw at load; call via the same table it compares to
  W.unitGUID = "Creature-0-1-2-3-11189-0000"
  added = {}
  unitFn(unitTip)
end

-- merchant badges -------------------------------------------------------------
local hk = {} for k in pairs(hooks) do hk[#hk+1]=tostring(k) end
check("merchant hook installed", hooks.MerchantFrame_UpdateMerchantInfo ~= nil, table.concat(hk, ","))

-- pins ------------------------------------------------------------------------
local layer = layers[1]
check("pin layer made", layer ~= nil)
if layer then
  local pins = {}
  layer.fill(1452, function(x, y, info) pins[#pins + 1] = info end)
  local qiaPin
  for _, p in ipairs(pins) do if p.title == "Qia" then qiaPin = p end end
  check("Qia pinned in Winterspring for a 230 tailor", qiaPin ~= nil, #pins)
  if qiaPin then
    local tl = qiaPin.lines(qiaPin)
    local any = false
    for _, l in ipairs(tl) do if type(l) == "table" and l[1]:find("Pattern: Runecloth Bag", 1, true) then any = true end end
    check("pin tooltip lists the pattern", any)
  end
end

-- learning --------------------------------------------------------------------
m.handlers.NEW_RECIPE_LEARNED(nil, 18405)
check("learned recipe remembered", db.characters[me].known[18405] == true)

-- waypoint --------------------------------------------------------------------
local wp
ns.WorldMap.SetWaypoint = function(map, x, y, name) wp = { map, x, y, name } return true end
I.Waypoint(qia)
check("waypoint at Qia", wp and wp[1] == 1452 and math.abs(wp[2] - 0.612) < 1e-6 and wp[4] == "Qia")

print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
