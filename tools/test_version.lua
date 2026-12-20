-- The suite's version: a packaged copy takes it from the tag the packager wrote into the TOC
-- ("v1.19.2" -> "1.19.2"), a copy straight from the repository (@project-version@) is "dev",
-- and the settings' "new" marks then compare with the newest version a module or option names.
-- Usage: luajit test_version.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, {}
UnitGUID = function() return "Player-93-0001" end
StatusTrackingBarManager = { barContainers = {} }
local meta = "@project-version@"
C_AddOns.GetAddOnMetadata = function(_, field) return field == "Version" and meta or "" end
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
local fails, checks = 0, 0
local say = print
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; say("FAIL: " .. what) end
end
for line in io.lines(core .. "/MyForeverSuite.toc") do
  if line:match("^## Version:") then check(line:match("@project%-version@"), "the core TOC leaves the version to the packager") end
end
pcall(ns.Start)
check(ns.dev and ns.version == "dev", "repository copy: dev (" .. tostring(ns.version) .. ")")
local newest = ns.SettingsUI.lastRelease()
check(newest:match("^%d+%.%d+%.%d+$") and ns.Text.NewerVersion(newest, "1.11.9"), "dev compares with the newest added version: " .. newest)
check(ns.db.seenVersion == "0", "a fresh dev copy has seen nothing")
meta = "v1.19.2"
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, {}
pcall(ns.Start)
check(not ns.dev and ns.version == "1.19.2", "packaged: the tag without its v (" .. tostring(ns.version) .. ")")
meta = "v1.20.0-beta1"
pcall(ns.Start)
check(ns.version == "1.20.0-beta1", "a beta tag")
say(checks .. " checks, " .. fails .. " failed")
os.exit(fails == 0 and 0 or 1)
