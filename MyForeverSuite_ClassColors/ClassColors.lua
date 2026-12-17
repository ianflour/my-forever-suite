local _, ns = ...
local _G, setmetatable = _G, setmetatable
local pairs, format, wipe, unpack = pairs, string.format, wipe, unpack
local C_FriendList, GetPlayerInfoByGUID = C_FriendList, GetPlayerInfoByGUID
local UnitIsPlayer, UnitIsConnected, UnitReaction = UnitIsPlayer, UnitIsConnected, UnitReaction
local UnitIsTapDenied, UnitPlayerControlled, CreateColor = UnitIsTapDenied, UnitPlayerControlled, CreateColor
local L = ns.L
local readable = ns.IsReadable
local classColor = ns.Colors.Class
local classColorOf = ns.Colors.ClassToken
local module = ns.NewModule("ClassColors", L.CLASSCOLORS_DESC, {
enabled = false,
healthBars = true,
npcBars = true,
brightFill = true,
liftColors = false,
nameColor = "default",
nameBackgrounds = true,
socialNames = true,
offlineFriends = true,
player = true,
target = true,
focus = true,
party = true,
targetOfTarget = true,
})
module.title = L.CLASSCOLORS_TITLE
module.category = "units"
local PARTS = L.CLASSCOLORS_SECTION_PARTS
local FRAMES = L.CLASSCOLORS_SECTION_FRAMES
module.options = {
{ key = "healthBars", name = L.CLASSCOLORS_BARS, description = L.CLASSCOLORS_BARS_DESC, section = PARTS },
{ key = "npcBars", name = L.CLASSCOLORS_NPC_BARS, description = L.CLASSCOLORS_NPC_BARS_DESC, section = PARTS },
{ key = "brightFill", name = L.CLASSCOLORS_BRIGHT_FILL, description = L.CLASSCOLORS_BRIGHT_FILL_DESC,
section = PARTS, added = "1.10.0" },
{ key = "liftColors", name = L.CLASSCOLORS_LIFT, description = L.CLASSCOLORS_LIFT_DESC,
section = PARTS, requires = "healthBars", added = "1.10.0" },
{
key = "nameColor", name = L.CLASSCOLORS_NAMES, description = L.CLASSCOLORS_NAMES_DESC, section = PARTS,
choices = {
{ "default", L.CLASSCOLORS_NAMES_DEFAULT },
{ "white", L.CLASSCOLORS_NAMES_WHITE },
{ "class", L.CLASSCOLORS_NAMES_CLASS },
},
},
{ key = "nameBackgrounds", name = L.CLASSCOLORS_NAME_BG, description = L.CLASSCOLORS_NAME_BG_DESC, section = PARTS },
{ key = "socialNames", name = L.CLASSCOLORS_SOCIAL, description = L.CLASSCOLORS_SOCIAL_DESC, section = PARTS,
added = "0.8.0" },
{ key = "offlineFriends", name = L.CLASSCOLORS_OFFLINE, description = L.CLASSCOLORS_OFFLINE_DESC,
section = PARTS, requires = "socialNames", added = "1.0.0-beta.1" },
{ key = "player", name = L.CLASSCOLORS_PLAYER, description = L.CLASSCOLORS_PLAYER_DESC, section = FRAMES },
{ key = "target", name = L.CLASSCOLORS_TARGET, description = L.CLASSCOLORS_TARGET_DESC, section = FRAMES },
{ key = "focus", name = L.CLASSCOLORS_FOCUS, description = L.CLASSCOLORS_FOCUS_DESC, section = FRAMES },
{ key = "party", name = L.CLASSCOLORS_PARTY, description = L.CLASSCOLORS_PARTY_DESC, section = FRAMES },
{ key = "targetOfTarget", name = L.CLASSCOLORS_TOT, description = L.CLASSCOLORS_TOT_DESC, section = FRAMES },
}
local friendlyBars = ns.CVars.OffNotice(module, "nameplateShowFriendlyClassColor",
L.CLASSCOLORS_FRIENDLY_BARS_OFF, L.CLASSCOLORS_FRIENDLY_BARS_OFF_DESC)
local enemyBars = ns.CVars.OffNotice(module, "nameplateShowClassColor",
L.CLASSCOLORS_ENEMY_BARS_OFF, L.CLASSCOLORS_ENEMY_BARS_OFF_DESC)
local FRIENDLY_PLATE_NAMES = "nameplateUseClassColorForFriendlyPlayerUnitNames"
local plateNames = ns.CVars.OffNotice(module, FRIENDLY_PLATE_NAMES, L.CLASSCOLORS_PLATE_NAMES_OFF,
L.CLASSCOLORS_PLATE_NAMES_OFF_DESC)
local plateNamesOff = plateNames.shown
plateNames.shown = function()
return plateNamesOff() and not ns.FriendlyPlates.DrawsPlayers()
end
module.notice = { friendlyBars, enemyBars, plateNames }
local MAX_PARTY = 4
local HOSTILE, NEUTRAL, TAPPED = CreateColor(1, 0, 0), CreateColor(1, 1, 0), CreateColor(0.5, 0.5, 0.5)
local WHITE = CreateColor(1, 1, 1)
local NEUTRAL_REACTION = 4
local weak = { __mode = "k" }
local applying = setmetatable({}, weak)
local painted = setmetatable({}, weak)
local blizzardColor = setmetatable({}, weak)
local blizzardDesaturated = setmetatable({}, weak)
local nameColor = setmetatable({}, weak)
local backgroundFrame = setmetatable({}, weak)
local blizzardBackground = setmetatable({}, weak)
local blizzardFill = setmetatable({}, weak)
local fillBar = setmetatable({}, weak)
local PLAIN_LARGE = { "ui-hud-unitframe-player-portraiton-bar-health-status-c60",
"UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health-Status" }
local PLAIN_SMALL = { "ui-hud-unitframe-party-portraiton-bar-health-status-c60",
"UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status" }
local PLAIN_FILLS = { player = PLAIN_LARGE, target = PLAIN_LARGE, focus = PLAIN_LARGE,
targetOfTarget = PLAIN_SMALL, party = PLAIN_SMALL }
local plainFill = {}
local LIFT = 0.5
local REACTION = { [HOSTILE] = true, [NEUTRAL] = true, [TAPPED] = true }
local function partOf(frame)
if not frame then
return nil
end
local target, focus = _G.TargetFrame, _G.FocusFrame
if frame == _G.PlayerFrame then
return "player"
elseif frame == target then
return "target"
elseif frame == focus then
return "focus"
elseif (target and frame == target.totFrame) or (focus and frame == focus.totFrame) then
return "targetOfTarget"
elseif _G.PartyFrame and frame:GetParent() == _G.PartyFrame then
return "party"
end
end
local function frameOn(frame, unit)
local part = partOf(frame)
return module.enabled and part and module.db[part] and unit and true or false
end
local function reactionColor(unit)
local controlled = UnitPlayerControlled(unit)
local tapped = UnitIsTapDenied(unit)
if readable(controlled) and not controlled and readable(tapped) and tapped then
return TAPPED
end
local reaction = UnitReaction(unit, "player")
if not (readable(reaction) and reaction) then
return nil
elseif reaction < NEUTRAL_REACTION then
return HOSTILE
elseif reaction == NEUTRAL_REACTION then
return NEUTRAL
end
end
local function wanted(frame, unit, setting)
if not frameOn(frame, unit) then
return nil
end
local player = UnitIsPlayer(unit)
if not readable(player) then
return nil
elseif not player then
return setting == "healthBars" and module.db.npcBars and reactionColor(unit) or nil
elseif setting ~= "names" and not module.db[setting] then
return nil
end
local connected = UnitIsConnected(unit)
if readable(connected) and not connected then
return nil
end
return classColor(unit)
end
local paintBar
local function plainFillOf(bar)
local part = partOf(bar.unitFrame)
local list = part and PLAIN_FILLS[part]
if not list then
return nil
end
if plainFill[part] == nil then
plainFill[part] = ns.Frames.FirstAtlas(unpack(list)) or false
end
return plainFill[part] or nil
end
local function restoreFill(texture)
local atlas = blizzardFill[texture]
if not atlas then
return
end
blizzardFill[texture] = nil
applying[texture] = true
texture:SetAtlas(atlas, false)
applying[texture] = nil
end
local function showPlainFill(texture, plain)
if not blizzardFill[texture] then
local atlas = texture:GetAtlas()
if not (readable(atlas) and atlas) then
return false
end
blizzardFill[texture] = atlas
end
applying[texture] = true
texture:SetAtlas(plain, false)
applying[texture] = nil
return true
end
local function onFillAtlas(texture)
if applying[texture] then
return
end
blizzardFill[texture] = nil
local bar = fillBar[texture]
if bar then
paintBar(bar)
end
end
local function restoreBar(bar)
local color = blizzardColor[bar]
local desaturated = blizzardDesaturated[bar]
local texture = bar:GetStatusBarTexture()
if texture then
restoreFill(texture)
end
applying[bar] = true
bar:SetStatusBarDesaturated(desaturated or false)
if color then
bar:SetStatusBarColor(color[1], color[2], color[3], color[4])
else
bar:SetStatusBarColor(1, 1, 1)
end
applying[bar] = nil
painted[bar] = nil
end
local function keepBlizzardBar(bar)
local r, g, b, a = bar:GetStatusBarColor()
if readable(r) then
blizzardColor[bar] = { r, g, b, a }
end
if bar.IsStatusBarDesaturated then
local desaturated = bar:IsStatusBarDesaturated()
if readable(desaturated) then
blizzardDesaturated[bar] = desaturated
end
end
end
function paintBar(bar)
local color = wanted(bar.unitFrame, bar.unit, "healthBars")
if not color then
if painted[bar] then
restoreBar(bar)
end
return
end
if not painted[bar] then
keepBlizzardBar(bar)
end
local r, g, b = color:GetRGB()
if module.db.liftColors and not REACTION[color] then
r, g, b = ns.Colors.Lift(r, g, b, LIFT)
end
local texture = bar:GetStatusBarTexture()
local plain = module.db.brightFill and texture and plainFillOf(bar)
if texture then
if plain then
fillBar[texture] = bar
module:Hook(texture, "SetAtlas", onFillAtlas)
plain = showPlainFill(texture, plain)
else
restoreFill(texture)
end
end
applying[bar] = true
bar:SetStatusBarDesaturated(not plain)
bar:SetStatusBarColor(r, g, b)
applying[bar] = nil
painted[bar] = true
end
local function onBarColor(bar, r, g, b, a)
if applying[bar] then
return
end
blizzardColor[bar] = { r, g, b, a }
paintBar(bar)
end
local function onBarDesaturated(bar, desaturated)
if applying[bar] then
return
end
blizzardDesaturated[bar] = desaturated
paintBar(bar)
end
local function hookBar(bar)
module:Hook(bar, "SetStatusBarColor", onBarColor)
module:Hook(bar, "SetStatusBarDesaturated", onBarDesaturated)
end
local function colorText(text, color)
if color then
if not nameColor[text] then
nameColor[text] = { text:GetTextColor() }
end
text:SetTextColor(color:GetRGB())
painted[text] = true
elseif painted[text] then
local old = nameColor[text]
text:SetTextColor(old[1], old[2], old[3], old[4])
painted[text] = nil
end
end
local function paintName(frame)
local text = frame.name
if not text then
return
end
local color
local choice = module.db.nameColor
if choice == "white" then
color = frameOn(frame, frame.unit) and WHITE or nil
elseif choice == "class" then
color = wanted(frame, frame.unit, "names")
end
colorText(text, color)
end
local function backgroundOf(frame)
if frame.nameBackground then
return frame.nameBackground
end
local content = frame.TargetFrameContent
local main = content and content.TargetFrameContentMain
return main and main.ReputationColor
end
local function restoreBackground(texture)
local color = blizzardBackground[texture]
applying[texture] = true
if color then
texture:SetVertexColor(color[1], color[2], color[3], color[4])
end
applying[texture] = nil
painted[texture] = nil
end
local function paintBackground(texture, frame)
local color = wanted(frame, frame.unit, "nameBackgrounds")
if not color then
if painted[texture] then
restoreBackground(texture)
end
return
end
if not painted[texture] then
local r, g, b, a = texture:GetVertexColor()
if ns.IsReadable(r) then
blizzardBackground[texture] = { r, g, b, a }
end
end
applying[texture] = true
texture:SetVertexColor(color:GetRGB())
applying[texture] = nil
painted[texture] = true
end
local function onBackgroundColor(texture, r, g, b, a)
if applying[texture] then
return
end
blizzardBackground[texture] = { r, g, b, a }
paintBackground(texture, backgroundFrame[texture])
end
local function hookBackground(texture, frame)
backgroundFrame[texture] = frame
module:Hook(texture, "SetVertexColor", onBackgroundColor)
end
local function update(frame)
if not partOf(frame) then
return
end
local bar = frame.healthbar
if bar then
hookBar(bar)
paintBar(bar)
end
paintName(frame)
local texture = backgroundOf(frame)
if texture then
hookBackground(texture, frame)
paintBackground(texture, frame)
end
end
local function updateAll()
local target, focus, party = _G.TargetFrame, _G.FocusFrame, _G.PartyFrame
update(_G.PlayerFrame)
update(target)
update(focus)
update(target and target.totFrame)
update(focus and focus.totFrame)
for i = 1, MAX_PARTY do
update(party and party["MemberFrame" .. i])
end
end
local updateSoon, cancelUpdate = ns.Frames.Coalesce(updateAll, nil, module)
local FRIENDS_ADDON, WHO_ADDON = "Blizzard_FriendsFrame", "Blizzard_GroupFinder_VanillaStyle"
local lists = {}
local friendPainted = setmetatable({}, weak)
local function socialOn()
return module.enabled and module.db.socialNames
end
local function offlineOn()
return socialOn() and module.db.offlineFriends
end
local function syncPlayers()
if offlineOn() then
ns.Players.Use(module)
else
ns.Players.Release(module)
end
end
local function friendClass(info)
if info.guid and GetPlayerInfoByGUID then
local _, class = GetPlayerInfoByGUID(info.guid)
if readable(class) and class then
return class
end
end
return ns.Players.ClassToken(info.className)
end
local function friendText(info, color)
local name = color and ns.Colors.Text(color, info.name) or info.name
if not info.connected then
return name
end
return name .. ", " .. format(_G.FRIENDS_LEVEL_TEMPLATE, info.level, info.className)
end
local function offlineClass(info)
local seen = ns.Players.Get(info.guid, info.name)
return seen and seen.class
end
local function paintFriend(_, button, elementData)
local info
if elementData and elementData.buttonType == _G.FRIENDS_BUTTON_TYPE_WOW and button.name then
info = C_FriendList.GetFriendInfoByIndex(elementData.id)
end
if not (info and info.name) then
friendPainted[button] = nil
return
end
local color
if info.connected then
color = socialOn() and classColorOf(friendClass(info))
else
color = offlineOn() and classColorOf(offlineClass(info))
end
if color then
button.name:SetText(friendText(info, color))
friendPainted[button] = true
elseif friendPainted[button] then
button.name:SetText(friendText(info))
friendPainted[button] = nil
end
end
local function paintWho(_, button, elementData)
local info = elementData and elementData.info
if button.Name then
colorText(button.Name, socialOn() and info and classColorOf(info.filename) or nil)
end
end
local function repaint(scrollBox, paint)
scrollBox:ForEachFrame(function(frame, elementData)
paint(module, frame, elementData)
end)
end
local function watchList(scrollBox, paint)
if not scrollBox or lists[scrollBox] then
return
end
lists[scrollBox] = paint
scrollBox:RegisterCallback(_G.ScrollBoxListMixin.Event.OnInitializedFrame, paint, module)
repaint(scrollBox, paint)
end
local function watchFriends()
local frame = _G.FriendsListFrame
watchList(frame and frame.ScrollBox, paintFriend)
end
local function watchWho()
local frame = _G.LFGWhoListFrame
watchList(frame and frame.ScrollBox, paintWho)
end
local function repaintLists()
for scrollBox, paint in pairs(lists) do
repaint(scrollBox, paint)
end
end
function module:OnEnable()
self:Hook("UnitFrame_Update", update)
self:On("UNIT_FACTION", updateSoon)
updateAll()
if _G.ScrollBoxListMixin then
ns.AddOns.WhenLoaded(FRIENDS_ADDON, watchFriends)
ns.AddOns.WhenLoaded(WHO_ADDON, watchWho)
end
syncPlayers()
end
function module:OnDisable()
cancelUpdate()
updateAll()
ns.AddOns.Cancel(FRIENDS_ADDON, watchFriends)
ns.AddOns.Cancel(WHO_ADDON, watchWho)
repaintLists()
for scrollBox in pairs(lists) do
scrollBox:UnregisterCallback(_G.ScrollBoxListMixin.Event.OnInitializedFrame, module)
end
wipe(lists)
ns.Players.Release(module)
end
function module:OnOptionChanged()
syncPlayers()
updateAll()
repaintLists()
end
