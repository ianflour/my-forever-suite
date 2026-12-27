local _, ns = ...
local format, ipairs, match, next, type, wipe = string.format, ipairs, string.match, next, type, wipe
local GetTime, UnitGUID = GetTime, UnitGUID
local L = ns.L
local Keys = ns.Keys
local module = ns.NewModule("AutoGossip", L.AUTOGOSSIP_DESC, {
enabled = false,
onlyOption = true,
remember = true,
rememberKey = "ctrl",
pause = "shift",
chat = true,
choices = {},
})
module.title = L.AUTOGOSSIP_TITLE
module.category = "automation"
module.added = "1.12.0"
module.options = {
{ key = "onlyOption", name = L.AUTOGOSSIP_ONLY_OPTION, description = L.AUTOGOSSIP_ONLY_OPTION_DESC },
{ key = "remember", name = L.AUTOGOSSIP_REMEMBER, description = L.AUTOGOSSIP_REMEMBER_DESC },
Keys.Option("rememberKey", L.AUTOGOSSIP_REMEMBER_KEY, L.AUTOGOSSIP_REMEMBER_KEY_DESC),
Keys.Option("pause", L.AUTOGOSSIP_PAUSE, L.AUTOGOSSIP_PAUSE_DESC),
ns.ChatOption(L.AUTOGOSSIP_CHAT_DESC),
}
-- Which NPC or object the gossip window belongs to: "Creature:1234" and the like.
local KINDS = { Creature = true, Vehicle = true, GameObject = true }
local function npcKey(guid)
if not ns.IsText(guid) then
return nil
end
local kind, id = match(guid, "^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
if kind and KINDS[kind] then
return kind .. ":" .. id
end
end
module.npcKey = npcKey
local current -- npc key of the open gossip window
local auto -- the option this module chose last, and when
local function optionName(option)
return ns.IsText(option.name) and option.name or ""
end
-- The innkeeper's "Make this inn your home": never chosen or remembered for you.
local BINDER_ICON = 132052
local BINDER_NAMES = { "make this inn your home", "make this your home" }
local function setsHearthstone(option)
local icon = option.icon
if icon == BINDER_ICON or (ns.IsText(icon) and icon:lower():find("bindergossipicon", 1, true)) then
return true
end
local name = optionName(option):lower()
for _, binder in ipairs(BINDER_NAMES) do
if name:find(binder, 1, true) then
return true
end
end
return false
end
module.setsHearthstone = setsHearthstone
local function questsWaiting(gossip)
local available = gossip.GetAvailableQuests and gossip.GetAvailableQuests() or {}
if #available > 0 then
return true, true
end
local active = gossip.GetActiveQuests and gossip.GetActiveQuests() or {}
for _, quest in ipairs(active) do
if quest.isComplete then
return true, true
end
end
return false, #active > 0
end
local function choose(option, text)
if setsHearthstone(option) then
return false
end
local id = option.gossipOptionID
local now = GetTime()
-- Never pick the same option twice in a row at once: an option that leads back to
-- the same window would otherwise loop.
if auto and auto.id == id and now - auto.at < 1.5 then
return false
end
auto = { id = id, at = now }
C_GossipInfo.SelectOption(id)
if text then
module:Print(format(text, optionName(option)))
end
return true
end
local function remembered(options)
local saved = current and module.db.choices[current]
if type(saved) ~= "table" then
return nil
end
for _, option in ipairs(options) do
if option.gossipOptionID == saved.id then
return option
end
end
for _, option in ipairs(options) do
if saved.name and optionName(option) == saved.name then
return option
end
end
end
local function onShow()
local gossip = C_GossipInfo
current = npcKey(UnitGUID("npc"))
if not (gossip and gossip.GetOptions and gossip.SelectOption) or Keys.IsDown(module.db.pause) then
return
end
local handIn, anyQuest = questsWaiting(gossip)
if handIn then
return
end
local options = gossip.GetOptions() or {}
if module.db.remember then
local option = remembered(options)
if option then
choose(option)
return
end
end
if module.db.onlyOption and not anyQuest and #options == 1 and options[1].gossipOptionID then
choose(options[1])
end
end
module.onShow = onShow
-- The player's own clicks: with the remember key held, keep (or forget) the choice.
local function onSelect(id)
if not (module.db.remember and current and Keys.IsDown(module.db.rememberKey)) then
return
end
if auto and auto.id == id and GetTime() - auto.at < 0.5 then
return
end
local choices = module.db.choices
local saved = choices[current]
if type(saved) == "table" and saved.id == id then
choices[current] = nil
module:Print(L.AUTOGOSSIP_FORGOTTEN)
return
end
local name
for _, option in ipairs(C_GossipInfo.GetOptions() or {}) do
if option.gossipOptionID == id then
if setsHearthstone(option) then
module:Print(L.AUTOGOSSIP_NO_HEARTHSTONE)
return
end
name = optionName(option)
end
end
choices[current] = { id = id, name = name }
module:Print(format(L.AUTOGOSSIP_REMEMBERED, name or ""))
end
module.onSelect = onSelect
-- The gossip window's buttons pick by position (orderIndex): turn that back into the option id.
local function onSelectByIndex(index)
if not (C_GossipInfo and C_GossipInfo.GetOptions) then
return
end
for _, option in ipairs(C_GossipInfo.GetOptions() or {}) do
if option.orderIndex == index and option.gossipOptionID then
onSelect(option.gossipOptionID)
return
end
end
end
module.onSelectByIndex = onSelectByIndex
-- Options that ask to confirm (a cost, a reset) are never chosen without you.
local function onConfirm(_, id)
local saved = current and module.db.choices[current]
if type(saved) == "table" and saved.id == id then
module.db.choices[current] = nil
module:Print(L.AUTOGOSSIP_CONFIRM_FORGOTTEN)
end
end
module.onConfirm = onConfirm
local function onClosed()
current = nil
end
module.actions = {
{
name = L.AUTOGOSSIP_FORGET_ALL, button = L.AUTOGOSSIP_FORGET_ALL_BUTTON,
description = L.AUTOGOSSIP_FORGET_ALL_DESC,
fn = function()
if not next(module.db.choices) then
module:Print(L.AUTOGOSSIP_NONE)
return
end
ns.Confirm("MYFOREVERSUITE_AUTOGOSSIP_FORGET", L.AUTOGOSSIP_FORGET_ALL_CONFIRM, function()
wipe(module.db.choices)
ns.Print(L.AUTOGOSSIP_FORGOT_ALL)
end)
end,
},
}
function module:OnEnable()
self:On("GOSSIP_SHOW", onShow)
self:On("GOSSIP_CONFIRM", onConfirm)
self:On("GOSSIP_CLOSED", onClosed)
if C_GossipInfo then
self:Hook(C_GossipInfo, "SelectOption", onSelect)
if C_GossipInfo.SelectOptionByIndex then
self:Hook(C_GossipInfo, "SelectOptionByIndex", onSelectByIndex)
end
end
end
function module:OnDisable()
current, auto = nil, nil
end
