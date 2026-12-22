local _, ns = ...
local _G, ipairs, pairs, type, format, ceil = _G, ipairs, pairs, type, string.format, math.ceil
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
-- Filters for the Group Finder's listings, in a panel beside it: groups that still need a tank,
-- healer or damage dealer; players offering a role; players of the classes you pick. Listings
-- that don't match are dimmed (SetAlpha on the game's row is all that's done to it). Alt-click a
-- listing to whisper its leader, Ctrl-click a player's listing to invite them. Data the game
-- hides (in instances, listings can be unreadable) never hides a listing.
local module = ns.NewModule("GroupFinderFilters", L.GROUPFINDERFILTERS_DESC, {
enabled = false,
need = {},
offer = {},
classes = {},
dim = 30,
clicks = true,
})
module.title = L.GROUPFINDERFILTERS_TITLE
module.category = "interface"
module.added = "1.12.0"
module.loadWhen = "groupfinder"
module.loadSlash = { "MFSLFGFILTER", "/lfgfilter", "GROUPFINDERFILTERS_SLASH_HELP" }
module.options = {
{ key = "dim", name = L.GROUPFINDERFILTERS_DIM, description = L.GROUPFINDERFILTERS_DIM_DESC, min = 0, max = 80,
step = 5, format = "%d%%" },
{ key = "clicks", name = L.GROUPFINDERFILTERS_CLICKS, description = L.GROUPFINDERFILTERS_CLICKS_DESC },
}
module.internal = {}
local internal = module.internal
local ADDON = "Blizzard_GroupFinder_VanillaStyle"
local ROLES = { "TANK", "HEALER", "DAMAGER" }
local OFFER = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local readable = ns.IsReadable

local function api()
return _G.C_LFGList
end
-- How many of each role a group of this size wants.
function internal.Slots(size)
if not ns.IsNumber(size) or size <= 5 then
return { TANK = 1, HEALER = 1, DAMAGER = 3 }
end
local tanks, healers = ceil(size / 10), ceil(size / 5)
return { TANK = tanks, HEALER = healers, DAMAGER = size - tanks - healers }
end
local function groupSize(info)
local C = api()
local activity = type(info.activityIDs) == "table" and info.activityIDs[1] or info.activityID
if not (activity and readable(activity) and C.GetActivityInfoTable) then
return 5
end
local ok, data = pcall(C.GetActivityInfoTable, activity)
local size = ok and type(data) == "table" and data.maxNumPlayers
return readable(size) and size or 5
end
local function anyOn(set)
for _, on in pairs(set) do
if on then
return true
end
end
return false
end
-- Does a listing pass the filters? Unreadable data passes.
function internal.Matches(resultID)
local C = api()
local db = module.db
local ok, info = pcall(C.GetSearchResultInfo, resultID)
if not (ok and type(info) == "table") then
return true
end
local members = info.numMembers
if not readable(members) then
return true
end
if members <= 1 then
if not anyOn(db.offer) and not anyOn(db.classes) then
return true
end
local okP, player = pcall(C.GetSearchResultPlayerInfo, resultID, 1)
if not (okP and type(player) == "table") then
return true
end
if anyOn(db.offer) then
local roles = player.lfgRoles
if type(roles) == "table" then
local offered = false
for role, field in pairs(OFFER) do
if db.offer[role] and ns.IsTrue(roles[field]) then
offered = true
end
end
if not offered then
return false
end
end
end
if anyOn(db.classes) then
local class = player.classFilename
if readable(class) and class and not db.classes[class] then
return false
end
end
return true
end
if not anyOn(db.need) then
return true
end
local okC, counts = pcall(C.GetSearchResultMemberCounts, resultID)
if not (okC and type(counts) == "table") then
return true
end
local slots = internal.Slots(groupSize(info))
for _, role in ipairs(ROLES) do
local have = counts[role]
if db.need[role] and readable(have) and (have or 0) < slots[role] then
return true
end
end
return false
end

