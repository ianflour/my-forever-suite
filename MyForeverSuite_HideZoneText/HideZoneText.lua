local _, ns = ...
local ipairs, pairs = ipairs, pairs
local L = ns.L
local module = ns.NewModule("HideZoneText", L.HIDEZONETEXT_DESC, {
enabled = false,
zone = true,
subzone = true,
pvp = true,
})
module.title = L.HIDEZONETEXT_TITLE
module.category = "interface"
module.added = "1.8.0"
module.options = {
{ key = "zone", name = L.HIDEZONETEXT_ZONE, description = L.HIDEZONETEXT_ZONE_DESC },
{ key = "subzone", name = L.HIDEZONETEXT_SUBZONE, description = L.HIDEZONETEXT_SUBZONE_DESC },
{ key = "pvp", name = L.HIDEZONETEXT_PVP, description = L.HIDEZONETEXT_PVP_DESC },
}
local PARTS = {
zone = { "ZoneTextString" },
subzone = { "SubZoneTextString" },
pvp = { "PVPInfoTextString", "PVPArenaTextString" },
}
local function apply()
for key, names in pairs(PARTS) do
local hide = module.enabled and module.db[key]
for _, name in ipairs(names) do
local text = _G[name]
if text and text.SetAlpha then
text:SetAlpha(hide and 0 or 1)
end
end
end
end
module.OnEnable = apply
module.OnDisable = apply
module.OnOptionChanged = apply
