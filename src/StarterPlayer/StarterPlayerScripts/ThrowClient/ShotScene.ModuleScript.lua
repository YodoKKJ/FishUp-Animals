local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Cfg = require(RS:WaitForChild("GameConfig"))
local T = require(RS:WaitForChild("ThrowConfig"))
local Trails = require(RS:WaitForChild("TrailConfig"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local Rig = require(RS:WaitForChild("AnimalRig"))
local ShotLuck = require(RS:WaitForChild("ShotLuck"))
local Sfx = require(RS:WaitForChild("Shared"):WaitForChild("Sfx"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Throw")

local GOLD = Color3.fromRGB(255, 220, 90)
local LUCK_GREEN = Color3.fromRGB(120, 255, 110)
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SHAKE = { 0, 0, 0.04, 0.18, 0.45, 1.0 }

local S = {
	SIDE_DIST = 15,
	SIDE_UP = 3,
	SIDE_AHEAD = -1,
	SIDE_LOOK_BACK = 2.5,
	SIDE_FOV = 55,
	DARK = -0.22,
	SWING_TIME = 0.9,
	PRESENT_SIZE = 3,
	GROW_STEP = 1.18,
	ROLL_OTHERS = 0,
	ZOOM_OUT_AT = 0.35,
	SLOW_DIST = 5,
	BULLET_SCALE = 0.4,
	FAST_TIME = 0.28,
	FAST_DIST = 13,
	CAM_FOLLOW = 3.2,
	CHASE_BACK = 15,
	CHASE_UP = 3.6,
	CHASE_SIDE = 4.2,
	CENTRE_FROM = 0.72,
	CENTRE_UP = 1.3,
	IMPACT_NEAR = 26,
	CHASE_FOV = 62,
	DASH_DIST = 90,
	DASH_FOV = 14,
	IMPACT_FOV = 55,
	ORBIT_IN = 1.2,
	ORBIT_SPEED = 0.16,
	SILHOUETTE_TIME = 2.0,
	SILHOUETTE_TICKS = 13,
	GROW_TENSION = 0.55,
	GROW_TIME = 0.32,
	DICE_SLASH = false,
	SIZE_TICKS = 14,
	SIZE_ROLL_TIME = 2.4,
	CHANCE_WAIT = 1.8,
	MUTATION_TIME = 1.6,
	MUT_AT = 0.3,
	MUT_ENTER = 0.35,
	MUT_ROLL = 1.5,
	MUT_BURST = 0.75,
	DESAT = -0.45,
	CAM_X = { 1440, 1560 },
}
local SIZE_COLOUR = {
	Color3.fromRGB(205, 210, 220), Color3.fromRGB(150, 235, 120), Color3.fromRGB(110, 200, 255),
	Color3.fromRGB(205, 125, 255), Color3.fromRGB(255, 205, 60), Color3.fromRGB(255, 90, 90),
}

local MUT_TEX = {
	star = "rbxassetid://118068127743005",
	facet = "rbxassetid://137435601862906",
	flake = "rbxassetid://90347859451636",
	ember = "rbxassetid://124039611207405",
	streak = "rbxassetid://122392777459130",
	shadow = "rbxassetid://117804696452674",
	nebula = "rbxassetid://99456736263449",
}
local MUT_THEME = {
	Golden = { tex = "star", a = Color3.fromRGB(255, 236, 140), b = Color3.fromRGB(255, 170, 30), fill = "sweep", mat = Enum.Material.Foil },
	Diamond = { tex = "facet", a = Color3.fromRGB(230, 255, 255), b = Color3.fromRGB(70, 215, 255), fill = "facets", mat = Enum.Material.Glass, burstSpeed = 1.8 },
	Frozen = { tex = "flake", a = Color3.fromRGB(255, 255, 255), b = Color3.fromRGB(160, 215, 255), fill = "freeze", mat = Enum.Material.Ice },
	Lava = { tex = "ember", a = Color3.fromRGB(255, 220, 90), b = Color3.fromRGB(255, 60, 15), fill = "heat", mat = Enum.Material.Neon, shake = 0.45 },
	Neon = { tex = "streak", a = Color3.fromRGB(255, 70, 210), b = Color3.fromRGB(70, 255, 235), fill = "flicker", mat = Enum.Material.Neon, waves = 3 },
	Shadow = { tex = "shadow", a = Color3.fromRGB(170, 100, 255), b = Color3.fromRGB(25, 10, 40), dim = true, fill = "eclipse", mat = Enum.Material.SmoothPlastic },
	Galaxy = { tex = "star", a = Color3.fromRGB(220, 160, 255), b = Color3.fromRGB(70, 60, 230), extra = "nebula", fill = "cosmos", mat = Enum.Material.Neon, comets = 3 },
	Rainbow = { tex = "star", rainbow = true, fill = "prism", mat = Enum.Material.Neon, comets = 6, waves = 3 },
}
local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.8, 1)),
	ColorSequenceKeypoint.new(0.2, Color3.fromHSV(0.12, 0.8, 1)),
	ColorSequenceKeypoint.new(0.4, Color3.fromHSV(0.3, 0.8, 1)),
	ColorSequenceKeypoint.new(0.6, Color3.fromHSV(0.52, 0.8, 1)),
	ColorSequenceKeypoint.new(0.8, Color3.fromHSV(0.72, 0.8, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(0.88, 0.8, 1)),
})

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function smoother(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end
local function backOut(x)
	x = math.clamp(x, 0, 1)
	local c1 = 1.9
	return 1 + (c1 + 1) * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local TEMPLATES = RS:WaitForChild("ShotSceneTemplates")

local function popTo(sc, from, to, t)
	sc.Scale = from
	TweenService:Create(sc, TweenInfo.new(t or 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = to }):Play()
end

local function buildGui(set)
	local cam = workspace.CurrentCamera
	local k = math.clamp(cam.ViewportSize.Y / 820, 0.55, 1.35)
	local sg = TEMPLATES:WaitForChild("ShotScene"):Clone()
	local g = { sg = sg, k = k, dice = {} }
	local n = #set
	local D = n <= 4 and 124 or n <= 6 and 104 or n <= 8 and 86 or n <= 10 and 72 or 64
	local GAP = math.floor(D * 0.16)
	local W = n * D + (n - 1) * GAP
	local row = sg:WaitForChild("Dice")
	row.Size = UDim2.fromOffset(W, D + 34)
	local rs = row:WaitForChild("UIScale")
	rs.Scale = k
	g.row, g.rowScale, g.rowW, g.D = row, rs, W, D
	local dieTemplate = row:WaitForChild("DieTemplate")
	dieTemplate.Parent = nil
	for i, tier in ipairs(set) do
		local colour = ShotLuck.TIER_COLOUR[tier] or ShotLuck.TIER_COLOUR.White
		local holder = dieTemplate:Clone()
		holder.Name = "Die" .. i
		holder.Visible = true
		holder.Size = UDim2.fromOffset(D, D)
		local lift = math.floor(D * 0.22 * math.sin(math.pi * (i - 0.5) / n))
		local sx, sy = (i - 1) * (D + GAP) + D / 2, 34 + D / 2 - lift
		holder.Position = UDim2.fromOffset(sx, sy)
		local streak = holder:WaitForChild("Streak")
		streak.Size = UDim2.fromOffset(D * 1.7, math.floor(D * 0.22))
		streak:WaitForChild("UIGradient").Color = colour
		local img = holder:WaitForChild("Face")
		img.Image = ShotLuck.FACES[6]
		local grad = img:WaitForChild("UIGradient")
		grad.Color = colour
		grad.Rotation = tier == "Rainbow" and 45 or 90
		local sc = img:WaitForChild("UIScale")
		local ring = holder:WaitForChild("Ring")
		local rst = ring:WaitForChild("UIStroke")
		rst.Color = colour.Keypoints[1].Value:Lerp(Color3.new(1, 1, 1), 0.3)
		local val = holder:WaitForChild("Val")
		val.Size = UDim2.fromOffset(math.floor(D * 1.5), math.floor(D * 0.42))
		local valStroke = val:WaitForChild("UIStroke")
		valStroke.Thickness = math.max(3, math.floor(D * 0.05))
		local valScale = val:WaitForChild("UIScale")
		local valGrad = val:WaitForChild("UIGradient")
		valGrad.Color = ShotLuck.RAINBOW_TEXT or ShotLuck.TIER_COLOUR.Rainbow
		holder.Parent = row
		g.dice[i] = {
			img = img, grad = grad, scale = sc, ring = ring, ringStroke = rst, tier = tier, x = (i - 0.5) / n,
			holder = holder, streak = streak, sx = sx, sy = sy, D = D, face0 = math.random(1, 6),
			val = val, valStroke = valStroke, valScale = valScale, valGrad = valGrad,
		}
	end
	dieTemplate:Destroy()
	g.mults = row:WaitForChild("Mults")
	g.mults.Size = UDim2.fromOffset(math.max(W, 520), 34)
	local slash = row:WaitForChild("Slash")
	slash.Size = UDim2.fromOffset(D * 3.4, D * 3.4)
	slash.Position = UDim2.new(0, -D, 0.5, 0)
	g.slash = slash
	g.box = sg:WaitForChild("Roll")
	g.boxPop = g.box:WaitForChild("Pop")
	g.rollCap = g.box:WaitForChild("Cap")
	g.rollName = g.box:WaitForChild("Name")
	sg.Parent = plr:WaitForChild("PlayerGui")
	return g
end

local function library(zone)
	local lib = RS:FindFirstChild("AnimalLibrary") or workspace:FindFirstChild("AnimalLibrary")
	return lib and lib:FindFirstChild("Zone" .. tostring(zone))
end

local function freezeModel(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
end

local function silhouette(zone, species)
	local folder = library(zone)
	local src = folder and folder:FindFirstChild(species)
	if not src and species then
		local ok, Special = pcall(require, RS:WaitForChild("SpecialEggConfig"))
		src = ok and Special.model(species) or nil
	end
	if not src then return nil end
	local m = src:Clone()
	m:ScaleTo(m:GetScale() * ((Cfg.ANIMAL_SCALE and Cfg.ANIMAL_SCALE[S.PRESENT_SIZE]) or 1))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = Color3.fromRGB(8, 8, 12)
			d.Material = Enum.Material.SmoothPlastic
			d.Reflectance = 0
			if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") or d:IsA("ParticleEmitter")
			or d:IsA("Light") or d:IsA("Highlight") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		end
	end
	freezeModel(m)
	return m
end

local function luckText(x)
	if x < 9.95 then
		local t = ("%.1f"):format(x)
		return "x" .. (t:gsub("%.0$", ""))
	end
	local n = tostring(math.floor(x + 0.5))
	local out = n:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "x" .. (out:gsub("^,", ""))
end

local function luckTierOf(x)
	local found = 1
	for i, t in ipairs(T.LUCK_TIERS or {}) do
		if x >= t.min then found = i end
	end
	return found
end

local function luckHeader()
	local cam = workspace.CurrentCamera
	local k = math.clamp(cam.ViewportSize.Y / 820, 0.55, 1.35)
	local sg = TEMPLATES:WaitForChild("ShotLuckHeader"):Clone()
	sg.Enabled = false
	local root = sg:WaitForChild("Root")
	root:WaitForChild("Fit").Scale = k
	local sway = root:WaitForChild("Sway")
	local pop = sway:WaitForChild("Pop")
	local leftIcon = sway:WaitForChild("Clover1")
	local wordGrad = sway:WaitForChild("Word2"):WaitForChild("UIGradient")
	local value = sway:WaitForChild("Word3")
	local valueGrad = value:WaitForChild("UIGradient")
	local rightIcon = sway:WaitForChild("Clover4")
	local burstTemplate = sg:WaitForChild("Burst")
	local H = { gui = sg, value = value, scale = pop, str = luckText, tier = luckTierOf }
	local target, disp, tierNow = 1, 1, 1
	function H.paint(i)
		tierNow = i
		local t = T.LUCK_TIERS and T.LUCK_TIERS[i]
		if t and not t.rainbow and t.top then
			valueGrad.Color = ColorSequence.new(t.top, t.bottom or t.top)
			wordGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), t.top:Lerp(Color3.new(1, 1, 1), 0.35))
		end
	end
	function H.set(x)
		target = x
	end
	function H.burst(colour, size)
		local c = value.AbsolutePosition + value.AbsoluteSize / 2
		local r = burstTemplate:Clone()
		r.Visible = true
		r.Position = UDim2.fromOffset(c.X, c.Y)
		r.Size = UDim2.fromOffset(size, size)
		local st = r:WaitForChild("UIStroke")
		st.Color = colour
		r.Parent = sg
		TweenService:Create(r, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(size * 2.6, size * 2.6) }):Play()
		TweenService:Create(st, TweenInfo.new(0.45), { Transparency = 1, Thickness = 1 }):Play()
		game:GetService("Debris"):AddItem(r, 0.5)
	end
	local conn = RunService.RenderStepped:Connect(function(dt)
		if not sg.Enabled then return end
		local t = os.clock()
		disp += (target - disp) * math.min(1, dt * 7)
		if math.abs(target - disp) < 0.005 then disp = target end
		value.Text = luckText(disp)
		sway.Rotation = math.sin(t * 1.6) * 2.2
		sway.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 2.3) * 5)
		leftIcon.Rotation = -12 + math.sin(t * 3.1) * 10
		rightIcon.Rotation = 12 - math.sin(t * 3.1 + 1) * 10
		valueGrad.Offset = Vector2.new(0, math.sin(t * 2.6) * 0.18)
		wordGrad.Offset = Vector2.new(0, math.sin(t * 2.6 + 1.2) * 0.18)
		local def = T.LUCK_TIERS and T.LUCK_TIERS[tierNow]
		if def and def.rainbow then
			local h = (t * 0.25) % 1
			valueGrad.Rotation = 0
			valueGrad.Offset = Vector2.zero
			valueGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHSV(h, 0.75, 1)),
				ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.33) % 1, 0.75, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.66) % 1, 0.75, 1)),
			})
			wordGrad.Color = ColorSequence.new(Color3.fromHSV((h + 0.15) % 1, 0.45, 1), Color3.fromHSV((h + 0.5) % 1, 0.6, 1))
		else
			valueGrad.Rotation = 90
		end
	end)
	sg.Destroying:Connect(function() conn:Disconnect() end)
	sg.Parent = plr:WaitForChild("PlayerGui")
	return H