-- The game's rows: dimmed or not. Only rows the game has drawn are kept, weakly.
local rows = setmetatable({}, { __mode = "k" })
local function leaderOf(resultID)
local ok, info = pcall(api().GetSearchResultInfo, resultID)
local name = ok and type(info) == "table" and info.leaderName
return ns.IsText(name, true) and name or nil
end
local function onRowClick(row)
if not (module.enabled and module.db.clicks and row.resultID) then
return
end
local name = leaderOf(row.resultID)
if not name then
return
end
if _G.IsAltKeyDown() then
local tell = _G.ChatFrame_SendTell or (_G.ChatFrameUtil and _G.ChatFrameUtil.SendTell)
if tell then
tell(name)
end
elseif _G.IsControlKeyDown() then
local P = _G.C_PartyInfo
if P and P.InviteUnit then
P.InviteUnit(name)
elseif _G.InviteUnit then
_G.InviteUnit(name)
end
end
end
local function apply(row)
if type(row) ~= "table" or not row.resultID then
return
end
if rows[row] == nil then
rows[row] = true
row:HookScript("OnMouseUp", onRowClick)
end
if not module.enabled then
row:SetAlpha(1)
return
end
row:SetAlpha(internal.Matches(row.resultID) and 1 or (module.db.dim / 100))
end
internal.apply = apply
local panel
local function countMatches()
local C = api()
if not (panel and C.GetSearchResults) then
return
end
local ok, a, b = pcall(C.GetSearchResults)
local list = type(a) == "table" and a or type(b) == "table" and b or {}
local matching = 0
for _, id in ipairs(ok and list or {}) do
if internal.Matches(id) then
matching = matching + 1
end
end
panel.count:SetText(format(L.GROUPFINDERFILTERS_COUNT, matching, #list))
end
local function reapply()
for row in pairs(rows) do
if row:IsShown() then
apply(row)
end
end
countMatches()
end
internal.reapply = reapply

-- The panel.
local function check(parent, label, set, key, anchor)
local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
box:SetSize(22, 22)
box:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
text:SetPoint("LEFT", box, "RIGHT", 2, 0)
text:SetText(label)
box:SetChecked(module.db[set][key] and true or false)
box:SetScript("OnClick", function(self)
module.db[set][key] = self:GetChecked() and true or nil
reapply()
end)
return box
end
local function heading(parent, text, anchor, y)
local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
font:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y or -8)
font:SetText(text)
return font
end
local function classButton(parent, class, index)
local button = CreateFrame("Button", nil, parent)
button:SetSize(24, 24)
local row, col = math.floor((index - 1) / 5), (index - 1) % 5
button:SetPoint("TOPLEFT", parent.classAnchor, "BOTTOMLEFT", col * 26, -4 - row * 26)
button.icon = button:CreateTexture(nil, "ARTWORK")
button.icon:SetAllPoints()
button.icon:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
local coords = _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[class]
if coords then
button.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
end
local function draw()
button.icon:SetDesaturated(not module.db.classes[class])
button.icon:SetAlpha(module.db.classes[class] and 1 or 0.6)
end
button:SetScript("OnClick", function()
module.db.classes[class] = not module.db.classes[class] or nil
draw()
reapply()
end)
button:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
local names = _G.LOCALIZED_CLASS_NAMES_MALE
GameTooltip:SetText(type(names) == "table" and names[class] or class)
GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)
draw()
return button
end
-- Past whatever sticks out of the window's right edge (its side tabs), so they stay clickable.
local REACH = 150
local function edgeOffset(parent)
local right = parent:GetRight()
local scale = parent:GetEffectiveScale()
if not (right and scale and scale > 0) then
return 0
end
local best = right
local function scan(frame, depth)
for _, child in ipairs({ frame:GetChildren() }) do
if child ~= panel and child:IsShown() then
local l, r = child:GetLeft(), child:GetRight()
if l and r then
local ratio = child:GetEffectiveScale() / scale
l, r = l * ratio, r * ratio
if r > best and r - right < REACH and l >= right - 80 then
best = r
end
end
if depth > 0 then
scan(child, depth - 1)
end
end
end
end
scan(parent, 2)
return best - right
end
internal.edgeOffset = edgeOffset
local function place()
local parent = _G.LFGParentFrame or _G.LFGBrowseFrame
if not (panel and parent) then
return
end
panel:ClearAllPoints()
panel:SetPoint("TOPLEFT", parent, "TOPRIGHT", edgeOffset(parent) + 2, -30)
end
local function makePanel()
local parent = _G.LFGParentFrame or _G.LFGBrowseFrame
local browse = _G.LFGBrowseFrame
if not (parent and browse) then
return
end
panel = CreateFrame("Frame", nil, browse)
panel:SetWidth(150)
panel:SetPoint("TOPLEFT", parent, "TOPRIGHT", 0, -30)
panel:SetHeight(345)
panel:EnableMouse(true)
panel.box = ns.Frames.StyledBox(panel)
panel.box:SetAllPoints()
ns.Frames.StyleBox(panel.box, true, 92)
-- Everything sits on a frame above the box: drawn on the panel itself, the box covers it.
local content = CreateFrame("Frame", nil, panel)
content:SetAllPoints()
content:SetFrameLevel(panel.box:GetFrameLevel() + 2)
panel.content = content
panel.title = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
panel.title:SetPoint("TOPLEFT", 10, -10)
panel.title:SetText(L.GROUPFINDERFILTERS_FILTERS)
local needHead = heading(content, L.GROUPFINDERFILTERS_NEEDS, panel.title, -10)
local anchor = needHead
for _, role in ipairs(ROLES) do
anchor = check(content, _G[role] or role, "need", role, anchor)
end
local offerHead = heading(content, L.GROUPFINDERFILTERS_OFFERS, anchor, -10)
anchor = offerHead
for _, role in ipairs(ROLES) do
anchor = check(content, _G[role] or role, "offer", role, anchor)
end
content.classAnchor = heading(content, L.GROUPFINDERFILTERS_CLASSES, anchor, -10)
for i, class in ipairs(CLASSES) do
classButton(content, class, i)
end
panel.count = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
panel.count:SetPoint("BOTTOMLEFT", 10, 30)
panel.count:SetPoint("RIGHT", -8, 0)
panel.count:SetJustifyH("LEFT")
local clear = ns.Frames.Button(content, L.GROUPFINDERFILTERS_CLEAR, 80, function()
_G.wipe(module.db.need)
_G.wipe(module.db.offer)
_G.wipe(module.db.classes)
panel:Hide()
panel = nil
makePanel()
reapply()
end)
clear:SetPoint("BOTTOMLEFT", 8, 6)
panel:SetScript("OnShow", function()
place()
-- Tabs added by other addons may come a moment later.
C_Timer.After(0.2, place)
countMatches()
end)
place()
end
local hooked = false
local function setup()
if not hooked and _G.LFGBrowseSearchEntry_Update then
hooked = true
-- A global function hook: the game's rows get no fields from us.
hooksecurefunc("LFGBrowseSearchEntry_Update", function(row)
apply(row)
end)
end
if not panel then
makePanel()
end
if panel then
panel:Show()
end
end
local function slash()
local toggle = _G.ToggleLFGParentFrame or _G.PVEFrame_ToggleFrame
if toggle then
toggle()
elseif _G.LFGParentFrame and _G.ToggleFrame then
_G.ToggleFrame(_G.LFGParentFrame)
end
end
module.actions = {
ns.Slash.MacroAction(L.GROUPFINDERFILTERS_MACRO_WHAT, "LFG Filter - MFS", "INV_Misc_GroupNeedMore", "/lfgfilter"),
}
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, setup)
self:On("LFG_LIST_SEARCH_RESULTS_RECEIVED", countMatches)
self:On("LFG_LIST_SEARCH_RESULT_UPDATED", countMatches)
ns.Slash.Add("MFSLFGFILTER", "/lfgfilter", slash, L.GROUPFINDERFILTERS_SLASH_HELP)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, setup)
ns.Slash.Remove("MFSLFGFILTER", "/lfgfilter")
if panel then
panel:Hide()
end
for row in pairs(rows) do
row:SetAlpha(1)
end
end
function module:OnOptionChanged()
if self.enabled then
reapply()
end
end
