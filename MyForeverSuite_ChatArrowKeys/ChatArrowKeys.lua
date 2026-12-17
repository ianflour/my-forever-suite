local _, ns = ...
local ipairs, setmetatable, remove = ipairs, setmetatable, table.remove
local IsAltKeyDown = IsAltKeyDown
local L = ns.L
local Chat = ns.Chat
local module = ns.NewModule("ChatArrowKeys", L.CHATARROWKEYS_DESC, {
enabled = false,
})
module.title = L.CHATARROWKEYS_TITLE
module.category = "chat"
module.added = "1.5.0"
local LINES = 32
local modes = setmetatable({}, { __mode = "k" })
local sent = setmetatable({}, { __mode = "k" })
local place = setmetatable({}, { __mode = "k" })
local function editBoxOf(frame)
return frame.editBox or _G[(frame:GetName() or "") .. "EditBox"]
end
local function listOpen(box)
local theirs = _G["EditBoxAutoCompleteBox"]
if AutoCompleteBox and AutoCompleteBox.parent == box and AutoCompleteBox:IsShown() then
return true
end
return theirs ~= nil and theirs.parent == box and theirs:IsShown() and true or false
end
local function onHistoryLine(box, text)
if not ns.IsText(text) or text == "" then
return
end
local lines = sent[box]
if not lines then
lines = {}
sent[box] = lines
end
if lines[#lines] ~= text then
lines[#lines + 1] = text
if #lines > LINES then
remove(lines, 1)
end
end
place[box] = nil
end
local function onArrow(box, key)
local lines = sent[box]
if not lines or IsAltKeyDown() or listOpen(box) then
return
end
local back = place[box] or 0
if key == "UP" then
back = back + 1
elseif key == "DOWN" then
back = back - 1
else
return
end
if back < 0 or back > #lines then
return
end
place[box] = back
box:SetText(back == 0 and "" or lines[#lines + 1 - back])
end
local function onFocusGained(box)
place[box] = nil
end
local function apply(frame)
local box = editBoxOf(frame)
if not (box and box.SetAltArrowKeyMode and box.GetAltArrowKeyMode) then
return
end
if module.enabled then
if modes[box] == nil then
modes[box] = box:GetAltArrowKeyMode() and true or false
module:Hook(box, "AddHistoryLine", onHistoryLine)
module:HookScript(box, "OnArrowPressed", onArrow)
module:HookScript(box, "OnEditFocusGained", onFocusGained)
box:SetAltArrowKeyMode(false)
end
elseif modes[box] ~= nil then
box:SetAltArrowKeyMode(modes[box])
modes[box] = nil
end
end
function module:IsAvailable()
local box = ChatFrame1 and editBoxOf(ChatFrame1)
return box ~= nil and box.SetAltArrowKeyMode ~= nil
end
function module:OnEnable()
Chat.EachWindow(self, apply)
end
function module:OnDisable()
for _, frame in ipairs(Chat.Frames()) do
apply(frame)
end
end
