local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local plr = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")
local exitRemote = remotes:WaitForChild("PullBarExit")
local shotRemote = remotes:WaitForChild("TargetShot")
local U = require(RS:WaitForChild("UpgradeConfig"))
local fmtShort = require(RS:WaitForChild("GameConfig")).fmtShort or tostring

local FISH_ICON = "💪" -- training gives strength: same flexed arm as the strength counter
local STRENGTH_PIC = require(RS:WaitForChild("GameConfig")).STRENGTH_ICON or ""

-- the strength icon: the uploaded picture when GameConfig.STRENGTH_ICON is set, otherwise the emoji
local function strengthIcon()
	if STRENGTH_PIC ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = STRENGTH_PIC
		img.ScaleType = Enum.ScaleType.Fit
		return img
	end
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Text = FISH_ICON
	icon.TextScaled = true
	icon.Font = Enum.Font.SourceSans -- this font draws the emoji in colour (yellow), like the HUD
	icon.TextColor3 = Color3.new(1, 1, 1)
	return icon
end
local okFx, Fx = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("FishFx")) end)
local FONT = Enum.Font.FredokaOne

local LIE = math.rad(82)
local BAR_BEHIND = 1.4
local ENTRY_BELOW, ENTRY_ABOVE = 1.0, 5

local rng = Random.new()

local function millsFolder()
	local map = workspace:FindFirstChild("GameWorld")
	return map and map:FindFirstChild("Treadmills")
end

local function millOf(who)
	local mills = millsFolder()
	for _, m in ipairs(mills and mills:GetChildren() or {}) do
		if m:GetAttribute("OwnerUserId") == who.UserId then return m end
	end
end

local function ownerOf(mill)
	local id = mill:GetAttribute("OwnerUserId")
	return id and Players:GetPlayerByUserId(id) or nil
end

local predicted = false
local function active(who)
	return who:GetAttribute("OnTreadmill") == true or (who == plr and predicted)
end

local function short(n)
	local ok, s = pcall(fmtShort, n)
	return ok and s or tostring(n)
end

local dummies = {}

local restOf = setmetatable({}, { __mode = "k" })

local function dummyOf(mill)
	local d = dummies[mill]
	if d and d.model.Parent then return d end
	local model = mill:FindFirstChild("TargetDummy")
	local body = model and model:FindFirstChild("Body")
	local hinge = body and body.PrimaryPart
	if not hinge then return nil end
	local rest = restOf[model] or hinge.CFrame
	restOf[model] = rest
	d = {
		mill = mill, model = model, body = body, rest = rest,
		angle = LIE, vel = 0, yaw = 0, yawVel = 0, lift = 0, liftVel = 0, up = false,
		rings = {},
	}
	for _, p in ipairs(body:GetChildren()) do
		if p:IsA("BasePart") and (p.Name:match("^Ring") or p.Name == "Bullseye") then
			d.rings[p] = p.Color
		end
	end
	dummies[mill] = d
	if model:GetAttribute("Pond") then
		-- a fishing pond: nothing tips over, the fish swims around and jumps when you cast
		d.pond = true
		local fish = body:FindFirstChild("PondFish")
		local bull = body:FindFirstChild("Bullseye")
		d.fish = fish
		d.centre = bull and bull.Position or rest.Position
		d.swimR = fish and ((fish:GetPivot().Position - d.centre) * Vector3.new(1, 0, 1)).Magnitude or 2
		d.swimY = fish and fish:GetPivot().Position.Y or d.centre.Y
		d.swimA = math.random() * math.pi * 2
		d.jumpT = -10
		return d
	end
	body:PivotTo(d.rest * CFrame.Angles(LIE, 0, 0))
	return d
end

local function setUp(d, up)
	if d.up == up then return end
	d.up = up
	if up then
		d.vel = -14
		d.liftVel = 9
	else
		d.vel = 2
	end
end

