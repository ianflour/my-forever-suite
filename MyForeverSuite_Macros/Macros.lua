local _, ns = ...
local ipairs, pcall, format = ipairs, pcall, string.format
local InCombatLockdown = InCombatLockdown
local CreateMacro, EditMacro, DeleteMacro = CreateMacro, EditMacro, DeleteMacro
local GetMacroIndexByName, GetMacroBody, PickupMacro = GetMacroIndexByName, GetMacroBody, PickupMacro
local L = ns.L
local Frames, ActionButtons = ns.Frames, ns.ActionButtons
local module = ns.NewModule("Macros", L.MACROS_DESC, {
enabled = false,
})
module.title = L.MACROS_TITLE
module.category = "character"
module.presets = { developer = { enabled = true } }
module.added = "1.0.0-beta.1"
module.options = {}
module.actions = {}
module.notice = {
text = L.MACROS_NOTICE,
description = L.MACROS_NOTICE_DESC,
}
module.internal = {}
local internal = module.internal
local ICON = 134400
local MARK_SIZE = 18
local NONE_ATLAS, NONE_FILE = "common-icon-redx", "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local STALE_ATLAS, STALE_FILE = "services-icon-warning", "Interface\\DialogFrame\\DialogAlertIcon"
local inWorld = false
local wanted = {}
local states = {}
local saidFailed = false
local function setIcon(texture, atlas, file)
if Frames.HasAtlas(atlas) then
texture:SetAtlas(atlas)
else
texture:SetTexture(file)
end
end
local marks = ActionButtons.Marks(function(frame)
frame.none = frame:CreateTexture(nil, "OVERLAY", nil, 2)
frame.none:SetSize(MARK_SIZE, MARK_SIZE)
frame.none:SetPoint("CENTER")
setIcon(frame.none, NONE_ATLAS, NONE_FILE)
frame.stale = frame:CreateTexture(nil, "OVERLAY", nil, 2)
frame.stale:SetSize(MARK_SIZE, MARK_SIZE)
frame.stale:SetPoint("TOPRIGHT", -1, -1)
setIcon(frame.stale, STALE_ATLAS, STALE_FILE)
end)
local function drawMarks()
if not module.enabled then
return
end
ActionButtons.Each(function(button)
local kind = ActionButtons.Content(button)
local name = kind == "macro" and ActionButtons.MacroName(button)
local state = name and states[name] or nil
local frame = state and marks.Get(button) or marks.Find(button)
if frame then
frame:SetShown(state ~= nil)
frame.none:SetShown(state == "none")
frame.stale:SetShown(state == "stale")
end
end)
end
local queueMarks = Frames.Coalesce(drawMarks, 0.1, module)
function internal.Ready()
return inWorld and not InCombatLockdown()
end
function internal.Write(name, body)
if not internal.Ready() then
return false
end
wanted[name] = true
local index = GetMacroIndexByName(name)
if not index or index == 0 then
local ok, made = pcall(CreateMacro, name, ICON, body)
if not (ok and made) then
if not saidFailed then
saidFailed = true
local reason = not ok and ns.IsText(made, true) and made or L.MACROS_FULL_REASON
Frames.ErrorMessage(format(L.MACROS_FAILED, name, reason))
end
return false
end
saidFailed = false
queueMarks()
return true
end
if GetMacroBody(index) ~= body then
EditMacro(index, name, ICON, body)
end
return true
end
function internal.Holds(name, body)
local index = GetMacroIndexByName(name)
return index ~= nil and index > 0 and GetMacroBody(index) == body
end
function internal.Want(name)
wanted[name] = true
end
function internal.Delete(name)
wanted[name] = nil
states[name] = nil
queueMarks()
if ns.switching then
return
end
ns.AfterCombat(function()
if wanted[name] then
return
end
local index = GetMacroIndexByName(name)
if index and index > 0 then
DeleteMacro(index)
end
end)
end
function internal.Mark(name, state)
if states[name] ~= state then
states[name] = state
queueMarks()
end
end
function internal.Pickup(name, make)
if InCombatLockdown() then
Frames.ErrorMessage(L.MACROS_IN_COMBAT)
return
end
local index = GetMacroIndexByName(name)
if not (index and index > 0) and module.enabled and make then
inWorld = true
saidFailed = false
make()
index = GetMacroIndexByName(name)
end
if not (module.enabled and index and index > 0) then
if not saidFailed then
Frames.ErrorMessage(format(L.MACROS_MISSING, name))
end
return
end
PickupMacro(index)
end
local function partsReady()
for _, part in ipairs(module.parts or {}) do
if part.enabled and part.OnReady then
part:OnReady()
end
end
end
function module:OnLoad()
local function entered()
ns.Off("PLAYER_ENTERING_WORLD", entered)
ns.Off("UPDATE_MACROS", entered)
inWorld = true
partsReady()
end
ns.On("PLAYER_ENTERING_WORLD", entered)
ns.On("UPDATE_MACROS", entered)
end
function module:OnEnable()
self:On("ACTIONBAR_SLOT_CHANGED", queueMarks)
self:On("ACTIONBAR_PAGE_CHANGED", queueMarks)
self:On("UPDATE_BONUS_ACTIONBAR", queueMarks)
self:On("UPDATE_MACROS", queueMarks)
ActionButtons.Watch(self, queueMarks)
self:On("PLAYER_REGEN_ENABLED", queueMarks)
queueMarks()
end
function module:OnDisable()
marks.HideAll()
end
