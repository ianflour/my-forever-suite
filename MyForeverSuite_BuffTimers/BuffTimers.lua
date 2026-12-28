local _, ns = ...
local ipairs, pairs, type, setmetatable, floor, pcall = ipairs, pairs, type, setmetatable, math.floor, pcall
local sort, huge, wipe = table.sort, math.huge, wipe
local GetCVarBool = C_CVar and C_CVar.GetCVarBool or GetCVarBool
local C_UnitAuras = C_UnitAuras
local L = ns.L
local readable = ns.IsReadable
local clock = ns.Text.Clock
local Frames = ns.Frames
local module = ns.NewModule("BuffTimers", L.BUFFTIMERS_DESC, {
enabled = false,
limit = "10m",
sort = "off",
hideTracking = false,
})
module.title = L.BUFFTIMERS_TITLE
module.category = "character"
module.presets = { developer = { options = { hideTracking = true } } }
module.added = "0.8.0"
module.notice = {
ns.CVars.OffNotice(module, "buffDurations", L.BUFFTIMERS_BLIZZARD_OFF, L.BUFFTIMERS_BLIZZARD_OFF_DESC),
{ text = L.BUFFTIMERS_NOTICE, description = L.BUFFTIMERS_NOTICE_DESC },
{
text = L.BUFFTIMERS_SORT_NOTICE, description = L.BUFFTIMERS_SORT_NOTICE_DESC,
shown = function() return module.db.sort ~= "off" end,
},
{
text = L.BUFFTIMERS_HIDE_NOTICE, description = L.BUFFTIMERS_HIDE_NOTICE_DESC,
shown = function() return module.db.hideTracking end,
},
}
module.options = {
{
key = "limit", name = L.BUFFTIMERS_LIMIT, description = L.BUFFTIMERS_LIMIT_DESC,
changed = "0.8.2",
choices = {
{ "1m", L.BUFFTIMERS_LIMIT_1M },
{ "10m", L.BUFFTIMERS_LIMIT_10M },
{ "hour", L.BUFFTIMERS_LIMIT_1H },
{ "all", L.BUFFTIMERS_LIMIT_ALL },
},
},
{
key = "sort", name = L.BUFFTIMERS_SORT, description = L.BUFFTIMERS_SORT_DESC,
added = "1.2.0",
choices = {
{ "off", L.BUFFTIMERS_SORT_OFF },
{ "left", L.BUFFTIMERS_SORT_LEFT },
{ "right", L.BUFFTIMERS_SORT_RIGHT },
},
},
{
key = "hideTracking", name = L.BUFFTIMERS_HIDE_TRACKING, description = L.BUFFTIMERS_HIDE_TRACKING_DESC,
added = "1.3.0",
},
}
local LIMITS = { ["1m"] = 60, ["10m"] = 600, hour = 3600 }
local WARNING = 31
local weak = { __mode = "k" }
local texts = setmetatable({}, weak)
local showing = setmetatable({}, weak)
local durationsOn = false
local function readCVar()
durationsOn = GetCVarBool("buffDurations") and true or false
end
local function restore(button)
local text = texts[button]
if text then
text:Hide()
end
button.Duration:SetAlpha(1)
showing[button] = nil
end
local function update(button, timeLeft)
local limit = LIMITS[module.db.limit]
if not (readable(timeLeft) and timeLeft and durationsOn and (not limit or timeLeft < limit)) then
if showing[button] then
restore(button)
end
return
end
local warn = timeLeft < (BUFF_DURATION_WARNING_TIME or WARNING)
local shown = floor(timeLeft + 0.5) * 2 + (warn and 1 or 0)
local duration = button.Duration
if showing[button] == shown then
duration:SetAlpha(0)
return
end
showing[button] = shown
local text = texts[button]
if not text then
text = button:CreateFontString(nil, "OVERLAY")
text:SetPoint("TOP", duration, "TOP")
text:SetFontObject(duration:GetFontObject())
texts[button] = text
end
text:SetText(clock(timeLeft))
local color = warn and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
text:SetTextColor(color.r, color.g, color.b)
text:Show()
duration:SetAlpha(0)
end
local function onCVarUpdate(_, name)
if type(name) == "string" and name:lower() == "buffdurations" then
readCVar()
end
end
local function expiration(button)
local timeLeft = button.timeLeft
if not readable(timeLeft) or not timeLeft then
restore(button)
end
end
local function buttons()
local list = {}
for _, frame in ipairs({ BuffFrame, DebuffFrame }) do
for _, button in ipairs(frame and frame.auraFrames or {}) do
list[#list + 1] = button
end
end
if DeadlyDebuffFrame then
list[#list + 1] = DeadlyDebuffFrame.Debuff
end
return list
end
local TICK = 0.1
local auraButtons = {}
local ticker
local function tick()
for _, button in ipairs(auraButtons) do
if button:IsShown() then
update(button, button.timeLeft)
elseif showing[button] then
restore(button)
end
end
end
local function afterAuraButtons(frame)
for _, button in ipairs(frame.auraFrames or {}) do
if texts[button] and (button.isExample or not button:IsShown()) then
restore(button)
end
end
end
local slots = {}
local placed = setmetatable({}, weak)
local chained = false
local slotIndex = setmetatable({}, weak)
local function readSlots()
slots = {}
chained = false
for button in pairs(slotIndex) do
slotIndex[button] = nil
end
local frames = BuffFrame and BuffFrame.auraFrames or {}
for i, button in ipairs(frames) do
slotIndex[button] = i
end
for i, button in ipairs(frames) do
slots[i] = Frames.GetPoints(button)
for _, point in ipairs(slots[i]) do
if slotIndex[point[2]] then
chained = true
end
end
end
for button in pairs(placed) do
placed[button] = nil
end
end
local function place(button, i, own)
local points = slots[i]
if (placed[button] or own) ~= i and points and points[1] then
Frames.SetPoints(button, points)
placed[button] = i ~= own and i or nil
end
end
local occupant = {}
local function arrange(frames, target)
if not chained then
for i, button in ipairs(frames) do
place(button, target[button] or i, i)
end
return
end
wipe(occupant)
local changed = false
for i, button in ipairs(frames) do
local slot = target[button] or i
occupant[slot] = button
changed = changed or (placed[button] or i) ~= slot
end
if not changed then
return
end
for _, button in ipairs(frames) do
button:ClearAllPoints()
end
for i, button in ipairs(frames) do
local slot = target[button] or i
for _, point in ipairs(slots[slot] or {}) do
local to = point[2]
local leansOn = slotIndex[to]
if leansOn then
to = occupant[leansOn]
end
if to ~= button then
button:SetPoint(point[1], to, point[3], point[4], point[5])
end
end
placed[button] = slot ~= i and slot or nil
end
end
local hidden = setmetatable({}, weak)
local function hide(button)
hidden[button] = true
button:SetAlpha(0)
button:EnableMouse(false)
end
local function unhide(button)
if hidden[button] then
hidden[button] = nil
button:SetAlpha(1)
button:EnableMouse(true)
end
end
local trackingSpells = {}
local function readTracking()
trackingSpells = {}
ns.MinimapPins.EachTracking(function(info)
local spellID = info.spellID
if spellID and spellID > 0 then
trackingSpells[spellID] = true
end
end)
end
local function isTracking(info)
local id = info and info.auraInstanceID
if not id then
return false
end
if not readable(id) or not C_UnitAuras.GetAuraDataByAuraInstanceID or not ns.AurasReadable() then
return nil
end
local ok, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)
if not ok then
return nil
end
local spellID = aura and aura.spellId
if not readable(spellID) then
return nil
end
return spellID and trackingSpells[spellID] or false
end
local arrowHidden = false
local function showArrow(shown)
local arrow = BuffFrame and BuffFrame.CollapseAndExpandButton
if not arrow or shown == not arrowHidden then
return
end
arrowHidden = not shown
arrow:SetAlpha(shown and 1 or 0)
arrow:EnableMouse(shown)
end
local function onlyTrackingFolds()
local any = false
for _, info in ipairs(BuffFrame and BuffFrame.auraInfo or {}) do
local folds = info.hideUnlessExpanded
if not readable(folds) then
return false
end
if folds then
if not isTracking(info) then
return false
end
any = true
end
end
return any
end
local NO_TARGET = {}
local function unsort()
local frames = BuffFrame and BuffFrame.auraFrames or {}
for _, button in ipairs(frames) do
unhide(button)
end
arrange(frames, NO_TARGET)
showArrow(true)
end
local function endsAt(info)
local duration, expires = info.duration, info.expirationTime
if not (readable(duration) and readable(expires)) then
return nil
end
if type(expires) ~= "number" or expires <= 0 or duration == 0 then
return huge
end
return expires
end
-- Reused on every aura change (the buff frame redraws on each one): no new tables each time.
local all, ends, order, tracked, list, rest, target = {}, {}, {}, {}, {}, {}, {}
local function byEnd(a, b)
if ends[a] ~= ends[b] then
return ends[a] < ends[b]
end
return order[a] < order[b]
end
local function layout()
local frames = BuffFrame and BuffFrame.auraFrames
local container = BuffFrame and BuffFrame.AuraContainer
local side = module.db.sort
local sorting, hiding = side ~= "off", module.db.hideTracking and not ns.Gamepad.On()
if not (frames and container) or not (sorting or hiding) then
unsort()
return
end
wipe(all)
wipe(ends)
wipe(order)
wipe(tracked)
for i, button in ipairs(frames) do
if not button.hasValidInfo or button.isExample then
break
end
all[i], order[button] = button, i
if sorting then
ends[button] = button.buttonInfo and endsAt(button.buttonInfo)
sorting = ends[button] ~= nil
end
if hiding then
tracked[button] = isTracking(button.buttonInfo)
hiding = tracked[button] ~= nil
end
end
if not (sorting or hiding) then
unsort()
return
end
wipe(list)
wipe(rest)
for _, button in ipairs(all) do
if hiding and tracked[button] then
rest[#rest + 1] = button
hide(button)
else
list[#list + 1] = button
unhide(button)
end
end
if sorting then
sort(list, byEnd)
end
local leftFirst
if container.isHorizontal then
leftFirst = container.addIconsToRight and true or false
else
leftFirst = not container.addIconsToTop
end
local n = #list
local reverse = sorting and (side == "left") ~= leftFirst
wipe(target)
for k, button in ipairs(list) do
target[button] = reverse and n + 1 - k or k
end
for k, button in ipairs(rest) do
target[button] = n + k
end
for i = #all + 1, #frames do
unhide(frames[i])
end
arrange(frames, target)
showArrow(not (hiding and onlyTrackingFolds()))
end
local function onSpellsChanged()
readTracking()
layout()
end
module:OnWhile("hideTracking", { SPELLS_CHANGED = onSpellsChanged })
local function afterGridLayout()
readSlots()
layout()
end
function module:OnEnable()
readCVar()
self:On("CVAR_UPDATE", onCVarUpdate)
auraButtons = {}
for _, button in ipairs(buttons()) do
if type(button.UpdateDuration) == "function" and button.Duration then
auraButtons[#auraButtons + 1] = button
self:Hook(button, "UpdateExpirationTime", expiration)
end
end
ticker = ticker or Frames.Watcher(self, TICK, tick)
ticker:Show()
self:Hook(BuffFrame, "UpdateAuraButtons", afterAuraButtons)
self:Hook(DebuffFrame, "UpdateAuraButtons", afterAuraButtons)
if BuffFrame and BuffFrame.auraFrames and BuffFrame.AuraContainer then
self:Hook(BuffFrame.AuraContainer, "UpdateGridLayout", afterGridLayout)
self:Hook(BuffFrame, "UpdateAuraButtons", layout)
readSlots()
readTracking()
layout()
end
end
function module:OnOptionChanged(key)
if key == "hideTracking" then
readTracking()
end
if key == "sort" or key == "hideTracking" then
layout()
end
end
function module:OnDisable()
if ticker then
ticker:Hide()
end
for button in pairs(texts) do
restore(button)
end
unsort()
end