local JUMP = 0.75
local function stepPond(d, dt)
	local fish = d.fish
	if not (fish and fish.Parent) then return end
	local now = os.clock()
	local e = now - d.jumpT
	if e < JUMP and d.jumpFrom and d.jumpTo then
		-- leap out of the water in an arc toward where the bobber landed, spinning a little
		local k = e / JUMP
		local p = d.jumpFrom:Lerp(d.jumpTo, k) + Vector3.new(0, 4.2 * 4 * k * (1 - k), 0)
		local dir = (d.jumpTo - d.jumpFrom) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 0.1 then dir = Vector3.xAxis end
		local pitch = math.rad(55) * (1 - 2 * k)
		fish:PivotTo(CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, pitch) * CFrame.Angles(math.sin(k * math.pi * 2) * 0.6, 0, 0))
		if k > 0.92 and not d.landed then
			d.landed = true
			if okFx then pcall(Fx.splash, d.jumpTo, 0.6) pcall(Fx.ring, d.jumpTo, 3) end
		end
		return
	end
	if d.jumpTo and e >= JUMP then
		-- keep swimming from where it fell back in
		local off = (d.jumpTo - d.centre) * Vector3.new(1, 0, 1)
		d.swimA = math.atan2(off.Z, off.X)
		d.jumpTo = nil
	end
	d.swimA += dt * 1.1
	local r = d.swimR
	local p = d.centre + Vector3.new(math.cos(d.swimA) * r, 0, math.sin(d.swimA) * r)
	p = Vector3.new(p.X, d.swimY + math.sin(now * 3) * 0.08, p.Z)
	local tangent = Vector3.new(-math.sin(d.swimA), 0, math.cos(d.swimA))
	fish:PivotTo(CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.sin(now * 9) * 0.12, 0, 0))
end

local function stepDummy(d, dt)
	if d.pond then return stepPond(d, dt) end
	local target = d.up and 0 or LIE
	local k, c = 150, 9
	if not d.up then k, c = 70, 10 end
	d.vel += (-(d.angle - target) * k - d.vel * c) * dt
	d.angle += d.vel * dt
	if not d.up and d.angle > LIE then
		d.angle = LIE
		d.vel = -d.vel * 0.3
	end
	d.yawVel += (-d.yaw * 120 - d.yawVel * 7) * dt
	d.yaw += d.yawVel * dt
	d.liftVel -= 60 * dt
	d.lift += d.liftVel * dt
	if d.lift < 0 then
		d.lift = 0
		d.liftVel = math.abs(d.liftVel) > 3 and -d.liftVel * 0.35 or 0
	end
	d.body:PivotTo(d.rest * CFrame.new(0, d.lift, 0) * CFrame.Angles(d.angle, d.yaw, 0))
end

local function flashRings(d)
	for p in pairs(d.rings) do p.Color = Color3.new(1, 1, 1) end
	task.delay(0.07, function()
		for p, col in pairs(d.rings) do
			if p.Parent then p.Color = col end
		end
	end)
end

local infos = {}
local function infoFor(mill)
	local d = dummyOf(mill)
	local plat = d and d.model:FindFirstChild("Platform", true)
	local point = plat and plat:FindFirstChild("InfoPoint")
	if not point then return nil end
	local g = infos[mill]
	if g and g.Parent then return g end
	g = Instance.new("BillboardGui")
	g.Name = "ShotInfo"
	g.Adornee = point
	g.Size = UDim2.fromScale(7, 1.6)
	g.LightInfluence = 0
	g.MaxDistance = 140
	g.Parent = point
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = g
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0.02, 0)
	list.Parent = row
	local function label(name, text, colour, order)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.AutomaticSize = Enum.AutomaticSize.X
		t.Size = UDim2.fromScale(0, 1)
		t.Font = FONT
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = colour
		t.LayoutOrder = order
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Parent = t
		t.Parent = row
		return t
	end
	label("Amount", "+1", Color3.fromRGB(255, 92, 70), 1)
	local icon = strengthIcon()
	icon.Name = "Icon"
	icon.Size = UDim2.fromScale(0.95, 0.95)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.LayoutOrder = 2
	icon.Parent = row
	label("Per", "/ cast", Color3.new(1, 1, 1), 3)
	infos[mill] = g
	return g
end

