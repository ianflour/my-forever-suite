local _, ns = ... local addonName = "MyForeverSuite"
local _G, ipairs, pairs, next, type, pcall, sort, lower, find, format =
_G, ipairs, pairs, next, type, pcall, table.sort, string.lower, string.find, string.format
local C_AddOns, UnitGUID, CreateFrame, CreateTreeDataProvider, geterrorhandler =
C_AddOns, UnitGUID, CreateFrame, CreateTreeDataProvider, geterrorhandler
local L = ns.L
local module = ns.NewModule("AddOnsList", L.ADDONSLIST_DESC, {
enabled = false,
enabledFirst = true,
ungroup = false,
notes = true,
showSets = false,
chat = true,
sets = {},
})
module.title = L.ADDONSLIST_TITLE
module.category = "system"
local chat = ns.ChatOption(L.ADDONSLIST_CHAT_DESC)
chat.requires = "showSets"
chat.added = "1.2.0"
module.options = {
{ key = "enabledFirst", name = L.ADDONSLIST_ENABLEDFIRST, description = L.ADDONSLIST_ENABLEDFIRST_DESC },
{ key = "ungroup", name = L.ADDONSLIST_UNGROUP, description = L.ADDONSLIST_UNGROUP_DESC },
{ key = "notes", name = L.ADDONSLIST_NOTES, description = L.ADDONSLIST_NOTES_DESC },
{ key = "showSets", name = L.ADDONSLIST_SETS, description = L.ADDONSLIST_SETS_DESC, added = "0.9.0" },
chat,
}
local ADDON = "Blizzard_AddOnList"
local busy = false
local function plain(text)
return lower(ns.Text.Plain(text or ""))
end
local function addList()
local list = _G.AddonList
if type(list) == "table" and list.ScrollBox and list.SearchBox and list.ScrollBox.SetDataProvider then
return list
end
end
local function selectedCharacter(list)
local dropdown = list and list.Dropdown
if dropdown and dropdown.CollectSelectionData then
local ok, _, _, selections = pcall(dropdown.CollectSelectionData, dropdown)
local selected = ok and type(selections) == "table" and selections[1]
if selected and selected.GetData then
local data = selected:GetData()
if type(data) == "string" and find(data, "^Player%-") then
return data
end
return nil
end
end
return UnitGUID("player")
end
local function readAddOn(index, character)
local name, title, notes = C_AddOns.GetAddOnInfo(index)
local group = C_AddOns.GetAddOnMetadata(index, "Group")
local state = C_AddOns.GetAddOnEnableState(index, character)
local _, reason = C_AddOns.IsAddOnLoadable(index, character)
local none = Enum and Enum.AddOnEnableState and Enum.AddOnEnableState.None or 0
return {
index = index,
name = name,
group = group,
key = plain(title ~= "" and title or name),
text = plain(title or name),
notes = plain(notes),
disabled = state <= none or reason == "DEP_DISABLED",
}
end
local function byKey(a, b)
if a.key ~= b.key then
return a.key < b.key
end
return a.index < b.index
end
local function matches(info, filter, withNotes)
if filter == "" then
return true
end
if find(info.text, filter, 1, true) or find(plain(info.name), filter, 1, true) then
return true
end
if info.group and find(plain(info.group), filter, 1, true) then
return true
end
return withNotes and find(info.notes, filter, 1, true) ~= nil
end
local function build(list)
local db = module.db
local character = selectedCharacter(list)
local filter = plain(list.SearchBox:GetText())
local infos, byName = {}, {}
for index = 1, C_AddOns.GetNumAddOns() do
local info = readAddOn(index, character)
infos[#infos + 1] = info
byName[info.name] = info
end
local roots, children = {}, {}
for _, info in ipairs(infos) do
local parent = info.group and info.group ~= info.name and byName[info.group]
if parent and not (db.ungroup and info.disabled) then
children[parent] = children[parent] or {}
children[parent][#children[parent] + 1] = info
else
roots[#roots + 1] = info
end
end
local shown, hidden = {}, {}
for _, root in ipairs(roots) do
local kids = children[root]
local rootMatch = matches(root, filter, db.notes)
local keep
if kids then
keep = {}
for _, kid in ipairs(kids) do
if rootMatch or matches(kid, filter, db.notes) then
keep[#keep + 1] = kid
end
end
sort(keep, byKey)
end
if rootMatch or (keep and #keep > 0) then
root.keep = keep
local bucket = db.enabledFirst and root.disabled and hidden or shown
bucket[#bucket + 1] = root
end
end
sort(shown, byKey)
sort(hidden, byKey)
local provider = CreateTreeDataProvider()
local function insert(root)
local node = provider:Insert({ addonIndex = root.index })
if root.keep then
for _, kid in ipairs(root.keep) do
node:Insert({ addonIndex = kid.index })
end
end
end
for _, root in ipairs(shown) do
insert(root)
end
for _, root in ipairs(hidden) do
insert(root)
end
return provider
end
local function rebuild()
local list = addList()
if busy or not list or not list:IsShown() or not (C_AddOns and CreateTreeDataProvider) then
return
end
busy = true
local ok, provider = pcall(build, list)
if ok then
list.ScrollBox:SetDataProvider(provider, ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
else
geterrorhandler()(provider)
end
busy = false
end
local setsDropdown
local function isOn(index, character)
local none = Enum and Enum.AddOnEnableState and Enum.AddOnEnableState.None or 0
return C_AddOns.GetAddOnEnableState(index, character) > none
end
local function refreshList()
if type(_G.AddonList_Update) == "function" then
_G.AddonList_Update()
end
end
local function saveSet(name)
local character = selectedCharacter(addList())
local set = {}
for index = 1, C_AddOns.GetNumAddOns() do
if isOn(index, character) then
set[(C_AddOns.GetAddOnInfo(index))] = true
end
end
module.db.sets[name] = set
module:Print(format(L.ADDONSLIST_SETS_SAVED, name))
end
local function applySet(name)
local set = module.db.sets[name]
if not set then
return
end
local character = selectedCharacter(addList())
local installed = {}
for index = 1, C_AddOns.GetNumAddOns() do
local addon = C_AddOns.GetAddOnInfo(index)
installed[addon] = true
if set[addon] or addon == addonName or addon:match("^" .. addonName .. "_") then
C_AddOns.EnableAddOn(index, character)
else
C_AddOns.DisableAddOn(index, character)
end
end
local missing = 0
for addon in pairs(set) do
if not installed[addon] then
missing = missing + 1
end
end
refreshList()
if missing > 0 then
module:Print(format(L.ADDONSLIST_SETS_MISSING, name, missing))
end
end
local function promptSave()
ns.PromptName("ADDONSLIST_SETS_SAVE", L.ADDONSLIST_SETS_SAVE_PROMPT, "", function(name)
if module.db.sets[name] then
ns.Confirm("ADDONSLIST_SETS_REPLACE", L.ADDONSLIST_SETS_REPLACE_CONFIRM, function()
saveSet(name)
end, name)
else
saveSet(name)
end
end)
end
local function deleteSet(name)
ns.Confirm("ADDONSLIST_SETS_DELETE", L.ADDONSLIST_SETS_DELETE_CONFIRM, function()
module.db.sets[name] = nil
end, name)
end
local function setNames()
local names = {}
for name in pairs(module.db.sets) do
names[#names + 1] = name
end
sort(names, function(a, b)
return lower(a) < lower(b)
end)
return names
end
local function setupSetsMenu(_, root)
local names = setNames()
if #names == 0 then
root:CreateTitle(L.ADDONSLIST_SETS_NONE)
end
for _, name in ipairs(names) do
root:CreateButton(name, applySet, name)
end
root:CreateDivider()
root:CreateButton(L.ADDONSLIST_SETS_SAVE, promptSave)
if next(module.db.sets) then
local delete = root:CreateButton(L.ADDONSLIST_SETS_DELETE)
for _, name in ipairs(names) do
delete:CreateButton(name, deleteSet, name)
end
end
end
local function updateSets()
local list = addList()
local want = module.enabled and module.db.showSets and list
if want and not setsDropdown and WowStyle1DropdownMixin and list.DisableAllButton then
setsDropdown = CreateFrame("DropdownButton", nil, list, "WowStyle1DropdownTemplate")
setsDropdown:SetWidth(130)
setsDropdown:SetPoint("LEFT", list.DisableAllButton, "RIGHT", 8, 0)
setsDropdown:SetDefaultText(L.ADDONSLIST_SETS_BUTTON)
ns.Menus.SetupDropdown(setsDropdown, setupSetsMenu)
end
if setsDropdown then
setsDropdown:SetShown(want and true or false)
end
end
local function start()
local list = addList()
if not list then
return
end
module:Hook("AddonList_Update", rebuild)
module:HookScript(list.SearchBox, "OnTextChanged", rebuild)
module:HookScript(list, "OnShow", rebuild)
updateSets()
rebuild()
end
function module:OnEnable()
ns.AddOns.WhenLoaded(ADDON, start)
end
function module:OnDisable()
ns.AddOns.Cancel(ADDON, start)
updateSets()
if addList() then
refreshList()
end
end
function module:OnOptionChanged(key)
if not self.enabled then
return
end
if key == "showSets" then
updateSets()
else
rebuild()
end
end
