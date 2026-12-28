local _, ns = ...
local format, ipairs, tostring, concat, huge = string.format, ipairs, tostring, table.concat, math.huge
local CreateFrame, GameTooltip, IsShiftKeyDown = CreateFrame, GameTooltip, IsShiftKeyDown
local C_Item, C_QuestLog, C_Spell = C_Item, C_QuestLog, C_Spell
local L = ns.L
local Frames = ns.Frames
local module = ns.modules.RecipeSources
local internal = module.internal

local ROW_HEIGHT, HEADER_HEIGHT, NOTE_HEIGHT = 30, 20, 16
local PANE_WIDTH = 300
local MAX_SHOWN = 4

local ICONS = {
trainer = "Interface\\Minimap\\Tracking\\Profession",
vendor = "Interface\\GossipFrame\\VendorGossipIcon",
quest = "Interface\\GossipFrame\\AvailableQuestIcon",
drop = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
object = "Interface\\Icons\\INV_Box_01",
}
internal.ICONS = ICONS
local KIND_NAMES = {
trainer = L.RECIPESOURCES_KIND_TRAINER, vendor = L.RECIPESOURCES_KIND_VENDOR, quest = L.RECIPESOURCES_KIND_QUEST,
drop = L.RECIPESOURCES_KIND_DROP, object = L.RECIPESOURCES_KIND_OBJECT,
}
internal.KIND_NAMES = KIND_NAMES

local GRAY, WHITE = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR

local function money(copper)
return copper and copper > 0 and ns.Money(copper) or nil
end

local function levels(source)
if not (source.low and source.low > 0) then
return nil
end
if source.high and source.high > source.low then
return format(L.RECIPESOURCES_LEVELS, source.low, source.high)
end
return format(L.RECIPESOURCES_LEVEL, source.low)
end