local function refreshInfo(mill)
	local g = infoFor(mill)
	if not g then return end
	local level = math.max(1, math.floor(tonumber(mill:GetAttribute("MillLevel")) or 1))
	local ok, award = pcall(U.award, level)
	local owner = ownerOf(mill)
	local mult = owner and (tonumber(owner:GetAttribute("TrainMult")) or tonumber(owner:GetAttribute("TrailTrain")) or 1) or 1
	g.Enabled = owner ~= nil
	g.Row.Amount.Text = "+" .. short(math.max(1, math.floor((ok and award or 1) * mult)))
end

local GUN_ROT = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)

local function gunPart(model, name, size, cf, colour, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = model
	return p
end

local Rods = require(RS:WaitForChild("RodConfig"))
local rodModels = RS:WaitForChild("RodModels")

local function buildEquipped(ch, who, hand)
	local def = who and (Rods.byId(who:GetAttribute("Rod") or "") or Rods.byId(Rods.DEFAULT))
	local src = def and rodModels:FindFirstChild(def.model)
	if not (src and src:GetAttribute("Gun") and src:FindFirstChild("Handle")) then return nil end
	local m = src:Clone()
	m:ScaleTo(m:GetScale() * (src:GetAttribute("HoldScale") or 0.6))
	local h = m.Handle
	local grip = CFrame.fromMatrix(h.Position + h.CFrame.UpVector * 0.2, h.CFrame.RightVector, h.CFrame.UpVector)
	local rel = grip:Inverse() * m:GetPivot()
	local att = hand:FindFirstChild("RightGripAttachment")
	local gripPos = att and att.WorldPosition or (hand.CFrame * CFrame.new(0, -0.6, 0)).Position
	m:PivotTo(CFrame.fromMatrix(gripPos, -hand.CFrame.UpVector, hand.CFrame.LookVector) * rel)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = hand
			w.Part1 = p
			w.Parent = p
		end
	end
	local tipPart = m:FindFirstChild("Tip")
	local tip
	if tipPart then
		tip = Instance.new("Attachment")
		tip.Name = "TipAtt"
		tip.Position = Vector3.new(0, tipPart.Size.Y / 2, 0)
		tip.Parent = tipPart
	end
	m.Name = "TrainingPistol"
	m.Parent = ch
	return m, tip
end

local function buildGun(ch, who)
	local hand = ch:FindFirstChild("RightHand")
	if not hand then return nil end
	local held, heldTip = buildEquipped(ch, who, hand)
	if held then return held, heldTip end
	local model = Instance.new("Model")
	model.Name = "TrainingPistol"
	local base = hand.CFrame * CFrame.new(0, -0.3, 0) * GUN_ROT
	local blue = Color3.fromRGB(36, 92, 235)
	local light = Color3.fromRGB(96, 156, 255)
	local navy = Color3.fromRGB(26, 36, 110)
	local orange = Color3.fromRGB(255, 120, 24)
	local handle = gunPart(model, "Handle", Vector3.new(0.3, 0.9, 0.46), base * CFrame.new(0, -0.05, 0.08) * CFrame.Angles(math.rad(-14), 0, 0), navy)
	gunPart(model, "Body", Vector3.new(0.36, 0.48, 1.55), base * CFrame.new(0, 0.44, -0.42), blue)
	gunPart(model, "Slide", Vector3.new(0.28, 0.12, 1.35), base * CFrame.new(0, 0.74, -0.42), light)
	gunPart(model, "Sight", Vector3.new(0.1, 0.12, 0.12), base * CFrame.new(0, 0.84, -1.0), navy)
	gunPart(model, "Guard", Vector3.new(0.1, 0.08, 0.5), base * CFrame.new(0, -0.02, -0.4), navy)
	gunPart(model, "Trigger", Vector3.new(0.08, 0.24, 0.08), base * CFrame.new(0, 0.09, -0.33), orange)
	local muzzle = gunPart(model, "Muzzle", Vector3.new(0.34, 0.44, 0.44), base * CFrame.new(0, 0.44, -1.34) * CFrame.Angles(0, math.rad(90), 0), orange, Enum.PartType.Cylinder)
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.WorldPosition = (base * CFrame.new(0, 0.44, -1.6)).Position
	tip.Parent = muzzle
	for _, p in ipairs(model:GetChildren()) do
		if p ~= handle then
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = hand
	w.Part1 = handle
	w.Parent = handle
	model.PrimaryPart = handle
	model.Parent = ch
	return model, tip
end

local shooters = {}

local function motorsOf(ch)
	local map = {}
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			map[d.Part1.Name] = map[d.Part1.Name] or d
		elseif d:IsA("AnimationConstraint") and d.Attachment1 and d.Attachment1.Parent then
			map[d.Attachment1.Parent.Name] = map[d.Attachment1.Parent.Name] or d
		end
	end
	return map
end

local function jointPos(j)
	if j:IsA("Motor6D") then return j.Part0 and (j.Part0.CFrame * j.C0).Position end
	return j.Attachment0 and j.Attachment0.WorldPosition
end

-- Training = fishing at your own pond, on a loop that does not depend on how often points come in:
-- pull the rod back over the shoulder, cast, the bobber flies out and lands, then reel with the left
-- hand while the line sits in the water; every point the server gives makes the rod tip tug.
local CYCLE = 2.6
local WIND_END, CAST_END, SETTLE_END = 0.5, 0.68, 1.05
local RELEASE = 0.6 -- the bobber leaves the tip
local FLIGHT = 0.4 -- seconds in the air
local REEL_IN = 0.35 -- last seconds of the loop: bobber comes back to the tip

local POSES = {
	-- rod up in front, pointing at the water; left hand on the reel
	hold = {
		UpperTorso = { -4, -6, 0 }, Head = { -8, 0, 0 },
		RightUpperArm = { 34, 0, 10 }, RightLowerArm = { 52, 0, 0 }, RightHand = { -4, 0, 0 },
		LeftUpperArm = { 46, -34, 0 }, LeftLowerArm = { 58, 0, 0 }, LeftHand = { -10, 0, 0 },
	},
	-- rod tip behind the head, body turned back a little
	wind = {
		UpperTorso = { 6, -24, 0 }, Head = { -2, 10, 0 },
		RightUpperArm = { 152, 0, 4 }, RightLowerArm = { 24, 0, 0 }, RightHand = { 12, 0, 0 },
		LeftUpperArm = { 58, -18, 0 }, LeftLowerArm = { 44, 0, 0 }, LeftHand = { -6, 0, 0 },
	},
	-- follow-through: arm out long, body leaning into the cast
	cast = {
		UpperTorso = { -10, 14, 0 }, Head = { -10, -4, 0 },
		RightUpperArm = { 64, 0, 8 }, RightLowerArm = { 10, 0, 0 }, RightHand = { -12, 0, 0 },
		LeftUpperArm = { 26, -8, 0 }, LeftLowerArm = { 46, 0, 0 }, LeftHand = { -8, 0, 0 },
	},
}

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function rot(pitch, yaw, roll)
	return CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0))
