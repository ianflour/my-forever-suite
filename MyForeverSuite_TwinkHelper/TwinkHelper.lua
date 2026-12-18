local _, ns = ...
local _G, ipairs, pairs, type, format, concat, tonumber, floor = _G, ipairs, pairs, type, string.format,
table.concat, tonumber, math.floor
local L = ns.L
-- For twinks: Forever has no way to stop experience, so this warns before you level past your
-- battleground bracket's cap (19, 29, 39, 49 or 59): on a quest whose reward would do it, and as
-- your experience bar fills at the cap. And the gear: each class's builds for your bracket, from
-- ForeverTwink (MIT, Data.lua), with what you already have marked, and the PvP talent specs for the bracket;
-- /twink opens them.
local module = ns.NewModule("TwinkHelper", L.TWINKHELPER_DESC, {
enabled = false,
cap = "auto",
quests = true,
fill = 75,
tooltip = true,
window = {},
build = {},
})
-- The cap and the build you picked are this character's own.
module.perCharacter = { cap = true, build = true }
module.title = L.TWINKHELPER_TITLE
module.category = "character"
module.added = "1.12.0"
module.options = {
{ key = "cap", name = L.TWINKHELPER_CAP, description = L.TWINKHELPER_CAP_DESC, choices = {
{ "auto", L.TWINKHELPER_CAP_AUTO }, { "19", "19" }, { "29", "29" }, { "39", "39" }, { "49", "49" }, { "59", "59" },
{ "off", L.TWINKHELPER_CAP_OFF },
} },
{ key = "quests", name = L.TWINKHELPER_QUESTS, description = L.TWINKHELPER_QUESTS_DESC },
{ key = "fill", name = L.TWINKHELPER_FILL, description = L.TWINKHELPER_FILL_DESC, min = 0, max = 95, step = 5,
format = "%d%%" },
{ key = "tooltip", name = L.TWINKHELPER_TOOLTIP, description = L.TWINKHELPER_TOOLTIP_DESC },
}
module.internal = {}
local internal = module.internal

-- Your cap: the one picked, or the bracket you're in (the next cap at or above your level).
function internal.Cap(level)
local db = module.db
if db.cap == "off" then
return nil
end
local picked = tonumber(db.cap)
if picked then
return picked
end
level = level or _G.UnitLevel("player")
if not ns.IsNumber(level) then
return nil
end
for _, b in ipairs(internal.brackets) do
if level <= b.cap then
return b.cap
end
end
return nil
end
-- Would gaining `gain` experience take you past the cap?
function internal.WouldPass(gain, level, xp, max, cap)
if not (cap and ns.IsNumber(gain) and gain > 0) then
return false
end
return level >= cap and xp + gain >= max
end
local function warn(text)
module:Print("|cffff4040" .. text .. "|r")
local notice = _G.RaidNotice_AddMessage
if notice and _G.RaidWarningFrame then
notice(_G.RaidWarningFrame, text, _G.ChatTypeInfo and _G.ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.2, b = 0.2 })
end
if _G.PlaySound and _G.SOUNDKIT then
_G.PlaySound(_G.SOUNDKIT.RAID_WARNING or 8959, "Master")
end
end
local function state()
return _G.UnitLevel("player"), _G.UnitXP("player") or 0, _G.UnitXPMax("player") or 1
end
local function onQuestComplete()
if not module.db.quests then
return
end
local gain = _G.GetRewardXP and _G.GetRewardXP()
local level, xp, max = state()
local cap = internal.Cap(level)
if internal.WouldPass(gain, level, xp, max, cap) then
warn(format(L.TWINKHELPER_QUEST_WARN, gain, cap + 1))
end
end
local warnedAt
local function onXP()
local db = module.db
if db.fill <= 0 then
return
end
local level, xp, max = state()
local cap = internal.Cap(level)
if not (cap and level == cap and max > 0) then
warnedAt = nil
return
end
local share = floor(xp / max * 100)
if share >= db.fill and (not warnedAt or share >= warnedAt + 5) then
warnedAt = share
warn(format(L.TWINKHELPER_FILL_WARN, share, cap))
end
end

