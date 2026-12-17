local _, ns = ...
local ipairs, max, min, remove, concat = ipairs, math.max, math.min, table.remove, table.concat
local pairs, floor, sort = pairs, math.floor, table.sort
local tostring, tonumber, type, select = tostring, tonumber, type, select
local gsub, strmatch, gmatch = string.gsub, string.match, string.gmatch
local strfind, sub, upper = string.find, string.sub, string.upper
local TalentPlan = {}
ns.TalentPlan = TalentPlan
TalentPlan.FIRST_LEVEL = 10
TalentPlan.MAX_POINTS = 51
TalentPlan.POINTS_PER_ROW = 5
function TalentPlan.GateAmount(conds, currencyID)
local req
for _, cond in ipairs(conds) do
local amount = cond.isGate and cond.spentAmountRequired
local currency = cond.traitCurrencyID
if type(amount) == "number" and amount >= 0 and amount <= TalentPlan.MAX_POINTS
and not (currencyID and currency and currency ~= currencyID) then
req = max(req or 0, amount)
end
end
return req
end
function TalentPlan.RowGates(nodes, perRow)
perRow = perRow or TalentPlan.POINTS_PER_ROW
local rows = TalentPlan.Rows(nodes)
for id, node in pairs(nodes) do
if not node.req then
node.req = rows[id] * perRow
end
end
end
function TalentPlan.Rows(nodes)
local ys = {}
for _, node in pairs(nodes) do
ys[#ys + 1] = node.y or 0
end
sort(ys)
local largest = 0
for i = 2, #ys do
largest = max(largest, ys[i] - ys[i - 1])
end
local nudge = max(1, largest / 4)
local spacing
for i = 2, #ys do
local gap = ys[i] - ys[i - 1]
if gap > nudge and (not spacing or gap < spacing) then
spacing = gap
end
end
local rows = {}
for id, node in pairs(nodes) do
rows[id] = spacing and floor(((node.y or 0) - ys[1]) / spacing + 0.5) or 0
end
return rows
end
function TalentPlan.CanTake(tree, counts, tabs, id)
local node = tree.nodes[id]
if not node then
return false, "unknown"
end
if (counts[id] or 0) >= node.max then
return false, "max"
end
if (tabs[node.tab] or 0) < (node.req or 0) then
return false, "tier"
end
local any, anyMet = false, false
for _, pre in ipairs(node.prereqs or {}) do
local source = tree.nodes[pre.id]
local met = source and (counts[pre.id] or 0) >= source.max
if pre.required then
if not met then
return false, "prereq"
end
else
any = true
anyMet = anyMet or met
end
end
if any and not anyMet then
return false, "prereq"
end
return true
end
local function count(tree, counts, tabs, id)
counts[id] = (counts[id] or 0) + 1
local tab = tree.nodes[id].tab
tabs[tab] = (tabs[tab] or 0) + 1
end
function TalentPlan.Simulate(tree, picks, limit)
local counts, tabs = {}, {}
local last = limit and limit < #picks and limit or #picks
for i = 1, last do
local id = picks[i]
local ok, reason = TalentPlan.CanTake(tree, counts, tabs, id)
if not ok then
return counts, tabs, i, reason
end
count(tree, counts, tabs, id)
end
return counts, tabs
end
function TalentPlan.Add(tree, picks, id, points)
if #picks >= points then
return false, "points"
end
local counts, tabs = TalentPlan.Simulate(tree, picks)
local ok, reason = TalentPlan.CanTake(tree, counts, tabs, id)
if not ok then
return false, reason
end
picks[#picks + 1] = id
return true
end
function TalentPlan.Remove(tree, picks, id, limit)
local last = limit and limit < #picks and limit or #picks
local index
for i = last, 1, -1 do
if picks[i] == id then
index = i
break
end
end
if not index then
return false, "none"
end
local rest = {}
for i, pick in ipairs(picks) do
if i ~= index then
rest[#rest + 1] = pick
end
end
local _, _, bad = TalentPlan.Simulate(tree, rest)
if bad then
return false, "needed"
end
remove(picks, index)
return true
end
function TalentPlan.FromRanks(tree, ranks)
local picks, counts, tabs = {}, {}, {}
local progress = true
while progress do
progress = false
for _, id in ipairs(tree.order) do
if (counts[id] or 0) < (ranks[id] or 0) and TalentPlan.CanTake(tree, counts, tabs, id) then
picks[#picks + 1] = id
count(tree, counts, tabs, id)
progress = true
break
end
end
end
return picks
end
function TalentPlan.Next(picks, ranks)
local counts = {}
for i, id in ipairs(picks) do
counts[id] = (counts[id] or 0) + 1
if counts[id] > (ranks[id] or 0) then
return i, id
end
end
end
function TalentPlan.FirstLevel(level, earned, earlier)
if earned and earned > 0 and earned < TalentPlan.MAX_POINTS then
return level - earned + 1
end
return TalentPlan.FIRST_LEVEL - (earlier or 0)
end
local PREFIX = "MFS:1:"
function TalentPlan.Encode(treeID, plan)
local runs, i, picks = {}, 1, plan.picks
while i <= #picks do
local id, n = picks[i], 1
while picks[i + n] == id do
n = n + 1
end
runs[#runs + 1] = n > 1 and (id .. "*" .. n) or tostring(id)
i = i + n
end
local name = gsub(plan.name or "", "[:|]", "")
return PREFIX .. treeID .. ":" .. plan.level .. ":" .. name .. ":" .. concat(runs, ",")
end
function TalentPlan.Decode(text)
local treeID, level, name, list = strmatch(text or "", "^%s*MFS:1:(%d+):(%d+):([^:]*):([%d,%*]*)%s*$")
if not treeID then
return nil
end
local picks = {}
for run in gmatch(list, "[^,]+") do
local id, n = strmatch(run, "^(%d+)%*?(%d*)$")
if not id then
return nil
end
n = tonumber(n) or 1
if #picks + n > TalentPlan.MAX_POINTS then
return nil
end
for _ = 1, n do
picks[#picks + 1] = tonumber(id)
end
end
name = gsub(name, "|", "")
return { treeID = tonumber(treeID), level = tonumber(level), name = name, picks = picks }
end
local ORDER_SYMBOLS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz056789"
local SITES = {
talentsforever = {
name = "talentsforever.com",
newest = 12,
rank = function(version) return tonumber(version) end,
shapes = {
["12"] = {
WARRIOR = { "0305031213122123313332424145525361", "050515152321232535313242414242525361",
"020505151313212223233331324241435561" },
PALADIN = { "0505131215122125223232314241425561", "0505131212212322253133354241455361",
"0505121313232221223231334241435561" },
HUNTER = { "05051213122221253235314241425561", "03050513151522252131354243415561",
"050515121513222321323531424242415561" },
ROGUE = { "0302051312132221223531354541425361", "03020513131312222122323132334241455561",
"030305121313122321233231324241415561" },
PRIEST = { "050205131315122321232333323141455361", "0303051515212323323332314241455361",
"0505051512122221223531334142525561" },
SHAMAN = { "05051315131321233233314241435561", "020505121313232123353531324142425561",
"05051313151223232135353143415561" },
MAGE = { "020503121215122223213232333141455361", "0505151213232321223332313343415361",
"020503151312132323213231334341425561" },
WARLOCK = { "0205051212132223212335323141435561", "02030505121313122321223231334341435561",
"02050515131525213333314241435561" },
DRUID = { "05051312121223213135354241435561", "0505121312132322212233313132414255556161",
"05051513132325213533314143425561" },
},
},
},
wowforevertalents = {
name = "wowforevertalents.com",
newest = 12,
rank = function(version)
local i = strfind("-xyzabcdefgh", version ~= "" and version or "-", 1, true)
return i or 99
end,
shapes = {
h = {
WARRIOR = { "0305031213122123313332424145525361", "050515152321232535313242414242525361",
"020505151313212223233331324241435561" },
PALADIN = { "0505131215122125223232314241425561", "0505131212212322253133354241455361",
"0505121313232221223231334241435561" },
HUNTER = { "05051213122221253235314241425561", "0305051315152225213135354243415561",
"050515121513222321323531424242415561" },
ROGUE = { "0302051312132221223531354541425361", "03020513131312222122323132334241455561",
"030305121313122321233231324241415561" },
PRIEST = { "050205131315122321232333323141455361", "0303051515212323323332314241455361",
"0505051512122221223531334142525561" },
SHAMAN = { "05051315131321233233314241435561", "020505121313232123353531324142425561",
"05051313151223232135353143415561" },
MAGE = { "020503121215122223213232333141455361", "0505151213232321223332313343415361",
"020503151312132323213231334341425561" },
WARLOCK = { "0205051212132223212335323141435561", "02030505121313122321223231334341435561",
"02050515131525213333314241435561" },
DRUID = { "05051312121223213135354241435561", "0505121312132322212233313132414255556161",
"05051513132325213533314143425561" },
},
},
},
}
local function split(text)
local parts = {}
for part in gmatch(text .. "-", "([^%-]*)%-") do
parts[#parts + 1] = part
end
return parts
end
local function digitTabs(parts)
local tabs = { parts[1] or "", parts[2] or "", parts[3] or "" }
for _, tab in ipairs(tabs) do
if not strmatch(tab, "^%d*$") then
return nil
end
end
return tabs
end
function TalentPlan.ParseLink(text)
text = text or ""
local class, level, code = strmatch(text, "talentsforever%.com/(%a+)/(%d+)/([%w%-]+)")
if not class then
class, level, code = strmatch(text, "talentsforever%.com/%a%a/(%a+)/(%d+)/([%w%-]+)")
end
if class then
local parts = split(code)
if #parts == 3 then
return nil, "old"
end
local version = remove(parts)
local tabs = #parts >= 3 and strmatch(version, "^%d+$") and digitTabs(parts)
if not tabs then
return nil, "bad"
end
local extra = #parts - 3
local order = extra >= 4 and parts[7] or extra == 1 and parts[4] or nil
return { site = "talentsforever", version = version, class = upper(class),
level = tonumber(level), tabs = tabs, order = order }
end
local slug, query = strmatch(text, "wowforevertalents%.com/(%a+)/?%?([%w%-=&]*)")
local t = query and strmatch("&" .. query, "&t=([%w%-]*)")
if t then
local letter, list = strmatch(t, "^(%a?)([%d%-]*)$")
local parts = list and split(list)
local tabs = parts and #parts <= 3 and digitTabs(parts)
if not tabs then
return nil, "bad"
end
return { site = "wowforevertalents", version = letter, class = upper(slug),
level = tonumber(strmatch("&" .. query, "&level=(%d+)")), tabs = tabs }
end
return nil, "bad"
end
function TalentPlan.SiteName(link)
return SITES[link.site].name
end
function TalentPlan.Grid(tree)
local rows, grid = TalentPlan.Rows(tree.nodes), {}
for i, tab in ipairs(tree.tabList) do
local ids, top = {}, nil
for id, node in pairs(tree.nodes) do
if node.tab == tab.groupID then
ids[#ids + 1] = id
top = min(top or rows[id], rows[id])
end
end
sort(ids, function(a, b)
if rows[a] ~= rows[b] then
return rows[a] < rows[b]
end
local xa, xb = tree.nodes[a].x or 0, tree.nodes[b].x or 0
if xa ~= xb then
return xa < xb
end
return tostring(a) < tostring(b)
end)
local shape = {}
for k, id in ipairs(ids) do
shape[k] = (rows[id] - top) .. tree.nodes[id].max
end
grid[i] = { ids = ids, shape = concat(shape) }
end
return grid
end
function TalentPlan.FromTabs(tree, ranks, grid, start)
local tabOrder = {}
for i, tab in ipairs(grid) do
local n = 0
for _, id in ipairs(tab.ids) do
n = n + (ranks[id] or 0)
end
tabOrder[i] = { ids = tab.ids, n = n, i = i }
end
sort(tabOrder, function(a, b)
if a.n ~= b.n then
return a.n > b.n
end
return a.i < b.i
end)
local picks, counts, tabs = {}, {}, {}
for _, id in ipairs(start or {}) do
picks[#picks + 1] = id
count(tree, counts, tabs, id)
end
local progress = true
while progress do
progress = false
for _, tab in ipairs(tabOrder) do
for _, id in ipairs(tab.ids) do
if (counts[id] or 0) < (ranks[id] or 0) and TalentPlan.CanTake(tree, counts, tabs, id) then
picks[#picks + 1] = id
count(tree, counts, tabs, id)
progress = true
break
end
end
if progress then
break
end
end
end
return picks
end
local function orderFrom(code, flat, ranks)
local picks, taken, k = {}, {}, 1
while k <= #code do
local f = strfind(ORDER_SYMBOLS, sub(code, k, k), 1, true)
local id = f and flat[f]
if id then
local n = (ranks[id] or 0) - (taken[id] or 0)
local run = tonumber(strmatch(sub(code, k + 1, k + 1), "^[1-4]$") or "")
if run then
n = min(n, run)
k = k + 1
end
for _ = 1, n do
picks[#picks + 1] = id
end
taken[id] = (taken[id] or 0) + max(n, 0)
end
k = k + 1
end
return picks
end
function TalentPlan.FromLink(tree, link, class)
if link.class ~= class then
return nil, "class"
end
local site = SITES[link.site]
local shapes = site.shapes[link.version]
if not shapes then
local rank = site.rank(link.version)
return nil, rank and rank < site.newest and "old" or "new"
end
shapes = shapes[class]
local grid = TalentPlan.Grid(tree)
if not shapes or #grid ~= #shapes then
return nil, "tree"
end
for i, tab in ipairs(grid) do
if tab.shape ~= shapes[i] then
return nil, "tree"
end
end
local ranks, flat, total = {}, {}, 0
for i, tab in ipairs(grid) do
local digits = link.tabs[i] or ""
if #digits > #tab.ids then
return nil, "tree"
end
for k, id in ipairs(tab.ids) do
flat[#flat + 1] = id
local n = tonumber(sub(digits, k, k)) or 0
if n > tree.nodes[id].max then
return nil, "rank"
end
ranks[id] = n
total = total + n
end
end
if total > TalentPlan.MAX_POINTS then
return nil, "points", total
end
local start = link.order and orderFrom(link.order, flat, ranks) or {}
if select(3, TalentPlan.Simulate(tree, start)) then
start = {}
end
local picks = TalentPlan.FromTabs(tree, ranks, grid, start)
if #picks < total and #start > 0 then
picks = TalentPlan.FromTabs(tree, ranks, grid)
end
if #picks < total then
return nil, "rules"
end
return picks
end
function TalentPlan.PointsAt(level, first)
return min(TalentPlan.MAX_POINTS, max(0, level - first + 1))
end
function TalentPlan.LevelOf(index, first)
return first + index - 1
end
