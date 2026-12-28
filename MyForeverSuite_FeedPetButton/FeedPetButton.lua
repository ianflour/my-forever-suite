local _, ns = ...
-- Feed Pet Button: one button (and a key) that casts Feed Pet on food from your bags. It picks
-- food your pet eats: the game doesn't say which food a pet eats, so the button learns, per kind
-- of pet, from the game's "doesn't like that food" and "level too low" answers, and moves on to
-- the next food. Its ring shows how happy the pet is. Shift-right-click: never use this food.
local CreateFrame, UIParent, GameTooltip, InCombatLockdown = CreateFrame, UIParent, GameTooltip, InCombatLockdown
local format, pairs, ipairs, sort, time = string.format, pairs, ipairs, table.sort, time
local L = ns.L
local module = ns.NewModule("FeedPetButton", L.FEEDPETBUTTON_DESC, {
enabled = false,
scale = 100,
learned = {}, -- [family] = { [itemID] = "diet" or pet level the food was too low for }
skipped = {}, -- [itemID] = true: never use
})
module.title = L.FEEDPETBUTTON_TITLE
module.category = "character"
module.added = "1.12.0"
module.internal = {}
local internal = module.internal
local BUTTON = "MyForeverSuiteFeedPetButton"
local BINDING = "CLICK " .. BUTTON .. ":LeftButton"
BINDING_HEADER_MYFOREVERSUITE = ns.title
_G["BINDING_NAME_" .. BINDING] = L.FEEDPETBUTTON_BINDING
local FEED_PET, FOOD_SPELL = 6991, 433
local MEAT_CLASS, MEAT_SUBCLASS = 7, 8 -- trade goods: meat (raw meat pets eat)
local ICON_SIZE = 36

