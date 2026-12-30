local _, ns = ...
local _G, format, tonumber, concat = _G, string.format, tonumber, table.concat
local UnitExists, UnitIsPlayer, UnitPlayerControlled, UnitLevel, UnitClass =
UnitExists, UnitIsPlayer, UnitPlayerControlled, UnitLevel, UnitClass
local L = ns.L
-- Hunter Pet Tooltip: point at a beast to see what it'd be as your pet. Its family and attack speed,
-- whether it's rare or elite, the pet ability ranks you learn by taming it, the family's own ability
-- and hidden bonuses, what it eats, and the level you need to tame it. Beasts are matched by npc id.
-- Data: Petopia's Forever pages (Data.lua).
local module = ns.NewModule("PetTooltip", L.PETTOOLTIP_DESC, {
enabled = false,
allClasses = false,
familyInfo = true,
})
module.title = L.PETTOOLTIP_TITLE
module.category = "character"
module.added = "1.35.0"
module.options = {
{ key = "familyInfo", name = L.PETTOOLTIP_FAMILY_INFO, description = L.PETTOOLTIP_FAMILY_INFO_DESC },
{ key = "allClasses", name = L.PETTOOLTIP_ALL_CLASSES, description = L.PETTOOLTIP_ALL_CLASSES_DESC },
}
module.internal = { D = {} }
local internal = module.internal
local D = internal.D

local GREEN, GREY, RED, PET = "|cff20ff20", "|cff999999", "|cffff4040", "|cffabd473"
local parsed = {}
-- npc id -> "name \t family \t min \t max \t speed \t flags \t zone \t knows \t look \t note", parsed once.
function internal.Beast(id)
if parsed[id] ~= nil then
return parsed[id] or nil
end
local text = D.Beasts and D.Beasts[id]
if not text then
parsed[id] = false
return nil
end
local f, i = {}, 1
for part in (text .. "\t"):gmatch("([^\t]*)\t") do
f[i] = part
i = i + 1
end
local b = {
name = f[1], family = f[2], min = tonumber(f[3]), max = tonumber(f[4]), speed = f[5] ~= "" and f[5] or nil,
rare = f[6]:find("R", 1, true) ~= nil, elite = f[6]:find("E", 1, true) ~= nil, boss = f[6]:find("B", 1, true) ~= nil, zone = f[7],
teaches = f[8] ~= "" and f[8] or nil, look = f[9] ~= "" and f[9] or nil, note = f[10] ~= "" and f[10] or nil,
}
parsed[id] = b
return b
end
-- The npc id in a creature's GUID ("Creature-0-server-instance-zone-id-spawn").
function internal.NpcID(guid)
if not ns.IsText(guid) then
return nil
end
local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
if kind == "Creature" then
return tonumber(id)
end
end

-- The lines for a beast; level is the one you're pointing at, mine your own.
function internal.Lines(b, level, mine, familyInfo)
local lines = {}
local head = { format(L.PETTOOLTIP_TAMEABLE, b.family) }
head[#head + 1] = b.speed and format(L.PETTOOLTIP_SPEED, b.speed) or L.PETTOOLTIP_SPEED_UNKNOWN
if b.rare then
head[#head + 1] = L.PETTOOLTIP_RARE
end
if b.elite then
head[#head + 1] = L.PETTOOLTIP_ELITE
end
if b.boss then
head[#head + 1] = L.PETTOOLTIP_BOSS
end
lines[#lines + 1] = PET .. concat(head, "  ·  ") .. "|r"
if b.look then
lines[#lines + 1] = GREY .. format(L.PETTOOLTIP_LOOK, b.look) .. "|r"
end
if b.teaches then
lines[#lines + 1] = GREEN .. format(L.PETTOOLTIP_TEACHES, b.teaches) .. "|r"
end
if b.note then
lines[#lines + 1] = GREY .. b.note .. "|r"
end
local fam = familyInfo and D.Families and D.Families[b.family]
if fam then
local bonus = {}
for _, k in ipairs({ "damage", "armor", "health" }) do
if fam[k] and fam[k] ~= 0 then
bonus[#bonus + 1] = format(L["PETTOOLTIP_BONUS_" .. k:upper()], fam[k])
end
end
local text = fam.ability ~= "" and fam.ability or nil
if #bonus > 0 then
text = (text and (text .. "  ·  ") or "") .. concat(bonus, ", ")
end
if text then
lines[#lines + 1] = GREY .. format(L.PETTOOLTIP_FAMILY, b.family, text) .. "|r"
end
if fam.diet and fam.diet ~= "" then
lines[#lines + 1] = GREY .. format(L.PETTOOLTIP_DIET, fam.diet) .. "|r"
end
end
if level and mine and level > mine then
lines[#lines + 1] = RED .. format(L.PETTOOLTIP_TOO_HIGH, level) .. "|r"
end
return lines
end

local function isHunter()
local _, class = UnitClass("player")
return class == "HUNTER"
end
local UNIT = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
local function onUnit(tooltip)
if tooltip ~= _G.GameTooltip or not module.enabled or not (module.db.allClasses or isHunter()) then
return
end
local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
if not (ok and ns.IsText(unit) and ns.IsTrue(UnitExists(unit))) then
return
end
if ns.IsTrue(UnitIsPlayer(unit)) or ns.IsTrue(UnitPlayerControlled(unit)) then
return
end
local b = internal.Beast(internal.NpcID(_G.UnitGUID(unit)))
if not b then
return
end
local level, mine = UnitLevel(unit), UnitLevel("player")
if not (ns.IsNumber(level) and level > 0) then
level = nil
end
for _, line in ipairs(internal.Lines(b, level, ns.IsNumber(mine) and mine or nil, module.db.familyInfo)) do
tooltip:AddLine(line, nil, nil, nil, true)
end
end
local hooked = false
function module:OnEnable()
if hooked or not (UNIT and _G.TooltipDataProcessor and _G.TooltipDataProcessor.AddTooltipPostCall) then
return
end
hooked = true
_G.TooltipDataProcessor.AddTooltipPostCall(UNIT, onUnit)
end
