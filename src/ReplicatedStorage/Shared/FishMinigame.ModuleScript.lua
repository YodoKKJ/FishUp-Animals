-- A/D timing minigame: one key at a time, a ring closes on it, press when it reaches the guide.
-- A rainbow ball flies in a curve from key to key. Everything is built once and reused.
-- v2: floating texts / sparks / key outlines fully fade and hide (no leftovers between runs),
--     every run starts from a clean screen, no busy-wait loop, fewer per-frame property writes.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local Cfg = require(RS:WaitForChild("FishingConfig"))

local M = {}
local plr = Players.LocalPlayer
local FONT = Cfg.FONT
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(18, 16, 20)
local RED = Color3.fromRGB(255, 60, 60)
local GOLD = Color3.fromRGB(255, 215, 60)
local HEART_OFF = Color3.fromRGB(90, 80, 90)
local RING_FROM = 2.4
local PERFECT_FROM = Cfg.MINIGAME_PERFECT_FROM
-- v3 pace: the ring closes faster, less dead time between keys, quicker ball
local PACE = 0.8 -- multiplies the ring time from the config
local KEY_GAP = math.max(0.14, (Cfg.MINIGAME_KEY_GAP or 0.3) * 0.55)
local START_DELAY = 0.2

-- combo click: the "tick"/"click" sound, pitched up with every hit in a row
local comboSound
do
	local ok, SharedCfg = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("Config")) end)
	local sounds = ok and type(SharedCfg) == "table" and SharedCfg.Sounds or {}
	local entry = (sounds.Ui or {}).click or (sounds.Game or {}).tick or (sounds.Ui or {}).tick or (sounds.Game or {}).click
	local id = entry and entry.id
	if type(id) == "number" and id > 0 then id = "rbxassetid://" .. math.floor(id) end
	if type(id) == "string" and id:match("^%d+$") then id = "rbxassetid://" .. id end
	if type(id) == "string" and id ~= "" and id ~= "0" then
		comboSound = Instance.new("Sound")
		comboSound.Name = "MinigameCombo"
		comboSound.SoundId = id
		comboSound.Volume = math.min(1, (entry.volume or 0.5) * 1.2)
		comboSound.Parent = game:GetService("SoundService")
	end
end
local function playCombo(n)
	if not comboSound then return end
	comboSound.PlaybackSpeed = 1 + math.min(n, 12) * 0.07
	comboSound.TimePosition = 0
	comboSound:Play()
end

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return make("UICorner", { CornerRadius = r or UDim.new(0.5, 0) }, o) end
local function stroke(o, th, col, tr)
	return make("UIStroke", { Thickness = th or 3, Color = col or BLACK, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local gui = make("ScreenGui", { Name = "FishMinigame", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8, Enabled = false }, plr:WaitForChild("PlayerGui"))

-- top panel
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromScale(0.34, 0.12),
	BackgroundColor3 = BLACK, BackgroundTransparency = 0.12, BorderSizePixel = 0,
}, gui)
corner(panel, UDim.new(0.22, 0))
local panelStroke = stroke(panel, 4, WHITE)
local panelScale = make("UIScale", { Scale = 1 }, panel)
make("UIAspectRatioConstraint", { AspectRatio = 4.4 }, panel)
local tip = make("TextLabel", {
	Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.34), BackgroundTransparency = 1,
	Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "A and D at the right time!",
}, panel)
local track = make("Frame", {
	Position = UDim2.fromScale(0.05, 0.52), Size = UDim2.fromScale(0.66, 0.3), BackgroundColor3 = Color3.fromRGB(60, 56, 66), BorderSizePixel = 0,
}, panel)
corner(track)
local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
corner(fill)
make("Frame", { Position = UDim2.fromScale(0.04, 0.15), Size = UDim2.fromScale(0.92, 0.25), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0 }, fill)
local hearts = {}
for i = 1, 3 do
	local h = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77 + (i - 1) * 0.08, 0.67), Size = UDim2.fromScale(0.09, 0.42),
		BackgroundTransparency = 1, Font = FONT, Text = "♥", TextScaled = true, TextColor3 = RED,
	}, panel)
	stroke(h, 2, WHITE)
	hearts[i] = { label = h, scale = make("UIScale", { Scale = 1 }, h) }
end

