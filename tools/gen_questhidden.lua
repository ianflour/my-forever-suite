-- Builds MyForeverSuite/Lib/Generated/QuestHidden.lua from Questie's own correction files, run
-- offline as Questie would on WoW Forever (classic content, its Forever phase). The suite then
-- knows the quests that aren't in the game and the holiday quests without Questie running.
-- Usage: luajit gen_questhidden.lua <AddOns folder>
local addons = assert(arg[1], "usage: luajit gen_questhidden.lua <AddOns>")
local Q = addons .. "/Questie/"

-- A stub that answers anything: indexing, calling, comparing in "and/or" chains.
local stub
stub = setmetatable({}, {
	__index = function() return stub end,
	__call = function() return nil end,
})

local modules = {}
QuestieLoader = {
	CreateModule = function(_, name)
		modules[name] = modules[name] or { private = {} }
		return modules[name]
	end,
	ImportModule = function(_, name)
		modules[name] = modules[name] or { private = {} }
		return modules[name]
	end,
}
WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, WOW_PROJECT_CLASSIC = 18, 18, 2
WOW_PROJECT_BURNING_CRUSADE_CLASSIC, WOW_PROJECT_WRATH_CLASSIC = 5, 11
WOW_PROJECT_CATACLYSM_CLASSIC, WOW_PROJECT_MISTS_CLASSIC = 14, 19
-- Questie's flavour flags for WoW Forever: only IsForever.
Questie = setmetatable({ IsForever = true, db = { profile = {}, global = {} } }, {
	__index = function(_, key)
		if type(key) == "string" and key:find("^Is") then return false end
		return function() end
	end,
})
strsplit = function(sep, text)
	local out = {}
	for part in (text .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do
		out[#out + 1] = part
	end
	return unpack(out)
end
tinsert = table.insert

local function run(path)
	local fn = assert(loadfile(Q .. path))
	fn("Questie", {})
end
run("Modules/Expansions.lua")
run("Database/Corrections/ContentPhases/ContentPhases.lua")
run("Database/Corrections/ContentPhases/Forever.lua")
-- The other flavours' phase functions are only called for their flavour, but make sure they exist.
for _, f in ipairs({ "Anniversary", "BurningCrusade", "MistsOfPandaria", "SeasonOfDiscovery", "SeasonOfMastery" }) do
	pcall(run, "Database/Corrections/ContentPhases/" .. f .. ".lua")
end
run("Database/Corrections/BlacklistFilter.lua")
run("Database/Corrections/QuestieQuestBlacklist.lua")

local Expansions = modules.Expansions
assert(Expansions.Current == Expansions.Era, "Questie should treat Forever as classic content")
local list = modules.QuestieQuestBlacklist:Load()
-- Quests QuestieDB's WoW Forever corrections define are in the game (Questie's classic blacklist still
-- hides some, e.g. the library books 84394-84402 and 82208): never hide those. Except the two books
-- players never found on Forever (Ataeric's old spot, The Liminal and the Arcane in the Nightmare).
local NOT_ON_FOREVER = { [79096] = true, [81951] = true }
local forever, foreverCount = {}, 0
do
	local path = addons .. "/QuestieDB/src/corrections/Forever/foreverQuestFixes.lua"
	local f = assert(io.open(path, "rb"), "QuestieDB's Forever quest fixes not found: " .. path)
	for id in f:read("*a"):gmatch("\n%s*%[(%d+)%]%s*=%s*{") do
		id = tonumber(id)
		if not forever[id] and not NOT_ON_FOREVER[id] then
			forever[id] = true
			foreverCount = foreverCount + 1
		end
	end
	f:close()
	assert(foreverCount > 100, "too few Forever quest fixes read: " .. foreverCount)
end
local hidden, onMap, count, kept = {}, {}, 0, 0
for questID, flag in pairs(list) do
	if forever[questID] then
		kept = kept + 1
	elseif flag == true then
		hidden[#hidden + 1] = questID
	elseif flag == "HIDE_ON_MAP" then
		onMap[#onMap + 1] = questID
	end
end
table.sort(hidden)
table.sort(onMap)

-- Holidays: the quest lists and the dates, with Questie's classic corrections.
run("Database/Corrections/Holidays/QuestieEvent.lua")
local Event = modules.QuestieEvent
for _, f in ipairs({ "Brewfest", "ChildrensWeek", "DarkmoonFaire", "DayOfTheDead", "HallowsEnd", "HarvestFestival",
	"LoveIsInTheAir", "LunarFestival", "Midsummer", "Noblegarden", "PilgrimsBounty", "WinterVeil" }) do
	run("Database/Corrections/Holidays/quests/" .. f .. ".lua")
end
local dates = {}
for name, d in pairs(Event.eventDates) do
	dates[name] = d
end
for name, d in pairs(Event.eventDateCorrections.CLASSIC or {}) do
	dates[name] = d -- false: the event isn't in classic
end

local function q(s) return string.format("%q", s) end
local function dateRow(d)
	local sd, sm = strsplit("/", d.startDate)
	local ed, em = strsplit("/", d.endDate)
	return string.format("{ %d, %d, %d, %d, %d, %d, %d, %d }", tonumber(sm), tonumber(sd), d.startHour or 0,
		d.startMinute or 0, tonumber(em), tonumber(ed), d.endHour or 23, d.endMinute or 59)
end

-- The lists are written as packed text (base-36 gaps between sorted quest IDs) and unpacked on
-- first use: text this size costs the game far less to load and hold than a table literal of
-- thousands of entries, and most sessions never ask.
local function base36(n)
	local digits, s = "0123456789abcdefghijklmnopqrstuvwxyz", ""
	repeat
		local d = n % 36
		s = digits:sub(d + 1, d + 1) .. s
		n = (n - d) / 36
	until n == 0
	return s
end
local function packed(list)
	local parts, last = {}, 0
	for _, id in ipairs(list) do
		parts[#parts + 1] = base36(id - last)
		last = id
	end
	-- Lines of about 100 characters keep the file readable in diffs.
	local lines, line = {}, {}
	local width = 0
	for _, p in ipairs(parts) do
		line[#line + 1] = p
		width = width + #p + 1
		if width >= 100 then
			lines[#lines + 1] = table.concat(line, " ")
			line, width = {}, 0
		end
	end
	if #line > 0 then lines[#lines + 1] = table.concat(line, " ") end
	return "[[\n" .. table.concat(lines, "\n") .. "]]"
end

local out = {}
local function w(s) out[#out + 1] = s end
w("local _, ns = ...")
w("-- Generated by tools/gen_questhidden.lua from Questie's correction files, as Questie reads")
w("-- them on WoW Forever. Don't edit by hand: run the generator again after a Questie update.")
w("-- The quest lists are packed text (base-36 gaps between sorted quest IDs), unpacked into")
w("-- ns.QuestHidden the first time anything reads it.")
w("local gmatch, tonumber, setmetatable, rawget, ipairs = string.gmatch, tonumber, setmetatable, rawget, ipairs")
w("-- Quests that aren't in the game (Questie's blacklist).")
w("local HIDDEN = " .. packed(hidden))
w("-- Quests Questie keeps off the map (they're given some other way).")
w("local ON_MAP = " .. packed(onMap))
w("-- Holiday quests by holiday.")
local quests, eventCount = {}, 0
for _, e in ipairs(Event.eventQuests) do
	if not e[7] then
		quests[#quests + 1] = e
	end
end
table.sort(quests, function(a, b) return a[2] < b[2] end)
local seen, byHoliday, own = {}, {}, {}
for _, e in ipairs(quests) do
	if not seen[e[2]] then
		seen[e[2]] = true
		eventCount = eventCount + 1
		if e[3] and e[4] then
			own[#own + 1] = e
		else
			byHoliday[e[1]] = byHoliday[e[1]] or {}
			table.insert(byHoliday[e[1]], e[2])
		end
	end
end
local holidays = {}
for name in pairs(byHoliday) do holidays[#holidays + 1] = name end
table.sort(holidays)
w("local HOLIDAY_QUESTS = {")
for _, name in ipairs(holidays) do
	w("{ " .. q(name) .. ", " .. packed(byHoliday[name]) .. " },")
end
w("}")
w("local function fill(text, into, value)")
w("local id = 0")
w("for gap in gmatch(text, \"%w+\") do")
w("id = id + tonumber(gap, 36)")
w("into[id] = value")
w("end")
w("return into")
w("end")
w("local function build(data)")
w("data.hidden = fill(HIDDEN, {}, true)")
w("data.onMap = fill(ON_MAP, {}, true)")
w("-- Holidays: { startMonth, startDay, startHour, startMinute, endMonth, endDay, endHour, endMinute },")
w("-- or false when the holiday isn't in classic. Darkmoon Faire is worked out from the calendar.")
w("data.events = {")
local names = {}
for name in pairs(dates) do names[#names + 1] = name end
table.sort(names)
for _, name in ipairs(names) do
	local d = dates[name]
	w("[" .. q(name) .. "] = " .. (d and dateRow(d) or "false") .. ",")
end
w("}")
w("-- The Lunar Festival moves every year: by two-digit year.")
w("data.lunar = {")
local years = {}
for year in pairs(Event.lunarFestival.DEFAULT or {}) do years[#years + 1] = year end
table.sort(years)
for _, year in ipairs(years) do
	w("[" .. q(year) .. "] = " .. dateRow(Event.lunarFestival.DEFAULT[year]) .. ",")
end
w("}")
w("-- Holiday quests: [questID] = holiday, or { holiday, startMonth, startDay, endMonth, endDay } for")
w("-- the ones Questie gives their own days within the holiday.")
w("local quests = {")
for _, e in ipairs(own) do
	local sd, sm = strsplit("/", e[3])
	local ed, em = strsplit("/", e[4])
	w(string.format("[%d] = { %s, %d, %d, %d, %d },", e[2], q(e[1]), tonumber(sm), tonumber(sd), tonumber(em), tonumber(ed)))
end
w("}")
w("for _, entry in ipairs(HOLIDAY_QUESTS) do")
w("fill(entry[2], quests, entry[1])")
w("end")
w("data.quests = quests")
w("end")
w("-- Unpacked on first read; the packed text is dropped then.")
w("ns.QuestHidden = setmetatable({}, { __index = function(data, key)")
w("setmetatable(data, nil)")
w("build(data)")
w("build, HIDDEN, ON_MAP, HOLIDAY_QUESTS = nil, nil, nil, nil")
w("return rawget(data, key)")
w("end })")

local target = addons .. "/MyForeverSuite/Lib/Generated/QuestHidden.lua"
local f = assert(io.open(target, "wb"))
f:write(table.concat(out, "\n"), "\n")
f:close()
print(("Forever fixes %d (%d blacklisted by Questie, kept)"):format(foreverCount, kept))
print(("hidden %d, off the map %d, holidays %d, holiday quests %d, lunar years %d -> %s"):format(#hidden, #onMap,
	#names, eventCount, #years, target))
