local _, ns = ...
local _G, ipairs, pairs, type, format, floor = _G, ipairs, pairs, type, string.format, math.floor
local CreateFrame, UIParent, InCombatLockdown = CreateFrame, UIParent, InCombatLockdown
local L = ns.L
-- Warsong Gulch: who carries each flag, from the battleground's own messages, with the carrier's
-- health whenever the game shows that player to you (target, focus, mouseover, a nameplate or a
-- raid member). Click a carrier to target them. The game doesn't let an addon change what a
-- button targets during combat: the name changes at once, but a click keeps targeting the
-- previous carrier until combat ends.
local module = ns.NewModule("FlagCarriers", L.FLAGCARRIERS_DESC, {
enabled = false,
x = 0,
y = 220,
scale = 100,
})
module.title = L.FLAGCARRIERS_TITLE
module.category = "units"
module.added = "1.29.0"
module.loadWhen = "battleground"
module.internal = {}
local internal = module.internal

-- The flag's side -> its carrier's name (who carries the Alliance flag is a Horde player).
local carriers = {}
internal.carriers = carriers
local function flagSide(word)
word = (word or ""):lower()
if word == "alliance" then
return "Alliance"
elseif word == "horde" then
return "Horde"
end
end
-- One battleground message: what it changed ("pickup", "clear" or "reset"), or nil.
function internal.Message(text)
if not ns.IsText(text, true) then
return nil
end
local side, name = text:match("^[Tt]he (%a+) [Ff]lag was picked up by (.-)!$")
if side and flagSide(side) then
carriers[flagSide(side)] = name
return "pickup", flagSide(side), name
end
side = text:match("^[Tt]he (%a+) [Ff]lag was dropped by") or text:match("^[Tt]he (%a+) [Ff]lag was returned")
if side and flagSide(side) then
carriers[flagSide(side)] = nil
return "clear", flagSide(side)
end
side = text:match("captured the (%a+) [Ff]lag")
if side and flagSide(side) then
carriers.Alliance, carriers.Horde = nil, nil
return "reset"
end
if text:lower():find("flags are now placed at their bases") then
carriers.Alliance, carriers.Horde = nil, nil
return "reset"
end
end
local function plain(name)
if not ns.IsText(name, true) then
return nil
end
return (name:gsub("%-.*$", ""))
end
-- A unit token the game shows this player as right now, if any.
local UNITS = { "target", "focus", "mouseover" }
function internal.UnitFor(name)
name = plain(name)
if not name then
return nil
end
local function same(unit)
if not _G.UnitExists(unit) then
return false
end
local ok, n = pcall(_G.UnitName, unit)
return ok and ns.IsText(n) and plain(n) == name
end
for _, unit in ipairs(UNITS) do
if same(unit) then
return unit
end
end
for i = 1, 40 do
local unit = "nameplate" .. i
if same(unit) then
return unit
end
end
local members = _G.GetNumGroupMembers and _G.GetNumGroupMembers()
for i = 1, ns.IsNumber(members) and members or 0 do
local unit = "raid" .. i
if same(unit) then
return unit
end
end
end
-- A carrier's class from the scoreboard, for the name's color. Remembered by name (the frame
-- redraws four times a second); a name not on the board yet is looked for again after a while.
local classes, missedAt = {}, {}
local RETRY = 5
local function scanClass(name)
local C = _G.C_PvP
local count = _G.GetNumBattlefieldScores and _G.GetNumBattlefieldScores() or 0
if not (name and ns.IsNumber(count)) then
return nil
end
for i = 1, count do
local ok, info = pcall(C and C.GetScoreInfo or function() end, i)
if ok and type(info) == "table" and plain(info.name) == name then
return info.classToken
end
local okOld, n, _, _, _, _, _, _, _, _, classToken = pcall(_G.GetBattlefieldScore, i)
if okOld and plain(n) == name then
return classToken
end
end
end
local function classOf(name)
name = plain(name)
if not name then
return nil
end
if classes[name] then
return classes[name]
end
local now = _G.GetTime()
if missedAt[name] and now - missedAt[name] < RETRY then
return nil
end
local class = scanClass(name)
if ns.IsText(class, true) then
classes[name], missedAt[name] = class, nil
return class
end
missedAt[name] = now
return nil
end
internal.classOf = classOf
function internal.ForgetClasses()
classes, missedAt = {}, {}
end

