local _, ns = ...
local _G, pairs, ipairs, tonumber, CreateFrame = _G, pairs, ipairs, tonumber, CreateFrame
local setmetatable, pcall = setmetatable, pcall
local GetInventoryItemLink, GetInventorySlotInfo = GetInventoryItemLink, GetInventorySlotInfo
local C_Item = C_Item
local L = ns.L
local module = ns.modules.CharacterWindow
local internal = module.internal
local ENCHANTABLE = ns.GameData.New("enchantable", ns.Data.enchantable, { label = "Enchantable items" })
local INSPECT = "Blizzard_InspectUI"
local INSET = 2
local CORNERS = { RIGHT = "BOTTOMRIGHT", LEFT = "BOTTOMLEFT", BOTTOM = "BOTTOMLEFT" }
local player = setmetatable({}, { __mode = "k" })
local inspect = setmetatable({}, { __mode = "k" })
local playerHolder, inspectHolder
local waiting
local function on()
return module.enabled and (module.db.itemLevel or module.db.enchants) and true or false
end
local function inspectOn()
return on() and module.db.inspect and true or false
end
local function kindOf(link)
local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
if classID == ns.Equipment.WEAPON and subclassID then
return "weapon:" .. subclassID
end
return equipLoc
end
local function enchantOf(link)
return tonumber(link:match("item:%-?%d+:(%d+)")) or 0
end
local function makeMarks(holder, button, slot, side)
local frame = CreateFrame("Frame", nil, holder)
frame:SetAllPoints(button)
frame:SetFrameLevel(button:GetFrameLevel() + 2)
local level = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
level:SetPoint("TOPLEFT", INSET, -INSET)
local enchant = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
local corner = CORNERS[side]
enchant:SetPoint(corner, corner == "BOTTOMRIGHT" and -INSET or INSET, INSET)
enchant:SetText(L.CHARACTERWINDOW_ENCHANT_MARK)
return { level = level, enchant = enchant, slot = slot }
end
local function build(holder, marks, prefix)
for side, names in pairs(internal.SIDES) do
for _, name in ipairs(names) do
local button = _G[prefix .. name .. "Slot"]
local ok, slot = pcall(GetInventorySlotInfo, name .. "Slot")
if button and ok and slot then
marks[button] = makeMarks(holder, button, slot, side)
end
end
end
end
local function show(marks, unit)
local link = unit and GetInventoryItemLink(unit, marks.slot)
if not ns.IsText(link, true) then
marks.level:Hide()
marks.enchant:Hide()
return
end
local level, quality
if module.db.itemLevel then
level, quality = ns.Equipment.ItemLevel(link)
if level == nil then
waiting = true
end
end
if level then
local color = ns.Colors.Quality(quality)
ns.Fonts.Set(marks.level, nil, module.db.itemLevelSize, module.db.itemLevelOutline,
module.db.itemLevelSmooth)
marks.level:SetText(level)
marks.level:SetTextColor(color.r, color.g, color.b)
end
marks.level:SetShown(level and true or false)
local color
if module.db.enchants then
local kind = kindOf(link)
if enchantOf(link) > 0 then
color = _G.GREEN_FONT_COLOR
if kind and ENCHANTABLE:Get(kind) == nil then
ENCHANTABLE:Learn(kind, true)
end
elseif kind and ENCHANTABLE:Get(kind) then
color = _G.RED_FONT_COLOR
end
end
if color then
marks.enchant:SetTextColor(color:GetRGB())
end
marks.enchant:SetShown(color and true or false)
end
local function updatePlayer()
if not (playerHolder and playerHolder:IsVisible()) then
return
end
for _, marks in pairs(player) do
show(marks, "player")
end
end
local function inspectUnit()
local frame = _G.InspectFrame
return frame and frame.unit
end
local function updateInspect()
if not (inspectHolder and inspectHolder:IsVisible()) then
return
end
local unit = inspectUnit()
for _, marks in pairs(inspect) do
show(marks, unit)
end
end
local function onInspectSlot(button)
local marks = inspect[button]
if marks and inspectHolder and inspectHolder:IsVisible() then
show(marks, inspectUnit())
end
end
local function buildInspect()
if inspectHolder or not _G.InspectPaperDollItemsFrame then
return
end
inspectHolder = CreateFrame("Frame", nil, _G.InspectPaperDollItemsFrame)
inspectHolder:SetAllPoints()
inspectHolder:SetScript("OnShow", updateInspect)
build(inspectHolder, inspect, "Inspect")
module:Hook("InspectPaperDollItemSlotButton_Update", onInspectSlot)
end
local function onInspectLoaded()
if inspectOn() then
buildInspect()
internal.updateDetails()
end
end
local function onItemInfo()
if not waiting then
return
end
waiting = false
updatePlayer()
updateInspect()
end
function internal.updateDetails()
local shown = on()
if shown and not playerHolder and _G.PaperDollItemsFrame and internal.Opened() then
playerHolder = CreateFrame("Frame", nil, _G.PaperDollItemsFrame)
playerHolder:SetAllPoints()
playerHolder:SetScript("OnShow", updatePlayer)
build(playerHolder, player, "Character")
end
if playerHolder then
playerHolder:SetShown(shown)
updatePlayer()
end
if inspectOn() then
if inspectHolder then
inspectHolder:Show()
updateInspect()
else
ns.AddOns.WhenLoaded(INSPECT, onInspectLoaded)
end
else
ns.AddOns.Cancel(INSPECT, onInspectLoaded)
if inspectHolder then
inspectHolder:Hide()
end
end
end
local function onInventory(_, unit)
if ns.IsText(unit) and unit == "player" then
updatePlayer()
end
end
module:OnWhile(function(db)
return db.itemLevel or db.enchants
end, {
PLAYER_EQUIPMENT_CHANGED = updatePlayer,
UNIT_INVENTORY_CHANGED = onInventory,
GET_ITEM_INFO_RECEIVED = onItemInfo,
})
