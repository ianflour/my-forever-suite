local _, ns = ...
local L = ns.L
local module = ns.NewModule("TallLootWindow", L.TALLLOOTWINDOW_DESC, {
enabled = false,
height = 70,
})
module.title = L.TALLLOOTWINDOW_TITLE
module.category = "interface"
module.added = "1.11.0"
module.quickToggle = "loot"
module.options = {
{
key = "height", name = L.TALLLOOTWINDOW_HEIGHT, description = L.TALLLOOTWINDOW_HEIGHT_DESC,
min = 30, max = 95, step = 5, format = "%d%%",
},
}
-- Retired: the only way to make the loot window taller is to change LootFrame.panelMaxHeight, and
-- any value an addon writes into a Blizzard frame is tainted. Blizzard's loot code then runs
-- tainted and spreads it to the Cooldown Viewer, Damage Meter and unit frames, which break on
-- secret values (thousands of errors a session). So it's unavailable and never touches LootFrame;
-- your saved on/off and height are kept.
function module:IsAvailable()
return false
end
function module:OnEnable()
end
function module:OnDisable()
end