-- The two buttons: one per flag.
local frame, buttons = nil, {}
local ORDER = { "Alliance", "Horde" }
local FLAG_ICON = { Alliance = "Interface\\WorldStateFrame\\AllianceFlag", Horde = "Interface\\WorldStateFrame\\HordeFlag" }
-- The macro a button runs: target the carrier. Set out of combat only (the game's rule).
local wanted = {}
local function applyTargets()
if InCombatLockdown() then
return
end
for _, side in ipairs(ORDER) do
local button = buttons[side]
-- The full Name-Realm: players from other realms share first names.
local name = ns.IsText(carriers[side], true) and carriers[side] or nil
if button and wanted[side] ~= (name or "") then
wanted[side] = name or ""
button:SetAttribute("macrotext", name and ("/targetexact " .. name) or "")
end
end
end
internal.applyTargets = applyTargets
local function draw()
if not frame then
return
end
local any = false
for _, side in ipairs(ORDER) do
local button = buttons[side]
local name = carriers[side]
if name then
any = true
local unit = internal.UnitFor(name)
local health = ""
if unit then
local hp, maxHp = _G.UnitHealth(unit), _G.UnitHealthMax(unit)
if ns.IsNumber(hp) and ns.IsNumber(maxHp) and maxHp > 0 then
health = format("  %d%%", floor(hp / maxHp * 100 + 0.5))
end
end
local class = classOf(name)
local color = class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[class]
local hex = color and format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255) or "|cffffffff"
button.text:SetText(hex .. plain(name) .. "|r" .. health)
button:SetAlpha(1)
else
button.text:SetText("")
button:SetAlpha(0)
end
end
frame.box:SetShown(any)
applyTargets()
end
internal.draw = draw
local function layout()
if not frame or InCombatLockdown() then
return
end
frame:SetScale(module.db.scale / 100)
ns.EditMode.Place(frame, module.db.x, module.db.y)
end
local function build()
frame = CreateFrame("Frame", "MyForeverSuiteFlagCarriers", UIParent)
frame:SetSize(180, 48)
frame:SetFrameStrata("MEDIUM")
frame.box = ns.Frames.StyledBox(frame)
frame.box:SetAllPoints()
ns.Frames.StyleBox(frame.box, true, 70)
for i, side in ipairs(ORDER) do
local button = CreateFrame("Button", "MyForeverSuiteFlagCarrier" .. side, frame, "SecureActionButtonTemplate")
button:SetSize(172, 20)
button:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
button:SetFrameLevel(frame.box:GetFrameLevel() + 1)
button:RegisterForClicks("AnyUp", "AnyDown")
button:SetAttribute("type", "macro")
button:SetAttribute("macrotext", "")
button.icon = button:CreateTexture(nil, "ARTWORK")
button.icon:SetSize(18, 18)
button.icon:SetPoint("LEFT")
button.icon:SetTexture(FLAG_ICON[side])
button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
button.text:SetPoint("LEFT", button.icon, "RIGHT", 4, 0)
button.text:SetPoint("RIGHT")
button.text:SetJustifyH("LEFT")
button.text:SetWordWrap(false)
button.hl = button:CreateTexture(nil, "HIGHLIGHT")
button.hl:SetAllPoints()
button.hl:SetColorTexture(1, 1, 1, 0.1)
button:SetAlpha(0)
buttons[side] = button
end
frame:SetScript("OnUpdate", ns.Frames.Throttled(0.25, draw))
end

local function onChat(_, text)
internal.Message(text)
draw()
end
local function onWorld()
local inside, kind = _G.IsInInstance()
if not (ns.IsTrue(inside) and kind == "pvp") then
carriers.Alliance, carriers.Horde = nil, nil
internal.ForgetClasses()
draw()
end
end
function module:OnEnable()
for _, event in ipairs({ "CHAT_MSG_BG_SYSTEM_ALLIANCE", "CHAT_MSG_BG_SYSTEM_HORDE", "CHAT_MSG_BG_SYSTEM_NEUTRAL" }) do
self:On(event, onChat)
end
self:On("PLAYER_ENTERING_WORLD", onWorld)
self:On("PLAYER_REGEN_ENABLED", applyTargets)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not frame then
build()
end
layout()
frame:Show()
ns.EditMode.RegisterModule(module, frame, L.FLAGCARRIERS_TITLE, layout)
draw()
end)
end
function module:OnDisable()
ns.AfterCombat(function()
if frame and not module.enabled then
frame:Hide()
ns.EditMode.Unregister(frame)
end
end)
end
