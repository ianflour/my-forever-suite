-- Checks of the settings list's sub-groups and its word search (Settings/Groups.lua and
-- Settings/Settings.lua): every module has a group in its own category, the list is ordered
-- by group, and a search matches when every word is found, in any order.
-- Usage: luajit test_settings.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, {}
MyForeverSuiteESDB, MyForeverSuiteESCharDB = {}, {}
UnitGUID = function() return "Player-93-0001" end
StatusTrackingBarManager = { barContainers = {} }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name)
  if H.loaded[name] then return true end
  return H.loadAddon(addons, name) and true or false
end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end

local Groups, S = ns.SettingsGroups, ns.SettingsUI
check(Groups and S, "Groups.lua and Settings.lua loaded")

-- Every manifest module is in exactly one group of its own category.
local manifest = {}
for line in io.lines(core .. "/Manifest.lua") do
  local name, category = line:match('^{ "([%w]+)", "[%w_]+",.-category = "(%w+)"')
  if name then manifest[name] = category end
end
local seen = {}
for category, list in pairs(Groups.LAYOUT) do
  for _, group in ipairs(list) do
    check(Groups.Name(group[1]) ~= group[1], "string for group " .. group[1])
    for _, name in ipairs(group[2]) do
      check(not seen[name], name .. " listed once")
      seen[name] = true
      check(manifest[name] == category, name .. " is a " .. category .. " module (manifest: " .. tostring(manifest[name]) .. ")")
    end
  end
end
for name in pairs(manifest) do
  check(seen[name], name .. " has a group")
end
for name in pairs(Groups.KEYWORDS) do
  check(manifest[name], "keywords for a real module: " .. name)
end
check(Groups.Of("NoSuchModule") == "more", "unknown module falls under More")
check(Groups.Name("more") == "More", "More has a name")

-- Word matching.
check(S.hasAll("compact minimap", { "minimap", "compact" }), "words in any order")
check(not S.hasAll("compact minimap", { "minimap", "zoom" }), "every word must match")

ns.Packs.LoadAll()
check(pcall(ns.RegisterSettings), "RegisterSettings runs")
local listed = S.listed
check(#listed > 100, "modules listed: " .. #listed)
-- Within a category, groups never interleave.
local lastCategory, done, current = nil, {}, nil
for _, name in ipairs(listed) do
  local category = ns.SettingsUI.categoryOf(ns.modules[name])
  if category ~= lastCategory then lastCategory, done, current = category, {}, nil end
  local key = Groups.Of(name)
  if key ~= current then
    check(not done[key], name .. ": group " .. key .. " is in one piece")
    done[key], current = true, key
  end
end

local function finds(query, name)
  S.searchModules(query)
  local text = S.searchText[name] or ""
  local words = {}
  for w in query:lower():gmatch("%S+") do words[#words + 1] = w end
  return S.hasAll(text, words)
end
check(finds("minimap compact", "CompactMinimap"), "reversed title words find the module")
check(finds("warcraftlogs", "CombatLogging"), "keyword finds CombatLogging")
check(finds("bags", "SetBags"), "group name finds a module in it")
check(finds("CompactMinimap", "CompactMinimap"), "internal name finds the module")
check(not finds("minimap auction", "CompactMinimap"), "unrelated word rules a module out")
check(finds("leatrix", "AutoVendor"), "an addon that blocks a module finds it")
check(finds("sexymap", "CompactMinimap"), "any rival finds its module")

S.searchModules("minimap hide")
check(S.optionHit("CompactMinimap", "hide the clock"), "option with the leftover word is highlighted")
check(not S.optionHit("CompactMinimap", "show the clock"), "option without it isn't")
check(S.optionHit("CompactMinimap", "hide minimap zoom"), "option with every word is highlighted")
S.searchModules("   ")
check(not S.optionHit("CompactMinimap", "hide the clock"), "blank search highlights nothing")

print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")

os.exit(fails == 0 and 0 or 1)
