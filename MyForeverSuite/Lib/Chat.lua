local _, ns = ...
local _G, ipairs, type, tonumber, gsub, format = _G, ipairs, type, tonumber, string.gsub, string.format
local select, pairs, next = select, pairs, next
local setmetatable, CreateFrame, UIParent, hooksecurefunc = setmetatable, CreateFrame, UIParent, hooksecurefunc
local byte, find, match, sub = string.byte, string.find, string.match, string.sub
local min, max, concat = math.min, math.max, table.concat
local Chat = {}
ns.Chat = Chat
function Chat.Frames(numbered)
local frames, seen = {}, {}
local function add(frame)
if type(frame) == "table" and not seen[frame] then
seen[frame] = true
frames[#frames + 1] = frame
end
end
for i = 1, NUM_CHAT_WINDOWS or 10 do
add(_G["ChatFrame" .. i])
end
if not numbered and type(CHAT_FRAMES) == "table" then
for _, name in ipairs(CHAT_FRAMES) do
add(_G[name])
end
end
return frames
end
local eachWindow = setmetatable({}, { __mode = "k" })
function Chat.EachWindow(module, fn)
local function all()
for _, frame in ipairs(Chat.Frames()) do
fn(frame)
end
end
all()
module:On("UPDATE_CHAT_WINDOWS", all)
module:On("UPDATE_FLOATING_CHAT_WINDOWS", all)
local hooked = eachWindow[module] ~= nil
eachWindow[module] = fn
if not hooked then
module:Hook("FCF_OpenTemporaryWindow", function()
local current = eachWindow[module]
for _, frame in ipairs(Chat.Frames()) do
current(frame)
end
end)
end
end
local TOOLTIP_LINKS = {
item = true, spell = true, enchant = true, quest = true, achievement = true, talent = true,
currency = true, instancelock = true,
}
function Chat.HasTooltip(link)
if not ns.IsText(link, true) then
return false
end
local kind = match(link, "^([^:]+):")
return kind ~= nil and TOOLTIP_LINKS[kind] == true
end
local fadeFns = setmetatable({}, { __mode = "k" })
local fades = setmetatable({}, { __mode = "k" })
local fadeDriver
function Chat.FadeStep(value, goal, elapsed, fadeIn, fadeOut)
if goal > value then
return fadeIn > 0 and min(value + elapsed / fadeIn, goal) or goal
elseif goal < value then
return fadeOut > 0 and max(value - elapsed / fadeOut, goal) or goal
end
return value
end
local function fadeState(frame)
local state = fades[frame]
if not state then
local now = frame.hasBeenFaded and 1 or 0
state = { value = now, goal = now }
fades[frame] = state
end
return state
end
local function fadeNotify(frame, value)
for module, fn in pairs(fadeFns) do
if module.enabled then
fn(frame, value)
end
end
end
local function fadeUpdate(self, elapsed)
local fadeIn, fadeOut = 0, 0
local running = false
for frame, state in pairs(fades) do
if state.value ~= state.goal then
state.value = Chat.FadeStep(state.value, state.goal, elapsed, fadeIn, fadeOut)
fadeNotify(frame, state.value)
running = running or state.value ~= state.goal
end
end
if not running then
self:Hide()
end
end
local function fadeTo(frame, goal)
local state = fadeState(frame)
state.goal = goal
if state.value ~= goal then
fadeDriver:Show()
end
end
local function onFadeIn(frame)
fadeTo(frame, 1)
end
local function onFadeOut(frame)
fadeTo(frame, 0)
end
function Chat.FadeAmount(frame)
return fadeState(frame).value
end
function Chat.OnFade(module, fn)
if not fadeDriver then
fadeDriver = CreateFrame("Frame")
fadeDriver:Hide()
fadeDriver:SetScript("OnUpdate", fadeUpdate)
end
local following = false
for other in pairs(fadeFns) do
following = following or (other ~= module and other.enabled == true)
end
if not following then
for frame in pairs(fades) do
fades[frame] = nil
end
end
fadeFns[module] = fn
module:Hook("FCF_FadeInChatFrame", onFadeIn)
module:Hook("FCF_FadeOutChatFrame", onFadeOut)
end
local readers = setmetatable({}, { __mode = "k" })
function Chat.OnMessage(module, fn, each)
local hook = readers[fn]
if not hook then
hook = function(frame, text)
if ns.IsText(text) then
fn(frame, text)
end
end
readers[fn] = hook
end
Chat.EachWindow(module, function(frame)
module:Hook(frame, "AddMessage", hook)
if each then
each(frame)
end
end)
end
function Chat.Transform(frame, test, rewrite)
if not frame.TransformMessages then
return
end
frame:TransformMessages(function(message)
return ns.IsText(message) and test(message)
end, function(message, ...)
return rewrite(message), ...
end)
end
function Chat.TimestampPattern(stampFormat)
local pieces, i = { "^" }, 1
while i <= #stampFormat do
local c = sub(stampFormat, i, i)
local spec = c == "%" and sub(stampFormat, i + 1, i + 1) or ""
if spec == "p" then
pieces[#pieces + 1] = "[^%s%d]+"
i = i + 2
elseif spec == "%" then
pieces[#pieces + 1] = "%%"
i = i + 2
elseif spec ~= "" then
pieces[#pieces + 1] = "%d+"
i = i + 2
else
pieces[#pieces + 1] = find(c, "[%^%$%(%)%%%.%[%]%*%+%-%?]") and "%" .. c or c
i = i + 1
end
end
return concat(pieces)
end
function Chat.TimestampFormat()
local util, stampFormat = _G.ChatFrameUtil, nil
if util and util.GetTimestampFormat then
stampFormat = util.GetTimestampFormat()
else
stampFormat = _G.CHAT_TIMESTAMP_FORMAT
end
if type(stampFormat) == "string" and stampFormat ~= "" then
return stampFormat
end
end
function Chat.Stamp()
local stampFormat = Chat.TimestampFormat()
if not stampFormat then
return ""
end
local util = _G.TimeUtil
local betterDate = util and util.BetterDate or _G.BetterDate
if betterDate then
return betterDate(stampFormat, _G.time())
end
return _G.date(stampFormat, _G.time())
end
local PIPE, LOWER_C, LOWER_R = 124, 99, 114
local hexCode = ns.Colors.Code
local function namedCode(name)
local quality = tonumber(match(name, "^IQ(%d+)$"))
local color
if quality then
color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
else
color = _G[name]
end
if type(color) ~= "table" then
return nil
end
local r, g, b = color.r, color.g, color.b
if type(r) == "number" and type(g) == "number" and type(b) == "number" then
return hexCode(r, g, b)
end
end
function Chat.Colored(text, r, g, b)
text = gsub(text, "|H[^|]*|h(.-)|h", "%1")
text = gsub(text, "|T[^|]*|t", "")
text = gsub(text, "|A[^|]*|a", "")
text = gsub(text, "(|+)cn([^:|]*):", function(pipes, name)
local code = #pipes % 2 == 1 and namedCode(name)
if code then
return sub(pipes, 2) .. code
end
end)
if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
return text
end
local color = hexCode(r, g, b)
text = gsub(text, "(|+)([cr])", function(pipes, letter)
if #pipes % 2 == 1 then
local escaped = sub(pipes, 2)
if letter == "r" then
return escaped .. "|r" .. color
end
return escaped .. "|r|c"
end
end)
return color .. text .. "|r"
end
local function codeLength(text, i)
if byte(text, i) ~= PIPE then
return nil
end
local nextByte = byte(text, i + 1)
if nextByte == LOWER_R then
return 2
elseif nextByte == LOWER_C then
local _, last = find(text, "^|c%x%x%x%x%x%x%x%x", i)
if not last then
_, last = find(text, "^|cn[^:|]*:", i)
end
return last and last - i + 1
end
end
local function walk(text, rawStop, shownStop, pieces)
local length = #text
local i, shown = 1, 0
while i <= length and not (rawStop and i > rawStop) and not (shownStop and shown >= shownStop) do
local pipe = find(text, "|", i, true) or length + 1
if pipe > i then
local run = pipe - i
if rawStop then
run = min(run, rawStop - i + 1)
end
if shownStop then
run = min(run, shownStop - shown)
end
if pieces then
pieces[#pieces + 1] = sub(text, i, i + run - 1)
end
i, shown = i + run, shown + run
else
local code = codeLength(text, i)
if code then
i = i + code
else
if pieces then
pieces[#pieces + 1] = "|"
end
i, shown = i + (byte(text, i + 1) == PIPE and 2 or 1), shown + 1
end
end
end
return i - 1, shown
end
function Chat.Uncolor(text)
local pieces = {}
walk(text, nil, nil, pieces)
return concat(pieces)
end
function Chat.PlainOffset(text, offset)
local _, shown = walk(text, offset)
return shown
end
function Chat.ColoredOffset(text, offset)
return (walk(text, nil, offset))
end
local function filterApi(utilName, globalName)
local util = _G.ChatFrameUtil
if type(util) == "table" and type(util[utilName]) == "function" then
return util[utilName]
end
local legacy = _G[globalName]
if type(legacy) == "function" then
return legacy
end
end
function Chat.HarmlessRefusal(stack)
if not (ns.IsText(stack) and find(stack, "Blizzard_GamepadSmartNavigation", 1, true)) then
return false
end
return find(stack, "Blizzard_Settings", 1, true) ~= nil
or find(stack, "Blizzard_CategoryList.lua", 1, true) ~= nil or not ns.Gamepad.On()
end
local quieted = false
function Chat.QuietRefusals()
local util = _G.ChatFrameUtil
if quieted or not (util and util.AddSystemMessage and _G.hooksecurefunc and _G.debugstack) then
return
end
quieted = true
_G.hooksecurefunc(util, "AddSystemMessage", function(message)
local line, frame = _G.INTERFACE_ACTION_BLOCKED, _G.DEFAULT_CHAT_FRAME
if not (line and frame and frame.RemoveMessagesByPredicate and ns.IsText(message) and message == line) then
return
end
if Chat.HarmlessRefusal(_G.debugstack(2)) then
frame:RemoveMessagesByPredicate(function(text)
return ns.IsText(text) and text == line
end)
end
end)
end
function Chat.AddFilter(event, fn)
local add = filterApi("AddMessageEventFilter", "ChatFrame_AddMessageEventFilter")
if not add then
return false
end
add(event, fn)
return true
end
function Chat.RemoveFilter(event, fn)
local remove = filterApi("RemoveMessageEventFilter", "ChatFrame_RemoveMessageEventFilter")
if remove then
remove(event, fn)
end
end
local stampPatterns = {}
function Chat.LinePatterns(names)
local patterns = {}
for _, name in ipairs(names) do
local text = _G[name]
if type(text) == "string" and text ~= "" then
patterns[#patterns + 1] = "^" .. ns.Text.FormatPattern(text, true) .. "$"
end
end
return patterns
end
function Chat.MatchLine(text, patterns)
if not ns.IsText(text, true) then
return nil
end
local stampFormat = Chat.TimestampFormat()
if stampFormat then
local stamp = stampPatterns[stampFormat]
if not stamp then
stamp = Chat.TimestampPattern(stampFormat)
stampPatterns[stampFormat] = stamp
end
text = gsub(text, stamp, "", 1)
end
for _, pattern in ipairs(patterns) do
local found = { match(text, pattern) }
if found[1] then
return found
end
end
end
Chat.MARGIN = { left = -2, bottom = -6 }
local SIDES = { left = 1, right = 2, top = 3, bottom = 4 }
local margins = {}
local theirs = {}
local marginsHooked
local function applyMargins()
local frame = _G.ChatFrame1
if not (next(margins) and frame and frame.GetClampRectInsets and frame.SetClampRectInsets) then
return
end
local insets = { frame:GetClampRectInsets() }
local changed = false
for side, value in pairs(margins) do
local i = SIDES[side]
if insets[i] ~= value then
theirs[side] = insets[i]
insets[i] = value
changed = true
end
end
if changed then
frame:SetClampRectInsets(insets[1], insets[2], insets[3], insets[4])
end
end
function Chat.SetMargin(side, value)
local frame = _G.ChatFrame1
if not (SIDES[side] and frame and frame.GetClampRectInsets and frame.SetClampRectInsets) then
return
end
if value ~= nil then
margins[side] = value
if not marginsHooked and hooksecurefunc and frame.UpdateClampOffsets then
marginsHooked = true
hooksecurefunc(frame, "UpdateClampOffsets", applyMargins)
end
applyMargins()
return
end
local ours, was = margins[side], theirs[side]
margins[side], theirs[side] = nil, nil
if ours ~= nil and was ~= nil then
local insets = { frame:GetClampRectInsets() }
if insets[SIDES[side]] == ours then
insets[SIDES[side]] = was
frame:SetClampRectInsets(insets[1], insets[2], insets[3], insets[4])
end
end
end
local column = {}
local laying
local ours = setmetatable({}, { __mode = "k" })
local folded = {}
local function host()
local anchor = Chat.Anchor()
local parent = anchor and anchor:GetParent()
if parent then
return parent
end
local frame = _G.ChatFrame1
return frame and (frame.buttonFrame or frame.ButtonFrame) or UIParent
end
function Chat.FrontTab()
local dock, main = _G["GENERAL_CHAT_DOCK"], _G.ChatFrame1
local front = dock and dock.selected
if front and main and front ~= main and front.isDocked and front.buttonFrame then
return front
end
return nil
end
function Chat.NewButton(texture, onClick, title, text)
local b = CreateFrame("Button", nil, host())
ours[b] = format("|T%s:16:16|t %s", texture, title)
local template = Chat.Anchor()
b:SetSize(template and template:GetWidth() or 32, template and template:GetHeight() or 32)
b:SetNormalAtlas("chatframe-button-up")
b:SetPushedAtlas("chatframe-button-down")
b:SetHighlightAtlas("chatframe-button-highlight")
local icon = b:CreateTexture(nil, "OVERLAY")
icon:SetTexture(texture)
icon:SetSize(16, 16)
icon:SetPoint("CENTER")
b.icon = icon
b:SetScript("OnMouseDown", function()
icon:SetPoint("CENTER", 1, -1)
end)
b:SetScript("OnMouseUp", function()
icon:SetPoint("CENTER", 0, 0)
end)
b:SetScript("OnClick", onClick)
b:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(title)
GameTooltip:AddLine(text, 1, 1, 1, true)
GameTooltip:Show()
end)
b:SetScript("OnLeave", GameTooltip_Hide)
return b
end
function Chat.Anchor()
return _G.ChatFrameChannelButton or _G.ChatFrameMenuButton
end
function Chat.ButtonsHidden()
local anchor = Chat.Anchor()
if anchor and anchor:IsShown() and Chat.FrontTab() then
return false
end
return not (anchor and anchor:IsVisible())
end
function Chat.Folded(key)
return folded[key] ~= nil
end
function Chat.HiddenNotice(key, text, description, shown)
return {
{
text = text, description = description,
shown = function()
return (not shown or shown()) and Chat.ButtonsHidden() and not ns.Gamepad.On()
end,
},
ns.Gamepad.HidesNotice(),
{
text = ns.L.CHAT_BUTTON_FOLDED, description = ns.L.CHAT_BUTTON_FOLDED_DESC,
shown = function()
return (not shown or shown()) and not Chat.ButtonsHidden() and Chat.Folded(key)
end,
},
}
end
local voiceHooked
local function top()
local mute, deafen = _G.ChatFrameToggleVoiceMuteButton, _G.ChatFrameToggleVoiceDeafenButton
if not voiceHooked then
voiceHooked = true
for _, button in ipairs({ deafen or false, mute or false }) do
if button and button.HookScript then
button:HookScript("OnShow", Chat.Layout)
button:HookScript("OnHide", Chat.Layout)
end
end
end
if mute and mute:IsShown() then
return mute
elseif deafen and deafen:IsShown() then
return deafen
end
return Chat.Anchor()
end
local function lowest(above)
local menu = _G.ChatFrameMenuButton
if not (menu and menu:IsShown()) then
return nil
end
local menuTop, menuLeft, menuRight = menu:GetTop(), menu:GetLeft(), menu:GetRight()
local aboveBottom, aboveLeft, aboveRight = above:GetBottom(), above:GetLeft(), above:GetRight()
if not (menuTop and menuLeft and menuRight and aboveBottom and aboveLeft and aboveRight) then
return nil
end
local scale, aboveScale = menu:GetEffectiveScale(), above:GetEffectiveScale()
menuTop = menuTop * scale
if menuTop > aboveBottom * aboveScale or menuLeft * scale >= aboveRight * aboveScale
or menuRight * scale <= aboveLeft * aboveScale then
return nil
end
return menuTop
end
local function show(button, shown)
button:SetAlpha(shown and 1 or 0)
button:EnableMouse(shown)
end
local again
local function layoutAgain()
again = nil
Chat.Layout()
end
local function onResize()
Chat.Layout()
if not again and C_Timer then
again = true
C_Timer.After(0, layoutAgain)
end
end
local watched = setmetatable({}, { __mode = "k" })
local function watch(frame, ...)
if frame and not watched[frame] and frame.HookScript then
watched[frame] = true
for i = 1, select("#", ...) do
frame:HookScript((select(i, ...)), onResize)
end
end
end
local badges = {}
local menuBadge
local function updateMenuBadge()
local total = 0
for key, count in pairs(badges) do
if folded[key] then
total = total + count
end
end
local menu = _G.ChatFrameMenuButton
if total == 0 or not menu then
if menuBadge then
menuBadge:Hide()
end
return
end
if not menuBadge then
menuBadge = CreateFrame("Frame", nil, menu)
menuBadge:SetAllPoints()
menuBadge:SetFrameLevel(menu:GetFrameLevel() + 2)
local glow = menuBadge:CreateTexture(nil, "OVERLAY")
glow:SetAllPoints()
glow:SetAtlas("chatframe-button-highlight")
glow:SetBlendMode("ADD")
menuBadge.count = menuBadge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
menuBadge.count:SetPoint("BOTTOMRIGHT", 0, 0)
end
menuBadge.count:SetText(total)
menuBadge:Show()
end
function Chat.SetBadge(key, count)
badges[key] = count and count > 0 and count or nil
updateMenuBadge()
end
local function addFolded(_, root)
local any = false
for _, entry in ipairs(column) do
if folded[entry.key] then
if not any then
any = true
root:CreateDivider()
end
local button = entry.button
local label = entry.label or entry.key
if badges[entry.key] then
label = format("%s |cffffd200(%d)|r", label, badges[entry.key])
end
root:CreateButton(label, function()
button:Click()
end)
end
end
end
local menuAdded
local function addToMenu()
if not menuAdded and Menu and Menu.ModifyMenu then
menuAdded = true
Menu.ModifyMenu("MENU_CHAT_SHORTCUTS", addFolded)
end
end
function Chat.Layout()
if not column[1] then
return
end
local previous = top()
if not previous then
return
end
laying = true
local parent = host()
watch(parent, "OnSizeChanged")
watch(_G.ChatFrameMenuButton, "OnShow", "OnHide")
local bottom = lowest(previous)
local y = bottom and previous:GetBottom() * previous:GetEffectiveScale()
for _, entry in ipairs(column) do
local button = entry.button
if ours[button] and button:GetParent() ~= parent then
button:SetParent(parent)
end
button:ClearAllPoints()
button:SetPoint("TOP", previous, "BOTTOM", 0, -2)
previous = button
local fits = true
if y then
local scale = button:GetEffectiveScale()
y = y - (2 + button:GetHeight()) * scale
local real = button:GetBottom()
fits = (real and real * scale or y) >= bottom
end
if not fits and not folded[entry.key] then
folded[entry.key] = button
show(button, false)
addToMenu()
elseif fits and folded[entry.key] then
folded[entry.key] = nil
show(button, true)
end
end
laying = false
updateMenuBadge()
end
function Chat.IsLaying()
return laying == true
end
function Chat.AddButton(key, button, order, label)
Chat.RemoveButton(key, true)
column[#column + 1] = { key = key, button = button, order = order, label = label or ours[button] }
table.sort(column, function(a, b)
return a.order < b.order
end)
Chat.Layout()
end
function Chat.RemoveButton(key, quiet)
for i, entry in ipairs(column) do
if entry.key == key then
table.remove(column, i)
if folded[key] then
folded[key] = nil
show(entry.button, true)
end
break
end
end
badges[key] = nil
updateMenuBadge()
if not quiet then
Chat.Layout()
end
end
