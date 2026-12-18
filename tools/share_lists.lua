-- Rewrites a generated data file so that identical number lists are one shared table.
-- Generated data repeats the same lists thousands of times ({} above all, and the same vendor
-- lists for every recipe a vendor sells); each copy is its own table in game memory.
-- The lists must be read-only: the module code must never change them.
-- Usage: luajit share_lists.lua <file> [<file> ...]   (or: dofile("share_lists.lua")(path))
local PATTERN = "{[%d,%.%- ]*}"

local function share(path)
	local fh = assert(io.open(path, "rb"))
	local text = fh:read("*a")
	fh:close()
	if text:find("\nlocal S = {", 1, true) then
		return print(path .. ": lists already shared")
	end
	local count, seen = {}, 0
	for list in text:gmatch(PATTERN) do
		count[list] = (count[list] or 0) + 1
		seen = seen + 1
	end
	-- a list seen once stays where it is; every repeated one goes into S
	local order = {}
	for list, n in pairs(count) do
		if n > 1 then order[#order + 1] = list end
	end
	table.sort(order, function(a, b) return count[a] > count[b] or (count[a] == count[b] and a < b) end)
	if #order == 0 then return print(path .. ": nothing repeated") end
	local index, pool = {}, {}
	for i, list in ipairs(order) do
		index[list] = i
		pool[i] = list
	end
	local replaced = 0
	local body = text:gsub(PATTERN, function(list)
		local i = index[list]
		if not i then return nil end
		replaced = replaced + 1
		return "S[" .. i .. "]"
	end)
	-- the pool goes right after the `local _, ns = ...` line, so every table below can use it
	local header = "-- Lists used more than once are one shared table: S[n]. Read-only.\nlocal S = {\n"
		.. table.concat(pool, ",\n") .. ",\n}\n"
	local at = body:find("local _, ns = ...", 1, true)
	assert(at, path .. ": no `local _, ns = ...` line")
	local lineEnd = body:find("\n", at, true)
	body = body:sub(1, lineEnd) .. header .. body:sub(lineEnd + 1)
	fh = assert(io.open(path, "wb"))
	fh:write(body)
	fh:close()
	print(("%s: %d lists, %d shared tables now stand for %d of them"):format(path, seen, #pool, replaced))
end

if arg and arg[0] and arg[0]:find("share_lists") then
	for i = 1, #arg do share(arg[i]) end
end
return share
