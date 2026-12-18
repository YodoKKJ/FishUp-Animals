local Players    = game:GetService("Players")
local RS         = game:GetService("ReplicatedStorage")
local GuiService  = game:GetService("GuiService")
local RunService  = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local plr    = Players.LocalPlayer
local HUD = (function()
	local ok, cfg = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("Config")) end)
	local h = ok and type(cfg) == "table" and cfg.HudMotion
	return type(h) == "table" and h or {}
end)()
local HUD_ON = HUD.Enabled ~= false

local REF_H = 955
local EDIT_K = 0.789

local AURA_INK = Color3.fromRGB(255, 255, 255)

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("MenuTiles", math.huge)
local stack = gui:WaitForChild("LeftStack")
local tiles = gui:WaitForChild("RightTiles")
local stats = gui:WaitForChild("Stats")
local note = gui:FindFirstChild("Note")

local stackScale = stack:FindFirstChildOfClass("UIScale")
local tileScale = tiles:FindFirstChildOfClass("UIScale")
local statScale = stats:FindFirstChildOfClass("UIScale")

local base = {
	stack = stack.Position,
	tiles = tiles.Position,
	stats = stats:GetAttribute("FriendBoostBasePosition") or stats.Position,
	note = note and note.TextSize or 32,
}

local function fillOf(face)
	local border = face:FindFirstChild("TileBorder")
	local rim = border and border:FindFirstChild("TileRim")
	local fill = rim and rim:FindFirstChild("TileFill")
	return fill, rim
end

