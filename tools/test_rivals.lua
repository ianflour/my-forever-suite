-- Checks that modules stay off while an addon that does the same is running.
-- Usage: luajit test_rivals.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
UnitGUID = function() return "Player-93-0001" end
UnitName = function() return "Tester" end
GetRealmName = function() return "Testrealm" end
-- Saved settings with the Leatrix-like modules and Quest Automation on.
MyForeverSuiteDB = { settings = { AutoVendor = { enabled = true }, QuestAutomation = { enabled = true },
  MapReveal = { enabled = true }, ChatTweaks = { enabled = true } } }
-- A character that has logged in before (a new one would start on its own profile, all off).
MyForeverSuiteCharDB = { known = true }
local running = { Leatrix_Plus = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return running[name] or H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name)
  if H.loaded[name] then return true end
  return H.loadAddon(addons, name) and true or false, "MISSING"
end
local printed = {}
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.Print = function(msg) printed[#printed + 1] = msg end
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local R = ns.Rivals
check("Leatrix Plus blocks Auto Vendor", R.Of("AutoVendor") and R.Of("AutoVendor").title == "Leatrix Plus")
check("Leatrix Maps not running: Map Reveal free", R.Of("MapReveal") == nil)
check("Bug Tracker never blocked", R.Of("BugTracker") == nil)
ns.Packs.LoadWanted()
check("blocked pack not loaded at login", ns.Packs.IsStub(ns.modules.AutoVendor))
check("free pack loaded", not ns.Packs.IsStub(ns.modules.MapReveal))
check("stub of blocked module reads off", ns.ModuleOn(ns.modules.AutoVendor) == false)
local ok, err = pcall(ns.Start)
check("Start ok", ok, err)
check("report names Leatrix Plus once", #printed == 1 and printed[1]:find("Leatrix Plus", 1, true) ~= nil
  and printed[1]:find("Auto Vendor", 1, true) ~= nil, printed[1])
ns.SetEnabled("AutoVendor", true)
local av = ns.modules.AutoVendor
check("turning it on is refused", not ns.Packs.IsStub(av) and av.locked and not av.enabled)
check("lock explains why", type(av.lockedText) == "string" and av.lockedText:find("Leatrix Plus", 1, true) ~= nil)
check("own setting kept", ns.Packs.Wanted("AutoVendor") == true)
check("free module on", ns.modules.MapReveal.enabled == true)
local before = #printed
ns.Rivals.Report()
check("report not repeated when nothing changed", #printed == before)
-- Who blocks what: shown in the settings and by /mfs blocked.
check("Blocked names the rival", R.Blocked("AutoVendor") and R.Blocked("AutoVendor").title == "Leatrix Plus")
check("a free module isn't blocked", R.Blocked("MapReveal") == nil)
local titles = {}
for _, rival in ipairs(R.For("AutoVendor")) do titles[#titles + 1] = rival.title end
check("every rival of a module is listed", table.concat(titles, ","):find("Dejunk", 1, true) and table.concat(titles, ","):find("Scrap", 1, true), table.concat(titles, ","))
local by = R.ByRival(false)
check("grouped by rival", by[1] and by[1][1].title == "Leatrix Plus" and #by[1][2] >= 1)
local lines = {}
ns.PrintLine = function(msg) lines[#lines + 1] = msg end
local savedPrint = ns.Print
ns.Print = function(msg) lines[#lines + 1] = msg end
SlashCmdList.MYFOREVERSUITE("blocked")
check("/mfs blocked lists Leatrix Plus and Auto Vendor", #lines >= 2 and lines[2]:find("Leatrix Plus", 1, true) and lines[2]:find("Auto Vendor", 1, true), lines[2])
ns.Print = savedPrint
-- Questie and RXP Guides only count with their automation on.
running.Leatrix_Plus = nil
running.Questie = true
Questie = { db = { profile = { autoAccept = { enabled = false }, autocomplete = false } } }
check("Questie with automation off: free", R.Of("QuestAutomation") == nil)
Questie.db.profile.autocomplete = true
check("Questie turning in quests: blocks", R.Of("QuestAutomation") and R.Of("QuestAutomation").title == "Questie")
check("not sure before login (pack may load)", R.Sure("QuestAutomation") == false)
running.Questie = nil
running.RXPGuides = true
RXPSettings = { profileKeys = { ["Tester - Testrealm"] = "Main" }, profiles = { Main = { enableQuestAutomation = false } } }
check("RXP automation off: free", R.Of("QuestAutomation") == nil)
RXPSettings.profiles.Main.enableQuestAutomation = nil
RXPData = {}
check("RXP default (on): blocks", R.Of("QuestAutomation") and R.Of("QuestAutomation").title == "RXP Guides")
running.Chattynator = true
check("Chattynator blocks Chat Tweaks", R.Of("ChatTweaks") and R.Of("ChatTweaks").title == "Chattynator")
for _, e in ipairs(H.errors) do io.write("ERR ", e, "\n") end
io.write(fails == 0 and "all passed\n" or (fails .. " failed\n"))
os.exit(fails == 0 and 0 or 1)
