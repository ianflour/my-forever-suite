-- Checks of Lib/Dock.lua: panels beside a game window and buttons under it never share a spot.
-- Usage: luajit test_dock.lua <AddOns folder>
local addons = arg[1]
local fails = 0
local function check(ok, what)
	print((ok and "ok   " or "FAIL ") .. what)
	if not ok then fails = fails + 1 end
end

local function frame(kind)
	local f = { shown = true, points = {}, hooks = {}, kind = kind or "Frame" }
	function f:IsShown() return self.shown end
	function f:ClearAllPoints() self.points = {} end
	function f:SetPoint(point, rel, relPoint, x, y) self.points[#self.points + 1] = { point, rel, relPoint, x, y } end
	function f:GetObjectType() return self.kind end
	function f:HookScript(event, fn)
		self.hooks[event] = self.hooks[event] or {}
		table.insert(self.hooks[event], fn)
	end
	function f:Show() self.shown = true; for _, fn in ipairs(self.hooks.OnShow or {}) do fn(self) end end
	function f:Hide() self.shown = false; for _, fn in ipairs(self.hooks.OnHide or {}) do fn(self) end end
	return f
end

local ns = {}
assert(loadfile(addons .. "/MyForeverSuite/Lib/Dock.lua"))("MyForeverSuite", ns)
local Dock = ns.Dock

local ah = frame()
local waylaid, sell = frame(), frame()
Dock.Side(ah, waylaid)
Dock.Side(ah, sell)
check(waylaid.points[1][2] == ah and waylaid.points[1][3] == "TOPRIGHT", "first panel right of the auction house")
check(sell.points[1][2] == waylaid, "second panel right of the first, not on top of it")
waylaid:Hide()
check(sell.points[1][2] == ah, "first panel closed: the second moves up to the auction house")
waylaid:Show()
check(sell.points[1][2] == waylaid, "first panel back: the second moves aside again")

local reopenA, reopenB, scan = frame("Button"), frame("Button"), frame("Button")
Dock.Below(ah, reopenA)
Dock.Below(ah, reopenB)
Dock.Below(ah, scan)
check(reopenA.points[1][1] == "TOPRIGHT" and reopenA.points[1][2] == ah and reopenA.points[1][3] == "BOTTOMRIGHT",
	"first button under the auction house's corner")
check(reopenB.points[1][2] == reopenA and reopenB.points[1][3] == "TOPLEFT", "second button left of the first")
check(scan.points[1][2] == reopenB, "third button left of the second")
reopenA:Hide()
check(reopenB.points[1][2] == ah, "first button hidden: the second takes the corner")
check(scan.points[1][2] == reopenB, "third button follows")
Dock.Side(ah, sell)
check(#sell.points > 0, "docking the same panel again is harmless")

print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
