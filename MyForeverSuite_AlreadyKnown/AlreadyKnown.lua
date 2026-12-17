local _, ns = ...
local _G, type, strfind = _G, type, strfind
local C_Item = C_Item
local C_ToyBox = C_ToyBox
local GetTime = GetTime
local L = ns.L
local ItemButtons = ns.ItemButtons
local module = ns.NewModule("AlreadyKnown", L.ALREADYKNOWN_DESC, {
enabled = false,
style = "check",
corner = "BOTTOMLEFT",
size = 18,
padding = 1,
merchant = true,
auction = true,
bags = true,
mail = true,
loot = true,
})
module.title = L.ALREADYKNOWN_TITLE
module.category = "items"
local function hasCheck(db)
return db.style ~= "tint"
end
module.options = {
{
key = "style", name = L.ALREADYKNOWN_STYLE, description = L.ALREADYKNOWN_STYLE_DESC,
section = L.ALREADYKNOWN_SECTION_LOOK,
choices = {
{ "check", L.ALREADYKNOWN_STYLE_CHECK },
{ "tint", L.ALREADYKNOWN_STYLE_TINT },
{ "both", L.ALREADYKNOWN_STYLE_BOTH },
},
},
ItemButtons.CornerOption(L.ALREADYKNOWN_CORNER_DESC, L.ALREADYKNOWN_SECTION_LOOK, {
shown = hasCheck, added = "1.2.0",
conflicts = {
{
module = "UpgradeArrows", key = "corner", text = L.ICONMARK_CONFLICT_ARROW,
when = function(db, other)
return db.style ~= "tint" and db.corner == other.corner
end,
},
{
module = "UpgradeArrows", key = "downCorner", text = L.ICONMARK_CONFLICT_DOWN,
when = function(db, other)
return db.style ~= "tint" and other.downgrades and db.corner == other.downCorner
and other.downCorner ~= other.corner
end,
},
},
}),
ItemButtons.SizeOption(L.ALREADYKNOWN_SIZE, L.ALREADYKNOWN_SIZE_DESC, L.ALREADYKNOWN_SECTION_LOOK,
{ shown = hasCheck, added = "1.2.0" }),
ItemButtons.PaddingOption(L.ALREADYKNOWN_SECTION_LOOK, { shown = hasCheck, added = "1.2.0" }),
ItemButtons.PlaceOption("bags", L.ALREADYKNOWN_BAGS_DESC),
ItemButtons.PlaceOption("merchant", L.ALREADYKNOWN_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.ALREADYKNOWN_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.ALREADYKNOWN_LOOT_DESC, { changed = "0.9.0" }),
ItemButtons.PlaceOption("mail", L.ALREADYKNOWN_MAIL_DESC),
}
local TINT = { 0.45, 1, 0.45 }
local CHECK_TEXTURE = "Interface\\RaidFrame\\ReadyCheck-Ready"
local RECHECK = 10
local petKnown = _G.ITEM_PET_KNOWN and "^" .. ns.Text.FormatPattern(_G.ITEM_PET_KNOWN)
local function tooltipKnown(link)
local lines = ItemButtons.TooltipLines(link)
if not lines then
return nil
end
local alreadyKnown = _G.ITEM_SPELL_KNOWN
for i = 1, #lines do
local text = lines[i].leftText
if ns.IsText(text)
and (text == alreadyKnown or (petKnown and strfind(text, petKnown))) then
return true
end
end
return false
end
local RECIPE, MISC, GLYPH, BATTLE_PET = 9, 15, 16, 17
local PET, MOUNT = 2, 5
local kinds = {}
local function canBeKnown(itemID, classID, subclassID)
local can = kinds[itemID]
if can ~= nil then
return can
end
if classID == RECIPE or classID == GLYPH or classID == BATTLE_PET then
can = true
elseif classID == MISC and (subclassID == PET or subclassID == MOUNT) then
can = true
else
can = C_ToyBox and C_ToyBox.GetToyInfo and C_ToyBox.GetToyInfo(itemID) ~= nil or false
end
if can or (classID and classID ~= MISC) then
kinds[itemID] = can
end
return can
end
local known = {}
local checked = {}
local waiting = {}
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.ALREADYKNOWN_PART_LOOKUP)
local function check(key, test, arg)
if known[key] then
return true
end
local now = GetTime()
local last = checked[key]
if last and now - last < RECHECK then
return false
end
local result = Profiler.Call(PART_LOOKUP, test, arg)
if result then
known[key] = true
return true
elseif result == false then
checked[key] = now
elseif type(key) == "number" then
waiting[key] = true
end
return false
end
local function itemKnown(link)
if not link then
return false
end
local itemID, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
if not itemID or not canBeKnown(itemID, classID, subclassID) then
return false
end
return check(itemID, tooltipKnown, link)
end
local tints = ItemButtons.Overlays(function(icon)
return ItemButtons.Tint(icon, TINT)
end)
local checks = ItemButtons.Overlays(function(icon)
local check = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
check:SetTexture(CHECK_TEXTURE)
return check
end)
local function setMark(icon, on)
local db = module.db
local style = db.style
tints:Set(icon, on and style ~= "check")
local check = checks:Set(icon, on and style ~= "tint")
if check then
ItemButtons.PlaceMark(check, icon, db)
end
end
local function clearMarks()
tints:HideAll()
checks:HideAll()
end
local walk = ItemButtons.Walk(module, function(icon, link, place, itemID)
if place == "auction" then
link = link and itemID and "item:" .. itemID
end
setMark(icon, link and itemKnown(link))
end, { places = { "merchant", "auction", "bags", "loot" } })
local function mailLink(mailIndex, attachment)
local get = _G.GetInboxItemLink or (_G.C_Mail and _G.C_Mail.GetInboxItemLink)
return get and get(mailIndex, attachment)
end
local function mailKnown(mailIndex)
local any = false
for n = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
local link = mailLink(mailIndex, n)
if link then
if not itemKnown(link) then
return false
end
any = true
end
end
return any
end
local function updateInbox()
local inbox = _G.InboxFrame
if not inbox then
return
end
local perPage = _G.INBOXITEMS_TO_DISPLAY or 7
local on = module.db.mail
for i = 1, perPage do
local icon = _G["MailItem" .. i .. "ButtonIcon"]
setMark(icon, on and mailKnown(((inbox.pageNum or 1) - 1) * perPage + i))
end
end
local function updateOpenMail()
local inbox = _G.InboxFrame
local mailIndex = inbox and inbox.openMailID
local on = module.db.mail and mailIndex
for n = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
local icon = _G["OpenMailAttachmentButton" .. n .. "IconTexture"]
local link = on and mailLink(mailIndex, n)
setMark(icon, link and itemKnown(link))
end
end
local function refresh()
walk:Refresh()
local mail = _G.MailFrame
if mail and mail:IsShown() then
updateInbox()
updateOpenMail()
end
end
local refreshSoon = ns.Frames.Coalesce(function()
if module.enabled then
refresh()
end
end, 0.5, module)
local function onItemInfo(_, itemID)
local merchant, mail = _G.MerchantFrame, _G.MailFrame
if not ((itemID and waiting[itemID]) or (merchant and merchant:IsShown())
or (mail and mail:IsShown())) then
return
end
if itemID then
waiting[itemID] = nil
end
refreshSoon()
end
function module:OnEnable()
self:Hook(_G.InboxFrame, "Update", updateInbox)
self:Hook(_G.OpenMailFrame, "Update", updateOpenMail)
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
walk:Hook()
refresh()
end
function module:OnDisable()
walk:Stop()
clearMarks()
end
function module:OnOptionChanged()
if self.enabled then
refresh()
end
end