local function spellName(id)
local name = _G.C_Spell and _G.C_Spell.GetSpellName and _G.C_Spell.GetSpellName(id)
or _G.GetSpellInfo and _G.GetSpellInfo(id)
return ns.IsText(name, true) and name or nil
end
local function family()
local f = _G.UnitCreatureFamily and _G.UnitCreatureFamily("pet")
return ns.IsText(f, true) and f or "?"
end
local function petLevel()
local level = _G.UnitLevel("pet")
return ns.IsNumber(level) and level or 0
end
local function learnedFor(fam)
local all = module.db.learned
all[fam] = all[fam] or {}
return all[fam]
end
-- Whether the pet (its kind and level) can't eat an item, from what was learned.
function internal.Refused(itemID, fam, level)
local said = learnedFor(fam or family())[itemID]
if said == "diet" then
return true
end
return ns.IsNumber(said) and (level or petLevel()) >= said
end
-- Food in the bags: { itemID, bag, slot, count, level, icon }.
function internal.IsFood(itemID)
local _, _, _, _, _, classID, subclassID = _G.C_Item.GetItemInfoInstant(itemID)
if classID == MEAT_CLASS and subclassID == MEAT_SUBCLASS then
return true
end
local spell = _G.C_Item.GetItemSpell and _G.C_Item.GetItemSpell(itemID)
return spell ~= nil and spell == spellName(FOOD_SPELL)
end
function internal.Foods()
local list, seen = {}, {}
for bag = 0, (_G.NUM_BAG_SLOTS or 4) do
for slot = 1, (_G.C_Container.GetContainerNumSlots(bag) or 0) do
local info = _G.C_Container.GetContainerItemInfo(bag, slot)
local id = info and info.itemID
if id and not seen[id] and not module.db.skipped[id] and internal.IsFood(id) then
seen[id] = true
local _, _, _, level = _G.C_Item.GetItemInfo(id)
list[#list + 1] = { id = id, bag = bag, slot = slot, icon = info.iconFileID,
count = _G.C_Item.GetItemCount(id) or info.stackCount or 1, level = ns.IsNumber(level) and level or 0 }
end
end
end
return list
end
-- The food to use: not refused; among those close to the pet's level, the lowest (good food is
-- kept for you), else the highest there is.
function internal.Pick(foods, fam, level)
level = level or petLevel()
local usable = {}
for _, food in ipairs(foods) do
if not internal.Refused(food.id, fam, level) then
usable[#usable + 1] = food
end
end
sort(usable, function(a, b)
local aGood, bGood = a.level >= level - 10, b.level >= level - 10
if aGood ~= bGood then
return aGood
end
if aGood then
return a.level < b.level
end
return a.level > b.level
end)
return usable[1]
end

-- What the game answered to the last feeding.
local tried, triedAt
function internal.OnError(_, _, message)
if not (tried and triedAt and time() - triedAt <= 3 and ns.IsText(message, true)) then
return
end
local fam = family()
if message == _G.SPELL_FAILED_WRONG_PET_FOOD or message == _G.ERR_PET_DOESNT_LIKE_FOOD then
learnedFor(fam)[tried] = "diet"
elseif message == _G.SPELL_FAILED_FOOD_LOWLEVEL then
learnedFor(fam)[tried] = petLevel()
else
return
end
tried = nil
internal.Update()
end

local button, current
local function hasPet()
return _G.UnitExists("pet") and not _G.UnitIsDead("pet")
end
local HAPPY = { { 1, 0.2, 0.2 }, { 1, 0.85, 0.1 }, { 0.2, 1, 0.2 } }
local function petHappiness()
local get = _G.C_PetInfo and _G.C_PetInfo.GetPetHappiness or _G.GetPetHappiness
if get then
return get()
end
end
local function petDiet()
local P = _G.C_PetInfo
if P and P.GetPetFoodTypes then
local list = P.GetPetFoodTypes()
return type(list) == "table" and list or nil
end
return _G.GetPetFoodTypes and { _G.GetPetFoodTypes() }
end
local function draw()
if not button then
return
end
local food = current
button.icon:SetTexture(food and food.icon or 132165)
button.icon:SetDesaturated(food == nil)
button.Count:SetText(food and food.count > 1 and food.count or "")
local happiness = petHappiness()
local c = ns.IsNumber(happiness) and HAPPY[happiness]
button.ring:SetShown(c and true or false)
if c then
button.ring:SetVertexColor(c[1], c[2], c[3])
end
local key = _G.GetBindingKey(BINDING)
button.HotKey:SetText(key and _G.GetBindingText(key, nil, true) or "")
button:SetAlpha((hasPet() or module.editing) and 1 or 0)
end
local applying = false
function internal.Update()
local foods = hasPet() and internal.Foods() or {}
current = hasPet() and internal.Pick(foods) or nil
draw()
if applying then
return
end
applying = true
ns.AfterCombat(function()
applying = false
if not button then
return
end
local food = module.enabled and hasPet() and current
local feed = spellName(FEED_PET)
button:SetAttribute("type1", food and feed and "macro" or nil)
-- By item id, not bag and slot: the macro can't change in combat, and bags shift while you loot.
button:SetAttribute("macrotext1", food and feed and format("/cast %s\n/use item:%d", feed, food.id) or nil)
button:EnableMouse(hasPet() or module.editing or false)
end)
end
local function onEnter(self)
GameTooltip:SetOwner(self, "ANCHOR_LEFT")
GameTooltip:SetText(L.FEEDPETBUTTON_TITLE)
if current then
GameTooltip:AddLine(format(L.FEEDPETBUTTON_FOOD, _G.C_Item.GetItemNameByID(current.id) or ("#" .. current.id), current.count), 1, 1, 1)
else
GameTooltip:AddLine(L.FEEDPETBUTTON_NO_FOOD, 1, 0.4, 0.4, true)
end
local happiness, damage, loyalty = petHappiness()
if ns.IsNumber(happiness) then
GameTooltip:AddLine(format(L.FEEDPETBUTTON_HAPPY, _G["PET_HAPPINESS" .. happiness] or happiness, damage or 100), 1, 0.82, 0)
end
local diet = petDiet()
if diet and #diet > 0 then
GameTooltip:AddLine(format(L.FEEDPETBUTTON_DIET, table.concat(diet, ", ")), 0.8, 0.8, 0.8, true)
end
GameTooltip:AddLine(L.FEEDPETBUTTON_HINT, 0.25, 1, 0.25, true)
GameTooltip:Show()
end
local function onPostClick(_, mouse)
if mouse == "LeftButton" and current then
tried, triedAt = current.id, time()
elseif mouse == "RightButton" and _G.IsShiftKeyDown() and current then
module.db.skipped[current.id] = true
ns.Print(format(L.FEEDPETBUTTON_SKIPPED, _G.C_Item.GetItemNameByID(current.id) or current.id))
internal.Update()
end
end
local function place()
if not button or InCombatLockdown() then
return
end
button:SetScale(module.db.scale / 100)
if module.db.x and module.db.y then
ns.EditMode.Place(button, module.db.x, module.db.y)
else
button:ClearAllPoints()
button:SetPoint("BOTTOM", UIParent, "BOTTOM", -260, 140)
end
end
local function build()
button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
button:SetSize(ICON_SIZE, ICON_SIZE)
button:SetFrameStrata("MEDIUM")
button:RegisterForClicks("AnyUp", "AnyDown")
button.icon = button:CreateTexture(nil, "BORDER")
button.icon:SetAllPoints()
button.ring = button:CreateTexture(nil, "OVERLAY")
button.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
button.ring:SetBlendMode("ADD")
button.ring:SetSize(ICON_SIZE * 1.8, ICON_SIZE * 1.8)
button.ring:SetPoint("CENTER")
button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
button.Count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
button.Count:SetPoint("BOTTOMRIGHT", -2, 2)
button.HotKey = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
button.HotKey:SetPoint("TOPRIGHT", -2, -3)
-- Long bindings ("SHIFT-MOUSEWHEELUP") stay on the icon and end in "...".
button.HotKey:SetSize(ICON_SIZE - 4, 10)
button.HotKey:SetJustifyH("RIGHT")
button.HotKey:SetWordWrap(false)
button:SetScript("OnEnter", onEnter)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)
button:SetScript("PostClick", onPostClick)
end
local queue = ns.Frames.Coalesce(function() internal.Update() end, 0.3, module)
module.actions = {
{ name = L.FEEDPETBUTTON_BIND_NAME, button = L.FEEDPETBUTTON_BIND, description = L.FEEDPETBUTTON_BIND_DESC,
fn = ns.Keys.OpenBindings },
{ name = L.FEEDPETBUTTON_FORGET, button = L.FEEDPETBUTTON_FORGET_BUTTON, description = L.FEEDPETBUTTON_FORGET_DESC,
fn = function()
wipe(module.db.learned)
wipe(module.db.skipped)
internal.Update()
end },
}
function module:IsAvailable()
local _, class = _G.UnitClass("player")
return class == "HUNTER"
end
function module:OnEnable()
self:OnUnit("UNIT_PET", { "player" }, queue)
if ns.HasEvent("UNIT_HAPPINESS") then
self:OnUnit("UNIT_HAPPINESS", { "pet" }, draw)
end
self:OnUnit("UNIT_LEVEL", { "pet" }, queue)
self:On("BAG_UPDATE_DELAYED", queue)
self:On("PET_UI_UPDATE", queue)
self:On("UPDATE_BINDINGS", draw)
self:On("UI_ERROR_MESSAGE", internal.OnError)
self:On("PLAYER_ENTERING_WORLD", queue)
ns.AfterCombat(function()
if not module.enabled then
return
end
if not button then
build()
end
place()
ns.EditMode.RegisterModule(module, button, L.FEEDPETBUTTON_TITLE, place, function(active)
module.editing = active and true or false
internal.Update()
end)
internal.Update()
end)
end
function module:OnDisable()
current = nil
if button then
button:SetAlpha(0)
end
ns.AfterCombat(function()
if button and not module.enabled then
ns.EditMode.Unregister(button)
button:SetAttribute("type1", nil)
button:EnableMouse(false)
end
end)
end
