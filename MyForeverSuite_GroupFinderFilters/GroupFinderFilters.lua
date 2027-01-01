local _, ns = ...
local _G, ipairs, pairs, type, format, ceil = _G, ipairs, pairs, type, string.format, math.ceil
local CreateFrame, GameTooltip = CreateFrame, GameTooltip
local L = ns.L
-- Filters for the Group Finder's listings, in a panel beside it: groups that still need a tank,
-- healer or damage dealer; players offering a role; players of the classes you pick. While a
-- filter is on, the suite's own list covers the game's and shows only the matching listings. The
-- game's list is never changed (taking rows out of it would taint it, and its Send Message button
-- would then error): it is only read, and dimmed where it shows. Alt-click a listing to whisper its
-- leader, Ctrl-click a player's listing to invite them. Data the game hides (in instances,
-- listings can be unreadable) never hides a listing.
local module = ns.NewModule("GroupFinderFilters", L.GROUPFINDERFILTERS_DESC, {
enabled = false,
need = {},
offer = {},
classes = {},
dim = 30,
clicks = true,
only = true,
sections = true,
collapsed = {},
})
module.title = L.GROUPFINDERFILTERS_TITLE
module.category = "interface"
module.added = "1.12.0"
module.loadWhen = "groupfinder"
module.loadSlash = { "MFSLFGFILTER", "/lfgfilter", "GROUPFINDERFILTERS_SLASH_HELP" }
module.options = {
{ key = "dim", name = L.GROUPFINDERFILTERS_DIM, description = L.GROUPFINDERFILTERS_DIM_DESC, min = 0, max = 80,
step = 5, format = "%d%%" },
{ key = "only", name = L.GROUPFINDERFILTERS_ONLY, description = L.GROUPFINDERFILTERS_ONLY_DESC, added = "1.28.0" },
{ key = "sections", name = L.GROUPFINDERFILTERS_SECTIONS, description = L.GROUPFINDERFILTERS_SECTIONS_DESC, added = "1.30.1" },
{ key = "clicks", name = L.GROUPFINDERFILTERS_CLICKS, description = L.GROUPFINDERFILTERS_CLICKS_DESC },
}
module.internal = {}
local internal = module.internal
local ADDON = "Blizzard_GroupFinder_VanillaStyle"
local ROLES = { "TANK", "HEALER", "DAMAGER" }
local OFFER = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local readable, isTable = ns.IsReadable, ns.IsTable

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
local activity = isTable(info.activityIDs) and info.activityIDs[1] or info.activityID
if not (activity and readable(activity) and C.GetActivityInfoTable) then
return 5
end
local ok, data = pcall(C.GetActivityInfoTable, activity)
local size = ok and isTable(data) and data.maxNumPlayers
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
if not (ok and isTable(info)) then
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
if not (okP and isTable(player)) then
return true
end
if anyOn(db.offer) then
local roles = player.lfgRoles
if isTable(roles) then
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
if not (okC and isTable(counts)) then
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
local name = ok and isTable(info) and info.leaderName
return ns.IsText(name, true) and name or nil
end
-- A whisper typed into the chat box as "/w Name ": the chat box reads it itself, so nothing of
-- ours ends up in its secure whisper state (setting that from an addon breaks later whispers).
function internal.Whisper(name)
local util = _G.ChatFrameUtil
local open = util and util.OpenChat or _G.ChatFrame_OpenChat
if open and ns.IsText(name, true) then
open("/w " .. name .. " ")
end
end
function internal.Invite(name)
if not ns.IsText(name, true) then
return
end
local P = _G.C_PartyInfo
if P and P.InviteUnit then
P.InviteUnit(name)
elseif _G.InviteUnit then
_G.InviteUnit(name)
end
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
internal.Whisper(name)
elseif _G.IsControlKeyDown() then
internal.Invite(name)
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
local list = isTable(a) and a or isTable(b) and b or {}
local matching = 0
for _, id in ipairs(ok and list or {}) do
if internal.Matches(id) then
matching = matching + 1
end
end
panel.count:SetText(format(L.GROUPFINDERFILTERS_COUNT, matching, #list))
end
local refreshList
local function reapply()
for row in pairs(rows) do
if row:IsShown() then
apply(row)
end
end
countMatches()
if refreshList then
refreshList()
end
end
internal.reapply = reapply

local function newFrame(...)
return _G.CreateFrame(...)
end
-- The suite's own list: over the game's list, only the matching listings, in the game's order.
function internal.Filtering()
local db = module.db
return anyOn(db.need) or anyOn(db.offer) or anyOn(db.classes)
end
-- The listings to show, from the game's sorted list. Delisted ones are left out.
function internal.Visible(ids)
local C, out = api(), {}
for _, id in ipairs(isTable(ids) and ids or {}) do
local ok, info = pcall(C.GetSearchResultInfo, id)
if ok and isTable(info) and not ns.IsTrue(info.isDelisted) and internal.Matches(id) then
out[#out + 1] = id
end
end
return out
end
-- The rows to draw: your own listing first, then a Groups and a Players section, each with a
-- header you click to fold it (with sections off, the listings in the game's order).
local SECTIONS = { "group", "solo" }
function internal.Items(ids)
local C, db = api(), module.db
if not db.sections then
local items = {}
for _, id in ipairs(ids) do
items[#items + 1] = { id = id }
end
return items
end
local mine, by = {}, { group = {}, solo = {} }
for _, id in ipairs(ids) do
local ok, info = pcall(C.GetSearchResultInfo, id)
info = ok and isTable(info) and info or {}
if ns.IsTrue(info.hasSelf) then
mine[#mine + 1] = { id = id }
else
local solo = readable(info.numMembers) and (info.numMembers or 1) <= 1
local key = solo and "solo" or "group"
by[key][#by[key] + 1] = { id = id }
end
end
local items = mine
for _, key in ipairs(SECTIONS) do
local list = by[key]
if #list > 0 then
local collapsed = db.collapsed[key] and true or false
items[#items + 1] = { header = key, count = #list, collapsed = collapsed }
if not collapsed then
for _, item in ipairs(list) do
items[#items + 1] = item
end
end
end
end
return items
end
function internal.Toggle(key)
module.db.collapsed[key] = not module.db.collapsed[key] or nil
end
local function gameResults(browse)
if isTable(browse.results) then
return browse.results
end
local C = api()
if C.GetFilteredSearchResults then
local ok, a, b = pcall(C.GetFilteredSearchResults)
return ok and (isTable(b) and b or isTable(a) and a) or {}
end
return {}
end
local ROW_H = 34
local ROLE_ATLAS = { TANK = "roleicon-tiny-tank", HEALER = "roleicon-tiny-healer", DAMAGER = "roleicon-tiny-dps" }
local ROLE_LETTER = { TANK = "T", HEALER = "H", DAMAGER = "D" }
local function roleIcon(role)
local atlas = ROLE_ATLAS[role]
if ns.Frames.HasAtlas(atlas) then
return "|A:" .. atlas .. ":14:14|a"
end
return ROLE_LETTER[role]
end
internal.roleIcon = roleIcon
local function activityText(info)
local C = api()
local ids = isTable(info.activityIDs) and info.activityIDs or { info.activityID }
if ns.IsTrue(info.hasSelf) then
return _G.LFG_SELF_LISTING or "Your listing"
end
if #ids == 1 and readable(ids[1]) and C.GetActivityInfoTable then
local ok, data = pcall(C.GetActivityInfoTable, ids[1])
if ok and isTable(data) then
local named = _G.LFGUtil_GetActivityInfoName
local okN, name = false, nil
if named then
okN, name = pcall(named, data)
end
name = okN and name or data.fullName or data.shortName
if ns.IsText(name, true) then
return name
end
end
end
return format(_G.LFGBROWSE_ACTIVITY_COUNT or "%d activities", #ids)
end
-- One line about who's in it: roles a group has against what it wants, or a player's offered roles.
function internal.RoleText(id, info)
local C = api()
if readable(info.numMembers) and info.numMembers <= 1 then
local ok, player = pcall(C.GetSearchResultPlayerInfo, id, 1)
local roles = ok and isTable(player) and player.lfgRoles
local parts = {}
if isTable(roles) then
for _, role in ipairs(ROLES) do
if ns.IsTrue(roles[OFFER[role]]) then
parts[#parts + 1] = roleIcon(role)
end
end
end
return table.concat(parts, " ")
end
local okC, counts = pcall(C.GetSearchResultMemberCounts, id)
if not (okC and isTable(counts)) then
return readable(info.numMembers) and tostring(info.numMembers) or ""
end
local slots = internal.Slots(groupSize(info))
local parts = {}
for _, role in ipairs(ROLES) do
local have = readable(counts[role]) and counts[role] or 0
parts[#parts + 1] = roleIcon(role) .. " " .. have .. "/" .. slots[role]
end
return table.concat(parts, "  ")
end
local function canInvite(info)
if not (readable(info.numMembers) and info.numMembers == 1) or ns.IsTrue(info.hasSelf) then
return false
end
return not _G.IsInGroup() or _G.UnitIsGroupLeader("player") or _G.UnitIsGroupAssistant("player")
end
local list, offset, shown, items = nil, 0, {}, {}
local HEADER_H = 20
local function showTooltip(row)
local id = row.resultID
local tip = _G.LFGBrowseSearchEntryTooltip
if tip and _G.LFGBrowseSearchEntryTooltip_UpdateAndShow
and pcall(_G.LFGBrowseSearchEntryTooltip_UpdateAndShow, tip, id) then
tip:ClearAllPoints()
tip:SetPoint("TOPLEFT", row, "TOPRIGHT", 8, 38)
return
end
local ok, info = pcall(api().GetSearchResultInfo, id)
if not (ok and isTable(info)) then
return
end
GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
GameTooltip:SetText(ns.IsText(info.leaderName, true) and info.leaderName or "?")
GameTooltip:AddLine(activityText(info), 1, 1, 1)
if ns.IsText(info.comment, true) and info.comment ~= "" then
GameTooltip:AddLine(info.comment, 0.8, 0.8, 0.8, true)
end
GameTooltip:Show()
end
local function hideTooltip()
if _G.LFGBrowseSearchEntryTooltip then
_G.LFGBrowseSearchEntryTooltip:Hide()
end
GameTooltip:Hide()
end
local function smallButton(row, icon, tip, onClick)
local b = newFrame("Button", nil, row)
b:SetSize(20, 20)
b:SetNormalTexture(icon)
b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
b:SetScript("OnClick", function() onClick(row) end)
b:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(tip)
GameTooltip:Show()
end)
b:SetScript("OnLeave", function() GameTooltip:Hide() end)
return b
end
local function newRow(i)
local row = newFrame("Button", nil, list.rows)
row:SetHeight(ROW_H)
row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
row:SetPoint("RIGHT")
row:RegisterForClicks("LeftButtonUp")
row.hl = row:CreateTexture(nil, "HIGHLIGHT")
row.hl:SetAllPoints()
row.hl:SetColorTexture(1, 1, 1, 0.08)
row.icon = row:CreateTexture(nil, "ARTWORK")
row.icon:SetSize(18, 18)
row.icon:SetPoint("TOPLEFT", 4, -3)
row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
row.name:SetWidth(110)
row.name:SetJustifyH("LEFT")
row.name:SetWordWrap(false)
row.activity = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.activity:SetPoint("LEFT", row.name, "RIGHT", 4, 0)
row.activity:SetPoint("RIGHT", -150, 0)
row.activity:SetJustifyH("LEFT")
row.activity:SetWordWrap(false)
row.roles = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.roles:SetPoint("TOPRIGHT", -50, -6)
row.roles:SetJustifyH("RIGHT")
row.comment = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
row.comment:SetPoint("TOPLEFT", row.icon, "BOTTOMLEFT", 2, -2)
row.comment:SetPoint("RIGHT", -50, 0)
row.comment:SetJustifyH("LEFT")
row.comment:SetWordWrap(false)
row.whisper = smallButton(row, "Interface\\ChatFrame\\UI-ChatWhisperIcon", _G.WHISPER or "Whisper", function(r)
internal.Whisper(leaderOf(r.resultID))
end)
row.whisper:SetPoint("RIGHT", -26, 0)
row.invite = smallButton(row, "Interface\\FriendsFrame\\UI-Toast-FriendRequestIcon", _G.GROUP_INVITE or "Invite",
function(r)
internal.Invite(leaderOf(r.resultID))
end)
row.invite:SetPoint("RIGHT", -4, 0)
row.header = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
row.header:SetPoint("LEFT", 6, 0)
row.header:SetJustifyH("LEFT")
row.line = row:CreateTexture(nil, "ARTWORK")
row.line:SetHeight(1)
row.line:SetPoint("LEFT", row.header, "RIGHT", 6, 0)
row.line:SetPoint("RIGHT", -6, 0)
row.line:SetColorTexture(1, 0.82, 0, 0.3)
row:SetScript("OnClick", function(self, button)
if self.section then
internal.Toggle(self.section)
offset = 0
internal.rebuild()
return
end
onRowClick(self, button)
end)
row:SetScript("OnEnter", function(self)
if not self.section then
showTooltip(self)
end
end)
row:SetScript("OnLeave", hideTooltip)
return row
end
-- A section header in a row: the listing's parts hidden.
local SECTION_TEXT = {
group = function() return _G.LFG_LIST_CATEGORY_GROUPS or "Groups" end,
solo = function() return _G.LFG_LIST_CATEGORY_SOLO_PLAYERS or "Players" end,
}
local function drawHeader(row, item)
row.section, row.resultID = item.header, nil
row:SetHeight(HEADER_H)
for _, part in ipairs({ row.icon, row.name, row.activity, row.roles, row.comment, row.whisper, row.invite }) do
part:Hide()
end
row.header:SetText(format("%s %s |cffffffff(%d)|r", item.collapsed and "|cffffd200+|r" or "|cffffd200-|r",
SECTION_TEXT[item.header](), item.count))
row.header:Show()
row.line:Show()
row:Show()
end
local function drawRow(row, id)
local C = api()
local ok, info = pcall(C.GetSearchResultInfo, id)
if not (ok and isTable(info)) then
row:Hide()
return
end
row.section, row.resultID = nil, id
row:SetHeight(ROW_H)
row.header:Hide()
row.line:Hide()
for _, part in ipairs({ row.icon, row.name, row.activity, row.roles, row.comment }) do
part:Show()
end
local solo = readable(info.numMembers) and info.numMembers <= 1
local class, level
if solo then
local okP, player = pcall(C.GetSearchResultPlayerInfo, id, 1)
if okP and isTable(player) then
class, level = player.classFilename, player.level
end
else
local okL, leader = pcall(C.GetSearchResultLeaderInfo or function() end, id)
class = okL and isTable(leader) and leader.classFilename or nil
end
local atlas = solo and readable(class) and class and _G.GetClassAtlas and _G.GetClassAtlas(class)
if atlas then
row.icon:SetAtlas(atlas)
else
row.icon:SetTexture(solo and "Interface\\Icons\\INV_Misc_QuestionMark" or "Interface\\FriendsFrame\\UI-Toast-ChatInviteIcon")
end
local name = ns.IsText(info.leaderName, true) and info.leaderName or "?"
if solo and readable(level) and level then
name = name .. " |cff9d9d9d" .. level .. "|r"
end
row.name:SetText(name)
local color = readable(class) and class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[class]
if color then
row.name:SetTextColor(color.r, color.g, color.b)
else
row.name:SetTextColor(1, 0.82, 0)
end
row.activity:SetText(activityText(info))
row.roles:SetText(internal.RoleText(id, info))
local comment = ns.IsText(info.comment, true) and info.comment or ""
row.comment:SetText(comment)
row.invite:SetShown(canInvite(info))
row.whisper:SetShown(not ns.IsTrue(info.hasSelf))
row:Show()
end
local function draw()
if not list then
return
end
local room = list.rows:GetHeight()
room = ns.IsNumber(room) and room or 0
offset = math.max(0, math.min(offset, #items - 1))
list.rowsShown = list.rowsShown or {}
local y, used, last = 0, 0, offset
for index = offset + 1, #items do
local item = items[index]
local h = item.header and HEADER_H or ROW_H
if used > 0 and y + h > room then
break
end
used = used + 1
local row = list.rowsShown[used] or newRow(used)
list.rowsShown[used] = row
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 0, -y)
row:SetPoint("RIGHT")
if item.header then
drawHeader(row, item)
else
drawRow(row, item.id)
end
y, last = y + h, index
end
for i = used + 1, #list.rowsShown do
list.rowsShown[i]:Hide()
end
list.empty:SetShown(#shown == 0)
if offset > 0 or last < #items then
list.more:SetText(format(L.GROUPFINDERFILTERS_RANGE, offset + 1, last, #items))
list.more:Show()
else
list.more:Hide()
end
end
internal.draw = draw
local function makeList(browse)
local box = browse.ScrollBox
if not box then
return
end
list = newFrame("Frame", nil, browse)
list:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
list:SetPoint("BOTTOMRIGHT", browse.ScrollBar or box, "BOTTOMRIGHT", 0, 0)
local function levelOf(frame)
local ok, level = pcall(frame.GetFrameLevel, frame)
return ok and ns.IsNumber(level) and level or 0
end
local level = levelOf(box)
if type(browse.ScrollBar) == "table" and browse.ScrollBar.GetFrameLevel then
level = math.max(level, levelOf(browse.ScrollBar))
end
list:SetFrameLevel(level + 10)
list:EnableMouse(true)
list:EnableMouseWheel(true)
list.bg = list:CreateTexture(nil, "BACKGROUND")
list.bg:SetAllPoints()
list.bg:SetColorTexture(0.04, 0.04, 0.04, 0.97)
list.rows = newFrame("Frame", nil, list)
list.rows:SetPoint("TOPLEFT", 2, -2)
list.rows:SetPoint("BOTTOMRIGHT", -2, 16)
list.empty = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
list.empty:SetPoint("CENTER")
list.empty:SetText(L.GROUPFINDERFILTERS_NONE)
list.more = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
list.more:SetPoint("BOTTOMRIGHT", -6, 3)
list:SetScript("OnMouseWheel", function(_, delta)
offset = offset - delta * 3
draw()
end)
list:SetScript("OnSizeChanged", draw)
list:Hide()
end
-- Shown while the module is on, Show Only Matching is on, a filter is on and the game has results
-- (searching or a failed search: the game's own spinner and text stay visible).
refreshList = function()
local browse = _G.LFGBrowseFrame
if not browse then
return
end
if not list then
makeList(browse)
if not list then
return
end
end
local db = module.db
local hasResults = not browse.searching and not browse.searchFailed and (browse.totalResults or 1) ~= 0
if not (module.enabled and db.only and (internal.Filtering() or db.sections) and hasResults) then
list:Hide()
hideTooltip()
return
end
local before = items[offset + 1] and items[offset + 1].id
shown = internal.Visible(gameResults(browse))
items = internal.Items(shown)
local first = items[offset + 1]
if before and not (first and first.id == before) then
offset = 0
end
list:Show()
draw()
end
internal.refreshList = function() refreshList() end
internal.list = function() return list end
internal.shown = function() return shown end
internal.items = function() return items end
internal.rebuild = function()
items = internal.Items(shown)
draw()
end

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
if not (ns.IsNumber(right) and ns.IsNumber(scale) and scale > 0) then
return 0
end
local best = right
local function scan(frame, depth)
for _, child in ipairs({ frame:GetChildren() }) do
if child ~= panel and child:IsShown() then
-- a frame the game keeps secret (its position comes back hidden) can't be measured: skip it
local l, r, own = child:GetLeft(), child:GetRight(), child:GetEffectiveScale()
if ns.IsNumber(l) and ns.IsNumber(r) and ns.IsNumber(own) then
local ratio = own / scale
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
local hooked, listHooked, panelHooked = false, false, false
local refreshSoon = ns.Frames.Coalesce(function() refreshList() end, 0.1, module)
-- The panel is built the first time the Group Finder opens, not when its addon loads at login.
local function showPanel()
if not module.enabled then
return
end
local built = not panel
if built then
makePanel()
end
if panel then
panel:Show()
if built then
countMatches()
end
end
end
internal.showPanel = showPanel
internal.panel = function() return panel end
local function setup()
if not hooked and _G.LFGBrowseSearchEntry_Update then
hooked = true
-- A global function hook: the game's rows get no fields from us.
hooksecurefunc("LFGBrowseSearchEntry_Update", function(row)
apply(row)
end)
end
local browse = _G.LFGBrowseFrame
if not listHooked and browse and type(browse.UpdateResults) == "function" then
listHooked = true
-- After the game has rebuilt its list (new search, sort, refresh), ours follows.
hooksecurefunc(browse, "UpdateResults", refreshSoon)
browse:HookScript("OnShow", refreshSoon)
end
if not panelHooked and browse then
panelHooked = true
browse:HookScript("OnShow", showPanel)
end
if panel or (browse and browse:IsVisible()) then
showPanel()
end
end
internal.setup = setup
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
self:On("LFG_LIST_SEARCH_RESULT_UPDATED", function()
countMatches()
refreshSoon()
end)
ns.Slash.Add("MFSLFGFILTER", "/lfgfilter", slash, L.GROUPFINDERFILTERS_SLASH_HELP)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, setup)
ns.Slash.Remove("MFSLFGFILTER", "/lfgfilter")
if panel then
panel:Hide()
end
if list then
list:Hide()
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
