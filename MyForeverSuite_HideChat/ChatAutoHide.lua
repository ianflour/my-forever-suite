local _, ns = ... local ADDON = "MyForeverSuite"
local ESF = ns.ESF
local HIDE_MANUAL, HIDE_TIMER = 1, 2
local WAKE_ALL, WAKE_BLINK, WAKE_MOUSE = 1, 2, 3
local DEFAULT_SECONDS, MAX_SECONDS = 60, 3600
local SCAN_INTERVAL = 1
local units = {}
local hooked = {}
local useChattynator = false
local function Seconds()
return (MyForeverSuiteESDB and MyForeverSuiteESDB.chatHideSeconds) or DEFAULT_SECONDS
end
local function Enabled() return MyForeverSuiteESDB and MyForeverSuiteESDB.chatHide end
local function TimerMode() return MyForeverSuiteESDB and MyForeverSuiteESDB.chatHideMode == HIDE_TIMER end
local function Wake() return (MyForeverSuiteESDB and MyForeverSuiteESDB.chatWake) or WAKE_ALL end
local applying = false
local function TypingWakes()
return MyForeverSuiteESDB.chatShowWhileTyping ~= false
end
local function ActiveEditBox()
return ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
end
local function FadeOf(u, f)
if not TypingWakes() and f == ActiveEditBox() then return 1 end
return u.alpha
end
local function Apply(u)
applying = true
for _, f in ipairs(u.frames) do
f:SetAlpha(FadeOf(u, f) * u.base[f])
end
applying = false
end
local owner = {}
local alphaHooked = {}
local function HookAlpha(f)
if alphaHooked[f] then return end
alphaHooked[f] = true
hooksecurefunc(f, "SetAlpha", function(self, a)
local un = owner[self]
if applying or not un then return end
un.base[self] = a
applying = true
self:SetAlpha(a * FadeOf(un, self))
applying = false
end)
end
local function NewUnit(frames, over, editbox)
local u = { frames = frames, over = over, editbox = editbox, last = GetTime(), alpha = 1, base = {} }
for _, f in ipairs(frames) do
local a = f:GetAlpha()
u.base[f] = a > 0.05 and a or 1
end
return u
end
local function RemoveUnit(key)
local u = units[key]
if not u then return end
u.alpha = 1
Apply(u)
for _, f in ipairs(u.frames) do
if owner[f] == u then owner[f] = nil end
end
units[key] = nil
end
local debug = false
local lastReason, lastPrint = nil, 0
local ownPrint = false
local function Print(msg)
ownPrint = true
print(msg)
ownPrint = false
end
local function Reset(u, reason)
local now = GetTime()
u.last = now
u.manual = nil
if debug and (reason ~= lastReason or now - lastPrint >= 1) then
lastReason, lastPrint = reason, now
Print("ESF chat timer reset: " .. reason)
end
end
local function Poke(u, kind)
if not u or ownPrint then return end
if kind == "message" then
if Wake() == WAKE_ALL then Reset(u, "new message") end
elseif kind == "blink" then
if Wake() <= WAKE_BLINK then Reset(u, "tab blinking") end
end
end
local hideButtons = {}
local armed = true
local function HideButtonOver()
for _, b in pairs(hideButtons) do
if b:IsShown() and b:IsMouseOver() then return true end
end
return false
end
local function MouseFocus()
if GetMouseFoci then return (GetMouseFoci())[1] end
return GetMouseFocus and GetMouseFocus()
end
local function IsChatFrame(f)
return units[f] or owner[f] or f.esfHideButton
or f == _G.ChattynatorHyperlinkHandler or f == GeneralDockManager
end
local function MouseOnChat()
local f = MouseFocus()
if not f or f == WorldFrame then return true end
if f.IsForbidden and f:IsForbidden() then return false end
while f and f ~= UIParent do
if IsChatFrame(f) then return true end
f = f:GetParent()
end
return false
end
local function MouseOver(u)
local over = u.over()
if over == "typing" then return over end
if HideButtonOver() then return false end
if over and not MouseOnChat() then return false end
return armed and over
end
local lastActiveEditBox
local function KeepInputOpaque(box)
if useChattynator and box and box == ActiveEditBox() and not TypingWakes() and box:GetAlpha() < 1 then
applying = true
box:SetAlpha(1)
applying = false
end
end
local inputHooked = false
local function HookInputBox()
if inputHooked or not ChatFrame1EditBox then return end
inputHooked = true
hooksecurefunc(ChatFrame1EditBox, "SetAlpha", function(self)
if not applying then KeepInputOpaque(self) end
end)
end
-- The mouse and timer checks walk every chat element: ten times a second is enough, except right
-- when an input box opens or closes (then at once, so typing shows the chat without a lag).
local TICK = 0.1
local tickAcc = TICK
local function Tick(dt)
local active = ActiveEditBox()
tickAcc = tickAcc + dt
if active == lastActiveEditBox and tickAcc < TICK then return end
tickAcc = 0
if active ~= lastActiveEditBox then
lastActiveEditBox = active
for _, u in pairs(units) do Apply(u) end
KeepInputOpaque(active)
if debug and active then
C_Timer.After(0.2, function()
Print(("ESF chat: input box alpha %.2f, effective %.2f"):format(
active:GetAlpha(), active:GetEffectiveAlpha()))
end)
end
end
local now = GetTime()
local secs = Seconds()
local paused = MyForeverSuiteESDB.chatHideNoInstance and IsInInstance()
local anyOver = HideButtonOver()
for _, u in pairs(units) do
local target = 1
if not armed and u.over() then anyOver = true end
if u.manual or (Enabled() and TimerMode() and not paused) then
local over = MouseOver(u)
if over then
Reset(u, type(over) == "string" and over or "mouse over")
elseif u.editbox and u.editbox:IsShown() and TypingWakes() then
Reset(u, "edit box shown")
end
if u.manual or now - u.last >= secs then target = 0 end
else
u.last = now
end
if u.alpha ~= target then
u.alpha = target
Apply(u)
end
end
if not armed and not anyOver then armed = true end
end
local PLAYER_EVENTS = {
CHAT_MSG_SAY = true, CHAT_MSG_YELL = true, CHAT_MSG_WHISPER = true, CHAT_MSG_WHISPER_INFORM = true,
CHAT_MSG_BN_WHISPER = true, CHAT_MSG_BN_WHISPER_INFORM = true,
CHAT_MSG_PARTY = true, CHAT_MSG_PARTY_LEADER = true, CHAT_MSG_RAID = true, CHAT_MSG_RAID_LEADER = true,
CHAT_MSG_RAID_WARNING = true, CHAT_MSG_INSTANCE_CHAT = true, CHAT_MSG_INSTANCE_CHAT_LEADER = true,
CHAT_MSG_GUILD = true, CHAT_MSG_OFFICER = true, CHAT_MSG_CHANNEL = true,
}
local RECENT_MAX = 100
local recent = {}
local function RememberMessage(data)
local info = data.typeInfo or {}
recent[#recent + 1] = { data = data, player = PLAYER_EVENTS[info.event] or false, own = info.source == ADDON }
if #recent > RECENT_MAX then table.remove(recent, 1) end
end
local function FindMessage(text)
for i = #recent, 1, -1 do
if recent[i].data.text == text then return recent[i] end
end
end
local function IsSecret(v)
return issecretvalue and issecretvalue(v)
end
local function HookTabs(u)
local frame = u.frame
local tabs = frame.TabsBar and frame.TabsBar.Tabs
if not tabs then return end
for _, tab in ipairs(tabs) do
if not hooked[tab] and tab.SetFlashing then
hooked[tab] = true
hooksecurefunc(tab, "SetFlashing", function(_, state)
if state then Poke(units[frame], "blink") end
end)
end
end
end
local function AddChattynator(f)
local u = NewUnit({ f }, function()
return f:IsMouseOver() or (f.ButtonsBar and f.ButtonsBar:IsMouseOver())
end, f:GetID() == 1 and ChatFrame1EditBox or nil)
u.frame = f
units[f] = u
owner[f] = u
HookAlpha(f)
if not hooked[f] then
hooked[f] = true
hooksecurefunc(f.ScrollingMessages, "Render", function(self, newMessages)
local un = units[f]
if not un then return end
local top = self.visibleLines and self.visibleLines[1]
local text = top and top:GetText()
if IsSecret(text) then
if newMessages and not MyForeverSuiteESDB.chatHidePlayerOnly then Poke(un, "message") end
un.lastTop, un.lastText = top, nil
return
end
if newMessages and top and (top ~= un.lastTop or text ~= un.lastText) then
local m = FindMessage(text)
if not (m and m.own) and (not MyForeverSuiteESDB.chatHidePlayerOnly or (m and m.player)) then
Poke(un, "message")
end
end
un.lastTop, un.lastText = top, text
end)
hooksecurefunc(f.TabsBar, "RefreshTabs", function()
local un = units[f]
if un then HookTabs(un) end
end)
end
HookTabs(u)
end
local borderFixed = {}
local function FixChattynatorBorder(f)
local bg = f.background
if not bg or borderFixed[bg] or not bg.GetRegions then return end
borderFixed[bg] = true
local own = {}
for _, r in ipairs({ bg:GetRegions() }) do
local name = r:GetName()
if name then own[name] = r end
end
for _, r in ipairs({ bg:GetRegions() }) do
local points, wrong = {}, false
for i = 1, r:GetNumPoints() do
local point, rel, relPoint, x, y = r:GetPoint(i)
local relName = rel and rel.GetName and rel:GetName()
if relName and own[relName] and own[relName] ~= rel then
rel, wrong = own[relName], true
end
points[i] = { point, rel, relPoint, x, y }
end
if wrong then
r:ClearAllPoints()
for _, pt in ipairs(points) do r:SetPoint(unpack(pt)) end
end
end
end
local function ScanChattynator()
local handler = _G.ChattynatorHyperlinkHandler
if not handler then return end
local seen = {}
for _, f in ipairs({ handler:GetChildren() }) do
if f.ScrollingMessages and f.TabsBar and f.GetID and f:GetID() ~= 0 then
seen[f] = true
if not units[f] then AddChattynator(f) end
FixChattynatorBorder(f)
end
end
for key, u in pairs(units) do
if u.frame and not seen[key] then RemoveUnit(key) end
end
end
local EXTRA_FRAMES = {
"QuickJoinToastButton", "FriendsMicroButton", "ChatFrameMenuButton", "ChatFrameChannelButton",
"ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton",
}
local function EditBoxOf(cf)
return cf.editBox or _G[cf:GetName() .. "EditBox"]
end
local function AllChatFrames()
local list = {}
if CHAT_FRAMES then
for _, name in ipairs(CHAT_FRAMES) do
if _G[name] then list[#list + 1] = _G[name] end
end
else
for i = 1, NUM_CHAT_WINDOWS do
if _G["ChatFrame" .. i] then list[#list + 1] = _G["ChatFrame" .. i] end
end
end
return list
end
local function DesiredUnits()
local want = { native = {} }
local owned = {}
local function add(key, f)
if f and not owned[f] then
owned[f] = true
table.insert(want[key], f)
end
end
add("native", GeneralDockManager)
local docked = (FCFDock_GetChatFrames and GENERAL_CHAT_DOCK) and FCFDock_GetChatFrames(GENERAL_CHAT_DOCK) or { ChatFrame1 }
for _, cf in ipairs(docked) do
add("native", cf)
add("native", EditBoxOf(cf))
end
for _, name in ipairs(EXTRA_FRAMES) do
local f = _G[name]
if f and f:GetParent() == UIParent then add("native", f) end
end
for _, cf in ipairs(AllChatFrames()) do
if not owned[cf] and cf:IsShown() then
local key = "float:" .. cf:GetName()
want[key] = {}
add(key, cf)
local tab = _G[cf:GetName() .. "Tab"]
if tab and tab:GetParent() ~= GeneralDockManager then add(key, tab) end
add(key, EditBoxOf(cf))
end
end
return want
end
local function UnitOfChatFrame(cf)
if cf.isDocked or cf == ChatFrame1 then return units.native end
return units["float:" .. cf:GetName()]
end
-- <name>ButtonFrame looked up once per chat frame (no name .. "ButtonFrame" on every check).
local buttonFrames = setmetatable({}, { __mode = "k" })
local function buttonFrameOf(f, name)
local b = buttonFrames[f]
if b == nil then
b = _G[name .. "ButtonFrame"]
if b then buttonFrames[f] = b end
end
return b
end
local function NativeOver(u)
if TypingWakes() and ActiveEditBox() then return "typing" end
if u == units.native and GeneralDockManager:IsMouseOver() then return "mouse over tabs" end
for _, f in ipairs(u.frames) do
if f ~= GeneralDockManager and f:IsShown() then
local name = f:GetName() or "chat element"
if f:IsMouseOver() then return "mouse over " .. name end
local buttons = f.buttonFrame or buttonFrameOf(f, name)
if buttons and buttons:IsMouseOver() then return "mouse over " .. name .. "ButtonFrame" end
end
end
return false
end
local PLAYER_TYPES = {
SAY = true, YELL = true, WHISPER = true, WHISPER_INFORM = true,
BN_WHISPER = true, BN_WHISPER_INFORM = true,
PARTY = true, PARTY_LEADER = true, RAID = true, RAID_LEADER = true, RAID_WARNING = true,
INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true,
GUILD = true, OFFICER = true, CHANNEL = true,
}
local typeById = {}
local function IsPlayerChatType(id)
if not id then return false end
local t = typeById[id]
if not t and ChatTypeInfo then
for name, info in pairs(ChatTypeInfo) do
if type(info) == "table" and info.id then typeById[info.id] = name end
end
t = typeById[id]
end
return t and (PLAYER_TYPES[t] or strmatch(t, "^CHANNEL%d+$")) and true or false
end
local function HookChatFrame(cf)
if hooked[cf] then return end
hooked[cf] = true
hooksecurefunc(cf, "AddMessage", function(self, _, _, _, _, typeID)
if not self:IsShown() then return end
if MyForeverSuiteESDB.chatHidePlayerOnly and not IsPlayerChatType(typeID) then return end
Poke(UnitOfChatFrame(self), "message")
end)
end
local function ScanNative()
if not units.native then return end
local want = DesiredUnits()
local newOwner = {}
for key, frames in pairs(want) do
if not units[key] then
local u = NewUnit({}, nil, nil)
u.over = function() return NativeOver(u) end
units[key] = u
end
for _, f in ipairs(frames) do newOwner[f] = units[key] end
end
applying = true
for f, u in pairs(owner) do
if newOwner[f] ~= u then
f:SetAlpha(u.base[f])
u.base[f] = nil
owner[f] = nil
end
end
applying = false
for key, frames in pairs(want) do
local u = units[key]
for _, f in ipairs(frames) do
if not owner[f] then
local a = f:GetAlpha()
u.base[f] = a > 0.05 and a or 1
owner[f] = u
HookAlpha(f)
end
if f:IsObjectType("ScrollingMessageFrame") then HookChatFrame(f) end
end
u.frames = frames
Apply(u)
end
for key in pairs(units) do
if strfind(key, "^float:") and not want[key] then units[key] = nil end
end
end
local function SetupNative()
units.native = NewUnit({}, nil, not ChatEdit_GetActiveWindow and ChatFrame1EditBox or nil)
units.native.over = function() return NativeOver(units.native) end
ScanNative()
if FCF_StartAlertFlash then
hooksecurefunc("FCF_StartAlertFlash", function(cf)
Poke(cf and UnitOfChatFrame(cf) or units.native, "blink")
end)
end
end
local ICON = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\HideChat.tga"
local ICON_COLOR = { 0.925, 0.804, 0.063 }
local function HideAllNow()
for _, u in pairs(units) do u.manual = true end
armed = false
if debug then
lastReason = nil
Print("ESF chat: hide button clicked")
end
end
local BINDING = "MYFOREVERSUITE_HIDECHAT"
BINDING_NAME_MYFOREVERSUITE_HIDECHAT = "Hide Chat"
local function BoundKeyText()
local key = GetBindingKey(BINDING)
return key and GetBindingText(key)
end
local function ChatHidden()
for _, u in pairs(units) do
if u.manual or u.alpha < 0.5 then return true end
end
return false
end
function MyForeverSuite_ToggleHideChat()
if not Enabled() then return end
if ChatHidden() then
for _, u in pairs(units) do Reset(u, "key binding") end
else
HideAllNow()
end
end
local function NewHideButton(anchor)
local b = CreateFrame("Button", nil, anchor)
b.esfHideButton = true
local size = useChattynator and 12 or 16
if useChattynator then
b:SetSize(26, 28)
else
b:SetSize(32, 32)
end
b:SetNormalTexture("chatframe-button-up")
b:SetPushedTexture("chatframe-button-down")
if useChattynator then
b:SetHighlightTexture("chatframe-button-highlight")
else
b:SetHighlightTexture(130757, "ADD")
end
local icon = b:CreateTexture(nil, "OVERLAY")
icon:SetTexture(ICON)
icon:SetSize(size, size)
icon:SetPoint("CENTER")
icon:SetVertexColor(unpack(ICON_COLOR))
b:SetScript("OnMouseDown", function() icon:SetPoint("CENTER", 2, -2) end)
b:SetScript("OnMouseUp", function() icon:SetPoint("CENTER") end)
b:SetScript("OnClick", function(self)
if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
HideAllNow()
end)
local bar = anchor:GetParent()
local function BarScript(name)
local fn = useChattynator and bar and bar ~= UIParent and bar:GetScript(name)
if fn then fn(bar) end
end
b:SetScript("OnEnter", function(self)
if self:GetEffectiveAlpha() > 0.5 then
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
local key = BoundKeyText()
GameTooltip:SetText(WHITE_FONT_COLOR:WrapTextInColorCode("Hide Chat" .. (key and " (" .. key .. ")" or "")))
GameTooltip:Show()
end
BarScript("OnEnter")
end)
b:SetScript("OnLeave", function(self)
if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
BarScript("OnLeave")
end)
return b
end
local function ShowButtons()
return Enabled() and (not TimerMode() or MyForeverSuiteESDB.chatHideButton ~= false)
end
local function CreateMainHideButton()
local social = QuickJoinToastButton or FriendsMicroButton
local anchor = social or (useChattynator and ChattynatorHyperlinkHandler) or GeneralDockManager
local b = NewHideButton(anchor)
if social and useChattynator then
b:SetPoint("BOTTOM", social, "TOP", 0, 5)
elseif social then
b:SetPoint("LEFT", social, "RIGHT", 2, 0)
elseif useChattynator then
b:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 4)
else
b:SetPoint("BOTTOMRIGHT", anchor, "TOPLEFT", -2, 2)
end
hideButtons.main = b
end
local function UpdateHideButtons()
if useChattynator then
for key, u in pairs(units) do
local f = u.frame
local top = f and f:GetID() ~= 1 and f.ButtonsBar and f.ButtonsBar.SearchButton
if top and not hideButtons[f] then
local b = NewHideButton(top)
b:SetPoint("BOTTOM", top, "TOP", 0, 5)
hideButtons[f] = b
end
end
else
for key in pairs(units) do
local cf = strmatch(key, "^float:(.+)$") and _G[strmatch(key, "^float:(.+)$")]
local side = cf and (cf.buttonFrame or _G[cf:GetName() .. "ButtonFrame"])
if side and not hideButtons[cf] then
local b = NewHideButton(side)
b:SetPoint("BOTTOM", side, "TOP", 0, 2)
b.chatFrame = cf
hideButtons[cf] = b
end
end
end
for key, b in pairs(hideButtons) do
local show = ShowButtons()
if b.chatFrame then
show = show and units["float:" .. b.chatFrame:GetName()] ~= nil
end
b:SetShown(show)
end
end
local driver = CreateFrame("Frame")
local scanAcc = 0
local function start(self)
self:UnregisterEvent("PLAYER_LOGIN")
if _G.ChattynatorHyperlinkHandler then
useChattynator = true
if Chattynator and Chattynator.API and Chattynator.API.AddModifier then
Chattynator.API.AddModifier(RememberMessage)
end
ScanChattynator()
else
SetupNative()
end
if useChattynator then HookInputBox() end
CreateMainHideButton()
UpdateHideButtons()
self:SetScript("OnUpdate", function(_, dt)
scanAcc = scanAcc + dt
if scanAcc >= SCAN_INTERVAL then
scanAcc = 0
if useChattynator then ScanChattynator() else ScanNative() end
UpdateHideButtons()
end
Tick(dt)
end)
end
-- Turned on after login (the pack loads on demand): PLAYER_LOGIN has come and gone, start now.
if _G.IsLoggedIn and _G.IsLoggedIn() == true then
start(driver)
else
driver:RegisterEvent("PLAYER_LOGIN")
driver:SetScript("OnEvent", start)
end
local function SettingsChanged()
local now = GetTime()
for _, u in pairs(units) do
u.last = now
if not Enabled() then u.manual = nil end
end
if hideButtons.main then UpdateHideButtons() end
end
ESF.commands.testhide = function(rest)
if not (Enabled() and TimerMode()) then
Print("ESF: Hide Chat must be enabled and set to After Timer first")
return
end
local secs = tonumber(rest) or 3
local now = GetTime()
for _, u in pairs(units) do u.last = now - Seconds() + secs end
Print("ESF: chat hides in " .. secs .. " s (move the mouse away from the chat)")
end
ESF.commands.hidechat = function()
if not Enabled() then return end
for _, u in pairs(units) do
u.manual = true
u.alpha = 0
Apply(u)
end
end
ESF.commands.chatdebug = function()
debug = not debug
lastReason = nil
Print("ESF: chat debug " .. (debug and "on" or "off"))
end
table.insert(ESF.onLoad, function()
local old = MyForeverSuiteESDB.chatAutoHide
if old == nil or MyForeverSuiteESDB.chatHide ~= nil then return end
MyForeverSuiteESDB.chatHide = old ~= 1
MyForeverSuiteESDB.chatHideMode = HIDE_TIMER
MyForeverSuiteESDB.chatWake = ({ [2] = WAKE_ALL, [3] = WAKE_BLINK, [4] = WAKE_MOUSE })[old] or WAKE_ALL
MyForeverSuiteESDB.chatAutoHide = nil
end)
local enable = ESF:Module({
id = "HideChat", category = "chat", name = "Hide Chat", key = "chatHide",
desc = "Fades the chat out after a timer or on click",
note = "Fades the whole chat out: tabs, windows, buttons and the input box.",
onChange = SettingsChanged,
})
local hideMode = ESF:Dropdown({
key = "chatHideMode", label = "Hide", default = HIDE_TIMER, parent = enable,
enabledIf = Enabled, noRowTooltip = true,
options = {
{ HIDE_MANUAL, "Manually", "Only the hide button hides the chat." },
{ HIDE_TIMER, "After Timer", "Hides the chat after the seconds below without activity." },
},
onChange = SettingsChanged,
})
ESF:Slider({
key = "chatHideSeconds", label = "Seconds Until Hidden", default = DEFAULT_SECONDS,
min = 5, max = 600, step = 5, format = "%d s",
tooltip = "Seconds without activity until the chat hides, when hiding After Timer.",
})
local wake = ESF:Dropdown({
key = "chatWake", label = "Wake Up", default = WAKE_ALL, parent = enable,
enabledIf = Enabled, noRowTooltip = true,
options = {
{ WAKE_ALL, "Mouse Over, Blinking or New Message", "New messages in the selected tab also restart the timer." },
{ WAKE_BLINK, "Mouse Over or Blinking" },
{ WAKE_MOUSE, "Mouse Over Only" },
},
onChange = SettingsChanged,
})
ESF:Checkbox({
key = "chatHidePlayerOnly", label = "Only Player Messages", default = false, parent = wake,
tooltip = "Only messages written by players wake the chat. Loot, XP, emotes and system messages are ignored.",
enabledIf = function() return Enabled() and Wake() == WAKE_ALL end,
})
ESF:Checkbox({
key = "chatHideNoInstance", label = "Never Auto-Hide in Instances", default = false, parent = enable,
tooltip = "The timer does not hide the chat in dungeons, raids, battlegrounds and arenas. The hide button still works.",
enabledIf = function() return Enabled() and TimerMode() end,
})
ESF:Checkbox({
key = "chatHideButton", label = "Show Hide Button", default = true, parent = enable,
tooltip = "A button on each chat window that fades the chat out instantly. Always shown when hiding manually.",
enabledIf = function() return Enabled() and TimerMode() end,
onChange = function() if hideButtons.main then UpdateHideButtons() end end,
})
local bindingWatcher = CreateFrame("Frame")
bindingWatcher:RegisterEvent("UPDATE_BINDINGS")
bindingWatcher:SetScript("OnEvent", function()
if ESF.RefreshSettings then ESF:RefreshSettings() end
end)
ESF:Checkbox({
key = "chatShowWhileTyping", label = "Show Chat While Typing", default = true, parent = enable,
tooltip = "Pressing Enter brings the chat back. Off: only the input box appears.",
enabledIf = Enabled,
onChange = function() for _, u in pairs(units) do Apply(u) end end,
})
ESF:Custom({
label = "Keybind", parent = enable,
tooltip = "A key that fades the chat out, or brings it back while hidden. Click to open the keybindings (AddOns, ExtraSausage).",
enabledIf = Enabled,
create = function(row)
local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
btn:SetSize(200, 22)
btn:SetPoint("LEFT", row, "CENTER", -80, 0)
btn:SetScript("OnClick", function()
ESF:OpenKeybindings()
end)
return btn
end,
update = function(btn, on)
btn:SetText(BoundKeyText() or "Not Bound")
btn:SetEnabled(on)
end,
})
table.insert(ESF.onLoad, function()
if MyForeverSuiteESDB.chatHideSeconds == nil then MyForeverSuiteESDB.chatHideSeconds = DEFAULT_SECONDS end
end)
