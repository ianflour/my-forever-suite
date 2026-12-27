local _, ns = ...
local type, pcall = type, pcall
local issecretvalue, C_CurveUtil, UnitHealthPercent, Enum = issecretvalue, C_CurveUtil, UnitHealthPercent, Enum
local C_Secrets, C_UnitAuras = C_Secrets, C_UnitAuras
function ns.IsReadable(value)
return not (issecretvalue and issecretvalue(value))
end
function ns.IsText(value, nonEmpty)
if issecretvalue and issecretvalue(value) or type(value) ~= "string" then
return false
end
return not nonEmpty or value ~= ""
end
function ns.IsNumber(value)
return not (issecretvalue and issecretvalue(value)) and type(value) == "number"
end
function ns.IsTrue(value)
return not (issecretvalue and issecretvalue(value)) and not not value
end
function ns.IsTrueOrSecret(value)
return issecretvalue and issecretvalue(value) or not not value
end
function ns.AurasReadable()
local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
return not ns.IsTrueOrSecret(secret)
end
function ns.EachAura(unit, filter, fn)
local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
if not get then
return false
end
for i = 1, 40 do
local ok, aura = pcall(get, unit, i, filter)
if not (ok and aura) then
break
end
fn(aura)
end
return true
end
function ns.HealthStepCurve(hurt, full)
if not (C_CurveUtil and C_CurveUtil.CreateCurve and UnitHealthPercent) then
return nil
end
local curve = C_CurveUtil.CreateCurve()
if Enum.LuaCurveType and Enum.LuaCurveType.Step and curve.SetType then
curve:SetType(Enum.LuaCurveType.Step)
curve:AddPoint(0, hurt)
curve:AddPoint(1, full)
else
curve:AddPoint(0, hurt)
curve:AddPoint(0.99, hurt)
curve:AddPoint(1, full)
end
return curve
end
-- A table the game handed us that we may index and count: secret tables (C_LFGList in instances)
-- error on # and ipairs. canaccesstable or issecrettable, whichever the client has; neither = readable.
-- Looked up on each call (rawget: no global lookups through metatables).
function ns.IsTable(value)
if type(value) ~= "table" or issecretvalue and issecretvalue(value) then
return false
end
local canAccess, isSecret = rawget(_G, "canaccesstable"), rawget(_G, "issecrettable")
if canAccess then
local ok, yes = pcall(canAccess, value)
return ok and yes == true
elseif isSecret then
local ok, yes = pcall(isSecret, value)
return ok and yes == false
end
return true
end
