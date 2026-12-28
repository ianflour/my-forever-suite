local _, ns = ...
local _G, ipairs, pairs, type, format, sort, concat, tonumber = _G, ipairs, pairs, type, string.format, table.sort,
table.concat, tonumber
local L = ns.L
-- What every character of yours carries: bags, bank (as last seen), mailbox and what they wear,
-- kept for all of them. Item tooltips name who has how many; /alts finds an item across them. Give
-- each kind of item a banker (/alts banker <kind> <name>) and the mailbox gets a button that
-- addresses a letter to the banker and attaches what's theirs (you press Send).
local module = ns.NewModule("AltItems", L.ALTITEMS_DESC, {
enabled = false,
chars = {},
bankers = {},
tooltip = true,
current = false,
window = {},
})
module.title = L.ALTITEMS_TITLE
module.category = "items"
module.added = "1.12.0"
module.options = {
{ key = "tooltip", name = L.ALTITEMS_TOOLTIP, description = L.ALTITEMS_TOOLTIP_DESC },
{ key = "current", name = L.ALTITEMS_CURRENT, description = L.ALTITEMS_CURRENT_DESC },
}
module.internal = {}
local internal = module.internal
-- Item kinds a banker can take, by item class id.
local KINDS = {
{ "trade", 7 }, { "consumable", 0 }, { "recipe", 9 }, { "reagent", 5 }, { "gem", 3 }, { "armor", 4 },
{ "weapon", 2 }, { "quest", 12 }, { "misc", 15 }, { "container", 1 },
}
internal.KINDS = KINDS
local MAIL_ATTACHMENTS = 12

