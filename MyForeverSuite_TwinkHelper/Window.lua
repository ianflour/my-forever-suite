local _, ns = ...
local _G, ipairs, pairs, type, format, concat, floor, max, min, select, pcall = _G, ipairs, pairs, type,
string.format, table.concat, math.floor, math.max, math.min, select, pcall
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
local module = ns.modules.TwinkHelper
local internal = module.internal
local D = internal.D
-- The twink guide: a window with tabs (Twink, Gear, Talents, Enchants, Consumables, Legacy, PvP, Roster,
-- Prep, Wuber), each a scrolling list of header, text, item and spell rows. First written for ForeverTwink.

local C = {
gold = { 1, 0.82, 0 }, grey = { 0.6, 0.6, 0.6 }, green = { 0.2, 1, 0.2 }, red = { 1, 0.3, 0.3 },
orange = { 1, 0.55, 0.15 }, white = { 1, 1, 1 },
}
local CLASS_ORDER = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
local function className(class)
local names = _G.LOCALIZED_CLASS_NAMES_MALE
return names and names[class] or class
end
local number = internal.number

-- The list.
local ROW_H = { header = 26, text = 16, item = 38, spell = 30, spacer = 8 }
local function rowEnter(row)
local d = row.data
if not d then
return
end
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
local shown = false
if d.itemID then
shown = pcall(GameTooltip.SetItemByID, GameTooltip, d.itemID)
elseif d.spellID then
shown = pcall(GameTooltip.SetSpellByID, GameTooltip, d.spellID)
end
if not shown then
GameTooltip:ClearLines()
GameTooltip:AddLine(d.name or d.text or "", 1, 0.82, 0)
end
if d.tooltip then
GameTooltip:AddLine(" ")
for _, line in ipairs(type(d.tooltip) == "table" and d.tooltip or { d.tooltip }) do
GameTooltip:AddLine(line, 1, 1, 1, true)
end
end
GameTooltip:Show()
end
local function rowClick(row, button)
local d = row.data
if d and d.onClick then
d.onClick(row, button)
elseif d and d.itemID and _G.IsModifiedClick and _G.IsModifiedClick() then
local _, link = _G.C_Item.GetItemInfo(d.itemID)
if link and _G.HandleModifiedItemClick then
_G.HandleModifiedItemClick(link)
end
end
end
local List = {}
function List:Acquire(kind)
local pool = self.pools[kind] or {}
self.pools[kind] = pool
for _, r in ipairs(pool) do
if not r.inUse then
r.inUse = true
return r
end
end
local c = self.content
local r
if kind == "header" then
r = CreateFrame("Frame", nil, c)
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
r.text:SetPoint("BOTTOMLEFT", 2, 4)
r.line = r:CreateTexture(nil, "ARTWORK")
r.line:SetColorTexture(1, 0.82, 0, 0.25)
r.line:SetPoint("BOTTOMLEFT", 0, 0)
r.line:SetPoint("BOTTOMRIGHT", 0, 0)
r.line:SetHeight(1)
elseif kind == "text" then
r = CreateFrame("Frame", nil, c)
r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
r.text:SetPoint("TOPLEFT", 6, 0)
r.text:SetJustifyH("LEFT")
r.text:SetWordWrap(true)
elseif kind == "spacer" then
r = CreateFrame("Frame", nil, c)
else
r = CreateFrame("Button", nil, c)
r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
local size = kind == "item" and 34 or 26
r.icon = r:CreateTexture(nil, "ARTWORK")
r.icon:SetSize(size, size)
r.icon:SetPoint("LEFT", 4, 0)
r.label = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
r.label:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -1)
r.label:SetWidth(64)
r.label:SetJustifyH("LEFT")
r.status = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
r.status:SetPoint("RIGHT", -8, 0)
r.status:SetJustifyH("RIGHT")
r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
r.name:SetJustifyH("LEFT")
r.name:SetWordWrap(false)
r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
r.sub:SetPoint("RIGHT", r.status, "LEFT", -6, 0)
r.sub:SetJustifyH("LEFT")
r.sub:SetWordWrap(false)
r:SetScript("OnEnter", rowEnter)
r:SetScript("OnLeave", function() GameTooltip:Hide() end)
r:SetScript("OnClick", rowClick)
r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
end
r.inUse = true
pool[#pool + 1] = r
return r
end
function List:SetRows(rows)
self.lastRows = rows
for _, pool in pairs(self.pools) do
for _, r in ipairs(pool) do
r.inUse = false
r:Hide()
end
end
local width = max(100, (self.scroll:GetWidth() or 400) - 4)
local y = 0
for _, d in ipairs(rows) do
local kind = d.type or "text"
local r = self:Acquire(kind)
r.data = d
r:ClearAllPoints()
r:SetPoint("TOPLEFT", self.content, "TOPLEFT", d.indent or 0, -y)
r:SetWidth(width - (d.indent or 0))
local h = ROW_H[kind]
if kind == "header" then
r.text:SetText(d.text)
elseif kind == "text" then
r.text:SetWidth(width - (d.indent or 0) - 12)
r.text:SetFontObject(d.font or "GameFontHighlightSmall")
r.text:SetText(d.text or "")
local c = d.color or C.white
r.text:SetTextColor(c[1], c[2], c[3])
h = max(14, (r.text:GetStringHeight() or 12) + 4)
elseif kind == "item" or kind == "spell" then
r.icon:SetTexture(d.icon or 134400)
r.label:SetText(d.label or "")
r.label:SetShown(d.label ~= nil)
r.name:ClearAllPoints()
r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", d.label and 76 or 8,
(kind == "item" and d.sub) and -1 or -((kind == "item" and 34 or 26) / 2 - 7))
r.name:SetPoint("RIGHT", r.status, "LEFT", -6, 0)
r.name:SetText(d.name or "")
local qc = d.quality and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[d.quality]
if qc then
r.name:SetTextColor(qc.r, qc.g, qc.b)
else
r.name:SetTextColor(1, 1, 1)
end
r.sub:SetText(d.sub or "")
local sc = d.subColor or C.green
r.sub:SetTextColor(sc[1], sc[2], sc[3])
r.status:SetText(d.status or "")
end
r:SetHeight(h)
r:Show()
y = y + h + 2
end
self.content:SetHeight(max(1, y))
self.content:SetWidth(width)
end
local function newList(parent, top)
local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 4, top or -8)
scroll:SetPoint("BOTTOMRIGHT", -26, 4)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(1, 1)
scroll:SetScrollChild(content)
local list = { scroll = scroll, content = content, pools = {} }
for k, fn in pairs(List) do
list[k] = fn
end
scroll:SetScript("OnSizeChanged", function()
if list.lastRows then
list:SetRows(list.lastRows)
end
end)
return list
end
-- A button that opens a menu of choices: { { text, value } }.
local function picker(parent, width, choices, get, set, label)
-- ns.Frames.Button calls onClick without the button, so the menu owner comes from this local.
local button
button = ns.Frames.Button(parent, "", width, function()
ns.Menus.Open(button, function(_, root)
for _, c in ipairs(choices()) do
root:CreateRadio(c[1], function() return get() == c[2] end, function() set(c[2]) end)
end
end)
end)
-- Long build names ("... (forevertwinking.com)") end in "..." inside the button instead of
-- spilling over the next picker; the menu still lists them in full.
local fs = button:GetFontString()
if fs then
fs:SetWidth(width - 16)
fs:SetWordWrap(false)
end
button.Refresh = function(self)
local current = get()
local text = ""
for _, c in ipairs(choices()) do
if c[2] == current then
text = c[1]
end
end
self:SetText(label and format(label, text) or text)
end
return button
end