-- Second line of a source row: where, and anything that limits it.
local function detail(source)
local parts = {}
local where = internal.Where(source)
if source.kind == "quest" and source.giver then
parts[#parts + 1] = source.giver
end
parts[#parts + 1] = where or L.RECIPESOURCES_UNKNOWN_SPOT
if source.limited then
parts[#parts + 1] = L.RECIPESOURCES_LIMITED
end
if source.rep then
local has = internal.HasStanding(source.rep.faction, source.rep.standing)
local text = format("%s %s", internal.FactionName(source.rep.faction), internal.Standing(source.rep.standing))
parts[#parts + 1] = (has == false and RED_FONT_COLOR or has and GREEN_FONT_COLOR or GRAY):WrapTextInColorCode(text)
end
if source.event then
parts[#parts + 1] = ORANGE_FONT_COLOR and ORANGE_FONT_COLOR:WrapTextInColorCode(source.event) or source.event
end
if not source.friendly then
parts[#parts + 1] = RED_FONT_COLOR:WrapTextInColorCode(L.RECIPESOURCES_OTHER_SIDE)
end
return concat(parts, " · ")
end

local function rightText(source)
if source.kind == "trainer" or source.kind == "vendor" then
return money(source.cost)
elseif source.kind == "drop" or source.kind == "object" then
return source.chance and source.chance > 0 and internal.Chance(source.chance) or nil
elseif source.kind == "quest" then
local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
and ns.IsTrue(C_QuestLog.IsQuestFlaggedCompleted(source.id))
return done and GREEN_FONT_COLOR:WrapTextInColorCode(L.RECIPESOURCES_DONE)
or (source.level and source.level > 0 and format(L.RECIPESOURCES_LEVEL, source.level)) or nil
end
end

local function sourceTooltip(row)
local source = row.data.source
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
GameTooltip:SetText(source.name or "?", WHITE.r, WHITE.g, WHITE.b)
if source.title then
GameTooltip:AddLine(source.title, GRAY.r, GRAY.g, GRAY.b)
end
GameTooltip:AddLine(KIND_NAMES[source.kind], NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
local where = internal.Where(source)
if where then
GameTooltip:AddLine(where, WHITE.r, WHITE.g, WHITE.b)
end
if source.far and source.far < huge then
GameTooltip:AddLine(format(L.RECIPESOURCES_AWAY, source.far), GRAY.r, GRAY.g, GRAY.b)
end
local lvl = levels(source)
if lvl then
GameTooltip:AddLine(lvl, WHITE.r, WHITE.g, WHITE.b)
end
if source.kind == "quest" and source.giver then
GameTooltip:AddLine(format(L.RECIPESOURCES_QUEST_GIVER, source.giver), WHITE.r, WHITE.g, WHITE.b)
end
local cost = money(source.cost)
if cost then
GameTooltip:AddDoubleLine(L.RECIPESOURCES_COST, cost, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g,
NORMAL_FONT_COLOR.b, WHITE.r, WHITE.g, WHITE.b)
end
if source.chance and source.chance > 0 then
GameTooltip:AddDoubleLine(L.RECIPESOURCES_CHANCE, internal.Chance(source.chance), NORMAL_FONT_COLOR.r,
NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, WHITE.r, WHITE.g, WHITE.b)
end
if source.limited then
GameTooltip:AddLine(L.RECIPESOURCES_LIMITED_DESC, 1, 0.82, 0, true)
end
if source.rep then
local has = internal.HasStanding(source.rep.faction, source.rep.standing)
local color = has == false and RED_FONT_COLOR or GREEN_FONT_COLOR
GameTooltip:AddLine(format(L.RECIPESOURCES_REP_NEEDED, internal.FactionName(source.rep.faction),
internal.Standing(source.rep.standing)), color.r, color.g, color.b, true)
end
if source.event then
GameTooltip:AddLine(format(L.RECIPESOURCES_EVENT, source.event), 1, 0.5, 0.25, true)
end
if not source.friendly then
GameTooltip:AddLine(L.RECIPESOURCES_OTHER_SIDE_DESC, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
end
GameTooltip:AddLine(" ")
if source.map and source.map > 0 and source.x and source.x > 0 then
GameTooltip:AddLine(L.RECIPESOURCES_HINT_WAYPOINT, 0.6, 0.6, 0.6)
end
if source.item then
GameTooltip:AddLine(L.RECIPESOURCES_HINT_LINK, 0.6, 0.6, 0.6)
end
GameTooltip:Show()
end

local function initRow(row, data)
if not row.made then
row.made = true
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(18, 18)
row.icon:SetPoint("LEFT", 4, 0)
row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.text:SetJustifyH("LEFT")
row.text:SetWordWrap(false)
row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.sub:SetJustifyH("LEFT")
row.sub:SetWordWrap(false)
row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.right:SetJustifyH("RIGHT")
row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
row.highlight:SetAllPoints()
row.highlight:SetColorTexture(1, 1, 1, 0.08)
row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
row:SetScript("OnLeave", GameTooltip_Hide)
end
row.data = data
row.text:ClearAllPoints()
row.sub:ClearAllPoints()
row.right:ClearAllPoints()
row.right:SetPoint("RIGHT", -6, data.source and 6 or 0)
if data.kind == "header" then
row.icon:Show()
row.icon:SetTexture(ICONS[data.sourceKind])
row.icon:SetSize(14, 14)
row.text:SetFontObject("GameFontNormalSmall")
row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
row.text:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
row.text:SetText(data.text)
row.sub:SetText("")
row.right:SetText(data.right or "")
row.highlight:SetShown(false)
row:SetScript("OnEnter", nil)
row:SetScript("OnClick", nil)
return
end
if data.kind == "note" then
row.icon:Hide()
row.text:SetFontObject("GameFontDisableSmall")
row.text:SetPoint("LEFT", 26, 0)
row.text:SetPoint("RIGHT", -6, 0)
row.text:SetText(data.text)
row.sub:SetText("")
row.right:SetText("")
row.highlight:SetShown(false)
row:SetScript("OnEnter", nil)
row:SetScript("OnClick", data.onClick)
return
end
local source = data.source
row.icon:Show()
row.icon:SetSize(18, 18)
row.icon:SetTexture(ICONS[source.kind])
row.icon:SetDesaturated(not source.friendly)
row.text:SetFontObject("GameFontHighlightSmall")
row.text:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 2)
row.text:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
row.sub:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -2)
row.sub:SetPoint("RIGHT", -6, 0)
local name = source.name or "?"
if source.title then
name = name .. " " .. GRAY:WrapTextInColorCode("<" .. source.title .. ">")
end
row.text:SetText(name)
row.sub:SetText(detail(source))
row.right:SetText(rightText(source) or "")
row.highlight:SetShown(true)
row:SetScript("OnEnter", sourceTooltip)
row:SetScript("OnClick", function(self)
local s = self.data.source
if IsShiftKeyDown() and s.item then
internal.Link(s.item)
else
internal.Waypoint(s)
end
end)
end

-- Builds the rows for one recipe. `expanded` holds kinds whose full list is shown.
local function rows(spell, expanded, everyone)
local sources, extra = internal.Sources(spell, everyone)
local out, count, byKind = {}, {}, {}
for _, source in ipairs(sources) do
count[source.kind] = (count[source.kind] or 0) + 1
end
for _, source in ipairs(sources) do
local kind = source.kind
if not byKind[kind] then
byKind[kind] = 0
local total = count[kind]
local more = kind == "drop" and extra.dropsMore or kind == "object" and extra.objectsMore or 0
local right = total + more > 1 and tostring(total + more) or nil
out[#out + 1] = { kind = "header", sourceKind = kind, text = KIND_NAMES[kind], right = right }
end
byKind[kind] = byKind[kind] + 1
if expanded[kind] or byKind[kind] <= MAX_SHOWN then
out[#out + 1] = { kind = "source", source = source }
elseif byKind[kind] == MAX_SHOWN + 1 then
out[#out + 1] = { kind = "note", sourceKind = kind, text = format(L.RECIPESOURCES_SHOW_MORE,
count[kind] - MAX_SHOWN), expand = kind }
end
local last = byKind[kind] == count[kind]
if last and kind == "drop" and extra.dropsMore > 0 then
out[#out + 1] = { kind = "note", text = format(L.RECIPESOURCES_MORE_DROPS, extra.dropsMore) }
end
if last and kind == "object" and extra.objectsMore > 0 then
out[#out + 1] = { kind = "note", text = format(L.RECIPESOURCES_MORE_OBJECTS, extra.objectsMore) }
end
end
if #out == 0 then
local recipe = internal.spells[spell]
local starter = recipe and recipe[2] <= 1 and #recipe[7] == 0 and #recipe[8] == 0
out[1] = { kind = "note", text = starter and L.RECIPESOURCES_STARTER or L.RECIPESOURCES_NO_SOURCES }
end
return out
end

internal.PaneRows = rows

-- Lines about your characters: who knows it and who could learn it.
function internal.CharacterLines(spell)
local recipe = internal.spells[spell]
local known, can = {}, {}
for _, c in ipairs(internal.Characters()) do
local state, skill = internal.State(c.guid, c.entry, spell)
local name = internal.ColoredName(c.entry)
if state == "known" then
known[#known + 1] = name
elseif state == "now" then
can[#can + 1] = name
elseif state == "soon" or state == "later" or state == "cap" then
local color = internal.STATE_COLORS[state]
can[#can + 1] = format("%s %s", name, color:WrapTextInColorCode(format("(%d/%d)", skill, recipe[2])))
end
end
local lines = {}
if #known > 0 then
lines[#lines + 1] = format(L.RECIPESOURCES_KNOWN_BY, concat(known, ", "))
end
if #can > 0 then
lines[#lines + 1] = format(L.RECIPESOURCES_LEARNABLE_BY, concat(can, ", "))
end
return lines
end

-- The skill-up range: "Skill-up 230 · 245 · 260" in yellow, green, gray.
function internal.RangeText(spell)
local recipe = internal.spells[spell]
if not (recipe and recipe[6] > 0) then
return nil
end
local parts = {}
if recipe[4] > 0 then
parts[#parts + 1] = YELLOW_FONT_COLOR:WrapTextInColorCode(recipe[4])
end
if recipe[5] > 0 then
parts[#parts + 1] = GREEN_FONT_COLOR:WrapTextInColorCode(recipe[5])
end
parts[#parts + 1] = GRAY:WrapTextInColorCode(recipe[6])
return format(L.RECIPESOURCES_RANGE, concat(parts, " · "))
end

-- A pane that shows one recipe's sources. Used in the professions window and the finder.
function internal.NewPane(parent, opts)
opts = opts or {}
local pane = CreateFrame("Frame", nil, parent)
pane:SetSize(PANE_WIDTH, opts.height or 400)
pane.expanded = {}
local icon = CreateFrame("Button", nil, pane)
icon:SetSize(32, 32)
icon:SetPoint("TOPLEFT", 8, -8)
icon.texture = icon:CreateTexture(nil, "ARTWORK")
icon.texture:SetAllPoints()
icon:SetScript("OnEnter", function(self)
if self.item then
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetItemByID(self.item)
GameTooltip:Show()
end
end)
icon:SetScript("OnLeave", GameTooltip_Hide)
icon:SetScript("OnClick", function(self)
if self.item and IsModifiedClick and IsModifiedClick("CHATLINK") then
internal.Link(self.item)
end
end)
pane.icon = icon
local title = pane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 0)
title:SetPoint("RIGHT", -8, 0)
title:SetJustifyH("LEFT")
title:SetWordWrap(false)
pane.title = title
local need = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
need:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
need:SetPoint("RIGHT", -8, 0)
need:SetJustifyH("LEFT")
-- One line: "who" sits under the icon at a fixed height, so a second line would overlap it.
need:SetWordWrap(false)
pane.need = need
local who = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
who:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -6)
who:SetPoint("RIGHT", -8, 0)
who:SetJustifyH("LEFT")
who:SetSpacing(2)
pane.who = who
local box = CreateFrame("Frame", nil, pane, "WowScrollBoxList")
box:SetPoint("TOPLEFT", who, "BOTTOMLEFT", -4, -6)
box:SetPoint("BOTTOMRIGHT", -14, 6)
local bar = CreateFrame("EventFrame", nil, pane, "MinimalScrollBar")
bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 2, 0)
bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 2, 0)
local view = CreateScrollBoxListLinearView()
view:SetElementExtentCalculator(function(_, data)
return data.kind == "header" and HEADER_HEIGHT or data.kind == "note" and NOTE_HEIGHT or ROW_HEIGHT
end)
view:SetElementInitializer("Button", function(row, data)
initRow(row, data)
if data.kind == "note" and data.expand then
row:SetScript("OnClick", function()
pane.expanded[data.expand] = true
pane:Redraw()
end)
end
end)
ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar)
end
pane.box = box

function pane:Redraw()
local spell = self.spell
if not spell then
return
end
local recipe = internal.spells[spell]
local product = recipe[3] > 0 and recipe[3] or nil
local teach = recipe[7][1]
self.icon.item = product or teach
local texture = (product and C_Item.GetItemIconByID(product)) or (teach and C_Item.GetItemIconByID(teach))
or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell)) or 134400
self.icon.texture:SetTexture(texture)
local name = internal.SpellName(spell)
local quality = product and C_Item.GetItemQualityByID(product)
local color = quality and ns.Colors.Quality(quality)
self.title:SetText(color and color.WrapTextInColorCode and color:WrapTextInColorCode(name) or name)
local guid, entry
if opts.character then
guid, entry = opts.character()
end
if not entry then
guid, entry = internal.me(), internal.remember()
end
local state = entry and internal.State(guid, entry, spell)
local needText = format(L.RECIPESOURCES_NEED, internal.LineName(recipe[1]), recipe[2])
local stateColor = state and internal.STATE_COLORS[state] or WHITE
local line = stateColor:WrapTextInColorCode(needText)
if state == "known" then
line = line .. " " .. GRAY:WrapTextInColorCode(L.RECIPESOURCES_LEARNED)
end
local range = internal.RangeText(spell)
self.need:SetText(range and (line .. "   " .. range) or line)
local lines = internal.CharacterLines(spell)
self.who:SetText(concat(lines, "\n"))
self.who:SetShown(#lines > 0)
self.box:ClearAllPoints()
self.box:SetPoint("TOPLEFT", #lines > 0 and self.who or self.icon, "BOTTOMLEFT", -4, -6)
self.box:SetPoint("BOTTOMRIGHT", -14, 6)
self.box:SetDataProvider(CreateDataProvider(rows(spell, self.expanded, opts.everyone)),
ScrollBoxConstants.RetainScrollPosition)
end

function pane:SetRecipe(spell)
if spell ~= self.spell then
self.expanded = {}
end
self.spell = spell
self:Redraw()
end
return pane
end

-- ------------------------------------------------------------------ professions window

local side, tab

local function crafting()
local frame = _G.ProfessionsFrame
return frame and frame.CraftingPage
end

local function currentRecipe()
local form = ns.Professions.RecipeForm()
local info = form and form.currentRecipeInfo
local id = info and info.recipeID
return ns.IsNumber(id) and internal.spells[id] and id or nil
end

local function update()
if not side then
return
end
local db = module.db
local id = module.enabled and db.panel and currentRecipe()
tab:SetShown(module.enabled and db.panel and true or false)
-- A recipe this character already knows needs no sources: no panel for it.
if id then
local entry = internal.remember()
if entry and internal.State(internal.me(), entry, id) == "known" then
id = nil
end
end
if id and db.panelOpen then
side.pane:SetRecipe(id)
side:Show()
else
side:Hide()
end
tab.icon:SetDesaturated(not db.panelOpen)
end

local function build()
local page = crafting()
if not page or side then
return side ~= nil
end
side = Frames.StyledBox(page)
side:SetSize(PANE_WIDTH, 420)
side:SetPoint("TOPLEFT", _G.ProfessionsFrame, "TOPRIGHT", 2, -28)
side:SetPoint("BOTTOMLEFT", _G.ProfessionsFrame, "BOTTOMRIGHT", 2, 28)
side:SetFrameStrata("HIGH")
side:EnableMouse(true)
side.pane = internal.NewPane(side)
side.pane:SetAllPoints()
tab = CreateFrame("Button", nil, page)
tab:SetSize(28, 28)
tab:SetPoint("TOPLEFT", _G.ProfessionsFrame, "BOTTOMRIGHT", 2, 26)
tab.icon = tab:CreateTexture(nil, "ARTWORK")
tab.icon:SetAllPoints()
tab.icon:SetTexture(ICONS.trainer)
tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
tab:SetScript("OnClick", function()
ns.SetOption(module.name, "panelOpen", not module.db.panelOpen)
update()
end)
tab:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.RECIPESOURCES_TITLE)
GameTooltip:AddLine(module.db.panelOpen and L.RECIPESOURCES_TAB_HIDE or L.RECIPESOURCES_TAB_SHOW, 1, 1, 1)
GameTooltip:Show()
end)
tab:SetScript("OnLeave", GameTooltip_Hide)
return true
end

local function onRecipeInit()
update()
end

local function hook()
if not build() then
return false
end
module:Hook(ns.Professions.RecipeForm(), "Init", onRecipeInit)
return true
end

internal.WhenEnabled(function()
ns.Professions.WatchWindow(module, hook, update)
end, function()
if side then
side:Hide()
tab:Hide()
end
end)

internal.OnChanged(function()
update()
end)
