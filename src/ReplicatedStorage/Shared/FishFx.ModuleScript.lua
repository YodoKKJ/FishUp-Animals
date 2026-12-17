-- Fishing effects and world UI, all built once and reused:
-- power bar (4 coloured zones), cast grade popup, the blinking "!" alarm, splashes and water rings.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Cfg = require(RS:WaitForChild("FishingConfig"))

local Fx = {}
local plr = Players.LocalPlayer
local FONT = Cfg.FONT
local OUTLINE = Cfg.OUTLINE
local WHITE = Color3.new(1, 1, 1)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return make("UICorner", { CornerRadius = r or UDim.new(0.5, 0) }, o) end
local function stroke(o, th, col)
	return make("UIStroke", { Thickness = th or 3, Color = col or OUTLINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, o)
end

local folder = make("Folder", { Name = "FishFx" }, workspace)
local holderGui = plr:WaitForChild("PlayerGui")

-- ===== water: splash emitter + ring pool =====
local splashPart = make("Part", {
	Name = "Splash", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1,
	Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(0, -500, 0),
}, folder)
local splashFx = make("ParticleEmitter", {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 0, EmissionDirection = Enum.NormalId.Top,
	SpreadAngle = Vector2.new(28, 28), Lifetime = NumberRange.new(0.45, 0.85), Acceleration = Vector3.new(0, -65, 0),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.15) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }),
	Color = ColorSequence.new(Color3.fromRGB(240, 252, 255), Color3.fromRGB(150, 215, 255)),
	LightInfluence = 0.4,
}, splashPart)
local dropFx = make("ParticleEmitter", {
	Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 0, EmissionDirection = Enum.NormalId.Top,
	SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(0.4, 0.7), Acceleration = Vector3.new(0, -50, 0),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
	Color = ColorSequence.new(Color3.fromRGB(200, 240, 255)), LightEmission = 0.6,
}, splashPart)

function Fx.splash(pos: Vector3, size: number?)
	local k = size or 1
	splashPart.CFrame = CFrame.new(pos)
	splashFx.Speed = NumberRange.new(6 * k, 13 * k)
	splashFx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 + 0.5 * k), NumberSequenceKeypoint.new(1, 0.15) })
	splashFx:Emit(math.floor(10 + 18 * k))
	dropFx.Speed = NumberRange.new(5 * k, 10 * k)
	dropFx:Emit(math.floor(6 + 10 * k))
end

local RING_INFO = {}
local rings = {}
for i = 1, 8 do
	rings[i] = { part = make("Part", {
		Name = "Ring", Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		CastShadow = false, Material = Enum.Material.SmoothPlastic, Color = WHITE, Transparency = 1,
		Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(0, -500, 0),
	}, folder), token = 0 }
end
local ringNext = 0
function Fx.ring(pos: Vector3, size: number?, time: number?)
	ringNext = ringNext % #rings + 1
	local r = rings[ringNext]
	r.token += 1
	local d = size or 7
	local t = time or 0.7
	RING_INFO[t] = RING_INFO[t] or TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local p = r.part
	p.Size = Vector3.new(0.1, d * 0.15, d * 0.15)
	p.Transparency = 0.15
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(p, RING_INFO[t], { Size = Vector3.new(0.1, d, d), Transparency = 1 }):Play()
end

