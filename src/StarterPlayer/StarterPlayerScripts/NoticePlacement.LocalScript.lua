local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local NOTICES = {
	SellShopGui = "Toast",
	ShopGui = "Note",
	TrailShopGui = "Toast",
	PetIndexGui = "Toast",
	BaitShopGui = "Toast",
	FuseMachineGui = "Note",
	TradePanel = "Notice",
	MenuTiles = "Note",
	RewardNotice = "Note",
	NestNotice = "Note",
	UpgradeNotice = "Note",
}
local GAP = 12
local MARGIN = 8

local windows = {}

local function shown(o)
	while o and o ~= playerGui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return o == playerGui
end

local function bounds()
	local top, bottom
	for window in pairs(windows) do
		if window.Parent and shown(window) then
			local parts = { window }
			for _, c in ipairs(window:GetChildren()) do
				if c:IsA("GuiObject") and c.Visible then table.insert(parts, c) end
			end
			local head = window:FindFirstChild("Header")
			local face = head and head:FindFirstChild("SkinFace", true)
			if face then table.insert(parts, face) end
			for _, o in ipairs(parts) do
				local y, h = o.AbsolutePosition.Y, o.AbsoluteSize.Y
				if h > 0 then
					top = top and math.min(top, y) or y
					bottom = bottom and math.max(bottom, y + h) or (y + h)
				end
			end
		end
	end
	return top, bottom
end

local function place(label, home)
	local top, bottom = bounds()
	if not top then
		label.Position = home
		return
	end
	local sg = label:FindFirstAncestorWhichIsA("ScreenGui")
	if not sg then return end
	local origin = sg.AbsolutePosition.Y
	local screenTop = origin
	local screenBottom = origin + sg.AbsoluteSize.Y
	local h = label.AbsoluteSize.Y
	local centre
	if bottom + GAP + h + MARGIN <= screenBottom then
		centre = bottom + GAP + h / 2
	elseif top - GAP - h - MARGIN >= screenTop then
		centre = top - GAP - h / 2
	else
		centre = bottom - GAP - h / 2
	end
	local y = centre - h / 2 + label.AnchorPoint.Y * h - origin
	label.Position = UDim2.new(home.X.Scale, home.X.Offset, 0, math.floor(y + 0.5))
end

local function watchNotice(label)
	local home = label.Position
	local running = false
	local function follow()
		if running then return end
		running = true
		task.spawn(function()
			while label.Parent and label.Visible do
				place(label, home)
				task.wait(0.15)
			end
			label.Position = home
			running = false
		end)
	end
	label:GetPropertyChangedSignal("Visible"):Connect(function()
		if label.Visible then follow() end
	end)
	if label.Visible then follow() end
end

local function scan(sg)
	if not sg:IsA("ScreenGui") then return end
	local name = NOTICES[sg.Name]
	local label = name and sg:FindFirstChild(name)
	if label and label:IsA("GuiObject") then watchNotice(label) end
	local bag = sg.Name == "PetBag" and sg:FindFirstChild("Panel")
	if bag then windows[bag] = true end
	for _, d in ipairs(sg:GetDescendants()) do
		if d:IsA("GuiObject") and d:GetAttribute("SkinWindow") then windows[d] = true end
	end
	sg.DescendantAdded:Connect(function(d)
		if d:IsA("GuiObject") and d:GetAttribute("SkinWindow") then windows[d] = true end
	end)
end

for _, sg in ipairs(playerGui:GetChildren()) do
	scan(sg)
end
playerGui.ChildAdded:Connect(scan)
