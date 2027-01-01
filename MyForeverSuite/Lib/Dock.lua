local _, ns = ...
-- Panels and buttons docked to a game window (the auction house, the profession window...): the
-- panels line up side by side to its right, the buttons in a row under its bottom right corner,
-- in the order they were docked. When one shows or hides the others move up, so two modules
-- never draw on the same spot.
local ipairs = ipairs
local Dock = {}
ns.Dock = Dock
local GAP = 2
local hosts = {}
-- Other addons' panels that sit at a host's right edge by themselves: ours line up after them while they show.
local FOREIGN = {
	MailFrame = { "BankDistroMailPanel" },
}
Dock.FOREIGN = FOREIGN
local hooked = {}
local layout
local function entry(host)
	local list = hosts[host]
	if not list then
		list = { side = {}, below = {} }
		hosts[host] = list
	end
	return list
end
function layout(host)
	local list = hosts[host]
	if not list then
		return
	end
	local anchor = host
	local name = host.GetName and host:GetName()
	for _, other in ipairs(name and FOREIGN[name] or {}) do
		local frame = _G[other]
		if frame and frame.IsShown then
			if not hooked[frame] then
				hooked[frame] = true
				local function moved()
					layout(host)
				end
				frame:HookScript("OnShow", moved)
				frame:HookScript("OnHide", moved)
			end
			if frame:IsShown() then
				anchor = frame
			end
		end
	end
	for _, frame in ipairs(list.side) do
		if frame:IsShown() then
			frame:ClearAllPoints()
			frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", GAP, frame.dockTop or 0)
			frame:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", GAP,
				frame.dockBottom or 0)
			anchor = frame
		end
	end
	local right = host
	local first = true
	for _, button in ipairs(list.below) do
		if button:IsShown() then
			button:ClearAllPoints()
			if first then
				button:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", 0, -GAP)
			else
				button:SetPoint("TOPRIGHT", right, "TOPLEFT", -GAP, 0)
			end
			right, first = button, false
		end
	end
end
Dock.Layout = layout
local function watch(host, frame)
	local function moved()
		layout(host)
	end
	frame:HookScript("OnShow", moved)
	frame:HookScript("OnHide", moved)
	if frame.HookScript and frame:GetObjectType() ~= "Button" then
		frame:HookScript("OnSizeChanged", moved)
	end
end
-- A full-height panel to the right of host (and of the panels docked before it). top and bottom
-- move its top and bottom edge (negative top: lower).
function Dock.Side(host, frame, top, bottom)
	local list = entry(host)
	for _, each in ipairs(list.side) do
		if each == frame then
			layout(host)
			return
		end
	end
	frame.dockTop, frame.dockBottom = top, bottom
	list.side[#list.side + 1] = frame
	watch(host, frame)
	layout(host)
end
-- A button in the row under host's bottom right corner.
function Dock.Below(host, button)
	local list = entry(host)
	for _, each in ipairs(list.below) do
		if each == button then
			layout(host)
			return
		end
	end
	list.below[#list.below + 1] = button
	watch(host, button)
	layout(host)
end
