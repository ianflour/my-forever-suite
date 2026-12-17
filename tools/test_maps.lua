-- Focused checks of the map modules with real data and hand-made map objects.
-- Usage: luajit test_maps.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
UnitFactionGroup = function() return "Alliance" end
local art, list
C_Map = setmetatable({
  GetMapArtID = function() return art end,
  GetMapArtLayers = function() return { { tileWidth = 256, tileHeight = 256 } } end,
  GetMapInfo = function() return { mapType = 3 } end,
}, { __index = function() return MOCK end })
local explored = {}
C_MapExplorationInfo = { GetExploredMapTextures = function() return explored end }
Enum = { UIMapType = { Continent = 2, Zone = 3 }, FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 } }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
local fails = 0
local function check(what, cond, extra)
  print((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or ""))
  if not cond then fails = fails + 1 end
end
-- Reveal: pick an art with several overlays, mark the first as explored.
H.loadAddon(addons, "MyForeverSuite_MapReveal")
for id, l in pairs(ns.MapOverlays) do if #l >= 5 then art, list = id, l break end end
check("overlay data present", art ~= nil, art)
local w, h, x, y, files = list[1]:match("^(%d+):(%d+):(%d+):(%d+):(.+)$")
explored[1] = { offsetX = tonumber(x), offsetY = tonumber(y), textureWidth = tonumber(w), textureHeight = tonumber(h) }
local expected = 0
for i = 2, #list do
  local _, _, _, _, f = list[i]:match("^(%d+):(%d+):(%d+):(%d+):(.+)$")
  for _ in f:gmatch("%d+") do expected = expected + 1 end
end
local made, shownTextures = 0, 0
local function texture()
  made = made + 1
  local t = {}
  for _, m in ipairs({ "SetSize", "SetTexCoord", "SetPoint", "SetVertexColor", "ClearAllPoints", "SetParent", "Hide" }) do
    t[m] = function() end
  end
  t.SetTexture = function(_, fid) assert(type(fid) == "number" and fid > 0, "bad file id") end
  t.Show = function() shownTextures = shownTextures + 1 end
  return t
end
local map = { GetMapID = function() return 1411 end }
local pin = { GetMap = function() return map end, CreateTexture = texture, RefreshOverlays = function() end }
map.EnumeratePinsByTemplate = function() local done = false return function() if not done then done = true return pin end end end
ns.WorldMap.Get = function() return map end
local reveal = ns.modules.MapReveal
reveal.db = { reveal = true, tint = "blue", levels = false }
reveal.enabled = true
_G.hooksecurefunc = function() end
reveal:OnOptionChanged("reveal")
check("unexplored tiles drawn", shownTextures == expected, shownTextures .. " of " .. expected)
-- Points: transports on Stranglethorn (Booty Bay) and a flight master from the client.
H.loadAddon(addons, "MyForeverSuite_MapPoints")
local points = ns.modules.MapPoints
points.db = { pins = true, size = 100, continents = false, dungeons = true, raids = true, flights = true,
  spirits = false, transports = true, opposing = false }
points.enabled = true
C_TaxiMap = { GetTaxiNodesForMap = function() return {
  { name = "Booty Bay", position = { x = 0.27, y = 0.77 }, faction = 0 },
  { name = "Horde Only", position = { x = 0.3, y = 0.3 }, faction = 1 },
} end }
ns.Frames.HasAtlas = function() return true end
local fillFn
local saveNew = ns.MapPins.New
ns.MapPins.New = function(fill) fillFn = fill return { Enable = function() end, Disable = function() end, Refresh = function() end } end
points:OnEnable()
local added = {}
fillFn(1434, function(px, py, info) added[#added + 1] = info.title .. "@" .. string.format("%.2f,%.2f", px, py) end)
local text = table.concat(added, " | ")
check("Booty Bay pier shown", text:find("Booty Bay@0.26", 1, true) ~= nil, text)
check("neutral flight master shown", text:find("Booty Bay@0.27", 1, true) ~= nil)
check("horde flight master hidden for alliance", not text:find("Horde Only", 1, true))
ns.MapPins.New = saveNew
for _, e in ipairs(H.errors) do print("ERR", e) end
print(fails == 0 and "all passed" or (fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
