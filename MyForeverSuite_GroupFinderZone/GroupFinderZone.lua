local _, ns = ...
local L = ns.L
-- Writes the zone each group's leader is in on the right of their Group Finder listing, so you
-- can see who is near. The text is a font string of our own, kept in a table here: nothing is
-- written into the game's listing frames.
local module = ns.NewModule("GroupFinderZone", L.GROUPFINDERZONE_DESC, {
enabled = false,
own = true,
})
module.title = L.GROUPFINDERZONE_TITLE
-- Loaded only once you get there: see Packs.lua.
module.loadWhen = "groupfinder"
module.category = "interface"
module.added = "1.12.0"
module.options = {
{ key = "own", name = L.GROUPFINDERZONE_DIM_OWN, description = L.GROUPFINDERZONE_DIM_OWN_DESC },
}
local ADDON = "Blizzard_GroupFinder_VanillaStyle"
local labels = setmetatable({}, { __mode = "k" })
-- The leader's zone for a listing, or nil.
function module.Zone(resultID)
local C = _G.C_LFGList
if not (C and C.GetSearchResultLeaderInfo and resultID) then
return nil
end
local ok, leader = pcall(C.GetSearchResultLeaderInfo, resultID)
local area = ok and type(leader) == "table" and leader.areaName
if ns.IsText(area) and area ~= "" then
return area
end
end
local function update(entry)
if not module.enabled or type(entry) ~= "table" then
local label = labels[entry]
if label then
label:Hide()
end
return
end
local zone = module.Zone(entry.resultID)
local label = labels[entry]
if not zone then
if label then
label:Hide()
end
return
end
if not label then
label = entry:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
label:SetJustifyH("RIGHT")
label:SetWordWrap(false)
label:SetHeight(13)
label:SetPoint("TOPRIGHT", entry, "TOPRIGHT", -12, -10)
labels[entry] = label
end
local width = entry:GetWidth()
label:SetWidth(ns.IsNumber(width) and math.max(0, width - 12) or 200)
label:SetText(zone)
label:SetShown(not (module.db.own and ns.IsTrue(entry.hasSelf)))
end
module.update = update
local hooked = false
local function hook()
if not hooked and _G.LFGBrowseSearchEntry_Update then
hooked = true
-- A global function hook: the game's frames get no fields from us.
hooksecurefunc("LFGBrowseSearchEntry_Update", function(entry)
update(entry)
end)
end
end
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, hook)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, hook)
for _, label in pairs(labels) do
label:Hide()
end
end
