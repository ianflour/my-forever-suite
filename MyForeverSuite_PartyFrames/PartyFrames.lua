local _, ns = ...
local ipairs, setmetatable = ipairs, setmetatable
local L = ns.L
local module = ns.NewModule("PartyFrames", L.PARTYFRAMES_DESC, {
enabled = false,
textSize = 100,
})
module.title = L.PARTYFRAMES_TITLE
module.category = "units"
module.added = "1.10.0"
local MAX_PARTY = 4
local BARS = { "HealthBarContainer", "ManaBar" }
local TEXTS = { "CenterText", "LeftText", "RightText" }
local original = setmetatable({}, { __mode = "k" })
function module:IsAvailable()
return _G.PartyFrame ~= nil
end
module.notice = {
ns.CVars.OffNotice(module, "statusText", L.PARTYFRAMES_STATUS_TEXT_OFF, L.PARTYFRAMES_STATUS_TEXT_OFF_DESC),
{ text = L.PARTYFRAMES_NOTICE, description = L.PARTYFRAMES_NOTICE_DESC },
}
module.options = {
{
key = "textSize",
name = L.PARTYFRAMES_TEXT_SIZE,
description = L.PARTYFRAMES_TEXT_SIZE_DESC,
min = 50, max = 200, step = 10, format = "%d%%",
},
}
local function scaleText(text, scale)
if not (text and text.SetTextScale and text.GetTextScale) then
return
end
if scale then
if original[text] == nil then
original[text] = text:GetTextScale()
end
text:SetTextScale(original[text] * scale)
elseif original[text] ~= nil then
text:SetTextScale(original[text])
original[text] = nil
end
end
local function apply()
local party = _G.PartyFrame
if not party then
return
end
local size = module.db.textSize
local scale = module.enabled and size ~= 100 and size / 100 or nil
for i = 1, MAX_PARTY do
local member = party["MemberFrame" .. i]
if member then
for _, barKey in ipairs(BARS) do
local bar = member[barKey]
if bar then
for _, textKey in ipairs(TEXTS) do
scaleText(bar[textKey], scale)
end
end
end
end
end
end
local function applySoon()
ns.AfterCombat(apply)
end
function module:OnEnable()
self:HookScript(_G.PartyFrame, "OnShow", applySoon)
applySoon()
end
function module:OnOptionChanged()
applySoon()
end
function module:OnDisable()
applySoon()
end
