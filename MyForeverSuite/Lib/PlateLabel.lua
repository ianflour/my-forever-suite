local _, ns = ...
local ipairs, setmetatable, unpack, floor = ipairs, setmetatable, unpack, math.floor
local type, lower, format = type, string.lower, string.format
local CreateFrame, UnitLevel, UnitClass = CreateFrame, UnitLevel, UnitClass
local UnitGroupRolesAssigned, GetTexCoordsForRoleSmallCircle =
UnitGroupRolesAssigned, GetTexCoordsForRoleSmallCircle
local readable = ns.IsReadable
local Units, Nameplates = ns.Units, ns.Nameplates
local L = ns.L
local PlateLabel = {}
ns.PlateLabel = PlateLabel
PlateLabel.LEVEL_CHOICES = {
{ "before", L.PLATES_LEVEL_BEFORE },
{ "after", L.PLATES_LEVEL_AFTER },
{ "off", L.PLATES_LEVEL_OFF },
}
PlateLabel.LEVEL_FRAME_CHOICES = {
{ "none", L.PLATES_LEVEL_FRAME_NONE },
{ "badge", L.PLATES_LEVEL_FRAME_BADGE },
{ "round", L.PLATES_LEVEL_FRAME_ROUND },
}
PlateLabel.BUFF_CHOICES = {
{ "above", L.PLATES_BUFFS_ABOVE },
{ "before", L.PLATES_BUFFS_BEFORE },
{ "after", L.PLATES_BUFFS_AFTER },
{ "blizzard", L.PLATES_BUFFS_BLIZZARD },
}
PlateLabel.SUBTITLE_CHOICES = {
{ "always", L.PLATES_SUBTITLE_ALWAYS },
{ "hidden", L.PLATES_SUBTITLE_HIDDEN },
{ "off", L.PLATES_SUBTITLE_OFF },
}
function PlateLabel.NameSizeOption(section)
return {
key = "nameSize", name = L.PLATES_NAME_SIZE, description = L.PLATES_NAME_SIZE_DESC,
min = 50, max = 200, step = 10, format = "%d%%", section = section,
}
end
local GAP = 3
local GAP_SCALE = 0.3
local SUBTITLE_SCALE = 0.9
local ART = {
ally = { atlases = { "friendslist-recentallies-yellow", "friendslist-recentallies" } },
battlenet = { file = "Interface\\FriendsFrame\\Battlenet-Battleneticon" },
looking = { file = "Interface\\Icons\\INV_Misc_GroupLooking", round = true },
TANK = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "TANK" },
HEALER = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "HEALER" },
DAMAGER = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "DAMAGER" },
}
local ORDER = { "group", "friend", "ally" }
local ICON_SCALE = 1.4
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local function artFor(kind, unit, db)
if kind == "friend" then
return "battlenet"
elseif kind == "ally" then
return "ally"
end
if db.groupIcon ~= "looking" then
local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
return readable(role) and ART[role] and role or "looking"
end
return "looking"
end
local function findAtlas(art)
if art.atlas == nil then
art.atlas = ns.Frames.FirstAtlas(unpack(art.atlases)) or false
end
return art.atlas
end
local function setArt(icon, key)
if icon.art == key then
return
end
icon.art = key
local art = ART[key]
if art.atlases then
local atlas = findAtlas(art)
if atlas then
icon:SetAtlas(atlas, false)
else
icon:SetTexture(nil)
end
icon:SetTexCoord(0, 1, 0, 1)
else
icon:SetTexture(art.file)
if art.role and GetTexCoordsForRoleSmallCircle then
icon:SetTexCoord(GetTexCoordsForRoleSmallCircle(art.role))
elseif art.round then
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
else
icon:SetTexCoord(0, 1, 0, 1)
end
end
if art.round and not icon.masked then
icon:AddMaskTexture(icon.mask)
icon.masked = true
elseif not art.round and icon.masked then
icon:RemoveMaskTexture(icon.mask)
icon.masked = false
end
end
local function shouldShow(kind, unit, style)
local db = style.db
if kind == "ally" then
return style.icons and style.ShowAllyIcon and style.ShowAllyIcon(unit) or false
end
if not (style.icons and db.socialIcons) then
return false
end
if db.testIcons == kind then
return true
end
if kind == "group" then
return Units.InGroup(unit)
end
return Units.IsFriend(unit)
end
local function createIcons(parent)
local icons = {}
for _, kind in ipairs(ORDER) do
local icon = parent:CreateTexture(nil, "OVERLAY")
icon.mask = parent:CreateMaskTexture()
icon.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
icon.mask:SetAllPoints(icon)
icon:Hide()
icons[kind] = icon
end
return icons
end
local function placeIcons(icons, anchor, left, size, gap, unit, style)
local previous, width = anchor, 0
for _, kind in ipairs(ORDER) do
local icon = icons[kind]
local show = shouldShow(kind, unit, style)
icon:ClearAllPoints()
if show then
setArt(icon, artFor(kind, unit, style.db))
icon:SetSize(size, size)
if left then
icon:SetPoint("RIGHT", previous, "LEFT", -gap, 0)
else
icon:SetPoint("LEFT", previous, "RIGHT", gap, 0)
end
previous = icon
width = width + size + gap
end
icon:SetShown(show)
end
return width
end
local function placeRoleplay(icon, anchor, left, size, gap, unit, style)
icon:ClearAllPoints()
if not style.RoleplayIcon then
icon:Hide()
return 0
end
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
if not style.RoleplayIcon(unit, icon) then
icon:Hide()
return 0
end
icon:SetSize(size, size)
if left then
icon:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
else
icon:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
end
icon:Show()
return size + gap
end
local CLASS_ATLASES = {
square = { "classicon-%s" },
round = { "ui-hud-unitframe-player-portrait-classicon-%s-2x" },
ring = { "groupfinder-icon-class-%s-c60", "groupfinder-icon-class-%s" },
}
local CLASS_FALLBACK = { "classicon-%s", "groupfinder-icon-class-%s" }
local CLASS_SCALE = { ring = 1.1, round = 1, square = 0.88 }
local classAtlases = {}
local function classAtlas(unit, look)
local _, token = UnitClass(unit)
if not (readable(token) and token) then
return nil
end
look = CLASS_ATLASES[look] and look or "square"
local key = look .. ":" .. token
local atlas = classAtlases[key]
if atlas == nil then
local name = lower(token)
local names = {}
for _, list in ipairs({ CLASS_ATLASES[look], CLASS_FALLBACK }) do
for _, pattern in ipairs(list) do
names[#names + 1] = format(pattern, name)
end
end
atlas = ns.Frames.FirstAtlas(unpack(names)) or false
classAtlases[key] = atlas
end
return atlas or nil
end
local function newClassIcon(parent)
local icon = parent:CreateTexture(nil, "OVERLAY")
icon.mask = parent:CreateMaskTexture()
icon.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
icon.mask:SetAllPoints(icon)
icon:Hide()
return icon
end
local function placeClass(icon, anchor, left, size, gap, atlas, round)
icon:ClearAllPoints()
if not atlas then
icon:Hide()
return 0
end
if icon.atlas ~= atlas then
icon.atlas = atlas
icon:SetAtlas(atlas, false)
end
if round and not icon.masked then
icon:AddMaskTexture(icon.mask)
icon.masked = true
elseif not round and icon.masked then
icon:RemoveMaskTexture(icon.mask)
icon.masked = false
end
icon:SetSize(size, size)
if left then
icon:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
else
icon:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
end
icon:Show()
return size + gap
end
local labels = setmetatable({}, { __mode = "k" })
local function newText(parent)
local text = parent:CreateFontString(nil, "OVERLAY")
text:SetFontObject("SystemFont_NamePlate")
text:SetJustifyH("CENTER")
text:SetWordWrap(false)
return text
end
local function createLabel(frame)
local label = CreateFrame("Frame", nil, frame)
label:SetAllPoints(frame)
label.row = CreateFrame("Frame", nil, label)
label.castRow = CreateFrame("Frame", nil, label)
label.debugFrame = CreateFrame("Frame", nil, frame)
label.debugFrame:SetAllPoints(frame)
label.centerLine = label.debugFrame:CreateTexture(nil, "OVERLAY")
label.centerLine:SetColorTexture(1, 0.2, 0.2, 0.9)
label.centerLine:SetSize(1, 40)
label.centerLine:SetPoint("CENTER", label.row, "CENTER")
label.centerLine:Hide()
label.name = newText(label)
label.subtitle = newText(label)
label.barFrame = CreateFrame("Frame", nil, frame)
label.barFrame:SetAllPoints(frame)
label.barSubtitle = newText(label.barFrame)
label.barName = newText(label.barFrame)
label.barRow = CreateFrame("Frame", nil, label.barFrame)
label.level = CreateFrame("Frame", nil, label)
label.level.text = label.level:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label.level.text:SetPoint("CENTER")
label.level.frame = label.level:CreateTexture(nil, "BACKGROUND")
label.level.frame:SetAllPoints(label.level)
label.level.frame:Hide()
label.icons = createIcons(label)
label.barIcons = createIcons(label.barFrame)
label.classIcon = newClassIcon(label)
label.barClassIcon = newClassIcon(label.barFrame)
label.roleplayIcon = label:CreateTexture(nil, "OVERLAY")
label.roleplayIcon:Hide()
label.barRoleplayIcon = label.barFrame:CreateTexture(nil, "OVERLAY")
label.barRoleplayIcon:Hide()
return label
end
function PlateLabel.Show(frame)
local label = labels[frame]
if not label then
label = createLabel(frame)
labels[frame] = label
end
label:Show()
label.barFrame:Show()
label.debugFrame:Show()
return label
end
function PlateLabel.Hide(label)
label:Hide()
label.barFrame:Hide()
label.debugFrame:Hide()
end
local fullSize = 0
local watchingSize = false
local levelSize = 0
local function onCVarUpdate(_, name)
if type(name) == "string" and lower(name):find("^nameplate") then
fullSize, levelSize = 0, 0
end
end
local function setFont(text, base, size)
text:SetFontObject(base)
if text.SetFontHeight then
text:SetFontHeight(size)
else
text:SetTextHeight(size)
end
end
local function matchFont(label, name, scale)
local _, size = name:GetFont()
local base = name:GetFontObject() or _G.SystemFont_NamePlate
if not (size and base) then
return
end
if not watchingSize then
watchingSize = true
ns.On("CVAR_UPDATE", onCVarUpdate)
end
if size > fullSize then
fullSize = size
end
size = floor(fullSize * scale * 10 + 0.5) / 10
if label.nameSize == size and label.fontBase == base then
return
end
label.nameSize, label.fontBase = size, base
setFont(label.name, base, size)
setFont(label.subtitle, base, size * SUBTITLE_SCALE)
setFont(label.barSubtitle, base, size * SUBTITLE_SCALE)
setFont(label.barName, base, size)
end
local function matchLevelFont(label, levelFrame, scale)
local text = label.level.text
local blizzard = levelFrame.LevelText
local base = blizzard and blizzard:GetFontObject() or _G.SystemFont_NamePlateLevel
if blizzard then
local _, blizzardSize = blizzard:GetFont()
if readable(blizzardSize) and blizzardSize and blizzardSize > levelSize then
levelSize = blizzardSize
end
end
local size = floor((levelSize > 0 and levelSize or 10) * scale * 10 + 0.5) / 10
if base and (label.levelSize ~= size or label.levelBase ~= base) then
label.levelSize, label.levelBase = size, base
setFont(text, base, size)
local color = _G.NORMAL_FONT_COLOR
if color then
text:SetTextColor(color:GetRGB())
else
text:SetTextColor(1, 0.82, 0)
end
end
return label.levelSize or size
end
local plateIcons = setmetatable({}, { __mode = "k" })
local function besideText(icon, name, left, gap)
local width, justify = name:GetStringWidth(), name:GetJustifyH()
icon:ClearAllPoints()
local known = readable(width) and readable(justify) and width and width > 0
if known and justify == "CENTER" then
local reach = width / 2 + gap
if left then
icon:SetPoint("RIGHT", name, "CENTER", -reach, 0)
else
icon:SetPoint("LEFT", name, "CENTER", reach, 0)
end
elseif known and justify == "RIGHT" and left then
icon:SetPoint("RIGHT", name, "RIGHT", -(width + gap), 0)
elseif known and justify == "LEFT" and not left then
icon:SetPoint("LEFT", name, "LEFT", width + gap, 0)
elseif left then
icon:SetPoint("RIGHT", name, "LEFT", -gap, 0)
else
icon:SetPoint("LEFT", name, "RIGHT", gap, 0)
end
end
function PlateLabel.ShowClassIcon(frame, name, unit, db)
local holder = plateIcons[frame]
local where = db.classIcon
local atlas = where ~= "off" and classAtlas(unit, db.classIconStyle) or nil
if not atlas and where ~= "off" and holder and holder.unit == unit then
atlas = holder.atlas
end
if not atlas then
if holder then
holder:Hide()
end
return false
end
if not holder then
holder = CreateFrame("Frame", nil, frame)
holder:SetAllPoints(frame)
holder.icon = newClassIcon(holder)
plateIcons[frame] = holder
end
holder.unit, holder.atlas = unit, atlas
local _, fontSize = name:GetFont()
if readable(fontSize) and fontSize and fontSize > fullSize then
fullSize = fontSize
end
local base = fullSize > 0 and fullSize or 12
local gap = base * GAP_SCALE
gap = floor((gap > GAP and gap or GAP) + 0.5)
local size = base * ICON_SCALE * (db.iconSize or 100) / 100 * (CLASS_SCALE[db.classIconStyle] or 1)
local left = where == "before"
placeClass(holder.icon, name, left, size, gap, atlas, db.classIconStyle == "round")
besideText(holder.icon, name, left, gap)
holder:Show()
return true
end
function PlateLabel.HideClassIcon(frame)
local holder = plateIcons[frame]
if holder then
holder.unit, holder.atlas = nil, nil
holder:Hide()
end
end
local LEVEL_FRAMES = {
badge = { atlases = { "ui-hud-nameplates-levelindicator-rectangle-c60",
"ui-hud-nameplates-levelindicator-rectangle" }, height = 2, wide = 1.3, pad = 1.2,
nudge = { 0.06, 0.12 } },
round = { atlases = { "ui-hud-nameplates-levelindicator-c60",
"ui-hud-nameplates-levelindicator" }, height = 1.7, wide = 1, pad = 0.6, round = true,
nudge = { 0.06, 0.12 } },
}
local function setLevelArt(badge, frame)
local atlas = findAtlas(frame)
if not atlas then
return false
end
if badge.frameArt ~= frame then
badge.frameArt = frame
badge.frame:SetAtlas(atlas, false)
end
return true
end
local function placeLevel(label, record, unit, db, where, anchor, gap)
local badge = label.level
if not record.levelFrame or where == "off" then
badge:Hide()
return 0, false
end
local fontSize = matchLevelFont(label, record.levelFrame, (db.levelSize or 100) / 100)
local level = UnitLevel(unit)
if readable(level) and level <= 0 then
badge.text:SetText("??")
else
badge.text:SetText(level)
end
local textWidth = badge.text:GetStringWidth()
if not (readable(textWidth) and textWidth > 0) then
textWidth = fontSize * 1.2
end
local frame = LEVEL_FRAMES[db.levelFrame]
local width
if frame and setLevelArt(badge, frame) then
badge.frame:Show()
local height = fontSize * frame.height
width = height * frame.wide
if textWidth + fontSize * frame.pad > width then
width = textWidth + fontSize * frame.pad
end
if frame.round then
height = width
end
badge:SetSize(width, height)
badge.text:SetPoint("CENTER", badge, "CENTER", fontSize * frame.nudge[1], fontSize * frame.nudge[2])
else
badge.frame:Hide()
width = textWidth
badge:SetSize(textWidth, fontSize * 1.4)
badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
end
width = width + gap
badge:ClearAllPoints()
if where == "after" then
badge:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
else
badge:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
end
badge:Show()
return width, true
end
local function span(row, target, label)
row:ClearAllPoints()
row:SetPoint("TOP", target, "TOP")
row:SetPoint("BOTTOM", target, "BOTTOM")
row:SetPoint("LEFT", label, "LEFT")
row:SetPoint("RIGHT", label, "RIGHT")
end
local function placeRow(label, record, style)
local row = label.row
span(row, record.container, label)
label.centerLine:SetShown(style.db.centerLine)
return row
end
local function placeSubtitle(label, record, unit, style, shift)
local row = placeRow(label, record, style)
local text, mode = style.Subtitle(unit)
label.nameShift = shift
label.name:ClearAllPoints()
label.subtitle:ClearAllPoints()
label.barSubtitle:ClearAllPoints()
if mode == "off" or not (readable(text) and text and text ~= "") then
label.name:SetPoint("CENTER", row, "CENTER", shift, 0)
label.subtitle:Hide()
label.barSubtitle:Hide()
return
end
local color = style.SubtitleColor(unit)
label.subtitle:SetTextColor(color[1], color[2], color[3])
label.barSubtitle:SetTextColor(color[1], color[2], color[3])
label.name:SetPoint("BOTTOM", row, "CENTER", shift, 1)
local castBar = record.castBar
if Nameplates.IsCastBarShown(castBar) then
local castRow = label.castRow
span(castRow, castBar, label)
label.subtitle:SetPoint("TOP", castRow, "BOTTOM", 0, -1)
label.barSubtitle:SetPoint("TOP", castRow, "BOTTOM", 0, -1)
else
label.subtitle:SetPoint("TOP", row, "CENTER", 0, 0)
label.barSubtitle:SetPoint("TOP", row, "BOTTOM", 0, -2)
end
label.subtitle:SetFormattedText("<%s>", text)
label.subtitle:Show()
label.barSubtitle:SetFormattedText("<%s>", text)
label.barSubtitle:SetShown(mode == "always")
end
function PlateLabel.Layout(label, record, unit, style)
local own = style.Name and style.Name(unit)
if own then
label.name:SetText(own)
else
label.name:SetText(record.name:GetText())
end
matchFont(label, record.name, (style.db.nameSize or 100) / 100)
label.name:SetTextColor(style.NameColor(unit))
local db = style.db
local fontSize = label.nameSize or 12
local gap = fontSize * GAP_SCALE
gap = floor((gap > GAP and gap or GAP) + 0.5)
local classWhere = style.classIcons and db.classIcon or "off"
local atlas = classWhere ~= "off" and classAtlas(unit, db.classIconStyle) or nil
local round = db.classIconStyle == "round"
local classLeft = classWhere == "before"
local where = db.level
local levelLeft = where ~= "after"
local iconsLeft = db.iconSide == "before"
local size = (fullSize > 0 and fullSize or 12) * ICON_SCALE * (db.iconSize or db.nameSize or 100) / 100
local classSize = size * (CLASS_SCALE[db.classIconStyle] or 1)
local sameSide = atlas and classLeft == levelLeft
local outside = sameSide and db.classIconOrder == "outside"
local classWidth, levelWidth, levelShown
if outside then
levelWidth, levelShown = placeLevel(label, record, unit, db, where, label.name, gap)
classWidth = placeClass(label.classIcon, levelShown and label.level or label.name, classLeft,
classSize, gap, atlas, round)
else
classWidth = placeClass(label.classIcon, label.name, classLeft, classSize, gap, atlas, round)
levelWidth, levelShown = placeLevel(label, record, unit, db, where,
sameSide and label.classIcon or label.name, gap)
end
local classHere = atlas and classLeft == iconsLeft
local levelHere = levelShown and levelLeft == iconsLeft
local anchor = label.name
if classHere and levelHere then
anchor = outside and label.classIcon or label.level
elseif levelHere then
anchor = label.level
elseif classHere then
anchor = label.classIcon
end
local roleplayWidth = placeRoleplay(label.roleplayIcon, anchor, iconsLeft, size, gap, unit, style)
local iconsWidth = roleplayWidth + placeIcons(label.icons,
roleplayWidth > 0 and label.roleplayIcon or anchor, iconsLeft, size, gap, unit, style)
local leftWidth, rightWidth = 0, 0
local function add(left, width)
if left then
leftWidth = leftWidth + width
else
rightWidth = rightWidth + width
end
end
add(classLeft, classWidth)
add(levelLeft, levelWidth)
add(iconsLeft, iconsWidth)
label.gap = gap
if own then
label.barName:SetText(own)
else
label.barName:SetText(record.name:GetText())
end
label.barName:SetTextColor((style.BarNameColor or style.NameColor)(unit))
local barClassWidth = placeClass(label.barClassIcon, label.barName, classLeft, classSize, gap,
atlas, round)
local barAnchor = atlas and classLeft == iconsLeft and label.barClassIcon or label.barName
local barRoleplayWidth = placeRoleplay(label.barRoleplayIcon, barAnchor, iconsLeft, size, gap,
unit, style)
local barIconsWidth = barRoleplayWidth + placeIcons(label.barIcons,
barRoleplayWidth > 0 and label.barRoleplayIcon or barAnchor, iconsLeft, size, gap, unit, style)
local barLeft = (classLeft and barClassWidth or 0) + (iconsLeft and barIconsWidth or 0)
local barRight = (classLeft and 0 or barClassWidth) + (iconsLeft and 0 or barIconsWidth)
local barRow = label.barRow
span(barRow, record.container, label)
label.barName:ClearAllPoints()
label.barNameShift = (barLeft - barRight) / 2
label.barName:SetPoint("BOTTOM", barRow, "TOP", label.barNameShift, 2)
label.leftWidth, label.rightWidth = leftWidth, rightWidth
placeSubtitle(label, record, unit, style, (leftWidth - rightWidth) / 2)
local alpha = style.Alpha and style.Alpha(unit) or 1
if label.alpha ~= alpha then
label.alpha = alpha
for _, region in ipairs({ label.name, label.subtitle, label.level, label.classIcon,
label.barName, label.barSubtitle, label.barClassIcon, label.roleplayIcon,
label.barRoleplayIcon }) do
region:SetAlpha(alpha)
end
for _, kind in ipairs(ORDER) do
label.icons[kind]:SetAlpha(alpha)
label.barIcons[kind]:SetAlpha(alpha)
end
end
end
