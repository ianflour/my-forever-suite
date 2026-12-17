-- Checks of LootRolls' fixed-size Roll Window: five slots, never grows, extra rolls wait hidden
-- with a count, and rolls you still have to choose on get the slots first.
-- Usage: luajit test_lootrolls.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
GetTime = function() return 100 end
GetLootRollItemInfo = function(id) return 134400, "Item " .. id, 1, 3, false, true, true, false end
GetLootRollTimeLeft = function() return 60000 end
GetLootRollItemLink = function(id) return "|cff0070dd|Hitem:" .. (1000 + id) .. "::|h[Item]|h|r" end
local frames = {}
local function noop() return MOCK end
local methods = {
  Show = function(self) self.shown = true end,
  Hide = function(self) self.shown = false end,
  SetShown = function(self, on) self.shown = on and true or false end,
  IsShown = function(self) return self.shown end,
  SetSize = function(self, w, h) self.w, self.h = w, h end,
  SetHeight = function(self, h) self.h = h end,
  GetHeight = function(self) return rawget(self, "h") or 0 end,
  GetWidth = function(self) return rawget(self, "w") or 0 end,
  GetEffectiveScale = function() return 1 end,
  GetCenter = function() return 0, 0 end,
  SetText = function(self, t) self.text = t end,
  GetScale = function() return 1 end,
  CreateFontString = function(self) return Frame() end,
  CreateTexture = function(self) return Frame() end,
  GetNormalTexture = function(self) return Frame() end,
}
function Frame()
  local f = setmetatable({ shown = true }, { __index = function(_, k)
    if methods[k] then return methods[k] end
    if type(k) == "string" and k:match("^%u") then return noop end
  end })
  frames[#frames + 1] = f
  return f
end
CreateFrame = function() return Frame() end
UIParent = Frame()
UIParent.w, UIParent.h = 1920, 1080
GroupLootContainer = { rollFrames = {}, maxIndex = 0 }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
ns.Gamepad.On = function() return false end
H.loadAddon(addons, "MyForeverSuite_LootRolls")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads", #H.errors == 0, table.concat(H.errors, " | "))
local m = ns.modules.LootRolls
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
m.db, m.enabled = db, true
ns.Gamepad.On = function() return false end
local okEnable, errEnable = pcall(m.OnEnable, m)
check("enables", okEnable, errEnable)
local function fire(event, ...)
  for _, entry in ipairs(m.events or {}) do
    if entry[1] == event then entry[2](event, ...) end
  end
end
fire("START_LOOT_ROLL", 1, 60000)
local window
for _, f in ipairs(frames) do if rawget(f, "more") then window = f end end
check("window made", window ~= nil)
local height = window and window.h
local L = ns.L
-- slot = 24 + (6 + 1) * 12 + 3 = 111; window = 5*2 + 5*111 + 4*3 + 12 = 589
check("fixed height for five slots", height == 589, height)
for id = 2, 7 do fire("START_LOOT_ROLL", id, 60000) end
check("height never changes", window.h == height, window.h)
local shown = m.visibleRows()
check("five rolls shown", #shown == 5, #shown)
check("oldest five first", shown[1] == 1 and shown[5] == 5)
check("count of hidden rolls", window.more.shown and window.more.text == "+2 more rolls", window.more.text)
-- Rolls you've already answered give their slot to ones you haven't.
fire("CANCEL_LOOT_ROLL", 1)
fire("CANCEL_LOOT_ROLL", 2)
fire("START_LOOT_ROLL", 8, 60000)
shown = m.visibleRows()
local set = {}
for _, id in ipairs(shown) do set[id] = true end
check("open rolls take the slots", set[3] and set[4] and set[5] and set[6] and set[7] and not set[1] and not set[2],
  table.concat(shown, ","))
check("still five", #shown == 5 and window.h == height)
check("more count updated", window.more.text == "+3 more rolls", window.more.text)
-- Players Listed sets the slot height.
db.listMax = 2
m:OnOptionChanged("listMax")
check("shorter slots with fewer names", window.h == 5 * 2 + 5 * (24 + 3 * 12 + 3) + 4 * 3 + 12, window.h)
-- Off: the old growing window.
db.fixed = false
m:OnOptionChanged("fixed")
check("unfixed shows every roll", not window.more.shown)
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
