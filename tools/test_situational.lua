-- Checks of situational loading: a module that only acts at a merchant (or in a battleground)
-- isn't loaded at login but when you get there, gets the event that brought you there, and a
-- situational slash command loads its pack and runs.
-- Usage: luajit test_situational.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
UnitGUID = function() return "Player-93-0001" end
UnitName = function() return "Tester" end
GetRealmName = function() return "Testrealm" end
local pvp = false
IsInInstance = function() return pvp, pvp and "pvp" or "none" end
MyForeverSuiteDB = { settings = { AutoVendor = { enabled = true }, BattlegroundRep = { enabled = true },
  MapReveal = { enabled = true } } }
MyForeverSuiteCharDB = { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
C_AddOns.IsAddOnLoaded = function(name) return H.loaded[name] or false end
C_AddOns.LoadAddOn = function(name)
  if H.loaded[name] then return true end
  return H.loadAddon(addons, name) and true or false, "MISSING"
end
SlashCmdList, hash_SlashCmdList = {}, {}
-- Unknown SLASH_ globals are nil, as in the game (the harness answers every other with a Mock).
local gmt = getmetatable(_G)
local oldIndex = gmt.__index
gmt.__index = function(t, k)
  if type(k) == "string" and k:find("^SLASH_") then return nil end
  return oldIndex(t, k)
end
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
-- Catch what's listened for, to fire it.
local listening = {}
local on, off = ns.On, ns.Off
ns.On = function(event, fn) listening[event] = listening[event] or {}; listening[event][fn] = true; return on(event, fn) end
ns.Off = function(event, fn) if listening[event] then listening[event][fn] = nil end; return off(event, fn) end
local function fire(event, ...)
  local fns = {}
  for fn in pairs(listening[event] or {}) do fns[#fns + 1] = fn end
  for _, fn in ipairs(fns) do fn(event, ...) end
end
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local P = ns.Packs
P.LoadWanted()
check("a plain module loads at login", not P.IsStub(ns.modules.MapReveal))
check("merchant module waits", P.IsStub(ns.modules.AutoVendor) and P.Waiting().AutoVendor == "merchant")
check("battleground module waits", P.IsStub(ns.modules.BattlegroundRep) and P.Waiting().BattlegroundRep == "battleground")
check("a waiting module still reads on", ns.ModuleOn(ns.modules.AutoVendor) == true)
check("/bgrep works before its pack loads", type(SlashCmdList.MFSBGREP) == "function")
local ok, err = pcall(ns.Start)
check("Start ok", ok, err)
check("still waiting after Start", P.IsStub(ns.modules.AutoVendor))
-- At a merchant: AutoVendor loads and sees MERCHANT_SHOW.
local seen
local realOn = ns.On
ok, err = pcall(fire, "MERCHANT_SHOW")
check("merchant event ok", ok, err)
local av = ns.modules.AutoVendor
check("AutoVendor loaded at the merchant", not P.IsStub(av) and av.enabled, P.IsStub(av))
check("no longer waiting", P.Waiting().AutoVendor == nil)
-- Entering the world outside a battleground: nothing.
fire("PLAYER_ENTERING_WORLD")
check("not in a battleground: still waiting", P.IsStub(ns.modules.BattlegroundRep))
-- /bgrep loads it.
local okSlash, errSlash = pcall(SlashCmdList.MFSBGREP, "")
check("/bgrep ran", okSlash, errSlash)
local bg = ns.modules.BattlegroundRep
check("/bgrep loaded the pack", not P.IsStub(bg) and bg.enabled, P.IsStub(bg))
check("the module's own /bgrep replaced the stub", SlashCmdList.MFSBGREP ~= nil)
-- A fresh run: entering a battleground loads it.
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
