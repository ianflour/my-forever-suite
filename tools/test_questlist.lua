-- Checks of the Quest Tracker's own quest list: zone groups (yours first), level sort, folding
-- zones and quests, scrolling past the height cap, the clicks, and hiding Blizzard's tracker.
-- Usage: luajit test_questlist.lua <AddOns dir>
local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
issecretvalue = function() return false end
securecallfunction = function(fn, ...) return fn(...) end
MyForeverSuiteDB, MyForeverSuiteCharDB = {}, { known = true }
combat = false
InCombatLockdown = function() return combat end

-- A small working frame: points, size, text, shown, scripts.
local frames = {}
local Frame = {}
Frame.__index = function(self, key)
  local own = rawget(Frame, key)
  if own then return own end
  if type(key) == "string" and key:match("^%u") then return function() return nil end end
  return nil
end
local function newObject(kind, name, parent)
  local f = setmetatable({ kind = kind, name = name, parent = parent, shown = true, w = 0, h = 0, scale = 1,
    scripts = {}, alpha = 1, children = {} }, Frame)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
function Frame:SetScript(event, fn) self.scripts[event] = fn end
function Frame:GetScript(event) return self.scripts[event] end
function Frame:HookScript(event, fn)
  local old = self.scripts[event]
  self.scripts[event] = function(...) if old then old(...) end fn(...) end
