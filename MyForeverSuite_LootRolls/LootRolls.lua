local _, ns = ...
local ipairs, pairs, format, floor, type, setmetatable, pcall =
ipairs, pairs, string.format, math.floor, type, setmetatable, pcall
local CreateFrame, UIParent = CreateFrame, UIParent
local L = ns.L
local readable = ns.IsReadable
local EditMode, ItemButtons = ns.EditMode, ns.ItemButtons
local module = ns.NewModule("LootRolls", L.LOOTROLLS_DESC, {
enabled = false,
disenchant = true,
auto1 = "ask",
auto2 = "ask",
auto3 = "ask",
auto4 = "ask",
closeLoot = true,
chat = true,
x = 0,
y = -170,
scale = 100,
grow = "up",
spacing = 4,
preview = 1,
timer = true,
counts = true,
names = true,
window = true,
width = 280,
listMax = 6,
fixed = true,
slots = 5,
})
module.title = L.LOOTROLLS_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }
module.added = "1.4.0"
module.options = {
{ key = "window", name = L.LOOTROLLS_WINDOW, description = L.LOOTROLLS_WINDOW_DESC },
{
key = "width", name = L.LOOTROLLS_WIDTH, description = L.LOOTROLLS_WIDTH_DESC, requires = "window",
min = 200, max = 400, step = 10, format = "%d", editMode = true,
},
{
key = "listMax", name = L.LOOTROLLS_LIST, description = L.LOOTROLLS_LIST_DESC, requires = "window",
min = 0, max = 15, step = 1, format = "%d", editMode = true,
},
{
key = "fixed", name = L.LOOTROLLS_FIXED, description = L.LOOTROLLS_FIXED_DESC, requires = "window",
editMode = true, added = "1.12.0",
},
{
key = "slots", name = L.LOOTROLLS_SLOTS, description = L.LOOTROLLS_SLOTS_DESC, requires = "fixed",
min = 1, max = 10, step = 1, format = "%d", editMode = true, added = "1.12.0",
},
{
key = "grow", name = L.LOOTROLLS_GROW, description = L.LOOTROLLS_GROW_DESC, editMode = true,
choices = {
{ "up", L.LOOTROLLS_GROW_UP },
{ "down", L.LOOTROLLS_GROW_DOWN },
{ "left", L.LOOTROLLS_GROW_LEFT },
{ "right", L.LOOTROLLS_GROW_RIGHT },
},
},
{
key = "spacing", name = L.LOOTROLLS_SPACING, description = L.LOOTROLLS_SPACING_DESC, editMode = true,
min = 0, max = 30, step = 2, format = L.ICONMARK_PIXELS,
},
{
key = "preview", name = L.LOOTROLLS_PREVIEW, description = L.LOOTROLLS_PREVIEW_DESC, editMode = true,
min = 1, max = 4, step = 1, format = "%d",
},
{ key = "timer", name = L.LOOTROLLS_TIMER, description = L.LOOTROLLS_TIMER_DESC },
{ key = "counts", name = L.LOOTROLLS_COUNTS, description = L.LOOTROLLS_COUNTS_DESC },
{ key = "names", name = L.LOOTROLLS_NAMES, description = L.LOOTROLLS_NAMES_DESC, added = "1.10.0" },
}
local function gameText(tag, fallback)
local text = _G[tag]
return type(text) == "string" and text ~= "" and text or fallback
end
local NEED_TEXT, GREED_TEXT = gameText("NEED", "Need"), gameText("GREED", "Greed")
local PASS_TEXT, DISENCHANT_TEXT = gameText("PASS", "Pass"), gameText("ROLL_DISENCHANT", "Disenchant")
do
local options = module.options
options[#options + 1] = { key = "disenchant", name = DISENCHANT_TEXT,
description = L.LOOTROLLS_DISENCHANT_DESC, added = "1.11.0" }
for quality = 1, 4 do
options[#options + 1] = {
key = "auto" .. quality, added = "1.11.0",
name = format(L.LOOTROLLS_AUTO, gameText("ITEM_QUALITY" .. quality .. "_DESC", tostring(quality))),
description = L.LOOTROLLS_AUTO_DESC,
choices = { { "ask", L.LOOTROLLS_AUTO_ASK }, { "greed", GREED_TEXT }, { "pass", PASS_TEXT } },
}
end
options[#options + 1] = { key = "closeLoot", name = L.LOOTROLLS_CLOSELOOT,
description = L.LOOTROLLS_CLOSELOOT_DESC, added = "1.11.0" }
options[#options + 1] = ns.ChatOption(L.LOOTROLLS_CHAT_DESC)
end
local ROLLS = _G.NUM_GROUP_LOOT_FRAMES or 4
local ROLL_WIDTH, ROLL_HEIGHT = 277, 67
local STEPS = { up = { 0, 1 }, down = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }
local weak = { __mode = "k" }
local anchor
local ownScale = setmetatable({}, weak)
local function rollFrame(i)
return _G["GroupLootFrame" .. i]
end
local gamepad = ns.Gamepad.On
local function put(frame, k)
if ownScale[frame] == nil then
ownScale[frame] = frame:GetScale()
end
frame:SetScale(module.db.scale / 100)
local step = STEPS[module.db.grow] or STEPS.up
local gap = module.db.spacing
frame:ClearAllPoints()
frame:SetPoint("CENTER", anchor, "CENTER", step[1] * k * (ROLL_WIDTH + gap), step[2] * k * (ROLL_HEIGHT + gap))
end
local function placeRolls()
local container = GroupLootContainer
if not (module.enabled and anchor and container and container.rollFrames) or gamepad() then
return
end
local k = 0
for i = 1, container.maxIndex or 0 do
local frame = container.rollFrames[i]
if frame then
put(frame, k)
k = k + 1
end
end
end
local function giveBack()
for frame, scale in pairs(ownScale) do
if frame.IsForbidden == nil or not frame:IsForbidden() then
frame:SetScale(scale)
end
end
local container = GroupLootContainer
if not (container and container.rollFrames) or gamepad() then
return
end
for i = 1, container.maxIndex or 0 do
local frame = container.rollFrames[i]
if frame and ownScale[frame] then
frame:ClearAllPoints()
frame:SetPoint("CENTER", container, "BOTTOM", 0, (container.reservedSize or 100) * (i - 0.5))
end
end
end
local timers = setmetatable({}, weak)
local function timerText(bar)
local text = timers[bar]
if not text then
text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 1)
timers[bar] = text
end
return text
end
local function showSeconds(bar, seconds)
local text = timerText(bar)
if not (module.enabled and module.db.timer and seconds) then
text:Hide()
return
end
if text.seconds ~= seconds then
text.seconds = seconds
text:SetFormattedText(L.LOOTROLLS_TIMER_TEXT, seconds)
end
text:Show()
end
local function onRollUpdate(frame)
local bar, rollID = frame.Timer, frame.rollID
if not bar then
return
end
local left = rollID and GetLootRollTimeLeft and GetLootRollTimeLeft(rollID)
showSeconds(bar, readable(left) and left and floor(left / 1000 + 0.5) or nil)
end
local tallies = setmetatable({}, weak)
local picks = setmetatable({}, weak)
local rollOf = setmetatable({}, weak)
local choiceOf = setmetatable({}, weak)
local MAX_NAMES = 10
local function buttonsOf(frame)
local holder = frame.LootButtonContainer or frame
return holder, holder.NeedButton, holder.GreedButton, holder.PassButton
end
local function wantsHistory(db)
return db.counts or db.names
end
local function countTexts(frame)
local holder, need, greed, pass = buttonsOf(frame)
local texts = tallies[holder]
if not texts and need and greed and pass then
texts = {}
for i, button in ipairs({ need, greed, pass }) do
local text = holder:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
text:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
texts[i] = text
end
tallies[holder] = texts
end
return texts
end
local function showCounts(frame, need, greed, pass)
local texts = countTexts(frame)
if not texts then
return
end
local on = module.enabled and module.db.counts
for i, count in ipairs({ need or 0, greed or 0, pass or 0 }) do
texts[i]:SetText(count)
texts[i]:SetShown(on and count > 0 or false)
end
end
local function sortRolls(drop)
local states = Enum and Enum.EncounterLootDropRollState or {}
local rolls = drop.rollInfos
if not readable(rolls) or type(rolls) ~= "table" then
return nil
end
local lists = { {}, {}, {}, {} }
for _, roll in ipairs(rolls) do
local state = roll.state
if not readable(state) then
return nil
end
local i
if state == (states.NeedMainSpec or 0) or state == (states.NeedOffSpec or 1) then
i = 1
elseif state == (states.Greed or 3) or state == (states.Transmog or 2) then
i = 2
elseif state == (states.Pass or 5) then
i = 3
elseif states.Disenchant and state == states.Disenchant then
i = 4
end
if i then
local list = lists[i]
list[#list + 1] = roll
end
end
return lists
end
local function countsOf(lists)
if lists then
return #lists[1], #lists[2], #lists[3]
end
end
local function addNames(button)
if not (module.enabled and module.db.names) then
return
end
local frame = rollOf[button]
local lists = frame and picks[frame]
local list = lists and lists[choiceOf[button]]
if not list then
return
end
local shown, more = 0, 0
local offSpec = Enum and Enum.EncounterLootDropRollState and Enum.EncounterLootDropRollState.NeedOffSpec
for _, roll in ipairs(list) do
local name = roll.playerName
if shown < MAX_NAMES and ns.IsText(name, true) then
local class = roll.playerClass
local color = ns.IsText(class, true) and ns.Colors.ClassToken(class)
if roll.state == (offSpec or 1) and ns.IsText(LOOT_HISTORY_OFF_SPEC_FMT, true) then
name = format(LOOT_HISTORY_OFF_SPEC_FMT, name)
end
local r, g, b = 1, 1, 1
if color then
r, g, b = color.r, color.g, color.b
end
local rolled, won = roll.roll, roll.isWinner
local right = readable(rolled) and type(rolled) == "number" and tostring(rolled) or ""
if readable(won) and won == true then
right = format("|cff4cd964%s %s|r", L.LOOTROLLS_WINNER, right)
end
GameTooltip:AddDoubleLine(name, right, r, g, b, 1, 1, 1)
shown = shown + 1
else
more = more + 1
end
end
if shown == 0 then
return
end
if more > 0 then
local gray = GRAY_FONT_COLOR
GameTooltip:AddLine(format(ns.Text.Plural(L.LOOTROLLS_NAMES_MORE, more), more),
gray and gray.r or 0.5, gray and gray.g or 0.5, gray and gray.b or 0.5)
end
GameTooltip:Show()
end
local function onButtonEnter(button)
if GameTooltip:IsOwned(button) then
addNames(button)
end
end
local function refreshTooltip(frame)
if not GameTooltip:IsVisible() then
return
end
local _, need, greed, pass = buttonsOf(frame)
local transmog = (frame.LootButtonContainer or frame).TransmogButton
for _, button in ipairs({ need or false, greed or false, transmog or false, pass or false }) do
if button and GameTooltip:IsOwned(button) then
local title = button.tooltipText
GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
local white = HIGHLIGHT_FONT_COLOR
GameTooltip:SetText(ns.IsText(title) and title or "",
white and white.r or 1, white and white.g or 1, white and white.b or 1, 1, true)
local reason = button.reason
if not button:IsEnabled() and ns.IsText(reason) then
local red = RED_FONT_COLOR
GameTooltip:AddLine(reason, red and red.r or 1, red and red.g or 0.1, red and red.b or 0.1, true)
end
GameTooltip:Show()
addNames(button)
return
end
end
end
local function hookButtons(frame)
local holder, need, greed, pass = buttonsOf(frame)
for choice, button in pairs({ [1] = need, [2] = greed, [3] = pass, [4] = holder.TransmogButton }) do
if not rollOf[button] then
rollOf[button] = frame
choiceOf[button] = choice == 4 and 2 or choice
module:HookScript(button, "OnEnter", onButtonEnter)
end
end
end
local function setPicks(frame, lists)
picks[frame] = lists
showCounts(frame, countsOf(lists))
refreshTooltip(frame)
end
local function eachRoll(fn)
for i = 1, ROLLS do
local frame = rollFrame(i)
if frame and frame:IsShown() then
fn(frame)
end
end
ItemButtons.EachPadRoll(fn)
end
local function rollFor(link)
local key = ns.Equipment.ItemKey(link)
if not key then
return nil
end
local found
eachRoll(function(frame)
local rollID = frame.rollID
local own = not found and rollID and GetLootRollItemLink and GetLootRollItemLink(rollID)
if ns.IsText(own, true) and ns.Equipment.ItemKey(own) == key then
found = frame
end
end)
return found
end
local function finished(drop)
local winner, allPassed = drop.winner, drop.allPassed
return (readable(winner) and winner ~= nil) or (readable(allPassed) and allPassed == true)
end
local function countDrop(drop)
if not drop or finished(drop) then
return
end
local frame = rollFor(drop.itemHyperlink)
if frame then
setPicks(frame, sortRolls(drop))
end
end
local function onDrop(_, encounterID, lootListKey)
if C_LootHistory and C_LootHistory.GetSortedInfoForDrop then
countDrop(C_LootHistory.GetSortedInfoForDrop(encounterID, lootListKey))
end
end
module:OnWhile(wantsHistory, { LOOT_HISTORY_UPDATE_DROP = onDrop })
local function countFromHistory(frame)
setPicks(frame, nil)
if not (module.enabled and wantsHistory(module.db) and C_LootHistory and C_LootHistory.GetAllEncounterInfos) then
return
end
for _, encounter in ipairs(C_LootHistory.GetAllEncounterInfos() or {}) do
for _, drop in ipairs(C_LootHistory.GetSortedDropsForEncounter(encounter.encounterID) or {}) do
if not finished(drop) and rollFor(drop.itemHyperlink) == frame then
setPicks(frame, sortRolls(drop))
return
end
end
end
end
local DE_ART = "Interface\\Buttons\\UI-GroupLoot-DE-"
local deButtons = setmetatable({}, weak)
local function onDisenchantClick(button)
local frame = rollOf[button]
local rollID = frame and frame.rollID
if rollID and RollOnLoot then
RollOnLoot(rollID, 3)
end
end
local function onDisenchantEnter(button)
GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
GameTooltip:SetText(DISENCHANT_TEXT, 1, 1, 1)
GameTooltip:Show()
addNames(button)
end
local function disenchantButton(frame)
local holder, _, greed = buttonsOf(frame)
local button = deButtons[holder]
if not button and greed then
button = CreateFrame("Button", nil, holder)
button:SetSize(greed:GetSize())
button:SetPoint("LEFT", greed, "RIGHT", 6, 0)
button:SetNormalTexture(DE_ART .. "Up")
button:SetPushedTexture(DE_ART .. "Down")
button:SetHighlightTexture(DE_ART .. "Highlight", "ADD")
button:SetScript("OnClick", onDisenchantClick)
button:SetScript("OnEnter", onDisenchantEnter)
button:SetScript("OnLeave", GameTooltip_Hide)
button:Hide()
deButtons[holder] = button
end
if button then
rollOf[button], choiceOf[button] = frame, 4
end
return button
end
local function updateDisenchant(frame)
local holder = buttonsOf(frame)
local name = frame.GetName and frame:GetName()
if holder.DisenchantButton or not (type(name) == "string" and name:find("^GroupLootFrame")) then
return
end
local can = false
local rollID = frame.rollID
if module.enabled and module.db.disenchant and rollID and GetLootRollItemInfo then
local canDisenchant = select(8, GetLootRollItemInfo(rollID))
can = readable(canDisenchant) and canDisenchant == true
end
local button = can and disenchantButton(frame) or deButtons[holder]
if button then
button:SetShown(can)
end
end
local hideBlizzard
local function onRollShow(frame)
if hideBlizzard and hideBlizzard(frame) then
return
end
hookButtons(frame)
updateDisenchant(frame)
countFromHistory(frame)
end
local function autoRollOn(db)
for quality = 1, 4 do
if db["auto" .. quality] ~= "ask" then
return true
end
end
return false
end
local function onStartRoll(_, rollID)
if not (rollID and GetLootRollItemInfo and RollOnLoot) then
return
end
local _, _, _, quality, bindOnPickUp, _, canGreed = GetLootRollItemInfo(rollID)
if not (readable(quality) and readable(bindOnPickUp)) or bindOnPickUp or type(quality) ~= "number" then
return
end
local rule = module.db["auto" .. quality]
local choice, text
if rule == "greed" and readable(canGreed) and canGreed then
choice, text = 2, GREED_TEXT
elseif rule == "pass" then
choice, text = 0, PASS_TEXT
end
if not choice then
return
end
RollOnLoot(rollID, choice)
local link = GetLootRollItemLink and GetLootRollItemLink(rollID)
module:Print(format(L.LOOTROLLS_AUTO_DONE, text, ns.IsText(link, true) and link or ""))
end
module:OnWhile(autoRollOn, { START_LOOT_ROLL = onStartRoll })
local function closeIfOnlyRolls()
if not (GetNumLootItems and GetLootSlotInfo and CloseLoot) then
return
end
local count = GetNumLootItems() or 0
if count == 0 then
return
end
for slot = 1, count do
if not LootSlotHasItem or LootSlotHasItem(slot) then
local locked = select(6, GetLootSlotInfo(slot))
if not readable(locked) or not locked then
return
end
end
end
CloseLoot()
end
local closeSoon = ns.Frames.Coalesce(closeIfOnlyRolls, 0.4, module)
local function onLootChanged()
closeSoon()
end
module:OnWhile("closeLoot", { LOOT_OPENED = onLootChanged, LOOT_SLOT_CLEARED = onLootChanged })
local padCards = setmetatable({}, weak)
local function onPadRolls()
ItemButtons.EachPadRoll(function(card)
if not padCards[card] then
padCards[card] = true
module:HookScript(card, "OnUpdate", onRollUpdate)
end
onRollShow(card)
end)
end
local EXAMPLES = {
{ id = ns.GameData.Item(19019, "Thunderfury, Blessed Blade of the Windseeker"), quality = 5 },
{ id = ns.GameData.Item(18832, "Brutality Blade"), quality = 4 },
{ id = ns.GameData.Item(12640, "Lionheart Helm"), quality = 4 },
{ id = ns.GameData.Item(11684, "Ironfoe"), quality = 4 },
}
local LOOT_TOAST = "Interface\\LootFrame\\LootToast"
local examples = {}
local function qualityBorder(quality)
if ColorManager and ColorManager.GetAtlasDataForLootBorderItemQuality then
local atlas = ColorManager.GetAtlasDataForLootBorderItemQuality(quality)
if atlas then
return atlas
end
end
return quality >= 5 and "loottoast-itemborder-orange" or "loottoast-itemborder-purple"
end
local function newExample()
local ok, frame = pcall(CreateFrame, "Frame", nil, UIParent, "DefaultDialogPanelTemplate")
if not ok or not frame then
frame = CreateFrame("Frame", nil, UIParent)
end
frame:SetSize(ROLL_WIDTH, ROLL_HEIGHT)
frame:SetFrameStrata("MEDIUM")
frame:Hide()
local background = frame:CreateTexture(nil, "BACKGROUND")
background:SetTexture(LOOT_TOAST)
background:SetTexCoord(0.28222656, 0.55273438, 0.30859375, 0.57031250)
background:SetAllPoints()
local border = frame:CreateTexture(nil, "BORDER")
border:SetTexture(LOOT_TOAST)
border:SetTexCoord(0.00097656, 0.28027344, 0.43750000, 0.73437500)
border:SetSize(286, 76)
border:SetPoint("CENTER")
frame.Name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
frame.Name:SetSize(125, 30)
frame.Name:SetJustifyH("LEFT")
frame.Name:SetPoint("TOPLEFT", 60, -15)
frame.IconFrame = CreateFrame("Frame", nil, frame)
frame.IconFrame:SetSize(34, 34)
frame.IconFrame:SetPoint("TOPLEFT", 10, -11)
frame.Icon = frame.IconFrame:CreateTexture(nil, "ARTWORK")
frame.Icon:SetAllPoints()
frame.IconBorder = frame.IconFrame:CreateTexture(nil, "OVERLAY")
frame.IconBorder:SetSize(42, 42)
frame.IconBorder:SetPoint("CENTER", 0, -2)
frame.Timer = CreateFrame("StatusBar", nil, frame)
frame.Timer:SetSize(190, 8)
frame.Timer:SetPoint("BOTTOMLEFT", 3, 2)
frame.Timer:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
frame.Timer:SetStatusBarColor(1, 1, 0)
frame.Timer:SetMinMaxValues(0, 60)
frame.Timer:SetValue(42)
local barBackground = frame.Timer:CreateTexture(nil, "BACKGROUND")
barBackground:SetColorTexture(0, 0, 0)
barBackground:SetAllPoints()
local holder = CreateFrame("Frame", nil, frame)
holder:SetPoint("LEFT", frame.Name, "RIGHT", 3, 0)
holder:SetPoint("TOP")
holder:SetPoint("BOTTOMRIGHT")
frame.LootButtonContainer = holder
local function button(atlas)
local b = CreateFrame("Frame", nil, holder)
b:SetSize(32, 32)
local art = b:CreateTexture(nil, "ARTWORK")
art:SetAllPoints()
art:SetAtlas(atlas)
return b
end
holder.NeedButton = button("lootroll-toast-icon-need-up")
holder.NeedButton:SetPoint("TOPLEFT", 14, -7)
holder.PassButton = button("lootroll-toast-icon-pass-up")
holder.PassButton:SetPoint("LEFT", holder.NeedButton, "RIGHT", 6, 2)
holder.GreedButton = button("lootroll-toast-icon-greed-up")
holder.GreedButton:SetPoint("TOP", holder.NeedButton, "BOTTOM", 0, 5)
return frame
end
local function fillExample(frame, example)
local id = example.id
local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id) or example.quality
if not readable(quality) or not quality then
quality = example.quality
end
frame.Icon:SetTexture(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or 134400)
frame.IconBorder:SetAtlas(qualityBorder(quality))
local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
frame.Name:SetText(readable(name) and name or "")
local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
if color then
frame.Name:SetTextColor(color.r, color.g, color.b)
end
local link = format("item:%d", id)
showSeconds(frame.Timer, 42)
showCounts(frame, 2, 1, 1)
ItemButtons.MarkExampleRoll(frame.Icon, link)
end
local editing = false
local windowPreview
local function showPreview()
local count = (module.enabled and editing) and module.db.preview or 0
if module.db.window then
count = 0
end
if windowPreview then
windowPreview(module.enabled and editing and module.db.window)
end
for k = 1, #EXAMPLES do
local frame = examples[k]
if k <= count then
if not frame then
frame = newExample()
examples[k] = frame
end
fillExample(frame, EXAMPLES[k])
put(frame, k - 1)
frame:Show()
elseif frame then
frame:Hide()
end
end
end
local function onEditMode(active)
editing = active
showPreview()
end
local ROW, LINE, BUTTON, PAD, GAP = 24, 12, 20, 5, 3
local LINGER = 5
local LATE = 12
local CHOICE_NAMES = { [0] = PASS_TEXT, [1] = NEED_TEXT, [2] = GREED_TEXT, [3] = DISENCHANT_TEXT }
local CHOICE_COLORS = {
[0] = { 0.55, 0.55, 0.55 }, [1] = { 1, 0.5, 0.25 }, [2] = { 1, 0.82, 0 }, [3] = { 0.64, 0.4, 1 },
}
local BUTTON_ART = {
{ choice = 1, file = "Interface\\Buttons\\UI-GroupLoot-Dice-", text = NEED_TEXT },
{ choice = 2, file = "Interface\\Buttons\\UI-GroupLoot-Coin-", text = GREED_TEXT },
{ choice = 3, file = DE_ART, text = DISENCHANT_TEXT },
{ choice = 0, file = "Interface\\Buttons\\UI-GroupLoot-Pass-", text = PASS_TEXT },
}
local window
local rows, order, pool = {}, {}, {}
local function windowOn()
return module.enabled and module.db.window and not gamepad()
end
local function shortName(name)
name = (name or "?"):gsub("%-.*$", "")
return name:match("^(%S+)") or name
end
local function ineligible(code)
local text = code and _G["LOOT_ROLL_INELIGIBLE_REASON" .. code]
return type(text) == "string" and text or nil
end
local layout, onWindowUpdate
local function sortedPlayers(r)
local list = {}
for _, name in ipairs(r.porder) do
if r.players[name].choice ~= nil then
list[#list + 1] = name
end
end
table.sort(list, function(a, b)
local pa, pb = r.players[a], r.players[b]
if (a == r.winner) ~= (b == r.winner) then
return a == r.winner
end
local ca, cb = pa.choice == 0 and 9 or pa.choice, pb.choice == 0 and 9 or pb.choice
if ca ~= cb then
return ca < cb
end
return (pa.roll or 0) > (pb.roll or 0)
end)
return list
end
local function line(r, i)
local l = r.lines[i]
if not l then
local function text(justify)
local f = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
f:SetJustifyH(justify)
f:SetWordWrap(false)
f:SetHeight(LINE)
return f
end
l = { name = text("LEFT"), choice = text("LEFT"), roll = text("RIGHT") }
local y = -(ROW + 1 + (i - 1) * LINE)
l.name:SetPoint("TOPLEFT", r, "TOPLEFT", ROW + 4, y)
l.choice:SetPoint("TOPLEFT", r, "TOP", 10, y)
l.roll:SetPoint("TOPRIGHT", r, "TOPRIGHT", -2, y)
l.roll:SetWidth(40)
r.lines[i] = l
end
return l
end
local function fillLines(r)
local names = sortedPlayers(r)
local most = module.db.listMax
local shown = 0
for i, name in ipairs(names) do
if i > most then
break
end
local p, l = r.players[name], line(r, i)
local won = name == r.winner
l.name:SetWidth(module.db.width / 2 - ROW)
l.name:SetText(won and (name .. " |cff4cd964" .. L.LOOTROLLS_WINNER .. "|r") or name)
local c = CHOICE_COLORS[p.choice] or CHOICE_COLORS[0]
l.choice:SetText(CHOICE_NAMES[p.choice] or "")
l.choice:SetTextColor(c[1], c[2], c[3])
l.roll:SetText(p.roll and tostring(p.roll) or "")
if won then
l.name:SetTextColor(0.3, 0.85, 0.4)
l.roll:SetTextColor(0.3, 0.85, 0.4)
elseif p.choice == 0 then
l.name:SetTextColor(0.55, 0.55, 0.55)
l.roll:SetTextColor(0.55, 0.55, 0.55)
else
l.name:SetTextColor(0.9, 0.9, 0.9)
l.roll:SetTextColor(1, 1, 1)
end
for _, f in pairs(l) do
f:Show()
end
shown = i
end
if #names > most and most > 0 then
local l = line(r, most + 1)
l.name:SetWidth(module.db.width - ROW - 10)
l.name:SetText(format(ns.Text.Plural(L.LOOTROLLS_NAMES_MORE, #names - most), #names - most))
l.name:SetTextColor(0.6, 0.6, 0.6)
l.name:Show()
l.choice:Hide()
l.roll:Hide()
shown = most + 1
end
for i, l in pairs(r.lines) do
if i > shown then
for _, f in pairs(l) do
f:Hide()
end
end
end
r.height = ROW + (shown > 0 and shown * LINE + 3 or 0)
end
local function fillButtons(r)
local open = r.mine == nil and not r.ended and not r.preview
for _, b in ipairs(r.buttons) do
local can = b.choice == 0 or (b.choice == 1 and r.canNeed) or (b.choice == 2 and r.canGreed)
or (b.choice == 3 and r.canDE)
b:SetShown((open or r.preview) and (b.choice ~= 3 or r.canDE) or false)
b:SetEnabled(can and true or false)
b:GetNormalTexture():SetDesaturated(not can)
end
local text = ""
if r.mine ~= nil and CHOICE_COLORS[r.mine] and not r.preview then
local c = CHOICE_COLORS[r.mine]
text = format("|cff%02x%02x%02x%s|r", c[1] * 255, c[2] * 255, c[3] * 255, CHOICE_NAMES[r.mine] or "")
elseif r.allPassed then
text = "|cff999999" .. (gameText("LOOT_HISTORY_ALL_PASSED", PASS_TEXT)) .. "|r"
end
r.picked:SetText(text)
end
-- Fixed size: every roll gets a slot as tall as the tallest a roll can be, and the window is
-- always that many slots tall, so it never grows. Rolls past the last slot wait hidden (counted
-- at the bottom); rolls you still have to choose on get the slots first, so none runs out unseen.
local function slotHeight()
local most = module.db.listMax
return ROW + (most > 0 and (most + 1) * LINE + 3 or 0)
end
local function fixedHeight()
local n = module.db.slots
return PAD * 2 + n * slotHeight() + (n - 1) * GAP + LINE
end
local function visibleRows()
local n = module.db.slots
if #order <= n then
return order
end
local chosen, count = {}, 0
for pass = 1, 2 do
for _, id in ipairs(order) do
local r = rows[id]
local open = r.mine == nil and not r.ended and not r.preview
if count < n and not chosen[id] and (pass == 2 or open) then
chosen[id], count = true, count + 1
end
end
end
local list = {}
for _, id in ipairs(order) do
if chosen[id] then
list[#list + 1] = id
end
end
return list
end
module.visibleRows = visibleRows
function layout()
if not window then
return
end
local width = module.db.width
local used = PAD
local fixed = module.db.fixed
local shown = fixed and visibleRows() or order
local visible = {}
for _, id in ipairs(shown) do
local r = rows[id]
visible[id] = true
r:SetSize(width - PAD * 2, r.height)
r:ClearAllPoints()
r:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -used)
r:Show()
used = used + (fixed and slotHeight() or r.height) + GAP
end
for _, id in ipairs(order) do
if not visible[id] then
rows[id]:Hide()
end
end
local hidden = #order - #shown
if hidden > 0 then
window.more:SetText(format(ns.Text.Plural(L.LOOTROLLS_MORE, hidden), hidden))
window.more:Show()
else
window.more:Hide()
end
if fixed then
window:SetSize(width, fixedHeight())
else
window:SetSize(width, used - GAP + PAD)
end
window:ClearAllPoints()
if module.db.grow == "down" then
window:SetPoint("TOP", anchor, "TOP")
else
window:SetPoint("BOTTOM", anchor, "BOTTOM")
end
window:SetShown(#order > 0)
end
local function roll(r, choice)
if r.rollID and r.rollID > 0 and RollOnLoot then
RollOnLoot(r.rollID, choice)
end
end
local function onButtonClick(b)
roll(b:GetParent(), b.choice)
end
local function onWindowButtonEnter(b)
GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
GameTooltip:SetText(b.text, 1, 1, 1)
local r = b:GetParent()
local reason = not b:IsEnabled() and ineligible(r.reasons[b.choice])
if reason then
GameTooltip:AddLine(reason, 1, 0.1, 0.1, true)
end
GameTooltip:Show()
end
local function onIconEnter(icon)
local r = icon:GetParent()
GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
if r.rollID and r.rollID > 0 and GameTooltip.SetLootRollItem then
GameTooltip:SetLootRollItem(r.rollID)
elseif r.link then
GameTooltip:SetHyperlink(r.link)
end
GameTooltip:Show()
end
local function onIconClick(icon)
local r = icon:GetParent()
if r.link and HandleModifiedItemClick then
HandleModifiedItemClick(r.link)
end
end
local function onRowEnter(r)
local names = sortedPlayers(r)
if #names == 0 then
return
end
GameTooltip:SetOwner(r, "ANCHOR_LEFT")
GameTooltip:SetText(r.itemName or "", 1, 1, 1)
for _, name in ipairs(names) do
local p = r.players[name]
local c = CHOICE_COLORS[p.choice] or CHOICE_COLORS[0]
GameTooltip:AddDoubleLine(name, (CHOICE_NAMES[p.choice] or "") .. (p.roll and ("  " .. p.roll) or ""),
0.9, 0.9, 0.9, c[1], c[2], c[3])
end
GameTooltip:Show()
end
local function newRow()
local r = CreateFrame("Frame", nil, window)
r:EnableMouse(true)
r:SetScript("OnEnter", onRowEnter)
r:SetScript("OnLeave", GameTooltip_Hide)
r.icon = CreateFrame("Button", nil, r)
r.icon:SetSize(ROW - 2, ROW - 2)
r.icon:SetPoint("TOPLEFT", 0, -1)
r.icon.texture = r.icon:CreateTexture(nil, "ARTWORK")
r.icon.texture:SetAllPoints()
r.icon.count = r.icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
r.icon.count:SetPoint("BOTTOMRIGHT", 1, 0)
r.icon:SetScript("OnEnter", onIconEnter)
r.icon:SetScript("OnLeave", GameTooltip_Hide)
r.icon:SetScript("OnClick", onIconClick)
r.buttons = {}
local right = r
for i = #BUTTON_ART, 1, -1 do
local art = BUTTON_ART[i]
local b = CreateFrame("Button", nil, r)
b:SetSize(BUTTON, BUTTON)
if right == r then
b:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -1)
else
b:SetPoint("RIGHT", right, "LEFT", -1, 0)
end
b:SetNormalTexture(art.file .. "Up")
b:SetPushedTexture(art.file .. "Down")
b:SetHighlightTexture(art.file .. "Highlight", "ADD")
b.choice, b.text = art.choice, art.text
b:SetScript("OnClick", onButtonClick)
b:SetScript("OnEnter", onWindowButtonEnter)
b:SetScript("OnLeave", GameTooltip_Hide)
r.buttons[i] = b
right = b
end
r.picked = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
r.picked:SetPoint("TOPRIGHT", r, "TOPRIGHT", -2, -6)
r.time = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.time:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(BUTTON + 1) * #BUTTON_ART - 3, -6)
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 4, -4)
r.name:SetPoint("RIGHT", r.time, "LEFT", -3, 0)
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
r.bar = CreateFrame("StatusBar", nil, r)
r.bar:SetHeight(3)
r.bar:SetPoint("TOPLEFT", r.icon, "BOTTOMRIGHT", 4, 4)
r.bar:SetPoint("RIGHT", r.time, "RIGHT")
r.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
r.bar:SetMinMaxValues(0, 1)
local back = r.bar:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0, 0, 0, 0.5)
r.lines = {}
return r
end
local function newWindow()
local ok, f = pcall(CreateFrame, "Frame", nil, UIParent, "TooltipBackdropTemplate")
if not ok or not f then
f = CreateFrame("Frame", nil, UIParent)
local bg = f:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.8)
end
-- The game windows' layer, not above them: a new roll brings it to the front (addRow), and
-- clicking your bags or any other window brings that one forward, as with the game's windows.
f:SetFrameStrata("MEDIUM")
f:SetToplevel(true)
f:SetClampedToScreen(true)
f:SetScale(anchor:GetScale())
f.more = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
f.more:SetPoint("BOTTOM", 0, PAD)
f.more:Hide()
f:Hide()
return f
end
local function setMouse(r, on)
r:EnableMouse(on)
r.icon:EnableMouse(on)
for _, b in ipairs(r.buttons) do
b:EnableMouse(on)
end
end
local function addRow(rollID, info)
if rows[rollID] then
return rows[rollID]
end
if not window then
window = newWindow()
window:SetScript("OnUpdate", onWindowUpdate)
end
if not info.preview then
window:Raise()
end
local r = table.remove(pool) or newRow()
r.rollID, r.link, r.itemName, r.preview = rollID, info.link, info.name, info.preview
setMouse(r, not info.preview)
r.itemID = type(info.link) == "string" and tonumber(info.link:match("item:(%d+)")) or nil
r.total = info.total or 60
r.endTime = GetTime() + (info.left or r.total)
r.canNeed, r.canGreed, r.canDE = info.canNeed, info.canGreed, info.canDE
r.reasons = { [1] = info.needReason, [2] = info.greedReason, [3] = info.deReason }
r.mine, r.ended, r.winner, r.allPassed, r.removeAt = nil, nil, nil, nil, nil
r.players, r.porder = {}, {}
r.icon.texture:SetTexture(info.texture or 134400)
r.icon.count:SetText((info.count or 1) > 1 and info.count or "")
local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality or 1]
r.name:SetText(info.name or "")
if c then
r.name:SetTextColor(c.r, c.g, c.b)
r.bar:SetStatusBarColor(c.r, c.g, c.b)
else
r.name:SetTextColor(1, 1, 1)
r.bar:SetStatusBarColor(1, 0.82, 0)
end
r.bar:SetValue(1)
r.time:SetText("")
rows[rollID] = r
order[#order + 1] = rollID
fillButtons(r)
fillLines(r)
r:Show()
layout()
return r
end
local function removeRow(rollID)
local r = rows[rollID]
if not r then
return
end
rows[rollID] = nil
for i, id in ipairs(order) do
if id == rollID then
table.remove(order, i)
break
end
end
r:Hide()
pool[#pool + 1] = r
layout()
end
local function note(r, name, choice, rolled)
if not name then
return
end
local p = r.players[name]
if not p then
p = {}
r.players[name] = p
r.porder[#r.porder + 1] = name
end
if choice then
p.choice = choice
end
if rolled then
p.roll = rolled
end
fillLines(r)
layout()
end
local function settle(r)
r.ended = true
r.removeAt = GetTime() + LINGER
r.time:SetText("")
r.bar:SetValue(0)
fillButtons(r)
end
local function readRoll(rollID, rollTime)
if not GetLootRollItemInfo then
return nil
end
local texture, name, count, quality, _, canNeed, canGreed, canDE, needReason, greedReason, deReason =
GetLootRollItemInfo(rollID)
if not (readable(name) and name) then
return nil
end
local left = GetLootRollTimeLeft and GetLootRollTimeLeft(rollID)
return {
texture = texture, name = name, count = count, quality = quality,
canNeed = canNeed, canGreed = canGreed, canDE = canDE and module.db.disenchant,
needReason = needReason, greedReason = greedReason, deReason = deReason,
link = GetLootRollItemLink and GetLootRollItemLink(rollID),
total = (rollTime or 60000) / 1000,
left = readable(left) and left and left / 1000 or nil,
}
end
local patterns
local function toPattern(text)
text = text:gsub("|HlootHistory:%%d|h.-|h:?%s*", "")
local p = text:gsub("%%%d%$", "%%"):gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
return "^" .. p .. "$"
end
local function buildPatterns()
patterns = {}
local function add(key, kind, choice)
local text = _G[key]
if type(text) == "string" then
patterns[#patterns + 1] = { toPattern(text), kind, choice,
self = key:find("_SELF") ~= nil or key == "LOOT_ROLL_YOU_WON" }
end
end
add("LOOT_ROLL_ALL_PASSED", "allpassed")
add("LOOT_ROLL_YOU_WON", "won")
add("LOOT_ROLL_ROLLED_NEED_ROLE_BONUS", "roll", 1)
add("LOOT_ROLL_ROLLED_NEED", "roll", 1)
add("LOOT_ROLL_ROLLED_GREED", "roll", 2)
add("LOOT_ROLL_ROLLED_DE", "roll", 3)
add("LOOT_ROLL_NEED_SELF", "choice", 1)
add("LOOT_ROLL_GREED_SELF", "choice", 2)
add("LOOT_ROLL_DISENCHANT_SELF", "choice", 3)
add("LOOT_ROLL_PASSED_SELF_AUTO", "choice", 0)
add("LOOT_ROLL_PASSED_SELF", "choice", 0)
add("LOOT_ROLL_NEED", "choice", 1)
add("LOOT_ROLL_GREED", "choice", 2)
add("LOOT_ROLL_DISENCHANT", "choice", 3)
add("LOOT_ROLL_PASSED_AUTO", "choice", 0)
add("LOOT_ROLL_PASSED", "choice", 0)
add("LOOT_ROLL_WON", "won")
end
local function rowFor(itemID, name, kind)
for _, id in ipairs(order) do
local r = rows[id]
if r.itemID == itemID and not r.winner and not r.allPassed and not r.preview then
local p = r.players[name]
if kind ~= "choice" or not p or p.choice == nil then
return r
end
end
end
end
local function onLootChat(_, text)
if not (windowOn() and #order > 0 and readable(text) and type(text) == "string") then
return
end
if not patterns then
buildPatterns()
end
text = text:gsub("|HlootHistory:[^|]*|h.-|h:?%s*", "")
for _, pattern in ipairs(patterns) do
local found = { text:match(pattern[1]) }
if #found > 0 then
local link, rolled, name
for _, part in ipairs(found) do
local number = tonumber(part)
if part:find("|H", 1, true) then
link = part
elseif not rolled and number and number >= 1 and number <= 100 then
rolled = number
else
name = part
end
end
if pattern.self then
name = UnitName("player")
end
name = name and shortName(name)
local itemID = link and tonumber(link:match("item:(%d+)"))
local r = itemID and rowFor(itemID, name, pattern[2])
if not r then
return
end
local kind = pattern[2]
if kind == "choice" then
note(r, name, pattern[3])
if pattern.self then
r.mine = pattern[3]
fillButtons(r)
end
elseif kind == "roll" then
note(r, name, pattern[3], rolled)
elseif kind == "won" then
r.winner = name
note(r, name)
settle(r)
elseif kind == "allpassed" then
r.allPassed = true
settle(r)
end
return
end
end
end
-- The game's loot history has each player's choice and roll as the server sends them, before the
-- chat lines about the roll arrive: fill the window from it.
local function windowChoice(state)
local states = Enum and Enum.EncounterLootDropRollState or {}
if state == (states.NeedMainSpec or 0) or state == (states.NeedOffSpec or 1) then
return 1
elseif state == (states.Greed or 3) or state == (states.Transmog or 2) then
return 2
elseif state == (states.Pass or 5) then
return 0
elseif states.Disenchant and state == states.Disenchant then
return 3
end
end
local function historyRow(key, itemID)
for _, id in ipairs(order) do
local r = rows[id]
if r.dropKey == key then
return r
end
end
for _, id in ipairs(order) do
local r = rows[id]
if r.itemID == itemID and not r.dropKey and not r.ended and not r.preview then
return r
end
end
end
local function onHistoryDrop(_, encounterID, lootListKey)
if not (windowOn() and #order > 0 and C_LootHistory and C_LootHistory.GetSortedInfoForDrop) then
return
end
local drop = C_LootHistory.GetSortedInfoForDrop(encounterID, lootListKey)
local link = type(drop) == "table" and drop.itemHyperlink
if not (readable(link) and type(link) == "string") then
return
end
local key = tostring(encounterID) .. ":" .. tostring(lootListKey)
local r = historyRow(key, tonumber(link:match("item:(%d+)")))
local infos = r and drop.rollInfos
if not (readable(infos) and type(infos) == "table") then
return
end
r.dropKey = key
for _, info in ipairs(infos) do
local name, state, rolled = info.playerName, info.state, info.roll
if readable(name) and type(name) == "string" and readable(state) then
local choice = windowChoice(state)
rolled = readable(rolled) and type(rolled) == "number" and rolled > 0 and rolled or nil
if choice or rolled then
note(r, shortName(name), choice, rolled)
end
if choice and readable(info.isSelf) and info.isSelf and r.mine == nil then
r.mine = choice
fillButtons(r)
end
end
end
local winner = drop.winner
if not r.ended and readable(winner) and type(winner) == "table" and readable(winner.playerName) then
r.winner = shortName(winner.playerName)
settle(r)
elseif not r.ended and readable(drop.allPassed) and drop.allPassed == true then
r.allPassed = true
settle(r)
end
end
module.internal = module.internal or {}
module.internal.OnHistoryDrop = onHistoryDrop
module.internal.Row = function(rollID)
return rows[rollID]
end
local elapsed = 0
function onWindowUpdate(_, step)
elapsed = elapsed + step
if elapsed < 0.1 then
return
end
elapsed = 0
local now = GetTime()
for i = #order, 1, -1 do
local id = order[i]
local r = rows[id]
if r.removeAt then
if now >= r.removeAt and not r.preview then
removeRow(id)
end
elseif not r.preview then
local left = r.endTime - now
if left > 0 then
r.bar:SetValue(left / r.total)
r.time:SetText(module.db.timer and floor(left + 0.5) or "")
elseif left < -LATE then
settle(r)
else
r.bar:SetValue(0)
r.time:SetText("")
end
end
end
end
function hideBlizzard(frame)
local name = frame.GetName and frame:GetName()
if not (windowOn() and type(name) == "string" and name:find("^GroupLootFrame")) then
return false
end
local rollID = frame.rollID
if rollID and not rows[rollID] then
local info = readRoll(rollID)
if info then
addRow(rollID, info)
end
end
frame:Hide()
local container = GroupLootContainer
if container and container:IsShown() then
for i = 1, ROLLS do
local other = rollFrame(i)
if other and other:IsShown() then
return true
end
end
container:Hide()
end
return true
end
local function onStartRollWindow(_, rollID, rollTime)
if windowOn() and rollID then
local info = readRoll(rollID, rollTime)
if info then
addRow(rollID, info)
end
end
end
local function onCancelRoll(_, rollID)
local r = rows[rollID]
if r and r.mine == nil then
r.mine = -1
fillButtons(r)
end
end
local PREVIEW_PLAYERS = {
{ "Thrall", 1, 87, true }, { "Jaina", 1, 42 }, { "Rexxar", 2 }, { "Valeera", 0 },
}
function windowPreview(on)
for id in pairs(rows) do
if id < 0 then
removeRow(id)
end
end
if not on then
return
end
for k = 1, module.db.preview do
local example = EXAMPLES[k]
local id = example.id
local r = addRow(-k, {
preview = true, name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or "",
texture = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id), quality = example.quality,
link = format("item:%d", id), canNeed = true, canGreed = true, canDE = module.db.disenchant,
})
r.bar:SetValue(0.7)
r.time:SetText(module.db.timer and "42" or "")
for _, p in ipairs(PREVIEW_PLAYERS) do
note(r, p[1], p[2], p[3])
if p[4] then
r.winner = p[1]
end
end
fillLines(r)
fillButtons(r)
end
layout()
end
local function previewHeight()
if module.db.fixed then
return fixedHeight()
end
local most, players = module.db.listMax, #PREVIEW_PLAYERS
local lines = most >= players and players or (most > 0 and most + 1 or 0)
local rowHeight = ROW + (lines > 0 and lines * LINE + 3 or 0)
local count = module.db.preview
return PAD * 2 + count * rowHeight + (count - 1) * GAP
end
local function apply()
if not anchor then
return
end
if module.db.window then
anchor:SetSize(module.db.width, previewHeight())
else
anchor:SetSize(ROLL_WIDTH, ROLL_HEIGHT)
end
anchor:SetScale(module.db.scale / 100)
EditMode.Place(anchor, module.db.x, module.db.y)
if window then
window:SetScale(anchor:GetScale())
end
placeRolls()
showPreview()
for _, id in ipairs(order) do
fillLines(rows[id])
fillButtons(rows[id])
end
layout()
end
local function refreshRolls()
eachRoll(onRollShow)
for bar, text in pairs(timers) do
if not (module.enabled and module.db.timer) then
text:Hide()
elseif bar:IsVisible() then
text:Show()
end
end
end
function module:OnEnable()
if not anchor then
anchor = CreateFrame("Frame", nil, UIParent)
anchor:SetSize(ROLL_WIDTH, ROLL_HEIGHT)
anchor:SetFrameStrata("DIALOG")
end
anchor:Show()
EditMode.RegisterModule(self, anchor, L.LOOTROLLS_TITLE, apply, onEditMode)
self:Hook("GroupLootContainer_Update", placeRolls)
for i = 1, ROLLS do
self:HookScript(rollFrame(i), "OnShow", onRollShow)
self:HookScript(rollFrame(i), "OnUpdate", onRollUpdate)
end
ItemButtons.HookPadRolls(self, onPadRolls)
onPadRolls()
self:On("START_LOOT_ROLL", onStartRollWindow)
self:On("CANCEL_LOOT_ROLL", onCancelRoll)
self:On("CHAT_MSG_LOOT", onLootChat)
self:On("LOOT_HISTORY_UPDATE_DROP", onHistoryDrop)
apply()
refreshRolls()
end
function module:OnDisable()
if anchor then
EditMode.Unregister(anchor)
anchor:Hide()
end
for i = #order, 1, -1 do
removeRow(order[i])
end
showPreview()
giveBack()
refreshRolls()
for _, texts in pairs(tallies) do
for _, text in ipairs(texts) do
text:Hide()
end
end
end
function module:OnOptionChanged()
apply()
refreshRolls()
end
