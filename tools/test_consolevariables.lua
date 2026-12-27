-- Checks that every Popular console variable exists on this client: names come from
-- ../wow-forever-api/cvars.txt (the Forever API reference beside the repo). Skips when it isn't there (CI).
-- Usage: luajit test_consolevariables.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
local cvarFile
for _, path in ipairs({ here .. "../../wow-forever-api/cvars.txt", addons .. "/../wow-forever-api/cvars.txt" }) do
  local f = io.open(path, "r")
  if f then
    cvarFile = f
    break
  end
end
if not cvarFile then
  print("cvars.txt not found (../wow-forever-api): skipped")
  print("0 checks, 0 failing")
  os.exit(0)
end
local known = {}
for line in cvarFile:lines() do
  local name = line:match("^([%w_]+) = ")
  if name then known[name] = true end
end
cvarFile:close()
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
InCombatLockdown = function() return false end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
assert(H.loadAddon(addons, "MyForeverSuite_ConsoleVariables"), "ConsoleVariables loads")
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local popular = ns.modules.ConsoleVariables.internal.POPULAR
check(type(popular) == "table" and #popular > 5, "Popular list loaded")
local seen, count = {}, 0
for _, section in ipairs(popular or {}) do
  check(section.header ~= nil, "section has a header")
  for _, entry in ipairs(section) do
    local name = entry[1]
    count = count + 1
    check(known[name], "cvar exists on Forever: " .. tostring(name))
    check(not seen[name], "listed once: " .. tostring(name))
    check(entry[2] ~= nil and entry[3] ~= nil, "has a title and description: " .. tostring(name))
    seen[name] = true
  end
end
check(count > 50, "Popular has entries: " .. count)
print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