-- Rows.
local function itemInfo(id)
local name, _, quality = _G.C_Item.GetItemInfo(id)
local icon = _G.C_Item.GetItemIconByID and _G.C_Item.GetItemIconByID(id)
if not name and _G.C_Item.RequestLoadItemDataByID then
_G.C_Item.RequestLoadItemDataByID(id)
end
return name, quality, icon
end
local STATUS = {
EQUIPPED = L.TWINKHELPER_EQUIPPED, NEEDS_ENCHANT = L.TWINKHELPER_NEEDS_ENCHANT, BAGS = L.TWINKHELPER_IN_BAGS,
MISSING = L.TWINKHELPER_MISSING, ALT = L.TWINKHELPER_ON_ALT,
}
local function rowStatus(row)
local status = internal.Status(row)
if status == "MISSING" then
local alt = internal.AltHolders(row.id)
if alt then
return "ALT", alt
end
end
return status
end
local function statusText(row)
if not internal.OwnClass() then
return ""
end
return STATUS[(rowStatus(row)) or ""] or ""
end
local function reqText(r)
if r.req then
return format(r.reqKind == "q" and L.TWINKHELPER_REQ_QUEST or L.TWINKHELPER_REQ, r.req)
end
end
local function header(rows, text)
rows[#rows + 1] = { type = "header", text = text }
end
local function text(rows, line, color, indent, font)
rows[#rows + 1] = { type = "text", text = line, color = color, indent = indent, font = font }
end
-- "Quest Dungeon AH" for the ways you can get an item, and the tooltip lines that explain them.
local MARKS = { { "Q", "TWINKHELPER_MARK_QUEST" }, { "D", "TWINKHELPER_MARK_DUNGEON" }, { "A", "TWINKHELPER_MARK_AH" } }
local function marksText(r, tip)
if not r.marks then
return nil
end
local out = {}
for _, m in ipairs(MARKS) do
if r.marks:find(m[1], 1, true) then
out[#out + 1] = L[m[2]]
tip[#tip + 1] = L[m[2] .. "_TIP"]
end
end
return #out > 0 and concat(out, " ") or nil
end
local function itemRow(rows, r, extra)
local name, quality, icon = itemInfo(r.id)
local tip = {}
for _, t in ipairs(r.tip or {}) do
tip[#tip + 1] = t
end
if r.note then
tip[#tip + 1] = "|cffffd100" .. r.note .. "|r"
end
if r.source then
tip[#tip + 1] = format(L.TWINKHELPER_SOURCE, r.source)
end
local req = reqText(r)
if req then
tip[#tip + 1] = req
end
if r.warn then
tip[#tip + 1] = "|cffff8020" .. r.warn .. "|r"
end
if r.classic then
tip[#tip + 1] = "|cff808080" .. L.TWINKHELPER_CLASSIC .. "|r"
end
if internal.OwnClass() then
local _, alt = rowStatus(r)
if alt then
tip[#tip + 1] = "|cff4a87f5" .. format(L.TWINKHELPER_ON, alt) .. "|r"
end
end
local sub
if r.enchant then
sub = format(L.TWINKHELPER_ENCHANT, r.enchant)
elseif r.source then
sub = r.source .. (r.req and (" |cff808080(" .. (r.reqKind == "q" and "quest " or "req ") .. r.req .. ")|r") or "")
end
if r.note then
sub = "|cffffd100" .. r.note .. "|r" .. (sub and ("  " .. sub) or "")
end
local marks = marksText(r, tip)
if marks then
sub = marks .. (sub and ("  " .. sub) or "")
end
if r.warn then
sub = "|cffff8020!|r " .. (sub or "")
end
local row = {
type = "item", itemID = r.id, label = r.label, icon = icon, name = name or r.name, quality = quality, sub = sub,
subColor = (not r.enchant and r.source) and C.white or nil, status = statusText(r), tooltip = #tip > 0 and tip or nil,
}
for k, v in pairs(extra or {}) do
row[k] = v
end
rows[#rows + 1] = row
end

-- Twink tab.
local function hitRows(rows)
local function cr(id)
return (id and _G.GetCombatRatingBonus and _G.GetCombatRatingBonus(id)) or 0
end
local ok = pcall(function()
local hit = (_G.GetHitModifier and _G.GetHitModifier()) or 0
local melee, ranged = cr(_G.CR_HIT_MELEE) + hit, cr(_G.CR_HIT_RANGED) + hit
local spell = cr(_G.CR_HIT_SPELL) + ((_G.GetSpellHitModifier and _G.GetSpellHitModifier()) or 0)
for _, v in ipairs({ melee, ranged, spell }) do
if not ns.IsNumber(v) then
error("secret")
end
end
local _, class = _G.UnitClass("player")
local list = {}
local caster = class == "MAGE" or class == "WARLOCK" or class == "PRIEST"
if not caster then
list[#list + 1] = { L.TWINKHELPER_MELEE, melee, 5 }
end
if class == "HUNTER" then
list[#list + 1] = { L.TWINKHELPER_RANGED, ranged, 5 }
end
if class ~= "WARRIOR" and class ~= "ROGUE" and class ~= "HUNTER" then
list[#list + 1] = { L.TWINKHELPER_SPELL, spell, 3 }
end
if #list > 0 then
header(rows, L.TWINKHELPER_HIT)
end
for _, h in ipairs(list) do
text(rows, format(L.TWINKHELPER_HIT_LINE, h[1], h[2] >= h[3] and "|cff20ff20" or "|cffff8020", h[2], h[3],
h[2] > h[3] and L.TWINKHELPER_HIT_OVER or ""), nil, 4)
end
end)
return ok
end
local function twinkRows()
local rows = {}
local s = internal.XPState()
header(rows, L.TWINKHELPER_YOUR_TWINK)
if not s then
text(rows, L.TWINKHELPER_NO_CAP, nil, nil, "GameFontHighlight")
elseif s.state == "CAP" then
text(rows, format(L.TWINKHELPER_AT_CAP, s.cap, number(s.remaining), s.cap + 1), nil, nil, "GameFontHighlight")
elseif s.state == "LEVELING" then
text(rows, format(L.TWINKHELPER_LEVELING, s.cap, s.level), nil, nil, "GameFontHighlight")
else
text(rows, format(L.TWINKHELPER_ABOVE, s.level, s.cap), C.red, nil, "GameFontHighlight")
end
local b = s and internal.BracketInfo(s.cap)
if b then
text(rows, format(L.TWINKHELPER_TALENT_POINTS, b.range, b.cap, b.talents, b.talentsLegacy))
end
hitRows(rows)
local class = internal.ViewClass()
local picks, sims = D.RacePicks[class], D.ClassRaces[class]
header(rows, format(L.TWINKHELPER_RACES, className(class)))
if picks then
for _, faction in ipairs({ "Alliance", "Horde" }) do
local x = picks[faction]
if x then
text(rows, format("%s%s|r |cffffffff%s|r - %s", faction == "Horde" and "|cffe63333" or "|cff4a87f5", faction,
x.race, x.why), nil, 4)
end
end
for _, also in ipairs(picks.also or {}) do
text(rows, format(L.TWINKHELPER_ALSO, also), C.grey, 16)
end
end
if sims then
text(rows, format(L.TWINKHELPER_SECOND, sims.Alliance, sims.Horde), C.grey, 4)
end
header(rows, L.TWINKHELPER_RULES)
for _, r in ipairs(D.XPRules) do
text(rows, (r.ok and "|cff20ff20+|r " or "|cffff4040!|r ") .. r.text, nil, 4)
end
header(rows, L.TWINKHELPER_HOTFIXES)
for _, h in ipairs(D.Hotfixes) do
text(rows, format("|cffffd100%s|r  %s", h.date, h.text), nil, 4)
end
header(rows, L.TWINKHELPER_GAINS)
local log = module.db.xpLog
if #log == 0 then
text(rows, L.TWINKHELPER_GAINS_NONE, C.grey)
end
for i, e in ipairs(log) do
if i > 10 then
break
end
text(rows, format(L.TWINKHELPER_GAIN_LINE, _G.date("%m/%d %H:%M", e.t), e.xp, e.level or 0,
e.src and (" (" .. e.src .. ")") or ""), nil, 4)
end
header(rows, L.TWINKHELPER_FRESH)
for _, d in ipairs(D.DataDates) do
text(rows, format(L.TWINKHELPER_FRESH_LINE, d.source, d.date, d.note), C.grey, 4)
end
text(rows, format(L.TWINKHELPER_FRESH_DB, D.Meta.foreverDB, D.Meta.built), C.grey, 4)
return rows
end

-- Gear tab.
local NOTE = { FT = L.TWINKHELPER_NOTE_FT, MOCHA = L.TWINKHELPER_NOTE_MOCHA, FB = L.TWINKHELPER_NOTE_FB }
local function shopping(rows, gear)
local groups, order = {}, {}
local missing, enchants = 0, 0
for _, r in ipairs(gear) do
local status, alt = rowStatus(r)
if status == "MISSING" or status == "BAGS" or status == "ALT" or (status == nil and r.name) then
local cat = r.cat or L.TWINKHELPER_UNKNOWN_SOURCE
if not groups[cat] then
groups[cat] = { name = cat, sort = internal.GroupSort(cat), items = {} }
order[#order + 1] = groups[cat]
end
table.insert(groups[cat].items, { r = r, status = status, alt = alt })
missing = missing + 1
elseif status == "NEEDS_ENCHANT" then
enchants = enchants + 1
end
end
header(rows, L.TWINKHELPER_SHOP)
if missing == 0 and enchants == 0 then
text(rows, L.TWINKHELPER_SHOP_DONE, C.green)
return
end
text(rows, format(L.TWINKHELPER_SHOP_COUNT, missing, enchants))
table.sort(order, function(a, b)
if a.sort ~= b.sort then
return a.sort < b.sort
end
return a.name < b.name
end)
for _, g in ipairs(order) do
text(rows, g.name, C.gold, 2, "GameFontNormal")
for _, x in ipairs(g.items) do
local r = x.r
local line = format("|cffffffff%s|r  |cff808080%s|r", r.name or "?", r.label or "")
if r.source and g.name ~= L.TWINKHELPER_UNKNOWN_SOURCE then
line = line .. "  -  " .. r.source
end
local req = reqText(r)
if req and not (r.source or ""):find("min level", 1, true) then
line = line .. " |cffffd100(" .. req:lower() .. ")|r"
end
if x.status == "BAGS" then
line = line .. "  |cff20ff20" .. L.TWINKHELPER_SHOP_BAGS .. "|r"
elseif x.status == "ALT" then
line = line .. "  |cff4a87f5" .. format(L.TWINKHELPER_SHOP_ALT, x.alt) .. "|r"
end
text(rows, line, nil, 14)
end
end
end
-- Hunter pet: the family for the build's spec, where to tame one for the bracket, and what to train
-- within the pet's training points.
local function petRows(rows, build, bracket, faction)
local P = D.HunterPets
if not P then
return
end
local br = 19
for _, b in ipairs({ 19, 29, 39, 49, 59 }) do
if b <= bracket then
br = b
end
end
local specs = {}
for spec in pairs(P.specs) do
if build and build:find(spec:sub(1, 6), 1, true) then
specs[#specs + 1] = spec
end
end
if #specs == 0 then
specs = { "Beast Mastery", "Marksmanship", "Survival" }
end
table.sort(specs)
header(rows, format(L.TWINKHELPER_PET_HEAD, bracket))
local shown = {}
for _, spec in ipairs(specs) do
local s = P.specs[spec]
text(rows, format(L.TWINKHELPER_PET_PICK, spec, s.pick, s.alt), C.gold)
text(rows, s.why, nil, 4)
for _, fam in ipairs({ s.pick, s.alt }) do
local f = P.families[fam]
if f and not shown[fam] then
shown[fam] = true
text(rows, format(L.TWINKHELPER_PET_FAMILY, fam, f.ability, f.what), C.white, 4)
local horde = faction == "Horde"
text(rows, format(L.TWINKHELPER_PET_TAME, horde and f.tameHorde and f.tameHorde[br] or f.tame[br] or "?"), nil, 8)
local best = f.best and f.best[br] and f.best[br][horde and "Horde" or "Alliance"]
if best then
text(rows, format(L.TWINKHELPER_PET_BEST_NORMAL, best.normal), nil, 8)
text(rows, format(L.TWINKHELPER_PET_BEST_RARE, best.rare), nil, 8)
end
local tp = f.tp and f.tp[br]
if tp then
text(rows, format(L.TWINKHELPER_PET_TP, tp.used, tp.budget), nil, 8)
end
local trainer = {}
for _, t in ipairs(f.train[br] or {}) do
local cost = t.unknownCost and L.TWINKHELPER_PET_COST_UNKNOWN or format(L.TWINKHELPER_PET_COST, t.tp)
if t.from ~= "" then
text(rows, format(L.TWINKHELPER_PET_TRAIN, t.ability, t.rank, t.pet, cost, t.from), C.grey, 8)
else
trainer[#trainer + 1] = format("%s %d (%s)", t.ability, t.rank, cost)
end
end
if #trainer > 0 then
text(rows, format(L.TWINKHELPER_PET_TRAINER, concat(trainer, ", ")), C.grey, 8)
end
end
end
end
text(rows, L.TWINKHELPER_PET_HOWTO, C.grey)
text(rows, L.TWINKHELPER_PET_CARE, C.grey)
end
local function gearRows()
local rows = {}
local class, bracket = internal.ViewClass(), internal.Bracket()
local source = internal.Source(bracket)
local faction = internal.ViewFaction()
if internal.OwnClass() then
internal.Progress()
end
local name = internal.SelectedBuild(source, class, bracket)
local gear, info = internal.Rows(class, source, name, bracket, faction)
local cap = internal.Cap()
if cap and cap ~= bracket then
text(rows, format(L.TWINKHELPER_SHOWING, bracket, cap), C.orange)
end
if not info then
text(rows, L.TWINKHELPER_NO_BUILDS)
return rows
end
header(rows, format(L.TWINKHELPER_GEAR_HEAD, className(class), info.title, bracket, internal.SOURCES[source]))
if info.summary and info.summary ~= "" then
text(rows, info.summary, C.gold)
end
for _, r in ipairs(gear) do
if r.id then
itemRow(rows, r)
else
text(rows, format("|cff808080%s|r  %s", r.label or "", r.name or ""), nil, 4)
end
end
rows[#rows + 1] = { type = "spacer" }
if info.statPriority and info.statPriority ~= "" then
text(rows, format(L.TWINKHELPER_STATS, info.statPriority), C.gold)
end
for _, k in ipairs({ "engineering", "howToGear" }) do
if info[k] and info[k] ~= "" then
text(rows, info[k])
end
end
for _, n in ipairs(info.notes or {}) do
text(rows, n)
end
if source == "FB" then
text(rows, L.TWINKHELPER_FB_ENCHANTS)
end
if class == "HUNTER" then
petRows(rows, name, bracket, faction)
end
for _, g in ipairs(internal.Picks(bracket, faction)) do
if #g.rows > 0 then
header(rows, format(L.TWINKHELPER_PICKS, g.title, bracket))
if g.note then
text(rows, g.note, C.grey)
end
for _, r in ipairs(g.rows) do
itemRow(rows, r)
end
end
end
if internal.OwnClass() then
shopping(rows, gear)
else
text(rows, L.TWINKHELPER_SHOP_OWN, C.grey)
end
text(rows, NOTE[source], C.grey)
if not internal.HasSyndicator() then
text(rows, L.TWINKHELPER_SYNDICATOR, C.grey)
end
return rows
end

-- Talents tab.
local function talentRanks()
local ranks = ns.Talents and ns.Talents.Ranks and ns.Talents.Ranks() or {}
if next(ranks) or not (_G.GetNumTalentTabs and _G.GetTalentInfo) then
return ranks
end
pcall(function()
for tab = 1, _G.GetNumTalentTabs() do
for i = 1, (_G.GetNumTalents and _G.GetNumTalents(tab) or 0) do
local name, _, _, _, rank = _G.GetTalentInfo(tab, i)
if name then
ranks[name] = rank
end
end
end
end)
return ranks
end
local function rankText(have, want)
if not have then
return ""
end
return format(have >= want and "|cff20ff20%d/%d|r" or "|cffff8020%d/%d|r", have, want)
end
local function talentRows()
local rows = {}
local class = internal.ViewClass()
local have = internal.OwnClass() and talentRanks() or {}
local bracket = internal.Bracket()
local b = internal.BracketInfo(bracket)
if b then
text(rows, format(L.TWINKHELPER_TALENTS_POINTS, b.cap, b.talents, b.talentsLegacy), nil, nil, "GameFontHighlight")
end
local specs = D.Specs[bracket] and D.Specs[bracket][class]
if specs then
header(rows, format(L.TWINKHELPER_SPECS, bracket))
for _, spec in ipairs(specs) do
text(rows, format("|cffffffff%s|r: %s (%s)  |cff808080%s|r", spec.spec, spec.name, spec.points, spec.source), nil, 2,
"GameFontNormal")
text(rows, spec.talents, { 0.4, 0.8, 1 }, 14)
text(rows, spec.summary, C.grey, 14)
end
end
local note = D.ClassNotes[bracket] and D.ClassNotes[bracket][class]
if note then
header(rows, L.TWINKHELPER_NOTE)
text(rows, note, C.grey)
end
if bracket ~= 19 then
text(rows, L.TWINKHELPER_TALENTS_19, C.orange)
end
local m = D.Mocha19[class]
for _, build in ipairs(m and m.talents or {}) do
header(rows, format(L.TWINKHELPER_MOCHA, build.build))
for _, points in ipairs({ 10, 15 }) do
local block = build.points[points]
if block then
text(rows, format(L.TWINKHELPER_MOCHA_POINTS, points, block.split ~= "" and (" (" .. block.split .. ")") or ""),
C.gold, 2)
for _, t in ipairs(block.picks) do
text(rows, format("%s  |cffffffff%d/%d|r  %s", t.name, t.rank, t.max, rankText(have[t.name], t.rank)), nil, 14)
end
if block.note ~= "" then
text(rows, block.note, C.grey, 14)
end
end
end
end
local ft = D.FT19[class]
local side = internal.ViewFaction() == "Horde" and "H" or "A"
for _, t in ipairs(ft and ft.talents or {}) do
if t.faction == "both" or t.faction == side then
header(rows, format(L.TWINKHELPER_FT_TREE, t.build))
for _, tree in ipairs(t.trees) do
text(rows, tree.tree, C.gold, 2)
for _, pick in ipairs(tree.picks) do
local icon = _G.C_Spell and _G.C_Spell.GetSpellTexture and _G.C_Spell.GetSpellTexture(pick.spell)
rows[#rows + 1] = { type = "spell", spellID = pick.spell, icon = icon, name = pick.name, indent = 10,
status = format("%d/%d", pick.rank, pick.max) .. (have[pick.name] and ("  " .. rankText(have[pick.name], pick.rank)) or "") }
end
end
end
end
text(rows, L.TWINKHELPER_TALENTS_YOURS, C.grey)
return rows
end

-- Enchants tab.
local function enchantRows()
local rows = {}
local class, faction = internal.ViewClass(), internal.ViewFaction()
text(rows, format(L.TWINKHELPER_ENCHANTS_HEAD, className(class), faction), nil, nil, "GameFontHighlight")
if internal.Bracket() ~= 19 then
text(rows, L.TWINKHELPER_ENCHANTS_ABOVE, C.orange)
end
for _, name in ipairs(internal.BuildsFor("FT", class, 19)) do
header(rows, format(L.TWINKHELPER_FT_BUILD, name))
local any = false
for _, r in ipairs((internal.Rows(class, "FT", name, 19, faction))) do
if r.enchant then
any = true
local icon = r.enchantSpell and _G.C_Spell and _G.C_Spell.GetSpellTexture and _G.C_Spell.GetSpellTexture(r.enchantSpell)
rows[#rows + 1] = { type = "spell", spellID = r.enchantSpell, icon = icon or 136244, label = r.label, name = r.enchant,
status = "|cff808080" .. r.name .. "|r", indent = 4 }
end
end
if not any then
text(rows, L.TWINKHELPER_NO_ENCHANTS, C.grey, 4)
end
end
local m = D.Mocha19[class]
for _, set in ipairs(m and m.enchants or {}) do
header(rows, format(L.TWINKHELPER_MOCHA, set.spec))
for _, slot in ipairs(set.slots) do
text(rows, format("|cffffd100%s:|r %s", slot.label, slot.text), nil, 6)
end
end
text(rows, L.TWINKHELPER_TRADE, C.grey)
return rows
end

-- Consumables tab: the kit for your class and bracket, what you carry, and what stacks.
local function fits(c, class)
for _, k in ipairs(c["for"] or { "ALL" }) do
if k == "ALL" or k == class then
return true
end
end
end
function internal.Kit(bracket, class, faction)
local side = faction == "Horde" and "H" or faction == "Alliance" and "A"
local list = bracket == 19 and D.Consumables19 or D.ConsumablesBracket[bracket]
local out = {}
for _, c in ipairs(list or {}) do
local id = D.ConsumableIDs[c.name]
if id and fits(c, class) and not (c.side and side and c.side ~= side) then
out[#out + 1] = { name = c.name, id = id, note = c.note, role = c.role, xp = c.xp,
stack = D.Stacking[id] or { kind = "other" } }
end
end
return out
end
-- What doesn't stack: pairs of lasting effects that change the same thing.
function internal.Clashes(kit)
local byGroup, clashes, seen = {}, {}, {}
for _, c in ipairs(kit) do
if c.stack.kind == "elixir" or c.stack.kind == "buff" then
for _, g in ipairs(c.stack.groups or {}) do
byGroup[g] = byGroup[g] or {}
table.insert(byGroup[g], c.name)
end
end
end
for _, names in pairs(byGroup) do
if #names > 1 then
table.sort(names)
local key = concat(names, "|")
if not seen[key] then
seen[key] = true
clashes[#clashes + 1] = names
end
end
end
table.sort(clashes, function(a, b) return a[1] < b[1] end)
return clashes
end
local KIND = {
potion = L.TWINKHELPER_KIND_POTION, elixir = L.TWINKHELPER_KIND_ELIXIR, buff = L.TWINKHELPER_KIND_BUFF,
weapon = L.TWINKHELPER_KIND_WEAPON, bandage = L.TWINKHELPER_KIND_BANDAGE, other = "",
}
local function consumableRows()
local rows = {}
local class, bracket = internal.ViewClass(), internal.Bracket()
local kit = internal.Kit(bracket, class, internal.ViewFaction())
text(rows, format(L.TWINKHELPER_KIT_HEAD, className(class), bracket), nil, nil, "GameFontHighlight")
if #kit == 0 then
text(rows, L.TWINKHELPER_KIT_NONE, C.orange)
return rows
end
header(rows, format(L.TWINKHELPER_KIT, className(class)))
for _, c in ipairs(kit) do
local name, quality, icon = itemInfo(c.id)
local count = internal.OwnClass() and (_G.C_Item.GetItemCount(c.id, true) or 0) or nil
local sub = (c.xp and "|cffff4040" or "|cffbbbbbb") .. c.note .. "|r"
if c.stack.effect then
sub = sub .. "  |cff66ccff" .. c.stack.effect .. "|r"
end
if c.role then
sub = sub .. "  |cff4a87f5[" .. c.role:lower() .. "]|r"
end
local kind = KIND[c.stack.kind] or ""
rows[#rows + 1] = {
type = "item", itemID = c.id, icon = icon, name = name or c.name, quality = quality, sub = sub, subColor = C.white,
status = (count and (count > 0 and format(L.TWINKHELPER_KIT_HAVE, count) or L.TWINKHELPER_KIT_NONE_HAVE) or "")
.. (kind ~= "" and ("\n|cff808080" .. kind .. "|r") or ""),
tooltip = kind ~= "" and { kind } or nil,
}
end
header(rows, L.TWINKHELPER_STACKING)
local kinds = {}
for _, c in ipairs(kit) do
kinds[c.stack.kind] = kinds[c.stack.kind] or {}
table.insert(kinds[c.stack.kind], c.name)
end
for _, k in ipairs({ "potion", "weapon", "bandage" }) do
if kinds[k] and #kinds[k] > 0 then
text(rows, format("|cffffd100%s|r  %s", L["TWINKHELPER_STACK_" .. k:upper()], concat(kinds[k], ", ")), nil, 4)
end
end
local clashes = internal.Clashes(kit)
for _, names in ipairs(clashes) do
text(rows, format(L.TWINKHELPER_STACK_CLASH, concat(names, ", ")), C.orange, 4)
end
if (kinds.elixir or kinds.buff) then
text(rows, L.TWINKHELPER_STACK_REST, C.green, 4)
end
text(rows, L.TWINKHELPER_STACK_SOURCE, C.grey, 4)
if D.ConsumableNotes[class] then
text(rows, D.ConsumableNotes[class], C.gold, 4)
end
text(rows, D.ConsumableNotes.ALL, C.gold, 4)
text(rows, bracket == 19 and L.TWINKHELPER_KIT_SOURCE or L.TWINKHELPER_KIT_SOURCE_HIGH, C.grey)
return rows
end

-- Legacy tab.
local function legacyRows()
local rows = {}
local legacy = D.Legacy
text(rows, format(L.TWINKHELPER_LEGACY_HEAD, legacy.maxPoints), nil, nil, "GameFontHighlight")
header(rows, L.TWINKHELPER_LEGACY_BUILDS)
for _, b in ipairs(legacy.builds) do
local parts, total = {}, 0
for _, tree in ipairs(legacy.trees) do
for _, perk in ipairs(tree.perks) do
local n = b.points[perk.name]
if n then
parts[#parts + 1] = format("%s %d/%d", perk.name, n, perk.ranks)
total = total + n
end
end
end
text(rows, format(L.TWINKHELPER_LEGACY_POINTS, b.name, total), C.gold, 2, "GameFontNormal")
text(rows, concat(parts, ",  "), nil, 14)
text(rows, b.why, C.grey, 14)
end
text(rows, L.TWINKHELPER_LEGACY_ORDER, C.orange)
for _, tree in ipairs(legacy.trees) do
header(rows, format(L.TWINKHELPER_LEGACY_TREE, tree.name))
for _, perk in ipairs(tree.perks) do
local line = format("|cffffd100%s|r (%d)  %s", perk.name, perk.ranks, perk.effect)
if perk.req then
line = line .. format(L.TWINKHELPER_LEGACY_REQ, perk.req)
end
if perk.bgOff then
line = line .. L.TWINKHELPER_LEGACY_BG
end
text(rows, line, nil, 4)
if perk.twink then
text(rows, perk.twink, C.green, 18)
end
end
end
header(rows, L.TWINKHELPER_LEGACY_ROUTE)
for i, step in ipairs(legacy.earnRoute) do
text(rows, i .. ". " .. step, nil, 4)
end
text(rows, L.TWINKHELPER_LEGACY_SOURCE, C.grey)
return rows
end

-- PvP tab.
local function progressText(have, need)
if have >= need then
return L.TWINKHELPER_DONE
end
return format("|cffffd100%s|r / %s  (%d%%)", number(have), number(need), floor(have / need * 100))
end
local function makeMacro(m)
if _G.InCombatLockdown() then
module:Print(L.TWINKHELPER_MACRO_COMBAT)
return
end
local name = "Twink " .. m.name
if _G.GetMacroIndexByName(name) > 0 then
module:Print(format(L.TWINKHELPER_MACRO_EXISTS, name))
return
end
local ok = pcall(_G.CreateMacro, name, "INV_MISC_QUESTIONMARK", m.body, true)
module:Print(format(ok and L.TWINKHELPER_MACRO_MADE or L.TWINKHELPER_MACRO_FULL, name))
end
local function pvpRows()
local rows = {}
local class, faction = internal.ViewClass(), internal.ViewFaction()
local p, ranks = internal.PvP(), D.Ranks
local rp = internal.EstimatedRP()
header(rows, L.TWINKHELPER_RANK_HEAD)
text(rows, format(L.TWINKHELPER_RANK_GAMES, p.wins, p.losses, p.weekWins, p.weekLosses, number(rp)), nil, nil,
"GameFontHighlight")
local client = internal.ClientRank()
if client and client.name then
text(rows, format(L.TWINKHELPER_RANK_CLIENT, client.name, client.rank or 0))
end
local shown = 0
for _, r in ipairs(ranks.list) do
if rp >= r.total or shown < 3 then
if rp < r.total then
shown = shown + 1
end
local reward = r.legacy and (r.reward:gsub("%+ 1 Legacy point", "|cff20ff20+ 1 Legacy point|r")) or r.reward
text(rows, format(L.TWINKHELPER_RANK_LINE, r.key and "|cffff8020*|r " or "", r.rank,
faction == "Horde" and r.H or r.A, reward, progressText(rp, r.total)), nil, 4)
end
end
local honor = internal.Honor()
text(rows, format(L.TWINKHELPER_INSIGNIA, honor and progressText(honor, ranks.insigniaHonor)
or format(L.TWINKHELPER_INSIGNIA_NEEDS, number(ranks.insigniaHonor))), nil, 4)
text(rows, format(L.TWINKHELPER_RANK_HOW, D.RankRP.win, D.RankRP.loss), C.grey, 4)
for _, n in ipairs(ranks.notes) do
text(rows, "- " .. n, C.gold, 4)
end
header(rows, L.TWINKHELPER_REP_HEAD)
local bracket = internal.Bracket()
local gear = {}
for _, source in ipairs(internal.SourcesFor(bracket)) do
for _, r in ipairs((internal.Rows(class, source, internal.SelectedBuild(source, class, bracket), bracket, faction))) do
gear[#gear + 1] = r
end
end
for _, g in ipairs(internal.RepGoals(gear, faction)) do
local standing = internal.OwnClass() and internal.Faction(g.faction)
local need = 0
for i, n in ipairs(internal.STANDING) do
if n == g.need then
need = i
end
end
local have = L.TWINKHELPER_REP_UNKNOWN
if standing and standing.reaction then
have = format("%s%s|r %d/%d", standing.reaction >= need and "|cff20ff20" or "|cffff8020",
internal.STANDING[standing.reaction] or "?", standing.value or 0, standing.max or 0)
end
text(rows, format(L.TWINKHELPER_REP_LINE, g.faction, g.need, have), nil, 4)
text(rows, concat(g.items, ", "), C.grey, 18)
end
local book = D.WSGPlaybook[class]
header(rows, format(L.TWINKHELPER_PLAYBOOK, className(class)))
local grade = { A = "|cff20ff20", B = "|cffffd100", C = "|cffff8020", D = "|cffff4040" }
for _, spec in ipairs(book or {}) do
text(rows, spec.spec, C.gold, 2, "GameFontNormal")
if spec.summary and spec.summary ~= "" then
text(rows, spec.summary, nil, 10)
end
for _, r in ipairs(spec.roles or {}) do
text(rows, format("%s%s|r  |cffffffff%s|r  |cff808080%s|r", grade[r.grade] or "", r.grade or "?", r.role, r.note or ""),
nil, 10)
if r.job and r.job ~= "" then
text(rows, r.job, nil, 22)
end
for _, tip in ipairs(r.tips or {}) do
text(rows, "- " .. tip, nil, 22)
end
if r.avoid and r.avoid ~= "" then
text(rows, format(L.TWINKHELPER_AVOID, r.avoid), C.red, 22)
end
if r.talents and r.talents ~= "" then
text(rows, format(L.TWINKHELPER_PB_TALENTS, r.talents), C.grey, 22)
end
if r.where and #r.where > 0 then
text(rows, format(L.TWINKHELPER_WHERE, concat(r.where, "; ")), C.grey, 22)
end
end
end
if not book then
text(rows, L.TWINKHELPER_NO_PLAYBOOK, C.grey)
end
header(rows, L.TWINKHELPER_MACROS)
text(rows, L.TWINKHELPER_MACROS_HOW, C.grey)
local group
for _, m in ipairs(D.Macros) do
if not m.class or m.class == class then
if m.group ~= group then
text(rows, m.group, C.gold, 2)
group = m.group
end
rows[#rows + 1] = { type = "spell", icon = 134400, name = "Twink " .. m.name, indent = 8,
status = "|cffffd100" .. (m.body:gsub("\n", " | ")):sub(1, 50) .. "|r",
tooltip = { m.body, " ", L.TWINKHELPER_MACRO_CLICK }, onClick = function() makeMacro(m) end }
end
end
return rows
end

-- Roster tab.
local refresh
local function rosterRows()
local list, me = internal.RosterList()
local rows = {}
text(rows, L.TWINKHELPER_ROSTER_HEAD, nil, nil, "GameFontHighlight")
header(rows, format(L.TWINKHELPER_ROSTER_COUNT, #list))
for _, x in ipairs(list) do
local e = x.e
local color = _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[e.class]
local name = color and color:WrapTextInColorCode(x.key) or x.key
local xp = e.state == "OVER" and L.TWINKHELPER_ROSTER_OVER
or e.state == "CAP" and format(L.TWINKHELPER_ROSTER_BUFFER, number(e.remaining or 0)) or L.TWINKHELPER_ROSTER_LEVELING
local gear = e.gearTotal and e.gearTotal > 0 and format(L.TWINKHELPER_ROSTER_GEAR, e.gearHave, e.gearTotal,
(e.enchants or 0) > 0 and format(L.TWINKHELPER_ROSTER_ENCHANTS, e.enchants) or "") or L.TWINKHELPER_ROSTER_NO_GEAR
rows[#rows + 1] = {
type = "spell", name = name .. (x.key == me and L.TWINKHELPER_ROSTER_YOU or ""),
icon = e.class and ("Interface\\Icons\\ClassIcon_" .. e.class:sub(1, 1) .. e.class:sub(2):lower()) or 134400,
status = format("%d / %s  %s", e.level or 0, e.cap and tostring(e.cap) or "-", xp),
tooltip = {
format("%s %s, %s", e.race or "", className(e.class or ""), e.faction or ""),
format(L.TWINKHELPER_ROSTER_BUILD, e.build or "?", tostring(e.bracket or "?"),
e.source and internal.SOURCES[e.source] or "?"),
gear,
format(L.TWINKHELPER_ROSTER_BG, e.wins or 0, e.losses or 0, number(e.rp or 0)),
format(L.TWINKHELPER_ROSTER_UPDATED, e.updated and _G.date("%m/%d %H:%M", e.updated) or "?"),
},
onClick = function(_, button)
if button == "RightButton" and _G.IsShiftKeyDown() then
if x.key == me then
module:Print(L.TWINKHELPER_ROSTER_SELF)
return
end
module.db.twinks[x.key] = nil
refresh()
end
end,
}
text(rows, format(L.TWINKHELPER_ROSTER_LINE, gear, e.wins or 0, e.losses or 0, number(e.rp or 0), e.build or ""),
C.grey, 40)
end
return rows
end

-- Prep tab.
local function prepRows()
local rows = {}
local class, faction = internal.ViewClass(), internal.ViewFaction()
local m = D.Mocha19[class] or {}
local bracket = internal.Bracket()
if D.BracketPrep[bracket] then
header(rows, format(L.TWINKHELPER_PREP_BRACKET, bracket))
for _, t in ipairs(D.BracketPrep[bracket]) do
text(rows, "- " .. t, nil, 4)
end
text(rows, format(L.TWINKHELPER_PREP_GEAR, bracket), C.grey, 4)
end
header(rows, L.TWINKHELPER_PREP_QUESTS)
for _, q in ipairs(m.quests or {}) do
local tag = q:match("^(%u) / %u:") and "both" or q:match("^(%u):")
if tag == nil or tag == "both" or (tag == "A" and faction == "Alliance") or (tag == "H" and faction == "Horde") then
text(rows, q, nil, 4)
end
end
header(rows, L.TWINKHELPER_PREP_PROFESSIONS)
for _, s in ipairs(m.professions or {}) do
text(rows, s, nil, 4)
end
local v = D.WSGVendors[faction]
header(rows, L.TWINKHELPER_PREP_VENDOR)
text(rows, format("%s - %s", v.faction, v.vendor), nil, 4)
for _, it in ipairs(D.WSGVendors.items) do
text(rows, format("%s  |cff808080%s, %s|r", faction == "Horde" and it.H or it.A, it.req, it.cost), nil, 14)
end
text(rows, format(L.TWINKHELPER_PREP_INSIGNIA, v.insignia, v.insigniaRank, v.insigniaVendor), nil, 4)
header(rows, L.TWINKHELPER_PREP_CHECKLIST)
for _, t in ipairs(D.Prep19) do
text(rows, "- " .. t, nil, 4)
end
return rows
end

-- Wuber tab: service characters for the Wuber addon. Warlock: a level 20 summoner (Ritual of Summoning comes at 20).
-- Mage: a level 60 Wuber Eats courier (food and water). Data: tools/twink/src/Wuber.lua.
local SHARD = 6265
local CAP_NAMES = { ["20"] = L.TWINKHELPER_CAP_SUMMONER, off = L.TWINKHELPER_CAP_OFF }
local function wuberRows()
local rows = {}
local class, faction = internal.ViewClass(), internal.ViewFaction()
local guide = D.Wuber[class]
if not guide then
text(rows, L.TWINKHELPER_WUBER_NONE, nil, nil, "GameFontHighlight")
return rows
end
header(rows, guide.title)
text(rows, guide.intro, nil, nil, "GameFontHighlight")
if guide.cap and internal.OwnClass() then
local name = CAP_NAMES[guide.cap] or guide.cap
local set = module.db.cap == guide.cap
text(rows, format(set and L.TWINKHELPER_WUBER_CAP_OK or L.TWINKHELPER_WUBER_CAP, name), set and C.green or C.orange, 4)
end
local addons = _G.C_AddOns
local ok, have = pcall(function() return addons.DoesAddOnExist("Wuber") end)
text(rows, (ok and have == true) and L.TWINKHELPER_WUBER_HAVE or L.TWINKHELPER_WUBER_MISSING, C.grey, 4)
if class == "WARLOCK" and internal.OwnClass() then
local okCount, bags, all = pcall(function()
return _G.C_Item.GetItemCount(SHARD), _G.C_Item.GetItemCount(SHARD, true)
end)
if okCount and ns.IsNumber(bags) and ns.IsNumber(all) then
text(rows, format(L.TWINKHELPER_WUBER_SHARDS, bags, all), bags < 4 and C.orange or C.white, 4)
end
end
for _, sec in ipairs(guide.sections) do
header(rows, sec.title)
for _, line in ipairs(sec.lines) do
text(rows, "- " .. line, nil, 4)
end
end
for _, t in ipairs(guide.talents) do
header(rows, format(L.TWINKHELPER_WUBER_TALENTS, t.points, t.spec))
text(rows, t.talents, { 0.4, 0.8, 1 }, 4)
text(rows, t.note, C.grey, 4)
end
local side = faction == "Horde" and "H" or "A"
for _, g in ipairs(guide.items) do
header(rows, format(L.TWINKHELPER_WUBER_ITEMS, g.title))
for _, x in ipairs(g.items) do
-- the two PvP insignias: only your faction's
local only = x[1] == 274445 and "A" or x[1] == 274444 and "H" or nil
if not only or only == side then
local row = internal.MakeRow(nil, nil, x[1])
row.note = x[2]
itemRow(rows, row)
end
end
end
text(rows, guide.sources, C.grey)
return rows
end
internal.WuberRows = wuberRows

-- The window.
local TABS = {
{ "twink", L.TWINKHELPER_TAB_TWINK, twinkRows },
{ "gear", L.TWINKHELPER_TAB_GEAR, gearRows },
{ "talents", L.TWINKHELPER_TAB_TALENTS, talentRows },
{ "enchants", L.TWINKHELPER_TAB_ENCHANTS, enchantRows },
{ "consumables", L.TWINKHELPER_TAB_CONSUMABLES, consumableRows },
{ "legacy", L.TWINKHELPER_TAB_LEGACY, legacyRows },
{ "pvp", L.TWINKHELPER_TAB_PVP, pvpRows },
{ "roster", L.TWINKHELPER_TAB_ROSTER, rosterRows },
{ "prep", L.TWINKHELPER_TAB_PREP, prepRows },
{ "wuber", L.TWINKHELPER_TAB_WUBER, wuberRows },
}
internal.TABS = TABS
local window
local function currentTab()
local key = module.db.view.tab
for i, t in ipairs(TABS) do
if t[1] == key then
return i
end
end
return 1
end
function refresh()
if not (window and window:IsShown()) then
return
end
local index = currentTab()
for i, tab in ipairs(window.tabs) do
if _G.PanelTemplates_SetTab and i == index then
_G.PanelTemplates_SetTab(window, i)
end
tab:SetEnabled(i ~= index)
end
for _, p in ipairs(window.pickers) do
p:Refresh()
end
local gear = TABS[index][1] == "gear"
window.source:SetShown(gear)
window.build:SetShown(gear)
window.list:SetRows(TABS[index][3]())
end
internal.Refresh = ns.Frames.Coalesce(refresh, 0.3, module)
local function setView(key, value)
module.db.view[key] = value
refresh()
end
local function makeWindow()
window = ns.Frames.PortraitWindow("MyForeverSuiteTwinkHelper", L.TWINKHELPER_TITLE_WINDOW, {
width = 720, height = 600, resize = { 560, 360, 1200, 1100 },
layout = function() return module.db.window end,
})
local inset = window.Inset or window
window.pickers = {}
local function add(p, ...)
p:SetPoint(...)
window.pickers[#window.pickers + 1] = p
return p
end
window.class = add(picker(window, 130, function()
local out = {}
for _, c in ipairs(CLASS_ORDER) do
out[#out + 1] = { className(c), c }
end
return out
end, internal.ViewClass, function(v)
local _, own = _G.UnitClass("player")
setView("class", v ~= own and v or nil)
end), "TOPLEFT", 64, -30)
window.bracket = add(picker(window, 90, function()
local out = {}
for _, b in ipairs(internal.GearBrackets()) do
out[#out + 1] = { format(L.TWINKHELPER_LEVEL_PICK, b), b }
end
return out
end, internal.Bracket, function(v) setView("bracket", v) end), "LEFT", window.class, "RIGHT", 4, 0)
window.faction = add(picker(window, 80, function()
return { { "|cff4a87f5Alliance|r", "Alliance" }, { "|cffe63333Horde|r", "Horde" } }
end, internal.ViewFaction, function(v) setView("faction", v ~= _G.UnitFactionGroup("player") and v or nil) end),
"LEFT", window.bracket, "RIGHT", 4, 0)
window.source = add(picker(window, 150, function()
local out = {}
for _, s in ipairs(internal.SourcesFor(internal.Bracket())) do
out[#out + 1] = { internal.SOURCES[s], s }
end
return out
end, function() return internal.Source() end, function(v) setView("source", v) end), "LEFT", window.faction,
"RIGHT", 4, 0)
window.build = add(picker(window, 200, function()
local out = {}
for _, name in ipairs(internal.BuildsFor(internal.Source(), internal.ViewClass(), internal.Bracket())) do
out[#out + 1] = { name, name }
end
return out
end, function()
return internal.SelectedBuild(internal.Source(), internal.ViewClass(), internal.Bracket())
end, function(v)
internal.SetBuild(internal.Source(), internal.Bracket(), v)
refresh()
end), "LEFT", window.source, "RIGHT", 4, 0)
local panel = CreateFrame("Frame", nil, inset)
panel:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4)
panel:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -4, 4)
window.list = newList(panel)
window.tabs = {}
for i, t in ipairs(TABS) do
local ok, tab = pcall(CreateFrame, "Button", "MyForeverSuiteTwinkHelperTab" .. i, window, "PanelTabButtonTemplate")
if not ok then
tab = ns.Frames.Button(window, t[2], 70)
end
tab:SetID(i)
tab:SetText(t[2])
if i == 1 then
tab:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 12, 2)
else
-- The current tab art sits 3 px apart, as the game's own windows place it; the old art overlapped.
tab:SetPoint("LEFT", window.tabs[i - 1], "RIGHT", 3, 0)
end
tab:SetScript("OnClick", function()
setView("tab", t[1])
end)
window.tabs[i] = tab
end
window.numTabs = #TABS
-- The tabs fit under the window: narrower than all of them at full width, each gets a share.
local function fitTabs()
if not _G.PanelTemplates_TabResize then
return
end
local width = window:GetWidth()
if not ns.IsNumber(width) then
return
end
local share = math.floor((width - 24 - 3 * (#window.tabs - 1)) / #window.tabs)
for _, tab in ipairs(window.tabs) do
_G.PanelTemplates_TabResize(tab, 0, nil, nil, share)
end
end
internal.fitTabs = fitTabs
fitTabs()
window:SetScript("OnShow", refresh)
window:SetScript("OnSizeChanged", function()
fitTabs()
if window:IsShown() then
window.list:SetRows(window.list.lastRows or {})
end
end)
window:Hide()
end
function internal.Toggle(tab)
if not window then
makeWindow()
end
if tab then
module.db.view.tab = tab
window:Show()
refresh()
return
end
window:SetShown(not window:IsShown())
end
function internal.Hide()
if window then
window:Hide()
end
end
