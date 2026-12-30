-- Checks of the Suite Hotbar and the macro list it shares with the minimap icon's menu: which
-- macros show (only those whose command works), running one, hiding one, the layout, and the
-- minimap menu in each "Menu Shows" mode.
-- Usage: luajit test_suitebar.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local Slash = ns.Slash
io.stdout:setvbuf("no")
SlashCmdList = {}
-- The harness makes up any global: end each command's alias list.
SLASH_MYFOREVERSUITE2, SLASH_MFSTRANSPORT2 = false, false
hash_SlashCmdList = {}
local ran = {}
SLASH_MYFOREVERSUITE1 = "/mfs"
SlashCmdList.MYFOREVERSUITE = function(msg) ran[#ran + 1] = "mfs:" .. msg end
check(Slash.Handler("/mfs layout") == SlashCmdList.MYFOREVERSUITE, "the handler of /mfs layout")
check(select(2, Slash.Handler("/mfs  layout ")) == "layout", "its text after the command")
check(Slash.Handler("/nothing") == nil, "no handler for an unknown command")
local heard = 0
Slash.OnChange(function() heard = heard + 1 end)
Slash.MacroAction("the timetable", "Transport - MFS", "INV_Misc_PocketWatch_01", "/transport")
Slash.MacroAction("the timetable", "Transport - MFS", "INV_Misc_PocketWatch_01", "/transport")
check(heard == 1, "a new macro is announced once")
local list = Slash.Available()
local labels = {}
for _, e in ipairs(list) do labels[#labels + 1] = e.label end
check(table.concat(labels, ",") == "Layout,Settings", "only working commands: " .. table.concat(labels, ","))
Slash.Add("MFSTRANSPORT", "/transport", function(msg) ran[#ran + 1] = "transport:" .. msg end)
check(heard == 2, "a new slash command is announced")
list = Slash.Available()
check(#list == 3 and list[3].label == "Transport", "the module's macro shows once its command works")
check(list[3].iconPath == "Interface\\Icons\\INV_Misc_PocketWatch_01", "icon path from an icon name")
check(list[2].iconPath:find("INV_Misc_Gear_01", 1, true) ~= nil, "icon path kept when it's a path")
Slash.Run("/mfs layout")
Slash.Run("/transport")
check(ran[1] == "mfs:layout" and ran[2] == "transport:", "running macros calls their commands")

-- A frame that keeps its fields, scripts and points; every other method does nothing.
local realCreateFrame = CreateFrame
local function newFrame()
  local f = { scripts = {}, points = {}, shown = true }
  return setmetatable(f, { __index = function(_, key)
    if key == "SetScript" then return function(self, name, fn) self.scripts[name] = fn end end
    if key == "GetScript" then return function(self, name) return self.scripts[name] end end
    if key == "SetPoint" then return function(self, ...) self.points[#self.points + 1] = { ... } end end
    if key == "ClearAllPoints" then return function(self) self.points = {} end end
    if key == "GetPoint" then return function(self, i) return unpack(self.points[i or 1] or {}) end end
    if key == "Show" then return function(self) self.shown = true end end
    if key == "Hide" then return function(self) self.shown = false end end
    if key == "SetShown" then return function(self, on) self.shown = on and true or false end end
    if key == "IsShown" then return function(self) return self.shown end end
    if key == "IsMouseOver" then return function() return false end end
    if key == "CreateTexture" or key == "CreateFontString" then return function() return newFrame() end end
    if type(key) == "string" and key:match("^%u") then return function() end end
    return nil
  end })
end
CreateFrame = function() return newFrame() end
assert(H.loadAddon(addons, "MyForeverSuite_SuiteBar"), "bar loads")
CreateFrame = realCreateFrame
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end
local M = ns.modules.SuiteBar
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local registered
ns.EditMode.Register = function(frame) registered = frame end
ns.EditMode.Unregister = function() registered = nil end
local ok, err = pcall(M.OnEnable, M)
check(ok, "bar enables: " .. tostring(err))
local I = M.internal
check(I.Layout() == 3, "three buttons")
db.hidden["Layout - MFS"] = true
check(I.Layout() == 2 and #I.Shown() == 2, "a hidden one goes")
local holder, buttons = I.Frame()
check(registered == holder, "the bar moves in Edit Mode")
check(buttons[1].entry.label == "Settings" and buttons[2].entry.label == "Transport", "buttons in order")
db.columns = 1
I.Layout()
check(select(2, buttons[2]:GetPoint(1)) ~= nil, "laid out")
ran = {}
buttons[2]:GetScript("OnClick")(buttons[2], "LeftButton")
check(ran[1] == "transport:", "clicking a button runs its macro")
Slash.Remove("MFSTRANSPORT", "/transport")
check(#I.Shown() == 1, "a module turned off loses its button")
ok, err = pcall(M.OnDisable, M)
check(ok, "bar disables: " .. tostring(err))

-- The minimap icon's menu.
assert(H.loadAddon(addons, "MyForeverSuite_MinimapButton"), "minimap button loads")
local MB = ns.modules.MinimapButton
check(MB.defaults.menuShows == "windows", "the menu shows the suite's windows by default")
local found = false
for _, option in ipairs(MB.options) do if option.key == "menuShows" then found = #option.choices == 3 end end
check(found, "a Menu Shows setting with three choices")
check(ns.L.MINIMAPBUTTON_GROUP_WINDOWS == "Suite Windows", "its texts")
-- Commands without a macro: one short entry per module, by the module's category.
ns.modules.Secrets = ns.modules.Secrets or { title = "Secrets", category = "quests" }
local savedList = SlashCmdList
SlashCmdList = {} -- the harness answers SLASH_* with any name: keep the "taken" check short
Slash.Add("MFSSECRETS2", "/secrets2", function() end, "Open the secrets window", "Secrets")
SlashCmdList = {}
Slash.Add("MFSEVENTS2", "/events2", function() end, "Open the World Events guides", "Secrets")
local entries, secrets = MB.internal.WindowEntries(), 0
SlashCmdList = savedList
for _, e in ipairs(entries) do
  if e.label == "Secrets" then secrets = secrets + 1; check(e.category == "quests", "under the module's category") end
end
check(secrets == 1, "one entry per module, with its title")
I.SetAll(false)
check(#I.Shown() == 0, "Hide All hides every button")
I.SetAll(true)
check(#I.Shown() > 0, "Show All shows them again")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