end

-- t = seconds into the loop, ay = yaw toward the pond, tug = 0..1 recent point, now = clock
local function trainPose(t, ay, tug, now)
	local from, to, k
	if t < WIND_END then
		from, to, k = POSES.hold, POSES.wind, smooth(t / WIND_END)
	elseif t < CAST_END then
		local e = (t - WIND_END) / (CAST_END - WIND_END)
		from, to, k = POSES.wind, POSES.cast, 1 - (1 - e) * (1 - e) -- fast out of the wind-up
	elseif t < SETTLE_END then
		from, to, k = POSES.cast, POSES.hold, smooth((t - CAST_END) / (SETTLE_END - CAST_END))
	else
		from, to, k = POSES.hold, POSES.hold, 0
	end
	-- reeling: left hand turns the crank, only while the line is in the water
	local reel = (t > SETTLE_END and t < CYCLE - 0.15) and 1 or 0
	local spin = now * 9
	local out = {}
	for name, a in pairs(from) do
		local b = to[name]
		local p = a[1] + (b[1] - a[1]) * k
		local y = a[2] + (b[2] - a[2]) * k
		local r = a[3] + (b[3] - a[3]) * k
		if name == "RightUpperArm" then
			y += ay * 0.6
		elseif name == "Head" then
			y += ay * 0.4
		elseif name == "UpperTorso" then
			y += ay * 0.2
		elseif name == "RightHand" then
			p += -16 * tug + 1.5 * math.sin(now * 3)
		elseif name == "RightLowerArm" then
			p += -6 * tug
		elseif name == "LeftUpperArm" then
			p += reel * 6 * math.sin(spin)
		elseif name == "LeftLowerArm" then
			p += reel * 12 * math.cos(spin)
		end
		out[name] = rot(p, y, r)
	end
	return out