-- key widgets (two, so one can fade out while the next one appears)
local keys = {}
for i = 1, 2 do
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.13, 0.13), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1, Visible = false, ZIndex = 4,
	}, gui)
	local guide = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 4,
		Size = UDim2.fromScale(RING_FROM - (RING_FROM - 1) * PERFECT_FROM, RING_FROM - (RING_FROM - 1) * PERFECT_FROM),
	}, holder)
	corner(guide)
	stroke(guide, 4, BLACK, 0.55)
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5 }, holder)
	corner(ring)
	local ringStroke = stroke(ring, 5, BLACK)
	local circle = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 6,
	}, holder)
	corner(circle)
	local circleStroke = stroke(circle, 3, WHITE)
	local cScale = make("UIScale", { Scale = 1 }, circle)
	local letter = make("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "A", ZIndex = 7,
	}, circle)
	make("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0) }, letter)
	keys[i] = {
		holder = holder, guide = guide, ring = ring, ringStroke = ringStroke, ringGold = false,
		circle = circle, circleStroke = circleStroke, scale = cScale, letter = letter, token = 0,
	}
end

-- floating result texts + sparks (pools)
local texts = {}
for i = 1, 4 do
	local t = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.06), BackgroundTransparency = 1, Font = FONT, TextScaled = true,
		TextColor3 = WHITE, Visible = false, ZIndex = 9,
	}, gui)
	local s = stroke(t, 3, BLACK)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	texts[i] = { label = t, stroke = s, token = 0, scale = make("UIScale", { Scale = 1 }, t) }
end

-- combo counter (under the panel)
local comboLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromScale(0.3, 0.075),
	BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = GOLD, Text = "", Visible = false, ZIndex = 9,
}, gui)
local comboStroke = stroke(comboLabel, 4, BLACK)
comboStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
local comboScale = make("UIScale", { Scale = 1 }, comboLabel)

-- shockwave rings (pool) and a full-screen flash
local waves = {}
for i = 1, 4 do
	local w = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.13, 0.13), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1, Visible = false, ZIndex = 8,
	}, gui)
	corner(w)
	waves[i] = { frame = w, stroke = stroke(w, 6, WHITE), token = 0 }
end
local flash = make("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Visible = false,
}, gui)
local sparks = {}
for i = 1, 26 do
	local s = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.018, 0.018), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 8,
	}, gui)
	corner(s)
	sparks[i] = { frame = s, token = 0 }
end

-- rainbow ball + trail
local ball = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.05, 0.05), SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 10, Visible = false,
}, gui)
corner(ball)
stroke(ball, 2, WHITE)
local ballScale = make("UIScale", { Scale = 1 }, ball)
local shine = make("Frame", {
	Position = UDim2.fromScale(0.2, 0.15), Size = UDim2.fromScale(0.35, 0.3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 11,
}, ball)
corner(shine)
local TRAIL_N = 9
local trail = {}
for i = 1, TRAIL_N do
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.05 * (1 - i * 0.085), 0.05 * (1 - i * 0.085)), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.15 + i * 0.08, BorderSizePixel = 0, ZIndex = 9 - math.floor(i / 5), Visible = false,
	}, gui)
	corner(f)
	trail[i] = { frame = f, pos = Vector2.zero }
end

-- touch buttons
local touch = {}
for i, l in ipairs({ "A", "D" }) do
	local b = make("TextButton", {
		AnchorPoint = Vector2.new(i == 1 and 0 or 1, 1), Position = UDim2.fromScale(i == 1 and 0.04 or 0.96, 0.92),
		Size = UDim2.fromScale(0.22, 0.22), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = BLACK,
		Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = l, AutoButtonColor = false, Visible = false, ZIndex = 12,
	}, gui)
	corner(b)
	stroke(b, 4, WHITE)
	make("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0) }, b)
	touch[l] = b
end

-- ===== helpers =====
local INFO_POP = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local INFO_FADE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local INFO_SHAKE = TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
local INFO_SPARK = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local INFO_TEXT = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local INFO_SPAWN = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HIDDEN = { Transparency = 1 }
local TEXT_GONE = { TextTransparency = 1 }
local BG_GONE = { BackgroundTransparency = 1 }
local ROT_ZERO = { Rotation = 0 }
local SCALE_ONE = { Scale = 1 }
local SCALE_POP = { Scale = 1.5 }

local function tween(o, info, goal)
	local tw = TweenService:Create(o, info, goal)
	tw:Play()
	return tw
end

local function px(scalePos: Vector2): Vector2
	local s = gui.AbsoluteSize
	return Vector2.new(scalePos.X * s.X, scalePos.Y * s.Y)
end

local sparkNext, textNext = 0, 0
local function burst(at: Vector2, perfect: boolean)
	local n = perfect and 18 or 10
	local h = gui.AbsoluteSize.Y
	local hueBase = os.clock()
	for i = 1, n do
		sparkNext = sparkNext % #sparks + 1
		local sp = sparks[sparkNext]
		local s = sp.frame
		sp.token += 1
		local mine = sp.token
		local gold = perfect and i > 10
		s.BackgroundColor3 = gold and GOLD or Color3.fromHSV((i / 10 + hueBase) % 1, 0.75, 1)
		s.Position = UDim2.fromOffset(at.X, at.Y)
		s.BackgroundTransparency = 0
		s.Visible = true
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local d = h * (0.07 + math.random() * 0.06) * (gold and 1.4 or 1)
		tween(s, INFO_SPARK, { Position = UDim2.fromOffset(at.X + math.cos(a) * d, at.Y + math.sin(a) * d), BackgroundTransparency = 1 })
			.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and sp.token == mine then s.Visible = false end
			end)
	end
