local _, ns = ...
local concat, ipairs, pairs, pcall, type, wipe = table.concat, ipairs, pairs, pcall, type, wipe
local CreateFrame, IsControlKeyDown = CreateFrame, IsControlKeyDown
local L = ns.L
local Frames = ns.Frames
local module = ns.NewModule("ChatTweaks", L.CHATTWEAKS_DESC, {
enabled = false,
hideButtons = true,
hideSocial = false,
hideCombatLog = false,
unclamp = false,
editBoxTop = false,
noFade = false,
copyChat = true,
history = false,
historyLines = 100,
noChatLog = false,
saved = {},
layout = {},
})
module.title = L.CHATTWEAKS_TITLE
module.category = "chat"
module.added = "1.12.0"
module.perCharacter = { saved = true }
local LOOK, USE = L.CHATTWEAKS_SECTION_LOOK, L.CHATTWEAKS_SECTION_USE
module.options = {
{ key = "hideButtons", name = L.CHATTWEAKS_HIDE_BUTTONS, description = L.CHATTWEAKS_HIDE_BUTTONS_DESC,
section = LOOK },
{ key = "hideSocial", name = L.CHATTWEAKS_HIDE_SOCIAL, description = L.CHATTWEAKS_HIDE_SOCIAL_DESC,
section = LOOK },
{ key = "hideCombatLog", name = L.CHATTWEAKS_HIDE_COMBAT_LOG, description = L.CHATTWEAKS_HIDE_COMBAT_LOG_DESC,
section = LOOK },
{ key = "editBoxTop", name = L.CHATTWEAKS_EDITBOX_TOP, description = L.CHATTWEAKS_EDITBOX_TOP_DESC,
section = LOOK },
{ key = "unclamp", name = L.CHATTWEAKS_UNCLAMP, description = L.CHATTWEAKS_UNCLAMP_DESC, section = LOOK },
{ key = "noFade", name = L.CHATTWEAKS_NO_FADE, description = L.CHATTWEAKS_NO_FADE_DESC, section = USE },
{ key = "copyChat", name = L.CHATTWEAKS_COPY, description = L.CHATTWEAKS_COPY_DESC, section = USE },
{ key = "history", name = L.CHATTWEAKS_HISTORY, description = L.CHATTWEAKS_HISTORY_DESC, section = USE },
{ key = "historyLines", name = L.CHATTWEAKS_HISTORY_LINES, description = L.CHATTWEAKS_HISTORY_LINES_DESC,
section = USE, requires = "history", min = 20, max = 500, step = 20 },
{ key = "noChatLog", name = L.CHATTWEAKS_NO_LOG, description = L.CHATTWEAKS_NO_LOG_DESC, section = USE, added = "1.27.0" },
}
local hidden = CreateFrame("Frame")
hidden:Hide()
local function chatFrames()
local list = {}
for _, name in ipairs(type(CHAT_FRAMES) == "table" and CHAT_FRAMES or {}) do
local frame = _G[name]
if frame then
list[#list + 1] = frame
end
end
if #list == 0 then
for i = 1, NUM_CHAT_WINDOWS or 10 do
local frame = _G["ChatFrame" .. i]
if frame then
list[#list + 1] = frame
end
end
end
return list
end
-- Moving Blizzard's buttons under a hidden parent, and back ------------------
local parked = {}
local function park(frame, hide)
if not frame then
return
end
if hide and not parked[frame] then
parked[frame] = frame:GetParent()
frame:SetParent(hidden)
elseif not hide and parked[frame] then
frame:SetParent(parked[frame])
parked[frame] = nil
end
end
local function buttonFrames()
local list = { ChatFrameMenuButton, ChatFrameChannelButton, ChatFrameToggleVoiceDeafenButton,
ChatFrameToggleVoiceMuteButton, TextToSpeechButtonFrame }
for _, frame in ipairs(chatFrames()) do
list[#list + 1] = frame.buttonFrame or _G[frame:GetName() .. "ButtonFrame"]
end
return list
end
local function combatLogTab()
local log = ChatFrame2
if log and log.isCombatLog ~= false and _G.ChatFrame2Tab then
return ChatFrame2Tab
end
end
-- Edit box at the top ---------------------------------------------------------
local editPoints = {}
local function placeEditBox(frame, top)
local box = frame.editBox or _G[frame:GetName() .. "EditBox"]
if not box then
return
end
if top then
editPoints[box] = editPoints[box] or Frames.GetPoints(box)
box:ClearAllPoints()
box:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -5, 26)
box:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 5, 26)
elseif editPoints[box] then
Frames.SetPoints(box, editPoints[box])
editPoints[box] = nil
end
end
local function applyFrame(frame)
local db, on = module.db, module.enabled
placeEditBox(frame, on and db.editBoxTop)
if frame.SetClampedToScreen then
local free = on and db.unclamp
frame:SetClampedToScreen(not free)
if free and frame.SetClampRectInsets then
frame:SetClampRectInsets(0, 0, 0, 0)
end
end
if frame.SetFading then
frame:SetFading(not (on and db.noFade))
end
end
local function apply()
local db, on = module.db, module.enabled
for _, frame in ipairs(buttonFrames()) do
park(frame, on and db.hideButtons)
end
park(QuickJoinToastButton, on and db.hideSocial)
local logTab = combatLogTab()
if logTab then
logTab:SetAlpha(on and db.hideCombatLog and 0 or 1)
logTab:EnableMouse(not (on and db.hideCombatLog))
end
for _, frame in ipairs(chatFrames()) do
applyFrame(frame)
end
if on and db.noChatLog then
module.stopChatLog()
wipe(db.saved)
end
end
-- Copy window -----------------------------------------------------------------
local window
local function newWindow()
local f = Frames.PortraitWindow("MyForeverSuiteChatCopy", L.CHATTWEAKS_COPY_TITLE, {
width = 560, height = 420, resize = { 320, 200, 1400, 1100 }, strata = "HIGH",
layout = function()
return module.db.layout
end,
})
local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -62)
scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 12)
local box = CreateFrame("EditBox", nil, scroll)
box:SetMultiLine(true)
box:SetAutoFocus(false)
box:SetFontObject(ChatFontNormal)
box:SetWidth(500)
box:SetScript("OnEscapePressed", function()
f:Hide()
end)
box:SetScript("OnTextChanged", function(self, user)
if user then
self:SetText(self.shown or "")
end
end)
scroll:SetScrollChild(box)
scroll:SetScript("OnSizeChanged", function(_, width)
box:SetWidth(width)
end)
f.box, f.scroll = box, scroll
return f
end
local function messages(frame)
local lines = {}
local count = frame.GetNumMessages and frame:GetNumMessages()
for i = 1, ns.IsNumber(count) and count or 0 do
local ok, text, r, g, b = pcall(frame.GetMessageInfo, frame, i)
if ok and ns.IsText(text) then
lines[#lines + 1] = { text = text, r = r, g = g, b = b }
end
end
return lines
end
module.messages = messages
local function openCopy(frame)
window = window or newWindow()
local lines = {}
for i, line in ipairs(messages(frame)) do
lines[i] = line.text
end
local text = concat(lines, "\n")
window.box.shown = text
window.box:SetText(text)
window:Show()
window.box:SetFocus()
window.box:HighlightText()
C_Timer.After(0, function()
window.scroll:SetVerticalScroll(window.scroll:GetVerticalScrollRange())
end)
end
module.openCopy = openCopy
local function hookTab(frame)
local tab = _G[frame:GetName() .. "Tab"]
if tab then
module:HookScript(tab, "OnClick", function()
if module.db.copyChat and IsControlKeyDown() then
openCopy(frame)
end
end)
end
end
-- History ---------------------------------------------------------------------
local restored = false
local function saveHistory()
if not module.db.history or module.db.noChatLog then
wipe(module.db.saved)
return
end
local saved = module.db.saved
wipe(saved)
for index = 1, NUM_CHAT_WINDOWS or 10 do
local frame = _G["ChatFrame" .. index]
if frame and index ~= 2 then
local lines = messages(frame)
local keep = module.db.historyLines
local list = {}
for i = ((#lines - keep) > 0 and (#lines - keep) or 0) + 1, #lines do
local line = lines[i]
list[#list + 1] = { line.text, line.r, line.g, line.b }
end
saved[index] = list
end
end
end
module.saveHistory = saveHistory
local function restoreHistory()
if restored or not module.db.history or module.db.noChatLog then
return
end
restored = true
for index, list in pairs(module.db.saved) do
local frame = _G["ChatFrame" .. index]
if frame and type(list) == "table" and #list > 0 then
for _, line in ipairs(list) do
if type(line[1]) == "string" then
frame:AddMessage(line[1], line[2], line[3], line[4])
end
end
frame:AddMessage(L.CHATTWEAKS_HISTORY_END, 0.6, 0.6, 0.6)
end
end
end
module.restoreHistory = restoreHistory
-- No chat log: the game's /chatlog file (Logs\\WoWChatLog.txt) stays off, even if something turns it on.
function module.stopChatLog()
local C = _G.C_ChatInfo
local logging = C and C.IsLoggingChat and C.IsLoggingChat()
if ns.IsReadable(logging) and logging and _G.LoggingChat then
pcall(_G.LoggingChat, false)
end
end
-- Module ----------------------------------------------------------------------
local function onTemporary(frame)
if frame then
applyFrame(frame)
hookTab(frame)
end
end
function module:OnEnable()
for _, frame in ipairs(chatFrames()) do
hookTab(frame)
end
self:Hook("FCF_OpenTemporaryWindow", function()
for _, frame in ipairs(chatFrames()) do
onTemporary(frame)
end
end)
self:Hook("FCF_DockUpdate", apply)
self:On("PLAYER_LOGOUT", saveHistory)
self:On("PLAYER_ENTERING_WORLD", apply)
self:Hook("LoggingChat", function(on)
if on and module.enabled and module.db.noChatLog then
module.stopChatLog()
end
end)
apply()
restoreHistory()
end
module.OnDisable = apply
module.OnOptionChanged = apply
