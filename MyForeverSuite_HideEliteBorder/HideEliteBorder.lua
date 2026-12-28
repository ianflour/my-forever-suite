local _, ns = ...
local ipairs, type, select = ipairs, type, select
local L = ns.L
local module = ns.NewModule("HideEliteBorder", L.HIDEELITEBORDER_DESC, {
enabled = false,
player = true,
target = true,
tot = true,
focus = true,
focustot = true,
boss = true,
})
module.title = L.HIDEELITEBORDER_TITLE
module.category = "units"
local FRAMES = {
{ key = "player", names = { "PlayerFrame" }, label = L.HIDEELITEBORDER_PLAYER },
{ key = "target", names = { "TargetFrame" }, label = L.HIDEELITEBORDER_TARGET },
{ key = "tot", names = { "TargetFrameToT" }, label = L.HIDEELITEBORDER_TOT },
{ key = "focus", names = { "FocusFrame" }, label = L.HIDEELITEBORDER_FOCUS },
{ key = "focustot", names = { "FocusFrameToT" }, label = L.HIDEELITEBORDER_FOCUSTOT },
{ key = "boss", names = { "Boss1TargetFrame", "Boss2TargetFrame", "Boss3TargetFrame",
"Boss4TargetFrame", "Boss5TargetFrame" }, label = L.HIDEELITEBORDER_BOSS },
}
module.options = {}
for _, entry in ipairs(FRAMES) do
module.options[#module.options + 1] = {
key = entry.key, name = entry.label, description = L.HIDEELITEBORDER_FRAME_DESC,
}
end
local PLAIN_BORDER = "Interface\\TargetingFrame\\UI-TargetingFrame"
-- The classic-style frame draws its dragon as the whole frame art: swap it for the plain one (same size).
local PLAIN_ATLAS = "hud-TargetingFrame"
local hidden = setmetatable({}, { __mode = "k" })
-- Borders swapped for the plain one: their own file or atlas, put back when the frame is turned off.
local swapped = setmetatable({}, { __mode = "k" })
local swappedAtlas = setmetatable({}, { __mode = "k" })
local function isDragon(texture)
local key = texture.GetParentKey and texture:GetParentKey()
if ns.IsText(key, true) and key:find("BossPortrait") then
return "alpha"
end
-- Only the portrait dragons: "...PortraitOn-Boss-Gold", "-Boss-Rare-Silver", "...-Elite", "...-Rare"
-- at the end of the name. A looser match also hid unrelated art.
-- Forever's own art adds "-c60" (and "-2x") to the names; the quest boss icon and the icon ring
-- share the "portraiton-boss" name but aren't dragons.
local atlas = texture.GetAtlas and texture:GetAtlas()
if ns.IsText(atlas, true) then
local lower = atlas:lower():gsub("%-2x$", ""):gsub("%-c60$", "")
if lower:find("portraiton%-boss%-quest") or lower:find("portraiton%-boss%-iconring") then
return nil
end
if lower:find("^hud%-targetingframe%-") then
return "atlas"
end
if lower:find("portraiton%-boss") or lower:find("portrait.*%-elite$") or lower:find("portrait.*%-rare$")
or lower:find("unitframe.*%-elite$") or lower:find("unitframe.*%-rare$") then
return "alpha"
end
end
local file = texture.GetTexture and texture:GetTexture()
if ns.IsText(file, true) then
local lower = file:lower()
if lower:find("targetingframe%-elite") or lower:find("targetingframe%-rare") then
return "border"
end
end
end
local function eachTexture(frame, fn, depth)
for i = 1, select("#", frame:GetRegions()) do
local region = select(i, frame:GetRegions())
if region and region.IsObjectType and region:IsObjectType("Texture") then
fn(region)
end
end
if depth < 3 then
for i = 1, select("#", frame:GetChildren()) do
eachTexture(select(i, frame:GetChildren()), fn, depth + 1)
end
end
end
local function apply(frame, on)
if not frame then
return
end
eachTexture(frame, function(texture)
if not on then
if hidden[texture] then
texture:SetAlpha(1)
hidden[texture] = nil
end
if swapped[texture] then
texture:SetTexture(swapped[texture])
swapped[texture] = nil
end
if swappedAtlas[texture] then
texture:SetAtlas(swappedAtlas[texture], false)
swappedAtlas[texture] = nil
end
return
end
local kind = hidden[texture] and "alpha" or isDragon(texture)
if kind == "alpha" then
-- The game shows the dragon again with Show and SetAtlas but leaves its alpha alone, so
-- alpha 0 keeps it hidden without touching the frame's own code.
if texture:GetAlpha() ~= 0 then
texture:SetAlpha(0)
end
hidden[texture] = true
elseif kind == "atlas" then
swappedAtlas[texture] = texture:GetAtlas()
texture:SetAtlas(PLAIN_ATLAS, false)
elseif kind == "border" then
swapped[texture] = texture:GetTexture()
texture:SetTexture(PLAIN_BORDER)
end
end, 0)
end
local function update()
for _, entry in ipairs(FRAMES) do
local on = module.enabled and module.db[entry.key]
for _, name in ipairs(entry.names) do
apply(_G[name], on)
end
end
end
local updateSoon = ns.Frames.Coalesce(update, nil, module)
-- Only script hooks (HookScript) and events: hooking a method on these frames (as
-- hooksecurefunc(TargetFrame, "CheckClassification") did) writes into Blizzard's frame and
-- taints the target, focus and boss frames.
local hooked = {}
local function hookFrames()
for _, entry in ipairs(FRAMES) do
for _, name in ipairs(entry.names) do
local frame = _G[name]
if frame and not hooked[frame] then
hooked[frame] = true
frame:HookScript("OnShow", updateSoon)
end
end
end
end
function module:OnEnable()
hookFrames()
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_TARGET",
"UNIT_CLASSIFICATION_CHANGED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_ENTERING_WORLD",
"UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_LEVEL_UP" }) do
if ns.HasEvent(event) then
self:On(event, updateSoon)
end
end
update()
end
function module:OnDisable()
update()
end
module.internal = { apply = apply }
function module:OnOptionChanged()
update()
end
