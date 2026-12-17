local _, ns = ...
local _G, ipairs, pairs, type, wipe, tonumber, tostring = _G, ipairs, pairs, type, wipe, tonumber, tostring
local format, huge = string.format, math.huge
local C_AddOns, C_Item, UnitClass, UnitLevel = C_AddOns, C_Item, UnitClass, UnitLevel
local L = ns.L
local ItemButtons, ItemStats, Equipment, Talents = ns.ItemButtons, ns.ItemStats, ns.Equipment, ns.Talents
local ItemTooltip = ns.ItemTooltip
local module = ns.NewModule("UpgradeArrows", L.UPGRADEARROWS_DESC, {
enabled = false,
threshold = 0,
corner = "TOPLEFT",
downCorner = "TOPLEFT",
size = 18,
padding = 1,
percent = false,
tooltip = "name",
scores = false,
downgrades = true,
higher = true,
ahead = 5,
later = "gray",
tools = true,
bags = true,
reagentBag = true,
bank = true,
merchant = true,
loot = true,
quests = true,
auction = true,
weights = {},
trees = {},
})
module.title = L.UPGRADEARROWS_TITLE
module.pageTitle = L.UPGRADEARROWS_PAGE_TITLE
module.category = "items"
module.presets = { developer = { enabled = true } }
module.added = "1.0.0-beta.1"
module.perCharacter = { trees = true }
module.internal = {}
local internal = module.internal
local function fitsClass(class, choice)
if type(choice) ~= "string" then
return false
elseif choice == "bear" then
return class == "DRUID"
end
local index = tonumber(choice)
return choice == "auto" or (index == 1 or index == 2 or index == 3) and choice == tostring(index)
end
ns.MigrateCharacter(5, function(char, db)
local saved = db.settings and db.settings.UpgradeArrows
local choice = saved and saved.profile
if saved then
saved.profile = nil
end
local class = internal.PlayerClass()
if type(choice) ~= "string" or choice == "auto" or not fitsClass(class, choice) then
return
end
char.data = type(char.data) == "table" and char.data or {}
local own = type(char.data.UpgradeArrows) == "table" and char.data.UpgradeArrows or {}
char.data.UpgradeArrows = own
own.trees = type(own.trees) == "table" and own.trees or {}
own.trees[class] = choice
end)
local CORNERS = ItemButtons.CORNERS
module.options = {
{
key = "threshold", name = L.UPGRADEARROWS_THRESHOLD, description = L.UPGRADEARROWS_THRESHOLD_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL, min = 0, max = 25, step = 1, format = "%d%%",
},
{
key = "downgrades", name = L.UPGRADEARROWS_DOWNGRADES, description = L.UPGRADEARROWS_DOWNGRADES_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL,
},
{
key = "higher", name = L.UPGRADEARROWS_HIGHER, description = L.UPGRADEARROWS_HIGHER_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL, slider = "ahead",
},
{
key = "ahead", name = L.UPGRADEARROWS_AHEAD, description = L.UPGRADEARROWS_AHEAD_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL, requires = "higher",
min = 1, max = 20, step = 1, format = L.UPGRADEARROWS_AHEAD_FORMAT,
},
{
key = "later", name = L.UPGRADEARROWS_LATER, description = L.UPGRADEARROWS_LATER_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL, requires = "higher", added = "1.1.0",
choices = {
{ "gray", L.UPGRADEARROWS_LATER_GRAY },
{ "same", L.UPGRADEARROWS_LATER_SAME },
},
},
{
key = "tools", name = L.UPGRADEARROWS_TOOLS, description = L.UPGRADEARROWS_TOOLS_DESC,
section = L.UPGRADEARROWS_SECTION_GENERAL,
},
{
key = "tooltip", name = L.UPGRADEARROWS_TOOLTIP, description = L.UPGRADEARROWS_TOOLTIP_DESC,
section = L.UPGRADEARROWS_SECTION_TOOLTIP,
choices = {
{ "name", L.UPGRADEARROWS_TOOLTIP_NAME },
{ "line", L.UPGRADEARROWS_TOOLTIP_LINE },
{ "off", L.UPGRADEARROWS_TOOLTIP_OFF },
},
},
{
key = "scores", name = L.UPGRADEARROWS_SCORES, description = L.UPGRADEARROWS_SCORES_DESC,
section = L.UPGRADEARROWS_SECTION_TOOLTIP,
},
ItemButtons.CornerOption(L.UPGRADEARROWS_CORNER_DESC, L.UPGRADEARROWS_SECTION_ARROW),
{
key = "downCorner", name = L.UPGRADEARROWS_DOWNCORNER, description = L.UPGRADEARROWS_DOWNCORNER_DESC,
section = L.UPGRADEARROWS_SECTION_ARROW, choices = CORNERS,
shown = function(db) return db.downgrades end,
},
ItemButtons.SizeOption(L.UPGRADEARROWS_SIZE, L.UPGRADEARROWS_SIZE_DESC, L.UPGRADEARROWS_SECTION_ARROW,
{ min = 12, changed = "1.2.0" }),
ItemButtons.PaddingOption(L.UPGRADEARROWS_SECTION_ARROW),
{
key = "percent", name = L.UPGRADEARROWS_PERCENT_ICON, description = L.UPGRADEARROWS_PERCENT_ICON_DESC,
section = L.UPGRADEARROWS_SECTION_ARROW,
},
ItemButtons.PlaceOption("bags", L.UPGRADEARROWS_BAGS_DESC),
{
key = "reagentBag", name = L.UPGRADEARROWS_REAGENT_BAG, description = L.UPGRADEARROWS_REAGENT_BAG_DESC,
section = L.ICONMARK_SECTION_SHOW, requires = "bags",
},
ItemButtons.PlaceOption("bank", L.UPGRADEARROWS_BANK_DESC),
ItemButtons.PlaceOption("merchant", L.UPGRADEARROWS_MERCHANT_DESC),
ItemButtons.PlaceOption("auction", L.UPGRADEARROWS_AUCTION_DESC),
ItemButtons.PlaceOption("loot", L.UPGRADEARROWS_LOOT_DESC),
ItemButtons.PlaceOption("quests", L.UPGRADEARROWS_QUESTS_DESC),
}
module.notice = {
{ text = L.UPGRADEARROWS_NOTICE, description = L.UPGRADEARROWS_NOTICE_DESC },
{
text = L.UPGRADEARROWS_OTHER_ADDON,
description = L.UPGRADEARROWS_OTHER_ADDON_DESC,
shown = function()
return module.enabled and C_AddOns and C_AddOns.IsAddOnLoaded
and ns.IsTrue(C_AddOns.IsAddOnLoaded("UpgradeArrow"))
end,
},
}
local ATLAS = "bags-greenarrow"
local DOWN_FILE = "Interface\\Buttons\\UI-MicroStream-Red"
local DOWN_ATLAS = "UI-HUD-MicroMenu-StreamDLRed-Up"
local TEXT_ARROW = 14
local GREEN = { 0.1, 1, 0.1 }
local RED = { 1, 0.125, 0.125 }
local GRAY = { 0.5, 0.5, 0.5 }
local PI = math.pi
local profile
function internal.PlayerClass()
local _, class = UnitClass("player")
return ns.IsText(class, true) and class or "?"
end
function internal.ResolveProfile(class, choice)
if choice == "bear" and class == "DRUID" then
return internal.Profile(class, 1, true), false
elseif tonumber(choice) then
return internal.Profile(class, tonumber(choice)), false
end
local best = Talents.Dominant()
if best and best.spent > 0 then
return internal.Profile(class, best.index), false
end
return internal.Profile(class, 1), true
end
function internal.ProfileChoice()
local class = internal.PlayerClass()
local choice = module.db.trees[class]
return fitsClass(class, choice) and choice or "auto"
end
local function updateProfile()
local guess
profile, guess = internal.ResolveProfile(internal.PlayerClass(), internal.ProfileChoice())
profile.guess = guess
end
function internal.CurrentProfile()
return profile
end
local results = {}
local waiting = {}
local Profiler = ns.Profiler
local PART_SCORE = Profiler.Part(module, L.UPGRADEARROWS_PART_SCORE)
local HAND_SLOTS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true,
INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }
local function scoreOf(info)
return ItemStats.Score(ItemStats.Slotted(info.stats, info.slot), profile.weights)
end
local function compute(link)
local info, itemID = ItemStats.Get(link)
if not info then
if itemID then
waiting[itemID] = true
end
return nil
end
local ahead = module.db.higher and module.db.ahead or 0
if not Equipment.Slots(info.slot) or not Equipment.CanUse(link, info.minLevel, ahead)
or module.db.tools and ns.Professions.IsTool(info.id, info.classID, info.subclassID)
or Equipment.IsWorn(link) then
return false
end
local score = scoreOf(info)
local alternatives, partners = Equipment.Rivals(link, info.slot)
local partner, partnerScore
for _, partnerLink in ipairs(partners or {}) do
local partnerInfo, partnerID = ItemStats.Get(partnerLink)
if not partnerInfo then
if partnerID then
waiting[partnerID] = true
end
return nil
end
local value = scoreOf(partnerInfo)
if not partnerScore or value > partnerScore then
partner, partnerScore = partnerLink, value
end
end
score = score + (partnerScore or 0)
local rival
for _, alternative in ipairs(alternatives) do
local sum = 0
for _, wornLink in ipairs(alternative) do
local wornInfo, wornID = ItemStats.Get(wornLink)
if not wornInfo then
if wornID then
waiting[wornID] = true
end
return nil
end
sum = sum + scoreOf(wornInfo)
end
if not rival or sum < rival then
rival = sum
end
end
rival = rival or 0
local threshold = module.db.threshold
local upgrade, percent = ItemStats.Compare(score, rival, threshold)
local downgrade = not upgrade and percent ~= nil and percent < -threshold
local level = UnitLevel("player")
local later = ns.IsNumber(level) and info.minLevel > level and info.minLevel or nil
return { upgrade = upgrade, downgrade = downgrade, percent = percent, score = score, rival = rival,
later = later, partner = partner, hand = HAND_SLOTS[info.slot] }
end
local function grayed(result)
return type(result) == "table" and result.upgrade and result.later and module.db.later == "gray"
end
local function evaluate(link)
if not (link and profile) then
return nil
end
local result = results[link]
if result == nil then
result = Profiler.Call(PART_SCORE, compute, link)
if result ~= nil then
results[link] = result
end
end
return result
end
local function markOf(link)
local result = link and evaluate(link)
if result and (result.upgrade or (result.downgrade and module.db.downgrades)) then
return result
end
return false
end
local function forgetScores()
wipe(results)
ns.Providers.Changed("upgrades")
end
local provider = {
Evaluate = function(link)
local result = evaluate(link)
if not result then
return result
end
return { upgrade = result.upgrade, downgrade = result.downgrade, percent = result.percent,
score = result.score, rival = result.rival }
end,
Score = function(link)
local info = profile and ItemStats.Get(link)
return info and scoreOf(info) or nil
end,
Profile = function()
if not profile then
return nil
end
local weights = {}
for stat, weight in pairs(profile.weights) do
weights[stat] = weight
end
return { key = profile.key, class = profile.class, tab = not profile.bear and profile.index or nil,
bear = profile.bear and true or false, guess = profile.guess and true or false, weights = weights }
end,
}
local function makeMark(icon)
local frame = icon.CreateTexture and icon or icon:GetParent()
local arrow = frame:CreateTexture(nil, "OVERLAY", nil, 2)
arrow:SetAtlas(ATLAS)
local text = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
text:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
local mark = { icon = icon, arrow = arrow, text = text }
function mark:Show()
arrow:Show()
end
function mark:Hide()
arrow:Hide()
text:Hide()
end
return mark
end
local arrows = ItemButtons.Overlays(makeMark)
local rewardArrows = ItemButtons.Overlays(function(button)
return makeMark(ItemButtons.RewardIcon(button))
end)
local hasArt, hasDownArt, hasDownFile
local TEXT_ANCHORS = {
TOPRIGHT = { "TOPRIGHT", "BOTTOMRIGHT", -1, 1 },
TOPLEFT = { "TOPLEFT", "BOTTOMLEFT", 1, 1 },
BOTTOMRIGHT = { "BOTTOMRIGHT", "TOPRIGHT", -1, -1 },
BOTTOMLEFT = { "BOTTOMLEFT", "TOPLEFT", 1, -1 },
}
local function setArrow(set, key, result)
local mark = set:Set(key, hasArt and result)
if not mark then
return
end
local size = ItemButtons.MarkSize(mark.icon, module.db.size)
local down = type(result) == "table" and not result.upgrade
local gray = grayed(result)
local color = down and RED or gray and GRAY or GREEN
local corner = down and module.db.downCorner or module.db.corner
corner = TEXT_ANCHORS[corner] and corner or "TOPRIGHT"
local arrow, text = mark.arrow, mark.text
local anchor = TEXT_ANCHORS[corner]
local padding = module.db.padding or 0
arrow:ClearAllPoints()
arrow:SetPoint(corner, mark.icon, corner, anchor[3] * padding, -anchor[4] * padding)
arrow:SetSize(size, size)
arrow:SetDesaturated(down or gray and true or false)
arrow:SetRotation(down and PI or 0)
if down then
arrow:SetVertexColor(color[1], color[2], color[3])
else
arrow:SetVertexColor(1, 1, 1)
end
text:SetTextColor(color[1], color[2], color[3])
local percent = module.db.percent and type(result) == "table" and result.percent
if percent then
text:SetText(format(L.UPGRADEARROWS_PERCENT, percent))
text:ClearAllPoints()
text:SetPoint(anchor[1], arrow, anchor[2], anchor[3], anchor[4])
text:Show()
else
text:Hide()
end
end
local function clearArrows()
arrows:HideAll()
rewardArrows:HideAll()
end
local REAGENT_BAG = ns.Bags.REAGENT
local walk = ItemButtons.Walk(module, function(icon, link, place, bag)
if place == "bags" and bag == REAGENT_BAG and module.db.reagentBag then
link = false
end
setArrow(arrows, icon, link and markOf(link))
end)
local rewardsWaiting
local function updateRewards(rewardsFrame)
local best, bestValue, uncached = {}, nil, false
local on = module.db.quests
local walked = ItemButtons.EachRewardChoice(rewardsFrame, function(button, _, link)
if not on then
return
end
local result = ns.IsText(link, true) and evaluate(link)
if result == nil and link then
uncached = true
elseif result and result.upgrade then
local value = result.percent or huge
if not bestValue or value > bestValue then
best, bestValue = { { button, result } }, value
elseif value == bestValue then
best[#best + 1] = { button, result }
end
end
end, rewardArrows)
if not walked then
return
end
rewardsWaiting = uncached and rewardsFrame or nil
for _, entry in ipairs(best) do
setArrow(rewardArrows, entry[1], entry[2])
end
end
local function onQuestDisplay()
local info = _G.QuestInfoFrame
updateRewards(info and info.rewardsFrame)
end
local function scoreText(number)
return ns.Text.Decimal(number, 2)
end
local function percentText(percent)
local text = scoreText(percent)
if percent > 0 and text ~= "0" then
text = "+" .. text
end
return format(L.UPGRADEARROWS_PERCENT_TOOLTIP, text)
end
local function wornLink(data)
local guid = ns.IsText(data.guid, true) and data.guid
if guid and Equipment.IsWornGUID(guid) and C_Item.GetItemLinkByGUID then
local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
return ok and ns.IsText(link, true) and link or nil
end
local link = ns.IsText(data.hyperlink, true) and data.hyperlink
return link and Equipment.IsWorn(link) and link or nil
end
local function tooltipLink(data)
local guid = ns.IsText(data.guid, true) and data.guid
if guid and Equipment.IsWornGUID(guid) then
return nil
end
if ns.IsText(data.hyperlink, true) then
return data.hyperlink
end
if guid and C_Item.GetItemLinkByGUID then
local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
if ok and ns.IsText(link, true) then
return link
end
end
local id = ItemTooltip.ItemID(data)
return id and ("item:" .. id) or nil
end
local function upgradeText(result)
if not result.upgrade then
local arrow = ""
if hasDownFile then
arrow = format("|T%s:%d:%d|t ", DOWN_FILE, TEXT_ARROW, TEXT_ARROW)
elseif hasDownArt then
arrow = format("|A:%s:%d:%d|a ", DOWN_ATLAS, TEXT_ARROW, TEXT_ARROW)
end
return arrow .. percentText(result.percent), RED
end
local text = hasArt and format("|A:%s:%d:%d|a", ATLAS, TEXT_ARROW, TEXT_ARROW) or ""
if result.percent then
text = text .. " " .. percentText(result.percent)
elseif text == "" then
text = L.UPGRADEARROWS_EMPTY_SLOT
end
return text, grayed(result) and GRAY or GREEN
end
local function onNameLine(tooltip, data, lineData)
if not (module.enabled and module.db.tooltip == "name" and profile) then
return
end
local lines = ns.IsReadable(data.lines) and data.lines
if not (type(lines) == "table" and lines[1] == lineData) then
return
end
local name = lineData.leftText
if not ns.IsText(name, true) then
return
end
local result = markOf(tooltipLink(data))
if not result then
return
end
local right, tint = upgradeText(result)
local r, g, b = 1, 1, 1
local color = lineData.leftColor
if ns.IsReadable(color) and type(color) == "table" and color.GetRGB then
r, g, b = color:GetRGB()
end
tooltip:AddDoubleLine(name, right, r, g, b, tint[1], tint[2], tint[3])
return true
end
local function onTooltip(tooltip, data)
local ownLine, shown = module.db.tooltip == "line", module.db.tooltip ~= "off"
if not (module.enabled and profile and (shown or module.db.scores)) then
return
end
local worn = module.db.scores and wornLink(data)
if worn then
local info = ItemStats.Get(worn)
if info then
ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_SCORE_LINE,
format(L.UPGRADEARROWS_SCORE_WORN, scoreText(scoreOf(info))), "right", "gray")
end
return
end
local result = evaluate(tooltipLink(data))
if not result then
return
end
if ownLine and (result.upgrade or (result.downgrade and module.db.downgrades)) then
local text, tint = upgradeText(result)
ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_LINE, text, "right", tint)
end
local partnerName = result.partner and result.partner:match("%[(.-)%]")
if partnerName and module.db.scores then
ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_PAIRED_LINE, partnerName, "right", "gray")
end
if shown and result.upgrade and result.later then
ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_LATER_LINE, format(L.UPGRADEARROWS_LATER_LEVEL, result.later),
"right", "gray")
end
if not module.db.scores then
return
end
local text
if result.rival > 0 then
text = format(L.UPGRADEARROWS_SCORE_VALUE, scoreText(result.score), scoreText(result.rival))
else
text = format(L.UPGRADEARROWS_SCORE_NONE, scoreText(result.score))
end
ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_SCORE_LINE, text, "right", "gray")
end
local function refresh()
walk:Refresh()
local info = _G.QuestInfoFrame
if info and info.rewardsFrame and info.rewardsFrame:IsVisible() then
updateRewards(info.rewardsFrame)
end
end
local refreshSoon = ns.Frames.Coalesce(function()
if module.enabled then
refresh()
end
end, 0.5, module)
local function onItemInfo(_, itemID)
if itemID and waiting[itemID] then
waiting[itemID] = nil
refreshSoon()
elseif rewardsWaiting and rewardsWaiting:IsVisible() then
refreshSoon()
end
end
local function onGearChanged()
forgetScores()
refreshSoon()
end
local function onBagsChanged()
if Equipment.WornType(16) ~= "INVTYPE_2HWEAPON" then
return
end
local any = false
for link, result in pairs(results) do
if type(result) == "table" and result.hand then
results[link] = nil
any = true
end
end
if any then
ns.Providers.Changed("upgrades")
refreshSoon()
end
end
local onLevelUp = ns.Frames.Coalesce(function()
internal.WeightsChanged()
end, 1, module)
local function onPlayerChanged()
for link, result in pairs(results) do
if result == false then
results[link] = nil
end
end
ns.Providers.Changed("upgrades")
refreshSoon()
end
local function onTalentsChanged()
local before = profile and profile.key
updateProfile()
if profile.key ~= before or profile.guess then
forgetScores()
end
refreshSoon()
end
function module:OnEnable()
hasArt = ns.Frames.HasAtlas(ATLAS)
hasDownArt = ns.Frames.HasAtlas(DOWN_ATLAS)
local getFileID = _G.GetFileIDFromPath
local ok, fileID = pcall(function()
return getFileID and getFileID(DOWN_FILE)
end)
hasDownFile = ok and ns.IsNumber(fileID) and fileID > 0
updateProfile()
walk:Hook()
self:Hook("QuestInfo_Display", onQuestDisplay)
ItemTooltip.ReplaceLine(onNameLine, self)
ItemTooltip.OnInfo(onTooltip, self)
self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
self:On("PLAYER_EQUIPMENT_CHANGED", onGearChanged)
self:On("BAG_UPDATE_DELAYED", onBagsChanged)
self:On("PLAYER_LEVEL_UP", onLevelUp)
self:On("SKILL_LINES_CHANGED", onPlayerChanged)
self:On("PLAYER_ENTERING_WORLD", onTalentsChanged)
for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE" }) do
if ns.HasEvent(event) then
self:On(event, onTalentsChanged)
end
end
ns.Providers.Set("upgrades", provider)
refresh()
end
function module:OnDisable()
ns.Providers.Set("upgrades", nil)
walk:Stop()
forgetScores()
wipe(waiting)
rewardsWaiting = nil
clearArrows()
end
function module:OnOptionChanged(key)
if not self.enabled then
return
end
if key == "threshold" or key == "higher" or key == "ahead" or key == "tools" then
forgetScores()
end
refreshSoon()
end
function internal.WeightsChanged()
if module.enabled then
updateProfile()
forgetScores()
refreshSoon()
end
end
function internal.SetProfile(value)
local class = internal.PlayerClass()
module.db.trees[class] = value ~= "auto" and fitsClass(class, value) and value or nil
internal.WeightsChanged()
end
module.debugActions = {
{
name = L.UPGRADEARROWS_UNKNOWN,
button = L.UPGRADEARROWS_UNKNOWN_BUTTON,
description = L.UPGRADEARROWS_UNKNOWN_DESC,
whileOff = true,
section = L.DEBUG_SECTION_DIAGNOSTICS,
fn = function()
local list = ItemStats.Unknown()
if #list == 0 then
ns.Print(L.UPGRADEARROWS_UNKNOWN_NONE)
else
ns.Print(format(L.UPGRADEARROWS_UNKNOWN_LIST, table.concat(list, ", ")))
end
end,
},
}
