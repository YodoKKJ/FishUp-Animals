-- Fancier upgrade signs (pen + pond): wood board with a gold frame and corner knobs in the world,
-- warm gradient + shine + dark pill behind the levels on the SurfaceGui. Safe to run again.
local WOOD = Color3.fromRGB(150, 96, 52)
local WOOD_DARK = Color3.fromRGB(110, 68, 36)
local GOLD = Color3.fromRGB(255, 196, 40)
local GOLD_LIGHT = Color3.fromRGB(255, 236, 130)

local function part(parent, name, size, cf, colour, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function recolour(p, c)
	if p:GetAttribute("OrigColor") == nil then p:SetAttribute("OrigColor", p.Color) end
	p.Color = c
end

local function decorate(sign, log)
	local board = sign:FindFirstChild("Board")
	if not board then return end
	local old = sign:FindFirstChild("SignDeco")
	if old then old:Destroy() end
	recolour(board, WOOD)
	local leg = sign:FindFirstChild("Leg")
	if leg then recolour(leg, WOOD_DARK) end
	local deco = Instance.new("Model")
	deco.Name = "SignDeco"
	deco.Parent = sign
	local W, H, D = board.Size.X, board.Size.Y, board.Size.Z
	local t, d = 0.26, D + 0.14
	local cf = board.CFrame
	part(deco, "FrameTop", Vector3.new(W + 2 * t, t, d), cf * CFrame.new(0, H / 2 + t / 2, 0), GOLD)
	part(deco, "FrameBottom", Vector3.new(W + 2 * t, t, d), cf * CFrame.new(0, -H / 2 - t / 2, 0), GOLD)
	part(deco, "FrameLeft", Vector3.new(t, H, d), cf * CFrame.new(-W / 2 - t / 2, 0, 0), GOLD)
	part(deco, "FrameRight", Vector3.new(t, H, d), cf * CFrame.new(W / 2 + t / 2, 0, 0), GOLD)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			part(deco, "Knob", Vector3.new(0.52, 0.52, 0.52), cf * CFrame.new(sx * (W / 2 + t / 2), sy * (H / 2 + t / 2), 0), GOLD_LIGHT, Enum.PartType.Ball)
		end
	end
	-- little gold crest on top
	part(deco, "Crest", Vector3.new(0.7, 0.7, 0.24), cf * CFrame.new(0, H / 2 + t + 0.22, 0) * CFrame.Angles(0, 0, math.rad(45)), GOLD)
	part(deco, "CrestGem", Vector3.new(0.36, 0.36, 0.3), cf * CFrame.new(0, H / 2 + t + 0.22, 0) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(80, 230, 120))
end

local function styleGui(gui, log)
	if not gui then return end
	for _, n in ipairs({ "SignBg", "SignShine", "SignInner", "LevelsPill" }) do
		local o = gui:FindFirstChild(n)
		if o then o:Destroy() end
	end
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.LightInfluence = 0
	local bg = Instance.new("Frame")
	bg.Name = "SignBg"
	bg.BorderSizePixel = 0
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.ZIndex = -3
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 70)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 160, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 96, 30)),
	})
	g.Parent = bg
	bg.Parent = gui
	-- glossy top half
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.BorderSizePixel = 0
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.Size = UDim2.fromScale(1, 0.42)
	gloss.ZIndex = -3
	local gg = Instance.new("UIGradient")
	gg.Rotation = 90
	gg.Transparency = NumberSequence.new(0, 1)
	gg.Parent = gloss
	gloss.Parent = bg
	-- inner white border
	local inner = Instance.new("Frame")
	inner.Name = "SignInner"
	inner.BackgroundTransparency = 1
	inner.Position = UDim2.fromOffset(7, 7)
	inner.Size = UDim2.new(1, -14, 1, -14)
	inner.ZIndex = -2
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 18)
	c.Parent = inner
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Color = Color3.new(1, 1, 1)
	st.Transparency = 0.35
	st.Parent = inner
	inner.Parent = gui
	-- shine band that sweeps across (animated by SignUpgradeClient)
	local shine = Instance.new("Frame")
	shine.Name = "SignShine"
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.Size = UDim2.fromScale(1, 1)
	shine.ZIndex = -2
	local sg = Instance.new("UIGradient")
	sg.Name = "Sweep"
	sg.Rotation = 20
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sg.Offset = Vector2.new(-1, 0)
	sg.Parent = shine
	shine.Parent = gui
	-- dark pill behind "Level 1 > Level 2"
	local levels = gui:FindFirstChild("Levels")
	if levels then
		local pill = Instance.new("Frame")
		pill.Name = "LevelsPill"
		pill.AnchorPoint = Vector2.new(0.5, 0)
		pill.Position = UDim2.new(0, levels.Position.X.Offset + levels.Size.X.Offset / 2, 0, levels.Position.Y.Offset - 1)
		pill.Size = UDim2.fromOffset(400, levels.Size.Y.Offset + 4)
		pill.BackgroundColor3 = Color3.fromRGB(70, 28, 8)
		pill.BackgroundTransparency = 0.3
		pill.ZIndex = 0
		local pc = Instance.new("UICorner")
		pc.CornerRadius = UDim.new(1, 0)
		pc.Parent = pill
		pill.Parent = gui
	end
	local title = gui:FindFirstChild("Title")
	if title then
		local s = title:FindFirstChildOfClass("UIStroke")
		if s then s.Thickness = 5 s.Color = Color3.fromRGB(90, 30, 0) end
	end
end

return function(log)
	local n = 0
	for _, folder in ipairs({ workspace.GameWorld.SpawnPens, workspace.GameWorld.Treadmills }) do
		for _, h in ipairs(folder:GetChildren()) do
			local sign = h:FindFirstChild("Sign")
			if sign then decorate(sign, log) n += 1 end
		end
	end
	styleGui(game.StarterGui:FindFirstChild("UpgradeSign_PEN"), log)
	styleGui(game.StarterGui:FindFirstChild("UpgradeSign_MILL"), log)
	-- preview: one copy of each sign face on a pen sign in edit mode
	return "signs " .. n
end
