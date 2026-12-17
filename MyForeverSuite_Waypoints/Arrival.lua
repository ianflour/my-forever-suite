local _, ns = ...
local setmetatable, abs, floor, max, min = setmetatable, math.abs, math.floor, math.max, math.min
local Arrival = {}
ns.Arrival = Arrival
local SAMPLE = 0.25
local WINDOW = 4
local MIN_SPAN = 2
local MIN_RATE = 1
local MAX_GAP = 1.5
local MAX_SPEED = 100
local MAX_SECONDS = 3600
local STEADY = 0.5
local DRIFT = 0.03
local SNAP = 0.25
local SNAP_SECONDS = 10
local HOLD = 3
local Estimator = {}
Estimator.__index = Estimator
function Arrival.New()
return setmetatable({ times = {}, yards = {}, count = 0 }, Estimator)
end
function Estimator:Reset()
self.count = 0
self.seconds = nil
self.shownSeconds = nil
end
local function estimate(times, yards, count)
local span = times[count] - times[1]
if span < MIN_SPAN then
return nil
end
local rate = (yards[1] - yards[count]) / span
if rate < MIN_RATE then
return nil
end
local middle = times[1] + span / 2
local mid = 2
while mid < count - 1 and times[mid] < middle do
mid = mid + 1
end
local early = (yards[1] - yards[mid]) / (times[mid] - times[1])
local late = (yards[mid] - yards[count]) / (times[count] - times[mid])
if early < rate * STEADY or late < rate * STEADY then
return nil
end
local seconds = yards[count] / rate
return seconds <= MAX_SECONDS and seconds or nil
end
function Estimator:Add(now, distance)
local times, yards, count = self.times, self.yards, self.count
if count > 0 then
local gap = now - times[count]
if gap < SAMPLE and gap >= 0 then
return self.seconds
end
if gap < 0 or gap > MAX_GAP or abs(distance - yards[count]) > MAX_SPEED * gap then
count = 0
end
end
local first = 1
while first <= count and now - times[first] > WINDOW do
first = first + 1
end
if first > 1 then
for i = first, count do
times[i - first + 1], yards[i - first + 1] = times[i], yards[i]
end
count = count - first + 1
end
count = count + 1
times[count], yards[count] = now, distance
self.count = count
self.seconds = count >= 3 and estimate(times, yards, count) or nil
return self.seconds
end
function Estimator:Countdown(now)
local seconds = self.seconds
local shown = self.shownSeconds
local dt = shown and now - self.shownAt
if dt and (dt < 0 or dt > MAX_GAP) then
shown = nil
end
if not seconds then
if not shown or now - self.estimatedAt > HOLD then
self.shownSeconds = nil
return nil
end
shown = shown - dt
else
self.estimatedAt = now
local off = shown and seconds - (shown - dt)
if not off or abs(off) > max(SNAP_SECONDS, seconds * SNAP) then
shown = seconds
elseif abs(off) > max(1, seconds * DRIFT) then
shown = shown - dt + max(-dt, min(2 * dt, off))
else
shown = shown - dt
end
end
self.shownSeconds, self.shownAt = shown, now
return max(0, floor(shown + 0.5))
end
