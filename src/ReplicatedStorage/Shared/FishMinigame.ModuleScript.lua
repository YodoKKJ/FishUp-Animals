-- One-button timing minigame: a circle appears, a ring closes on it; click / tap / any key to hit.
-- Hitting while the ring is gold counts as PERFECT. Only letting the ring close completely is a miss.
-- A rainbow ball flies in a curve from key to key. Everything is built once and reused.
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
local RING_FROM = 2.4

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
make("UIAspectRatioConstraint", { AspectRatio = 4.4 }, panel)
local tip = make("TextLabel", {
	Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.34), BackgroundTransparency = 1,
	Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "CLICK when the ring turns GOLD!",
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
	hearts[i] = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.77 + (i - 1) * 0.08, 0.67), Size = UDim2.fromScale(0.09, 0.42),
		BackgroundTransparency = 1, Font = FONT, Text = "♥", TextScaled = true, TextColor3 = RED,
	}, panel)
	stroke(hearts[i], 2, WHITE)
	make("UIScale", { Scale = 1 }, hearts[i])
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
		Size = UDim2.fromScale(RING_FROM - (RING_FROM - 1) * Cfg.MINIGAME_PERFECT_FROM, RING_FROM - (RING_FROM - 1) * Cfg.MINIGAME_PERFECT_FROM),
	}, holder)
	corner(guide)
	stroke(guide, 5, Color3.fromRGB(255, 215, 60), 0.35)
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5 }, holder)
	corner(ring)
	local ringStroke = stroke(ring, 5, BLACK)
	local circle = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 6,
	}, holder)
	corner(circle)
	stroke(circle, 3, WHITE)
	local cScale = make("UIScale", { Scale = 1 }, circle)
	local letter = make("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "A", ZIndex = 7,
	}, circle)
	make("UIPadding", { PaddingTop = UDim.new(0.3, 0), PaddingBottom = UDim.new(0.3, 0), PaddingLeft = UDim.new(0.1, 0), PaddingRight = UDim.new(0.1, 0) }, letter)
	keys[i] = { holder = holder, guide = guide, ring = ring, ringStroke = ringStroke, circle = circle, scale = cScale, letter = letter, token = 0 }
end

-- floating result texts + sparkles (pools)
local texts = {}
for i = 1, 3 do
	local t = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.06), BackgroundTransparency = 1, Font = FONT, TextScaled = true,
		TextColor3 = WHITE, Visible = false, ZIndex = 9,
	}, gui)
	stroke(t, 3, BLACK).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	texts[i] = t
end
local sparks = {}
for i = 1, 26 do
	local s = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.018, 0.018), SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 8,
	}, gui)
	corner(s)
	sparks[i] = s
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
local trail = {}
for i = 1, 9 do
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

local function px(scalePos: Vector2): Vector2
	local s = gui.AbsoluteSize
	return Vector2.new(scalePos.X * s.X, scalePos.Y * s.Y)
end

local sparkNext, textNext = 0, 0
local function burst(at: Vector2, perfect: boolean)
	local n = perfect and 18 or 10
	local h = gui.AbsoluteSize.Y
	for i = 1, n do
		sparkNext = sparkNext % #sparks + 1
		local s = sparks[sparkNext]
		local gold = perfect and i > 10
		s.BackgroundColor3 = gold and Color3.fromRGB(255, 215, 60) or Color3.fromHSV((i / 10 + os.clock()) % 1, 0.75, 1)
		s.Position = UDim2.fromOffset(at.X, at.Y)
		s.BackgroundTransparency = 0
		s.Visible = true
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local d = h * (0.07 + math.random() * 0.06) * (gold and 1.4 or 1)
		TweenService:Create(s, INFO_SPARK, { Position = UDim2.fromOffset(at.X + math.cos(a) * d, at.Y + math.sin(a) * d), BackgroundTransparency = 1 }):Play()
	end
end
local function floatText(at: Vector2, text: string, colour: Color3)
	textNext = textNext % #texts + 1
	local t = texts[textNext]
	t.Text = text
	t.TextColor3 = colour
	t.TextTransparency = 0
	t.Position = UDim2.fromOffset(at.X, at.Y - gui.AbsoluteSize.Y * 0.08)
	t.Visible = true
	TweenService:Create(t, INFO_TEXT, { Position = UDim2.fromOffset(at.X, at.Y - gui.AbsoluteSize.Y * 0.16), TextTransparency = 1 }):Play()
