-- Checks that Sticky Note and Wishlist can put a macro that opens them on the cursor: it's
-- made once in the general macros, kept up to date, and refused in combat.
-- Usage: luajit test_notemacros.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local W = { combat = false, macros = {}, picked = nil, errors = {} }
InCombatLockdown = function() return W.combat end
GetMacroIndexByName = function(name)
  for i, m in ipairs(W.macros) do if m.name == name then return i end end
  return 0
end
CreateMacro = function(name, icon, body, perCharacter)
  if #W.macros >= 2 then error("full") end
  W.macros[#W.macros + 1] = { name = name, icon = icon, body = body, perCharacter = perCharacter }
  return #W.macros
end
GetMacroBody = function(i) return W.macros[i].body end
EditMacro = function(i, name, icon, body) W.macros[i].body = body end
PickupMacro = function(i) W.picked = i end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.Frames.ErrorMessage = function(msg) W.errors[#W.errors + 1] = msg end
MyForeverSuite_Private = ns
assert(H.loadAddon(addons, "MyForeverSuite_StickyNote"))
assert(H.loadAddon(addons, "MyForeverSuite_Wishlist"))
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function action(module, label)
  for _, a in ipairs(ns.modules[module].actions) do
    if a.name == label then return a.fn end
  end
end
local note = action("StickyNote", ns.L.STICKYNOTE_MACRO)
local wish = action("Wishlist", ns.L.WISHLIST_MACRO)
check(note and wish, "both modules have a macro action")
note()
check(#W.macros == 1 and W.macros[1].name == "Note - MFS" and W.macros[1].body == "/note", "note macro made")
check(W.macros[1].perCharacter == nil, "kept in the general macros")
check(W.picked == 1, "note macro on the cursor")
note()
check(#W.macros == 1, "not made twice")
W.macros[1].body = "/say hi"
note()
check(W.macros[1].body == "/note", "brought back up to date")
wish()
check(W.macros[2] and W.macros[2].name == "Wishlist - MFS" and W.macros[2].body == "/wishlist" and W.picked == 2,
  "wishlist macro made and picked up")
W.combat, W.picked = true, nil
note()
check(W.picked == nil and #W.errors == 1, "refused in combat")
W.combat = false
W.macros[1].name = "other"
W.macros = { W.macros[1], W.macros[2] }
W.macros[2].name = "other2"
note()
check(W.errors[2] and W.errors[2]:find("Note - MFS", 1, true), "says so when there's no room: " .. tostring(W.errors[2]))
check(#H.errors == 0, table.concat(H.errors, " | "))
print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")

os.exit(fails == 0 and 0 or 1)