end

local function floatText(at: Vector2, text: string, colour: Color3)
	textNext = textNext % #texts + 1
	local ft = texts[textNext]
	local t = ft.label
	ft.token += 1
	local mine = ft.token
	t.Text = text
	t.TextColor3 = colour
	t.TextTransparency = 0
	ft.stroke.Transparency = 0
	t.Position = UDim2.fromOffset(at.X, at.Y - gui.AbsoluteSize.Y * 0.08)
	t.Rotation = math.random(-8, 8)
	t.Visible = true
	ft.scale.Scale = 1.7
	tween(ft.scale, INFO_SPAWN, SCALE_ONE)
	-- the outline fades with the text (before, only the fill faded and black "MISS" outlines stayed on screen)
	tween(ft.stroke, INFO_TEXT, HIDDEN)
	tween(t, INFO_TEXT, { Position = UDim2.fromOffset(at.X, at.Y - gui.AbsoluteSize.Y * 0.16), TextTransparency = 1 })
		.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and ft.token == mine then t.Visible = false end
		end)
end

local INFO_WAVE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local INFO_FLASH = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local INFO_PUNCH = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local waveNext = 0
local function shockwave(at: Vector2, colour: Color3, size: number)
	waveNext = waveNext % #waves + 1
	local w = waves[waveNext]
	w.token += 1
	local mine = w.token
	w.frame.Position = UDim2.fromOffset(at.X, at.Y)
	w.frame.Size = UDim2.fromScale(0.13, 0.13)
	w.stroke.Color = colour
	w.stroke.Transparency = 0
	w.frame.Visible = true
	tween(w.frame, INFO_WAVE, { Size = UDim2.fromScale(0.13 * size, 0.13 * size) })
	tween(w.stroke, INFO_WAVE, HIDDEN).Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and w.token == mine then w.frame.Visible = false end
	end)
end
local flashToken = 0
local function screenFlash(colour: Color3, strength: number)
	flashToken += 1
	local mine = flashToken
	flash.BackgroundColor3 = colour
	flash.BackgroundTransparency = 1 - strength
	flash.Visible = true
	tween(flash, INFO_FLASH, BG_GONE).Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and flashToken == mine then flash.Visible = false end
	end)
end
local function punch(scaleObj, amount: number)
	scaleObj.Scale = amount
	tween(scaleObj, INFO_PUNCH, SCALE_ONE)
end
-- camera shake on top of whatever camera script runs (applied after it, nothing accumulates)
local shake = 0
local function shakeStep(dt)
	if shake <= 0.001 then return end
	local cam = workspace.CurrentCamera
	local t = os.clock()
	local a = math.rad(shake)
	cam.CFrame = cam.CFrame * CFrame.Angles(math.sin(t * 61) * a, math.cos(t * 53) * a, math.sin(t * 47) * a * 0.5)
	shake *= math.exp(-14 * dt)
end
local function kickCam(deg: number)
	shake = math.max(shake, deg)
end

-- hide every transient effect right now (start and end of each run)
local function clearEffects()
	comboLabel.Visible = false
	flash.Visible = false
	for _, w in ipairs(waves) do
		w.token += 1
		w.frame.Visible = false
	end
	for _, ft in ipairs(texts) do
		ft.token += 1
		ft.label.Visible = false
		ft.label.TextTransparency = 1
		ft.stroke.Transparency = 1
	end
	for _, sp in ipairs(sparks) do
		sp.token += 1
		sp.frame.Visible = false
	end
	for _, k in ipairs(keys) do
		k.token += 1
		k.holder.Visible = false
	end
	ball.Visible = false
	for _, tr in ipairs(trail) do tr.frame.Visible = false end
