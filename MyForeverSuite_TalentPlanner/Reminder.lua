local _, ns = ...
local format = string.format
local L = ns.L
local Plan = ns.TalentPlan
local readable = ns.IsReadable
local module = ns.modules.TalentPlanner
local internal = module.internal
local function activeGroup()
local get = C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup or GetActiveSpecGroup
local group = get and get()
return group and readable(group) and group or 1
end
function internal.checkPoints()
if not (module.enabled and module.db.reminder) then
internal.earned = nil
return
end
local t = internal.activeTree()
if not t then
return
end
local spent, unspent = internal.currency(t)
if not (readable(spent) and readable(unspent)) then
return
end
local earned = internal.earned
local gained = earned and spent + unspent > earned
internal.earned = spent + unspent
if not gained or unspent <= 0 then
return
end
local builds = module.db.builds[activeGroup()]
local plan = builds and builds.list[builds.active]
local index, id = Plan.Next(plan and plan.picks or {}, t.ranks)
if not (index and t.nodes[id] and index <= Plan.PointsAt(plan.level, internal.firstLevel(t))) then
return
end
local rank = 0
for i = 1, index do
if plan.picks[i] == id then
rank = rank + 1
end
end
local node = internal.describe(t.nodes[id], t)
ns.Print(format(L.TALENTPLANNER_REMINDER_LINE, internal.withIcon(node), rank, node.max))
end
local levelTimer = ns.Frames.Timer(module)
function internal.onLevelUp()
internal.refresh()
if module.db.reminder then
levelTimer:Start(1, internal.checkPoints)
end
end
