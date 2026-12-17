local addonName, ns = ...
local ipairs, type = ipairs, type
local ESF = { onLoad = {}, commands = {}, modules = {} }
ns.ESF = ESF
local features = {}
local byName = {}
local current, section
function ESF:Store(spec)
if spec.perChar then
return MyForeverSuiteESCharDB
end
return MyForeverSuiteESDB
end
function ESF:Get(spec)
local db = self:Store(spec)
return db and db[spec.key]
end
function ESF:GetLocale()
return GetLocale()
end
function ESF:RefreshSettings()
if ns.RefreshSetting then
for _, m in ipairs(self.modules) do
ns.RefreshSetting(m.suite.name)
end
end
end
function ESF:OpenKeybindings()
local id = Settings and Settings.KEYBINDINGS_CATEGORY_ID
if id and ns.OpenSettingsCategory then
ns.OpenSettingsCategory(id)
end
end
local function changed(spec)
if spec.onChange then
ns.Call(spec.onChange, ESF:Get(spec))
end
end
function ESF:Module(spec)
if type(spec) == "string" then
current = byName[spec]
return current
end
local m = spec
m.kind, m.rows, m.byKey = "module", {}, {}
if m.default == nil then
m.default = false
end
local module = ns.NewModule(m.id, m.desc, { enabled = m.default })
module.title = m.name
module.category = m.category or "interface"
module.added = "1.11.0"
module.options = {}
m.suite = module
function m:IsOn()
return module.enabled and true or false
end
local function switch(on)
MyForeverSuiteESDB[m.key] = on
if m.onChange then
ns.Call(m.onChange, on)
end
for _, row in ipairs(m.rows) do
if row.key then
changed(row)
end
end
end
function module:OnEnable()
switch(true)
end
function module:OnDisable()
switch(false)
end
function module:OnOptionChanged(key)
local row = m.byKey[key]
if row then
changed(row)
end
end
byName[m.name] = m
self.modules[#self.modules + 1] = m
current, section = m, nil
return m
end
function ESF:Section(name)
section = name
return { kind = "section", name = name }
end
local function addRow(kind, spec)
spec.kind, spec.module = kind, current
local m = current
if not (m and spec.key) then
return spec
end
m.rows[#m.rows + 1] = spec
m.byKey[spec.key] = spec
features[#features + 1] = spec
local tooltip = spec.tooltip
local option = {
key = spec.key, name = spec.label, section = section,
description = type(tooltip) == "function" and tooltip() or tooltip,
get = function()
local value = ESF:Get(spec)
if value == nil then
return spec.default
end
return value
end,
set = function(value)
if value == nil then
value = spec.default
end
ESF:Store(spec)[spec.key] = value
end,
}
if kind == "dropdown" then
option.choices = {}
for i, o in ipairs(spec.options) do
option.choices[i] = { o[1], o[2] }
end
elseif kind == "slider" then
option.min, option.max, option.step, option.format = spec.min, spec.max, spec.step or 1, spec.format
end
local parent = spec.parent
if parent and parent.kind == "checkbox" and parent.key then
option.requires = parent.key
end
m.suite.defaults[spec.key] = spec.default
m.suite.options[#m.suite.options + 1] = option
return spec
end
function ESF:Checkbox(spec) return addRow("checkbox", spec) end
function ESF:Dropdown(spec) return addRow("dropdown", spec) end
function ESF:Slider(spec) return addRow("slider", spec) end
function ESF:Custom(spec) return addRow("custom", spec) end
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
if name ~= addonName then
return
end
self:UnregisterEvent("ADDON_LOADED")
MyForeverSuiteESDB = type(MyForeverSuiteESDB) == "table" and MyForeverSuiteESDB or {}
MyForeverSuiteESCharDB = type(MyForeverSuiteESCharDB) == "table" and MyForeverSuiteESCharDB or {}
for _, fn in ipairs(ESF.onLoad) do
ns.Call(fn)
end
for _, spec in ipairs(features) do
local db = ESF:Store(spec)
if db[spec.key] == nil then
db[spec.key] = spec.default
end
end
for _, spec in ipairs(features) do
changed(spec)
end
end)
SLASH_MYFOREVERSUITE_ES1 = "/mfses"
SlashCmdList.MYFOREVERSUITE_ES = function(msg)
local cmd, rest = strmatch(msg or "", "^%s*(%S+)%s*(.-)%s*$")
local fn = cmd and ESF.commands[strlower(cmd)]
if fn then
fn(rest)
return
end
local names = {}
for key in pairs(ESF.commands) do
names[#names + 1] = key
end
table.sort(names)
ns.Print("/mfses " .. table.concat(names, " | "))
end
