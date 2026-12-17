-- Checks of the suite's own Layout Mode (Lib/EditMode.lua): it never hooks Blizzard's Edit Mode,
-- starts and stops on its own, refuses combat and Blizzard's Edit Mode, waits for the settings,
-- and its window lists, resets and closes.
-- Usage: luajit test_layout.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
local W = { combat = false, blizzard = false, hooks = {}, frames = {} }
InCombatLockdown = function() return W.combat end
hooksecurefunc = function(target, name)
  W.hooks[#W.hooks + 1] = { target = target, name = name }
end
local Frame = {}
local function noop() return MOCK end
local methods = {
  Show = function(self) self.shown = true end,
  Hide = function(self) self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end,
  SetShown = function(self, on) if on then self:Show() else self:Hide() end end,
  IsShown = function(self) return self.shown end,
  IsVisible = function(self) return self.shown end,
  SetScript = function(self, name, fn) self.scripts[name] = fn end,
  GetScript = function(self, name) return self.scripts[name] end,
  HookScript = function(self, name, fn)
    local old = self.scripts[name]
    self.scripts[name] = function(...) if old then old(...) end fn(...) end
    W.hooks[#W.hooks + 1] = { target = self, name = name }
  end,
  RegisterEvent = function(self, event) self.events[event] = true end,
  UnregisterEvent = function(self, event) self.events[event] = nil end,
  SetText = function(self, text) self.text = text end,
  GetText = function(self) return rawget(self, "text") end,
  SetChecked = function(self, on) self.checked = on end,
  GetChecked = function(self) return rawget(self, "checked") end,
  GetWidth = function(self) return rawget(self, "width") or 100 end,
  GetHeight = function(self) return rawget(self, "height") or 40 end,
  SetWidth = function(self, w) self.width = w end,
  SetHeight = function(self, h) self.height = h end,
  SetSize = function(self, w, h) self.width, self.height = w, h end,
  GetCenter = function(self) return rawget(self, "cx") or 500, rawget(self, "cy") or 400 end,
  GetScale = function() return 1 end,
  GetEffectiveScale = function() return 1 end,
  GetFrameLevel = function() return 1 end,
  GetFrameStrata = function(self) return rawget(self, "strata") or "MEDIUM" end,
  SetFrameStrata = function(self, s) self.strata = s end,
  GetStringHeight = function() return 12 end,
  IsMouseOver = function() return false end,
  CreateTexture = function(self) return Frame.new() end,
  CreateFontString = function(self) return Frame.new() end,
  GetChildren = function() end,
}
function Frame.new(kind)
  local f = setmetatable({ shown = kind ~= "hidden", scripts = {}, events = {} }, {
    __index = function(_, k) return methods[k] or noop end })
  W.frames[#W.frames + 1] = f
  return f
end
CreateFrame = function() local f = Frame.new(); f.shown = true; return f end
UIParent = Frame.new()
UIParent.width, UIParent.height, UIParent.cx, UIParent.cy = 1920, 1080, 960, 540
EditModeManagerFrame = Frame.new("hidden")
EditModeManagerFrame.IsEditModeActive = function() return W.blizzard end
SettingsPanel = Frame.new("hidden")
DONE = "Done"
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
local fails = 0
local function check(what, cond, extra)
  io.write((cond and "ok   " or "FAIL ") .. what .. (extra and ("  (" .. tostring(extra) .. ")") or "") .. "\n")
  if not cond then fails = fails + 1 end
end
local loadErrors = {}
for _, e in ipairs(H.errors) do
  if e:find("EditMode") or e:find("Settings") or e:find("Commands") then loadErrors[#loadErrors + 1] = e end
end
check("core files load", #loadErrors == 0, table.concat(loadErrors, " | "))
ns.db = {}
local printed = {}
ns.Print = function(text) printed[#printed + 1] = text end
ns.Confirm = function(_, _, fn) fn() end
local E = ns.EditMode
local function fire(event)
  for _, f in ipairs(W.frames) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event) end
  end
end
local function blizzardHooks()
  local n = 0
  for _, hook in ipairs(W.hooks) do
    if hook.target == EditModeManagerFrame then n = n + 1 end
  end
  return n
end
-- A frame registered the way modules do.
local frame = Frame.new()
local changes, moved, resets = {}, nil, 0
E.Register(frame, "Test Frame", function(x, y) moved = { x, y } end, {
  onChange = function(on) changes[#changes + 1] = on end,
  reset = function() resets = resets + 1 end,
})
local hidden = Frame.new("hidden")
E.Register(hidden, "Another", function() end, {})
check("no hooks on Blizzard's Edit Mode", blizzardHooks() == 0, blizzardHooks())
check("starts off", E.IsActive() == false)
-- Blizzard's Edit Mode no longer drives the suite's.
EditModeManagerFrame:Show()
W.blizzard = true
check("Blizzard's Edit Mode seen by BlizzardActive", E.BlizzardActive() == true)
check("Blizzard's Edit Mode doesn't turn Layout Mode on", E.IsActive() == false and #changes == 0)
check("Layout Mode refused while Blizzard's Edit Mode is open", E.Enter() == false and E.IsActive() == false,
  printed[#printed])
EditModeManagerFrame:Hide()
W.blizzard = false
check("BlizzardActive off again", E.BlizzardActive() == false)
-- Combat.
W.combat = true
check("refused in combat", E.Enter() == false and not E.IsActive(), printed[#printed])
W.combat = false
-- On.
check("Enter starts it", E.Enter() == true and E.IsActive() == true)
check("onChange(true)", changes[#changes] == true)
local info = frame:GetChildren()
local toolbar = E.Toolbar()
check("toolbar shown", toolbar and toolbar:IsShown())
local rows = 0
for _, row in ipairs(toolbar.rows) do if row:IsShown() then rows = rows + 1 end end
check("toolbar lists both frames", rows == 2, rows)
check("rows sorted by label", toolbar.rows[1].frame == hidden and toolbar.rows[2].frame == frame)
check("hidden frame greyed in list", rawget(toolbar.rows[1].text, "text"):find("|cff808080") ~= nil, toolbar.rows[1].text.text)
toolbar.rows[2].scripts.OnClick(toolbar.rows[2])
check("click row selects frame", toolbar.rows[2].highlight.shown and not toolbar.rows[1].highlight.shown)
-- Grid and snap preferences.
toolbar.grid.checked = true
toolbar.grid.scripts.OnClick(toolbar.grid)
check("grid saved", ns.db.layoutMode.grid == true)
toolbar.snap.checked = false
toolbar.snap.scripts.OnClick(toolbar.snap)
check("snap saved", ns.db.layoutMode.snap == false)
-- Reset all.
toolbar.reset.scripts.OnClick(toolbar.reset)
check("Reset All resets frames", resets == 1, resets)
-- Escape: first deselects, then leaves.
toolbar.scripts.OnKeyDown(toolbar, "ESCAPE")
check("Escape deselects first", E.IsActive() and not toolbar.rows[2].highlight.shown)
toolbar.scripts.OnKeyDown(toolbar, "ESCAPE")
check("second Escape leaves", not E.IsActive() and not toolbar:IsShown())
check("onChange(false)", changes[#changes] == false)
-- Combat closes it.
E.Enter()
W.combat = true
fire("PLAYER_REGEN_DISABLED")
check("combat closes it", not E.IsActive(), printed[#printed])
W.combat = false
-- Waits for Blizzard's settings to close when the game's panel manager doesn't handle them.
SettingsPanel.GetAttribute = function() return nil end
UIPanelWindows = {}
local hiddenByManager = 0
HideUIPanel = function(frame) hiddenByManager = hiddenByManager + 1; frame:Hide() end
SettingsPanel:Show()
check("waits while settings open", E.Enter() == false and not E.IsActive(), printed[#printed])
SettingsPanel:Hide()
check("starts once settings close", E.IsActive())
E.Exit()
SettingsPanel:Show()
SettingsPanel:Hide()
check("doesn't start on a later settings close", not E.IsActive())
-- A managed settings window is closed through HideUIPanel, then Layout Mode starts at once.
UIPanelWindows = { SettingsPanel = { area = "center" } }
SettingsPanel:Show()
check("closes the settings and starts", E.Enter() == true and E.IsActive() and not SettingsPanel:IsShown()
  and hiddenByManager == 1)
E.Exit()
UIPanelWindows = {}
-- Toggle, binding, command.
MyForeverSuite_ToggleLayout()
check("binding toggles on", E.IsActive())
MyForeverSuite_ToggleLayout()
check("binding toggles off", not E.IsActive())
local found
for _, line in ipairs(ns.Commands()) do
  if line.command == "/mfs layout" then found = true end
end
check("/mfs layout listed", found)
SlashCmdList.MYFOREVERSUITE("layout")
check("/mfs layout toggles", E.IsActive())
E.Exit()
local xml = io.open(core .. "/Bindings.xml"):read("*a")
check("binding declared", xml:find('name="MYFOREVERSUITE_LAYOUT"') ~= nil)
check("binding named", type(BINDING_NAME_MYFOREVERSUITE_LAYOUT) == "string")
-- Registering while active shows the frame's box right away.
E.Enter()
local late = Frame.new()
local lateOn
E.Register(late, "Late", function() end, { onChange = function(on) lateOn = on end })
check("late frame joins", lateOn == true)
E.Unregister(late)
check("unregistered frame told", lateOn == false)
E.Exit()
-- Saving Blizzard layout settings only waits for Blizzard's Edit Mode, not the suite's.
local src = io.open(core .. "/Lib/EditMode.lua"):read("*a")
check("SaveSettings checks Blizzard's Edit Mode", src:find("InCombatLockdown%(%) or EditMode%.BlizzardActive%(%)") ~= nil)
-- Callers that reveal Blizzard frames follow Blizzard's Edit Mode.
local function has(rel, pattern)
  local f = io.open(addons .. "/" .. rel)
  local text = f and f:read("*a") or ""
  if f then f:close() end
  return text:find(pattern, 1, true) ~= nil
end
check("HideDamageMeter uses BlizzardActive", has("MyForeverSuite_HideDamageMeter/HideDamageMeter.lua", "BlizzardActive()"))
check("HideUnitFrames uses BlizzardActive", has("MyForeverSuite_HideUnitFrames/HideUnitFrames.lua", "BlizzardActive()"))
check("HideMenuBars uses BlizzardActive", has("MyForeverSuite_HideMenuBars/HideMenuBars.lua", "BlizzardActive()"))
check("StatusBars uses BlizzardActive", has("MyForeverSuite_LibStatusBars/StatusBars.lua", "BlizzardActive()"))
check("CurrencyBar no longer hooks Edit Mode", not has("MyForeverSuite_CurrencyBar/CurrencyBar.lua", "EditModeManagerFrame"))
check("LootLog no longer hooks Edit Mode", not has("MyForeverSuite_LootLog/LootLog.lua", "EditModeManagerFrame"))
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
