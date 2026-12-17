local _, ns = ...
local _G, format, floor, max = _G, string.format, math.floor, math.max
local UnitLevel, GetQuestDifficultyColor, QuestDifficultyColors =
UnitLevel, GetQuestDifficultyColor, QuestDifficultyColors
local RECENT_ALLY_FONT_COLOR, UnitClass, C_ClassColor = RECENT_ALLY_FONT_COLOR, UnitClass, C_ClassColor
local UnitIsPlayer, GetCreatureDifficultyColor = UnitIsPlayer, GetCreatureDifficultyColor
local PLAYER_FACTION_COLORS = PLAYER_FACTION_COLORS
local UnitReaction, UnitIsDead = UnitReaction, UnitIsDead
local readable = ns.IsReadable
local Colors = {
GRAY = { 0.65, 0.65, 0.65 },
RED = { 1, 0.25, 0.25 },
GUILD_GREEN = { 0.25, 1, 0.25 },
RECENT_ALLY = RECENT_ALLY_FONT_COLOR and { RECENT_ALLY_FONT_COLOR:GetRGB() } or { 0.325, 0.788, 1 },
}
ns.Colors = Colors
function Colors.Hex(r, g, b)
return format("ff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end
function Colors.Code(r, g, b)
return "|c" .. Colors.Hex(r, g, b)
end
function Colors.Text(color, text)
return Colors.Code(color.r, color.g, color.b) .. text .. "|r"
end
function Colors.LevelRange(low, high)
if not (GetQuestDifficultyColor and QuestDifficultyColors) then
return nil
end
local level = UnitLevel("player")
if level < low then
return GetQuestDifficultyColor(low)
elseif level > high then
return GetQuestDifficultyColor(max(low, high - 2))
end
return QuestDifficultyColors.difficult
end
function Colors.Difficulty(level)
if level <= 0 then
return QuestDifficultyColors and QuestDifficultyColors.impossible or nil
end
local get = GetCreatureDifficultyColor or GetQuestDifficultyColor
return get and get(level) or nil
end
local FACTION_COLORS = {
H = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[0] or { r = 0.9, g = 0.05, b = 0.07 },
A = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[1] or { r = 0.29, g = 0.33, b = 0.91 },
N = { r = 0.9, g = 0.7, b = 0 },
}
function Colors.Faction(side)
return FACTION_COLORS[side or "N"] or FACTION_COLORS.N
end
local DEAD = { r = 0.5, g = 0.5, b = 0.5 }
function Colors.Reaction(unit)
local dead = UnitIsDead(unit)
if readable(dead) and dead then
return DEAD
end
local reaction = UnitReaction(unit, "player")
local colors = _G.FACTION_BAR_COLORS
if readable(reaction) and reaction and colors then
return colors[reaction]
end
end
function Colors.Class(unit)
local _, class = UnitClass(unit)
if readable(class) then
return Colors.ClassToken(class)
end
end
local WHITE = { r = 1, g = 1, b = 1 }
function Colors.Quality(quality)
local colors = _G.ITEM_QUALITY_COLORS
return quality and colors and colors[quality] or WHITE
end
function Colors.ClassToken(token)
if token and C_ClassColor then
return C_ClassColor.GetClassColor(token)
end
end
Colors.STATS = {
STR = { 1, 0.42, 0.32 },
AGI = { 1, 0.8, 0.28 },
STA = { 0.42, 0.86, 0.38 },
INT = { 0.38, 0.66, 1 },
SPI = { 0.82, 0.72, 1 },
HEALTH = { 0.42, 0.86, 0.38 },
MANA = { 0.38, 0.66, 1 },
AP = { 1, 0.58, 0.46 },
RAP = { 1, 0.66, 0.42 },
HIT = { 0.36, 0.94, 0.84 },
CRIT = { 1, 0.48, 0.72 },
HASTE = { 1, 0.94, 0.56 },
EXPERTISE = { 0.9, 0.76, 0.56 },
ARMORPEN = { 0.86, 0.62, 0.52 },
SP = { 0.68, 0.48, 1 },
HEAL = { 0.56, 1, 0.8 },
SPELLHIT = { 0.36, 0.94, 0.84 },
SPELLCRIT = { 1, 0.48, 0.72 },
MP5 = { 0.56, 0.84, 1 },
HP5 = { 0.64, 0.94, 0.56 },
ARMOR = { 0.8, 0.7, 0.56 },
DEF = { 0.56, 0.7, 0.92 },
DODGE = { 0.62, 0.76, 0.96 },
PARRY = { 0.68, 0.72, 0.88 },
BLOCK = { 0.76, 0.72, 0.66 },
BLOCKVALUE = { 0.76, 0.72, 0.66 },
RES_FIRE = { 1, 0.52, 0.22 },
RES_NATURE = { 0.48, 0.9, 0.3 },
RES_FROST = { 0.52, 0.86, 1 },
RES_SHADOW = { 0.68, 0.48, 0.88 },
RES_ARCANE = { 1, 0.66, 1 },
}
local function linear(c)
if c <= 0.04045 then
return c / 12.92
end
return ((c + 0.055) / 1.055) ^ 2.4
end
function Colors.Luminance(r, g, b)
return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end
function Colors.Lift(r, g, b, target)
local top = max(r, g, b)
if top <= 0 or Colors.Luminance(r, g, b) >= target then
return r, g, b
end
local low, high = 1, 1 / top
if Colors.Luminance(r * high, g * high, b * high) > target then
for _ = 1, 20 do
local middle = (low + high) / 2
if Colors.Luminance(r * middle, g * middle, b * middle) < target then
low = middle
else
high = middle
end
end
end
return r * high, g * high, b * high
end
function Colors.PlayerClass(unit)
local player = UnitIsPlayer(unit)
if readable(player) and player then
return Colors.Class(unit)
end
end
