local _, ns = ...
local ipairs, setmetatable = ipairs, setmetatable
local C_CVar = C_CVar
local L = ns.L
local Chat = ns.Chat
local module = ns.NewModule("UndimmedEditBox", L.UNDIMMEDEDITBOX_DESC, {
enabled = false,
})
module.title = L.UNDIMMEDEDITBOX_TITLE
module.category = "chat"
module.added = "1.10.0"
local CVAR = "chatStyle"
local IM_STYLE = "im"
local DIMMED = 0.35
local idle = setmetatable({}, { __mode = "k" })
local function imStyle()
return C_CVar.GetCVar(CVAR) == IM_STYLE
end
module.notice = {
text = L.UNDIMMEDEDITBOX_NOT_IM,
description = L.UNDIMMEDEDITBOX_NOT_IM_DESC,
button = L.SETTINGS_TURN_ON,
fn = function()
ns.CVars.Apply(CVAR, IM_STYLE)
end,
shown = function()
return module.db.enabled and C_CVar.GetCVar(CVAR) ~= nil and not imStyle()
end,
}
local function onDeactivate(box)
idle[box] = true
if not box.isGM then
box:SetAlpha(1)
end
end
local function onActivate(box)
if box then
idle[box] = nil
end
end
local function apply(frame)
local box = frame.editBox
if not (box and box.SetAlpha) or box.isGM then
return
end
module:Hook(box, "Deactivate", onDeactivate)
idle[box] = true
box:SetAlpha(1)
end
function module:IsAvailable()
return _G.ChatFrame1 ~= nil and _G.ChatFrame1.editBox ~= nil
end
function module:OnEnable()
self:Hook(ChatFrameUtil, "ActivateChat", onActivate)
Chat.EachWindow(self, apply)
self:On("CVAR_UPDATE", function(_, name)
if name == CVAR and ns.RefreshSetting then
ns.RefreshSetting(module.name)
end
end)
end
function module:OnDisable()
local dim = imStyle()
for _, frame in ipairs(Chat.Frames()) do
local box = frame.editBox
if box and idle[box] and dim and not box.isGM then
box:SetAlpha(DIMMED)
end
end
end