-- ===== power bar: big, fixed on screen next to the player, juicy =====
-- Rounded ends are faked per band (no clipping is needed, so nothing pokes out of the outline).
local bar = {}
do
	local okSfx, Sfx = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("Sfx")) end)
	local zones = Cfg.CAST_ZONES
	local R = UDim.new(0, 16)
	local GOLD_A, GOLD_B = Color3.fromRGB(255, 236, 140), Color3.fromRGB(232, 150, 24)

	local sg = make("ScreenGui", { Name = "FishPowerBar", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Enabled = false }, holderGui)
	local root = make("Frame", {
		Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.62, 0.47), Size = UDim2.fromScale(0.09, 0.52),
		BackgroundTransparency = 1,
	}, sg)
	make("UIAspectRatioConstraint", { AspectRatio = 0.22, DominantAxis = Enum.DominantAxis.Height }, root)
	local scale = make("UIScale", { Scale = 1 }, root)
	local body = make("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, root)

	-- drop shadow + chunky outline with a gold rim and a coloured glow
	local shadow = make("Frame", { Name = "Shadow", Position = UDim2.fromOffset(6, 8), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, body)
	corner(shadow, R)
	local outline = make("Frame", { Name = "Outline", Size = UDim2.fromScale(1, 1), BackgroundColor3 = OUTLINE, BorderSizePixel = 0, ZIndex = 2 }, body)
	corner(outline, R)
	local rim = make("UIStroke", { Thickness = 4, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, outline)
	make("UIGradient", { Color = ColorSequence.new(GOLD_A, GOLD_B), Rotation = 90 }, rim)
	local glow = make("Frame", {
		Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 18, 1, 18),
		BackgroundTransparency = 1, ZIndex = 1,
	}, body)
	corner(glow, UDim.new(0, 26))
	local glowStroke = make("UIStroke", { Thickness = 6, Color = zones[1].color, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, glow)

	local INSET = 7
	local tube = make("Frame", {
		Name = "Tube", Position = UDim2.fromOffset(INSET, INSET), Size = UDim2.new(1, -2 * INSET, 1, -2 * INSET),
		BackgroundTransparency = 1, ZIndex = 3,
	}, body)
	local RI = UDim.new(0, 11)
	for i, z in ipairs(zones) do
		local top = zones[i + 1] and zones[i + 1].from or 1
		local f = make("Frame", {
			Name = "Zone" .. i, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1 - z.from), Size = UDim2.fromScale(1, top - z.from),
			BackgroundColor3 = z.color, BorderSizePixel = 0, ZIndex = 3,
		}, tube)
		make("UIGradient", { Color = ColorSequence.new(z.color:Lerp(WHITE, 0.3), z.color:Lerp(Color3.new(0, 0, 0), 0.15)), Rotation = 90 }, f)
		-- round only the outer end: a rounded band plus a square patch over its inner end
		if i == 1 or i == #zones then
			corner(f, RI)
			make("Frame", {
				Name = "Patch", AnchorPoint = Vector2.new(0, i == 1 and 0 or 1), Position = UDim2.fromScale(0, i == 1 and 0 or 1),
				Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = i == 1 and z.color:Lerp(WHITE, 0.3) or z.color:Lerp(Color3.new(0, 0, 0), 0.15),
				BorderSizePixel = 0, ZIndex = 3,
			}, f)
		end
		if i > 1 then
			make("Frame", { Name = "Edge", Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = OUTLINE, BorderSizePixel = 0, ZIndex = 4 }, f)
		end
	end
	-- thin ticks inside each band
	for k = 1, 19 do
		local y = k / 20
		local onEdge = false
		for _, z in ipairs(zones) do if math.abs(1 - z.from - y) < 0.02 then onEdge = true end end
		if not onEdge then
			make("Frame", {
				Name = "Tick", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, y), Size = UDim2.new(0.28, 0, 0, 2),
				BackgroundColor3 = OUTLINE, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 4,
			}, tube)
		end
	end
	-- glossy stripe
	local gloss = make("Frame", {
		Name = "Gloss", Position = UDim2.new(0.14, 0, 0, 8), Size = UDim2.new(0.18, 0, 1, -16), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 5,
	}, tube)
	corner(gloss)
	-- the empty part is darker, the filled part shines
	local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(30, 22, 45), BackgroundTransparency = 0.62, BorderSizePixel = 0, ZIndex = 6 }, tube)
	corner(shade, RI)
	local shimmer = make("Frame", {
		Name = "Shimmer", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.1), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 5, Visible = false,
	}, tube)
	make("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = 90,
	}, shimmer)

	-- luck rewards on the left: you can see what you are going for
	for i, z in ipairs(zones) do
		if z.luck and z.luck > 1 then
			local top = zones[i + 1] and zones[i + 1].from or 1
			local t = make("TextLabel", {
				Name = "Reward" .. i, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -8, 1 - (z.from + top) / 2, 0),
				Size = UDim2.fromScale(2, 0.06), BackgroundTransparency = 1, Font = FONT, TextScaled = true,
				Text = ("x%g LUCK"):format(z.luck), TextColor3 = z.color:Lerp(WHITE, 0.35), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7,
			}, body)
			stroke(t, 4)
		end
	end

	-- marker: big white pill that grabs the zone colour, with a grade tag that pops on every change
	local marker = make("Frame", {
		Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1.55, 0.065),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 9,
	}, root)
	corner(marker)
	stroke(marker, 4)
	local markGrad = make("UIGradient", { Color = ColorSequence.new(WHITE, Color3.fromRGB(225, 225, 235)), Rotation = 90 }, marker)
	local markScale = make("UIScale", { Scale = 1 }, marker)
	local tag = make("TextLabel", {
		Name = "Grade", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 8, 0.5, 0), Size = UDim2.fromScale(3.4, 2.1),
		BackgroundTransparency = 1, Font = FONT, Text = "", TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = WHITE, ZIndex = 10,
	}, marker)
	stroke(tag, 4)
	local tagScale = make("UIScale", { Scale = 1 }, tag)

	-- star badge on top
	local starHolder = make("Frame", {
		Name = "StarBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromScale(1.05, 0.2),
		BackgroundTransparency = 1, ZIndex = 11,
	}, root)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, starHolder)
	local rays = make("TextLabel", {
		Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.9, 1.9),
		BackgroundTransparency = 1, Font = FONT, Text = "✸", TextScaled = true, TextColor3 = GOLD_A, TextTransparency = 1, ZIndex = 10,
	}, starHolder)
	local badge = make("Frame", {
		Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 11,
	}, starHolder)
	local badgeGrad = make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(110, 95, 130), Color3.fromRGB(60, 45, 80)), Rotation = 90 }, badge)
	local star = make("TextLabel", {
		Name = "Star", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.25, 1.25),
		BackgroundTransparency = 1, Font = FONT, Text = "★", TextScaled = true, TextColor3 = Color3.fromRGB(215, 190, 120), ZIndex = 12,
	}, badge)
	stroke(star, 4)
	local starScale = make("UIScale", { Scale = 1 }, starHolder)

	local caption = make("TextLabel", {
		Name = "Caption", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 14), Size = UDim2.fromScale(7, 0.12),
		BackgroundTransparency = 1, Font = FONT, Text = "HOLD TO CAST!", TextScaled = true, TextColor3 = WHITE, ZIndex = 12,
	}, root)
	stroke(caption, 5)
	local capGrad = make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 226, 90)), Rotation = 90 }, caption)
	local capScale = make("UIScale", { Scale = 1 }, caption)

	-- sparks thrown out of the marker
	local sparks = {}
	local function spark(colour, big)
		local s = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = FONT, Text = math.random() < 0.5 and "✦" or "★",
			TextScaled = true, TextColor3 = colour, ZIndex = 13, Size = UDim2.fromScale(big and 0.7 or 0.45, big and 0.06 or 0.04),
			Position = marker.Position, Rotation = math.random(0, 360),
		}, root)
		make("UIAspectRatioConstraint", { AspectRatio = 1 }, s)
		local a = math.random() * math.pi * 2
		table.insert(sparks, { o = s, vx = math.cos(a) * (1.5 + math.random() * 2.5), vy = math.sin(a) * 0.3 - 0.25, t = 0, life = 0.5 + math.random() * 0.3 })
	end

	local power, shown, charging = 0, false, false
	local lastZone, sparkClock, conn = nil, 0, nil

	local function step(dt)
		local t = os.clock()
		if not charging then
			capScale.Scale = 1 + 0.08 * math.sin(t * 6)
			caption.Rotation = 3 * math.sin(t * 3)
			glowStroke.Transparency = 0.55 + 0.2 * math.sin(t * 3)
			starHolder.Rotation = 8 * math.sin(t * 2)
		end
		local z = Cfg.zoneFor(power)
		local top = power >= zones[#zones].from
		-- shimmer sweeps up through the filled part
		if charging and power > 0.04 then
			shimmer.Visible = true
			local k = (t * 1.4) % 1
			shimmer.Position = UDim2.fromScale(0.5, 0.95 - math.max(0, power - 0.06) * k)
		else
			shimmer.Visible = false
		end
		-- the bar heats up: glow colour, shake and sparks near the top
		if charging then
			glowStroke.Color = z.color
			glowStroke.Transparency = 0.45 - 0.35 * power + 0.1 * math.sin(t * 18)
			glowStroke.Thickness = 8 + 10 * power
			local shake = power > 0.72 and (power - 0.72) * 14 or 0
			body.Position = UDim2.fromOffset((math.random() - 0.5) * shake, (math.random() - 0.5) * shake)
			body.Rotation = top and math.sin(t * 40) * 1.5 or 0
			markScale.Scale = 1 + 0.08 * math.sin(t * 25) * power
			sparkClock += dt
			local every = top and 0.03 or (power > 0.72 and 0.09 or 0.3)
			while sparkClock >= every do
				sparkClock -= every
				if power > 0.3 then spark(top and Color3.fromHSV((t * 1.5) % 1, 0.6, 1) or z.color:Lerp(WHITE, 0.4), top) end
			end
		else
			body.Position = UDim2.new()
			body.Rotation = 0
		end
		-- PERFECT: rainbow marker, spinning rays, star lights up
		if top then
			markGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHSV(t % 1, 0.55, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV((t + 0.3) % 1, 0.55, 1)),
			})
			markGrad.Rotation = (t * 200) % 360
			rays.TextTransparency = 0.15
			rays.Rotation = (t * 120) % 360
			rays.TextColor3 = Color3.fromHSV((t * 0.8) % 1, 0.5, 1)
			star.TextColor3 = Color3.fromRGB(255, 240, 120)
			badgeGrad.Color = ColorSequence.new(zones[#zones].color:Lerp(WHITE, 0.3), zones[#zones].color)
			starScale.Scale = 1.3 + 0.1 * math.sin(t * 22)
			tag.Rotation = math.sin(t * 30) * 6
		else
			markGrad.Color = ColorSequence.new(WHITE, Color3.fromRGB(225, 225, 235))
			markGrad.Rotation = 90
			rays.TextTransparency = 1
			star.TextColor3 = Color3.fromRGB(215, 190, 120)
			badgeGrad.Color = ColorSequence.new(Color3.fromRGB(110, 95, 130), Color3.fromRGB(60, 45, 80))
			if charging then starScale.Scale = 1 end
			tag.Rotation = 0
		end
		for i = #sparks, 1, -1 do
			local s = sparks[i]
			s.t += dt
			local k = s.t / s.life
			if k >= 1 then
				s.o:Destroy()
				table.remove(sparks, i)
			else
				local p = s.o.Position
				s.vy += dt * 1.4
				s.o.Position = UDim2.new(p.X.Scale + s.vx * dt, 0, p.Y.Scale + s.vy * dt, 0)
				s.o.TextTransparency = k
				s.o.Rotation += dt * 300
			end
		end
	end

	function bar.show()
		if shown then return end
		shown = true
		sg.Enabled = true
		scale.Scale = 0.3
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if conn then conn:Disconnect() end
		conn = RunService.RenderStepped:Connect(step)
	end
	function bar.hide()
		shown, charging = false, false
		sg.Enabled = false
		if conn then conn:Disconnect() conn = nil end
		for _, s in ipairs(sparks) do s.o:Destroy() end
		table.clear(sparks)
	end
	-- idle: empty bar + "HOLD TO CAST!"
	function bar.idle(text)
		charging = false
		power = 0
		lastZone = nil
		shade.Size = UDim2.fromScale(1, 1)
		marker.Position = UDim2.fromScale(0.5, 0.985)
		tag.Text = ""
		caption.Text = text or "HOLD TO CAST!"
		capGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 226, 90))
	end
	function bar.set(p: number)
		power = p
		charging = true
		shade.Size = UDim2.fromScale(1, math.max(0, 1 - p))
		marker.Position = UDim2.fromScale(0.5, 0.015 + 0.97 * (1 - p))
		local z = Cfg.zoneFor(p)
		tag.Text = (z.name:gsub("!", "")) .. "!"
		tag.TextColor3 = z.color:Lerp(WHITE, 0.2)
		caption.Text = "RELEASE!"
		capGrad.Color = ColorSequence.new(z.color:Lerp(WHITE, 0.55), z.color)
		capScale.Scale = 1 + 0.06 * p
		caption.Rotation = 0
		if z ~= lastZone then
			if lastZone then
				-- pop + tick every time the grade goes up or down
				tagScale.Scale = 1.6
				TweenService:Create(tagScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				markScale.Scale = 1.3
				if okSfx then pcall(Sfx.play, "tick") end
				for _ = 1, 6 do spark(z.color:Lerp(WHITE, 0.3), true) end
			end
			lastZone = z
		end
	end
end
Fx.bar = bar

-- ===== cast grade popup =====
local grade = {}
do
	local bb = make("BillboardGui", {
		Name = "CastGrade", Size = UDim2.new(9, 0, 3.2, 0), StudsOffset = Vector3.new(0, 3.6, 0),
		AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false,
	}, holderGui)
	local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bb)
	local sc = make("UIScale", { Scale = 1 }, root)
	local label = make("TextLabel", { Size = UDim2.fromScale(1, 0.66), BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "" }, root)
	local lStroke = stroke(label, 5)
	local grad = make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(190, 110, 255), Color3.fromRGB(255, 120, 210)), Rotation = 90, Enabled = false,
	}, label)
	local sub = make("TextLabel", {
		Position = UDim2.fromScale(0.15, 0.66), Size = UDim2.fromScale(0.7, 0.34), BackgroundTransparency = 1, Font = FONT, TextScaled = true,
		TextColor3 = Color3.fromRGB(120, 255, 110), Text = "",
	}, root)
	stroke(sub, 4)
	local token = 0
	function grade.show(adornee, zone)
		token += 1
		local mine = token
		bb.Adornee = adornee
		bb.StudsOffset = Vector3.new(0, 3.6, 0)
		label.Text = zone.name
		label.TextColor3 = zone.name == "PERFECT!" and WHITE or zone.color
		grad.Enabled = zone.name == "PERFECT!"
		lStroke.Color = OUTLINE
		sub.Text = zone.bonus or ""
		sub.Visible = zone.bonus ~= nil
		label.TextTransparency, sub.TextTransparency = 0, 0
		local idx = table.find(Cfg.CAST_ZONES, zone) or 1
		bb.Enabled = true
		sc.Scale = 0.2
		root.Rotation = (math.random() < 0.5 and -1 or 1) * (4 + idx * 2)
		TweenService:Create(sc, TweenInfo.new(0.32 + idx * 0.04, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 0.85 + idx * 0.12 }):Play()
		TweenService:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = root.Rotation * 0.3 }):Play()
		task.delay(zone.bonus and 1.15 or 0.75, function()
			if token ~= mine then return end
			local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(bb, info, { StudsOffset = Vector3.new(0, 5.2, 0) }):Play()
			TweenService:Create(label, info, { TextTransparency = 1 }):Play()
			TweenService:Create(sub, info, { TextTransparency = 1 }):Play()
			task.delay(0.36, function() if token == mine then bb.Enabled = false end end)
		end)
	end
