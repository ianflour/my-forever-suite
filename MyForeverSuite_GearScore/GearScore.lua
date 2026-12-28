local _, ns = ...
local _G, ipairs, pairs, type, format, floor, max, time = _G, ipairs, pairs, type, string.format, math.floor, math.max, time
local CreateFrame, UnitGUID, UnitName, UnitClass, UnitLevel, UnitExists, UnitIsPlayer =
CreateFrame, UnitGUID, UnitName, UnitClass, UnitLevel, UnitExists, UnitIsPlayer
local GetInventoryItemLink, GetInventoryItemTexture, InCombatLockdown = GetInventoryItemLink, GetInventoryItemTexture, InCombatLockdown
local L = ns.L
-- Gear Score and average item level of other players. The game only lets an addon inspect a
-- player who is close by, one at a time, so players are inspected as you point at them and as
-- your group's members come near, and every score is remembered by name. Remembered scores show
-- in player tooltips, in the group window (/gs) and next to Group Finder listings.
local module = ns.NewModule("GearScore", L.GEARSCORE_DESC, {
enabled = false,
tooltip = true,
groupFinder = true,
inspectGroup = true,
-- Name -> { gs, ilvl, quality, class, level, at }
players = {},
window = {},
})
module.title = L.GEARSCORE_TITLE
module.category = "units"
module.added = "1.20.0"
module.options = {
{ key = "tooltip", name = L.GEARSCORE_TOOLTIP, description = L.GEARSCORE_TOOLTIP_DESC },
{ key = "groupFinder", name = L.GEARSCORE_GROUPFINDER, description = L.GEARSCORE_GROUPFINDER_DESC },
{ key = "inspectGroup", name = L.GEARSCORE_INSPECT_GROUP, description = L.GEARSCORE_INSPECT_GROUP_DESC },
}
module.internal = {}
local internal = module.internal

-- The score: GearScoreLite's formula, which most Gear Score addons use.
local SLOT_MOD = {
INVTYPE_RELIC = 0.3164, INVTYPE_TRINKET = 0.5625, INVTYPE_2HWEAPON = 2.0, INVTYPE_WEAPONMAINHAND = 1.0,
INVTYPE_WEAPONOFFHAND = 1.0, INVTYPE_RANGED = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164,
INVTYPE_SHIELD = 1.0, INVTYPE_WEAPON = 1.0, INVTYPE_HOLDABLE = 1.0, INVTYPE_HEAD = 1.0, INVTYPE_NECK = 0.5625,
INVTYPE_SHOULDER = 0.75, INVTYPE_CHEST = 1.0, INVTYPE_ROBE = 1.0, INVTYPE_WAIST = 0.75, INVTYPE_LEGS = 1.0,
INVTYPE_FEET = 0.75, INVTYPE_WRIST = 0.5625, INVTYPE_HAND = 0.75, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625,
}
local HIGH = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73.0, 1.0 } }
local LOW = { [4] = { 26.0, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8.0, 2.0 }, [1] = { 0.0, 2.25 } }
local SCALE = 1.8618
-- Every slot but shirt and tabard.
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
internal.SLOTS = SLOTS