end

-- bobber + fishing line (local effect, one per player that is training)
local function makeBobber(tip)
	local m = Instance.new("Model")
	m.Name = "TrainBobber"
	local function ball(name, size, colour, off)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(size, size, size)
		p.Color = colour
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p:SetAttribute("Off", off)
		p.Parent = m
		return p
	end
	local top = ball("Top", 0.46, Color3.fromRGB(235, 45, 45), Vector3.new(0, 0.07, 0))
	ball("Bottom", 0.44, Color3.fromRGB(245, 245, 245), Vector3.new(0, -0.07, 0))
	m.PrimaryPart = top
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0.2, 0)
	att.Parent = top
	local line
	if tip then
		line = Instance.new("Beam")
		line.Attachment0 = tip
		line.Attachment1 = att
		line.Width0, line.Width1 = 0.05, 0.05
		line.FaceCamera = true
		line.Segments = 1
		line.Color = ColorSequence.new(Color3.fromRGB(250, 250, 250))
		line.Transparency = NumberSequence.new(0.1)
		line.LightInfluence = 0
		line.Enabled = false
		line.Parent = top
	end
	m.Parent = workspace
	return { model = m, parts = m:GetChildren(), line = line, shown = false }
end

local function placeBobber(b, pos, show)
	if show ~= b.shown then
		b.shown = show
		for _, p in ipairs(b.parts) do p.Transparency = show and 0 or 1 end
		if b.line then b.line.Enabled = show end
	end
	if show then
		for _, p in ipairs(b.parts) do p.CFrame = CFrame.new(pos + p:GetAttribute("Off")) end
	end
end

local function pondSpot(d)
	if d.pond then
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.6, 2.2)
		return d.centre + Vector3.new(math.cos(a) * r, 0.05, math.sin(a) * r)
	end
	local bull = d.body:FindFirstChild("Bullseye")
	return bull and bull.Position or d.rest.Position + Vector3.new(0, 5, 0)
end

local function startShooter(who)
	local s = shooters[who]
	local ch = who.Character
	if not ch then return end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	if s and s.ch == ch then
		s.leaving = false
		return
	end
	if s and s.gun then s.gun:Destroy() end
	if s and s.bob then s.bob.model:Destroy() end
	local gun, tip = buildGun(ch, who)
	shooters[who] = {
		ch = ch, motors = motorsOf(ch), weight = 0, recoil = 0, gun = gun, tip = tip, leaving = false,
		t0 = os.clock(), lastT = 0, bob = makeBobber(tip),
	}
end

local function stopShooter(who)
	local s = shooters[who]
	if s then s.leaving = true end
end

local function dropShooter(who, s)
	if s.gun then s.gun:Destroy() end
	if s.bob then s.bob.model:Destroy() end
	shooters[who] = nil
end

local function tipPos(s)
	if s.tip and s.tip.Parent then return s.tip.WorldPosition end
	local root = s.ch:FindFirstChild("HumanoidRootPart")
	return root and root.Position + Vector3.new(0, 2, 0) or Vector3.zero
end