-- Keys are "Name-Realm" with the realm's spaces taken out (UnitFullName's form), whichever API gave the realm.
local function normalKey(key)
return (key:gsub("%s", ""))
end
internal.normalKey = normalKey
local function charKey()
local name, realm = _G.UnitFullName("player")
if not ns.IsText(name, true) then
return nil
end
return normalKey(name .. "-" .. (ns.IsText(realm, true) and realm or (_G.GetRealmName() or "?")))
end
internal.charKey = charKey
-- Older versions could save a realm with spaces (GetRealmName): move those to the spaceless key.
function internal.MigrateKeys()
local chars = module.db.chars
local moved = {}
for key, char in pairs(chars) do
local fixed = normalKey(key)
if fixed ~= key then
moved[key] = fixed
if not chars[fixed] or (char.at or 0) > (chars[fixed].at or 0) then
chars[fixed] = char
end
end
end
for key in pairs(moved) do
chars[key] = nil
end
for kind, banker in pairs(module.db.bankers) do
module.db.bankers[kind] = normalKey(banker)
end
end
local function record()
local key = charKey()
if not key then
return nil
end
local chars = module.db.chars
local char = chars[key]
if not char then
char = { bags = {}, bank = {}, mail = {}, worn = {} }
chars[key] = char
end
local _, class = _G.UnitClass("player")
char.class = class
return char
end
local function containerItems(bags)
local C = _G.C_Container
local items = {}
for _, bag in ipairs(bags) do
local slots = C.GetContainerNumSlots(bag) or 0
for slot = 1, slots do
local info = C.GetContainerItemInfo(bag, slot)
local id = type(info) == "table" and info.itemID
if id then
items[id] = (items[id] or 0) + (info.stackCount or 1)
end
end
end
return items
end
-- Forever's Enum.BagIndex: -1 is the keyring, 5 the reagent bag, 6-14 the character bank tabs.
local function bagIndex()
return _G.Enum and _G.Enum.BagIndex or {}
end
local function bagIds()
local B = bagIndex()
local last = _G.NUM_BAG_SLOTS or 4
local list = {}
for bag = 0, last do
list[#list + 1] = bag
end
if type(B.ReagentBag) == "number" and B.ReagentBag > last then
list[#list + 1] = B.ReagentBag
end
return list
end
internal.bagIds = bagIds
local function bankIds()
local B = bagIndex()
local list = {}
if B.CharacterBankTab_1 then
for i = 1, 9 do
local id = B["CharacterBankTab_" .. i]
if type(id) == "number" then
list[#list + 1] = id
end
end
return list
end
-- Classic layout: the bank container (-1 there) and the bank bags after the bag slots.
list[1] = B.Bank or _G.BANK_CONTAINER or -1
local first = (_G.NUM_BAG_SLOTS or 4) + 1
for bag = first, first + (_G.NUM_BANKBAGSLOTS or 7) - 1 do
list[#list + 1] = bag
end
return list
end
internal.bankIds = bankIds
local function saveBags()
local char = record()
if not char then
return
end
char.bags = containerItems(bagIds())
local worn = {}
for slot = 1, 19 do
local id = _G.GetInventoryItemID("player", slot)
if id then
worn[id] = (worn[id] or 0) + 1
end
end
char.worn = worn
char.money = _G.GetMoney()
char.at = _G.time()
end
local bankOpen = false
local function saveBank()
local char = bankOpen and record()
if char then
char.bank = containerItems(bankIds())
end
end
local function saveMail()
local char = record()
if not (char and _G.GetInboxNumItems) then
return
end
local mail = {}
for i = 1, _G.GetInboxNumItems() do
for a = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
local _, id, _, count = _G.GetInboxItem(i, a)
if id then
mail[id] = (mail[id] or 0) + (count or 1)
end
end
end
char.mail = mail
end

-- Who has an item: { { key, class, bags, bank, mail, worn, total } }, most first.
-- Runs on every item tooltip: a table only for characters that hold the item.
local PLACES = { "bags", "bank", "mail", "worn" }
local function heldIn(char, place, item)
local items = char[place]
return items and items[item] or 0
end
local function byTotal(a, b)
return a.total > b.total
end
function internal.Holders(item, skipCurrent)
local list = {}
local me = charKey()
for key, char in pairs(module.db.chars) do
if not (skipCurrent and key == me) then
local bags, bank, mail, worn = heldIn(char, "bags", item), heldIn(char, "bank", item),
heldIn(char, "mail", item), heldIn(char, "worn", item)
local total = bags + bank + mail + worn
if total > 0 then
list[#list + 1] = { key = key, class = char.class, total = total, bags = bags, bank = bank, mail = mail,
worn = worn }
end
end
end
sort(list, byTotal)
return list
end
local function colored(key, class)
local color = _G.RAID_CLASS_COLORS and class and _G.RAID_CLASS_COLORS[class]
local name = key:match("^([^%-]+)") or key
return color and color.WrapTextInColorCode and color:WrapTextInColorCode(name) or name
end
function internal.Where(entry)
local parts = {}
for _, place in ipairs(PLACES) do
if entry[place] > 0 then
parts[#parts + 1] = format("%s %d", L["ALTITEMS_" .. place:upper()], entry[place])
end
end
return concat(parts, ", ")
end
local function onTooltip(tooltip, data)
if not (module.enabled and module.db.tooltip) then
return
end
local item = ns.ItemTooltip.ItemID(data)
local holders = item and internal.Holders(item, not module.db.current)
if not (holders and #holders > 0) then
return
end
local total = 0
for i, entry in ipairs(holders) do
total = total + entry.total
if i <= 6 then
ns.ItemTooltip.AddInfo(tooltip, colored(entry.key, entry.class), format("%d  |cff999999(%s)|r", entry.total,
internal.Where(entry)), "right", "white")
end
end
if #holders > 1 then
ns.ItemTooltip.AddInfo(tooltip, L.ALTITEMS_TOTAL, tostring(total), "right", "white")
end
end

-- Bankers: which character takes which kind.
function internal.KindOf(item)
local _, _, _, _, _, classID = _G.C_Item.GetItemInfoInstant(item)
for _, kind in ipairs(KINDS) do
if kind[2] == classID then
return kind[1]
end
end
return nil
end
-- The bag items that belong with another character: { banker = { { bag, slot }, ... } }.
function internal.ForBankers()
local me = charKey()
local out = {}
local C = _G.C_Container
for _, bag in ipairs(bagIds()) do
for slot = 1, C.GetContainerNumSlots(bag) or 0 do
local info = C.GetContainerItemInfo(bag, slot)
local id = type(info) == "table" and not info.isBound and info.itemID
local banker = id and module.db.bankers[internal.KindOf(id) or ""]
if banker and banker ~= me then
out[banker] = out[banker] or {}
local list = out[banker]
list[#list + 1] = { bag, slot }
end
end
end
return out
end
local mailButton
local function fillMail()
if _G.InCombatLockdown() then
return
end
local banker, slots = next(internal.ForBankers())
if not banker then
module:Print(L.ALTITEMS_NOTHING_TO_MAIL)
return
end
local name = banker:match("^([^%-]+)") or banker
local box = _G.SendMailNameEditBox
if box then
box:SetText(name)
end
local subject = _G.SendMailSubjectEditBox
if subject then
subject:SetText(L.ALTITEMS_MAIL_SUBJECT)
end
local C = _G.C_Container
for i = 1, math.min(#slots, MAIL_ATTACHMENTS) do
_G.ClearCursor()
C.PickupContainerItem(slots[i][1], slots[i][2])
_G.ClickSendMailItemButton()
end
module:Print(format(L.ALTITEMS_MAILED, math.min(#slots, MAIL_ATTACHMENTS), name))
end
local function onMailShow()
saveMail()
local parent = _G.SendMailFrame
if not parent then
return
end
if not mailButton then
mailButton = ns.Frames.Button(parent, L.ALTITEMS_MAIL_BUTTON, 120, fillMail)
mailButton:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 70, 2)
end
mailButton:SetShown(next(module.db.bankers) ~= nil)
end

-- The search window.
local window
local function results(text)
local lines = {}
text = (text or ""):lower()
if text == "" then
lines[1] = L.ALTITEMS_SEARCH_HINT
local names = {}
for key in pairs(module.db.chars) do
names[#names + 1] = key
end
sort(names)
for _, key in ipairs(names) do
local char = module.db.chars[key]
lines[#lines + 1] = format("%s: %s", colored(key, char.class), ns.Money(char.money or 0))
end
local kinds = {}
for kind, banker in pairs(module.db.bankers) do
kinds[#kinds + 1] = format("%s > %s", kind, banker)
end
sort(kinds)
if #kinds > 0 then
lines[#lines + 1] = " "
lines[#lines + 1] = "|cffffd200" .. L.ALTITEMS_BANKERS .. "|r  " .. concat(kinds, ", ")
end
return lines
end
local found = {}
for _, char in pairs(module.db.chars) do
for _, place in ipairs({ "bags", "bank", "mail", "worn" }) do
for id in pairs(char[place] or {}) do
local name = _G.C_Item.GetItemNameByID(id)
if ns.IsText(name, true) and name:lower():find(text, 1, true) then
found[id] = name
end
end
end
end
local ids = {}
for id in pairs(found) do
ids[#ids + 1] = id
end
sort(ids, function(a, b) return found[a] < found[b] end)
for i = 1, math.min(#ids, 60) do
local id = ids[i]
local parts = {}
for _, entry in ipairs(internal.Holders(id)) do
parts[#parts + 1] = format("%s %d", colored(entry.key, entry.class), entry.total)
end
lines[#lines + 1] = format("|cffffd200%s|r: %s", found[id], concat(parts, ", "))
end
if #ids == 0 then
lines[#lines + 1] = L.ALTITEMS_NONE_FOUND
end
return lines
end
internal.Results = results
local function redraw()
if window and window:IsShown() then
window.text:SetText(concat(results(window.search:GetText()), "\n"))
window.child:SetHeight(window.text:GetStringHeight() + 10)
end
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteAltItems", L.ALTITEMS_TITLE, {
width = 440, height = 420, resize = { 320, 220, 900, 900 },
layout = function() return module.db.window end,
})
window.search = CreateFrame("EditBox", nil, window, "SearchBoxTemplate")
window.search:SetSize(200, 20)
window.search:SetPoint("TOPLEFT", 70, -34)
window.search:HookScript("OnTextChanged", redraw)
local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 14, -64)
scroll:SetPoint("BOTTOMRIGHT", -32, 12)
window.child = CreateFrame("Frame", nil, scroll)
window.child:SetSize(380, 400)
scroll:SetScrollChild(window.child)
window.text = window.child:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
window.text:SetPoint("TOPLEFT", 4, -4)
window.text:SetJustifyH("LEFT")
window.text:SetSpacing(3)
scroll:SetScript("OnSizeChanged", function(_, width)
if ns.IsNumber(width) then
window.child:SetWidth(width)
window.text:SetWidth(width - 8)
end
end)
window:SetScript("OnShow", redraw)
window:Hide()
end
function module.Toggle(search)
if not window then
makeWindow()
end
if search and search ~= "" then
window.search:SetText(search)
window:Show()
return
end
window:SetShown(not window:IsShown())
end
-- /alts [search] · /alts banker <kind> <name> · /alts banker <kind> (clears)
local function slash(text)
text = text or ""
local kind, name = text:match("^banker%s+(%a+)%s*(%S*)")
if kind then
local known = false
for _, k in ipairs(KINDS) do
known = known or k[1] == kind
end
if not known then
local names = {}
for _, k in ipairs(KINDS) do
names[#names + 1] = k[1]
end
module:Print(format(L.ALTITEMS_KINDS, concat(names, ", ")))
return
end
if name == "" then
module.db.bankers[kind] = nil
module:Print(format(L.ALTITEMS_BANKER_CLEARED, kind))
return
end
local realm = _G.GetRealmName() or "?"
module.db.bankers[kind] = normalKey(name:find("-", 1, true) and name or (name .. "-" .. realm))
module:Print(format(L.ALTITEMS_BANKER_SET, kind, name))
return
end
module.Toggle(text)
end
module.actions = {
{ name = L.ALTITEMS_OPEN, button = L.ALTITEMS_OPEN_BUTTON, description = L.ALTITEMS_OPEN_DESC,
fn = function() module.Toggle() end },
ns.Slash.MacroAction(L.ALTITEMS_MACRO_WHAT, "Alt Items - MFS", "INV_Misc_Bag_10", "/alts"),
{ name = L.ALTITEMS_FORGET, button = L.ALTITEMS_FORGET_BUTTON, description = L.ALTITEMS_FORGET_DESC,
confirm = L.ALTITEMS_FORGET_CONFIRM, fn = function()
local me = charKey()
for key in pairs(module.db.chars) do
if key ~= me then
module.db.chars[key] = nil
end
end
redraw()
end },
}
local queueBags = ns.Frames.Coalesce(saveBags, 1, module)
local queueBank = ns.Frames.Coalesce(saveBank, 0.5, module)
function module:OnEnable()
internal.MigrateKeys()
self:On("BAG_UPDATE_DELAYED", queueBags)
self:On("PLAYER_EQUIPMENT_CHANGED", queueBags)
self:On("PLAYER_MONEY", queueBags)
self:On("PLAYER_ENTERING_WORLD", queueBags)
self:On("BANKFRAME_OPENED", function()
bankOpen = true
saveBank()
end)
self:On("BANKFRAME_CLOSED", function()
saveBank()
bankOpen = false
end)
self:On("PLAYERBANKSLOTS_CHANGED", queueBank)
self:On("BAG_UPDATE", function() if bankOpen then queueBank() end end)
self:On("MAIL_SHOW", onMailShow)
self:On("MAIL_INBOX_UPDATE", saveMail)
ns.ItemTooltip.OnInfo(onTooltip, self)
ns.Slash.Add("MFSALTS", "/alts", slash, L.ALTITEMS_SLASH_HELP)
queueBags()
end
function module:OnDisable()
ns.Slash.Remove("MFSALTS", "/alts")
if window then
window:Hide()
end
if mailButton then
mailButton:Hide()
end
end