end

local function zoneOf(z)
	for n = 1, Cfg.ZONES do
		local top, bottom = Cfg.bounds(n)
		if z <= top and z > bottom then return n end
	end
	local top1 = Cfg.bounds(1)
	return z > top1 and 1 or Cfg.ZONES
end

local function run(data, ctx, junk)
	local shot = data.shot
	local cam = workspace.CurrentCamera
	junk.fov0 = 70
	cam.CameraType = Enum.CameraType.Scriptable
	plr:SetAttribute("ShotScene", true)
	plr:SetAttribute("ShotTarget", data.walker or -1)
	if plr:GetAttribute("TimeStop") == nil then plr:SetAttribute("TimeStop", workspace:GetServerTimeNow()) end

	local holder = workspace:FindFirstChild("Walkers")
	local walker = holder and holder:FindFirstChild("Walker_" .. tostring(data.walker))
	local hitP, groundY
	if walker then
		local bcf, bs = walker:GetBoundingBox()
		hitP, groundY = bcf.Position, bcf.Position.Y - bs.Y / 2
	else
		hitP, groundY = data.land + Vector3.new(0, 2, 0), data.land.Y
	end
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local flatTo = Vector3.new(hitP.X - hrp.Position.X, 0, hitP.Z - hrp.Position.Z)
		if flatTo.Magnitude > 1 then
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flatTo.Unit)
		end
	end
	RunService.RenderStepped:Wait()
	if ctx.pose then pcall(ctx.pose, 0) end
	junk.ctx = ctx
	junk.frozen = {}
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
			table.insert(junk.frozen, { tr, tr.Speed })
			tr:AdjustSpeed(0)
		end
	end
	RunService.RenderStepped:Wait()
	local gun = workspace:FindFirstChild("HeldRod")
	local handle = gun and (gun:FindFirstChild("Handle") or gun.PrimaryPart)
	local fishing = data.fishing == true and typeof(data.land) == "Vector3"
	local tip0 = (not fishing) and ctx.muzzle() or nil
	if gun and handle and tip0 then
		local g0 = handle.Position
		local bv, want = tip0 - g0, hitP - g0
		if bv.Magnitude > 0.05 and want.Magnitude > 1 then
			local a, b = bv.Unit, want.Unit
			local axis = a:Cross(b)
			local ang = math.acos(math.clamp(a:Dot(b), -1, 1))
			gun:SetAttribute("Tossing", true)
			junk.gun = gun
			if axis.Magnitude > 1e-4 and ang > 1e-3 then
				gun:PivotTo(CFrame.new(g0) * CFrame.fromAxisAngle(axis.Unit, ang) * CFrame.new(-g0) * gun:GetPivot())
			end
		end
	end
	local muzzle = ctx.muzzle() or data.from
	if fishing then
		-- hooked: the bait hangs just in front of the bobber while the luck rolls, then dives in
		local flatTo = Vector3.new(data.land.X - data.from.X, 0, data.land.Z - data.from.Z)
		flatTo = flatTo.Magnitude > 1 and flatTo.Unit or Vector3.new(0, 0, -1)
		hitP = data.land + Vector3.new(0, 0.4, 0)
		muzzle = data.land - flatTo * 12 + Vector3.new(0, 4.5, 0)
	end
	local dir = (hitP - muzzle).Unit
	local up = Vector3.yAxis
	local right = dir:Cross(up)
	right = right.Magnitude > 1e-3 and right.Unit or Vector3.xAxis

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "ShotTimeStop"
	cc.Parent = Lighting
	junk.cc = cc
	TweenService:Create(cc, TweenInfo.new(0.25), { Saturation = S.DESAT, Contrast = 0.18, Brightness = S.DARK, TintColor = Color3.fromRGB(210, 220, 255) }):Play()
	ctx.flashScreen(Color3.new(1, 1, 1))
	if fishing then
		ctx.impact(data.land)
		ctx.puff(data.land, Color3.fromRGB(220, 245, 255), 24, 1)
	else
		ctx.gunFlash()
	end

	local L = luckHeader()
	junk.luckGui = L.gui
	local shown = 1
	local function setLuck(x, bump)
		shown = x
		L.set(x)
		L.paint(L.tier(x))
		if bump then
			L.scale.Scale = 1 + bump
			TweenService:Create(L.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	L.gui.Enabled = true
	setLuck(1)

	local set = shot.dice or { "White" }
	local faces = shot.faces or {}
	local g = buildGui(set)
	junk.gui = g.sg
	local k = g.k

	local shake = 0
	local function jitter()
		if shake < 0.01 then return CFrame.identity end
		local j = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shake
		return CFrame.new(j)
	end

	local def = Trails.byId(data.trail or "")
	local c1 = def and def.colors and def.colors[1] or Color3.fromRGB(255, 240, 150)
	local c2 = def and def.colors and (def.colors[2] or def.colors[1]) or Color3.fromRGB(255, 150, 40)

	local bullet = ctx.makeBullet(data.food)
	pcall(function() bullet:ScaleTo(bullet:GetScale() * S.BULLET_SCALE) end)
	bullet:PivotTo(CFrame.lookAt(muzzle, muzzle + dir))
	bullet.Parent = workspace
	junk.bullet = bullet
	local host = bullet.PrimaryPart or bullet:FindFirstChildWhichIsA("BasePart", true)
	local trail
	if host then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.22, 0)
		a0.Parent = host
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.22, 0)
		a1.Parent = host
		trail = Instance.new("Trail")
		trail.Name = "ShotTrail"
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Lifetime = 0.9
		trail.MinLength = 0.02
		trail.Color = ColorSequence.new(c1, c2)
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
		trail.Enabled = false
		trail.Parent = host
		local sp = Instance.new("ParticleEmitter")
		sp.Name = "ShotSparkles"
		sp.Texture = SPARKLE
		sp.Color = ColorSequence.new(c1, c2)
		sp.LightEmission = 1
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		sp.Lifetime = NumberRange.new(0.4, 0.8)
		sp.Speed = NumberRange.new(0, 1.5)
		sp.SpreadAngle = Vector2.new(180, 180)
		sp.Rate = 90
		sp.Parent = a1
	end

	local nD = #set
	local multLines = {}
	if (tonumber(shot.ammo) or 1) > 1.001 then table.insert(multLines, { ("BAIT x%.2f"):format(shot.ammo), shot.ammo }) end
	if (tonumber(shot.rod) or 1) > 1.001 then table.insert(multLines, { ("%s x%g"):format(tostring(shot.rodName or "ROD"):upper(), shot.rod), shot.rod }) end
	if (tonumber(shot.pass) or 1) > 1.001 then table.insert(multLines, { ("PASS x%g"):format(shot.pass), shot.pass }) end
	if (tonumber(shot.lucky) or 1) > 1.001 then table.insert(multLines, { ((shot.castGrade and tostring(shot.castGrade):gsub("!", "") or "LUCKY") .. " CAST x%g"):format(shot.lucky), shot.lucky }) end
	local sweep = ShotLuck.sweep(nD)
	local stopGap, flyGap = ShotLuck.stopGap(nD), ShotLuck.flyGap(nD)
	local appearAt, rollAt, stopAt, flyAt = {}, {}, {}, {}
	local allRolling = ShotLuck.DICE_START + sweep + ShotLuck.DICE_DROP
	for i, d in ipairs(g.dice) do
		appearAt[i] = ShotLuck.DICE_START + sweep * d.x
		rollAt[i] = appearAt[i] + ShotLuck.DICE_DROP
		stopAt[i] = allRolling + ShotLuck.DICE_ROLL + stopGap * (i - 1)
	end
	local lastStop = stopAt[nD] or allRolling
	for i = 1, nD do flyAt[i] = lastStop + ShotLuck.RESULT_HOLD + flyGap * (i - 1) end
	local multAt = (flyAt[nD] or lastStop) + ShotLuck.DICE_FLY + 0.1
	local R = math.max(tonumber(data.release) or 0, ShotLuck.releaseFor(nD, #multLines))
	local function pillCentre()
		local v = L.value
		local c = v.AbsolutePosition + v.AbsoluteSize / 2
		if not L.gui.IgnoreGuiInset then c += game:GetService("GuiService"):GetGuiInset() end
		return c
	end

	local fastDist = math.min(S.FAST_DIST, (hitP - muzzle).Magnitude * 0.3)
	local function slowPos(el)
		if fishing then
			-- tug-of-war wobble on the line
			local k = math.clamp(el / math.max(0.1, R), 0, 1)
			local w = 0.35 + 0.9 * k
			return muzzle + Vector3.new(math.sin(el * 13) * w, math.sin(el * 9.3) * w * 0.6, math.cos(el * 11) * w * 0.5) - dir * (2.5 * k)
		end
		if el < S.FAST_TIME then
			local q = el / S.FAST_TIME
			return muzzle + dir * (fastDist * (1 - (1 - q) ^ 2))
		end
		return muzzle + dir * (fastDist + S.SLOW_DIST * math.clamp((el - S.FAST_TIME) / math.max(0.1, R - S.FAST_TIME), 0, 1))
	end
	local chaseCF = function(p)
		return CFrame.lookAt(p - dir * S.CHASE_BACK + up * S.CHASE_UP + right * S.CHASE_SIDE, p + dir * 40)
	end
	local endCF = chaseCF(slowPos(R))
	local sideOff = right * S.SIDE_DIST + up * S.SIDE_UP + dir * S.SIDE_AHEAD
	local chaseOff = -dir * S.CHASE_BACK + up * S.CHASE_UP + right * S.CHASE_SIDE
	local swingFrom = math.max(0.3, R - S.SWING_TIME)

	local camFocus = muzzle - dir * S.SIDE_LOOK_BACK
	local pips = 0
	local landed, appeared, flying, arrived = {}, {}, {}, {}
	local multShown = 0
	local luckNow = 1
	local t0 = os.clock()
	while true do
		local dtf = RunService.RenderStepped:Wait()
		local el = os.clock() - t0
		local sw = (el - ShotLuck.DICE_START + 0.12) / (sweep + 0.24)
		if S.DICE_SLASH and sw > -0.05 and sw < 1.2 then
			g.slash.Position = UDim2.new(sw * 1.25 - 0.1, 0, 0.5, 0)
			g.slash.Rotation = -8 + 16 * sw
			g.slash.ImageTransparency = sw < 0.08 and 1 - sw / 0.08 or (sw > 0.85 and math.min(1, (sw - 0.85) / 0.3) or 0.05)
		else
			g.slash.ImageTransparency = 1
		end
		for i, d in ipairs(g.dice) do
			if el >= appearAt[i] and not appeared[i] then
				appeared[i] = true
				d.img.ImageTransparency = 0
				d.img.Image = ShotLuck.FACES[d.face0]
			end
			if appeared[i] and not landed[i] then
				local D = d.D
				if el < rollAt[i] then
					local q = math.clamp((el - appearAt[i]) / ShotLuck.DICE_DROP, 0, 1)
					local e = TweenService:GetValue(q, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
					d.holder.Position = UDim2.fromOffset(d.sx, d.sy - (1 - e) * D * 2.4)
					d.img.Rotation = (1 - e) * (i % 2 == 0 and 40 or -40)
					d.scale.Scale = 1.25 - 0.25 * e
					d.streak.BackgroundTransparency = 1
				elseif el < stopAt[i] then
					local q = math.clamp((el - rollAt[i]) / (stopAt[i] - rollAt[i]), 0, 1)
					local spin = 16 * (1 - (1 - q) ^ 2.2)
					local hopK = 1 - q * 0.75
					local ph = spin % 1
					d.img.Image = ShotLuck.FACES[(d.face0 + math.floor(spin)) % 6 + 1]
					d.holder.Position = UDim2.fromOffset(d.sx + math.sin(spin * 2.1 + i) * D * 0.05, d.sy - math.sin(ph * math.pi) * D * 0.32 * hopK)
					d.img.Rotation = math.sin(spin * math.pi) * 22 * hopK
					d.scale.Scale = 1 + 0.07 * math.sin(ph * math.pi) - 0.06 * (1 - math.sin(ph * math.pi)) * hopK
				else
					landed[i] = true
					local f = math.clamp(faces[i] or 1, 1, 6)
					d.holder.Position = UDim2.fromOffset(d.sx, d.sy)
					d.img.Rotation = 0
					d.img.Image = ShotLuck.FACES[f]
					popTo(d.scale, 1.5, 1, 0.3)
					d.ring.Size = UDim2.fromScale(1, 1)
					d.ringStroke.Transparency = 0
					d.ringStroke.Thickness = 6
					TweenService:Create(d.ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(2.3, 2.3) }):Play()
					TweenService:Create(d.ringStroke, TweenInfo.new(0.4), { Transparency = 1, Thickness = 1 }):Play()
					d.val.Text = "x" .. tostring(f)
					d.val.TextTransparency = 0
					d.valStroke.Transparency = 0
					if f == 6 then
						d.mega = true
						d.valGrad.Enabled = true
						popTo(d.valScale, 2.4, 1.3, 0.5)
						popTo(d.scale, 1.9, 1.1, 0.45)
						d.ringStroke.Thickness = 10
						TweenService:Create(d.ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(3.2, 3.2) }):Play()
						Sfx.play("rare")
					else
						d.val.TextColor3 = f == 5 and GOLD or (f >= 3 and LUCK_GREEN or Color3.new(1, 1, 1))
						popTo(d.valScale, 1.7, 1, 0.3)
						Sfx.play("tick")
					end
				end
			end
			if d.mega and not flying[i] then
				d.valGrad.Rotation = (el * 160) % 360
				d.val.Rotation = math.sin(el * 9 + i) * 7
				d.img.Rotation = math.sin(el * 7 + i) * 5
			end
			if landed[i] and not flying[i] and el >= flyAt[i] then
				local a = d.img.AbsolutePosition + d.img.AbsoluteSize / 2
				local fl = d.img:Clone()
				fl.AnchorPoint = Vector2.new(0.5, 0.5)
				fl.Size = UDim2.fromOffset(d.img.AbsoluteSize.X, d.img.AbsoluteSize.Y)
				fl.Position = UDim2.fromOffset(a.X, a.Y)
				fl.ZIndex = 8
				fl.Parent = g.sg
				d.img.ImageTransparency = 1
				flying[i] = { img = fl, from = a, size = d.img.AbsoluteSize.X, scale = fl:FindFirstChildOfClass("UIScale") }
				if flying[i].scale then flying[i].scale.Scale = 1 end
				local va = d.val.AbsolutePosition + d.val.AbsoluteSize / 2
				local fv = d.val:Clone()
				fv.AnchorPoint = Vector2.new(0.5, 0.5)
				fv.Size = UDim2.fromOffset(d.val.AbsoluteSize.X, d.val.AbsoluteSize.Y)
				fv.Position = UDim2.fromOffset(va.X, va.Y)
				fv.Rotation = 0
				fv.ZIndex = 9
				local fvs = fv:FindFirstChildOfClass("UIScale")
				if fvs then fvs.Scale = 1 end
				fv.Parent = g.sg
				d.val.TextTransparency = 1
				d.valStroke.Transparency = 1
				flying[i].val, flying[i].valOff, flying[i].valSize = fv, va - a, d.val.AbsoluteSize
			end
			local fd = flying[i]
			if fd and not arrived[i] then
				local q = math.clamp((el - flyAt[i]) / ShotLuck.DICE_FLY, 0, 1)
				local e = q < 0.5 and 4 * q * q * q or 1 - (-2 * q + 2) ^ 3 / 2
				local to = pillCentre()
				local mid = fd.from:Lerp(to, e) + Vector2.new(0, -math.sin(math.pi * e) * fd.size * 1.1
					+ math.sin(math.pi * math.min(1, q * 4)) * fd.size * 0.08)
				fd.img.Position = UDim2.fromOffset(mid.X, mid.Y)
				fd.img.Rotation = e * 360
				local shrink = 1 - 0.75 * e
				local sz = fd.size * shrink * (1 + 0.15 * math.sin(math.pi * q))
				fd.img.Size = UDim2.fromOffset(sz, sz)
				if fd.val then
					local vp = mid + fd.valOff * shrink
					fd.val.Position = UDim2.fromOffset(vp.X, vp.Y)
					fd.val.Size = UDim2.fromOffset(fd.valSize.X * shrink, fd.valSize.Y * shrink)
					local fade = math.clamp((q - 0.75) / 0.25, 0, 1)
					fd.val.TextTransparency = fade
					local vs = fd.val:FindFirstChildOfClass("UIStroke")
					if vs then vs.Transparency = fade end
					local vg = fd.val:FindFirstChildOfClass("UIGradient")
					if vg and vg.Enabled then vg.Rotation = (el * 160) % 360 end
				end
				if q >= 1 then
					arrived[i] = true
					fd.img:Destroy()
					if fd.val then fd.val:Destroy() end
					local f = math.clamp(faces[i] or 1, 1, 6)
					pips = (pips == 0 and 1 or pips) * f
					luckNow = pips
					setLuck(luckNow, 0.35)
					L.burst(d.mega and Color3.fromRGB(255, 120, 230) or Color3.fromRGB(120, 255, 140), d.mega and 120 or 70)
					Sfx.play("tick")
				end
			end
		end
		if multShown < #multLines and el >= multAt + multShown * 0.3 then
			multShown += 1
			luckNow *= multLines[multShown][2]
			setLuck(luckNow, 0.4)
			L.burst(Color3.fromRGB(255, 225, 90), 80)
			Sfx.play("hit")
		end
		local bp = slowPos(el)
		bullet:PivotTo(CFrame.lookAt(bp, bp + dir))
		if junk.swoosh then junk.swoosh.Rotation = (el * 40) % 360 end
		local sv = smoother((el - swingFrom) / S.SWING_TIME)
		local off = sideOff:Lerp(chaseOff, sv)
		off = off.Unit * (sideOff.Magnitude + (chaseOff.Magnitude - sideOff.Magnitude) * sv)
		camFocus = camFocus:Lerp(bp - dir * S.SIDE_LOOK_BACK, math.min(1, dtf * S.CAM_FOLLOW))
		local pivot = camFocus:Lerp(bp, sv)
		local look = camFocus:Lerp(bp + dir * 40, sv)
		cam.CFrame = CFrame.lookAt(pivot + off, look)
		cam.FieldOfView = S.SIDE_FOV + (S.CHASE_FOV - S.SIDE_FOV) * sv
		if el >= R then break end
	end
	cam.CFrame = endCF
	cam.FieldOfView = S.CHASE_FOV
	local raw = tonumber(shot.raw) or luckNow
	setLuck(raw, 0.25)
	g.row.Visible = false
	for i, fd in pairs(flying) do
		if not arrived[i] and fd.img.Parent then fd.img:Destroy() end
		if not arrived[i] and fd.val and fd.val.Parent then fd.val:Destroy() end
	end

	plr:SetAttribute("ShotTarget", data.walker or -1)
	Sfx.play("shot")
	local from = slowPos(R)
	if trail then
		trail:Clear()
		trail.Enabled = true
	end
	local F = fishing and math.max(0.4, tonumber(data.flight) or 0.7) or math.max(1, tonumber(data.flight) or 3)
	local cut = (not fishing) and ShotLuck.flightFrom(from, hitP, data.zone, Cfg.bounds) or nil
	if cut then
		F = math.max(1, F - ShotLuck.FLIGHT_DASH)
		local d0 = os.clock()
		local dashTo = from + dir * S.DASH_DIST
		while true do
			local dt = RunService.RenderStepped:Wait()
			local q = math.min(1, (os.clock() - d0) / ShotLuck.FLIGHT_DASH)
			local p = from:Lerp(dashTo, q * q)
			bullet:PivotTo(CFrame.lookAt(p, p + dir))
			local off = -dir * S.CHASE_BACK + up * S.CHASE_UP + right * S.CHASE_SIDE
			cam.CFrame = CFrame.lookAt(p + off, p + dir * 40) * jitter()
			cam.FieldOfView += (S.CHASE_FOV + S.DASH_FOV - cam.FieldOfView) * math.min(1, dt * 10)
			if q >= 1 then break end
		end
		ctx.flashScreen(Color3.new(1, 1, 1))
		from = cut
		local streaks = {}
		for _, d in ipairs(bullet:GetDescendants()) do
			if d:IsA("Trail") and d.Enabled then
				d.Enabled = false
				d:Clear()
				table.insert(streaks, d)
			end
		end
		bullet:PivotTo(CFrame.lookAt(from, from + dir))
		for _, d in ipairs(streaks) do d.Enabled = true end
		cam.CFrame = CFrame.lookAt(from - dir * S.CHASE_BACK + up * S.CHASE_UP + right * S.CHASE_SIDE, from + dir * 40)
	end
	local white = Color3.new(1, 1, 1)
	local mutDef = data.mutation and Mutations.byId(data.mutation) or nil
	local mutColour = mutDef and ctx.mutationColour(data.mutation, white) or c1
	local mutPending = mutDef ~= nil
	local blendFrom, blend0
	local function mutCol(m)
		return ctx.mutationColour(m.id, white)
	end
	local function mutSeq(m)
		if m.rainbow then return RAINBOW_SEQ end
		local th = MUT_THEME[m.id]
		if th and th.a then return ColorSequence.new(th.a, th.b) end
		local c = mutCol(m)
		return ColorSequence.new(c:Lerp(white, 0.4), c)
	end
	local function oddsText(n)
		n = tonumber(n) or 1
		local s = n >= 1000 and ((("%.1f"):format(n / 1000):gsub("%.0$", "")) .. "K") or tostring(math.floor(n + 0.5))
		return "1 in " .. s .. " CHANCE"
	end
	local function trailSeq(m)
		if m.rainbow then return RAINBOW_SEQ end
		return ColorSequence.new(mutCol(m))
	end
	local function infuse(p, speed)
		local style = MUT_THEME[mutDef.id] or MUT_THEME.Golden
		local _, bs = bullet:GetBoundingBox()
		local bz = math.clamp(math.max(bs.X, bs.Y, bs.Z), 0.6, 4)
		local scale0 = bullet:GetScale()
		local axisCF = bullet:GetPivot()
		local parts, orig, mat0, along, rnd = {}, {}, {}, {}, {}
		local lo, hi = math.huge, -math.huge
		for _, d in ipairs(bullet:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
				orig[d] = d.Color
				mat0[d] = d.Material
				local z = axisCF:PointToObjectSpace(d.Position).Z
				lo, hi = math.min(lo, z), math.max(hi, z)
			end
		end
		for _, q in ipairs(parts) do
			along[q] = 1 - (axisCF:PointToObjectSpace(q.Position).Z - lo) / math.max(1e-3, hi - lo)
			rnd[q] = math.random()
		end
		local spark = bullet:FindFirstChild("ShotSparkles", true)
		local trails, tr0 = {}, {}
		for _, d in ipairs(bullet:GetDescendants()) do
			if d:IsA("Trail") then
				table.insert(trails, d)
				tr0[d] = d.Color.Keypoints[1].Value
			end
		end
		local spark0 = spark and spark.Color.Keypoints[1].Value or white
		local fx = Instance.new("Folder")
		fx.Name = "MutationShot"
		fx.Parent = workspace
		junk.mutFx = fx
		local function anchoredPart(shape, size)
			local q = Instance.new("Part")
			q.Shape = shape
			q.Size = size
			q.Transparency = 1
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
			return q
		end
		local function ring(diam, thick)
			local q = anchoredPart(Enum.PartType.Block, Vector3.new(diam, diam, 0.05))
			local strokes = {}
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
				local sg = Instance.new("SurfaceGui")
				sg.Face = face
				sg.LightInfluence = 0
				sg.Brightness = 3
				sg.CanvasSize = Vector2.new(256, 256)
				sg.Parent = q
				local fr = Instance.new("Frame")
				fr.BackgroundTransparency = 1
				fr.AnchorPoint = Vector2.new(0.5, 0.5)
				fr.Position = UDim2.fromScale(0.5, 0.5)
				fr.Size = UDim2.fromScale(0.9, 0.9)
				fr.Parent = sg
				local cr = Instance.new("UICorner")
				cr.CornerRadius = UDim.new(0.5, 0)
				cr.Parent = fr
				local st = Instance.new("UIStroke")
				st.Thickness = thick
				st.Color = white
				st.Parent = fr
				table.insert(strokes, st)
			end
			q.Parent = fx
			return q, strokes
		end
		local function tint(strokes, c, tr)
			for _, st in ipairs(strokes) do
				st.Color = c
				if tr then st.Transparency = tr end
			end
		end
		local col = mutCol(mutDef)
		local seqC = mutSeq(mutDef)
		local base = host or parts[1]
		local light = Instance.new("PointLight")
		light.Range = bz * 8 + 10
		light.Brightness = 0
		light.Shadows = false
		light.Color = col
		light.Parent = base
		local core = Instance.new("Attachment")
		core.Parent = base
		local pop = Instance.new("ParticleEmitter")
		pop.Texture = SPARKLE
		pop.LightEmission = 1
		pop.LightInfluence = 0
		pop.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, bz * 0.4), NumberSequenceKeypoint.new(1, 0) })
		pop.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		pop.Lifetime = NumberRange.new(0.3, 0.7)
		pop.Speed = NumberRange.new(bz * 2, bz * 6)
		pop.Drag = 4
		pop.SpreadAngle = Vector2.new(180, 180)
		pop.Rate = 0
		pop.Parent = core
		local shell = anchoredPart(Enum.PartType.Ball, Vector3.one * bz * 7)
		shell.Parent = fx
		local inward = Instance.new("ParticleEmitter")
		inward.Shape = Enum.ParticleEmitterShape.Sphere
		inward.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		inward.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		inward.LockedToPart = true
		inward.Texture = MUT_TEX[style.tex] or SPARKLE
		inward.Color = seqC
		inward.LightEmission = style.dim and 0 or 1
		inward.LightInfluence = 0
		inward.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, bz * 0.15), NumberSequenceKeypoint.new(0.7, bz * 0.45), NumberSequenceKeypoint.new(1, 0) })
		inward.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(1, 0.2) })
		inward.Lifetime = NumberRange.new(0.45)
		inward.Speed = NumberRange.new(bz * 3.5 / 0.45)
		inward.Rotation = NumberRange.new(0, 360)
		inward.RotSpeed = NumberRange.new(-200, 200)
		inward.Rate = 0
		inward.Parent = shell
		local comets = {}
		for i = 1, style.comets or 0 do
			local cp = anchoredPart(Enum.PartType.Ball, Vector3.one * bz * 0.22)
			cp.Transparency = 0
			cp.Material = Enum.Material.Neon
			local c0 = style.rainbow and Color3.fromHSV((i - 1) / style.comets, 0.8, 1) or (i % 2 == 0 and style.a or style.b)
			cp.Color = c0
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, bz * 0.1, 0)
			a0.Parent = cp
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -bz * 0.1, 0)
			a1.Parent = cp
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = ColorSequence.new(c0)
			tr.LightEmission = 1
			tr.LightInfluence = 0
			tr.FaceCamera = true
			tr.Lifetime = 0.35
			tr.WidthScale = NumberSequence.new(1, 0)
			tr.Transparency = NumberSequence.new(0, 1)
			tr.Parent = cp
			cp.Parent = fx
			comets[i] = { part = cp, off = (i - 1) / style.comets * math.pi * 2 }
		end
		local r1, s1 = ring(bz * 3.2, 14)
		local r2, s2 = ring(bz * 5, 7)
		tint(s1, col)
		tint(s2, col:Lerp(white, 0.45))
		local box, name, cap = g.box, g.rollName, g.rollCap
		box.BackgroundTransparency = 1
		local boxStroke = box:FindFirstChildOfClass("UIStroke")
		if boxStroke then boxStroke.Enabled = false end
		box.Size = UDim2.fromOffset(540, 150)
		box.Rotation = 0
		local boxPos = box.Position
		local deep = mutDef.rainbow and Color3.fromRGB(55, 20, 85) or col:Lerp(Color3.new(0, 0, 0), 0.72)
		cap.Text = oddsText(mutDef.chance)
		cap.MaxVisibleGraphemes = 0
		name.Text = string.upper(mutDef.name or mutDef.id) .. " CATCH!"
		name.TextColor3 = white
		local nameStroke = name:FindFirstChildOfClass("UIStroke")
		local stroke0 = nameStroke and { nameStroke.Thickness, nameStroke.Color }
		if nameStroke then
			nameStroke.Thickness = 5
			nameStroke.Color = deep
		end
		local glow = name:Clone()
		glow.Name = "MutGlow"
		for _, ch in ipairs(glow:GetChildren()) do ch:Destroy() end
		glow.ZIndex = name.ZIndex - 1
		glow.TextColor3 = col
		glow.TextTransparency = 0.2
		local gs = Instance.new("UIStroke")
		gs.Thickness = 7
		gs.Color = col
		gs.Transparency = 0.65
		gs.LineJoinMode = Enum.LineJoinMode.Round
		gs.Parent = glow
		glow.Parent = box
		local grad = Instance.new("UIGradient")
		if mutDef.rainbow then
			grad.Color = RAINBOW_SEQ
		else
			local soft = col:Lerp(white, 0.6)
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, col),
				ColorSequenceKeypoint.new(0.38, col),
				ColorSequenceKeypoint.new(0.47, soft),
				ColorSequenceKeypoint.new(0.5, white),
				ColorSequenceKeypoint.new(0.53, soft),
				ColorSequenceKeypoint.new(0.62, col),
				ColorSequenceKeypoint.new(1, col),
			})
			grad.Rotation = 25
			grad.Offset = Vector2.new(-1.2, 0)
		end
		grad.Parent = name
		local stars = {}
		for i = 1, 6 do
			local im = Instance.new("ImageLabel")
			im.Name = "MutStar"
			im.BackgroundTransparency = 1
			im.Image = MUT_TEX[style.tex] or SPARKLE
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			local a = (i - 0.5) / 6 * math.pi * 2
			local px, py = 0.5 + math.cos(a) * 0.53, 0.6 + math.sin(a) * 0.5
			im.Position = UDim2.fromScale(px, py)
			im.Size = UDim2.fromOffset(0, 0)
			im.ImageColor3 = (i % 2 == 0) and white or (mutDef.rainbow and Color3.fromHSV(i / 6, 0.7, 1) or col)
			im.ZIndex = name.ZIndex + 1
			im.Parent = box
			stars[i] = { img = im, ph = math.random() * 6, x = px, y = py, a = a }
		end
		box.Visible = true
		popTo(g.boxPop, 2.3 * k, k, 0.35)
		Sfx.play("hit")
		local function heat(h)
			if h < 0.45 then return Color3.fromRGB(110, 14, 6):Lerp(Color3.fromRGB(255, 70, 10), h / 0.45) end
			return Color3.fromRGB(255, 70, 10):Lerp(Color3.fromRGB(255, 215, 110), (h - 0.45) / 0.55)
		end
		local function paint(c, el)
			local kind = style.fill
			for i, q in ipairs(parts) do
				local o, u = orig[q], along[q]
				local target = mutDef.rainbow and Color3.fromHSV((u * 0.8 - el * 0.9) % 1, 0.8, 1) or col
				local cl, lit = o, false
				if kind == "sweep" or kind == "freeze" then
					local uu = kind == "sweep" and u or 1 - u
					local d = c * 1.3 - 0.15 - uu
					if d >= 0.12 then
						cl, lit = target, true
					elseif d > -0.02 then
						cl = white
					end
				elseif kind == "facets" then
					local thr = rnd[q] * 0.85
					if c > thr + 0.08 then
						cl, lit = target, true
					elseif c > thr then
						cl = white
					end
				elseif kind == "heat" then
					local h = math.clamp(c * 1.15 - (1 - u) * 0.15, 0, 1)
					cl = o:Lerp(heat(h), math.min(1, h * 2.5))
					lit = h > 0.7
				elseif kind == "flicker" then
					local on = math.sin(el * (18 + rnd[q] * 30) + rnd[q] * 6) > 1 - 2.2 * c
					if on then
						cl, lit = (i % 2 == 0) and style.a or style.b, true
					else
						cl = o:Lerp(Color3.new(0, 0, 0), 0.35 * c)
					end
				elseif kind == "eclipse" then
					local dark = o:Lerp(Color3.fromRGB(10, 6, 16), smooth(math.min(1, c / 0.6)))
					local rim = math.clamp((c - 0.6) / 0.4, 0, 1) * (0.5 + 0.5 * math.sin(el * 14 + u * 6))
					cl, lit = dark:Lerp(style.a, rim * 0.7), c > 0.3
				elseif kind == "cosmos" then
					cl = o:Lerp(style.b:Lerp(style.a, 0.5 + 0.5 * math.sin(el * 3 + u * 5)), c)
					if math.sin(el * 9 + rnd[q] * 40) > 0.93 then cl = white end
					lit = c > 0.5
				else
					cl, lit = o:Lerp(target, c), c > 0.6
				end
				q.Color = cl
				q.Material = lit and style.mat or mat0[q]
			end
		end
		local burstAt = S.MUT_ENTER + S.MUT_ROLL
		local endAt = burstAt + S.MUT_BURST
		local camStart, fovStart = cam.CFrame, cam.FieldOfView
		local camD = bz * 2.2 + 2.2
		local bp, v = p, speed
		local spin, burst, popAt = 0, false, 0
		local waves = {}
		local shineAt = 0.35
		local function textFx(el, c)
			cap.MaxVisibleGraphemes = math.clamp(math.floor((el - 0.2) * 45), 0, #cap.Text)
			local q = burst and math.clamp((el - burstAt) / 0.6, 0, 1) or 0
			if mutDef.rainbow then
				grad.Rotation = (el * 140) % 360
				local hc = Color3.fromHSV((el * 0.8) % 1, 0.7, 1)
				glow.TextColor3 = hc
				gs.Color = hc
			else
				local sp = (el - shineAt) / 0.5
				if sp >= 1 then
					shineAt = el + (burst and 0.3 or 0.55)
					sp = -1
				end
				grad.Offset = Vector2.new(sp >= 0 and (-1.2 + 2.4 * sp) or -1.2, 0)
			end
			local beat = 0.5 + 0.5 * math.sin(el * (8 + 10 * c))
			if burst then
				gs.Thickness = 9 + 16 * (1 - q)
				gs.Transparency = 0.3 + 0.3 * q
			else
				gs.Thickness = 7 + 6 * c * beat
				gs.Transparency = 0.65 - 0.3 * c
			end
			for _, s in ipairs(stars) do
				local tw = 0.5 + 0.5 * math.sin(el * 7 + s.ph)
				local r = burst and 0.4 * (1 - (1 - q) ^ 2) or 0
				s.img.Position = UDim2.fromScale(s.x + math.cos(s.a) * r, s.y + math.sin(s.a) * r)
				local sz = burst and (40 * (1 - q) + 8) or (10 + 22 * tw) * (0.25 + 0.75 * c)
				s.img.Size = UDim2.fromOffset(sz, sz)
				s.img.Rotation = el * 120 + s.ph * 60
				s.img.ImageTransparency = burst and q or 0.55 * (1 - tw)
			end
			if burst and el - burstAt < 0.35 then
				local amp = 12 * (1 - (el - burstAt) / 0.35)
				box.Position = boxPos + UDim2.fromOffset((math.random() - 0.5) * amp, (math.random() - 0.5) * amp)
			else
				box.Position = boxPos
			end
		end
		local t0 = os.clock()
		while true do
			local dt = RunService.RenderStepped:Wait()
			local el = os.clock() - t0
			v *= math.exp(-dt * 14)
			bp += dir * (v + bz * 0.6) * dt
			local c = math.clamp((el - S.MUT_ENTER) / S.MUT_ROLL, 0, 1)
			spin += dt * (3 + 12 * c)
			local shakeV = Vector3.zero
			if not burst and style.fill == "heat" then
				shakeV = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * bz * 0.08 * c
			end
			if burst then
				local q = math.clamp((el - burstAt) / 0.35, 0, 1)
				local grow = 1 + 0.3 * TweenService:GetValue(q, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				pcall(function() bullet:ScaleTo(scale0 * grow) end)
			else
				pcall(function() bullet:ScaleTo(scale0 * (1 + 0.07 * c * math.sin(el * 22))) end)
			end
			bullet:PivotTo(CFrame.lookAt(bp + shakeV, bp + shakeV + dir) * CFrame.Angles(0, 0, spin))
			shell.CFrame = CFrame.new(bp)
			if not burst then
				local tc = mutDef.rainbow and Color3.fromHSV((el * 0.8) % 1, 0.75, 1) or col
				paint(c, el)
				for _, tr in ipairs(trails) do tr.Color = ColorSequence.new(tr0[tr]:Lerp(tc, c)) end
				if spark then spark.Color = ColorSequence.new(spark0:Lerp(tc, c)) end
				inward.Rate = el > S.MUT_ENTER and (12 + 70 * c) or 0
				if el >= popAt then
					popAt = el + 0.12
					pop.Color = ColorSequence.new(tc)
					pop:Emit(math.floor(2 + 6 * c))
				end
				for i, cm in ipairs(comets) do
					local r = bz * 2.6 * (1 - 0.85 * c)
					local a = cm.off + el * (5 + 10 * c)
					cm.part.Position = bp + (right * math.cos(a) + up * math.sin(a)) * r + dir * math.sin(a * 2 + i) * bz * 0.3
					if style.rainbow then cm.part.Color = Color3.fromHSV(((i - 1) / #comets + el * 0.5) % 1, 0.8, 1) end
				end
				local ringCF = CFrame.lookAt(bp, bp + dir)
				local pulse = 1 + 0.1 * math.sin(el * (10 + 14 * c))
				local d1 = bz * 3.2 * (1.3 - 0.45 * c) * pulse
				local d2 = bz * 5 * (1.2 - 0.4 * c) * (2 - pulse)
				r1.Size = Vector3.new(d1, d1, 0.05)
				r1.CFrame = ringCF * CFrame.Angles(0, 0, spin * 0.5)
				r2.Size = Vector3.new(d2, d2, 0.05)
				r2.CFrame = ringCF
				if mutDef.rainbow then
					tint(s1, tc)
					tint(s2, Color3.fromHSV((el * 0.8 + 0.5) % 1, 0.6, 1))
				end
				light.Brightness = 1 + 4 * c
				shake = math.max(shake, 0.06 * c)
				if el > S.MUT_ENTER + 0.1 then
					g.boxPop.Scale = k * (1 + 0.05 * c * math.sin(el * 16))
					box.Rotation = math.sin(el * 5) * 3 * c
				end
			end
			if not burst and el >= burstAt then
				burst = true
				inward.Rate = 0
				for _, cm in ipairs(comets) do cm.part:Destroy() end
				comets = {}
				for q, c0 in pairs(orig) do q.Color = c0 end
				pcall(Mutations.apply, bullet, mutDef.id)
				for _, q in ipairs(parts) do q.Material = style.mat or mat0[q] end
				if trail then
					trail.Color = trailSeq(mutDef)
					trail.Lifetime = 1.3
					trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 0.3) })
				end
				if spark then
					spark.Color = seqC
					spark.Rate = 160
				end
				for _, tr in ipairs(trails) do tr.Color = trailSeq(mutDef) end
				local bsp = style.burstSpeed or 1
				for i, key in ipairs({ style.tex, style.extra or false }) do
					if key and MUT_TEX[key] then
						local e = Instance.new("ParticleEmitter")
						e.Name = "MutationShotFx" .. i
						e.Texture = MUT_TEX[key]
						e.Color = seqC
						e.LightEmission = style.dim and 0.2 or 1
						e.LightInfluence = 0
						e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, bz * (i == 1 and 0.55 or 1.1)), NumberSequenceKeypoint.new(1, 0) })
						e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, i == 1 and 0 or 0.4), NumberSequenceKeypoint.new(1, 1) })
						e.Lifetime = NumberRange.new(0.6, 1.2)
						e.Speed = NumberRange.new(bz * bsp, bz * 4 * bsp)
						e.Drag = 2
						e.SpreadAngle = Vector2.new(180, 180)
						e.Rotation = NumberRange.new(0, 360)
						e.RotSpeed = NumberRange.new(-180, 180)
						e.Rate = i == 1 and 70 or 25
						e.Parent = core
						e:Emit(i == 1 and 45 or 12)
					end
				end
				r1:Destroy()
				r2:Destroy()
				local nW = style.waves or 2
				for j = 1, nW do
					local diam = bz * (18 - (j - 1) * 5)
					local q, st = ring(bz * 2, j == 1 and 16 or 10)
					local wc = mutDef.rainbow and Color3.fromHSV((j - 1) / nW, 0.7, 1)
						or (nW >= 3 and (j % 2 == 1 and style.a or style.b))
						or (j == 1 and col or white)
					tint(st, wc, 1)
					q.CFrame = CFrame.lookAt(bp, bp + dir)
					waves[j] = { part = q, strokes = st, to = diam, delay = (j - 1) * 0.09, colour = wc }
				end
				light.Color = col
				light.Brightness = 10
				ctx.flashScreen(col)
				ctx.mutationGlow(mutDef.id)
				pop.Color = seqC
				pop:Emit(70)
				popTo(g.boxPop, 1.7 * k, k, 0.45)
				grad.Enabled = false
				task.delay(0.1, function() grad.Enabled = true end)
				shineAt = el + 0.1
				box.Rotation = 0
				Sfx.play("rare")
				shake = math.max(shake, style.shake or 0.3)
			end
			if burst then
				for _, wv in ipairs(waves) do
					local q = math.clamp((el - burstAt - wv.delay) / S.MUT_BURST, 0, 1)
					local e = 1 - (1 - q) ^ 3
					local dd = bz * 2 + (wv.to - bz * 2) * e
					wv.part.Size = Vector3.new(dd, dd, 0.05)
					wv.part.CFrame = CFrame.lookAt(bp, bp + dir)
					local wc = mutDef.rainbow and Color3.fromHSV((el * 1.5 + wv.delay * 4) % 1, 0.7, 1) or wv.colour
					tint(wv.strokes, wc, q > 0 and q or 1)
				end
				light.Brightness = 2 + 8 * (1 - math.clamp((el - burstAt) / S.MUT_BURST, 0, 1))
			end
			textFx(el, c)
			local ang = 0.3 + el * 0.5
			local side = right * math.cos(ang) + up * math.sin(ang)
			local want = CFrame.lookAt(bp + side * camD - dir * camD * 0.35, bp + dir * bz * 0.5)
			local e = smoother(math.min(1, el / S.MUT_ENTER))
			cam.CFrame = camStart:Lerp(want, e) * jitter()
			cam.FieldOfView = fovStart + (60 - fovStart) * e
			shake *= math.exp(-dt * 6)
			if el >= endAt then break end
		end
		for _, wv in ipairs(waves) do wv.part:Destroy() end
		shell:Destroy()
		light.Brightness = 2
		grad:Destroy()
		glow:Destroy()
		for _, s in ipairs(stars) do s.img:Destroy() end
		if nameStroke then nameStroke.Thickness, nameStroke.Color = stroke0[1], stroke0[2] end
		cap.MaxVisibleGraphemes = -1
		box.Position = boxPos
		box.Rotation = 0
		box.Visible = false
		return bp
	end
	local dist = (hitP - from).Magnitude
	local mix = math.clamp(dist / 1500, 0.3, 1)
	local impactPos = hitP - dir * 16 + up * 5 + right * 7
	local impactCF = CFrame.lookAt(impactPos, hitP)
	local zoneSeen = 0
	local luckGoal = raw
	local f0 = os.clock()
	local lastP = from
	while true do
		local dt = RunService.RenderStepped:Wait()
		local a = math.min(1, (os.clock() - f0) / F)
		local f = a + ((1 - (1 - a) ^ 2.5) - a) * mix
		local arcH = math.clamp((hitP - from).Magnitude * 0.12, 4, 70)
		local p = from:Lerp(hitP, f) + up * (arcH * 4 * f * (1 - f))
		if mutPending and f >= S.MUT_AT then
			mutPending = false
			local speed = (p - lastP).Magnitude / math.max(dt, 1 / 240)
			p = infuse(p, speed)
			from, F, f0, a = p, math.max(0.5, F * (1 - a)), os.clock(), 0
			mix = math.clamp((hitP - from).Magnitude / 1500, 0.3, 1)
			blendFrom, blend0 = cam.CFrame, os.clock()
			Sfx.play("shot")
		end
		lastP = p
		bullet:PivotTo(CFrame.lookAt(p, p + dir))
		if junk.swoosh then junk.swoosh.Rotation = (os.clock() * 200) % 360 end
		local zn = math.min(zoneOf(p.Z), tonumber(data.zone) or Cfg.ZONES)
		if zn > zoneSeen then
			zoneSeen = zn
			luckGoal = ShotLuck.zoneLuck(raw, zn)
		end
		if math.abs(shown - luckGoal) > 0.004 then
			setLuck(shown + (luckGoal - shown) * math.min(1, dt * 6))
		end
		local cen = smooth((a - S.CENTRE_FROM) / (1 - S.CENTRE_FROM))
		local off = (-dir * S.CHASE_BACK + up * S.CHASE_UP + right * S.CHASE_SIDE):Lerp(-dir * S.CHASE_BACK + up * S.CENTRE_UP, cen)
		local chase = CFrame.lookAt(p + off, (p + dir * 40):Lerp(hitP, cen))
		local kk = smooth(1 - (hitP - p).Magnitude / S.IMPACT_NEAR)
		local want = chase:Lerp(impactCF, kk)
		if blendFrom then
			local b = smoother(math.min(1, (os.clock() - blend0) / 0.45))
			want = blendFrom:Lerp(want, b)
			if b >= 1 then blendFrom = nil end
		end
		cam.CFrame = want * jitter()
		cam.FieldOfView = S.CHASE_FOV + (S.IMPACT_FOV - S.CHASE_FOV) * kk
		if a >= 1 then break end
	end
	setLuck(tonumber(shot.eff) or luckGoal, 0.35)

	for _, d in ipairs(bullet:GetDescendants()) do
		if d:IsA("BasePart") then d.Transparency = 1 end
		if d:IsA("ParticleEmitter") then d.Enabled = false end
		if d:IsA("BillboardGui") then d.Enabled = false end
		if d:IsA("Beam") or d:IsA("Light") then d.Enabled = false end
	end
	Debris:AddItem(bullet, 3)
	junk.bullet = nil
	if walker and walker.Parent then
		for _, d in ipairs(walker:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 1 end
			if d:IsA("ParticleEmitter") then d.Enabled = false end
		end
	end
	local ground = Vector3.new(hitP.X, groundY, hitP.Z)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	local facing = CFrame.lookAt(Vector3.zero, flat.Magnitude > 1e-3 and -flat.Unit or Vector3.zAxis).Rotation
	if walker then
		local look = walker:GetPivot().LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 1e-3 then facing = CFrame.lookAt(Vector3.zero, look.Unit).Rotation end
	end
	local animalH = 3
	local function put(m)
		m:PivotTo(CFrame.new(ground) * facing)
		local bcf, bs = m:GetBoundingBox()
		local lift = groundY - (bcf.Position.Y - bs.Y / 2)
		m:PivotTo(CFrame.new(ground + Vector3.new(0, lift, 0)) * facing)
		animalH = bs.Y
	end
	local hitCol = mutDef and mutColour or c1
	ctx.impact(ground)
	ctx.puff(hitP, hitCol, 34, 1, SPARKLE)
	ctx.puff(hitP, Color3.new(1, 1, 1), 20, 1.2)
	ctx.flashScreen(hitCol)
	shake = 0.8
	Sfx.play("hit")

	local animal = ctx.animalModel(data.zone, data.tier, 1, data.species, nil)
	junk.animal = animal
	local AS = Cfg.ANIMAL_SCALE or {}
	local raw0 = 1
	if animal then raw0 = animal:GetScale() / (AS[1] or 1) end
	local scaleOf = function(i) return raw0 * (AS[S.PRESENT_SIZE] or 1) * S.GROW_STEP ^ (i - 1) end
	local nS = #Cfg.SIZES
	local final = math.clamp(tonumber(data.size) or 1, 1, nS)
	local frameH, frameW = 3, 3
	if animal then
		animal:ScaleTo(scaleOf(final))
		local _, fb = animal:GetBoundingBox()
		frameH, frameW = fb.Y, math.max(fb.X, fb.Z)
		animal:ScaleTo(scaleOf(1))
	end

	local camPos = cam.CFrame.Position
	local ang = math.atan2(camPos.X - hitP.X, camPos.Z - hitP.Z)
	local orbitR = math.max(11, frameW * 1.25 + frameH * 0.6 + 6)
	local orbitH = frameH * 0.55 + orbitR * 0.3
	local orbitLook = ground + Vector3.new(0, frameH * 0.4, 0)
	local fromCF, fromFov, o0 = cam.CFrame, cam.FieldOfView, os.clock()
	local idleRig, idleCF
	local idle0, idlePhase, idleHop = 0, 0, false
	local function showOff(dt)
		local t = os.clock()
		local el = t - idle0
		local cyc = el > 0 and el % 3.4 or 99
		local hopU = cyc < 0.55 and cyc / 0.55 or nil
		local trot = cyc > 1.6 and cyc < 2.7
		local y = hopU and animalH * 0.16 * math.sin(math.pi * hopU) or 0
		local pitch = hopU and 0.18 * math.sin(2 * math.pi * hopU) or 0
		local yaw = 0.55 * math.sin(math.max(0, el) * 0.9)
		idlePhase += dt * (hopU and 16 or trot and 9 or 1.2)
		if idleHop and not hopU then
			ctx.puff(ground + Vector3.new(0, 0.3, 0), Color3.fromRGB(235, 225, 205), 8, math.max(0.4, animalH * 0.05))
		end
		idleHop = hopU ~= nil
		local cf = idleCF * CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		Rig.pose(idleRig, cf, idlePhase, t, hopU ~= nil or trot)
	end
	local function orbit(dt)
		ang += dt * S.ORBIT_SPEED
		local pos = ground + Vector3.new(math.sin(ang) * orbitR, orbitH, math.cos(ang) * orbitR)
		pos = Vector3.new(math.clamp(pos.X, S.CAM_X[1], S.CAM_X[2]), pos.Y, pos.Z)
		local e = smooth(math.min(1, (os.clock() - o0) / S.ORBIT_IN))
		cam.CFrame = fromCF:Lerp(CFrame.lookAt(pos, orbitLook), e) * jitter()
		cam.FieldOfView = fromFov + (S.IMPACT_FOV - fromFov) * e
		shake *= math.exp(-dt * 8)
		if idleRig then pcall(showOff, dt) end
	end
	local function hold(seconds)
		local h0 = os.clock()
		while os.clock() - h0 < seconds do
			orbit(RunService.RenderStepped:Wait())
		end
	end

	-- The animal shows up for real at the smallest size and grows ONE SIZE AT A TIME up to its real size:
	-- every step is a hit (pop, wobble, dust, harder camera shake, the size name). Then, if it has a
	-- mutation, it charges up white and transforms in a burst of the mutation's colour.
	junk.finalSil = nil
	junk.sil = {}
	g.box.Visible = false
	local FONT_BIG = Enum.Font.FredokaOne
	local function sizeLabel(text, colour, big)
		if not (animal and animal.PrimaryPart) then return end
		local old = animal:FindFirstChild("RevealLabel")
		if old then old:Destroy() end
		local bb = Instance.new("BillboardGui")
		bb.Name = "RevealLabel"
		bb.Adornee = animal.PrimaryPart
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Size = UDim2.fromOffset(big and 420 or 300, big and 100 or 72)
		bb.StudsOffsetWorldSpace = Vector3.new(0, animalH * 0.75 + 1.4, 0)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = FONT_BIG
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = colour or Color3.new(1, 1, 1)
		local st = Instance.new("UIStroke")
		st.Thickness = big and 5 or 4
		st.Color = Color3.fromRGB(20, 14, 30)
		st.Parent = t
		local sc = Instance.new("UIScale")
		sc.Scale = 0
		sc.Parent = t
		t.Parent = bb
		bb.Parent = animal
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(big and 1.4 or 0.75, function()
			if bb.Parent then
				TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
				TweenService:Create(st, TweenInfo.new(0.25), { Transparency = 1 }):Play()
				task.delay(0.3, function() bb:Destroy() end)
			end
		end)
	end
	local function centre()
		return ground + Vector3.new(0, animalH * 0.5, 0)
	end
	local start = math.min(final, 2) -- Small: the smallest size that can be fished
	if animal then
		animal:ScaleTo(scaleOf(start))
		put(animal)
		animal.Parent = workspace
		ctx.puff(centre(), Color3.new(1, 1, 1), 22, 0.8, SPARKLE)
		sizeLabel((Cfg.SIZES[start] and Cfg.SIZES[start].name or "Small"):upper(), SIZE_COLOUR[start])
	end
	hold(0.6)
	for step = start + 1, final do
		local a0, a1 = scaleOf(step - 1), scaleOf(step)
		Sfx.play("hit")
		local h0 = os.clock()
		local growFor = 0.3
		while true do
			local dt = RunService.RenderStepped:Wait()
			local x = math.min(1, (os.clock() - h0) / growFor)
			if animal then
				animal:ScaleTo(a0 + (a1 - a0) * backOut(x))
				put(animal)
				local w = (1 - x) * 0.28
				animal:PivotTo(animal:GetPivot() * CFrame.Angles(0, math.sin(x * 24) * w, math.sin(x * 31) * w * 0.6))
			end
			orbit(dt)
			if x >= 1 then break end
		end
		if animal then put(animal) end
		-- bigger sizes hit harder
		shake = math.max(shake, 0.3 + 0.18 * (step - 2))
		ctx.puff(ground + Vector3.new(0, 0.3, 0), Color3.fromRGB(235, 225, 205), 12 + step * 5, math.max(0.5, animalH * 0.09))
		ctx.puff(centre(), SIZE_COLOUR[step] or GOLD, 16 + step * 4, math.max(0.6, animalH * 0.08), SPARKLE)
		if step >= 5 then ctx.flashScreen(SIZE_COLOUR[step] or GOLD) end
		sizeLabel((Cfg.SIZES[step].name):upper() .. "!", SIZE_COLOUR[step], step >= 5)
		-- the wait grows a little each time: will it grow again?
		hold(0.38 + 0.1 * (step - start))
	end
	if animal and mutDef then
		-- charge: shaking harder and harder, glowing white
		local hl = Instance.new("Highlight")
		hl.FillColor = Color3.new(1, 1, 1)
		hl.OutlineColor = mutColour
		hl.FillTransparency = 1
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = animal
		Sfx.play("tick")
		local h0 = os.clock()
		local charge = 0.8
		while true do
			local dt = RunService.RenderStepped:Wait()
			local x = math.min(1, (os.clock() - h0) / charge)
			hl.FillTransparency = 1 - 0.85 * x
			put(animal)
			local j = 0.05 + 0.12 * x
			animal:PivotTo(animal:GetPivot() * CFrame.new((math.random() - 0.5) * j * animalH * 0.3, 0, 0)
				* CFrame.Angles(0, (math.random() - 0.5) * j, (math.random() - 0.5) * j))
			shake = math.max(shake, 0.12 * x)
			orbit(dt)
			if x >= 1 then break end
		end
		-- burst: the colour changes, a spin, a flash of the mutation colour
		pcall(Mutations.apply, animal, data.mutation)
		ctx.flashScreen(mutColour)
		ctx.puff(centre(), mutColour, 70, math.max(0.9, animalH * 0.12), SPARKLE)
		ctx.puff(centre(), Color3.new(1, 1, 1), 30, math.max(0.7, animalH * 0.1), SPARKLE)
		shake = math.max(shake, 1)
		Sfx.play("rare")
		sizeLabel(mutDef.name:upper() .. "!", mutColour, true)
		hl.FillColor = mutColour
		local s0 = os.clock()
		while true do
			local dt = RunService.RenderStepped:Wait()
			local x = math.min(1, (os.clock() - s0) / 0.6)
			hl.FillTransparency = 0.15 + 0.85 * x
			put(animal)
			animal:PivotTo(animal:GetPivot() * CFrame.Angles(0, math.pi * 2 * (1 - (1 - x) ^ 3), 0))
			orbit(dt)
			if x >= 1 then break end
		end
		hl:Destroy()
		put(animal)
	end
	if animal then
		local ok, r = pcall(Rig.build, animal)
		if ok and r then idleRig, idleCF, idle0 = r, animal:GetPivot(), os.clock() + 0.6 end
	end
	local tierDef = Cfg.TIERS[data.tier] or Cfg.TIERS[1]
	ctx.flashScreen(mutDef and mutColour or SIZE_COLOUR[final] or Color3.new(1, 1, 1))
	if mutDef then ctx.puff(ground + Vector3.new(0, animalH * 0.5, 0), mutColour, 60, math.max(0.8, animalH * 0.1), SPARKLE) end
	ctx.puff(ground + Vector3.new(0, animalH * 0.5, 0), tierDef.color or GOLD, 30, math.max(0.6, animalH * 0.08), SPARKLE)
	ctx.puff(ground + Vector3.new(0, animalH * 0.5, 0), SIZE_COLOUR[final] or GOLD, 24, math.max(0.6, animalH * 0.08), SPARKLE)
	TweenService:Create(cc, TweenInfo.new(0.4), { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	shake = math.max(shake, (SHAKE[final] or 0) + 0.2)
	Sfx.play((final >= 5 or mutDef) and "rare" or "success")
	hold(1.1)

	L.gui.Enabled = false
	ctx.showChance(tonumber(data.chance) or 2)
	hold(S.CHANCE_WAIT)

	TweenService:Create(g.boxPop, TweenInfo.new(0.2), { Scale = 0 }):Play()
	L.gui.Enabled = false
	local nameColour = ctx.mutationColour(data.mutation, tierDef.color)
	ctx.showResult(data, nameColour, orbit)
	ctx.hideChance()
	remote:FireServer("shown")
	ctx.fade(true)
	local s0 = os.clock()
	while os.clock() - s0 < T.SHOW_TIME + 3 do
		orbit(RunService.RenderStepped:Wait())
		if ctx.isDone() and os.clock() - s0 >= T.FADE_TIME then break end
	end
end

local function cleanup(junk)
	plr:SetAttribute("TimeStop", nil)
	plr:SetAttribute("ShotTarget", nil)
	plr:SetAttribute("ShotScene", nil)
	for _, key in ipairs({ "gui", "luckGui", "cc", "bullet", "animal", "finalSil", "mutFx" }) do
		local o = junk[key]
		if typeof(o) == "Instance" then pcall(o.Destroy, o) end
		junk[key] = nil
	end
	for _, m in ipairs(junk.sil or {}) do pcall(m.Destroy, m) end
	junk.sil = nil
	for _, f in ipairs(junk.frozen or {}) do pcall(function() f[1]:AdjustSpeed(f[2]) end) end
	junk.frozen = nil
	if junk.gun then pcall(function() junk.gun:SetAttribute("Tossing", nil) end) end
	junk.gun = nil
	if junk.ctx and junk.ctx.pose then pcall(junk.ctx.pose, 1) end
	junk.ctx = nil
end

local function play(data, ctx)
	local junk = {}
	local ok, err = pcall(run, data, ctx, junk)
	cleanup(junk)
	pcall(ctx.hideChance)
	if not ok then error(err, 0) end
	ctx.finish(junk.fov0 or 70)
end

return { play = play }
