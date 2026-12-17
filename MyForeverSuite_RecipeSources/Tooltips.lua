local _, ns = ...
local format, ipairs, pairs, concat, pcall, setmetatable = string.format, ipairs, pairs, table.concat, pcall,
setmetatable
local GameTooltip, UnitGUID = GameTooltip, UnitGUID
local L = ns.L
local module = ns.modules.RecipeSources
local internal = module.internal

local GRAY, WHITE, NORMAL = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR

-- ------------------------------------------------------------------ item tooltips

-- One line naming the best place to get a recipe.
local function sourceLine(spell)
local sources, extra = internal.Sources(spell)
local first = sources[1]
if not first then
return nil
end
local kind = internal.KIND_NAMES[first.kind]
local where = internal.MapName(first.map)
local text = first.name or ""
if first.kind == "drop" or first.kind == "object" then
local total = 0
for _, source in ipairs(sources) do
if source.kind == first.kind then
total = total + 1
end
end
total = total + (first.kind == "drop" and extra.dropsMore or extra.objectsMore)
if total > 1 then
text = format(L.RECIPESOURCES_AND_MORE, text, total - 1)
end
elseif where then
text = format("%s, %s", text, where)
end
return format("%s: %s", kind, text)
end

local function crafters(item)
local spells = internal.MadeBy(item)
if not spells then
return nil
end
local names, seen = {}, {}
for _, c in ipairs(internal.Characters()) do
for _, spell in ipairs(spells) do
if not seen[c.guid] and internal.Knows(c.guid, c.entry, spell) then
seen[c.guid] = true
names[#names + 1] = internal.ColoredName(c.entry)
end
end
end
return #names > 0 and concat(names, ", ") or nil, spells
end

local function addItem(tooltip, data)
if not module.enabled then
return
end
local id = ns.ItemTooltip.ItemID(data)
if not id then
return
end
local db = module.db
local spell = internal.SpellOfItem(id)
if spell then
if db.recipeTooltip then
for _, line in ipairs(internal.CharacterLines(spell)) do
tooltip:AddLine(line, WHITE.r, WHITE.g, WHITE.b, true)
end
end
if db.sourceTooltip then
local line = sourceLine(spell)
if line then
tooltip:AddLine(line, GRAY.r, GRAY.g, GRAY.b, true)
end
end
return
end
if db.craftedTooltip then
local names = crafters(id)
if names then
tooltip:AddLine(format(L.RECIPESOURCES_CRAFTED_BY, names), WHITE.r, WHITE.g, WHITE.b, true)
end
end
end

-- ------------------------------------------------------------------ NPC tooltips

local vendorIndex, trainerIndex
local function indexes()
if vendorIndex then
return
end
vendorIndex, trainerIndex = {}, {}
for item, row in pairs(internal.items) do
for _, npc in ipairs(row[4]) do
local list = vendorIndex[npc] or {}
vendorIndex[npc] = list
list[#list + 1] = item
end
end
for spell, recipe in pairs(internal.spells) do
local trainers = recipe[8]
for i = 1, #trainers, 2 do
local npc = trainers[i]
local list = trainerIndex[npc] or {}
trainerIndex[npc] = list
list[#list + 1] = spell
end
end
end

function internal.VendorRecipes(npc)
indexes()
return vendorIndex[npc]
end

function internal.TrainerRecipes(npc)
indexes()
return trainerIndex[npc]
end

-- Counts recipe spells by this character's state, and how many only alts could use.
local function tally(spells)
local entry = internal.remember()
local guid = internal.me()
local counts = { now = 0, soon = 0, later = 0, alt = 0 }
if not entry then
return counts
end
local others = internal.Characters()
for _, spell in ipairs(spells) do
local state = internal.State(guid, entry, spell)
if state == "now" then
counts.now = counts.now + 1
elseif state == "soon" then
counts.soon = counts.soon + 1
elseif state == "later" or state == "cap" then
counts.later = counts.later + 1
elseif state == "none" then
for _, c in ipairs(others) do
local alt = not c.mine and internal.State(c.guid, c.entry, spell)
if alt and alt ~= "known" and alt ~= "none" then
counts.alt = counts.alt + 1
break
end
end
end
end
return counts
end

local function tallyText(counts)
local parts = {}
if counts.now > 0 then
parts[#parts + 1] = GREEN_FONT_COLOR:WrapTextInColorCode(format(L.RECIPESOURCES_COUNT_NOW, counts.now))
end
if counts.soon > 0 then
parts[#parts + 1] = YELLOW_FONT_COLOR:WrapTextInColorCode(format(L.RECIPESOURCES_COUNT_SOON, counts.soon))
end
if counts.later > 0 then
parts[#parts + 1] = RED_FONT_COLOR:WrapTextInColorCode(format(L.RECIPESOURCES_COUNT_LATER, counts.later))
end
if counts.alt > 0 then
parts[#parts + 1] = LIGHTBLUE_FONT_COLOR and LIGHTBLUE_FONT_COLOR:WrapTextInColorCode(
format(L.RECIPESOURCES_COUNT_ALT, counts.alt)) or format(L.RECIPESOURCES_COUNT_ALT, counts.alt)
end
return #parts > 0 and concat(parts, ", ") or nil
end

local function tooltipUnit(tooltip)
if not (tooltip and tooltip.GetUnit) then
return nil
end
local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
return ok and ns.IsText(unit) and unit or nil
end

local function addUnit(tooltip)
if not (module.enabled and module.db.vendorTooltip) or tooltip ~= GameTooltip then
return
end
local unit = tooltipUnit(tooltip)
local npc = unit and ns.Units.NpcID(UnitGUID(unit))
if not npc then
return
end
local items = internal.VendorRecipes(npc)
if items then
local spells = {}
for _, item in ipairs(items) do
spells[#spells + 1] = internal.items[item][1]
end
local text = tallyText(tally(spells))
if text then
tooltip:AddLine(format(L.RECIPESOURCES_SELLS, text), NORMAL.r, NORMAL.g, NORMAL.b, true)
end
end
local taught = internal.TrainerRecipes(npc)
if taught then
local text = tallyText(tally(taught))
if text then
tooltip:AddLine(format(L.RECIPESOURCES_TEACHES, text), NORMAL.r, NORMAL.g, NORMAL.b, true)
end
end
end

-- ------------------------------------------------------------------ merchant badges

local badges = setmetatable({}, { __mode = "k" })

local function badgeFor(item)
local spell = internal.SpellOfItem(item)
if not spell then
return nil
end
local entry = internal.remember()
local state = entry and internal.State(internal.me(), entry, spell)
if state == "known" then
return L.RECIPESOURCES_BADGE_KNOWN, GRAY
elseif state == "now" then
return L.RECIPESOURCES_BADGE_LEARN, GREEN_FONT_COLOR
elseif state == "soon" then
return tostring(internal.spells[spell][2]), YELLOW_FONT_COLOR
elseif state == "later" or state == "cap" then
return tostring(internal.spells[spell][2]), RED_FONT_COLOR
end
for _, c in ipairs(internal.Characters()) do
local alt = not c.mine and internal.State(c.guid, c.entry, spell)
if alt and alt ~= "known" and alt ~= "none" then
return L.RECIPESOURCES_BADGE_ALT, LIGHTBLUE_FONT_COLOR or WHITE
end
end
end

local function badge(button)
local text = badges[button]
if not text then
text = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
text:SetPoint("TOPLEFT", 1, -1)
badges[button] = text
end
return text
end

local function hideBadges()
for _, text in pairs(badges) do
text:Hide()
end
end

local function merchantItem(index)
if GetMerchantItemID then
local id = GetMerchantItemID(index)
if ns.IsNumber(id) then
return id
end
end
local link = GetMerchantItemLink and GetMerchantItemLink(index)
return ns.IsText(link) and tonumber(link:match("item:(%d+)")) or nil
end

local function updateMerchant()
hideBadges()
if not (module.enabled and module.db.merchantBadges) then
return
end
local frame = _G.MerchantFrame
if not (frame and frame:IsShown()) or frame.selectedTab == 2 then
return
end
local perPage = MERCHANT_ITEMS_PER_PAGE or 10
local page = frame.page or 1
for i = 1, perPage do
local button = _G["MerchantItem" .. i .. "ItemButton"]
local item = button and button:IsShown() and merchantItem((page - 1) * perPage + i)
local text, color = nil, nil
if item then
text, color = badgeFor(item)
end
if text then
local label = badge(button)
label:SetText(text)
label:SetTextColor(color.r, color.g, color.b)
label:Show()
end
end
end

-- ------------------------------------------------------------------ wiring

local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
internal.WhenEnabled(function()
ns.ItemTooltip.OnInfo(addItem, module)
if UNIT then
module:TooltipPostCall(UNIT, addUnit)
end
if _G.MerchantFrame_UpdateMerchantInfo then
module:Hook("MerchantFrame_UpdateMerchantInfo", updateMerchant)
end
if _G.MerchantFrame_UpdateBuybackInfo then
module:Hook("MerchantFrame_UpdateBuybackInfo", hideBadges)
end
module:On("MERCHANT_CLOSED", hideBadges)
end, hideBadges)

internal.OnChanged(updateMerchant)
