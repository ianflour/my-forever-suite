local _, ns = ...
-- Hide Elite Border: the target, focus and boss frames keep their normal border for elite and rare
-- units. Only two things are touched: the dragon drawn over the portrait (hidden with alpha 0) and
-- a border whose own art is the elite or rare one (swapped for the normal border).
local ipairs = ipairs
local L = ns.L
local module = ns.NewModule("HideEliteBorder", L.HIDEELITEBORDER_DESC, {
enabled = false,
})
module.title = L.HIDEELITEBORDER_TITLE
module.category = "units"
local FRAMES = { "TargetFrame", "FocusFrame", "Boss1TargetFrame", "Boss2TargetFrame", "Boss3TargetFrame",
"Boss4TargetFrame", "Boss5TargetFrame" }
local NORMAL_ATLAS = "hud-TargetingFrame"
local NORMAL_FILE = "Interface\\TargetingFrame\\UI-TargetingFrame"

-- The frame's dragon and border: the modern frames keep both in TargetFrameContainer, the old ones
-- have borderTexture.
local function partsOf(frame)
local container = frame.TargetFrameContainer
local dragon = container and container.BossPortraitFrameTexture
local border = container and container.FrameTexture or frame.borderTexture
return dragon, border
end
-- What the border shows: "atlas", "file" or nil for the normal one.
local function eliteBorder(border)
local atlas = border.GetAtlas and border:GetAtlas()
if ns.IsText(atlas, true) and atlas:lower():find("^hud%-targetingframe%-") then
return "atlas"
end
local file = border.GetTexture and border:GetTexture()
if ns.IsText(file, true) then
local lower = file:lower()
if lower:find("targetingframe%-elite") or lower:find("targetingframe%-rare") then
return "file"
end
end
end
local hidden = setmetatable({}, { __mode = "k" })
local function apply(frame, on)
if not frame then
return
end
local dragon, border = partsOf(frame)
if dragon then
if on then
if dragon:GetAlpha() ~= 0 then
dragon:SetAlpha(0)
end
hidden[dragon] = true
elseif hidden[dragon] then
dragon:SetAlpha(1)
hidden[dragon] = nil
end
end
if border and on then
local kind = eliteBorder(border)
if kind == "atlas" then
border:SetAtlas(NORMAL_ATLAS, false)
elseif kind == "file" then
border:SetTexture(NORMAL_FILE)
end
end
end
local function update()
for _, name in ipairs(FRAMES) do
apply(_G[name], module.enabled)
end
end
local updateSoon = ns.Frames.Coalesce(update, nil, module)
-- Only script hooks and events: hooking a method of these frames writes into them and taints them.
local hooked = {}
function module:OnEnable()
for _, name in ipairs(FRAMES) do
local frame = _G[name]
if frame and not hooked[frame] then
hooked[frame] = true
frame:HookScript("OnShow", updateSoon)
end
end
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_CLASSIFICATION_CHANGED",
"INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_ENTERING_WORLD" }) do
if ns.HasEvent(event) then
self:On(event, updateSoon)
end
end
update()
end
-- Off: the dragon comes back now; the border goes back to the game's art at the next target change.
function module:OnDisable()
update()
end
module.internal = { apply = apply, update = update }
