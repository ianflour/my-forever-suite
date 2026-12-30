-- Checks of CompactMinimap's day/night indicator hiding and its drawer fixes.
-- Usage: luajit test_minimap.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
local function noop() return MOCK end
local methods = {
  Show = function(self) self.shown = true end,
  Hide = function(self) self.shown = false end,
  IsShown = function(self) return self.shown == true end,
  GetChildren = function(self) return unpack(self.children) end,
  GetRegions = function(self) return unpack(self.regions) end,
  GetSize = function(self) return self.w, self.h end,
  GetWidth = function(self) return self.w end,
  GetHeight = function(self) return self.h end,
  GetName = function(self) return self.name end,
  GetDebugName = function(self) return self.debug or self.name or "" end,
  GetParent = function(self) return self.parent end,
  SetParent = function(self, p) self.parent = p end,
  IsProtected = function() return false end,
  IsObjectType = function(self, t) return self.kind == t end,
  GetAtlas = function(self) return self.atlas end,
  GetTexture = function(self) return self.file end,
  GetNumPoints = function() return 0 end,
  GetCenter = function() return 100, 100 end,
  GetScript = function() return nil end,
  GetZoom = function() return 0 end,
  GetZoomLevels = function() return 5 end,
}
local function F(t)
  t = t or {}
  t.children, t.regions, t.w, t.h, t.kind = t.children or {}, t.regions or {}, t.w or 30, t.h or 30, t.kind or "Frame"
  for _, c in ipairs(t.children) do c.parent = t end
  for _, r in ipairs(t.regions) do r.parent = t end
  return setmetatable(t, { __index = function(_, k)
    if methods[k] then return methods[k] end
    if type(k) == "string" and k:match("^%u") then return noop end
  end })
end
CreateFrame = function() return F() end
UIParent = F({ w = 1920, h = 1080 })
local moon = F({ regions = { F({ kind = "Texture", atlas = "camelot-minimap-moon" }) } })
local holder = F({ w = 200, h = 200, children = { moon } })
local pin = F({ name = "QuestieFrame12", regions = { F({ kind = "Texture", atlas = "moon" }) } })
local clock = F({ name = "TimeManagerClockButton", regions = { F({ kind = "Texture", file = "Interface\\TimeManager\\Night" }) } })
local big = F({ w = 300, h = 300, regions = { F({ kind = "Texture", atlas = "sun-big", w = 300, h = 300 }) } })
local named = F({ debug = "MinimapCluster.DayNightIndicator" })
local bare = F({ kind = "Texture", w = 24, h = 24, file = "Interface\\Minimap\\Moon" })
local art = F({ kind = "Texture", w = 400, h = 400, atlas = "sun-backdrop" })
Minimap = F({ w = 140, h = 140, children = { pin }, regions = { bare, art } })
MinimapCluster = F({ w = 200, h = 220, children = { holder, clock, big, named } })
-- The new layout's zone bar: a child reached by MinimapCluster.ZoneTextButton.
local zoneBar = F({ w = 140, h = 16 })
zoneBar.parent = MinimapCluster
zoneBar.IsVisible = function(self) return self.parent == MinimapCluster end
MinimapCluster.ZoneTextButton = zoneBar
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
H.errors = {}
H.loadAddon(addons, "MyForeverSuite_CompactMinimap")
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
check("pack loads", #H.errors == 0, table.concat(H.errors, " | "))
local m = ns.modules.CompactMinimap
local found = m.findDayNight()
local set = {}
for _, f in ipairs(found) do set[f] = true end
check("moon found by its texture, nested", set[moon])
check("found by its name", set[named])
check("map pins left alone", not set[pin])
check("clock left alone", not set[clock])
check("big frames left alone", not set[big])
check("bare texture found", set[bare])
check("big art left alone", not set[art])
check("nothing else", #found == 3, #found)
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
db.collect = false
m.db, m.enabled = db, true
local ok, err = pcall(m.OnEnable, m)
check("enables", ok, err)
check("moon hidden", moon.parent ~= holder)
check("new layout zone bar hidden", zoneBar.parent ~= MinimapCluster)
check("hover name shows while the game's is hidden", m.gameZoneShown() == false)
zoneBar.parent = MinimapCluster
check("hover name held back while the game's shows", m.gameZoneShown() == true)
zoneBar.parent = nil
check("bare texture hidden", bare.parent ~= nil and bare.parent ~= Minimap)
check("name saved for later", db.dayNightFound == "MinimapCluster.DayNightIndicator" or db.dayNightFound ~= nil, db.dayNightFound)
db.hideDayNight = false
m:OnOptionChanged("hideDayNight")
check("moon back when off", moon.parent == holder)
check("bare texture back", bare.parent == Minimap)
-- Unread mail: our icon only while there is mail and the game's own icon isn't visible.
local mailOn = false
HasNewMail = function() return mailOn end
local I = m.internal
I.UpdateMail()
check("no mail: no icon", not (I.MailIcon() and I.MailIcon():IsShown()))
mailOn = true
I.UpdateMail()
check("unread mail: icon shown", I.MailIcon() ~= nil and I.MailIcon():IsShown())
MiniMapMailFrame = { IsVisible = function() return true end }
I.UpdateMail()
check("game's own icon visible: ours hidden", not I.MailIcon():IsShown())
MiniMapMailFrame = nil
mailOn = false
I.UpdateMail()
check("mail read: icon gone", not I.MailIcon():IsShown())
local src = io.open(addons .. "/MyForeverSuite_CompactMinimap/CompactMinimap.lua"):read("*a")
check("LFG Forever button not excluded", not src:find('"^LFG",', 1, true) and src:find('"^LFGMinimap"', 1, true))
check("fade kept off in the drawer", src:find('hooksecurefunc(fade, "Play"', 1, true) ~= nil)
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
