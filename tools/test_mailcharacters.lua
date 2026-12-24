-- Checks of Mail Characters: which of your characters are listed, in what order, and the full
-- name a letter gets; and the core's character list saving each character's full name and side.
-- Usage: luajit test_mailcharacters.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
UnitGUID = function() return "Player-1-AAA" end
UnitName = function() return "Ford" end
UnitFullName = function() return "Ford", "Bronco" end
UnitFactionGroup = function() return "Horde" end
UnitClass = function() return "Warrior", "WARRIOR" end
UnitLevel = function() return 60 end
GetRealmName = function() return "" end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  print((ok and "ok   " or "FAIL ") .. what)
  if not ok then fails = fails + 1 end
end

-- The core saves the full name and side.
ns.Profiles.Login(true)
local me = ns.Profiles.Me()
check(me and me.full == "Ford-Bronco" and me.faction == "Horde", "full name and side saved: " .. tostring(me and me.full))

assert(H.loadAddon(addons, "MyForeverSuite_MailCharacters"))
local m = ns.modules.MailCharacters
local I = m.internal
local chars = {
  { full = "Ford-Bronco", class = "WARRIOR", level = 60, faction = "Horde", current = true },
  { full = "Ford-Escape", class = "MAGE", level = 20, faction = "Horde" },
  { full = "Ford-Fiesta", class = "PRIEST", level = 45, faction = "Horde" },
  { full = "Hans-Hagelsturm", class = "PALADIN", level = 30, faction = "Alliance" },
  { full = "Grilled-Cheese", class = "DRUID", level = 10 },
  { name = "Ford", class = "SHAMAN", level = 1 },
}
local list = I.List(chars, "Horde", false)
check(#list == 3, "you, the other side and unnamed characters left out: " .. #list)
check(list[1].full == "Ford-Fiesta" and list[2].full == "Ford-Escape" and list[3].full == "Grilled-Cheese",
  "highest level first; side not known yet still listed")
list = I.List(chars, "Horde", true)
check(#list == 4 and list[4].full == "Hans-Hagelsturm" and list[4].other, "the other side last, marked, when asked")
check(I.Unnamed(chars) == 1, "characters known only by first name counted")
local text, focused
SendMailNameEditBox = { SetText = function(_, t) text = t end, SetCursorPosition = function() end }
SendMailSubjectEditBox = { SetFocus = function() focused = true end }
check(I.Address("Ford-Escape") and text == "Ford-Escape" and focused, "a click addresses the letter with the full name")
check(not I.Address(nil), "nothing to address")

print(("%d checks, %d failing"):format(checks, fails))
os.exit(fails == 0 and 0 or 1)
