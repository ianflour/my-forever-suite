local _, ns = ...
local C_TooltipInfo, C_TradeSkillUI, UnitClass = C_TooltipInfo, C_TradeSkillUI, UnitClass
local L = ns.L
local module = ns.NewModule("ComprehendScrolls", L.COMPREHENDSCROLLS_DESC, {
enabled = false,
})
module.title = L.COMPREHENDSCROLLS_TITLE
module.category = "automation"
module.added = "0.9.0"
module.notice = {
{ text = L.COMPREHENDSCROLLS_NOTICE, description = L.COMPREHENDSCROLLS_NOTICE_DESC },
ns.Gamepad.LimitedNotice(),
}
local COMPREHEND_SCROLL = ns.GameData.Spell(1296017, "Comprehend Scroll")
local COMPREHENSION = 3012
local SCROLLS = ns.GameData.New("comprehendScrolls", ns.TableData and ns.TableData.comprehendScrolls or {},
{ kind = "item", label = "Comprehend Scrolls" })
local skillName
local checked = {}
function module:IsAvailable()
return ns.BagClicks.IsAvailable()
end
local function known()
local _, class = UnitClass("player")
return class == "MAGE"
end
local function nameFromSkillLine()
if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
local info = C_TradeSkillUI.GetProfessionInfoBySkillLineID(COMPREHENSION)
local name = info and info.professionName
if ns.IsText(name, true) then
return name
end
end
end
local overlays
local function readTooltip(itemID, bag, slot)
local data = C_TooltipInfo and C_TooltipInfo.GetBagItem and C_TooltipInfo.GetBagItem(bag, slot)
if not data then
return
end
checked[itemID] = true
local skill = ns.GameData.TooltipRequires(data)
if not skill then
return
end
if SCROLLS:Get(itemID) then
if skill ~= skillName then
skillName = skill
checked = { [itemID] = true }
overlays.refresh()
end
elseif skill == skillName then
SCROLLS:Learn(itemID, true)
end
end
local knows = false
local function match(itemID, bag, slot)
if not checked[itemID] then
skillName = skillName or nameFromSkillLine()
readTooltip(itemID, bag, slot)
end
return SCROLLS:Get(itemID)
end
local function click(overlay, _, bag, slot)
overlay:SetAttribute("type2", "spell")
overlay:SetAttribute("spell", COMPREHEND_SCROLL)
overlay:SetAttribute("target-bag", bag)
overlay:SetAttribute("target-slot", slot)
return true
end
overlays = ns.BagClicks.New(module, match, click, function()
return knows
end)
function module:OnEnable()
knows = known()
overlays:Enable()
end
function module:OnDisable()
overlays:Disable()
end
