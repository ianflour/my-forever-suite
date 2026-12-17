local _, ns = ...
ns.Data = ns.Data or {}
ns.Data.spells = {
MINING = { 2575, "Mining" },
HERB_GATHERING = { 2366, "Herb Gathering" },
OPENING = { 3365, "Opening" },
PICK_LOCK = { 1804, "Pick Lock" },
FISHING = { 7620, "Fishing" },
DISENCHANT = { 13262, "Disenchant" },
FIND_HERBS = { 2383, "Find Herbs" },
FIND_MINERALS = { 2580, "Find Minerals" },
FIND_TREASURE = { 2481, "Find Treasure" },
}
function ns.Data.Spell(key)
local spell = ns.Data.spells[key]
return ns.GameData.Spell(spell[1], spell[2])
end
