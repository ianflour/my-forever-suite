local _, ns = ...
local floor, max, min, sqrt, abs, format = math.floor, math.max, math.min, math.sqrt, math.abs, string.format
local ipairs, pairs, next, sort, concat, type, tonumber, tostring = ipairs, pairs, next, table.sort, table.concat,
type, tonumber, tostring
local GetTime, GetServerTime, CreateFrame, UIParent, InCombatLockdown = GetTime, GetServerTime, CreateFrame, UIParent,
InCombatLockdown
local L = ns.L
local module = ns.NewModule("TransportTimers", L.TRANSPORTTIMERS_DESC, {
enabled = false,
docks = true,
untimed = false,
rides = true,
sound = "off",
share = true,
public = true,
width = 260,
scale = 100,
x = 0,
y = 220,
sightings = {},
learned = {},
place = {},
shareLearned = true,
})
module.title = L.TRANSPORTTIMERS_TITLE
module.category = "map"
module.options = {
{ key = "docks", name = L.TRANSPORTTIMERS_DOCKS, description = L.TRANSPORTTIMERS_DOCKS_DESC },
{
key = "untimed", name = L.TRANSPORTTIMERS_UNTIMED, description = L.TRANSPORTTIMERS_UNTIMED_DESC,
requires = "docks",
},
{ key = "rides", name = L.TRANSPORTTIMERS_RIDES, description = L.TRANSPORTTIMERS_RIDES_DESC },
ns.Sounds.Option("sound", L.TRANSPORTTIMERS_SOUND_DESC),
{ key = "share", name = L.TRANSPORTTIMERS_SHARE, description = L.TRANSPORTTIMERS_SHARE_DESC },
{
key = "public", name = L.TRANSPORTTIMERS_PUBLIC, description = L.TRANSPORTTIMERS_PUBLIC_DESC,
requires = "share",
},
{
key = "shareLearned", name = L.TRANSPORTTIMERS_SHARE_LEARNED, description = L.TRANSPORTTIMERS_SHARE_LEARNED_DESC,
requires = "share",
},
{
key = "width", name = L.TRANSPORTTIMERS_WIDTH, description = L.TRANSPORTTIMERS_WIDTH_DESC,
min = 180, max = 400, step = 10, format = "%d", editMode = true,
},
}
local MAX_AGE = 7200
local FRESH = 2700
local TRAM = "tram-stormwind-ironforge"
local TRAM_INSTANCE = 369
local DOCK_RADIUS = 38
local SOUND_BEFORE = 20
local function data()
return ns.Data
end
local offset, lastSecond
local function nowMs()
local s, g = GetServerTime(), GetTime()
if not offset or (lastSecond and s > lastSecond) then
offset, lastSecond = s - g, s
end
return floor((g + offset) * 1000 + 0.5)
end
local function clock(seconds)
seconds = max(0, floor((seconds or 0) + 0.5))
if seconds >= 60 then
return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
return format(L.TRANSPORTTIMERS_SECONDS, seconds)
end
-- 2 h 5 m / 3 d: how long ago, roughly.
local function ago(seconds)
if seconds >= 172800 then
return format(L.TRANSPORTTIMERS_DAYS, floor(seconds / 86400))
elseif seconds >= 3600 then
return format(L.TRANSPORTTIMERS_HOURS, floor(seconds / 3600))
end
return format(L.TRANSPORTTIMERS_MINUTES, floor(seconds / 60))
end
local function realmType()
local realm = (GetRealmName and GetRealmName() or ""):lower()
if realm:find("pvp", 1, true) then
return "PVP"
elseif realm:find("rp", 1, true) then
return "RP"
elseif realm:find("hc", 1, true) or realm:find("hardcore", 1, true) then
return "HC"
end
return "NORMAL"
end
local function sightings()
local all = module.db.sightings
local kind = realmType()
all[kind] = all[kind] or {}
return all[kind]
end
local function sighting(route)
local s = sightings()[route]
if not (s and s.seen and s.ep) then
return nil
end
local age = GetServerTime() - s.seen
if age < -120 or age > MAX_AGE then
return nil
end
return s
end
-- Every timing you measured or accepted, kept for good and shared by every character of the
-- account (per server type): a transport keeps its timetable until the server restarts, so an
-- old timing is still a good guess when no fresh one is known. With "shareLearned", your guild
-- and group are sent the ones you measured yourself, and theirs fill in routes you've no timing for.
local LEARN_AGREE = 5000
local function learnedList()
local all = module.db.learned
local kind = realmType()
all[kind] = all[kind] or {}
return all[kind]
end
local function learn(route, ep, seen, tier)
local info = data().TransportRoutes[route]
if not (info and info.period and ep and seen) then
return
end
local list = learnedList()
local old = list[route]
local entry = { ep = ep, seen = seen, tier = tier, times = 1, since = seen }
if type(old) == "table" and old.ep then
local d = abs(ep - old.ep) % info.period
if min(d, info.period - d) <= LEARN_AGREE then
-- The same timetable again: it has held since the first time.
entry.times, entry.since = (old.times or 1) + 1, old.since or old.seen
end
end
list[route] = entry
end
module.learn, module.learnedList = learn, learnedList
-- A fresh timing, or else the learned one (tier 3).
local function timing(route)
local s = sighting(route)
if s then
return s
end
local l = learnedList()[route]
if type(l) == "table" and l.ep and l.seen then
return { ep = l.ep, seen = l.seen, tier = 3, times = l.times }
end
end
module.timing = timing
local function prune()
local now = GetServerTime()
for _, list in pairs(module.db.sightings) do
for route, s in pairs(list) do
if type(s) ~= "table" or not s.seen or now - s.seen > MAX_AGE then
list[route] = nil
end
end
end
end
local function visit(period, stop, phase)
local arrive = stop[1]
local stay = (stop[2] - arrive) % period
local since = (phase - arrive) % period
if since < stay then
return 0, stay - since
end
local arriveIn = (arrive - phase) % period
return arriveIn, arriveIn + stay
end
local function soonest(service, side, t)
local routes = data().TransportRoutes
local bestLeave, bestArrive, bestRoute, bestTier, bestAge
for _, part in ipairs(service.routes or {}) do
local route = routes[part.route]
local anchor = route and timing(part.route)
if anchor then
local phase = (t - anchor.ep) % route.period
for _, i in ipairs(part[side] or {}) do
local stop = route.stops and route.stops[i]
if stop then
local arriveIn, leaveIn = visit(route.period, stop, phase)
if not bestLeave or leaveIn < bestLeave then
bestLeave, bestArrive, bestRoute = leaveIn, arriveIn, part.route
bestTier, bestAge = anchor.tier, max(0, GetServerTime() - anchor.seen)
end
end
end
end
end
return bestLeave, bestArrive, bestRoute, bestTier, bestAge
end
local function position()
local ok, x, y, z, instance = pcall(UnitPosition, "player")
if ok and ns.IsNumber(x) and ns.IsNumber(y) and ns.IsNumber(instance) then
return x, y, ns.IsNumber(z) and z or 0, instance
end
end
local function nextArrival(id, side)
local service = data().TransportServices[id]
if not service then
return nil
end
local pre = service.pre or 0
if id == TRAM then
local _, _, _, instance = position()
if instance == TRAM_INSTANCE then
pre = 0
end
end
local leave, arrive, route, tier, age = soonest(service, side, nowMs() + pre * 1000)
if not leave then
return nil
end
return max(0, floor(arrive / 1000 + 0.5)), max(0, floor(leave / 1000 + 0.5)), route, tier, age
end
local PREFIX, POLESTAR = "VYF1", "PolestarT1"
local codes, byCode, order = {}, {}, {}
local function buildCodes()
if next(codes) then
return
end
for id in pairs(data().TransportRoutes) do
order[#order + 1] = id
end
sort(order)
for i, id in ipairs(order) do
local code = id:match("(%d+)$") or tostring(i)
if byCode[code] then
code = "r" .. i
end
codes[id], byCode[code] = code, id
end
end
local UNESCAPE = { [1] = "\000", [2] = "\n", [3] = "\r", [4] = "|", [5] = "\255" }
local function decode(wire)
local tag, body = wire:sub(1, 2), wire:sub(3)
if tag == "~R" then
return body
end
local method = Enum and Enum.CompressionMethod
and (Enum.CompressionMethod.Zlib or Enum.CompressionMethod.Deflate)
if tag == "~Z" and method and C_EncodingUtil and C_EncodingUtil.DecompressString then
local raw = body:gsub("\255(.)", function(c)
return UNESCAPE[c:byte()] or c
end)
local ok, plain = pcall(C_EncodingUtil.DecompressString, raw, method)
if ok and type(plain) == "string" then
return plain
end
end
end
local function origin()
local name = UnitName("player") or ""
local h = 0
for i = 1, #name do
h = (h * 31 + name:byte(i)) % 65536
end
return format("%04x", h)
end
local function groupChannel()
if not IsInGroup() then
return nil
end
if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
return "INSTANCE_CHAT"
end
return IsInRaid() and "RAID" or "PARTY"
end
local function send(plain, channel)
if channel and #plain <= 228 then
pcall(C_ChatInfo.SendAddonMessage, PREFIX, "~R" .. plain, channel)
end
end
-- Voyager: Forever's other invisible routes: YELL (addon messages, heard by players with it within
-- about 300 yards) and Battle.net friends. Voyager's etiquette is kept: a measured ride goes out on
-- YELL after a random 3-25 s wait, only if fewer than two others sent the same timing meanwhile,
-- never in combat, at least 3 minutes apart and at most 6 an hour. Timings heard on YELL come from
-- strangers, so one counts once two different players report it (within 5 s, like Voyager's
-- quorum). Battle.net friends count at once, like the guild, when they play the same ruleset.
local YELL_GAP, YELL_HOURLY, PHASE_TOLERANCE, VOTE_TTL, BNET_MAX = 180, 6, 5, 600, 8
local yellTimes, yellHeard, yellVotes, lastRx, rxSenders = {}, {}, {}, {}, 0
local function ruleset()
local realm = string.lower(GetRealmName and GetRealmName() or "Forever")
if realm:find("pvp", 1, true) then
return "PVP"
elseif realm:find("rp", 1, true) then
return "RP"
elseif realm:find("hc", 1, true) or realm:find("hardcore", 1, true) then
return "HC"
end
return "NORMAL"
end
local function periodSeconds(route)
local info = data().TransportRoutes[route]
return info and info.period and info.period / 1000
end
local function samePhase(route, a, b)
local period = periodSeconds(route)
if not period then
return false
end
local d = abs(a - b) % period
return min(d, period - d) <= PHASE_TOLERANCE
end
local function canYell(now)
if InCombatLockdown() then
return false
end
local recent = {}
for _, t in ipairs(yellTimes) do
if now - t < 3600 then
recent[#recent + 1] = t
end
end
yellTimes = recent
return #recent < YELL_HOURLY and (not recent[#recent] or now - recent[#recent] >= YELL_GAP)
end
local function yellRide(route, code, epSec, seenAt)
yellHeard[route] = { ep = epSec, senders = {}, n = 0 }
C_Timer.After(3 + math.random() * 22, function()
local heard = yellHeard[route]
yellHeard[route] = nil
if not (module.enabled and module.db.share and module.db.public) or (heard and heard.n >= 2) then
return
end
local now = GetTime()
local ok, x, y = pcall(UnitPosition, "player")
if not (ok and ns.IsNumber(x) and ns.IsNumber(y)) or not canYell(now) then
return
end
local text = format("S|ttl=3|x=%d|y=%d|d=%s:%d:%d:%s", floor(x / 50 + 0.5) * 50, floor(y / 50 + 0.5) * 50,
code, epSec, max(0, GetServerTime() - seenAt), origin())
if #text <= 228 and pcall(C_ChatInfo.SendAddonMessage, PREFIX, "~R" .. text, "YELL") then
yellTimes[#yellTimes + 1] = now
end
end)
end
local function bnetRide(code, epSec)
local bnSend = (C_BattleNet and C_BattleNet.SendGameData) or BNSendGameData
if not (bnSend and C_BattleNet and C_BattleNet.GetFriendAccountInfo and BNGetNumFriends) then
return
end
local wire = format("~RS|ttl=0|rs=%s|d=%s:%d:0:%s", ruleset(), code, epSec, origin())
local sent = 0
for i = 1, BNGetNumFriends() or 0 do
local account = C_BattleNet.GetFriendAccountInfo(i)
local game = account and account.gameAccountInfo
if game and game.isOnline and game.gameAccountID and game.clientProgram == "WoW" then
pcall(bnSend, game.gameAccountID, PREFIX, wire)
sent = sent + 1
if sent >= BNET_MAX then
break
end
end
end
end
local function shareRide(route, ep)
if not module.db.share then
return
end
buildCodes()
local code, epSec = codes[route] or route, floor(ep / 1000 + 0.5)
local text = format("S|ttl=0|d=%s:%d:0:%s", code, epSec, origin())
if IsInGuild() then
send(text, "GUILD")
end
send(text, groupChannel())
if module.db.public then
yellRide(route, code, epSec, GetServerTime())
pcall(bnetRide, code, epSec)
end
end
-- A timing heard on YELL: counts once two different senders agree (true), or not yet.
local function vote(route, epSec, sender)
local now = GetServerTime()
local v = yellVotes[route]
if not v or now - v.at > VOTE_TTL or not samePhase(route, epSec, v.ep) then
v = { ep = epSec, senders = {}, n = 0 }
yellVotes[route] = v
end
v.at = now
if not v.senders[sender] then
v.senders[sender] = true
v.n = v.n + 1
end
return v.n >= 2
end
-- Voyager's own throttle: one message per sender every 1.5 s on its public routes.
local function throttled(sender)
local now = GetTime()
if lastRx[sender] and now - lastRx[sender] < 1.5 then
return true
end
if not lastRx[sender] then
rxSenders = rxSenders + 1
if rxSenders > 300 then
wipe(lastRx)
rxSenders = 1
end
end
lastRx[sender] = now
return false
end
local lastAsk = -math.huge
local function askGuild()
if not (module.db.share and IsInGuild()) or GetTime() - lastAsk < 900 then
return
end
lastAsk = GetTime()
buildCodes()
local mask, now = 0, GetServerTime()
for i, id in ipairs(order) do
local s = sighting(id)
if not s or now - s.seen >= FRESH then
mask = mask + 2 ^ (i - 1)
end
end
if mask > 0 then
send(format("R|v=1.0.1|m=%x|h=000000", mask), "GUILD")
end
end
local onTimetable
local function offer(route, epSeconds, age)
local info = data().TransportRoutes[route]
if not info or not epSeconds or not age or age < 0 or age > MAX_AGE then
return
end
local now = GetServerTime()
local seen = now - age
local mine = sighting(route)
if mine then
if seen <= mine.seen then
return
end
if mine.tier == 1 and now - mine.seen < FRESH and seen < mine.seen + 600 then
return
end
end
sightings()[route] = { ep = epSeconds * 1000, seen = seen, tier = 2 }
learn(route, epSeconds * 1000, seen, 2)
if onTimetable then
onTimetable()
end
end
local function fromMe(sender)
local me = UnitName("player")
return not ns.IsText(sender, true) or sender == me or sender:match("^([^%-]+)") == me
end
local SHARED = { GUILD = true, PARTY = true, RAID = true, INSTANCE_CHAT = true, YELL = true }
local PUBLIC = { YELL = true, BNET = true }
local function onVoyager(plain, channel, sender)
if plain:sub(1, 1) ~= "S" then
return
end
if channel == "BNET" and plain:match("rs=([^|]+)") ~= ruleset() then
return
end
local list = plain:match("d=([^|]+)")
for entry in (list or ""):gmatch("[^,]+") do
local code, ep, age = entry:match("^([^:]+):(%d+):(%d+):")
local route = code and (byCode[code] or (data().TransportRoutes[code] and code))
ep, age = tonumber(ep), tonumber(age)
if route and ep and age then
if channel == "YELL" then
local mine = yellHeard[route]
if mine and samePhase(route, ep, mine.ep) and not mine.senders[sender] then
mine.senders[sender] = true
mine.n = mine.n + 1
end
if vote(route, ep, sender) then
offer(route, ep, age)
end
else
offer(route, ep, age)
end
end
end
end
-- Learned timetables, on a prefix of our own ("L|code:epoch ms:seen:times,..."): only the ones
-- you measured or heard live yourself go out (never one you were sent), to guild on login and to a
-- group you join, at most every 15 minutes each. One you're sent is taken only for a route you've
-- no timing of your own for, and shows as learned.
local LEARNED_PREFIX = "MFS_TT"
local LEARNED_CHANNELS = { GUILD = true, PARTY = true, RAID = true, INSTANCE_CHAT = true }
local LEARNED_GAP = 900
local lastLearned = {}
local function sendLearned(channel)
local db = module.db
if not (channel and db.share and db.shareLearned and LEARNED_CHANNELS[channel]) then
return 0
end
local now = GetTime()
if lastLearned[channel] and now - lastLearned[channel] < LEARNED_GAP then
return 0
end
lastLearned[channel] = now
buildCodes()
local parts, length, sent = {}, 0, 0
local function flush()
if #parts > 0 then
pcall(C_ChatInfo.SendAddonMessage, LEARNED_PREFIX, "L|" .. table.concat(parts, ","), channel)
sent = sent + 1
parts, length = {}, 0
end
end
for route, l in pairs(learnedList()) do
if type(l) == "table" and l.ep and l.seen and not l.shared then
local entry = format("%s:%d:%d:%d", codes[route] or route, floor(l.ep + 0.5), l.seen, l.times or 1)
if length + #entry + 3 > 240 then
flush()
end
parts[#parts + 1] = entry
length = length + #entry + 1
end
end
flush()
return sent
end
module.sendLearned = sendLearned
local function onLearnedMessage(text, sender)
if text:sub(1, 2) ~= "L|" then
return
end
buildCodes()
local list, now, changed = learnedList(), GetServerTime(), false
for code, ep, seen, times in text:sub(3):gmatch("([^:,]+):(%d+):(%d+):(%d+)") do
local route = byCode[code] or (data().TransportRoutes[code] and code)
ep, seen, times = tonumber(ep), tonumber(seen), tonumber(times)
if route and ep and seen and seen <= now + 60 then
local mine = list[route]
if type(mine) ~= "table" or not mine.ep or (mine.shared and (mine.seen or 0) < seen) then
list[route] = { ep = ep, seen = seen, tier = 3, times = times, since = seen,
shared = (sender:match("^([^%-]+)")) or sender }
changed = true
end
end
end
if changed and onTimetable then
onTimetable()
end
end
module.onLearnedMessage = onLearnedMessage
local function onAddonMessage(_, prefix, text, channel, sender)
if not module.db.share or not ns.IsText(prefix, true) or not SHARED[channel] then
return
end
if not ns.IsText(text, true) or #text > 255 or fromMe(sender) then
return
end
if prefix == LEARNED_PREFIX then
if module.db.shareLearned and LEARNED_CHANNELS[channel] then
onLearnedMessage(text, sender)
end
return
end
if PUBLIC[channel] and (not module.db.public or prefix ~= PREFIX or throttled(sender)) then
return
end
buildCodes()
if prefix == PREFIX then
local plain = decode(text)
if plain then
onVoyager(plain, channel, sender)
end
elseif prefix == POLESTAR and channel ~= "INSTANCE_CHAT" and text:sub(1, 1) == "S" then
local now = GetServerTime()
for route, seenText, phaseText in text:sub(2):gmatch("([%w%-]+):(%d+):(%d+)") do
local info = data().TransportRoutes[route]
local seen, phase = tonumber(seenText), tonumber(phaseText)
if info and seen and phase and phase < info.period and seen <= now + 10 then
offer(route, floor((seen * 1000 - phase) / 1000 + 0.5), max(0, now - seen))
end
end
end
end
local function ownSpeed()
if InCombatLockdown() then
return 0
end
local speed = GetUnitSpeed("player")
return ns.IsNumber(speed) and speed or 0
end
local last, lastSpeed = nil, 0
local function worldSpeed(x, y, z, instance)
local now = GetTime()
if not last or last.instance ~= instance then
last = { x = x, y = y, z = z, instance = instance, time = now }
lastSpeed = 0
return 0
end
local dt = now - last.time
if dt < 0.25 then
return lastSpeed
end
local dx, dy, dz = x - last.x, y - last.y, z - last.z
lastSpeed = sqrt(dx * dx + dy * dy + dz * dz) / dt
last = { x = x, y = y, z = z, instance = instance, time = now }
return lastSpeed
end
local function phases(route, instance, x, y, z)
local out = {}
local frames = route.frames
if not frames or #frames < 2 then
return out
end
local nearSq = 28 * 28
for i = 1, #frames - 1 do
local a, b = frames[i], frames[i + 1]
if a[3] == instance and (a[6] or 0) == 0 then
local dx, dy = b[4] - a[4], b[5] - a[5]
local dz, oz = 0, 0
if a[7] and b[7] then
dz, oz = b[7] - a[7], z - a[7]
end
local lenSq = dx * dx + dy * dy + dz * dz
if lenSq > 0 then
local t = min(1, max(0, ((x - a[4]) * dx + (y - a[5]) * dy + oz * dz) / lenSq))
if t > 0 and t < 1 then
local px, py, pz = a[4] + t * dx - x, a[5] + t * dy - y, t * dz - oz
if px * px + py * py + pz * pz <= nearSq then
out[#out + 1] = a[2] + t * (b[1] - a[2])
end
end
end
end
end
return out
end
local function fitEpoch(route, samples)
local period, fit, offsets = route.period, route.fit or {}, {}
for _, sample in ipairs(samples) do
for _, p in ipairs(sample.phases) do
offsets[#offsets + 1] = { offset = (sample.now - p) % period, now = sample.now }
end
end
local best, support = nil, 0
for _, center in ipairs(offsets) do
local members, sum, first, lastNow = 0, 0, math.huge, -math.huge
for _, other in ipairs(offsets) do
local delta = (other.offset - center.offset + period / 2) % period - period / 2
if delta <= 2000 and delta >= -2000 then
members, sum = members + 1, sum + delta
first, lastNow = min(first, other.now), max(lastNow, other.now)
end
end
if members > support and lastNow - first >= (fit.span or 25000) then
best, support = (center.offset + sum / members) % period, members
end
end
if support < (fit.samples or 8) then
return nil
end
return best
end
local function calibrated(route, ep)
sightings()[route] = { ep = ep, seen = GetServerTime(), tier = 1 }
learn(route, ep, GetServerTime(), 1)
shareRide(route, ep)
if onTimetable then
onTimetable()
end
end
local docks
local piersReady
local function buildDocks()
docks = {}
for _, t in ipairs(data().Transports) do
if t.a then
docks[#docks + 1] = {
id = t.id, kind = t.kind, side = "a", from = t.a[1], to = t.b and t.b[1],
instance = t.a[2], x = t.a[3], y = t.a[4], wait = t.waitA or 180,
circuit = t.circuit, nextLeg = t.nextLeg,
}
end
if t.b and not t.oneWay then
docks[#docks + 1] = {
id = t.id, kind = t.kind, side = "b", from = t.b[1], to = t.a and t.a[1],
instance = t.b[2], x = t.b[3], y = t.b[4], wait = t.waitB or 180,
}
end
end
if not piersReady then
piersReady = true
for _, pier in ipairs(data().TransportPiers) do
local pts = pier.pts
if pts and #pts >= 3 and not pier.ordered then
local cx, cy = 0, 0
for i = 1, #pts do
cx, cy = cx + pts[i][1], cy + pts[i][2]
end
cx, cy = cx / #pts, cy / #pts
sort(pts, function(a, b)
return math.atan2(a[2] - cy, a[1] - cx) < math.atan2(b[2] - cy, b[1] - cx)
end)
end
end
end
end
local function inside(px, py, pts)
local yes, j = false, #pts
for i = 1, #pts do
local xi, yi, xj, yj = pts[i][1], pts[i][2], pts[j][1], pts[j][2]
if (yi > py) ~= (yj > py) and px < (xj - xi) * (py - yi) / ((yj - yi) + 1e-9) + xi then
yes = not yes
end
j = i
end
return yes
end
local function findDock(id, side)
for _, d in ipairs(docks) do
if d.id == id and d.side == side then
return d
end
end
end
local outlined
local function hasOutline(id, side)
if not outlined then
outlined = {}
for _, pier in ipairs(data().TransportPiers) do
for _, s in ipairs(pier.services or {}) do
outlined[s.serviceId .. s.side] = true
end
end
end
return outlined[id .. side]
end
local function docksHere(x, y, instance)
if instance == TRAM_INSTANCE then
if x > 42.5 or (y > 75 and y < 2435) then
return nil
end
local side = y >= 1250 and "a" or "b"
local d = findDock(TRAM, side)
return d and { { dock = d, pier = true } }
end
if ns.IsTrue(IsSwimming()) then
return nil
end
for _, pier in ipairs(data().TransportPiers) do
if pier.inst == instance and inside(x, y, pier.pts) then
local list = {}
for _, s in ipairs(pier.services or {}) do
local d = findDock(s.serviceId, s.side)
if d then
list[#list + 1] = { dock = d, pier = true, badge = s.badge }
end
end
if #list > 0 then
return list
end
end
end
local best, bestSq = nil, DOCK_RADIUS * DOCK_RADIUS
for _, d in ipairs(docks) do
if d.kind ~= "tram" and d.instance == instance and d.x then
local dx, dy = x - d.x, y - d.y
local sq = dx * dx + dy * dy
if hasOutline(d.id, d.side) then
if sq <= 36 * 36 then
local arrive = nextArrival(d.id, d.side)
if arrive == 0 then
return { { dock = d, pier = true } }
end
end
elseif sq <= bestSq then
best, bestSq = d, sq
end
end
end
return best and { { dock = best } }
end
local COLORS = {
boarding = { 0.22, 0.85, 0.46 },
waiting = { 0.9, 0.72, 0.25 },
riding = { 0.25, 0.62, 1 },
untimed = { 0.5, 0.52, 0.58 },
}
local ROW = 30
local frame, box
local rows = {}
local sampling
local function rowAt(i)
local row = rows[i]
if row then
return row
end
row = CreateFrame("Frame", nil, frame)
row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
row.title:SetPoint("TOPLEFT", 0, 0)
row.title:SetPoint("TOPRIGHT", 0, 0)
row.title:SetJustifyH("LEFT")
row.title:SetWordWrap(false)
row.bar = CreateFrame("StatusBar", nil, row)
row.bar:SetPoint("BOTTOMLEFT")
row.bar:SetPoint("BOTTOMRIGHT")
row.bar:SetHeight(14)
row.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
row.bar:SetMinMaxValues(0, 1)
local back = row.bar:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
back:SetColorTexture(0, 0, 0, 0.5)
row.caption = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.caption:SetPoint("CENTER")
rows[i] = row
return row
end
local function draw(items)
if not items or #items == 0 then
if frame then
frame:Hide()
end
return
end
local width = module.db.width
for i, item in ipairs(items) do
local row = rowAt(i)
row:ClearAllPoints()
row:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -6 - (i - 1) * (ROW + 4))
row:SetSize(width - 16, ROW)
row.title:SetText(item.title or "")
row.caption:SetText(item.caption or "")
if item.fill then
local c = COLORS[item.color] or COLORS.waiting
row.bar:SetStatusBarColor(c[1], c[2], c[3])
row.bar:SetValue(max(0, min(1, item.fill)))
row.bar:Show()
row.caption:SetParent(row.bar)
row.caption:ClearAllPoints()
row.caption:SetPoint("CENTER", row.bar)
else
row.bar:Hide()
row.caption:SetParent(row)
row.caption:ClearAllPoints()
row.caption:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
end
row:Show()
end
for i = #items + 1, #rows do
rows[i]:Hide()
end
frame:SetSize(width, 12 + #items * (ROW + 4) - 4)
frame:Show()
end
local function kindName(kind)
return (kind == "zeppelin" and L.TRANSPORTTIMERS_ZEPPELIN) or (kind == "airship" and L.TRANSPORTTIMERS_AIRSHIP)
or (kind == "tram" and L.TRANSPORTTIMERS_TRAM) or L.TRANSPORTTIMERS_BOAT
end
local function trackOf(route)
return (route == "tram-176080" and 1) or (route == "tram-176082" and 2) or nil
end
local SAMPLE = {
{ title = format(L.TRANSPORTTIMERS_TO, L.TRANSPORTTIMERS_BOAT, "Auberdine"), caption = format(L.TRANSPORTTIMERS_ARRIVES, "1:05"), fill = 0.6, color = "waiting" },
{ title = format(L.TRANSPORTTIMERS_TO, L.TRANSPORTTIMERS_BOAT, "Theramore"), caption = format(L.TRANSPORTTIMERS_DEPARTS, "0:42"), fill = 0.3, color = "boarding" },
}
local ride = {}
local samples, timed = {}, {}
local settled
local arrivedAt, arrivedFrom, bannerUntil
local soundAt = {}
local function endRide(reached)
if reached and ride.id then
arrivedAt, arrivedFrom = GetTime(), ride.id
if module.db.rides then
bannerUntil = GetTime() + 6
draw({ { title = format(L.TRANSPORTTIMERS_TO, kindName(ride.kind), ride.to or ""), caption = L.TRANSPORTTIMERS_ARRIVING, fill = 1, color = "boarding" } })
end
end
wipe(ride)
wipe(samples)
wipe(timed)
settled = nil
end
local tram = {}
local function tramRide(x, y, z)
local speed, own = worldSpeed(x, y, z, TRAM_INSTANCE), ownSpeed()
local onFoot = own > 0 and abs(speed - own) < 1.5 and speed < 16
local fast = speed >= 18 or (own == 0 and speed >= 8)
if y > 75 and y < 2435 and fast and not onFoot then
tram.streak = (tram.streak or 0) + 1
local lastY = tram.lastY or y
tram.lastY = y
if not tram.direction then
if y - lastY < -3 or lastY > 2000 then
tram.direction = "b"
elseif y - lastY > 3 or lastY < 500 then
tram.direction = "a"
else
tram.direction = y >= 1250 and "b" or "a"
end
end
local toIronforge = tram.direction == "b"
local progress = toIronforge and (2510.5 - y) / 2482.3 or (y - 28.2) / 2482.3
progress = min(1, max(0, progress))
if not tram.calibrated and progress > 0.05 and progress < 0.95 then
tram.calibrated = true
local track1 = x >= -20
local route = track1 and "tram-176080" or "tram-176082"
local sister = track1 and "tram-176082" or "tram-176080"
local phase
if track1 then
phase = toIronforge and (71667 + progress * 58633) or (progress * 58633)
else
phase = toIronforge and (433 + progress * 58634) or (71167 + progress * 58633)
end
local ep = (nowMs() - floor(phase + 0.5)) % 143333
calibrated(route, ep)
local other = sighting(sister)
if not other or other.tier > 1 or GetServerTime() - other.seen > 1800 then
sightings()[sister] = { ep = ep, seen = GetServerTime(), tier = 2 }
learn(sister, ep, GetServerTime(), 2)
end
end
if tram.streak >= 2 then
local to = toIronforge and "Ironforge" or "Stormwind"
ride.id, ride.kind, ride.to = TRAM, "tram", to
if module.db.rides then
draw({ { title = format(L.TRANSPORTTIMERS_TO, L.TRANSPORTTIMERS_TRAM, to), caption = clock((1 - progress) * 73.6), fill = progress, color = "riding" } })
else
draw(nil)
end
end
return true
end
if ride.id == TRAM then
endRide(true)
end
wipe(tram)
tram.lastY = y
return false
end
local function boatRide(x, y, z, instance)
local d = data()
local now = nowMs()
local onBoard = false
for routeId, route in pairs(d.TransportRoutes) do
if route.kind ~= "tram" then
local p = phases(route, instance, x, y, z)
if #p > 0 then
onBoard = true
local anchor = timing(routeId)
local phase = anchor and (now - anchor.ep) % route.period or p[1]
local nextStop, wait = nil, math.huge
for i, stop in ipairs(route.stops or {}) do
local dt = (stop[1] - phase) % route.period
if dt > 0 and dt < wait then
nextStop, wait = i, dt
end
end
local serviceId, part
for id, service in pairs(d.TransportServices) do
for _, pt in ipairs(service.routes or {}) do
if pt.route == routeId then
if not service.circuit then
serviceId, part = id, pt
else
for _, i in ipairs(pt.b or {}) do
if i == nextStop then
serviceId, part = id, pt
end
end
end
end
if serviceId then
break
end
end
if serviceId then
break
end
end
if serviceId then
for _, t in ipairs(d.Transports) do
if t.id == serviceId then
local side = t.oneWay and "b" or nil
for _, i in ipairs(part.b or {}) do
if i == nextStop then
side = "b"
end
end
for _, i in ipairs(part.a or {}) do
if not side and i == nextStop then
side = "a"
end
end
side = side or ride.side or "b"
local dest = side == "b" and t.b or t.a
ride.id, ride.kind, ride.side, ride.carried = t.id, t.kind, side, GetTime()
ride.to = dest and dest[1]
ride.instance, ride.x, ride.y = dest and dest[2], dest and dest[3], dest and dest[4]
if module.db.rides then
local total = (side == "b" and t.ab or t.ba) or 90
local left = wait < math.huge and wait / 1000 or total
draw({ { title = format(L.TRANSPORTTIMERS_TO, kindName(t.kind), ride.to or ""), caption = clock(left), fill = 1 - left / max(total, left), color = "riding" } })
else
draw(nil)
end
break
end
end
end
if not settled and not timed[routeId] then
samples[routeId] = samples[routeId] or {}
local mine = samples[routeId]
mine[#mine + 1] = { now = now, phases = p }
local leading = true
for other, list in pairs(samples) do
if other ~= routeId and #list > #mine then
leading = false
end
end
if leading then
local ep = fitEpoch(route, mine)
if ep then
timed[routeId], settled = true, true
calibrated(routeId, ep)
end
end
end
end
end
end
return onBoard
end
local function refreshBanner()
local banner = _G.ShardTransferImminentFrame
if type(banner) == "table" and banner.IsShown and banner:IsShown() then
local text = _G.ShardTransferImminentFrameText
local line = text and text.GetText and text:GetText()
if ns.IsText(line, true) then
return line:match("^([^\r\n]+)") or line
end
return L.TRANSPORTTIMERS_REFRESH_TITLE
end
end
local function dockBars(list, x, instance)
local items = {}
local banner = instance ~= TRAM_INSTANCE and refreshBanner()
if banner then
return { { title = banner, caption = L.TRANSPORTTIMERS_REFRESH } }
end
local justOff = arrivedAt and GetTime() - arrivedAt < 75 and arrivedFrom
for _, here in ipairs(list) do
local d = here.dock
if d.id ~= justOff then
local arrive, leave, route = nextArrival(d.id, d.side)
local show = here.pier or (arrive and arrive <= (d.kind == "tram" and 80 or 50))
if show and (arrive or (here.pier and module.db.untimed)) then
local title = format(L.TRANSPORTTIMERS_TO, kindName(d.kind), d.to or "")
if here.badge then
title = "|cffffd200" .. here.badge .. "|r" .. title
end
if d.circuit and d.nextLeg then
title = title .. " |cffa0a0a0(" .. format(L.TRANSPORTTIMERS_THEN, d.nextLeg) .. ")|r"
end
local track = d.kind == "tram" and trackOf(route)
if track then
local mine = x >= -20.4 and 1 or 2
if track == mine then
title = title .. " " .. format(L.TRANSPORTTIMERS_TRACK, track)
else
title = title .. " |cffff5050" .. format(L.TRANSPORTTIMERS_OTHER_TRACK, track) .. "|r"
end
end
local item = { title = title }
if not arrive then
item.caption, item.fill, item.color = L.TRANSPORTTIMERS_NO_DATA, 0, "untimed"
elseif arrive == 0 then
item.caption = format(L.TRANSPORTTIMERS_DEPARTS, clock(leave))
item.fill, item.color = leave / max(leave, d.kind == "tram" and 13 or 60), "boarding"
local key = d.id .. d.side
if d.kind ~= "tram" and leave > 0 and leave <= SOUND_BEFORE
and (not soundAt[key] or GetTime() - soundAt[key] > 60) then
soundAt[key] = GetTime()
ns.Sounds.PlayOption(module, "sound")
end
else
item.caption = format(L.TRANSPORTTIMERS_ARRIVES, clock(arrive))
item.fill, item.color = 1 - arrive / max(arrive, d.wait or 120), "waiting"
end
items[#items + 1] = item
end
end
end
return items
end
local function loop()
if sampling then
return
end
-- Every way out of here either redraws or hides the window: an early return that kept it
-- shown left an old dock timer frozen on screen after you'd walked, ridden or flown away.
if InCombatLockdown() then
last = nil
if ride.id then
ride.carried = GetTime()
else
draw(nil)
end
return
end
if ns.IsTrue(UnitOnTaxi("player")) then
draw(nil)
return
end
local x, y, z, instance = position()
if not x then
draw(nil)
return
end
if instance == TRAM_INSTANCE then
if tramRide(x, y, z) then
return
end
else
if ride.id == TRAM then
endRide(false)
end
if tram.streak then
wipe(tram)
end
end
local speed, own = worldSpeed(x, y, z, instance), ownSpeed()
local falling = ns.IsTrue(IsSwimming()) or ns.IsTrue(IsFalling())
local onFoot = own > 0 and speed <= own + 2.5
-- Fast but on no route (a mount, a flying mount, a fall): not a ride, so the dock check below
-- runs and hides the window once you're away from the pier.
if instance ~= TRAM_INSTANCE and not falling and speed >= 9 and not onFoot
and boatRide(x, y, z, instance) then
return
end
if ride.id and ride.id ~= TRAM then
local dist = math.huge
if ride.instance == instance and ride.x then
dist = sqrt((x - ride.x) ^ 2 + (y - ride.y) ^ 2)
end
local reached = dist <= 140 and speed < 8
if not reached and GetTime() - (ride.carried or 0) < 12 then
return
end
endRide(reached)
end
if bannerUntil then
if GetTime() < bannerUntil then
return
end
bannerUntil = nil
end
local list = module.db.docks and docksHere(x, y, instance)
if list then
if #list > 0 and module.db.share then
for _, here in ipairs(list) do
if not nextArrival(here.dock.id, here.dock.side) then
askGuild()
break
end
end
end
draw(dockBars(list, x, instance))
else
draw(nil)
end
end
local window
local windowRows = {}
local CATEGORIES = {
{ kind = "boat", faction = 1, name = L.TRANSPORTTIMERS_CAT_ALLIANCE },
{ kind = "zeppelin", faction = 2, name = L.TRANSPORTTIMERS_CAT_HORDE },
{ kind = "boat", faction = 3, name = L.TRANSPORTTIMERS_CAT_NEUTRAL },
{ kind = "airship", name = L.TRANSPORTTIMERS_CAT_AIRSHIPS },
{ kind = "tram", name = L.TRANSPORTTIMERS_TRAM },
}
local function factionNumber()
local faction = UnitFactionGroup("player")
return (faction == "Alliance" and 1) or (faction == "Horde" and 2) or 3
end
local function windowRow(i)
local row = windowRows[i]
if not row then
row = CreateFrame("Frame", nil, window)
row:SetHeight(16)
row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.left:SetPoint("LEFT")
row.left:SetJustifyH("LEFT")
row.left:SetWordWrap(false)
row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
row.right:SetPoint("RIGHT")
row.right:SetJustifyH("RIGHT")
row.right:SetWordWrap(false)
-- the route name ends in "..." before it reaches the arrival text (only when the window is at its widest)
row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
windowRows[i] = row
end
return row
end
local function fillWindow()
if not (window and window:IsShown()) then
return
end
local mine = factionNumber()
local n, yOff, widest = 0, -30, 0
for _, cat in ipairs(CATEGORIES) do
local list = {}
for _, t in ipairs(data().Transports) do
local faction = t.faction or 3
if t.kind == cat.kind and (not cat.faction or faction == cat.faction)
and (faction == 3 or faction == mine) then
list[#list + 1] = t
end
end
if #list > 0 then
n = n + 1
local head = windowRow(n)
head:ClearAllPoints()
head:SetPoint("TOPLEFT", 14, yOff)
head:SetPoint("TOPRIGHT", -14, yOff)
head.left:SetText("|cffffd200" .. cat.name .. "|r")
head.right:SetText("")
head:Show()
yOff = yOff - 18
for _, t in ipairs(list) do
local sides = { "a" }
if t.b and not t.oneWay then
sides[2] = "b"
end
for _, side in ipairs(sides) do
local from, to = side == "a" and t.a or t.b, side == "a" and t.b or t.a
local arrive, leave, route, tier, age = nextArrival(t.id, side)
local track = trackOf(route)
n = n + 1
local row = windowRow(n)
row:ClearAllPoints()
row:SetPoint("TOPLEFT", 22, yOff)
row:SetPoint("TOPRIGHT", -14, yOff)
row.left:SetText(format("%s |cff808080>|r %s%s", from and from[1] or "", to and to[1] or "",
track and ("  |cff808080" .. format(L.TRANSPORTTIMERS_TRACK, track) .. "|r") or ""))
local text
if ride.id == t.id then
text = "|cff40a0ff" .. L.TRANSPORTTIMERS_ON_BOARD .. "|r"
elseif not arrive then
text = "|cff808080" .. L.TRANSPORTTIMERS_NO_DATA .. "|r"
elseif arrive == 0 then
text = "|cff38d975" .. format(L.TRANSPORTTIMERS_DEPARTS, clock(leave)) .. "|r"
else
text = "|cff66ccff" .. format(L.TRANSPORTTIMERS_ARRIVES, clock(arrive)) .. "|r"
end
local sharedBy = tier == 3 and route and learnedList()[route]
sharedBy = type(sharedBy) == "table" and sharedBy.shared
if tier == 3 and age and sharedBy then
text = text .. " |cfff6ad55" .. format(L.TRANSPORTTIMERS_LEARNED_FROM, sharedBy, ago(age)) .. "|r"
elseif tier == 3 and age then
text = text .. " |cfff6ad55" .. format(L.TRANSPORTTIMERS_LEARNED, ago(age)) .. "|r"
elseif age and age >= FRESH then
text = text .. " |cfff6ad55" .. format(L.TRANSPORTTIMERS_AGE, floor(age / 60)) .. "|r"
end
row.right:SetText(text)
widest = max(widest, ns.Text.Width(row.left) + ns.Text.Width(row.right))
row:Show()
yOff = yOff - 16
end
end
yOff = yOff - 6
end
end
for i = n + 1, #windowRows do
windowRows[i]:Hide()
end
window:SetHeight(-yOff + 10)
-- grow to fit route + arrival text side by side (22 + 14 padding, 16 gap), up to a cap
window:SetWidth(min(700, max(380, widest + 52)))
end
onTimetable = function()
if window and window:IsShown() then
fillWindow()
end
end
local windowWatcher = ns.Frames.Watcher(module, 1, fillWindow)
local function newWindow()
local ok, f = pcall(CreateFrame, "Frame", "MyForeverSuiteTimetable", UIParent, "BasicFrameTemplateWithInset")
if not ok or not f then
f = ns.Frames.StyledBox(UIParent)
end
f:SetSize(380, 200)
f:SetFrameStrata("MEDIUM")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
self:StopMovingOrSizing()
local point, _, _, x, y = self:GetPoint()
module.db.place = { point = point, x = x, y = y }
end)
f:SetScript("OnShow", function()
windowWatcher:Show()
askGuild()
fillWindow()
end)
f:SetScript("OnHide", function()
windowWatcher:Hide()
end)
local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
if not f.TitleText then
title:SetPoint("TOP", 0, -5)
end
title:SetText(L.TRANSPORTTIMERS_TIMETABLE)
tinsert(UISpecialFrames, "MyForeverSuiteTimetable")
f:Hide()
return f
end
local function toggleWindow()
if not module.enabled then
return
end
window = window or newWindow()
if window:IsShown() then
window:Hide()
return
end
local p = module.db.place
window:ClearAllPoints()
if p and p.point then
window:SetPoint(p.point, UIParent, p.point, p.x or 0, p.y or 0)
else
window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 80, -180)
end
window:Show()
end
local watcher = ns.Frames.Watcher(module, 0.5, loop)
local function place()
local db = module.db
frame:SetScale(db.scale / 100)
frame:SetWidth(db.width)
ns.EditMode.Place(frame, db.x, db.y)
end
local function onEditMode(active)
sampling = active
if active then
draw(SAMPLE)
else
draw(nil)
end
end
function module:OnEnable()
if not frame then
frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("MEDIUM")
frame:SetSize(self.db.width, 40)
box = ns.Frames.StyledBox(frame)
box:SetAllPoints()
box:SetFrameLevel(frame:GetFrameLevel())
ns.Frames.StyleBox(box, true, 80)
frame:Hide()
end
prune()
buildDocks()
place()
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
C_ChatInfo.RegisterAddonMessagePrefix(POLESTAR)
C_ChatInfo.RegisterAddonMessagePrefix(LEARNED_PREFIX)
end
self:On("PLAYER_ENTERING_WORLD", function(_, login, reload)
if (login or reload) and IsInGuild() then
C_Timer.After(30, function()
if module.enabled then
sendLearned("GUILD")
end
end)
end
end)
self:On("GROUP_ROSTER_UPDATE", function()
sendLearned(groupChannel())
end)
self:On("CHAT_MSG_ADDON", onAddonMessage)
self:On("BN_CHAT_MSG_ADDON", function(_, prefix, text, _, senderID)
if module.db.share and module.db.public and prefix == PREFIX and ns.IsText(text, true) and #text <= 255 then
local sender = "bnet:" .. tostring(senderID or 0)
if not throttled(sender) then
buildCodes()
local plain = decode(text)
if plain then
onVoyager(plain, "BNET", sender)
end
end
end
end)
ns.EditMode.RegisterModule(self, frame, L.TRANSPORTTIMERS_TITLE, place, onEditMode)
ns.Slash.Add("MFSTRANSPORT", "/transport", toggleWindow, L.TRANSPORTTIMERS_SLASH_HELP)
watcher:Show()
end
function module:OnDisable()
watcher:Hide()
ns.Slash.Remove("MFSTRANSPORT", "/transport")
if frame then
ns.EditMode.Unregister(frame)
frame:Hide()
end
if window then
window:Hide()
end
endRide(false)
wipe(tram)
sampling, bannerUntil, arrivedAt, arrivedFrom = nil, nil, nil, nil
end
function module:OnOptionChanged(key)
if key == "width" then
place()
elseif key == "sound" or key == "soundVolume" then
ns.Sounds.PlayOption(self, "sound")
end
end
module.actions = {
{
name = L.TRANSPORTTIMERS_TIMETABLE, button = L.TRANSPORTTIMERS_OPEN, description = L.TRANSPORTTIMERS_OPEN_DESC,
fn = toggleWindow,
},
ns.Slash.MacroAction(L.TRANSPORTTIMERS_MACRO_WHAT, "Transport - MFS", "INV_Misc_PocketWatch_01", "/transport"),
{
name = L.TRANSPORTTIMERS_FORGET, button = L.TRANSPORTTIMERS_FORGET_BUTTON, description = L.TRANSPORTTIMERS_FORGET_DESC,
confirm = L.TRANSPORTTIMERS_FORGET_CONFIRM,
fn = function()
wipe(module.db.learned)
module:Print(L.TRANSPORTTIMERS_FORGOT)
if onTimetable then
onTimetable()
end
end,
},
{
name = L.SAMPLE_NAME, button = L.SAMPLE_BUTTON, description = L.TRANSPORTTIMERS_SAMPLE_DESC,
fn = function()
if not frame then
return
end
ns.Sounds.PlayOption(module, "sound")
draw(SAMPLE)
bannerUntil = GetTime() + 5
end,
},
}