end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:SetShown(on) self.shown = on and true or false end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown end
function Frame:SetWidth(w) self.w = w end
function Frame:SetHeight(h) self.h = h end
function Frame:SetSize(w, h) self.w, self.h = w, h end
function Frame:GetWidth() return self.w end
function Frame:GetHeight() return self.h end
function Frame:SetScale(s) self.scale = s end
function Frame:GetScale() return self.scale end
function Frame:GetEffectiveScale() return self.scale end
function Frame:SetAlpha(a) self.alpha = a end
function Frame:GetAlpha() return self.alpha end
function Frame:GetFrameLevel() return 5 end
function Frame:ClearAllPoints() self.points = {} end
function Frame:SetPoint(...) self.points = self.points or {}; self.points[#self.points + 1] = { ... } end
function Frame:GetRight() return self.right end
function Frame:GetTop() return self.top end
function Frame:IsProtected() return self.protected end
function Frame:CreateTexture() return newObject("Texture", nil, self) end
function Frame:CreateFontString() return newObject("FontString", nil, self) end
function Frame:SetText(t)
  -- The game refuses text on a font string with no font yet.
  if self.kind == "FontString" and not (self.fontObject or self.font) then error("FontString:SetText(): Font not set") end
  self.text = t
end
function Frame:GetText() return self.text end
function Frame:SetTextColor(r, g, b) self.color = { r, g, b } end
function Frame:SetFontObject(o) self.fontObject = o end
-- Text wraps: one 14-pixel line per 30 characters.
function Frame:GetStringHeight() return 14 * math.max(1, math.ceil(#(self.text or "") / 30)) end
function Frame:SetFont(file, size, flags) self.font = { file, size, flags } end
function Frame:GetFont() return self.font and self.font[1], self.font and self.font[2], self.font and self.font[3] end
function Frame:SetVerticalScroll(v) self.vscroll = v end
function Frame:SetScrollChild(c) self.child = c end
function Frame:SetNormalTexture(t) self.normal = t end
function Frame:Click(button) self.scripts.OnClick(self, button or "LeftButton") end
CreateFrame = function(kind, name, parent) return newObject(kind, name, parent) end
CreateFont = function(name) return newObject("Font", name) end
UIParent = newObject("Frame", "UIParent")
UIParent.w, UIParent.h = 1920, 1080
ObjectiveTrackerFrame = newObject("Frame", "ObjectiveTrackerFrame")
ObjectiveTrackerFrame.right, ObjectiveTrackerFrame.top = 1800, 800
GameTooltip = newObject("GameTooltip", "GameTooltip")
GetCursorPosition = function() return 0, 0 end
GetQuestLink = function(id) return "|Hquest:" .. id .. "|h[Q" .. id .. "]|h" end
GetQuestDifficultyColor = function() return { r = 1, g = 1, b = 0 } end
IsShiftKeyDown = function() return false end
IsControlKeyDown = function() return false end
local zone = "Westfall"
GetRealZoneText = function() return zone end
local super = 0
C_SuperTrack = { GetSuperTrackedQuestID = function() return super end,
  SetSuperTrackedQuestID = function(id) super = id end, IsSuperTrackingAnything = function() return super ~= 0 end }

-- A quest log: Elwynn (two quests), Westfall (two quests), and one untracked quest in Westfall.
local log = {
  { isHeader = true, title = "Elwynn Forest" },
  { questID = 1, title = "Wolves", level = 8 },
  { questID = 2, title = "Kobolds", level = 5 },
  { isHeader = true, title = "Westfall" },
  { questID = 3, title = "Defias", level = 14 },
  { questID = 4, title = "Murlocs", level = 12 },
  { questID = 5, title = "Untracked", level = 11 },
}
local watched = { 1, 2, 3, 4 }
local complete = { [2] = true }
local objectives = {
  [1] = { { text = "Wolf killed: 3/8", finished = false, numFulfilled = 3, numRequired = 8 } },
  [3] = { { text = "Defias slain: 10/10", finished = true, numFulfilled = 10, numRequired = 10 },
    { text = "Red Bandana: 2/15", finished = false, numFulfilled = 2, numRequired = 15 } },
  [4] = { { text = "Murloc fin: 1/6", finished = false, numFulfilled = 1, numRequired = 6 } },
}
C_QuestLog = {
  GetNumQuestLogEntries = function() return #log, 5 end,
  GetInfo = function(i) return log[i] end,
  GetNumQuestWatches = function() return #watched end,
  GetQuestIDForQuestWatchIndex = function(i) return watched[i] end,
  GetQuestObjectives = function(id) return objectives[id] or {} end,
  IsComplete = function(id) return complete[id] == true end,
  IsFailed = function() return false end,
  GetLogIndexForQuestID = function(id) for i, e in ipairs(log) do if e.questID == id then return i end end end,
  GetMaxNumQuestsCanAccept = function() return 25 end,
  AddQuestWatch = function(id) for _, w in ipairs(watched) do if w == id then return end end watched[#watched + 1] = id end,
  RemoveQuestWatch = function(id) for i, w in ipairs(watched) do if w == id then table.remove(watched, i) return end end end,
  GetTitleForQuestID = function() return nil end,
}

local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
ns.db, ns.charDB = MyForeverSuiteDB, MyForeverSuiteCharDB
ns.QuestieDB.IsReady = function() return true end
ns.QuestieDB.Quest = function(id) if id == 2 then return { finishers = { npcs = { 9 }, objects = {} } } end end
ns.QuestieDB.Npc = function(id) if id == 9 then return { name = "Marshal Dughan" } end end
ns.EditMode.Register = function() end
ns.EditMode.Unregister = function() end
ns.EditMode.IsActive = function() return false end
ns.EditMode.BlizzardActive = function() return false end
local menus = {}
ns.Menus.Open = function(_, generator)
  local root = ns.Menus.Describe(generator)
  menus[#menus + 1] = root
  return true
end
assert(H.loadAddon(addons, "MyForeverSuite_QuestTracker"), "tracker loads")
for _, e in ipairs(H.errors) do print("LOAD ERROR " .. e) end

local fails = 0
local function check(ok, what)
  io.write((ok and "ok   " or "FAIL ") .. what .. "\n")
  if not ok then fails = fails + 1 end
end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local M = ns.modules.QuestTracker
local db = {}
for k, v in pairs(M.defaults) do db[k] = type(v) == "table" and {} or v end
rawset(M, "db", db)
rawset(M, "enabled", true)
local list = M.internal.list

-- Data: tracked quests, your zone first.
local groups, count = list.Data()
check(count == 4, "four tracked quests: " .. count)
check(groups[1].name == "Westfall" and groups[1].here and groups[2].name == "Elwynn Forest", "your zone first")
check(#groups[1].quests == 2 and groups[1].quests[1].id == 3, "log order inside a zone")
check(groups[2].quests[2].complete and groups[2].quests[2].turnIn == "Marshal Dughan", "complete: who takes it")
db.sort = "low"
groups = list.Data()
check(groups[1].quests[1].id == 4 and groups[2].quests[1].id == 2, "sorted by level, lowest first")
db.sort = "off"
db.listShows = "all"
groups, count = list.Data()
check(count == 5 and #groups[1].quests == 3, "all quests in the log")
db.listShows = "watched"

-- Drawing.
list.Update()
local frame = list.Frame()
check(frame and frame.shown, "the list shows")
check(ObjectiveTrackerFrame.shown == false and ObjectiveTrackerFrame.alpha == 0, "Blizzard's tracker hidden")
local function rowsShown()
  local out = {}
  for _, f in ipairs(frames) do
    if f.kind == "Button" and f.parent and f.parent.kind == "Frame" and f.data and f.shown and f.text == nil then
      out[#out + 1] = f
    end
  end
  return out
end
-- Rows are buttons whose text is a child font string.
local function visibleRows()
  local out = {}
  for _, f in ipairs(frames) do
    if f.kind == "FontString" and f.parent and f.parent.data ~= nil and f.parent.shown then
      out[#out + 1] = { row = f.parent, text = plain(f.text) }
    end
  end
  return out
end
local function texts()
  local out = {}
  for _, r in ipairs(visibleRows()) do out[#out + 1] = r.text end
  return table.concat(out, "\n")
end
local all = texts()
check(all:find("Westfall\n[14] Defias\n- Defias slain: 10/10\n- Red Bandana: 2/15\n[12] Murloc", 1, true) ~= nil,
  "zone, quests and objectives in order")
check(all:find("[5] Kobolds (Complete)\nTurn in to Marshal Dughan", 1, true) ~= nil, "complete quest names its turn-in")
local function rowFor(text)
  for _, r in ipairs(visibleRows()) do if r.text:find(text, 1, true) == 1 then return r.row end end
end
-- Fold a quest, then a zone.
rowFor("[14] Defias"):Click("LeftButton")
list.Draw()
all = texts()
check(all:find("[14] Defias (1/2)\n[12] Murloc", 1, true) ~= nil, "folded quest shows its count")
check(db.folded["q:3"] == true, "fold remembered")
rowFor("Elwynn Forest"):Click("LeftButton")
list.Draw()
all = texts()
check(all:find("Elwynn Forest (2)", 1, true) ~= nil and not all:find("Wolves", 1, true), "folded zone hides its quests")
-- Right-click a zone: fold the others.
rowFor("Elwynn Forest"):Click("RightButton")
check(#menus == 1 and menus[1].items[2].text == ns.L.QUESTTRACKER_LIST_ONLY_THIS, "zone menu")
menus[1].items[2].fn()
list.Draw()
check(db.folded["z:Westfall"] == true and db.folded["z:Elwynn Forest"] == nil, "fold the other zones")
db.folded = {}
-- Ctrl-click focuses; shift-click with no chat box untracks.
IsControlKeyDown = function() return true end
list.Draw()
rowFor("[12] Murlocs"):Click("LeftButton")
IsControlKeyDown = function() return false end
check(super == 4, "ctrl-click focuses")
list.Draw()
local found = false
for _, r in ipairs(visibleRows()) do
  if r.text:find("[12] Murlocs", 1, true) and r.row.mark.shown then found = true end
end
check(found, "the focused quest is marked")
ChatFrameUtil = false
ChatEdit_InsertLink = function() return false end
IsShiftKeyDown = function() return true end
rowFor("[12] Murlocs"):Click("LeftButton")
IsShiftKeyDown = function() return false end
check(#watched == 3, "shift-click untracks")
C_QuestLog.AddQuestWatch(4)

-- Scrolling past the height cap.
for i = 10, 40 do
  log[#log + 1] = { questID = i, title = "Filler quest number " .. i, level = 10 }
  watched[#watched + 1] = i
  objectives[i] = { { text = "Thing done: 0/1", finished = false, numFulfilled = 0, numRequired = 1 } }
end
db.listHeight = 300
list.Draw()
local offset, range = list.Scroll()
check(range > 0 and frame.h <= 300, "a long list stops at its height and scrolls (range " .. range .. ")")
frame.children = nil
local scrollFrame
for _, f in ipairs(frames) do if f.kind == "ScrollFrame" then scrollFrame = f end end
scrollFrame.scripts.OnMouseWheel(scrollFrame, -1)
offset = list.Scroll()
check(offset == 40 and scrollFrame.vscroll == 40, "the wheel scrolls")
scrollFrame.scripts.OnMouseWheel(scrollFrame, 100)
check(list.Scroll() == 0, "can't scroll above the top")
list.SetScroll(1e6)
check(list.Scroll() == range, "nor below the bottom")
-- Header fold.
db.state.listFolded = true
list.Draw()
check(frame.h < 40, "folded list is just its header")
db.state.listFolded = nil

-- At login the tracker's login setting folds the list.
db.login = "collapse"
list.OnEnteringWorld(nil, true, false)
check(db.state.listFolded == true, "login collapse folds the list")
db.login = "off"
list.OnEnteringWorld(nil, true, false)
check(db.state.listFolded == nil, "login off opens it")

-- Text size reaches the list's fonts.
db.textScale = 150
list.StyleFonts()
check(_G.MyForeverSuiteQuestListQuestFont.font[2] == 18, "text size scales the list")

-- Turning the list off gives Blizzard's tracker back.
db.list = false
list.Update()
check(not frame.shown and ObjectiveTrackerFrame.shown and ObjectiveTrackerFrame.alpha == 1, "list off: Blizzard's back")
db.list = true
list.Update()
combat = true
ObjectiveTrackerFrame.protected = true
rawset(M, "enabled", true)
list.Stop()
check(ObjectiveTrackerFrame.alpha == 1 and list.BlizzardHidden(), "in combat: shown by alpha, unhidden after combat")
combat = false
rawset(M, "enabled", false)
list.ApplyBlizzard()
check(ObjectiveTrackerFrame.shown and not list.BlizzardHidden(), "after combat: Blizzard's tracker shown")

-- Item buttons beside the quests: Murlocs (quest 4) has a quest item.
Frame.GetLeft = function(self) return self.left end
Frame.GetBottom = function(self) return self.bottom end
Frame.SetAttribute = function(self, k, v) self.attrs = self.attrs or {}; self.attrs[k] = v end
Frame.RegisterForClicks = function() end
Frame.CreateFontString = function(self, _, _, template) local fs = newObject("FontString", nil, self); fs.fontObject = template; return fs end
GetQuestLogSpecialItemInfo = function(i) if log[i] and log[i].questID == 4 then return "|Hitem:5000|h[Net]|h", nil, nil, false end end
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(link) return tonumber(tostring(link):match("item:(%d+)")) end
C_Item.GetItemIconByID = function() return 1 end
C_Item.GetItemCount = function() return 1 end
C_Item.GetItemSpell = function() return nil end
C_Container = C_Container or {}
C_Container.GetItemCooldown = function() return 0, 0, 1 end
ns.Bags.Each = function() end
rawset(M, "enabled", true)
db.list, db.itemButtons = true, true
list.Update()
frame = list.Frame()
frame.shown, frame.left, frame.right = true, 1550, 1800
local view = list.View()
view.shown, view.top, view.bottom = true, 700, 300
local function placeRows(top)
  local rows, used = list.Rows()
  local y = top
  for i = 1, used do
    rows[i].top, rows[i].h = y, 14
    y = y - 30
  end
end
placeRows(690)
M.internal.SyncItemButtons()
local item = rawget(_G, "MyForeverSuiteQuestListItem1")
check(item and item.shown and item.attrs and item.attrs.item == "item:5000" and item.attrs.type == "item", "item button for the quest with an item")
check(item and item.questID == 4, "the button belongs to Murlocs")
check(item and item.points[1][1] == "TOPRIGHT" and item.points[1][4] < 1550, "list on the right: button on its left side")
check(rawget(_G, "MyForeverSuiteQuestListItem2") == nil, "no button for quests without an item")
placeRows(100)
M.internal.SyncItemButtons()
check(not item.shown, "quest scrolled out of view: button hidden")
placeRows(690)
combat = true
M.internal.SyncItemButtons()
check(not item.shown, "in combat: buttons not moved or shown")
combat = false
M.internal.SyncItemButtons()
check(item.shown, "after combat: lined up again")
db.itemButtons = false
M.internal.SyncItemButtons()
check(not item.shown, "option off: buttons hidden")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
