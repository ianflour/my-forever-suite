local _, ns = ...
local floor, date = math.floor, date
local C_DateAndTime = C_DateAndTime
local RealmTime = {}
ns.RealmTime = RealmTime
local DAY = 24 * 60
local STEP = 15
local function days(year, month, day)
if month <= 2 then
year = year - 1
end
local era = floor(year / 400)
local yoe = year - era * 400
local mp = (month + 9) % 12
local doy = floor((153 * mp + 2) / 5) + day - 1
local doe = yoe * 365 + floor(yoe / 4) - floor(yoe / 100) + doy
return era * 146097 + doe - 719468
end
local function civil(n)
local z = n + 719468
local era = floor(z / 146097)
local doe = z - era * 146097
local yoe = floor((doe - floor(doe / 1460) + floor(doe / 36524) - floor(doe / 146096)) / 365)
local doy = doe - (365 * yoe + floor(yoe / 4) - floor(yoe / 100))
local mp = floor((5 * doy + 2) / 153)
local day = doy - floor((153 * mp + 2) / 5) + 1
local month = mp < 10 and mp + 3 or mp - 9
local year = yoe + era * 400 + (month <= 2 and 1 or 0)
return year, month, day, (n + 4) % 7 + 1
end
function RealmTime.Offset()
local realm = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime
and C_DateAndTime.GetCurrentCalendarTime()
if not realm then
return nil
end
for _, key in ipairs({ "year", "month", "monthDay", "hour", "minute" }) do
if not ns.IsNumber(realm[key]) then
return nil
end
end
local here = date("*t")
local diff = (days(here.year, here.month, here.day) - days(realm.year, realm.month, realm.monthDay))
* DAY + (here.hour - realm.hour) * 60 + (here.min - realm.minute)
return floor(diff / STEP + 0.5) * STEP
end
function RealmTime.Clock(hour, minute, offset)
local total = hour * 60 + minute + offset
local shift = floor(total / DAY)
total = total - shift * DAY
return floor(total / 60), total % 60, shift
end
function RealmTime.Date(t, offset)
local hour, minute, shift = RealmTime.Clock(t.hour or 0, t.minute or 0, offset)
local year, month, day, weekday = civil(days(t.year, t.month, t.monthDay) + shift)
return { year = year, month = month, monthDay = day, weekday = weekday, hour = hour,
minute = minute }, shift
end
function RealmTime.IsToday(t)
local here = date("*t")
return t.year == here.year and t.month == here.month and t.monthDay == here.day
end
