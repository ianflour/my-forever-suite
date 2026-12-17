local _, ns = ...
local format, floor = string.format, math.floor
local GetInventoryItemLink = GetInventoryItemLink
local L = ns.L
local Durability = ns.Durability
local module = ns.NewModule("DurabilityWarning", L.DURABILITYWARNING_DESC, {
enabled = false,
threshold = 25,
broken = true,
alert = true,
sound = "off",
chat = false,
})
module.title = L.DURABILITYWARNING_TITLE
module.category = "character"
module.added = "1.5.0"
module.options = {
{
key = "threshold", name = L.DURABILITYWARNING_THRESHOLD,
description = L.DURABILITYWARNING_THRESHOLD_DESC,
min = 5, max = 50, step = 5, format = "%d%%",
},
{ key = "broken", name = L.DURABILITYWARNING_BROKEN, description = L.DURABILITYWARNING_BROKEN_DESC },
{ key = "alert", name = L.DURABILITYWARNING_ALERT, description = L.DURABILITYWARNING_ALERT_DESC },
ns.Sounds.Option("sound", L.DURABILITYWARNING_SOUND_DESC),
ns.ChatOption(L.DURABILITYWARNING_CHAT_DESC),
}
local SETTLE = 1
local FIRST_LOOK = 5
local last
local reloading
local function current()
local lowest, slot = Durability.Lowest()
local level = Durability.Level(lowest, module.db.threshold / 100, module.db.broken)
return level, lowest, slot
end
local function itemLink(slot)
local link = slot and GetInventoryItemLink("player", slot)
return ns.IsText(link, true) and link or nil
end
local function warn(level, lowest, slot, quiet)
local db = module.db
local percent = floor((lowest or 0) * 100)
local link = itemLink(slot)
local chat, alert
if level == "broken" then
chat = link and format(L.DURABILITYWARNING_BROKEN_ITEM, link) or L.DURABILITYWARNING_BROKEN_GEAR
alert = L.DURABILITYWARNING_ALERT_BROKEN
else
chat = link and format(L.DURABILITYWARNING_LOW_ITEM, link, percent)
or format(L.DURABILITYWARNING_LOW_GEAR, percent)
alert = format(L.DURABILITYWARNING_ALERT_LOW, percent)
end
module:Print(chat)
if db.alert and not (quiet and db.chat) then
ns.Frames.ErrorMessage(alert)
end
if not quiet then
ns.Sounds.PlayOption(module, "sound")
end
end
local function look()
if last == nil then
return
end
local level, lowest, slot = current()
if Durability.ShouldWarn(last, level) then
warn(level, lowest, slot)
end
last = level
end
local queueLook = ns.Frames.Coalesce(look, SETTLE, module)
local firstTimer = ns.Frames.Timer(module)
local function firstLook()
local level, lowest, slot = current()
if not reloading and Durability.ShouldWarn(nil, level) then
warn(level, lowest, slot, true)
end
last = level
end
local function onEnteringWorld(_, isInitialLogin, isReloadingUi)
if last == nil then
reloading = isReloadingUi and not isInitialLogin
firstTimer:Start(FIRST_LOOK, firstLook)
end
end
function module:OnEnable()
last, reloading = nil, false
self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
self:On("UPDATE_INVENTORY_DURABILITY", queueLook)
self:On("PLAYER_EQUIPMENT_CHANGED", queueLook)
firstTimer:Start(FIRST_LOOK, firstLook)
end
function module:OnDisable()
last = nil
end
function module:OnOptionChanged(key)
if key == "sound" or key == "soundVolume" then
ns.Sounds.PlayOption(self, "sound")
elseif (key == "threshold" or key == "broken") and last ~= nil then
last = current()
end
end
module.actions = {
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.DURABILITYWARNING_TEST_DESC,
fn = function()
local _, lowest, slot = current()
warn("low", lowest or module.db.threshold / 100, slot)
end,
},
}