local function tileColours(face)
	local fill = fillOf(face)
	local grad = fill and fill:FindFirstChildOfClass("UIGradient")
	if not grad then return Color3.new(1, 1, 1), Color3.new(1, 1, 1) end
	local k = grad.Color.Keypoints
	return k[1].Value, k[#k].Value
end

local function shadeTile(face, top, bottom)
	local fill = fillOf(face)
	local grad = fill and fill:FindFirstChildOfClass("UIGradient")
	if grad then grad.Color = ColorSequence.new(top, bottom) end
end

local noteToken = 0
local NOTE_INK = note and note.TextColor3
local function say(text, colour)
	if not note then return end
	note.Text = text
	note.TextColor3 = colour or NOTE_INK
	note.Visible = true
	noteToken = noteToken + 1
	local mine = noteToken
	task.delay(2.0, function()
		if noteToken == mine then note.Visible = false end
	end)
end

local function openPanel(id)
	local bus = RS:FindFirstChild("Remotes")
	bus = bus and bus:FindFirstChild("OpenPanel")
	if bus then
		bus:Fire(id)
	end
end

local function bigButton(name, onClick)
	local holder = stack:FindFirstChild(name .. "Group") or tiles:FindFirstChild(name .. "Group")
	local face = holder and holder:FindFirstChild(name)
	if not face then return nil end
	local holderScale = holder:FindFirstChildOfClass("UIScale")
	local top, bottom = tileColours(face)

	local QUICK = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function tint(t, b, lift)
		shadeTile(face, t, b)
		if holderScale then TweenService:Create(holderScale, QUICK, { Scale = lift }):Play() end
	end
	face.MouseEnter:Connect(function() tint(top:Lerp(Color3.new(1,1,1), 0.18), bottom:Lerp(Color3.new(1,1,1), 0.10), 1.04) end)
	face.MouseLeave:Connect(function() tint(top, bottom, 1.00) end)
	local press = HUD_ON and (tonumber(HUD.Press) or 0.92) or 0.97
	face.MouseButton1Down:Connect(function() tint(bottom, bottom, press) end)
	face.MouseButton1Up:Connect(function() tint(top, bottom, 1.00) end)
	face.Activated:Connect(function(input)
		if HUD_ON and holderScale and not (input and input.UserInputType == Enum.UserInputType.MouseButton1) then
			TweenService:Create(holderScale, QUICK, { Scale = press }):Play()
			task.delay(0.09, function() TweenService:Create(holderScale, QUICK, { Scale = 1 }):Play() end)
		end
		onClick()
	end)
	return face
end

local function notifyAlert(groupName, faceName)
	local holder = stack:FindFirstChild(groupName) or tiles:FindFirstChild(groupName)
	local face = holder and holder:FindFirstChild(faceName)
	local alert = holder and holder:FindFirstChild("Alert")
	if not (face and alert) then return end
	local function sync() alert.Visible = face:GetAttribute("Notify") == true end
	face:GetAttributeChangedSignal("Notify"):Connect(sync)
	sync()
end

bigButton("Shop", function() openPanel("RobuxShop") end)
bigButton("Index", function() openPanel("Index") end)
bigButton("Playtime", function() end)
bigButton("Daily", function() openPanel("Daily") end)
bigButton("Trade", function() end)
bigButton("Boost", function()
	local bus = RS:FindFirstChild("Remotes")
	bus = bus and bus:FindFirstChild("OpenPanel")
	if bus then bus:Fire("RobuxShop", "SERVER") end
end)
bigButton("MyPets", function() openPanel("ActivePets") end)
bigButton("AutoSell", function() openPanel("AutoSell") end) -- AutoSellClient

notifyAlert("DailyGroup", "Daily")
notifyAlert("PlaytimeGroup", "Playtime")
notifyAlert("IndexGroup", "Index")

local Money = require(RS:WaitForChild("MonetizationConfig"))
local MONEY_PASS = (Money.GAME_PASSES or {}).Money2 or {}

local moneyGroup = tiles:WaitForChild("MoneyGroup")
local moneyFace = moneyGroup:WaitForChild("Money")
local moneyScale = moneyGroup:FindFirstChildOfClass("UIScale")
local priceRow = moneyGroup:FindFirstChild("Price")
local priceText = priceRow and priceRow:FindFirstChild("Text")
local robuxIcon = priceRow and priceRow:FindFirstChild("Robux")

do
	local rays = moneyGroup:FindFirstChild("Rays")
	local spin = 0
	RunService.RenderStepped:Connect(function(dt)
		spin = (spin + dt * 14) % 360
		if rays and rays.Visible then rays.Rotation = spin end
	end)
end

_G.PetHudGlow = function(on)
	for _, name in ipairs({ "Glow", "Rays" }) do
		local burst = moneyGroup:FindFirstChild(name)
		if burst then burst.Visible = on end
	end
end

local WHITE = Color3.new(1, 1, 1)
local moneyTop, moneyBottom = tileColours(moneyFace)

local function owned()
	return plr:GetAttribute("Pass_Money2") == true
end

local SpeedPassCfg = require(RS:WaitForChild("SpeedPassConfig"))
local moneyIcon = moneyGroup:FindFirstChild("MoneyIcon")
local moneyCaption = moneyGroup:FindFirstChild("Caption")
local CASH_ICON = moneyIcon and moneyIcon.Image or ""
local TRAIN_ICON = "rbxassetid://127366082699138"
local CASH_TOP, CASH_BOTTOM = moneyTop, moneyBottom
local TRAIN_TOP, TRAIN_BOTTOM = Color3.fromRGB(40, 150, 255), Color3.fromRGB(0, 92, 232)
local TRAIN_RIM = Color3.fromRGB(140, 200, 255)
local moneyRim = moneyFace:FindFirstChild("TileBorder") and moneyFace.TileBorder:FindFirstChild("TileRim")
local CASH_RIM = moneyRim and moneyRim.BackgroundColor3
local moneyLight = moneyRim and moneyRim:FindFirstChild("TileFill") and moneyRim.TileFill:FindFirstChild("LightRim")
local CASH_LIGHT = moneyLight and moneyLight.Color
local CASH_CAPTION = moneyCaption and moneyCaption.Text or "x2 Money"
local trainingMode = false

local function nextSpeedTier()
	return SpeedPassCfg.nextAfter(tonumber(plr:GetAttribute("SpeedMult")) or 1)
end

local function paintMoney()
	if trainingMode then
		local nxt = nextSpeedTier()
		local have = tonumber(plr:GetAttribute("SpeedMult")) or 1
		if moneyIcon then moneyIcon.Image = TRAIN_ICON end
		if moneyCaption then moneyCaption.Text = "x" .. tostring(nxt and nxt.mult or have) .. " Training" end
		if nxt then
			local sale = (tonumber(nxt.passId) or 0) > 0
			if priceText then priceText.Text = sale and ("ONLY " .. tostring(nxt.price or 0)) or "Soon" end
			if robuxIcon then robuxIcon.Visible = sale end
		else
			if priceText then priceText.Text = "MAX" end
			if robuxIcon then robuxIcon.Visible = false end
		end
		return
	end
	if moneyIcon then moneyIcon.Image = CASH_ICON end
	if moneyCaption then moneyCaption.Text = CASH_CAPTION end
	if owned() then
		if priceText then priceText.Text = "OWNED" end
		if robuxIcon then robuxIcon.Visible = false end
	else
		local sale = (tonumber(MONEY_PASS.passId) or 0) > 0
		if priceText then priceText.Text = sale and ("ONLY " .. tostring(MONEY_PASS.price or 0)) or "Soon" end
		if robuxIcon then robuxIcon.Visible = sale end
	end
end
paintMoney()
plr:GetAttributeChangedSignal("Pass_Money2"):Connect(paintMoney)
plr:GetAttributeChangedSignal("SpeedMult"):Connect(paintMoney)

local swapToken = 0
local function fadeParts(alpha, info)
	local list = {}
	if moneyIcon then table.insert(list, { moneyIcon, { ImageTransparency = alpha } }) end
	if moneyCaption then
		table.insert(list, { moneyCaption, { TextTransparency = alpha } })
		local st = moneyCaption:FindFirstChildOfClass("UIStroke")
		if st then table.insert(list, { st, { Transparency = alpha } }) end
	end
	for _, e in ipairs(list) do TweenService:Create(e[1], info, e[2]):Play() end
end
local function setTraining(on)
	if on == trainingMode then return end
	trainingMode = on
	swapToken += 1
	local mine = swapToken
	local OUT = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local IN = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	fadeParts(1, OUT)
	if moneyScale then TweenService:Create(moneyScale, OUT, { Scale = 0.88 }):Play() end
	task.delay(0.18, function()
		if mine ~= swapToken then return end
		moneyTop, moneyBottom = trainingMode and TRAIN_TOP or CASH_TOP, trainingMode and TRAIN_BOTTOM or CASH_BOTTOM
		shadeTile(moneyFace, moneyTop, moneyBottom)
		if moneyRim and CASH_RIM then moneyRim.BackgroundColor3 = trainingMode and TRAIN_RIM or CASH_RIM end
		if moneyLight and CASH_LIGHT then moneyLight.Color = trainingMode and TRAIN_RIM or CASH_LIGHT end
		paintMoney()
		fadeParts(0, IN)
		if moneyScale then TweenService:Create(moneyScale, IN, { Scale = 1 }):Play() end
	end)
end
-- (the money tile no longer turns into the training offer: x2..x5 Training has its own tile, see below)

do
	local QUICK = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function lift(k)
		if moneyScale then TweenService:Create(moneyScale, QUICK, { Scale = k }):Play() end
	end
	moneyFace.MouseEnter:Connect(function()
		shadeTile(moneyFace, moneyTop:Lerp(WHITE, 0.18), moneyBottom:Lerp(WHITE, 0.10))
		lift(1.04)
	end)
	moneyFace.MouseLeave:Connect(function()
		shadeTile(moneyFace, moneyTop, moneyBottom)
		lift(1.00)
	end)
	moneyFace.MouseButton1Down:Connect(function() lift(0.97) end)
	moneyFace.MouseButton1Up:Connect(function() lift(1.00) end)
end

moneyFace.Activated:Connect(function()
	if trainingMode then
		if not nextSpeedTier() then
			say("You have the best Training pass!", Color3.fromRGB(90, 230, 80))
			return
		end
		if (tonumber(nextSpeedTier().passId) or 0) <= 0 then
			say("Coming soon!", Color3.fromRGB(255, 255, 255))
			return
		end
		local remotes = RS:FindFirstChild("Remotes")
		local shop = remotes and remotes:FindFirstChild("Shop")
		if shop then shop:FireServer("buy", "SpeedPass") end
		return
	end
	if owned() then
		say("You already have x2 Money!", Color3.fromRGB(90, 230, 80))
		return
	end
	if (tonumber(MONEY_PASS.passId) or 0) <= 0 then
		say("Coming soon!", Color3.fromRGB(255, 255, 255))
		return
	end
	local remotes = RS:FindFirstChild("Remotes")
	local shop = remotes and remotes:FindFirstChild("Shop")
	if shop then shop:FireServer("buy", "Money2") end
end)

-- x2 -> x5 Training: its own tile, always on screen, showing the next pass you can buy
local trainGroup = tiles:FindFirstChild("TrainGroup")
local trainOpen -- true while there is still a training pass to buy
if trainGroup then
	local face = trainGroup:WaitForChild("Training")
	local icon = trainGroup:FindFirstChild("TrainIcon")
	local cap = trainGroup:FindFirstChild("Caption")
	local row = trainGroup:FindFirstChild("Price")
	local ptext = row and row:FindFirstChild("Text")
	local rbx = row and row:FindFirstChild("Robux")
	local scale = trainGroup:FindFirstChildOfClass("UIScale")
	local pic = require(RS:WaitForChild("GameConfig")).STRENGTH_ICON or ""
	if icon and pic ~= "" then icon.Image = pic end
	shadeTile(face, TRAIN_TOP, TRAIN_BOTTOM)
	local rim = face:FindFirstChild("TileBorder") and face.TileBorder:FindFirstChild("TileRim")
	if rim then rim.BackgroundColor3 = TRAIN_RIM end
	local light = rim and rim:FindFirstChild("TileFill") and rim.TileFill:FindFirstChild("LightRim")
	if light then light.Color = TRAIN_RIM end
	local rays = trainGroup:FindFirstChild("Rays")
	local glow = trainGroup:FindFirstChild("Glow")
	local function paint()
		local nxt = nextSpeedTier()
		local have = tonumber(plr:GetAttribute("SpeedMult")) or 1
		trainOpen = nxt ~= nil
		if cap then cap.Text = "x" .. tostring(nxt and nxt.mult or have) .. " Training" end
		if nxt then
			local sale = (tonumber(nxt.passId) or 0) > 0
			if ptext then ptext.Text = sale and ("ONLY " .. tostring(nxt.price or 0)) or "Soon" end
			if rbx then rbx.Visible = sale end
		else
			if ptext then ptext.Text = "MAX" end
			if rbx then rbx.Visible = false end
		end
		if rays then rays.Visible = trainOpen end
		if glow then glow.Visible = trainOpen end
	end
	paint()
	plr:GetAttributeChangedSignal("SpeedMult"):Connect(paint)
	local QUICK = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function lift(k)
		if scale then TweenService:Create(scale, QUICK, { Scale = k }):Play() end
	end
	face.MouseEnter:Connect(function()
		shadeTile(face, TRAIN_TOP:Lerp(WHITE, 0.18), TRAIN_BOTTOM:Lerp(WHITE, 0.10))
		lift(1.04)
	end)
	face.MouseLeave:Connect(function()
		shadeTile(face, TRAIN_TOP, TRAIN_BOTTOM)
		lift(1)
	end)
	face.MouseButton1Down:Connect(function() lift(0.97) end)
	face.MouseButton1Up:Connect(function() lift(1) end)
	face.Activated:Connect(function()
		local nxt = nextSpeedTier()
		if not nxt then
			say("You have the best Training pass!", Color3.fromRGB(90, 230, 80))
			return
		end
		if (tonumber(nxt.passId) or 0) <= 0 then
			say("Coming soon!", Color3.fromRGB(255, 255, 255))
			return
		end
		local remotes = RS:FindFirstChild("Remotes")
		local shop = remotes and remotes:FindFirstChild("Shop")
		if shop then shop:FireServer("buy", "SpeedPass") end
	end)
	RunService.RenderStepped:Connect(function()
		if rays and rays.Visible then rays.Rotation = (os.clock() * 14) % 360 end
	end)
end

-- every few seconds the offers you don't have yet jump and wiggle a little, so they catch the eye
task.spawn(function()
	local UP = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local DOWN = TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
	local function bounce(group)
		local sc = group and group:FindFirstChildOfClass("UIScale")
		if not sc then return end
		TweenService:Create(sc, UP, { Scale = 1.14 }):Play()
		for _, n in ipairs({ "Money", "Training" }) do
			local f = group:FindFirstChild(n)
			if f then
				TweenService:Create(f, UP, { Rotation = 6 }):Play()
				task.delay(0.14, function() TweenService:Create(f, DOWN, { Rotation = 0 }):Play() end)
			end
		end
		task.delay(0.14, function() TweenService:Create(sc, DOWN, { Scale = 1 }):Play() end)
	end
	while true do
		task.wait(5)
		if not owned() then bounce(moneyGroup) end
		task.wait(0.6)
		if trainOpen then bounce(trainGroup) end
	end
end)


local short = require(RS:WaitForChild("GameConfig")).fmtShort

local cashValue = stats:WaitForChild("CashValue")
local speedValue = stats:WaitForChild("SpeedValue")
local valueGradient = speedValue:FindFirstChild("ValueGradient")
local SPEED_TOP, SPEED_BOTTOM = Color3.fromRGB(150, 225, 255), Color3.fromRGB(25, 125, 255)

local function tintSpeed(top, bottom)
	if valueGradient then
		speedValue.TextColor3 = AURA_INK
		valueGradient.Color = ColorSequence.new(top, bottom)
	else
		speedValue.TextColor3 = top:Lerp(bottom, 0.5)
	end
end

local TrailCfg = require(RS:WaitForChild("TrailConfig"))
local function paintAura()
	local def = TrailCfg.byId(plr:GetAttribute("Trail") or "")
	if def and def.colors and def.colors[1] then
		local head, tail = def.colors[1], def.colors[2] or def.colors[1]
		tintSpeed(head:Lerp(AURA_INK, 0.25), tail)
		return
	end
	tintSpeed(SPEED_TOP, SPEED_BOTTOM)
end
plr:GetAttributeChangedSignal("Trail"):Connect(paintAura)
paintAura()

local COUNT = TweenInfo.new(tonumber(HUD.CountTime) or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BUMP_UP = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BUMP_DOWN = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BUMP = tonumber(HUD.BumpScale) or 1.25
local BIG_GAIN = tonumber(HUD.BigGain) or 4

local function counter(label, icon, format)
	local shown = Instance.new("NumberValue")
	shown.Changed:Connect(function(v) label.Text = format(v) end)
	local iconScale
	if HUD_ON and icon then
		local an, size = icon.AnchorPoint, icon.Size
		icon.Position += UDim2.new(size.X.Scale * (0.5 - an.X), size.X.Offset * (0.5 - an.X), size.Y.Scale * (0.5 - an.Y), size.Y.Offset * (0.5 - an.Y))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		iconScale = Instance.new("UIScale")
		iconScale.Name = "Bump"
		iconScale.Parent = icon
	end
	local target, usual, tween
	return function(value)
		value = tonumber(value) or 0
		if target == nil or not HUD_ON then
			target = value
			shown.Value = value
			label.Text = format(value)
			return
		end
		local delta = value - target
		target = value
		if delta == 0 then return end
		if tween then tween:Cancel() end
		tween = TweenService:Create(shown, COUNT, { Value = value })
		tween:Play()
		if delta > 0 then
			local big = usual == nil or delta >= usual * BIG_GAIN
			usual = usual and (usual * 0.8 + delta * 0.2) or delta
			if big and iconScale then
				local up = TweenService:Create(iconScale, BUMP_UP, { Scale = BUMP })
				up.Completed:Once(function() TweenService:Create(iconScale, BUMP_DOWN, { Scale = 1 }):Play() end)
				up:Play()
			end
		end
	end
end

-- the strength icon is a flexed arm (💪) instead of the rod picture
local function muscleIcon(icon)
	if not icon then return end
	if icon:IsA("ImageLabel") or icon:IsA("ImageButton") then
		icon.ImageTransparency = 1
	elseif icon:IsA("TextLabel") or icon:IsA("TextButton") then
		icon.Text = ""
	end
	local pic = require(RS:WaitForChild("GameConfig")).STRENGTH_ICON or ""
	local want = pic ~= "" and "ImageLabel" or "TextLabel"
	local t = icon:FindFirstChild("Muscle")
	if t and t.ClassName ~= want then t:Destroy() t = nil end
	t = t or Instance.new(want)
	t.Name = "Muscle"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(1.2, 1.2)
	if want == "ImageLabel" then
		t.Image = pic
		t.ScaleType = Enum.ScaleType.Fit
	else
		t.Text = "💪"
		t.TextScaled = true
		t.Font = Enum.Font.SourceSans
	end
	t.ZIndex = icon.ZIndex + 1
	t.Parent = icon
	-- no 3D rod under the arm
	-- and none of the old picture: the icon is a Face image plus Outline copies of it
	local function noRod(c)
		if c.Name == "FishIcon" then task.defer(function() c:Destroy() end) return end
		if c ~= t and c:IsA("GuiObject") then
			c.Visible = false
			c:GetPropertyChangedSignal("Visible"):Connect(function() if c.Visible then c.Visible = false end end)
		end
	end
	for _, c in ipairs(icon:GetChildren()) do noRod(c) end
	icon.ChildAdded:Connect(noRod)
end

task.spawn(function()
	muscleIcon(stats:FindFirstChild("SpeedValueIcon"))
	local set = counter(speedValue, stats:FindFirstChild("SpeedValueIcon"), function(v) return short(math.floor(v + 0.5)) end)
	local function refresh()
		set(math.floor(tonumber(plr:GetAttribute("Speed")) or 1))
	end
	plr:GetAttributeChangedSignal("Speed"):Connect(refresh)
	refresh()
end)

task.spawn(function()
	local wallet = plr:WaitForChild("wallet", 30)
	local coins = wallet and wallet:WaitForChild("Coins", 15)
	if not coins then
		cashValue.Text = "$0"
		return
	end
	local set = counter(cashValue, stats:FindFirstChild("CashValueIcon"), function(v) return "$" .. short(math.floor(v + 0.5)) end)
	local function refresh() set(coins.Value) end
	coins.Changed:Connect(refresh)
	refresh()
end)

local STACK_H = stack.Size.Y.Offset
local STACK_W = stack.Size.X.Offset
local STATS_H = stats.Size.Y.Offset
local TILES_H = tiles.Size.Y.Offset
local JUMP_CLEAR = 96 -- phone jump button: 70 px tall, 20 px above the bottom edge (bottom-right)

-- height actually used by the tiles inside a column (the right column has empty room at the bottom)
local function contentHeight(root, fallback)
	local h = 0
	for _, c in ipairs(root:GetChildren()) do
		if c:IsA("GuiObject") and c.Visible then
			h = math.max(h, c.Position.Y.Offset + c.Size.Y.Offset * (1 - c.AnchorPoint.Y))
		end
	end
	return h > 0 and h or fallback
end

local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local k = math.clamp(vp.Y / REF_H, 0.62, 1.25)
	local small = math.min(vp.X, vp.Y) < 500
	local inset = math.max(GuiService:GetGuiInset().Y, GuiService.TopbarInset.Max.Y)
	local lift = small and (math.floor(math.min(vp.X, vp.Y) * 0.15) + 14) or 0
	local footer = tonumber(stats:GetAttribute("FriendBoostFooterReserve")) or 0
	local statsDisplayScale = math.clamp(tonumber(stats:GetAttribute("StatsDisplayScale")) or 1, 0.25, 1.25)
	local tilesH = contentHeight(tiles, TILES_H)
	local side = false -- phones in landscape: counters next to the left column
	if small then
		-- phones: both columns start right under the top bar and use the height down to the thumbstick /
		-- jump button area; the cash + strength counters sit next to the left column instead of under it
		local roomL = vp.Y - inset - 8 - lift - footer
		local roomR = vp.Y - inset - 8 - math.max(lift, JUMP_CLEAR)
		k = math.clamp(math.min(roomL / STACK_H, roomR / tilesH), 0.3, 0.62)
		local statsRight = base.stack.X.Offset + STACK_W * k + 10 + 370 * k * statsDisplayScale
		side = vp.X > vp.Y and statsRight < vp.X * 0.5
		if not side then -- portrait / very narrow: counters under the left column (as before)
			k = math.clamp(roomL / (STACK_H + STATS_H + 30), 0.3, 0.62)
		end
	else
		-- medium screens: the left column (centred) and the counters under it must not overlap,
		-- and the columns must stay under the top bar
		local fitV = (vp.Y / 2 - 13 - footer) / (STACK_H / 2 + STATS_H * statsDisplayScale)
		local fitTop = (vp.Y / 2 - 7 - inset) / (math.max(STACK_H, TILES_H) / 2)
		k = math.max(0.45, math.min(k, fitV, fitTop))
	end

	if stackScale then stackScale.Scale = k end
	for _, root in ipairs({ stack, tiles }) do
		for _, st in ipairs(root:GetDescendants()) do
			local base = st:IsA("UIStroke") and st:GetAttribute("BaseThickness")
			if base then st.Thickness = math.max(1, math.floor(base * k / EDIT_K + 0.5)) end
		end
	end
	if statScale then statScale.Scale = k * statsDisplayScale end
	if tileScale then tileScale.Scale = k end

	if small then
		local top = math.floor(inset + 4)
		stack.Position = UDim2.new(base.stack.X.Scale, base.stack.X.Offset, 0, top + math.floor(STACK_H * k / 2))
		if side then
			tiles.Position = UDim2.new(base.tiles.X.Scale, base.tiles.X.Offset, 0, top + math.floor(TILES_H * k / 2))
			local stackRight = base.stack.X.Offset + math.ceil(STACK_W * k) + 10
			stats.Position = UDim2.new(0, stackRight, 0, top + math.floor(STACK_H * k) - footer)
		else
			tiles.Position = base.tiles
			stats.Position = base.stats - UDim2.fromOffset(0, lift + footer)
		end
	else
		stack.Position = base.stack
		tiles.Position = base.tiles
		stats.Position = base.stats - UDim2.fromOffset(0, footer)
	end

	if note then note.TextSize = math.floor(base.note * k) end
end

fit()
do
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watch(workspace.CurrentCamera)
		fit()
	end)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	stats:GetAttributeChangedSignal("FriendBoostFooterReserve"):Connect(fit)
	stats:GetAttributeChangedSignal("StatsDisplayScale"):Connect(fit)
	task.delay(1, fit)
	task.delay(3, fit)
end

do
	local Lighting = game:GetService("Lighting")
	local lastHide = nil
	local function sidePanelOpen()
		local pg = plr:FindFirstChild("PlayerGui")
		for _, pair in ipairs({ { "ActivePetsGui", "ActivePets" } }) do
			local g = pg and pg:FindFirstChild(pair[1])
			local s = g and g:FindFirstChild(pair[2])
			if s and s.Visible then return true end
		end
		return false
	end
	local function apply(blur)
		local cam = workspace.CurrentCamera
		local small = cam and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 500
		local hide = (small and blur and blur.Enabled) and true or false
		if hide == lastHide then return end
		lastHide = hide
		stack.Visible = not hide
		tiles.Visible = not hide and not sidePanelOpen()
		stats.Visible = not hide

	end
	local function hook(blur)
		blur:GetPropertyChangedSignal("Enabled"):Connect(function() apply(blur) end)
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() apply(blur) end) end
		apply(blur)
	end
	local existing = Lighting:FindFirstChild("PanelBlur")
	if existing then hook(existing) end
	Lighting.ChildAdded:Connect(function(c)
		if c.Name == "PanelBlur" then hook(c) end
	end)
end
