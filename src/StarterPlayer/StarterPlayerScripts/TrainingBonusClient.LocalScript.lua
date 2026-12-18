-- Training bonus bubbles: while you train at your pond, every few seconds a bubble pops up on the screen.
-- It shows exactly what it gives (+N strength, with the x2/x3 multiplier as a badge), a TAP! prompt and a
-- timer bar. Tap it before the bar runs out: it bursts and the strength flies to your strength counter.
-- (Server: TrainingBonusService sends Id, Multiplier, Expires, Amount.)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Cfg = require(RS:WaitForChild("GameConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("TrainingBonus")
local rng = Random.new()

-- the old template bubble is not used any more
task.spawn(function()
	local old = pg:WaitForChild("TrainingBonusUI", 30)
	if old then old.Enabled = false end
end)

local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(20, 14, 30)
local WHITE = Color3.new(1, 1, 1)
local STYLE = {
	[2] = { Color3.fromRGB(110, 215, 255), Color3.fromRGB(30, 110, 240) },
	[3] = { Color3.fromRGB(255, 130, 235), Color3.fromRGB(150, 55, 240) },
	[4] = { Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 140, 20) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "TrainingBubble"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Parent = pg

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = o
end

local function stroke(o, th, col, contextual)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = col or INK
	s.ApplyStrokeMode = contextual and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function text(parent, str, size, pos, textSize, colour)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = size
	t.Position = pos
	t.Font = FONT
	t.Text = str
	t.TextSize = textSize
	t.TextColor3 = colour or WHITE
	stroke(t, 3, INK, true)
	t.Parent = parent
	return t
end

local current -- { id, holder, parts..., born, expires, claimed }

local function strengthCounter()
	local ok, icon = pcall(function() return pg.MenuTiles.Stats.SpeedValueIcon end)
	if ok and icon and icon:IsA("GuiObject") then
		return icon.AbsolutePosition + icon.AbsoluteSize / 2
	end
	return Vector2.new(80, gui.AbsoluteSize.Y - 80)
end

local function build(d)
	local mult = math.clamp(math.floor(tonumber(d.Multiplier) or 2), 2, 4)
	local colours = STYLE[mult] or STYLE[2]
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(170, 200)
	holder.Position = UDim2.fromScale(rng:NextNumber(0.3, 0.7), rng:NextNumber(0.4, 0.62))
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = holder
	holder.Parent = gui

	-- soft rotating glow behind
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromOffset(85, 80)
	glow.Size = UDim2.fromOffset(190, 190)
	glow.BackgroundColor3 = colours[1]
	corner(glow)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
	glow.Parent = holder

	-- the bubble itself (the whole thing is the button)
	local bubble = Instance.new("TextButton")
	bubble.Text = ""
	bubble.AutoButtonColor = false
	bubble.AnchorPoint = Vector2.new(0.5, 0.5)
	bubble.Position = UDim2.fromOffset(85, 80)
	bubble.Size = UDim2.fromOffset(136, 136)
	bubble.BackgroundColor3 = WHITE
	corner(bubble)
	stroke(bubble, 5)
	local bg = Instance.new("UIGradient")
	bg.Rotation = 90
	bg.Color = ColorSequence.new(colours[1], colours[2])
	bg.Parent = bubble
	bubble.Parent = holder
	-- glossy shine top-left
	local gloss = Instance.new("Frame")
	gloss.BackgroundColor3 = WHITE
	gloss.BackgroundTransparency = 0.45
	gloss.Position = UDim2.fromOffset(24, 14)
	gloss.Size = UDim2.fromOffset(40, 22)
	gloss.Rotation = -25
	corner(gloss)
	gloss.Parent = bubble

	local pic = Cfg.STRENGTH_ICON or ""
	if pic ~= "" then
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(68, 46)
		icon.Size = UDim2.fromOffset(58, 58)
		icon.Image = pic
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = bubble
	end
	local amount = "+" .. Cfg.fmtShort(tonumber(d.Amount) or 0)
	text(bubble, amount, UDim2.fromOffset(130, 40), UDim2.fromOffset(68, 98), 34)

	-- multiplier badge
	local badge = Instance.new("Frame")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromOffset(142, 26)
	badge.Size = UDim2.fromOffset(58, 34)
	badge.BackgroundColor3 = Color3.fromRGB(255, 220, 60)
	badge.Rotation = 12
	corner(badge, UDim.new(0, 12))
	stroke(badge, 3)
	badge.Parent = holder
	text(badge, "x" .. mult, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 24)

	local tap = text(holder, "TAP!", UDim2.fromOffset(120, 32), UDim2.fromOffset(85, 166), 28, Color3.fromRGB(255, 240, 110))

	-- timer bar
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromOffset(85, 192)
	track.Size = UDim2.fromOffset(110, 10)
	track.BackgroundColor3 = INK
	track.BackgroundTransparency = 0.3
	corner(track)
	track.Parent = holder
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = WHITE
	corner(bar)
	bar.Parent = track

	local v = workspace.CurrentCamera.ViewportSize
	local k = math.clamp(math.min(v.X / 1400, v.Y / 850), 0.65, 1)
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = k }):Play()

	local now = workspace:GetServerTimeNow()
	return {
		id = d.Id, holder = holder, scale = sc, k = k, glow = glow, bubble = bubble, tap = tap, bar = bar,
		born = now, expires = tonumber(d.Expires) or now + 4, amount = amount, colour = colours[1],
	}
end

local function remove(c, how)
	if not c or c.gone then return end
	c.gone = true
	if current == c then current = nil end
	if how == "burst" then
		TweenService:Create(c.scale, TweenInfo.new(0.14), { Scale = c.k * 1.35 }):Play()
		for _, o in ipairs(c.holder:GetDescendants()) do
			if o:IsA("GuiObject") then TweenService:Create(o, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play() end
			if o:IsA("TextLabel") then TweenService:Create(o, TweenInfo.new(0.18), { TextTransparency = 1 }):Play() end
			if o:IsA("ImageLabel") then TweenService:Create(o, TweenInfo.new(0.18), { ImageTransparency = 1 }):Play() end
			if o:IsA("UIStroke") then TweenService:Create(o, TweenInfo.new(0.18), { Transparency = 1 }):Play() end
		end
		-- confetti bits
		local centre = c.holder.AbsolutePosition + Vector2.new(85, 80) * c.k
		for i = 1, 12 do
			local bit = Instance.new("Frame")
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			bit.Size = UDim2.fromOffset(12, 12)
			bit.Position = UDim2.fromOffset(centre.X, centre.Y)
			bit.BackgroundColor3 = i % 3 == 0 and WHITE or c.colour
			corner(bit)
			bit.Parent = gui
			local a = i / 12 * math.pi * 2
			local to = centre + Vector2.new(math.cos(a), math.sin(a)) * rng:NextNumber(70, 120)
			TweenService:Create(bit, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(to.X, to.Y), BackgroundTransparency = 1, Size = UDim2.fromOffset(4, 4) }):Play()
			task.delay(0.5, function() bit:Destroy() end)
		end
		-- the reward flies to the strength counter
		local fly = text(gui, c.amount, UDim2.fromOffset(160, 44), UDim2.fromOffset(centre.X, centre.Y), 38, Color3.fromRGB(255, 240, 110))
		local to = strengthCounter()
		TweenService:Create(fly, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromOffset(to.X, to.Y), TextSize = 22 }):Play()
		task.delay(0.72, function() fly:Destroy() end)
	else
		TweenService:Create(c.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
	end
	task.delay(0.8, function() c.holder:Destroy() end)
end

remote.OnClientEvent:Connect(function(d)
	if type(d) ~= "table" then return end
	if d.Action == "Show" then
		if current then remove(current) end
		current = build(d)
		local c = current
		c.bubble.Activated:Connect(function()
			if c.gone or c.waiting then return end
			c.waiting = true
			remote:FireServer(c.id)
		end)
	elseif d.Action == "Claimed" then
		if current then remove(current, "burst") end
		pcall(function() require(RS.Shared.Sfx).play("success") end)
	elseif current then
		remove(current)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.ButtonX and current and not current.waiting then
		current.waiting = true
		remote:FireServer(current.id)
	end
end)

RunService.RenderStepped:Connect(function()
	local c = current
	if not c or c.gone then return end
	if plr:GetAttribute("OnTreadmill") ~= true then remove(c) return end
	local now = workspace:GetServerTimeNow()
	local left = math.clamp((c.expires - now) / math.max(0.1, c.expires - c.born), 0, 1)
	c.bar.Size = UDim2.fromScale(left, 1)
	local t = os.clock()
	c.bubble.Position = UDim2.fromOffset(85, 80 + math.sin(t * 3) * 5)
	c.bubble.Rotation = math.sin(t * 2.3) * 4
	c.glow.Rotation = (t * 40) % 360
	c.tap.Position = UDim2.fromOffset(85, 166 - math.abs(math.sin(t * 6)) * 6)
	-- blink in the last moment
	c.holder.Visible = left > 0.2 or math.floor(t * 8) % 2 == 0
	if left <= 0 then remove(c) end
end)
