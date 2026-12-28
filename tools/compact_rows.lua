-- Rewrites tables of a generated data file so that each row is one string, read into a table only when
-- the module looks it up. A Lua table per row (and per list inside a row) costs several times the memory
-- of the same numbers in a string, and the file loads faster. Rows look like
--   internal.spells = {
--   [2149]={165,1,2302,40,55,70,S[1],{2,3}},
--   }
-- (numbers, quoted texts, number lists, shared lists S[n] from share_lists.lua; a row can be one list too) and become
--   internal.spells, internal.spellsEach = Rows({
--   [2149]="165\t1\t2302\t40\t55\t70\t{\t{2,3",
--   })
-- `internal.spells[id]` works as before (rows read on demand, kept until garbage collected); module code
-- must use `internal.spellsEach()` instead of `pairs(internal.spells)` (`spellsEach(true)` gives the strings).
-- Rows are read-only and kept in a weak table: don't use them as table keys or store fields on them.
-- Usage: luajit compact_rows.lua <file> <table> [<table> ...]   (or: dofile("compact_rows.lua")(path, tables))
local format, concat = string.format, table.concat

-- The reader written into the data file (no indentation: suite style).
local RUNTIME = [[
-- Rows are strings, read into a table the first time they're used: fields are tab-separated, "{" starts a
-- number list, "'" a text, anything else is a number; a row that starts with "=" is a Lua table. X, XEach = Rows(t): X[id] reads a row, XEach() walks them
-- (XEach(true) gives the strings: for loops that only need the first number, without reading every row).
local Rows
do
local byte, sub, gmatch, tonumber, next, setmetatable = string.byte, string.sub, string.gmatch, tonumber, next, setmetatable
local loadstring, setfenv = loadstring, setfenv
local EMPTY = {}
local function read(s)
if byte(s, 1) == 61 then
return setfenv(loadstring("return " .. sub(s, 2)), EMPTY)()
end
local row, n = {}, 0
for field in gmatch(s .. "\t", "([^\t]*)\t") do
n = n + 1
local c = byte(field, 1)
if c == 123 then
if #field == 1 then
row[n] = EMPTY
else
local list, m = {}, 0
for v in gmatch(field, "[^{,]+") do
m = m + 1
list[m] = tonumber(v)
end
row[n] = list
end
elseif c == 39 then
row[n] = sub(field, 2)
elseif c then
row[n] = tonumber(field)
end
end
return row
end
function Rows(raw)
local rows = setmetatable({}, { __mode = "v", __index = function(t, id)
local s = raw[id]
if s then
local row = read(s)
t[id] = row
return row
end
end })
return rows, function(plain)
local id
return function()
id = next(raw, id)
if id ~= nil then
return id, plain and raw[id] or rows[id]
end
end
end
end
end
]]

