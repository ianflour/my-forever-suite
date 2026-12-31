-- Checks of Profession Cooldowns: recipes that share one cooldown are one saved entry (on WoW
-- Forever hundreds of recipes can share one), cooldowns under 3 hours aren't saved from the profession
-- window, old saves collapse, and ended, announced cooldowns are dropped.
-- Usage: luajit test_professioncooldowns.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local now = 1800000000
local combat = false
InCombatLockdown = function() return combat end
time = function() return now end
UnitGUID = function() return "Player-1-0001" end
UnitName = function() return "Alt" end
GetRealmName = function() return "Realm" end
local cooldowns = {}
linked = false
C_TradeSkillUI = {
  GetAllRecipeIDs = function()
    local ids = {}
    for id in pairs(cooldowns) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
  end,
  GetRecipeCooldown = function(id) return cooldowns[id] end,
  GetRecipeInfo = function(id) return { learned = id ~= 777 } end,
  IsTradeSkillLinked = function() return linked end,
}
local timers = {}
C_Timer = {
  After = function(_, fn) fn() end,
  NewTicker = function(_, fn) timers[#timers + 1] = fn; return { Cancel = function() end } end,
  NewTimer = function(_, fn) fn(); return { Cancel = function() end } end,
}
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
assert(H.loadAddon(addons, "MyForeverSuite_ProfessionCooldowns"))
local m = ns.modules.ProfessionCooldowns
local handlers = {}
rawset(m, "On", function(_, event, fn) handlers[event] = fn end)
rawset(m, "OnUnit", function(_, event, _, fn) handlers[event] = fn end)
local printed = {}
rawset(m, "Print", function(_, text) printed[#printed + 1] = text end)
ns.Frames.ErrorMessage = function() end
ns.Sounds.PlayOption = function() end
local fails, checks = 0, 0
local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1; print("FAIL: " .. what) end
end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
-- an old save: 300 recipes of one shared cooldown, one long gone and announced, one real
local db = {}
for k, v in pairs(m.defaults) do db[k] = v end
local old = {}
for id = 1257000, 1257299 do old[id] = { name = "Weave " .. id, ready = now + 86400, said = false } end
old[18560] = { name = "Mooncloth", ready = now - 10 * 86400, said = true }
old[11479] = { name = "Transmute", ready = now + 3600 * 20, said = false }
db.characters = { ["Player-1-0001"] = { name = "Player-Realm", spells = old } }
rawset(m, "db", db)
rawset(m, "enabled", true)
local ok, err = pcall(m.OnEnable, m)
check(ok, "enables: " .. tostring(err))
-- the module's check runs from its timer; run it the way the ticker does
check(#timers == 1, "one ticker")
timers[1]()
local spells = db.characters["Player-1-0001"].spells
check(count(spells) == 2, "old save collapses to one entry per shared cooldown, ended one dropped (" .. count(spells) .. ")")
check(spells[18560] == nil, "ended, announced cooldown dropped")
check(spells[11479] ~= nil, "separate cooldown kept")
-- the profession window: 200 recipes share a 4-day cooldown, one has a 10-minute cooldown
for id = 1258000, 1258199 do cooldowns[id] = 4 * 86400 end
cooldowns[555] = 600
cooldowns[556] = 4 * 3600
cooldowns[777] = 2 * 86400
handlers.TRADE_SKILL_SHOW()
check(spells[777] == nil, "recipe you haven't learned not saved")
local window = 0
for id in pairs(spells) do if id >= 1258000 and id <= 1258199 then window = window + 1 end end
check(window == 1, "a shared cooldown from the window is one entry (" .. window .. ")")
check(spells[555] == nil, "cooldown under 3 hours not saved")
check(spells[556] ~= nil, "4-hour cooldown saved")
-- opening the window again doesn't add more
handlers.TRADE_SKILL_SHOW()
local again = 0
for id in pairs(spells) do if id >= 1258000 and id <= 1258199 then again = again + 1 end end
check(again == 1, "second scan adds nothing")
-- another player's linked profession: nothing of it saved
linked = true
cooldowns[888] = 2 * 86400
handlers.TRADE_SKILL_SHOW()
check(spells[888] == nil, "linked profession not saved")
linked = false
cooldowns[888] = nil
-- casts: only recipes (and the Salt Shaker) are looked at, never in combat, never a secret id
C_TradeSkillUI.GetTradeSkillLineForRecipe = function(id) return (id == 11480 or id == 11481) and 171 or nil end
C_Spell.GetSpellTradeSkillLink = function() return nil end
C_Spell.GetSpellCooldown = function() return nil end
local I = m.internal
check(I.IsTradeSkill(11480) and I.IsTradeSkill(19566) and not I.IsTradeSkill(133), "tradeskill casts known")
cooldowns[11480], cooldowns[133] = 2 * 86400, 2 * 86400
local after = C_Timer.After
local queued = 0
C_Timer.After = function(_, fn) queued = queued + 1 end
I.OnCast(nil, "player", nil, 133)
check(queued == 0, "a non-profession cast makes no timer")
ns.IsNumber = (function(orig) return function(v) if v == "secret" then return false end return orig(v) end end)(ns.IsNumber)
I.OnCast(nil, "player", nil, "secret")
check(queued == 0, "a secret spell id is skipped")
combat = true
I.OnCast(nil, "player", nil, 11480)
check(queued == 0, "nothing in combat")
combat = false
I.OnCast(nil, "player", nil, 11480)
I.OnCast(nil, "player", nil, 11480)
check(queued == 1, "one look for a burst of crafts")
I.LookAtCast()
local saved = false
for _, spell in pairs(spells) do if spell.ready == now + 2 * 86400 then saved = true end end
check(saved, "the recipe's cooldown is saved")
C_Timer.After = after
cooldowns[11480], cooldowns[133] = nil, nil
-- when it ends, it's announced once
printed = {}
now = now + 4 * 86400 + 10
timers[1]()
local about = 0
for _, text in ipairs(printed) do if text:find("Weave", 1, true) or text:find("1258", 1, true) then about = about + 1 end end
check(#printed >= 1, "ended cooldowns announced")
check(about <= 2, "each shared cooldown announced once, not per recipe (" .. about .. " lines)")
-- days later the announced ones are gone
now = now + 4 * 86400
timers[1]()
check(count(spells) == 0, "announced cooldowns dropped after a few days (" .. count(spells) .. " left)")
print(("%d checks, %d failed"):format(checks, fails))
print(fails == 0 and "ALL PASSED" or "FAILURES")

os.exit(fails == 0 and 0 or 1)