end

-- ===== run =====
-- params: { keys = hits needed, window = seconds per key, accent = Color3 }
-- cb: { hit = function(perfect), miss = function(misses) }  -> returns true (caught) / false (line snapped)
local running = false
local session = 0
local wake: (() -> ())? = nil

function M.run(params, cb)
	if running then return false end
	running = true
	session += 1
	local mySession = session
	cb = cb or {}
	local need = math.max(1, params.keys or 5)
	local window = (params.window or 1) * PACE
	local combo = 0
	local accent = params.accent or Color3.fromRGB(255, 210, 60)

	clearEffects()
	panelStroke.Color = accent
	fill.BackgroundColor3 = accent
	fill.Size = UDim2.fromScale(0, 1)
	for _, h in ipairs(hearts) do
		h.label.TextColor3 = RED
		h.label.TextTransparency = 0
		h.scale.Scale = 1
	end
	local isTouch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local pad = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
	tip.Text = isTouch and "Tap at the right time!" or pad and "LB and RB at the right time!" or "A and D at the right time!"
	touch.A.Visible, touch.D.Visible = isTouch, isTouch
	gui.Enabled = true

	local progress, misses = 0, 0
	local result = nil
	local current -- { k = key widget, letter, t0, pos (scale) }
	local prevLetter, prevLetter2 = nil, nil
	local lastPos = Vector2.new(0.5, 0.2)
	local slot = 0
	local ballFrom, ballTo, ballCtrl, flyT0 = nil, nil, nil, 0
	local flying = false
	local ballPos = px(Vector2.new(0.5, 0.2))
	local FLY = 0.17
	shake = 0
	RunService:BindToRenderStep("FishMinigameShake", Enum.RenderPriority.Camera.Value + 5, shakeStep)
	ball.Visible = true
	for _, tr in ipairs(trail) do
		tr.pos = ballPos
		tr.frame.Position = UDim2.fromOffset(ballPos.X, ballPos.Y)
		tr.frame.Visible = true
	end

	local thread = coroutine.running()
	local woken = false
	local function finish()
		if woken then return end
		woken = true
		wake = nil
		task.spawn(thread)
	end
	wake = finish

	local function pickLetter()
		local l = math.random() < 0.5 and "A" or "D"
		if prevLetter and prevLetter == prevLetter2 then l = prevLetter == "A" and "D" or "A" end
		prevLetter2, prevLetter = prevLetter, l
		return l
	end
	local function pickPos()
		local aspect = gui.AbsoluteSize.X / math.max(1, gui.AbsoluteSize.Y)
		for _ = 1, 20 do
			local p = Vector2.new(0.3 + math.random() * 0.4, 0.34 + math.random() * 0.36)
			local d = Vector2.new((p.X - lastPos.X) * aspect, p.Y - lastPos.Y).Magnitude
			if d > 0.22 then return p end
		end
		return Vector2.new(1 - lastPos.X, 0.5)
	end
	local function spawnKey()
		if not running or session ~= mySession or result ~= nil then return end
		slot = slot % #keys + 1
		local k = keys[slot]
		k.token += 1
		local letter = pickLetter()
		local p = pickPos()
		lastPos = p
		k.holder.Position = UDim2.fromScale(p.X, p.Y)
		k.letter.Text = letter
		k.letter.TextColor3 = WHITE
		k.letter.TextTransparency = 0
		k.circle.BackgroundColor3 = BLACK
		k.circle.BackgroundTransparency = 0
		k.circle.Rotation = 0
		k.circleStroke.Transparency = 0
		k.scale.Scale = 0.5
		k.ring.Size = UDim2.fromScale(RING_FROM, RING_FROM)
		k.ringStroke.Transparency = 0
		k.ringStroke.Color = BLACK
		k.ringGold = false
		k.guide.Visible = true
		k.holder.Visible = true
		tween(k.scale, INFO_SPAWN, SCALE_ONE)
		-- the ball flies there in a curve (fast start, soft landing)
		local h = gui.AbsoluteSize.Y
		ballFrom = ballPos
		ballTo = px(p)
		local mid = (ballFrom + ballTo) / 2
		local dir = ballTo - ballFrom
		local perp = Vector2.new(-dir.Y, dir.X)
		perp = perp.Magnitude > 1 and perp.Unit or Vector2.new(0, -1)
		ballCtrl = mid + perp * (math.random() < 0.5 and -1 or 1) * math.min(dir.Magnitude * 0.45, h * 0.25)
		flyT0 = os.clock()
		flying = true
		current = { k = k, letter = letter, t0 = os.clock(), pos = p }
	end
	local function fadeKey(k)
		tween(k.circle, INFO_FADE, BG_GONE)
		tween(k.letter, INFO_FADE, TEXT_GONE)
		tween(k.circleStroke, INFO_FADE, HIDDEN)
	end
	local function finishKey(ok, perfect)
		local c = current
		current = nil
		if not c then return end
		local k = c.k
		local mine = k.token
		k.guide.Visible = false
		k.ringStroke.Transparency = 1
		local at = px(c.pos)
		if ok then
			combo += 1
			k.circle.BackgroundColor3 = WHITE
			k.letter.TextColor3 = BLACK
			tween(k.scale, INFO_POP, SCALE_POP)
			fadeKey(k)
			burst(at, perfect)
			if combo >= 3 then burst(at, true) end -- hot streak: double the sparks
			shockwave(at, perfect and GOLD or WHITE, perfect and 3.2 or 2.2)
			if perfect then
				shockwave(at, Color3.fromHSV((os.clock() * 0.7) % 1, 0.7, 1), 4.2)
				screenFlash(GOLD, 0.28)
			end
			floatText(at, perfect and "PERFECT!" or "GOOD!", perfect and GOLD or WHITE)
			progress += 1 -- every hit counts 1: the number of hits is set by the animal's rarity
			tween(fill, INFO_POP, { Size = UDim2.fromScale(math.clamp(progress / need, 0, 1), 1) })
			fill.BackgroundColor3 = WHITE
			tween(fill, INFO_FLASH, { BackgroundColor3 = accent })
			punch(panelScale, perfect and 1.1 or 1.05)
			kickCam(perfect and 0.9 or 0.45)
			playCombo(combo)
			-- combo counter
			if combo >= 2 then
				comboLabel.Text = ("COMBO x%d"):format(combo)
				comboLabel.TextColor3 = combo >= 8 and Color3.fromHSV((os.clock() * 0.9) % 1, 0.75, 1) or combo >= 5 and Color3.fromRGB(255, 120, 40) or GOLD
				comboLabel.TextTransparency = 0
				comboStroke.Transparency = 0
				comboLabel.Rotation = math.random(-5, 5)
				comboLabel.Visible = true
				punch(comboScale, 1.35 + math.min(combo, 10) * 0.04)
			end
			if cb.hit then task.spawn(cb.hit, perfect) end
		else
			if combo >= 3 then
				comboLabel.Text = "COMBO BREAK"
				comboLabel.TextColor3 = RED
				comboLabel.Rotation = -6
				punch(comboScale, 1.3)
				local before = comboLabel.Text
				task.delay(0.6, function()
					if comboLabel.Text == before then
						tween(comboLabel, INFO_FADE, TEXT_GONE)
						tween(comboStroke, INFO_FADE, HIDDEN)
					end
				end)
			else
				comboLabel.Visible = false
			end
			combo = 0
			screenFlash(RED, 0.32)
			kickCam(1.3)
			punch(panelScale, 0.94)
			misses += 1
			k.circle.BackgroundColor3 = RED
			k.circle.Rotation = 22
			tween(k.circle, INFO_SHAKE, ROT_ZERO)
			task.delay(0.3, function()
				if k.token == mine then fadeKey(k) end
			end)
			local heart = hearts[4 - misses]
			if heart then
				heart.label.TextColor3 = HEART_OFF
				heart.scale.Scale = 1.6
				tween(heart.scale, INFO_SHAKE, SCALE_ONE)
			end
			floatText(at, "MISS", RED)
			if cb.miss then task.spawn(cb.miss, misses) end
		end
		task.delay(0.4, function() if k.token == mine then k.holder.Visible = false end end)
		if progress >= need then
			result = true
			-- the bar is full: one big burst on the panel
			local pc = panel.AbsolutePosition + panel.AbsoluteSize / 2
			local center = Vector2.new(pc.X, pc.Y) + Vector2.new(0, gui.AbsoluteSize.Y * 0.04)
			burst(center, true)
			burst(center, true)
			shockwave(center, accent, 5)
			screenFlash(WHITE, 0.45)
			punch(panelScale, 1.18)
			kickCam(1.2)
			floatText(center + Vector2.new(0, gui.AbsoluteSize.Y * 0.16), "GOT IT!", GOLD)
			finish()
		elseif misses >= Cfg.MINIGAME_MAX_MISSES then
			result = false
			finish()
		else
			task.delay(KEY_GAP, spawnKey)
		end
	end
	local function press(letter)
		if not current then return end
		if letter == current.letter then
			local e = (os.clock() - current.t0) / window
			finishKey(true, e >= PERFECT_FROM)
		else
			finishKey(false, false)
		end
	end

	local MAP = {
		[Enum.KeyCode.A] = "A", [Enum.KeyCode.Left] = "A", [Enum.KeyCode.ButtonL1] = "A", [Enum.KeyCode.DPadLeft] = "A",
		[Enum.KeyCode.D] = "D", [Enum.KeyCode.Right] = "D", [Enum.KeyCode.ButtonR1] = "D", [Enum.KeyCode.DPadRight] = "D",
	}
	local function action(_, st, input)
		if st ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
		local l = MAP[input.KeyCode]
		if input.UserInputType == Enum.UserInputType.MouseButton1 then l = "A" end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then l = "D" end
		if l then press(l) end
		return Enum.ContextActionResult.Sink
	end
	CAS:BindActionAtPriority("FishMinigame", action, false, Enum.ContextActionPriority.High.Value + 50,
		Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.W, Enum.KeyCode.S,
		Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
		Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2)
	local touchConns = {}
	if isTouch then
		for l, b in pairs(touch) do
			table.insert(touchConns, b.Activated:Connect(function()
				b.BackgroundColor3 = WHITE
				b.TextColor3 = BLACK
				task.delay(0.1, function() b.BackgroundColor3 = BLACK b.TextColor3 = WHITE end)
				press(l)
			end))
		end
	end

	local conn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		-- ring + timeout
		local cur = current
		if cur then
			local e = (now - cur.t0) / window
			local s = RING_FROM - (RING_FROM - 1) * math.clamp(e, 0, 1)
			local k = cur.k
			k.ring.Size = UDim2.fromScale(s, s)
			local gold = e >= PERFECT_FROM
			if gold ~= k.ringGold then
				k.ringGold = gold
				k.ringStroke.Color = gold and GOLD or BLACK
			end
			if e >= 1 then finishKey(false, false) end
		end
		-- ball: curve flight, then sits in the circle
		if flying then
			local t = math.min(1, (now - flyT0) / FLY)
			local f = 1 - (1 - t) ^ 2
			local a = ballFrom:Lerp(ballCtrl, f)
			local b = ballCtrl:Lerp(ballTo, f)
			ballPos = a:Lerp(b, f)
			if t >= 1 then flying = false end
		end
		-- ball + trail only show while flying, so they never cover the letter on the key
		if ball.Visible ~= flying then
			ball.Visible = flying
			for _, tr in ipairs(trail) do tr.frame.Visible = flying end
		end
		ball.Position = UDim2.fromOffset(ballPos.X, ballPos.Y)
		local hue = (now * 1.3) % 1
		ball.BackgroundColor3 = Color3.fromHSV(hue, 0.8, 1)
		ball.BackgroundTransparency = ((now * 12) % 1) < 0.5 and 0 or 0.3
		ballScale.Scale = 1 + math.sin(now * 14) * 0.1
		local prev = ballPos
		local k = 1 - math.exp(-28 * dt)
		for i = 1, TRAIL_N do
			local tr = trail[i]
			local np = tr.pos:Lerp(prev, k)
			-- skip writes once the trail piece has settled on the ball
			if (np - tr.pos).Magnitude > 0.05 then
				tr.pos = np
				tr.frame.Position = UDim2.fromOffset(np.X, np.Y)
			end
			tr.frame.BackgroundColor3 = Color3.fromHSV((hue - i * 0.05) % 1, 0.8, 1)
			prev = tr.pos
		end
	end)

	-- start: ball comes out from under the panel
	task.delay(START_DELAY, spawnKey)
	if result == nil and running then coroutine.yield() end -- woken by finish() or M.cancel()

	conn:Disconnect()
	RunService:UnbindFromRenderStep("FishMinigameShake")
	shake = 0
	for _, c in ipairs(touchConns) do c:Disconnect() end
	CAS:UnbindAction("FishMinigame")
	current = nil
	task.wait(0.45)
	-- only clean up if no newer run has started meanwhile
	if session == mySession then
		gui.Enabled = false
		clearEffects()
		running = false
	end
	return result == true
end

function M.cancel()
	running = false
	if wake then wake() end
end

return M