local function stepBobber(who, s, t)
	local mill = millOf(who)
	local d = mill and dummyOf(mill)
	if not d then placeBobber(s.bob, Vector3.zero, false) return end
	-- the bobber leaves the tip at RELEASE
	if s.lastT < RELEASE and t >= RELEASE then
		s.target = pondSpot(d)
		s.landed = false
	end
	if t < s.lastT then s.target = nil end -- new loop: line is back in
	s.lastT = t
	if not s.target or t < RELEASE then
		placeBobber(s.bob, Vector3.zero, false)
		return
	end
	local tip = tipPos(s)
	local e = t - RELEASE
	local pos
	if e < FLIGHT then
		local k = e / FLIGHT
		pos = tip:Lerp(s.target, k) + Vector3.new(0, 3 * 4 * k * (1 - k), 0)
	elseif t > CYCLE - REEL_IN then
		local k = smooth((t - (CYCLE - REEL_IN)) / REEL_IN)
		pos = s.target:Lerp(tip, k) + Vector3.new(0, 1.2 * math.sin(k * math.pi), 0)
	else
		if not s.landed then
			s.landed = true
			if okFx then pcall(Fx.splash, s.target, 0.5) pcall(Fx.ring, s.target, 2.5) end
			if d.pond and d.fish and d.fish.Parent and os.clock() - d.jumpT > JUMP then
				d.jumpFrom = d.fish:GetPivot().Position
				d.jumpTo = s.target
				d.jumpT = os.clock()
				d.landed = false
			end
		end
		-- floats and dips a little when a point comes in
		pos = s.target + Vector3.new(0, 0.06 * math.sin(os.clock() * 4) - 0.25 * s.recoil, 0)
	end
	s.bobPos = pos
	placeBobber(s.bob, pos, true)
end

RunService.PreSimulation:Connect(function(dt)
	for who, s in pairs(shooters) do
		if not s.ch.Parent then
			dropShooter(who, s)
			continue
		end
		s.weight = math.clamp(s.weight + (s.leaving and -dt / 0.18 or dt / 0.15), 0, 1)
		s.recoil = math.max(0, s.recoil - dt * 5)
		if s.leaving and s.weight <= 0 then
			dropShooter(who, s)
			continue
		end
		local w = s.weight * s.weight * (3 - 2 * s.weight)
		local ra = s.motors.RightUpperArm
		if not (ra and ra.Parent) then s.motors = motorsOf(s.ch) end
		local ay = 6
		do
			local root = s.ch:FindFirstChild("HumanoidRootPart")
			local sh = s.motors.RightUpperArm
			local mill = millOf(who)
			local d = mill and dummyOf(mill)
			local bull = d and d.body:FindFirstChild("Bullseye")
			local from = sh and jointPos(sh)
			if root and from and bull then
				local target = d.rest.Position + (bull.Position - d.body:GetPivot().Position)
				if d.up then target = bull.Position end
				local dir = root.CFrame:VectorToObjectSpace(target - from)
				ay = math.clamp(math.deg(math.atan2(-dir.X, -dir.Z)), -60, 60)
			end
			s.ay = s.ay and s.ay + (ay - s.ay) * math.min(1, dt * 8) or ay
		end
		local now = os.clock()
		local t = (now - s.t0) % CYCLE
		local tug = s.recoil * s.recoil
		for name, cf in pairs(trainPose(t, s.ay, tug, now)) do
			local m = s.motors[name]
			if m and m.Parent then m.Transform = m.Transform:Lerp(cf, w) end
		end
		if s.bob then
			if s.leaving then placeBobber(s.bob, Vector3.zero, false) else stepBobber(who, s, t) end
		end
	end
end)

local function fxPart(size, cf, colour, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Parent = workspace
	return p
end

local function fade(p, time, goal)
	goal = goal or {}
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, time + 0.05)
end

local function impact(at, towards)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.lookAt(at, at + towards)
	holder.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Front
	e.Rate = 0
	e.Speed = NumberRange.new(7, 14)
	e.SpreadAngle = Vector2.new(55, 55)
	e.Lifetime = NumberRange.new(0.35, 0.65)
	e.Acceleration = Vector3.new(0, -45, 0)
	e.Drag = 2
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-300, 300)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0.12) })
	e.Color = ColorSequence.new(Color3.fromRGB(242, 206, 90), Color3.fromRGB(214, 178, 120))
	e.Parent = holder
	e:Emit(12)
	local star = fxPart(Vector3.new(1.3, 1.3, 1.3), CFrame.new(at), Color3.new(1, 1, 1), Enum.PartType.Ball)
	fade(star, 0.09, { Size = Vector3.new(0.2, 0.2, 0.2) })
	Debris:AddItem(holder, 1)
end

