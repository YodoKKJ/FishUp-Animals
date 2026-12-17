local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local PARTS = {
	{ "MenuTiles", "LeftStack", Vector2.new(1, 0), -1 },
	{ "MenuTiles", "Stats", Vector2.new(1, 0), -1 },
	{ "MenuTiles", "RightTiles", Vector2.new(-1, 0), 1 },
	{ "GameHUD", "Boosts", Vector2.new(-1, 0), 1 },
	{ "GameTopbar", "Topbar", Vector2.new(0, 1) },
}
local INFO = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PAD = 8

local home = {}
local homeX = {}
local pushed = {}
local tweens = {}
local guards = {}
local hidden = false

local function find(p)
	local gui = playerGui:FindFirstChild(p[1])
	return gui and gui:FindFirstChild(p[2])
end

local function clamp01(v)
	return Vector2.new(math.clamp(v.X, 0, 1), math.clamp(v.Y, 0, 1))
end

local function pushedX(o, side)
	local gui = o:FindFirstAncestorOfClass("ScreenGui")
	local cam = workspace.CurrentCamera
	if not gui or not cam then return nil end
	local base = gui.AbsolutePosition.X + gui.AbsoluteSize.X * o.Position.X.Scale
	if side < 0 then
		return math.floor(-PAD - base)
	end
	return math.ceil(cam.ViewportSize.X + PAD - base)
end

local function push(o, side)
	local x = pushedX(o, side)
	if not x then return end
	pushed[o] = x
	local p = o.Position
	if p.X.Offset ~= x then
		o.Position = UDim2.new(p.X.Scale, x, p.Y.Scale, p.Y.Offset)
	end
end

local function unpush(o)
	if guards[o] then
		guards[o]:Disconnect()
		guards[o] = nil
	end
	pushed[o] = nil
	local x = homeX[o]
	local p = o.Position
	if x and p.X.Offset ~= x then
		o.Position = UDim2.new(p.X.Scale, x, p.Y.Scale, p.Y.Offset)
	end
end

local function keepPushed(o, side)
	push(o, side)
	if not guards[o] then
		guards[o] = o:GetPropertyChangedSignal("Position"):Connect(function()
			if not hidden then return end
			local x = o.Position.X.Offset
			if x ~= pushed[o] then
				homeX[o] = x
				o:SetAttribute("HomeOffsetX", x)
				push(o, side)
			end
		end)
	end
end

local function apply()
	local want = playerGui:GetAttribute("HotbarMenuOpen") == true
	if want == hidden then return end
	hidden = want
	for _, p in ipairs(PARTS) do
		local o = find(p)
		if o then
			if not home[o] then
				home[o] = o.AnchorPoint
				o:SetAttribute("HomeAnchor", home[o])
			end
			if tweens[o] then tweens[o]:Cancel() end
			local side = p[4]
			if side then
				if want then
					homeX[o] = o.Position.X.Offset
					o:SetAttribute("HomeOffsetX", homeX[o])
				else
					unpush(o)
				end
			end
			local target = want and clamp01(home[o] + p[3]) or home[o]
			local tween = TweenService:Create(o, INFO, { AnchorPoint = target })
			tweens[o] = tween
			if want and side then
				tween.Completed:Connect(function(state)
					if state == Enum.PlaybackState.Completed and hidden and tweens[o] == tween then
						keepPushed(o, side)
					end
				end)
			end
			tween:Play()
			local selected = GuiService.SelectedObject
			if want and selected and selected:IsDescendantOf(o) then
				GuiService.SelectedObject = nil
			end
		end
	end
end

playerGui:GetAttributeChangedSignal("HotbarMenuOpen"):Connect(apply)
apply()
