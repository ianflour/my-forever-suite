local _, ns = ... local ADDON = "MyForeverSuite"
local ESF = ns.ESF
local enabled = false
local loaded = false
local FIRST_BAG = 0
local LAST_BAG = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
local frames = {}
local waiting = false
-- Our own notes about Blizzard's bag buttons and frames, kept off them (fields on them taint).
local posOf = setmetatable({}, { __mode = "k" })
local touched = setmetatable({}, { __mode = "k" })
local function BagOf(button)
if button.GetBagID then return button:GetBagID() end
local parent = button:GetParent()
return parent and parent:GetID()
end
local function Buttons(frame)
local list = {}
if frame.EnumerateValidItems then
for _, b in frame:EnumerateValidItems() do list[#list + 1] = b end
else
local name = frame:GetName()
for i = 1, frame.size or 0 do
local b = name and _G[name .. "Item" .. i]
if b then list[#list + 1] = b end
end
end
return list
end
local function Blocked(list)
if not InCombatLockdown() then return false end
for _, b in ipairs(list) do
if b:IsProtected() then return true end
end
return false
end
local function Round(v) return math.floor(v + 0.5) end
local function Arrange(frame)
if not frame:IsShown() then return end
if not enabled and not touched[frame] then return end
local list = Buttons(frame)
if Blocked(list) then waiting = true return end
local fl, ft = frame:GetLeft(), frame:GetTop()
if not (fl and ft) then return end
local byBag = {}
for _, b in ipairs(list) do
local bag = BagOf(b)
if bag and bag >= FIRST_BAG and bag <= LAST_BAG then
local l, t = b:GetLeft(), b:GetTop()
if not (l and t) then return end
posOf[b] = { l - fl, t - ft }
byBag[bag] = byBag[bag] or {}
table.insert(byBag[bag], b)
end
end
for _, buttons in pairs(byBag) do
local positions = {}
for i, b in ipairs(buttons) do positions[i] = posOf[b] end
table.sort(positions, function(a, c)
local ya, yc = Round(a[2]), Round(c[2])
if ya ~= yc then return ya > yc end
return a[1] < c[1]
end)
table.sort(buttons, function(a, c) return a:GetID() < c:GetID() end)
local n = #buttons
for i, b in ipairs(buttons) do
local pos = positions[enabled and (n - i + 1) or i]
local cur = posOf[b]
if math.abs(cur[1] - pos[1]) > 0.5 or math.abs(cur[2] - pos[2]) > 0.5 then
b:ClearAllPoints()
b:SetPoint("TOPLEFT", frame, "TOPLEFT", pos[1], pos[2])
end
end
end
touched[frame] = enabled or nil
end
local function ArrangeAll()
for frame in pairs(frames) do Arrange(frame) end
end
local function ArrangeSoon(frame)
C_Timer.After(0, function() Arrange(frame) end)
end
local function OnLayout(frame)
if not frame or not frames[frame] then return end
Arrange(frame)
ArrangeSoon(frame)
end
local function HookFrame(frame)
if not frame or frames[frame] then return end
frames[frame] = true
if frame.UpdateItemLayout then
hooksecurefunc(frame, "UpdateItemLayout", OnLayout)
end
frame:HookScript("OnShow", ArrangeSoon)
end
HookFrame(ContainerFrameCombinedBags)
for i = 1, NUM_CONTAINER_FRAMES or 13 do HookFrame(_G["ContainerFrame" .. i]) end
if ContainerFrame_GenerateFrame then
hooksecurefunc("ContainerFrame_GenerateFrame", OnLayout)
end
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent", function(_, event)
if event == "PLAYER_REGEN_ENABLED" then
if not waiting then return end
waiting = false
end
C_Timer.After(0, ArrangeAll)
end)
local function SetInsert(on)
if C_Container and C_Container.SetInsertItemsLeftToRight then
C_Container.SetInsertItemsLeftToRight(on)
end
end
local mod = ESF:Module("Bag Options")
ESF:Checkbox({
key = "newItemsBottom", label = "New Items at the Bottom", default = false,
tooltip = "New items go into your last bag first, and the slots inside every bag are shown in reverse, so new items appear at the bottom.",
onChange = function(value)
local on = value and mod:IsOn()
if value or loaded then SetInsert(on) end
enabled = on
ArrangeAll()
loaded = true
end,
})