local function itemInfo(link)
local C = _G.C_Item
local get = (C and C.GetItemInfo) or _G.GetItemInfo
if not get then
return nil
end
local name, _, quality, level, _, _, _, _, equipLoc = get(link)
if not name then
return nil
end
local detailed = (C and C.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo
if detailed then
local actual = detailed(link)
if ns.IsNumber(actual) and actual > 0 then
level = actual
end
end
return quality, level, equipLoc
end
internal.itemInfo = itemInfo
-- One item's score from its quality, item level and kind.
function internal.ItemScore(quality, level, equipLoc)
local mod = SLOT_MOD[equipLoc]
if not (mod and ns.IsNumber(quality) and ns.IsNumber(level)) then
return 0
end
local qualityScale = 1
if quality == 5 then
quality, qualityScale = 4, 1.3
elseif quality <= 1 then
quality, qualityScale = 2, 0.005
elseif quality == 7 then
quality = 3
end
local row = (level > 120 and HIGH or LOW)[quality]
if not row then
return 0
end
return max(0, floor((level - row[1]) / row[2] * mod * SCALE * qualityScale))
end
-- The score of a set of items: { [slot] = link }. Returns gs, average item level, average
-- quality, or nil while an item isn't known to the game yet.
function internal.Score(links, class)
local gs, levels, qualities, counted = 0, 0, 0, 0
local twoHand = false
for _, slot in ipairs(SLOTS) do
local link = links[slot]
if link then
local quality, level, equipLoc = itemInfo(link)
if not quality then
return nil
end
local score = internal.ItemScore(quality, level, equipLoc)
if class == "HUNTER" then
if slot == 18 then
score = floor(score * 5.3224)
elseif slot == 16 or slot == 17 then
score = floor(score * 0.3164)
end
end
gs = gs + score
if ns.IsNumber(level) then
levels = levels + level
qualities = qualities + (quality or 0)
counted = counted + 1
if slot == 16 and equipLoc == "INVTYPE_2HWEAPON" then
twoHand = true
end
end
end
end
-- A two-hander with nothing in the off hand counts for both hands, as the game's own average does.
if twoHand and not links[17] then
local _, level = itemInfo(links[16])
levels = levels + level
end
local ilvl = levels / #SLOTS
return gs, floor(ilvl * 10 + 0.5) / 10, counted > 0 and qualities / counted or 0
end

-- Names: "Name" on your realm, "Name-Realm" from another.
local function nameOf(unit)
local name, realm = UnitName(unit)
if not ns.IsText(name, true) then
return nil
end
if ns.IsText(realm, true) then
return name .. "-" .. realm
end
return name
end
internal.nameOf = nameOf
function module.Lookup(name)
if not ns.IsText(name, true) then
return nil
end
local players = module.db.players
local own = _G.GetNormalizedRealmName and _G.GetNormalizedRealmName()
local base, realm = name:match("^([^%-]+)%-(.+)$")
if base and realm == own then
name = base
end
return players[name]
end

-- Inspecting.
local queue, queued = {}, {}
local pending
local FRESH = 10 * 60
local TIMEOUT = 4
local function store(unit, gs, ilvl, quality)
local name = nameOf(unit)
if not name then
return
end
local _, class = UnitClass(unit)
local level = UnitLevel(unit)
module.db.players[name] = {
gs = gs, ilvl = ilvl, quality = quality,
class = ns.IsText(class) and class or nil,
level = ns.IsNumber(level) and level or nil,
at = time(),
}
end
-- Reads a unit's worn items; nil while one isn't loaded yet.
function internal.Read(unit)
local links = {}
for _, slot in ipairs(SLOTS) do
local link = GetInventoryItemLink(unit, slot)
if ns.IsText(link, true) then
links[slot] = link
elseif GetInventoryItemTexture(unit, slot) then
return nil
end
end
local _, class = UnitClass(unit)
local gs, ilvl, quality = internal.Score(links, ns.IsText(class) and class or nil)
if not gs then
return nil
end
return gs, ilvl, quality
end
local function fresh(name)
local entry = name and module.db.players[name]
return entry and (time() - (entry.at or 0)) < FRESH
end
-- A unit's GUID, or nil when the game keeps it secret (compare only readable ones).
local function guidOf(unit)
local guid = unit and UnitGUID(unit)
return ns.IsText(guid, true) and guid or nil
end
-- The unit token for a player we want, or nil while they're out of reach.
local function unitFor(guid)
if not guid then
return nil
end
for _, unit in ipairs({ "mouseover", "target", "focus" }) do
if guidOf(unit) == guid then
return unit
end
end
local raid = _G.IsInRaid and _G.IsInRaid()
local count = _G.GetNumGroupMembers and _G.GetNumGroupMembers() or 0
for i = 1, count do
local unit = raid and ("raid" .. i) or ("party" .. i)
if guidOf(unit) == guid then
return unit
end
end
end
local function canInspect(unit)
return unit and ns.IsTrue(UnitIsPlayer(unit)) and not ns.IsTrue(_G.UnitIsUnit(unit, "player"))
and ns.IsTrue(_G.UnitIsConnected(unit)) and ns.IsTrue(_G.CanInspect(unit))
and ns.IsTrue(_G.CheckInteractDistance(unit, 1))
end
-- The game's own inspect window owns the inspect while it's open.
local function inspectWindowOpen()
local frame = _G.InspectFrame
return frame and frame:IsShown()
end
function internal.Queue(guid, first)
if not ns.IsText(guid, true) or queued[guid] then
return
end
queued[guid] = true
if first then
table.insert(queue, 1, guid)
else
queue[#queue + 1] = guid
end
end
local redraw
local refreshTooltip
local function finish()
if pending and not inspectWindowOpen() and _G.ClearInspectPlayer then
_G.ClearInspectPlayer()
end
pending = nil
end
local function readPending(tries)
if not pending then
return
end
local unit = pending.unit
if guidOf(unit) ~= pending.guid then
unit = unitFor(pending.guid)
end
if not unit then
finish()
return
end
local gs, ilvl, quality = internal.Read(unit)
if not gs then
if tries < 6 then
C_Timer.After(0.4, function()
readPending(tries + 1)
end)
return
end
finish()
return
end
store(unit, gs, ilvl, quality)
finish()
if redraw then
redraw()
end
refreshTooltip()
end
-- One inspect at a time, at most every 1.5 seconds, never in combat.
function internal.Pump()
if pending then
if time() - pending.at > TIMEOUT then
finish()
end
return
end
if InCombatLockdown() or inspectWindowOpen() or not _G.NotifyInspect then
return
end
-- Players who are no longer around (not in the group, not pointed at) leave the queue.
local i = 1
while queue[i] do
local guid = queue[i]
local unit = unitFor(guid)
if not unit then
table.remove(queue, i)
queued[guid] = nil
elseif canInspect(unit) then
table.remove(queue, i)
queued[guid] = nil
pending = { guid = guid, unit = unit, at = time() }
_G.NotifyInspect(unit)
return
else
i = i + 1
end
end
end
function internal.OnInspectReady(guid)
if pending and guid == pending.guid then
readPending(0)
end
end
-- Your own gear needs no inspect.
local function storeSelf()
local gs, ilvl, quality = internal.Read("player")
if gs then
store("player", gs, ilvl, quality)
end
end
local function groupUnits()
local units = { "player" }
local raid = _G.IsInRaid and _G.IsInRaid()
local count = _G.GetNumGroupMembers and _G.GetNumGroupMembers() or 0
for i = 1, count do
local unit = raid and ("raid" .. i) or ("party" .. i)
if UnitExists(unit) and not ns.IsTrue(_G.UnitIsUnit(unit, "player")) then
units[#units + 1] = unit
end
end
return units
end
internal.groupUnits = groupUnits
local function queueGroup(all)
for _, unit in ipairs(groupUnits()) do
if unit ~= "player" and (all or not fresh(nameOf(unit))) then
internal.Queue(guidOf(unit))
end
end
end

-- Text.
local function colored(entry)
local color = ns.Colors.Quality(floor((entry.quality or 1) + 0.5))
return ns.Colors.Code(color.r, color.g, color.b)
end
function internal.Line(entry)
return format(L.GEARSCORE_LINE, colored(entry) .. entry.gs .. "|r", format("%.1f", entry.ilvl or 0))
end
local function ago(at)
local seconds = time() - (at or 0)
if seconds < 120 then
return L.GEARSCORE_NOW
elseif seconds < 7200 then
return format(L.GEARSCORE_MINUTES, floor(seconds / 60))
elseif seconds < 172800 then
return format(L.GEARSCORE_HOURS, floor(seconds / 3600))
end
return format(L.GEARSCORE_DAYS, floor(seconds / 86400))
end
internal.ago = ago

-- Tooltips.
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local shownFor
local function tooltipUnit(tooltip)
if not (tooltip and tooltip.GetUnit) then
return nil
end
local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
if ok and ns.IsText(unit) and ns.IsTrue(UnitExists(unit)) and ns.IsTrue(UnitIsPlayer(unit)) then
return unit
end
end
local function onUnit(tooltip)
if tooltip ~= _G.GameTooltip or not (module.enabled and module.db.tooltip) then
return
end
local unit = tooltipUnit(tooltip)
if not unit then
return
end
local guid = guidOf(unit)
shownFor = guid
if ns.IsTrue(_G.UnitIsUnit(unit, "player")) then
storeSelf()
end
local name = nameOf(unit)
local entry = name and module.db.players[name]
if entry then
local line = internal.Line(entry)
if not fresh(name) then
line = line .. " |cff999999(" .. ago(entry.at) .. ")|r"
end
tooltip:AddLine(line, 1, 0.82, 0)
end
if not fresh(name) and not ns.IsTrue(_G.UnitIsUnit(unit, "player")) then
internal.Queue(guid, true)
internal.Pump()
end
end
refreshTooltip = function()
local tooltip = _G.GameTooltip
if not (tooltip and tooltip:IsShown() and shownFor) then
return
end
local unit = tooltipUnit(tooltip)
if unit and guidOf(unit) == shownFor and tooltip.RefreshData then
pcall(tooltip.RefreshData, tooltip)
end
end
local hookedTooltip = false
local function hookTooltip()
if hookedTooltip or not (UNIT and _G.TooltipDataProcessor and _G.TooltipDataProcessor.AddTooltipPostCall) then
return
end
hookedTooltip = true
_G.TooltipDataProcessor.AddTooltipPostCall(UNIT, onUnit)
end

-- Group Finder: the remembered score of the player or leader of each listing.
local GROUPFINDER = "Blizzard_GroupFinder_VanillaStyle"
local labels = setmetatable({}, { __mode = "k" })
function internal.ListingName(resultID)
local C = _G.C_LFGList
if not (C and C.GetSearchResultInfo and resultID) then
return nil
end
local ok, info = pcall(C.GetSearchResultInfo, resultID)
if not (ok and type(info) == "table") then
return nil
end
local members = info.numMembers
if ns.IsNumber(members) and members <= 1 and C.GetSearchResultPlayerInfo then
local okP, player = pcall(C.GetSearchResultPlayerInfo, resultID, 1)
if okP and type(player) == "table" and ns.IsText(player.name, true) then
return player.name
end
end
if ns.IsText(info.leaderName, true) then
return info.leaderName
end
end
local function updateListing(entry)
if type(entry) ~= "table" then
return
end
local label = labels[entry]
local entryData = module.enabled and module.db.groupFinder
and module.Lookup(internal.ListingName(entry.resultID))
if not entryData then
if label then
label:Hide()
end
return
end
if not label then
label = entry:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
label:SetJustifyH("RIGHT")
label:SetPoint("BOTTOMRIGHT", entry, "BOTTOMRIGHT", -12, 8)
labels[entry] = label
end
label:SetText(format(L.GEARSCORE_LISTING, colored(entryData) .. entryData.gs .. "|r"))
label:Show()
end
internal.updateListing = updateListing
local hookedFinder = false
local function hookFinder()
if not hookedFinder and _G.LFGBrowseSearchEntry_Update then
hookedFinder = true
-- A global function hook: the game's frames get no fields from us.
hooksecurefunc("LFGBrowseSearchEntry_Update", function(entry)
updateListing(entry)
end)
end
end

-- The group window.
local window, rows
local ROW = 18
local function members()
local list = {}
storeSelf()
for _, unit in ipairs(groupUnits()) do
local name = nameOf(unit)
if name then
local _, class = UnitClass(unit)
local entry = module.db.players[name]
local status
if not entry then
status = canInspect(unit) and L.GEARSCORE_WAITING or L.GEARSCORE_OUT_OF_RANGE
elseif not fresh(name) and unit ~= "player" then
status = ago(entry.at)
end
list[#list + 1] = { name = name, class = class, entry = entry, status = status }
end
end
table.sort(list, function(a, b)
local x, y = a.entry and a.entry.gs or -1, b.entry and b.entry.gs or -1
if x ~= y then
return x > y
end
return a.name < b.name
end)
return list
end
internal.members = members
local function row(i)
local r = rows[i]
if r then
return r
end
r = CreateFrame("Frame", nil, window.child)
r:SetHeight(ROW)
r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
r:SetPoint("RIGHT", window.child, "RIGHT")
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.name:SetPoint("LEFT", 4, 0)
r.name:SetWidth(150)
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
r.gs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.gs:SetPoint("LEFT", 160, 0)
r.gs:SetWidth(60)
r.gs:SetJustifyH("RIGHT")
r.ilvl = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.ilvl:SetPoint("LEFT", 225, 0)
r.ilvl:SetWidth(60)
r.ilvl:SetJustifyH("RIGHT")
r.status = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.status:SetPoint("LEFT", 300, 0)
r.status:SetPoint("RIGHT", -4, 0)
r.status:SetJustifyH("LEFT")
r.status:SetWordWrap(false)
rows[i] = r
return r
end
redraw = function()
if not (window and window:IsShown()) then
return
end
local list = members()
local total, known = 0, 0
for i, m in ipairs(list) do
local r = row(i)
local color = m.class and ns.Colors.ClassToken(m.class)
r.name:SetText(color and ns.Colors.Text(color, m.name) or m.name)
if m.entry then
r.gs:SetText(colored(m.entry) .. m.entry.gs .. "|r")
r.ilvl:SetText(format("%.1f", m.entry.ilvl or 0))
total, known = total + m.entry.gs, known + 1
else
r.gs:SetText("|cff999999-|r")
r.ilvl:SetText("|cff999999-|r")
end
r.status:SetText(m.status or "")
r:Show()
end
for i = #list + 1, #rows do
rows[i]:Hide()
end
window.child:SetHeight(max(1, #list * ROW))
window.summary:SetText(format(L.GEARSCORE_SUMMARY, known, #list, known > 0 and floor(total / known) or 0))
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteGearScore", L.GEARSCORE_TITLE, {
width = 460, height = 420, resize = { 400, 220, 800, 1000 },
layout = function() return module.db.window end,
})
rows = {}
local head = CreateFrame("Frame", nil, window)
head:SetPoint("TOPLEFT", 14, -62)
head:SetPoint("RIGHT", -34, 0)
head:SetHeight(ROW)
local function column(text, x, width, justify)
local fs = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fs:SetPoint("LEFT", x, 0)
fs:SetWidth(width)
fs:SetJustifyH(justify)
fs:SetText(text)
end
column(L.GEARSCORE_COL_NAME, 4, 150, "LEFT")
column(L.GEARSCORE_COL_GS, 160, 60, "RIGHT")
column(L.GEARSCORE_COL_ILVL, 225, 60, "RIGHT")
column(L.GEARSCORE_COL_SEEN, 300, 120, "LEFT")
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
scroll:SetPoint("BOTTOMRIGHT", -30, 34)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(400, 10)
scroll:SetScrollChild(window.child)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
end
end)
window.summary = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
window.summary:SetPoint("BOTTOMLEFT", 16, 12)
window.summary:SetJustifyH("LEFT")
window.summary:SetWordWrap(false)
local again = ns.Frames.Button(window, L.GEARSCORE_REFRESH, 120, function()
queueGroup(true)
internal.Pump()
redraw()
end)
again:SetPoint("BOTTOMRIGHT", -24, 6)
-- The summary stops short of the button instead of running under it.
window.summary:SetPoint("RIGHT", again, "LEFT", -8, 0)
window:SetScript("OnShow", function()
queueGroup(false)
internal.Pump()
redraw()
end)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end

local ticker
local function slash()
module.Toggle()
end
module.actions = {
{ name = L.GEARSCORE_OPEN, button = L.GEARSCORE_OPEN_BUTTON, description = L.GEARSCORE_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.GEARSCORE_MACRO_WHAT, "GearScore - MFS", "INV_Chest_Plate06", "/gs"),
{ name = L.GEARSCORE_FORGET, button = L.GEARSCORE_FORGET_BUTTON, description = L.GEARSCORE_FORGET_DESC,
confirm = L.GEARSCORE_FORGET_CONFIRM, fn = function()
_G.wipe(module.db.players)
redraw()
end },
}
-- Old entries go after 60 days so the list doesn't grow forever.
local KEEP = 60 * 86400
local function prune()
local now = time()
for name, entry in pairs(module.db.players) do
if type(entry) ~= "table" or now - (entry.at or 0) > KEEP then
module.db.players[name] = nil
end
end
end
internal.prune = prune
function module:OnEnable()
prune()
hookTooltip()
ns.AddOns.WhenLoaded(GROUPFINDER, hookFinder)
self:On("INSPECT_READY", function(_, guid)
internal.OnInspectReady(guid)
end)
self:On("GROUP_ROSTER_UPDATE", function()
if module.db.inspectGroup then
queueGroup(false)
end
redraw()
end)
self:On("PLAYER_EQUIPMENT_CHANGED", storeSelf)
self:On("PLAYER_ENTERING_WORLD", storeSelf)
if not ticker then
ticker = C_Timer.NewTicker(1.5, function()
if not module.enabled then
return
end
if module.db.inspectGroup and #queue == 0 and not InCombatLockdown() then
queueGroup(false)
end
internal.Pump()
end)
end
ns.Slash.Add("MFSGEARSCORE", "/gs", slash, L.GEARSCORE_SLASH_HELP)
end
function module:OnDisable()
ns.AddOns.Cancel(GROUPFINDER, hookFinder)
ns.Slash.Remove("MFSGEARSCORE", "/gs")
if ticker then
ticker:Cancel()
ticker = nil
end
_G.wipe(queue)
_G.wipe(queued)
pending = nil
for _, label in pairs(labels) do
label:Hide()
end
if window then
window:Hide()
end
end
