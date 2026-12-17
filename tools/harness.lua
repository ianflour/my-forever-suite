-- Headless loader for My Forever Suite: runs every file the TOC lists (and, with packs,
-- every pack's files) against a stubbed WoW API. Used by survey.lua and build_manifest.lua.
-- Usage: dofile("harness.lua"); local H = Harness(addonDir)
local Mock = setmetatable({}, {})
local mt = getmetatable(Mock)
mt.__index = function() return Mock end
mt.__call = function() return Mock end
mt.__add = function() return 0 end; mt.__sub = mt.__add; mt.__mul = mt.__add; mt.__div = mt.__add
mt.__unm = function() return 0 end
mt.__concat = function(a, b) return (type(a) == "string" and a or "") .. (type(b) == "string" and b or "") end
mt.__lt = function() return false end; mt.__le = function() return false end
mt.__len = function() return 0 end
_G.MOCK = Mock
local REALLY_NIL = { ElvUI = true, OpenMapAPI = true, QuestieDB = true, Auctionator = true, MyForeverSuiteDB = true,
  MyForeverSuiteCharDB = true, MyForeverSuitePlayersDB = true, MyForeverSuiteESDB = true, MyForeverSuiteESCharDB = true,
  LibStub = true, MyForeverSuite_Private = true, Baganator = true, Bagnon = true, ElvUF = true }
setmetatable(_G, { __index = function(_, k)
  if REALLY_NIL[k] then return nil end
  if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]+$") then
    if k:match("^NUM_") or k:match("MAX") or k:match("_COUNT$") or k:match("_SLOT$") then return 5 end
    if k:match("COLOR") and not k:match("CODE") then
      return setmetatable({ r = 1, g = 0.82, b = 0, a = 1, GetRGB = function() return 1, 0.82, 0 end,
        GetRGBA = function() return 1, 0.82, 0, 1 end, WrapTextInColorCode = function(_, t) return t end,
        GenerateHexColor = function() return "ffffd100" end }, { __index = function() return Mock end })
    end
    return k
  end
  return Mock end })
-- A few real-ish APIs that file-level code relies on.
GetLocale = function() return "enUS" end
GetBuildInfo = function() return "1.16.1", "60000", "Dec 1 2026", 16001 end
hooksecurefunc = function() end
C_AddOns = { GetAddOnMetadata = function(_, f) return f == "Version" and "1.11.0" or "" end, IsAddOnLoaded = function() return false end,
  GetNumAddOns = function() return 0 end, LoadAddOn = function() return false end, IsAddOnLoadOnDemand = function() return false end,
  GetAddOnInfo = function() return nil end, GetAddOnEnableState = function() return 0 end }
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
strsplit = function(sep, s) local t = {} for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do t[#t + 1] = p end return unpack(t) end
strlower, strupper, strfind, strsub, gsub, format, tinsert, tremove, wipe =
  string.lower, string.upper, string.find, string.sub, string.gsub, string.format, table.insert, table.remove,
  function(t) for k in pairs(t) do t[k] = nil end return t end
max, min, floor, ceil, abs = math.max, math.min, math.floor, math.ceil, math.abs
bit = bit or require("bit")
UISpecialFrames = {}
function Harness(dir)
  local H = { dir = dir, ns = {}, files = {}, errors = {} }
  local function tocFiles(toc)
    local list = {}
    for line in io.lines(toc) do
      line = line:gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then list[#list + 1] = (line:gsub("\\", "/")) end
    end
    return list
  end
  H.tocFiles = tocFiles
  function H.run(base, rel, addonName, nsTable)
    if not rel:match("%.lua$") then return true end
    local fn, err = loadfile(base .. "/" .. rel)
    if not fn then H.errors[#H.errors + 1] = rel .. ": " .. err; return false end
    H.current = rel
    local ok, e = pcall(fn, addonName, nsTable)
    if not ok then H.errors[#H.errors + 1] = rel .. ": " .. tostring(e) end
    return ok
  end
  -- Loads an addon folder by its TOC, its MyForeverSuite_ dependencies first. Returns false
  -- when the folder has no TOC.
  H.loaded = {}
  function H.loadAddon(addons, name)
    if H.loaded[name] then return true end
    local toc = addons .. "/" .. name .. "/" .. name .. ".toc"
    local f = io.open(toc)
    if not f then return false end
    local text = f:read("*a"); f:close()
    local deps = text:match("## Dependencies:%s*([^\r\n]+)") or ""
    for dep in deps:gmatch("[^,%s]+") do
      if dep:find("^MyForeverSuite_") then H.loadAddon(addons, dep) end
    end
    H.loaded[name] = true
    local own = {}
    for _, rel in ipairs(H.tocFiles(toc)) do H.run(addons .. "/" .. name, rel, name, own) end
    return true
  end
  return H
end
