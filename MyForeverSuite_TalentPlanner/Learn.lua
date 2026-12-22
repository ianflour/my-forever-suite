local _, ns = ...
-- Learn the plan: spend your unspent talent points on the plan's next picks, in the plan's order,
-- then commit them, so after a respec or a few level-ups nothing has to be clicked point by point.
local _G, pairs, ipairs, format, pcall = _G, pairs, ipairs, string.format, pcall
local L = ns.L
local Plan = ns.TalentPlan
local module = ns.modules.TalentPlanner
local internal = module.internal

-- How many of the plan's picks the unspent points would learn now (and the plan's limit).
function internal.learnable(plan, tree)
tree = tree or internal.tree
if not (plan and tree) then
return 0
end
local _, unspent = internal.currency(tree)
local ranks = {}
for id, r in pairs(tree.ranks) do
ranks[id] = r
end
local limit, n = internal.pointsOf(plan), 0
while n < unspent do
local index, id = Plan.Next(plan.picks, ranks)
if not index or index > limit then
break
end
ranks[id] = (ranks[id] or 0) + 1
n = n + 1
end
return n
end

function internal.learnPlan()
local tree, plan = internal.tree, internal.getPlan()
if not (tree and plan) then
return 0
end
if _G.InCombatLockdown() then
ns.Print(L.TALENTPLANNER_LEARN_COMBAT)
return 0
end
local C = _G.C_Traits
local configID = tree.configID
-- the ranks as they are now (staged changes included), not as the window last drew them
local ranks = {}
for id in pairs(tree.nodes) do
local info = C.GetNodeInfo(configID, id)
ranks[id] = info and ns.IsNumber(info.ranksPurchased) and info.ranksPurchased or 0
end
local _, unspent = internal.currency(tree)
local limit, n, stopped = internal.pointsOf(plan), 0, nil
while n < unspent do
local index, id = Plan.Next(plan.picks, ranks)
if not index or index > limit then
break
end
local ok, bought = pcall(C.PurchaseRank, configID, id)
if not (ok and bought) then
stopped = id
break
end
ranks[id] = (ranks[id] or 0) + 1
n = n + 1
end
if n > 0 then
local ok, committed = pcall(C.CommitConfig, configID)
if not (ok and committed ~= false) then
ns.Print(L.TALENTPLANNER_LEARN_FAILED)
return 0
end
ns.Print(format(L.TALENTPLANNER_LEARNED, n))
elseif not stopped then
ns.Print(L.TALENTPLANNER_LEARN_NOTHING)
end
if stopped and tree.nodes[stopped] then
ns.Print(format(L.TALENTPLANNER_LEARN_STOPPED, internal.withIcon(internal.describe(tree.nodes[stopped]))))
end
return n
end