end

-- ===== run =====
-- params: { keys = hits needed, window = seconds per key, accent = Color3 }
-- cb: { hit = function(perfect), miss = function(misses) }  -> returns true (caught) / false (line snapped)
local running = false
function M.run(params, cb)
	if running then return false end
	running = true
	cb = cb or {}
	local need = math.max(1, params.keys or 5)
	local window = params.window or 1
	local accent = params.accent or Color3.fromRGB(255, 210, 60)
	panelStroke.Color = accent
	fill.BackgroundColor3 = accent
	fill.Size = UDim2.fromScale(0, 1)
	for _, h in ipairs(hearts) do h.TextColor3 = RED h.TextTransparency = 0 end
	local isTouch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local pad = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
	local word = isTouch and "TAP!" or pad and "RT!" or "CLICK!"
	tip.Text = (isTouch and "TAP" or pad and "Press RT" or "CLICK") .. " when the ring turns GOLD!"
	touch.A.Visible, touch.D.Visible = false, false
	gui.Enabled = true

	local progress, misses = 0, 0
	local result = nil
	local current -- { k = key widget, letter, t0, pos (scale) }
	local lastLetters = {}
	local lastPos = Vector2.new(0.5, 0.2)
	local slot = 0
	local ballFrom, ballTo, ballCtrl, flyT0 = nil, nil, nil, 0
	local ballPos = px(Vector2.new(0.5, 0.2))
	local FLY = 0.26
	ball.Visible = true
	for _, tr in ipairs(trail) do tr.pos = ballPos tr.frame.Visible = true end

	local function pickLetter()
		return word
	end
	local function pickPos()
		local aspect = gui.AbsoluteSize.X / math.max(1, gui.AbsoluteSize.Y)
		for _ = 1, 20 do
			local p = Vector2.new(0.38 + math.random() * 0.24, 0.42 + math.random() * 0.2)
			local d = Vector2.new((p.X - lastPos.X) * aspect, p.Y - lastPos.Y).Magnitude
			if d > 0.12 then return p end
		end
		return Vector2.new(1 - lastPos.X, 0.5)
	end
	local function spawnKey()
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
		k.scale.Scale = 0.5
		k.ring.Size = UDim2.fromScale(RING_FROM, RING_FROM)
		k.ringStroke.Transparency = 0
		k.guide.Visible = true
		k.holder.Visible = true
		TweenService:Create(k.scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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
		current = { k = k, letter = letter, t0 = os.clock(), pos = p }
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
			k.circle.BackgroundColor3 = WHITE
			k.letter.TextColor3 = BLACK
			TweenService:Create(k.scale, INFO_POP, { Scale = 1.5 }):Play()
			TweenService:Create(k.circle, INFO_FADE, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(k.letter, INFO_FADE, { TextTransparency = 1 }):Play()
			burst(at, perfect)
			floatText(at, perfect and "PERFECT!" or "GOOD", perfect and Color3.fromRGB(255, 215, 60) or WHITE)
			progress += perfect and Cfg.MINIGAME_PERFECT_MULT or 1
			TweenService:Create(fill, INFO_POP, { Size = UDim2.fromScale(math.clamp(progress / need, 0, 1), 1) }):Play()
			if cb.hit then task.spawn(cb.hit, perfect) end
		else
			misses += 1
			k.circle.BackgroundColor3 = RED
			k.circle.Rotation = 22
			TweenService:Create(k.circle, INFO_SHAKE, { Rotation = 0 }):Play()
			task.delay(0.3, function()
				if k.token ~= mine then return end
				TweenService:Create(k.circle, INFO_FADE, { BackgroundTransparency = 1 }):Play()
				TweenService:Create(k.letter, INFO_FADE, { TextTransparency = 1 }):Play()
			end)
			local heart = hearts[4 - misses]
			if heart then
				heart.TextColor3 = Color3.fromRGB(90, 80, 90)
				local sc = heart:FindFirstChildOfClass("UIScale")
				if sc then
					sc.Scale = 1.6
					TweenService:Create(sc, INFO_SHAKE, { Scale = 1 }):Play()
				end
			end
			floatText(at, "MISS", RED)
			if cb.miss then task.spawn(cb.miss, misses) end
		end
		task.delay(0.4, function() if k.token == mine then k.holder.Visible = false end end)
		if progress >= need then result = true
		elseif misses >= Cfg.MINIGAME_MAX_MISSES then result = false
		else task.delay(Cfg.MINIGAME_KEY_GAP, function() if running and result == nil then spawnKey() end end) end
	end
	-- any button counts; a press in the first moments is ignored (no punishment for clicking early)
	local function press()
		if not current then return end
		local e = (os.clock() - current.t0) / window
		if e < 0.15 then return end
		finishKey(true, e >= Cfg.MINIGAME_PERFECT_FROM)
	end

	local MAP = {
		[Enum.KeyCode.A] = "A", [Enum.KeyCode.Left] = "A", [Enum.KeyCode.ButtonL1] = "A", [Enum.KeyCode.DPadLeft] = "A",
		[Enum.KeyCode.D] = "D", [Enum.KeyCode.Right] = "D", [Enum.KeyCode.ButtonR1] = "D", [Enum.KeyCode.DPadRight] = "D",
	}
	local function action(_, st, input)
		if st ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
		press()
		return Enum.ContextActionResult.Sink
	end
	CAS:BindActionAtPriority("FishMinigame", action, false, Enum.ContextActionPriority.High.Value + 50,
		Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.W, Enum.KeyCode.S,
		Enum.KeyCode.Space, Enum.KeyCode.E, Enum.KeyCode.F,
		Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonA, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
		Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.Touch)
	local touchConns = {}
	for l, b in pairs(touch) do
		table.insert(touchConns, b.Activated:Connect(function()
			b.BackgroundColor3 = WHITE
			b.TextColor3 = BLACK
			task.delay(0.1, function() b.BackgroundColor3 = BLACK b.TextColor3 = WHITE end)
			press(l)
		end))
	end

	local conn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		-- ring + timeout
		if current then
			local e = (now - current.t0) / window
			local s = RING_FROM - (RING_FROM - 1) * math.clamp(e, 0, 1)
			current.k.ring.Size = UDim2.fromScale(s, s)
			current.k.ringStroke.Color = e >= Cfg.MINIGAME_PERFECT_FROM and Color3.fromRGB(255, 215, 60) or BLACK
			if e >= 1 then finishKey(false, false) end
		end
		-- ball: curve flight, then sits in the circle
		if ballFrom and ballTo then
			local t = math.min(1, (now - flyT0) / FLY)
			local f = 1 - (1 - t) ^ 2
			local a = ballFrom:Lerp(ballCtrl, f)
			local b = ballCtrl:Lerp(ballTo, f)
			ballPos = a:Lerp(b, f)
		end
		ball.Position = UDim2.fromOffset(ballPos.X, ballPos.Y)
		local hue = (now * 1.3) % 1
		ball.BackgroundColor3 = Color3.fromHSV(hue, 0.8, 1)
		ball.BackgroundTransparency = ((now * 12) % 1) < 0.5 and 0 or 0.3
		ballScale.Scale = 1 + math.sin(now * 14) * 0.1
		local prev = ballPos
		local k = 1 - math.exp(-28 * dt)
		for i, tr in ipairs(trail) do
			tr.pos = tr.pos:Lerp(prev, k)
			tr.frame.Position = UDim2.fromOffset(tr.pos.X, tr.pos.Y)
			tr.frame.BackgroundColor3 = Color3.fromHSV((hue - i * 0.05) % 1, 0.8, 1)
			prev = tr.pos
		end
	end)

	-- start: ball comes out from under the panel
	ballPos = px(Vector2.new(0.5, 0.2))
	task.delay(0.35, spawnKey)
	while result == nil and running do task.wait() end
	conn:Disconnect()
	for _, c in ipairs(touchConns) do c:Disconnect() end
	CAS:UnbindAction("FishMinigame")
	task.wait(0.45)
	gui.Enabled = false
	ball.Visible = false
	for _, tr in ipairs(trail) do tr.frame.Visible = false end
	for _, k in ipairs(keys) do k.holder.Visible = false k.token += 1 end
	running = false
	return result == true
end

function M.cancel()
	running = false
end

return M