end
Fx.grade = grade

-- ===== "!" alarm =====
local alarm = {}
do
	local bb = make("BillboardGui", {
		Name = "BiteAlarm", Size = UDim2.fromOffset(130, 130), StudsOffset = Vector3.new(0, 3, 0),
		AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false,
	}, holderGui)
	local wave = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6),
		BackgroundColor3 = Color3.fromRGB(255, 38, 38), BackgroundTransparency = 0.4, BorderSizePixel = 0,
	}, bb)
	corner(wave)
	local mark = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.95),
		BackgroundTransparency = 1, Font = FONT, Text = "!", TextScaled = true, TextColor3 = Color3.fromRGB(255, 38, 38),
	}, bb)
	local mStroke = stroke(mark, 6, WHITE)
	local sc = make("UIScale", { Scale = 1 }, mark)
	local conn
	local t0 = 0
	local token = 0
	function alarm.show(adornee)
		token += 1
		bb.Adornee = adornee
		bb.Enabled = true
		t0 = os.clock()
		mark.Rotation = -25
		TweenService:Create(mark, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		if conn then conn:Disconnect() end
		conn = RunService.RenderStepped:Connect(function()
			local e = os.clock() - t0
			local phase = (e * 4.5) % 1
			local on = phase < 0.5
			mark.TextColor3 = on and Color3.fromRGB(255, 38, 38) or Color3.fromRGB(255, 160, 160)
			mStroke.Color = on and WHITE or Color3.fromRGB(255, 38, 38)
			local pop = math.min(1, e / 0.18)
			sc.Scale = (0.3 + 0.7 * pop) * (1 + 0.16 * (1 - phase) ^ 2)
			local w = (e * 1.6) % 1
			wave.Size = UDim2.fromScale(0.5 + 0.9 * w, 0.5 + 0.9 * w)
			wave.BackgroundTransparency = 0.35 + 0.65 * w
		end)
	end
	function alarm.hide()
		token += 1
		local mine = token
		if conn then conn:Disconnect() conn = nil end
		if not bb.Enabled then return end
		TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		wave.BackgroundTransparency = 1
		task.delay(0.16, function() if token == mine then bb.Enabled = false end end)
	end
end
Fx.alarm = alarm

-- ===== screen message =====
local msgGui = make("ScreenGui", { Name = "FishMessage", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7 }, plr:WaitForChild("PlayerGui"))
local msg = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.5, 0.085),
	BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "", Visible = false,
}, msgGui)
stroke(msg, 5)
local msgScale = make("UIScale", { Scale = 1 }, msg)
local msgToken = 0
function Fx.message(text: string, colour: Color3?, time: number?)
	msgToken += 1
	local mine = msgToken
	msg.Text = text
	msg.TextColor3 = colour or WHITE
	msg.Visible = true
	msg.Rotation = math.random(-4, 4)
	msgScale.Scale = 0.4
	TweenService:Create(msgScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(time or 1.3, function()
		if msgToken == mine then msg.Visible = false end
	end)
end

return Fx
