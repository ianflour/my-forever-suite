local _, ns = ...
local ipairs = ipairs
local L = ns.L
local Professions = ns.Professions
local module = ns.modules.GatheringMap
local internal = module.internal
local KINDS = internal.KINDS
local function kinds()
local db = module.db
local list = {}
for i, kind in ipairs(KINDS) do
local usable = not (db.onlyMine and kind.line) or Professions.Rank(kind.line) ~= nil
list[i] = {
name = kind.name,
disabled = not usable and L.GATHERINGMAP_FILTER_NO_SKILL or nil,
get = function()
return not db.hiddenKinds[kind.kind]
end,
set = function(on)
db.hiddenKinds[kind.kind] = not on or nil
internal.Changed(nil)
end,
}
end
return list
end
ns.WorldMap.AddFilter(3, function()
return module.enabled and true or false
end, function(root)
ns.WorldMap.FilterLayer(root, L.GATHERINGMAP_TITLE, function()
return module.db.worldMap
end, function(on)
ns.SetOption(module.name, "worldMap", on)
end, kinds())
end)
