-- Every ~10 minutes of play, a big offer pops up for something the player doesn't own yet:
-- x2 Money, or the next Training pass (x2 -> x5). Never in the middle of a cast/fight or over an open menu.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Money = require(RS:WaitForChild("MonetizationConfig"))
local SpeedPass = require(RS:WaitForChild("SpeedPassConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")

local EVERY = 600 -- seconds of play between offers (the first one too)
local FIRST = RunService:IsStudio() and 60 or EVERY -- quick first offer when testing in Studio
local FONT = Enum.Font.FredokaOne
local ROBUX = "\u{E002}" -- Roblox's robux glyph
local MONEY_PASS = (Money.GAME_PASSES or {}).Money2 or {}

local function shop(kind)
	local remotes = RS:FindFirstChild("Remotes")
	local r = remotes and remotes:FindFirstChild("Shop")
	if r then r:FireServer("buy", kind) end
end

-- what to offer now (alternates between the two when both are open)
local turn = 0
local function pickOffer()
	local offers = {}
	if plr:GetAttribute("Pass_Money2") ~= true and (tonumber(MONEY_PASS.passId) or 0) > 0 then
		table.insert(offers, {
			kind = "Money2", title = "2X MONEY!", line = "Every animal pays DOUBLE. Forever!",
			price = MONEY_PASS.price, top = Color3.fromRGB(120, 255, 90), bottom = Color3.fromRGB(20, 170, 60),
			icon = (function()
				local ok, img = pcall(function() return pg.MenuTiles.RightTiles.MoneyGroup.MoneyIcon.Image end)
				return ok and img or ""
			end)(), emoji = "$",
		})
	end
	local nxt = SpeedPass.nextAfter(tonumber(plr:GetAttribute("SpeedMult")) or 1)
	if nxt and (tonumber(nxt.passId) or 0) > 0 then
		table.insert(offers, {
			kind = "SpeedPass", title = ("%dX TRAINING!"):format(nxt.mult),
			line = ("Get stronger %dx faster and reach new worlds!"):format(nxt.mult),
			price = nxt.price, top = Color3.fromRGB(110, 200, 255), bottom = Color3.fromRGB(20, 100, 235),
			icon = Cfg.STRENGTH_ICON or "",
		})
	end
	if #offers == 0 then return nil end
	turn += 1
	return offers[(turn - 1) % #offers + 1]
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function stroke(o, th, col)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = col or Color3.fromRGB(20, 14, 30)
	s.ApplyStrokeMode = o:IsA("TextLabel") and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function label(parent, text, size, pos, textSize)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Font = FONT
	t.Text = text
	t.TextSize = textSize
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextWrapped = true
	stroke(t, 3)
	t.Parent = parent
	return t
end

local open = nil

local function close()
	if not open then return end
	local g = open
	open = nil
	local sc = g:FindFirstChild("Panel") and g.Panel:FindFirstChildOfClass("UIScale")
	if sc then TweenService:Create(sc, TweenInfo.new(0.15), { Scale = 0 }):Play() end
	task.delay(0.16, function() g:Destroy() end)
end

local function show(offer)
	if open then return end
	local g = Instance.new("ScreenGui")
	g.Name = "OfferPopup"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 60
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local dim = Instance.new("TextButton")
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = g
	TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(520, 330)
	panel.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(panel, 28)
	stroke(panel, 6)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(offer.top, offer.bottom)
	grad.Parent = panel
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = panel
	panel.Parent = g

	-- spinning light behind the icon
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.33)
	rays.Size = UDim2.fromOffset(230, 230)
	rays.BackgroundColor3 = Color3.new(1, 1, 1)
	rays.BackgroundTransparency = 0.55
	corner(rays, 115)
	local rg = Instance.new("UIGradient")
	rg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1),
	})
	rg.Parent = rays
	rays.Parent = panel

	if offer.icon and offer.icon ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.3)
		img.Size = UDim2.fromOffset(140, 140)
		img.Image = offer.icon
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = panel
	else
		local big = label(panel, offer.emoji or "$", UDim2.fromOffset(160, 140), UDim2.new(0.5, 0, 0.3, -70), 130)
		big.TextColor3 = Color3.fromRGB(255, 240, 120)
	end

	label(panel, offer.title, UDim2.new(1, -40, 0, 56), UDim2.new(0.5, 0, 0, 160), 52)
	label(panel, offer.line, UDim2.new(1, -60, 0, 30), UDim2.new(0.5, 0, 0, 212), 24)

	local buy = Instance.new("TextButton")
	buy.Name = "Buy"
	buy.AnchorPoint = Vector2.new(0.5, 0)
	buy.Position = UDim2.new(0.5, 0, 1, -82)
	buy.Size = UDim2.fromOffset(280, 64)
	buy.BackgroundColor3 = Color3.new(1, 1, 1)
	buy.Font = FONT
	buy.Text = ("BUY  %s %s"):format(ROBUX, tostring(offer.price or "?"))
	buy.TextSize = 36
	buy.TextColor3 = Color3.new(1, 1, 1)
	corner(buy, 20)
	stroke(buy, 4)
	local tst = Instance.new("UIStroke")
	tst.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	tst.Thickness = 3
	tst.Color = Color3.fromRGB(20, 14, 30)
	tst.Parent = buy
	local bg = Instance.new("UIGradient")
	bg.Rotation = 90
	bg.Color = ColorSequence.new(Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 140, 20))
	bg.Parent = buy
	local bsc = Instance.new("UIScale")
	bsc.Parent = buy
	buy.Parent = panel

	local later = Instance.new("TextButton")
	later.BackgroundTransparency = 1
	later.AnchorPoint = Vector2.new(1, 0)
	later.Position = UDim2.new(1, -16, 0, 12)
	later.Size = UDim2.fromOffset(44, 44)
	later.Font = FONT
	later.Text = "X"
	later.TextSize = 34
	later.TextColor3 = Color3.new(1, 1, 1)
	stroke(later, 3)
	later.Parent = panel

	g.Parent = pg
	open = g
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local k = math.clamp(math.min(view.X / 600, view.Y / 420), 0.55, 1) -- smaller on phones
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = k }):Play()
	pcall(function() require(RS.Shared.Sfx).play("upgrade") end)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not g.Parent then conn:Disconnect() return end
		local t = os.clock()
		rays.Rotation = (t * 40) % 360
		bsc.Scale = 1 + 0.06 * math.max(0, math.sin(t * 6))
	end)
	buy.Activated:Connect(function()
		shop(offer.kind)
		close()
	end)
	later.Activated:Connect(close)
	dim.Activated:Connect(close)
end

local function busy()
	return plr:GetAttribute("Throwing") == true or pg:GetAttribute("HotbarMenuOpen") == true or open ~= nil
end

-- count only real play time; show the offer at the next calm moment after each 10 minutes
task.spawn(function()
	local played, wait = 0, FIRST
	while true do
		task.wait(1)
		played += 1
		if played >= wait and not busy() then
			wait = EVERY
			local offer = pickOffer()
			if offer then show(offer) end
			played = 0
		end
	end
end)