local function encodeValue(v, where)
  local t = type(v)
  if t == "number" then
    return v == math.floor(v) and format("%d", v) or tostring(v)
  elseif t == "string" then
    assert(not v:find("[\t\n]"), where .. ": text with a tab or newline")
    return "'" .. v
  elseif t == "table" then
    local parts = {}
    for i, x in ipairs(v) do
      assert(type(x) == "number", where .. ": a list holds something other than numbers")
      parts[i] = x == math.floor(x) and format("%d", x) or tostring(x)
    end
    local keys = 0
    for _ in pairs(v) do keys = keys + 1 end
    assert(keys == #parts, where .. ": list with holes or named fields")
    return "{" .. concat(parts, ",")
  end
  error(where .. ": can't store a " .. t)
end

local function encodeRow(row, where)
  local n = 0
  for k in pairs(row) do
    assert(type(k) == "number", where .. ": row with named fields")
    if k > n then n = k end
  end
  local parts = {}
  for i = 1, n do
    parts[i] = row[i] == nil and "" or encodeValue(row[i], where)
  end
  return concat(parts, "\t")
end

-- A Lua string literal that keeps tabs as they are (shorter than %q's "\9").
local function quote(s)
  assert(not s:find("[%z\1-\8\10-\31]"), "control character in " .. s)
  return (s:gsub('[\\"]', "\\%0"))
end

-- Rows with named fields or lists of lists: "=" and the row as a Lua table constructor.
local function serialize(v)
  local t = type(v)
  if t == "number" then
    return v == math.floor(v) and format("%d", v) or tostring(v)
  elseif t == "string" then
    assert(not v:find("\n"), "text with a newline")
    return format("%q", v)
  elseif t == "boolean" then
    return tostring(v)
  end
  assert(t == "table", "can't store a " .. t)
  local parts, n = {}, #v
  for i = 1, n do parts[i] = serialize(v[i]) end
  local named = {}
  for k in pairs(v) do
    if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then named[#named + 1] = k end
  end
  table.sort(named, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  for _, k in ipairs(named) do
    local key = type(k) == "string" and k:match("^[%a_][%w_]*$") and k or "[" .. serialize(k) .. "]"
    parts[#parts + 1] = key .. "=" .. serialize(v[k])
  end
  return "{" .. concat(parts, ",") .. "}"
end

local function compact(path, names)
  local fh = assert(io.open(path, "rb"))
  local text = fh:read("*a")
  fh:close()
  assert(not text:find("\nlocal Rows\n", 1, true), path .. ": already compacted")
  local eol = text:find("\r\n", 1, true) and "\r\n" or "\n"
  local lines = {}
  for line in (text:gsub("\r\n", "\n")):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
  -- shared lists from share_lists.lua, if any
  local S = {}
  local sFirst, sLast
  for i, line in ipairs(lines) do
    if line == "local S = {" then
      sFirst = i
      for j = i + 1, #lines do
        if lines[j] == "}" then sLast = j break end
      end
      S = assert(loadstring("return {" .. concat(lines, "\n", i + 1, sLast - 1) .. "}"))()
      break
    end
  end
  local env = setmetatable({ S = S }, { __index = function(_, k) error("unknown name " .. k) end })
  local saved, rowsTotal = 0, 0
  for _, name in ipairs(names) do
    local head = name .. " = {"
    local first
    for i, line in ipairs(lines) do
      if line == head then first = i break end
    end
    assert(first, path .. ": no line `" .. head .. "`")
    lines[first] = format("%s, %sEach = Rows({", name, name)
    local i = first + 1
    while lines[i] ~= "}" do
      local line = lines[i]
      local id, body = line:match('^%s*%[(%-?%d+)%]%s*=%s*([{S].-),?%s*$')
      if not id then id, body = line:match('^%s*%[("[^"]*")%]%s*=%s*([{S].-),?%s*$') end
      assert(id, path .. ":" .. i .. ": not a one-line row: " .. line:sub(1, 80))
      local fn = assert(loadstring("return " .. body))
      setfenv(fn, env)
      local row = fn()
      local ok, text = pcall(encodeRow, row, path .. ":" .. i)
      if not ok then text = "=" .. serialize(row) end
      local encoded = format('[%s]="%s",', id, quote(text))
      saved = saved + #line - #encoded
      rowsTotal = rowsTotal + 1
      lines[i] = encoded
      i = i + 1
      assert(lines[i], path .. ": " .. name .. " never ends")
    end
    lines[i] = "})"
  end
  -- drop the shared lists when nothing uses them any more
  if sFirst then
    local used = false
    for i, line in ipairs(lines) do
      if (i < sFirst - 1 or i > sLast) and line:find("S%[%d+%]") then used = true break end
    end
    if not used then
      local keep = {}
      for i, line in ipairs(lines) do
        if i < sFirst - 1 or i > sLast or (i == sFirst - 1 and not line:find("shared table", 1, true)) then
          keep[#keep + 1] = line
        end
      end
      lines = keep
    end
  end
  -- the reader goes right after the `local _, ns = ...` line
  local out = {}
  local placed = false
  for _, line in ipairs(lines) do
    out[#out + 1] = line
    if not placed and line == "local _, ns = ..." then
      out[#out + 1] = (RUNTIME:gsub("\n$", ""))
      placed = true
    end
  end
  assert(placed, path .. ": no `local _, ns = ...` line")
  local result = concat(out, "\n") .. "\n"
  if eol ~= "\n" then result = result:gsub("\n", eol) end
  fh = assert(io.open(path, "wb"))
  fh:write(result)
  fh:close()
  print(("%s: %d rows in %d tables are strings now (%d bytes smaller)"):format(path, rowsTotal, #names, #text - #result))
end

if arg and arg[0] and arg[0]:find("compact_rows") then
  local names = {}
  for i = 2, #arg do names[#names + 1] = arg[i] end
  compact(arg[1], names)
end
return compact