local function popup(at, amount)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(at)
	holder.Parent = workspace
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(5, 1.7)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 120
	g.StudsOffsetWorldSpace = Vector3.new(0, 0.5, 0)
	g.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = g
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = g
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0.03, 0)
	list.Parent = row
	local icon = strengthIcon()
	icon.Size = UDim2.fromScale(1, 1)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.LayoutOrder = 1
	icon.Parent = row
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromScale(0, 1)
	t.Font = FONT
	t.TextScaled = true
	t.Text = "+" .. short(amount)
	t.TextColor3 = Color3.fromRGB(255, 92, 70)
	t.LayoutOrder = 2
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = t
	t.Parent = row
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(g, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(rng:NextNumber(-0.6, 0.6), 3, 0) }):Play()
	task.delay(0.4, function()
		local info = TweenInfo.new(0.35)
		TweenService:Create(t, info, { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		TweenService:Create(icon, info, icon:IsA("ImageLabel") and { ImageTransparency = 1 } or { TextTransparency = 1 }):Play()
	end)
	Debris:AddItem(holder, 0.9)
end

local shake = 0
RunService:BindToRenderStep("TargetRangeShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if shake <= 0 then return end
	local cam = workspace.CurrentCamera
	local a = shake * 0.012
	cam.CFrame = cam.CFrame * CFrame.Angles(rng:NextNumber(-a, a), rng:NextNumber(-a, a), 0)
	shake = math.max(0, shake - dt * 8)
end)

shotRemote.OnClientEvent:Connect(function(who, amount, mill)
	if typeof(who) ~= "Instance" or typeof(mill) ~= "Instance" then return end
	local d = dummyOf(mill)
	if not d then return end
	local s = shooters[who]
	if s then s.recoil = 1 end
	if d.pond then
		-- a point: the rod tugs, the bobber dips with a little ripple and the number pops out of it
		local at = s and s.bobPos or (d.centre + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)))
		if okFx then pcall(Fx.ring, at, 1.4) end
		popup(at + Vector3.new(0, 2.2, 0), amount)
		return
	end
	local bull = d.body:FindFirstChild("Bullseye")
	local hit = bull and bull.Position or d.rest.Position + Vector3.new(0, 5, 0)
	local faceTo = d.rest.LookVector
	hit += d.rest.RightVector * rng:NextNumber(-0.45, 0.45) + Vector3.yAxis * rng:NextNumber(-0.45, 0.45) + faceTo * 0.1
	impact(hit, faceTo)
	d.vel += 3.6
	d.yawVel += rng:NextNumber(-3.5, 3.5)
	flashRings(d)
	popup(hit + faceTo * 0.5, amount)
end)

local function refresh(who)
	if active(who) then startShooter(who) else stopShooter(who) end
	local mill = millOf(who)
	local d = mill and dummyOf(mill)
	if d then setUp(d, active(who)) end
end

local function bind(who)
	who:GetAttributeChangedSignal("OnTreadmill"):Connect(function() refresh(who) end)
	for _, key in ipairs({ "TrainMult", "TrailTrain" }) do
		who:GetAttributeChangedSignal(key):Connect(function()
			local mill = millOf(who)
			if mill then refreshInfo(mill) end
		end)
	end
	who.CharacterRemoving:Connect(function() stopShooter(who) end)
	who.CharacterAdded:Connect(function() task.delay(1, refresh, who) end)
	refresh(who)
end

for _, who in ipairs(Players:GetPlayers()) do bind(who) end
Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(stopShooter)

