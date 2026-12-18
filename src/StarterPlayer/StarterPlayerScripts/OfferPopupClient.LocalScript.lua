-- Every ~10 minutes of play, a flashy offer banner drops in at the top of the screen for something the
-- player doesn't own yet (x2 Money or the next Training pass, picked at random). It doesn't block the game:
-- a white bar runs down, then the banner falls away by itself. Buying from the banner uses the 5%-off
-- twin pass when it exists (MonetizationConfig offerPassId); until then it shows the normal price.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Money = require(RS:WaitForChild("MonetizationConfig"))
local SpeedPass = require(RS:WaitForChild("SpeedPassConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")

local EVERY = 600 -- seconds of play between banners
local FIRST = RunService:IsStudio() and 60 or EVERY -- quick first one when testing in Studio
local SHOW_FOR = 12 -- seconds the banner stays (the white bar)
local FONT = Enum.Font.FredokaOne
local ROBUX = "\u{E002}"
local INK = Color3.fromRGB(20, 14, 30)
local MONEY_PASS = (Money.GAME_PASSES or {}).Money2 or {}

local function offers()
	local list = {}
	if plr:GetAttribute("Pass_Money2") ~= true and (tonumber(MONEY_PASS.passId) or 0) > 0 then
		local icon = ""
		pcall(function() icon = pg.MenuTiles.RightTiles.MoneyGroup.MoneyIcon.Image end)
		table.insert(list, {
			kind = "Money2", title = "2X MONEY!", line = "Every animal pays double, forever",
			price = MONEY_PASS.price, offerPrice = (tonumber(MONEY_PASS.offerPassId) or 0) > 0 and MONEY_PASS.offerPrice or nil,
			top = Color3.fromRGB(130, 255, 90), bottom = Color3.fromRGB(20, 165, 60), icon = icon,
		})
	end
	local nxt = SpeedPass.nextAfter(tonumber(plr:GetAttribute("SpeedMult")) or 1)
	if nxt and (tonumber(nxt.passId) or 0) > 0 then
		table.insert(list, {
			kind = "SpeedPass", title = ("%dX TRAINING!"):format(nxt.mult), line = ("Get stronger %dx faster"):format(nxt.mult),
			price = nxt.price, offerPrice = (tonumber(nxt.offerPassId) or 0) > 0 and nxt.offerPrice or nil,
			top = Color3.fromRGB(110, 205, 255), bottom = Color3.fromRGB(25, 95, 235), icon = Cfg.STRENGTH_ICON or "",
		})
	end
	return list
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function outline(o, th)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = INK
	s.ApplyStrokeMode = (o:IsA("TextLabel") or o:IsA("TextButton")) and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function text(parent, str, size, pos, anchor, textSize, align)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.AnchorPoint = anchor
	t.Font = FONT
	t.Text = str
	t.RichText = true
	t.TextSize = textSize
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	outline(t, 3)
	t.Parent = parent
	return t
end

local current

local function show(offer)
	if current then return end
	local g = Instance.new("ScreenGui")
	g.Name = "OfferBanner"
	g.ResetOnSpawn = false
	g.DisplayOrder = 55
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	current = g

	-- the whole banner is a button: tap anywhere on it to buy
	local banner = Instance.new("TextButton")
	banner.Name = "Banner"
	banner.Text = ""
	banner.AutoButtonColor = false
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -160)
	banner.Size = UDim2.fromOffset(470, 104)
	banner.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(banner, 22)
	outline(banner, 5)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(offer.top, offer.bottom)
	grad.Parent = banner
	local scale = Instance.new("UIScale")
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(view.X / 560, 0.6, 1) -- smaller on phones
	scale.Parent = banner
	banner.Parent = g

	-- light that sweeps across the banner
	local shine = Instance.new("Frame")
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.Size = UDim2.fromScale(1, 1)
	shine.ZIndex = 2
	corner(shine, 22)
	local sweep = Instance.new("UIGradient")
	sweep.Rotation = 20
	sweep.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
	})
	sweep.Parent = shine
	shine.Parent = banner

	-- glowing disc behind the icon
	local halo = Instance.new("Frame")
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromOffset(58, 52)
	halo.Size = UDim2.fromOffset(120, 120)
	halo.BackgroundColor3 = Color3.fromRGB(255, 250, 190)
	halo.ZIndex = 1
	corner(halo, 60)
	local hg = Instance.new("UIGradient")
	hg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })
	hg.Parent = halo
	halo.Parent = banner

	local icon
	if offer.icon ~= "" then
		icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(58, 52)
		icon.Size = UDim2.fromOffset(92, 92)
		icon.Image = offer.icon
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 3
		icon.Parent = banner
	end

	text(banner, offer.title, UDim2.fromOffset(210, 44), UDim2.fromOffset(112, 10), Vector2.zero, 38).ZIndex = 3
	local sub = offer.offerPrice and '<font color="#FFF36A">5% OFF</font> only here!' or offer.line
	text(banner, sub, UDim2.fromOffset(220, 26), UDim2.fromOffset(112, 54), Vector2.zero, 20).ZIndex = 3

	-- price on the right (old price struck through when the 5%-off pass exists)
	local buy = Instance.new("Frame")
	buy.AnchorPoint = Vector2.new(1, 0.5)
	buy.Position = UDim2.new(1, -12, 0, 48)
	buy.Size = UDim2.fromOffset(122, 58)
	buy.BackgroundColor3 = Color3.new(1, 1, 1)
	buy.ZIndex = 3
	corner(buy, 16)
	outline(buy, 4)
	local bgr = Instance.new("UIGradient")
	bgr.Rotation = 90
	bgr.Color = ColorSequence.new(Color3.fromRGB(255, 225, 70), Color3.fromRGB(255, 140, 20))
	bgr.Parent = buy
	local bsc = Instance.new("UIScale")
	bsc.Parent = buy
	buy.Parent = banner
	local now = offer.offerPrice or offer.price
	local main = text(buy, ROBUX .. " " .. tostring(now), UDim2.fromScale(1, offer.offerPrice and 0.62 or 1),
		UDim2.fromScale(0.5, offer.offerPrice and 0.42 or 0.5), Vector2.new(0.5, 0.5), 28, Enum.TextXAlignment.Center)
	main.ZIndex = 4
	if offer.offerPrice then
		local old = text(buy, "<s>" .. tostring(offer.price) .. "</s>", UDim2.fromScale(1, 0.34),
			UDim2.fromScale(0.5, 0.86), Vector2.new(0.5, 0.5), 16, Enum.TextXAlignment.Center)
		old.ZIndex = 4
	end

	-- white bar = time left; when it runs out the banner falls away
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -7)
	track.Size = UDim2.new(1, -40, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	track.BackgroundTransparency = 0.5
	track.ZIndex = 3
	corner(track, 3)
	track.Parent = banner
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.ZIndex = 4
	corner(bar, 3)
	bar.Parent = track

	g.Parent = pg
	pcall(function() require(RS.Shared.Sfx).play("upgrade") end)
	-- drop in with a bounce
	TweenService:Create(banner, TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, 12) }):Play()
	TweenService:Create(bar, TweenInfo.new(SHOW_FOR, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play()

	local born = os.clock()
	local gone = false
	local conn
	local function leave(bought)
		if gone then return end
		gone = true
		if conn then conn:Disconnect() end
		if bought then
			TweenService:Create(scale, TweenInfo.new(0.18), { Scale = 0 }):Play()
		else
			-- falls down off the screen, tipping over a little
			TweenService:Create(banner, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.new(0.5, 0, 1.3, 0), Rotation = 18 }):Play()
		end
		task.delay(1, function()
			g:Destroy()
			if current == g then current = nil end
		end)
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - born
		if t > 0.55 then
			-- alive: wiggle, sweeping shine, pulsing price, bobbing icon
			banner.Rotation = math.sin(t * 7) * 1.6
			sweep.Offset = Vector2.new((((t * 0.8) % 1.6) - 0.8) * 2, 0)
			bsc.Scale = 1 + 0.07 * math.max(0, math.sin(t * 6))
			halo.Rotation = (t * 60) % 360
			if icon then icon.Position = UDim2.fromOffset(58, 52 + math.sin(t * 4) * 4) end
		end
		if t >= SHOW_FOR + 0.55 then leave(false) end
	end)
	banner.Activated:Connect(function()
		local remotes = RS:FindFirstChild("Remotes")
		local shop = remotes and remotes:FindFirstChild("Shop")
		if shop then shop:FireServer("buyOffer", offer.kind) end
		leave(true)
	end)
end

local function busy()
	return plr:GetAttribute("Throwing") == true or pg:GetAttribute("HotbarMenuOpen") == true or current ~= nil
end

-- count only play time; show at the next calm moment after each interval
task.spawn(function()
	local played, wait = 0, FIRST
	while true do
		task.wait(1)
		played += 1
		if played >= wait and not busy() then
			wait = EVERY
			played = 0
			local list = offers()
			if #list > 0 then show(list[math.random(1, #list)]) end
		end
	end
end)
