local _, ns = ...
local GameTooltip = GameTooltip
local L = ns.L
local Chat = ns.Chat
local module = ns.NewModule("ChatLinkTooltips", L.CHATLINKTOOLTIPS_DESC, {
enabled = false,
position = "cursor",
})
module.title = L.CHATLINKTOOLTIPS_TITLE
module.category = "chat"
module.added = "1.10.0"
module.notice = ns.Gamepad.LimitedNotice()
module.options = {
{
key = "position",
name = L.CHATLINKTOOLTIPS_POSITION,
description = L.CHATLINKTOOLTIPS_POSITION_DESC,
choices = {
{ "cursor", L.CHATLINKTOOLTIPS_AT_CURSOR },
{ "default", L.CHATLINKTOOLTIPS_AT_DEFAULT },
},
},
}
local shownBy
local function onEnter(frame, link)
if not Chat.HasTooltip(link) then
return
end
if module.db.position == "default" then
GameTooltip_SetDefaultAnchor(GameTooltip, frame)
else
GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
end
GameTooltip:SetHyperlink(link)
shownBy = frame
end
local function onLeave(frame)
if shownBy ~= frame then
return
end
shownBy = nil
if GameTooltip:GetOwner() == frame then
GameTooltip:Hide()
end
end
local function apply(frame)
module:HookScript(frame, "OnHyperlinkEnter", onEnter)
module:HookScript(frame, "OnHyperlinkLeave", onLeave)
end
function module:IsAvailable()
return _G.ChatFrame1 ~= nil and _G.ChatFrame1.HookScript ~= nil
end
function module:OnEnable()
Chat.EachWindow(self, apply)
end
function module:OnDisable()
if shownBy then
onLeave(shownBy)
end
end
