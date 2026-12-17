local _, ns = ...
local ipairs, format, tremove, GetTime = ipairs, string.format, table.remove, GetTime
local gsub, strmatch, tonumber, max = string.gsub, string.match, tonumber, math.max
local CreateFrame, UIParent, C_Item, C_CurrencyInfo = CreateFrame, UIParent, C_Item, C_CurrencyInfo
local GameTooltip, IsModifiedClick = GameTooltip, IsModifiedClick
local L = ns.L
local module = ns.NewModule("LootLog", L.LOOTLOG_DESC, {
enabled = false,
items = true,
quality = 0,
currency = true,
money = true,
group = false,
quest = true,
honor = true,
skill = false,
textSize = 14,
fade = true,
duration = 10,
lines = 8,
mouse = false,
hideInChat = false,
border = false,
background = 0,
scale = 100,
x = -450,
y = -60,
})
module.title = L.LOOTLOG_TITLE
module.category = "items"
module.quickToggle = "loot"
module.added = "1.10.0"
module.options = {
{ key = "items", name = L.LOOTLOG_ITEMS, description = L.LOOTLOG_ITEMS_DESC,
section = L.LOOTLOG_SECTION_SHOW },
{
key = "quality", name = L.LOOTLOG_QUALITY, description = L.LOOTLOG_QUALITY_DESC,
requires = "items", section = L.LOOTLOG_SECTION_SHOW,
choices = {
{ 0, L.LOOTLOG_QUALITY_POOR },
{ 1, L.LOOTLOG_QUALITY_COMMON },
{ 2, L.LOOTLOG_QUALITY_UNCOMMON },
{ 3, L.LOOTLOG_QUALITY_RARE },
{ 4, L.LOOTLOG_QUALITY_EPIC },
},
},
{ key = "quest", name = L.LOOTLOG_QUEST, description = L.LOOTLOG_QUEST_DESC,
requires = "items", section = L.LOOTLOG_SECTION_SHOW, added = "1.11.0" },
{ key = "group", name = L.LOOTLOG_GROUP, description = L.LOOTLOG_GROUP_DESC,
requires = "items", section = L.LOOTLOG_SECTION_SHOW },
{ key = "honor", name = _G.HONOR or "Honor", description = L.LOOTLOG_HONOR_DESC,
section = L.LOOTLOG_SECTION_SHOW, added = "1.11.0" },
{ key = "skill", name = L.LOOTLOG_SKILL, description = L.LOOTLOG_SKILL_DESC,
section = L.LOOTLOG_SECTION_SHOW, added = "1.11.0" },
{ key = "currency", name = L.LOOTLOG_CURRENCY, description = L.LOOTLOG_CURRENCY_DESC,
section = L.LOOTLOG_SECTION_SHOW },
{ key = "money", name = L.LOOTLOG_MONEY, description = L.LOOTLOG_MONEY_DESC,
section = L.LOOTLOG_SECTION_SHOW },
{ key = "textSize", name = L.LOOTLOG_TEXT_SIZE, description = L.LOOTLOG_TEXT_SIZE_DESC,
min = 10, max = 24, step = 1, format = "%d", section = L.LOOTLOG_SECTION_LINES, added = "1.11.0" },
{ key = "fade", name = L.LOOTLOG_FADE, description = L.LOOTLOG_FADE_DESC, slider = "duration",
section = L.LOOTLOG_SECTION_LINES },
{
key = "duration", name = L.LOOTLOG_DURATION, description = L.LOOTLOG_FADE_DESC,
requires = "fade", min = 5, max = 60, step = 5, format = ns.Text.Seconds,
section = L.LOOTLOG_SECTION_LINES,
},
{ key = "lines", name = L.LOOTLOG_LINES, description = L.LOOTLOG_LINES_DESC,
min = 3, max = 20, step = 1, format = "%d", section = L.LOOTLOG_SECTION_LINES },
{ key = "mouse", name = L.LOOTLOG_MOUSE, description = L.LOOTLOG_MOUSE_DESC,
section = L.LOOTLOG_SECTION_LINES },
{ key = "hideInChat", name = L.LOOTLOG_HIDE_CHAT, description = L.LOOTLOG_HIDE_CHAT_DESC,
section = L.LOOTLOG_SECTION_CHAT },
ns.Frames.BorderOption("border", nil, { editMode = true }),
ns.Frames.BackgroundOption("background", nil, { editMode = true }),
}
local WIDTH = 300
local PAD = 6
local MERGE = 10
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local EVENTS = { "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "CHAT_MSG_MONEY" }
local HONOR_EVENT, SKILL_EVENT = "CHAT_MSG_COMBAT_HONOR_GAIN", "CHAT_MSG_SKILL"
local SKILL_ICON = 136235
local QUEST_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local function lineHeight()
return module.db.textSize + 4
end
local function templatePattern(template)
local kinds = {}
local pattern = gsub(template, "%%%d*%$?([sd])", function(kind)
kinds[#kinds + 1] = kind
return kind == "s" and "\001" or "\002"
end)
pattern = gsub(pattern, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
pattern = gsub(pattern, "\001", "(.+)")
pattern = gsub(pattern, "\002", "(%%d+)")
return "^" .. pattern .. "$", kinds
end
local skillPattern, skillKinds
local function parseSkill(text)
if not ns.IsText(text, true) then
return nil
end
if not skillPattern then
skillPattern, skillKinds = templatePattern(ns.IsText(_G.SKILL_RANK_UP, true) and _G.SKILL_RANK_UP
or "Your skill in %s has increased to %d.")
end
local first, second = strmatch(text, skillPattern)
if not first then
return nil
end
if skillKinds[1] == "d" then
first, second = second, first
end
return { kind = "skill", link = first, count = tonumber(second) }
end
local function parseHonor(text)
if not ns.IsText(text, true) then
return nil
end
local honor = strmatch(text, "(%d+)%s*" .. (_G.HONOR or "Honor")) or strmatch(text, "(%d+)")
honor = tonumber(honor)
return honor and honor > 0 and { kind = "honor", count = honor } or nil
end
local function isQuestItem(link)
local classID = select(6, C_Item.GetItemInfoInstant(link))
return classID == QUEST_CLASS
end
local function itemInfo(link)
local quality = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(link)
local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(link)
return quality, icon
end
local function wanted(entry)
local db = module.db
if entry.kind == "money" then
return db.money
elseif entry.kind == "currency" then
return db.currency
elseif entry.kind == "honor" then
return db.honor
elseif entry.kind == "skill" then
return db.skill
end
if not db.items or (entry.who and not db.group) then
return false
end
if db.quest and isQuestItem(entry.link) then
return true
end
local quality = itemInfo(entry.link)
return not (ns.IsNumber(quality) and quality < (db.quality or 0))
end
local frame
local shown = {}
local pool = {}
local hovered
local LINE_GAP = 6
local function boxed()
return module.db.border or module.db.background > 0
end
local function step()
return lineHeight() + (boxed() and LINE_GAP or 0)
end
local function layout()
local height = step()
for i, line in ipairs(shown) do
line:ClearAllPoints()
line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD + (#shown - i) * height)
end
end
local function size()
frame:SetSize(WIDTH, module.db.lines * step() + PAD * 2)
end
local function sizeLine(line)
local height = lineHeight()
line:SetSize(WIDTH - PAD * 2, height)
line.icon:SetSize(height - 2, height - 2)
ns.Frames.StyleBox(line.box, module.db.border, module.db.background)
line.box:SetShown(boxed())
local font, _, flags = ChatFontNormal:GetFont()
if font then
line.text:SetFont(font, module.db.textSize, flags)
end
end
local function unhover(line)
if hovered == line then
hovered = nil
end
if GameTooltip:GetOwner() == line then
GameTooltip:Hide()
end
end
local function stopTimer(line)
if line.timer then
line.timer:Cancel()
line.timer = nil
end
end
local function release(line)
stopTimer(line)
unhover(line)
line:EnableMouse(false)
line:Hide()
for i, other in ipairs(shown) do
if other == line then
tremove(shown, i)
break
end
end
pool[#pool + 1] = line
if #shown == 0 and frame then
frame:Hide()
end
end
local function clear()
while #shown > 0 do
release(shown[1])
end
end
local function restart(line)
stopTimer(line)
local db = module.db
if db.fade and not line.sample and hovered ~= line then
line.timer = C_Timer.NewTimer(db.duration, function()
line.timer = nil
release(line)
layout()
end)
end
end
local function setMouse(line)
line:EnableMouse(module.db.mouse and not line.sample or false)
end
local function lineLink(line)
local kind = line.entry.kind
local link = (kind == "item" or kind == "currency") and line.entry.link
return ns.IsText(link, true) and link:match("|H(.-)|h") or nil
end
local function onEnter(line)
hovered = line
restart(line)
local link = lineLink(line)
if link and ns.Chat.HasTooltip(link) then
GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
GameTooltip:SetHyperlink(link)
end
end
local function onLeave(line)
unhover(line)
restart(line)
end
local function onMouseUp(line, button)
if button ~= "LeftButton" or not IsModifiedClick("CHATLINK") then
return
end
local kind = line.entry.kind
local link = (kind == "item" or kind == "currency") and line.entry.link
local util = _G.ChatFrameUtil
local insert = util and util.InsertLink or _G.ChatEdit_InsertLink
if ns.IsText(link, true) and insert then
insert(link)
end
end
local function newLine()
local line = CreateFrame("Frame", nil, frame)
line:SetScript("OnEnter", onEnter)
line:SetScript("OnLeave", onLeave)
line:SetScript("OnMouseUp", onMouseUp)
line:EnableMouse(false)
line.box = ns.Frames.StyledBox(line)
line.box:SetPoint("TOPLEFT", -4, 3)
line.box:SetPoint("BOTTOMRIGHT", 4, -3)
line.box:EnableMouse(false)
local content = CreateFrame("Frame", nil, line)
content:SetAllPoints()
content:SetFrameLevel(line.box:GetFrameLevel() + 1)
line.icon = content:CreateTexture(nil, "ARTWORK")
line.icon:SetPoint("LEFT")
line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
line.text = content:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
line.text:SetPoint("LEFT", line.icon, "RIGHT", 4, 0)
line.text:SetPoint("RIGHT")
line.text:SetJustifyH("LEFT")
line.text:SetWordWrap(false)
return line
end
local function paint(line)
local entry = line.entry
local text
if entry.kind == "money" then
text = entry.copper and ns.Money(entry.copper) or entry.money
elseif entry.kind == "honor" then
text = format("+%d %s", entry.count, _G.HONOR or "Honor")
elseif entry.kind == "skill" then
text = format("|cff8099ff%s %d|r", entry.link, entry.count)
else
text = entry.link
if entry.count > 1 then
text = format(L.LOOTLOG_COUNT, text, entry.count)
end
if entry.who then
text = format(L.LOOTLOG_WHO, entry.who, text)
end
-- Wished for (the Wishlist module, when it's on): say for whom.
local wish = entry.kind == "item" and ns.Wishlist and ns.Wishlist.enabled and ns.Wishlist.db.drops
and ns.Wishlist.WantedBy(entry.link)
if wish and L.WISHLIST_LOG_MARK then
text = text .. " " .. format(L.WISHLIST_LOG_MARK, table.concat(wish, ", "))
end
end
line.text:SetText(text)
line.icon:SetTexture(entry.icon or 134400)
end
local function sameLine(entry)
for i = #shown, 1, -1 do
local line = shown[i]
local other = line.entry
if other.kind == entry.kind and other.link == entry.link and other.who == entry.who
and GetTime() - line.at <= MERGE and not line.sample then
return line
end
end
end
local function add(entry, sample)
local line = not sample and entry.kind ~= "skill" and sameLine(entry)
if line then
local other = line.entry
if entry.kind == "money" then
if other.copper and entry.copper then
other.copper = other.copper + entry.copper
else
other.copper, other.money = entry.copper, entry.money
end
else
other.count = other.count + entry.count
end
for i, up in ipairs(shown) do
if up == line then
tremove(shown, i)
break
end
end
else
line = tremove(pool) or newLine()
line.entry = {
kind = entry.kind, link = entry.link, count = entry.count, who = entry.who,
copper = entry.copper, money = entry.money,
}
if entry.kind == "item" then
local _, icon = itemInfo(entry.link)
line.entry.icon = icon
elseif entry.kind == "currency" then
local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfoFromLink
and C_CurrencyInfo.GetCurrencyInfoFromLink(entry.link)
line.entry.icon = info and info.iconFileID
elseif entry.kind == "honor" then
local faction = UnitFactionGroup("player")
line.entry.icon = faction == "Horde" and "Interface\\PVPFrame\\PVP-Currency-Horde"
or "Interface\\PVPFrame\\PVP-Currency-Alliance"
elseif entry.kind == "skill" then
line.entry.icon = SKILL_ICON
else
line.entry.icon = COIN_ICON
end
end
line.sample = sample
line.at = GetTime()
shown[#shown + 1] = line
while #shown > module.db.lines do
release(shown[1])
end
sizeLine(line)
paint(line)
frame:Show()
line:Show()
setMouse(line)
restart(line)
layout()
end
local function onLoot(event, text)
local entry
if event == HONOR_EVENT then
entry = parseHonor(text)
elseif event == SKILL_EVENT then
entry = parseSkill(text)
else
entry = ns.Loot.ParseCached(event, text)
end
if entry and wanted(entry) then
add(entry)
end
end
local function chatFilter(_, event, text)
local entry = ns.Loot.ParseCached(event, text)
return entry ~= nil and wanted(entry) and true or false
end
local function setChatFilter(on)
for _, event in ipairs(EVENTS) do
if on then
ns.Chat.AddFilter(event, chatFilter)
else
ns.Chat.RemoveFilter(event, chatFilter)
end
end
end
local function newFrame()
local f = ns.Frames.StyledBox(UIParent)
f:EnableMouse(false)
f:Hide()
return f
end
local function place()
size()
frame:SetScale(module.db.scale / 100)
ns.Frames.StyleBox(frame, false, 0)
ns.EditMode.Place(frame, module.db.x, module.db.y)
while #shown > module.db.lines do
release(shown[1])
end
for _, line in ipairs(shown) do
sizeLine(line)
end
layout()
end
local SAMPLES = {
{ id = ns.GameData.Item(2589, "Linen Cloth"), count = 4 },
{ id = ns.GameData.Item(2770, "Copper Ore"), count = 2 },
{ id = ns.GameData.Item(2318, "Light Leather"), count = 1 },
}
local SAMPLE_COPPER = 12345
local function showSamples(asLoot)
clear()
for _, sample in ipairs(SAMPLES) do
local _, link = C_Item.GetItemInfo(sample.id)
if link then
add({ kind = "item", link = link, count = sample.count }, not asLoot)
end
end
add({ kind = "money", copper = SAMPLE_COPPER }, not asLoot)
end
local function loadSamples()
if C_Item.RequestLoadItemDataByID then
for _, sample in ipairs(SAMPLES) do
C_Item.RequestLoadItemDataByID(sample.id)
end
end
end
local function editMode(active)
if active then
showSamples()
else
clear()
end
end
local function tidy()
if not frame then
return
end
if not ns.EditMode.IsActive() then
for i = #shown, 1, -1 do
if shown[i].sample then
release(shown[i])
end
end
layout()
end
frame:SetShown(#shown > 0)
end
local tidySoon = ns.Frames.Coalesce(tidy, 1, module)
module.actions = {
{ name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.LOOTLOG_SAMPLE_DESC,
fn = function()
if frame then
showSamples(true)
end
end },
}
module.screenshot = {
id = "lootlog",
name = L.LOOTLOG_TITLE,
open = showSamples,
isShown = function() return frame and frame:IsVisible() and #shown > 0 or false end,
close = clear,
}
function module:OnEnable()
frame = frame or newFrame()
place()
frame:SetShown(#shown > 0)
loadSamples()
for _, event in ipairs(EVENTS) do
if ns.HasEvent(event) then
self:On(event, onLoot)
end
end
for _, event in ipairs({ HONOR_EVENT, SKILL_EVENT }) do
if ns.HasEvent(event) then
self:On(event, onLoot)
end
end
setChatFilter(self.db.hideInChat)
ns.EditMode.RegisterModule(self, frame, L.LOOTLOG_TITLE, place, function(active)
editMode(active)
if not active then
tidySoon()
end
end)
self:On("PLAYER_ENTERING_WORLD", tidySoon)
tidySoon()
end
function module:OnDisable()
setChatFilter(false)
if frame then
ns.EditMode.Unregister(frame)
clear()
frame:Hide()
end
end
function module:OnOptionChanged(option)
if option == "hideInChat" then
setChatFilter(self.db.hideInChat)
elseif option == "mouse" then
for _, line in ipairs(shown) do
setMouse(line)
end
local held = hovered
if held and not self.db.mouse then
unhover(held)
restart(held)
end
elseif option == "fade" or option == "duration" then
for _, line in ipairs(shown) do
restart(line)
end
elseif frame then
place()
end
end
