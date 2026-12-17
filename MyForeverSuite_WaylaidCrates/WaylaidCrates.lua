local _, ns = ...
local ipairs, type, tonumber, setmetatable = ipairs, type, tonumber, setmetatable
local _G = _G
local L = ns.L
local module = ns.NewModule("WaylaidCrates", L.WAYLAIDCRATES_DESC, { enabled = false })
module.title = L.WAYLAIDCRATES_TITLE
module.category = "items"
module.added = "0.9.0"
ns.Migrate(1, function(db)
local saved = db.modules or {}
local old = saved.ItemTooltips
if not (old and old.crates ~= nil) then
return
end
local db = saved.WaylaidCrates or {}
saved.WaylaidCrates = db
ns.MoveSettings(old, db, { costs = "crates" })
old.crates = nil
end)
module.internal = {}
local internal = module.internal
local USE = _G.ITEM_SPELL_TRIGGER_ONUSE or "Use:"
internal.LINES = "(.-)\r?\n"
local LINES = internal.LINES
function internal.PlainText(line)
local text = line.leftText
if type(text) == "string" and ns.IsReadable(text) then
return ns.Text.Plain(text)
end
end
function internal.BundleOf(part)
local count, name = part:match("^%s*%-%s*(%d+)%s+(.-)%s*$")
if count and name ~= "" then
return tonumber(count), name
end
end
function internal.HasBundle(text)
for part in (text .. "\n"):gmatch(LINES) do
if internal.BundleOf(part) then
return true
end
end
return false
end
function internal.InList(data, lineData)
local found, chain = false, false
for _, line in ipairs(data.lines or {}) do
local text = internal.PlainText(line) or ""
if not found and text:find(USE, 1, true) == 1 then
found, chain = true, true
elseif found then
chain = chain and internal.HasBundle(text)
end
if line == lineData then
return found and chain
end
end
return false
end
function internal.Bundles(data)
local bundles, found = {}, false
for _, line in ipairs(data.lines or {}) do
local text = internal.PlainText(line) or ""
if not found then
found = text:find(USE, 1, true) == 1
elseif not internal.HasBundle(text) then
break
end
if found then
for part in (text .. "\n"):gmatch(LINES) do
local count, name = internal.BundleOf(part)
if count then
bundles[#bundles + 1] = { count, name }
end
end
end
end
return bundles
end
local crates = {}
local byData = setmetatable({}, { __mode = "k" })
function internal.IsCrate(data)
local key = ns.IsText(data.hyperlink, true) and data.hyperlink or ns.ItemTooltip.ItemID(data)
if key and crates[key] then
return true
end
local known = byData[data]
if known == nil then
known = #internal.Bundles(data) > 0
byData[data] = known
if known and key then
crates[key] = true
end
end
return known
end