-- Gear.
function internal.Builds(cap, class)
local byCap = internal.gear[cap]
return byCap and byCap[class] or {}
end
local function side()
return _G.UnitFactionGroup("player") == "Horde" and "H" or "A"
end
-- A build's rows: { slot, item, enchant }, for your side.
function internal.Rows(build, horde)
local rows = {}
for _, row in ipairs(build) do
local a, h = row[2], row[3]
local ref = horde and h ~= "" and h ~= "=" and h or (a ~= "" and a or h)
local item, enchant = ref:match("^(%d+):?(%d*)")
item = tonumber(item)
if item then
rows[#rows + 1] = { slot = row[1], item = item, enchant = tonumber(enchant) }
end
end
return rows
end
local function itemName(id)
local name = _G.C_Item.GetItemNameByID(id)
if ns.IsText(name, true) then
return name
end
local data = internal.items[id]
return data and data[1] or ("#" .. id)
end
local function slotName(slot)
return _G[slot .. "SLOT"] or _G["INVTYPE_" .. slot] or slot:sub(1, 1) .. slot:sub(2):lower()
end
local function owned(id)
return (_G.C_Item.GetItemCount(id, true) or 0) > 0
end
function internal.Lines(cap, class, index)
local builds = internal.Builds(cap, class)
local build = builds[index]
if not build then
local lines = { L.TWINKHELPER_NO_BUILDS }
internal.SpecLines(lines, cap, class)
return lines
end
local lines = {
format("|cffffd200%s|r  (%d/%d)", build.name, index, #builds),
"|cffbbbbbb" .. build.summary .. "|r",
" ",
}
for _, row in ipairs(internal.Rows(build, side() == "H")) do
local data = internal.items[row.item]
local have = owned(row.item)
local name = (have and "|cff40ff40" or "|cffffffff") .. itemName(row.item) .. "|r"
local enchant = row.enchant and internal.enchants[row.enchant]
lines[#lines + 1] = format("%s: %s%s", slotName(row.slot), name, enchant and ("  |cff66ccff+" .. enchant .. "|r") or "")
if data and data[3] ~= "" then
lines[#lines + 1] = "   |cff999999" .. data[3] .. (data[2] > 0 and format(L.TWINKHELPER_LEVEL, data[2]) or "") .. "|r"
end
end
internal.SpecLines(lines, cap, class)
return lines
end
-- Under the gear: the PvP talent specs for the class and bracket, then a note on the class.
function internal.SpecLines(lines, cap, class)
local specs = internal.specs and internal.specs[cap] and internal.specs[cap][class] or {}
for i, spec in ipairs(specs) do
if i == 1 then
lines[#lines + 1] = " "
lines[#lines + 1] = "|cffffd200" .. L.TWINKHELPER_SPECS .. "|r"
end
lines[#lines + 1] = format("|cffffffff%s|r: %s (%s)  |cff999999%s|r", spec.spec, spec.name, spec.points, spec.source)
lines[#lines + 1] = "   |cff66ccff" .. spec.talents .. "|r"
lines[#lines + 1] = "   |cffbbbbbb" .. spec.summary .. "|r"
end
local note = internal.notes and internal.notes[cap] and internal.notes[cap][class]
if note then
lines[#lines + 1] = " "
lines[#lines + 1] = "|cffffd200" .. L.TWINKHELPER_NOTE .. "|r"
lines[#lines + 1] = "|cffbbbbbb" .. note .. "|r"
end
end
local window
local function current()
local _, class = _G.UnitClass("player")
local cap = internal.Cap() or 19
local key = cap .. class
local index = module.db.build[key] or 1
local count = #internal.Builds(cap, class)
if index > count then
index = 1
end
return cap, class, index, count, key
end
local function redraw()
if not (window and window:IsShown()) then
return
end
local cap, class, index = current()
window.text:SetText(concat(internal.Lines(cap, class, index), "\n"))
window.child:SetHeight(window.text:GetStringHeight() + 10)
window.bracket:SetText(format(L.TWINKHELPER_BRACKET, cap))
end
local function step(delta)
local _, _, index, count, key = current()
if count > 0 then
module.db.build[key] = (index - 1 + delta) % count + 1
end
redraw()
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteTwinkHelper", L.TWINKHELPER_TITLE, {
width = 440, height = 480, resize = { 320, 240, 900, 900 },
layout = function() return module.db.window end,
})
window.bracket = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
window.bracket:SetPoint("TOPLEFT", 70, -38)
local prev = ns.Frames.Button(window, "<", 30, function() step(-1) end)
prev:SetPoint("TOPRIGHT", -50, -32)
local nextButton = ns.Frames.Button(window, ">", 30, function() step(1) end)
nextButton:SetPoint("LEFT", prev, "RIGHT", 2, 0)
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 14, -64)
scroll:SetPoint("BOTTOMRIGHT", -32, 12)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(380, 400)
scroll:SetScrollChild(window.child)
window.text = window.child:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
window.text:SetPoint("TOPLEFT", 4, -4)
window.text:SetJustifyH("LEFT")
window.text:SetSpacing(3)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
window.text:SetWidth(width - 8)
end
end)
window:SetScript("OnShow", redraw)
window:Hide()
end
function module.Toggle()
if not window then
makeWindow()
end
window:SetShown(not window:IsShown())
end
-- Tooltip: the builds of yours that use the item.
local function onTooltip(tooltip, data)
if not (module.enabled and module.db.tooltip) then
return
end
local item = ns.ItemTooltip.ItemID(data)
if not (item and internal.items[item]) then
return
end
local cap, class = current()
local horde = side() == "H"
local names = {}
for _, build in ipairs(internal.Builds(cap, class)) do
for _, row in ipairs(internal.Rows(build, horde)) do
if row.item == item then
names[#names + 1] = build.name
break
end
end
end
if #names > 0 then
ns.ItemTooltip.AddInfo(tooltip, format(L.TWINKHELPER_TOOLTIP_LINE, cap), concat(names, ", "), "right", "green")
end
end
module.actions = {
{ name = L.TWINKHELPER_OPEN, button = L.TWINKHELPER_OPEN_BUTTON, description = L.TWINKHELPER_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.TWINKHELPER_MACRO_WHAT, "Twink - MFS", "INV_Sword_04", "/twink"),
}
function module:OnEnable()
self:On("QUEST_COMPLETE", onQuestComplete)
self:On("PLAYER_XP_UPDATE", onXP)
self:On("PLAYER_LEVEL_UP", function()
warnedAt = nil
redraw()
end)
self:On("BAG_UPDATE_DELAYED", redraw)
ns.ItemTooltip.OnInfo(onTooltip, self)
ns.Slash.Add("MFSTWINK", "/twink", function() module.Toggle() end, L.TWINKHELPER_SLASH_HELP)
end
function module:OnDisable()
ns.Slash.Remove("MFSTWINK", "/twink")
if window then
window:Hide()
end
end
function module:OnOptionChanged()
redraw()
end