task.spawn(function()
	local mills = millsFolder() or workspace:WaitForChild("GameWorld"):WaitForChild("Treadmills")
	local function hook(mill)
		dummyOf(mill)
		refreshInfo(mill)
		mill:GetAttributeChangedSignal("OwnerUserId"):Connect(function() refreshInfo(mill) end)
		mill:GetAttributeChangedSignal("MillLevel"):Connect(function() refreshInfo(mill) end)
		mill.ChildAdded:Connect(function(c)
			if c.Name ~= "TargetDummy" then return end
			dummies[mill] = nil
			local d = dummyOf(mill)
			if not d then return end
			local owner = ownerOf(mill)
			setUp(d, owner ~= nil and active(owner))
			if workspace:GetServerTimeNow() - (tonumber(mill:GetAttribute("DummySwapAt")) or 0) < 2 then
				d.liftVel = 9
				local plat = c:FindFirstChild("Platform", true)
				if plat then
					local fx = fxPart(Vector3.new(1, 1, 1), CFrame.new(plat.Position + Vector3.new(0, 2, 0)), Color3.new(1, 1, 1), Enum.PartType.Ball)
					fx.Transparency = 0.3
					fade(fx, 0.35, { Size = Vector3.new(9, 9, 9) })
				end
			end
			refreshInfo(mill)
		end)
	end
	for _, m in ipairs(mills:GetChildren()) do hook(m) end
	mills.ChildAdded:Connect(hook)
	while true do
		task.wait(1)
		for _, m in ipairs(mills:GetChildren()) do
			local owner = ownerOf(m)
			local d = dummyOf(m)
			if d then setUp(d, owner ~= nil and active(owner)) end
			if owner and active(owner) and not shooters[owner] then startShooter(owner) end
			refreshInfo(m)
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 1 / 20)
	for mill, d in pairs(dummies) do
		if d.model.Parent then stepDummy(d, dt) else dummies[mill] = nil end
	end
end)

local armedLocal = true
local predictedAt = 0
local predictedCF

local function standCF(root, hum, pad, barPos, mill)
	local face = Vector3.new(0, 0, 1)
	local pens = workspace:FindFirstChild("GameWorld") and workspace.GameWorld:FindFirstChild("SpawnPens")
	for _, p in ipairs(pens and pens:GetChildren() or {}) do
		if p:GetAttribute("OwnerUserId") == plr.UserId then
			local d = (barPos - p:GetBoundingBox().Position) * Vector3.new(1, 0, 1)
			if d.Magnitude > 0.1 then
				face = math.abs(d.X) > math.abs(d.Z) and Vector3.new(math.sign(d.X), 0, 0) or Vector3.new(0, 0, math.sign(d.Z))
			end
		end
	end
	local dummy = mill and mill:FindFirstChild("TargetDummy")
	if dummy then
		local d = (dummy:GetPivot().Position - barPos) * Vector3.new(1, 0, 1)
		if d.Magnitude > 0.5 then face = d.Unit end
	end
	local y = pad.Position.Y + pad.Size.Y / 2 + hum.HipHeight + root.Size.Y / 2
	local spot = Vector3.new(barPos.X, y, barPos.Z) - face * BAR_BEHIND
	return CFrame.lookAt(spot, spot + face)
end

RunService.Heartbeat:Connect(function()
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local mill = millOf(plr)
	local pad = mill and mill:FindFirstChild("PullPad", true)
	local model = mill and mill:FindFirstChild("PullBar")
	local bar = model and model:FindFirstChild("Bar")
	if not (pad and bar) then return end
	local p = pad.CFrame:PointToObjectSpace(root.Position)
	local flat = Vector2.new(p.X, p.Z).Magnitude
	local inside = flat <= pad.Size.X / 2 and p.Y > -ENTRY_BELOW and p.Y <= ENTRY_ABOVE
	if plr:GetAttribute("OnTreadmill") == true then
		predicted = false
		return
	end
	if predicted then
		if os.clock() - predictedAt > 1.5 then
			predicted = false
			armedLocal = false
			refresh(plr)
			return
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = predictedCF
		return
	end
	if not armedLocal then
		if flat > pad.Size.X / 2 + 1 then armedLocal = true end
		return
	end
	if inside and hum:GetState() ~= Enum.HumanoidStateType.Dead then
		predicted = true
		predictedAt = os.clock()
		predictedCF = standCF(root, hum, pad, bar.Position, mill)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = predictedCF
		refresh(plr)
	end
end)

local hopUntil = 0
plr:GetAttributeChangedSignal("OnTreadmill"):Connect(function()
	if plr:GetAttribute("OnTreadmill") ~= true then
		armedLocal = false
		predicted = false
		if os.clock() < hopUntil then
			hopUntil = 0
			task.spawn(function()
				local ch = plr.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if not (root and hum) then return end
				local t0 = os.clock()
				while root.Anchored and os.clock() - t0 < 1 do task.wait() end
				if not root.Anchored and hum.Health > 0 then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end)
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	if plr:GetAttribute("OnTreadmill") == true then
		hopUntil = os.clock() + 1.5
		exitRemote:FireServer()
	end
end)
