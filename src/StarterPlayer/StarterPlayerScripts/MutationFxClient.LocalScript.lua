local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")


local TEX = {
	streak = "rbxassetid://122392777459130",
	nebula = "rbxassetid://99456736263449",
	star = "rbxassetid://118068127743005",
	shadow = { "rbxassetid://117804696452674", "rbxassetid://123408750877803", "rbxassetid://106238371672583" },
	pulse = "rbxassetid://86060015376460",
	ember = "rbxassetid://124039611207405",
	breath = "rbxassetid://79373465465760",
	frost = "rbxassetid://131046542654598",
	facet = "rbxassetid://137435601862906",
	flake = "rbxassetid://90347859451636",
	sheen = "rbxassetid://82107157239221",
	dust = "rbxassetid://136139165177039",
	wisp = "rbxassetid://103815797968948",
	glow = "rbxassetid://87825670788567",
}

local RANGE = 180
local rgb = Color3.fromRGB
local V3 = Vector3.new

local function seq(...)
	local pts = { ... }
	local out = {}
	for i = 1, #pts, 2 do out[#out + 1] = NumberSequenceKeypoint.new(pts[i], pts[i + 1]) end
	return NumberSequence.new(out)
end

local function cseq(...)
	local pts = { ... }
	local out = {}
	for i = 1, #pts, 2 do out[#out + 1] = ColorSequenceKeypoint.new(pts[i], pts[i + 1]) end
	return ColorSequence.new(out)
end


local function geometry(root)
	local group = root.Parent
	local minV, maxV = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	local eyeSum, eyes = Vector3.zero, 0
	for _, p in ipairs(group:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local c = root.CFrame:PointToObjectSpace(p.Position)
			local h = p.Size / 2
			minV = minV:Min(c - h)
			maxV = maxV:Max(c + h)
			local n = p.Name:lower()
			if n:find("eye") or n:find("pupil") then
				eyeSum += c
				eyes += 1
			end
		end
	end
	if minV.X == math.huge then minV, maxV = -root.Size / 2, root.Size / 2 end
	local s = root.Size
	return {
		min = minV, max = maxV,
		torso = s,
		eye = eyes > 0 and eyeSum / eyes or V3(0, maxV.Y * 0.8, minV.Z),
		k = math.clamp((maxV.Y - minV.Y) / 3, 0.25, 8),
	}
end

local function attach(root, name, pos, look)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = look and CFrame.lookAt(pos, pos + look) or CFrame.new(pos)
	a.Parent = root
	return a
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	e.Rate = 0
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end


local function billboard(adornee, root, image, w, h, colour, rotation)
	local g = Instance.new("BillboardGui")
	g.Adornee = adornee
	g.Size = UDim2.fromScale(w, h)
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.MaxDistance = RANGE
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.Image = image
	i.ImageColor3 = colour
	i.Rotation = rotation or 0
	i.Parent = g
	g.Parent = root
	return g, i
end

local function pulseAt(t, at, width)
	local d = (t - at) / width
	return math.exp(-d * d)
end


local FX = {}

local SKIN, CREATED = {}, {}

local function skinOf(root)
	local list = {}
	for _, p in ipairs(root.Parent:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and math.min(p.Size.X, p.Size.Y, p.Size.Z) > 0.08 then
			local s = p.Size
			table.insert(list, { part = p, area = s.X * s.Y + s.Y * s.Z + s.X * s.Z })
		end
	end
	table.sort(list, function(a, b) return a.area > b.area end)
	local out, total = {}, 0
	for i = 1, math.min(7, #list) do
		out[i] = list[i]
		total += list[i].area
	end
	for _, e in ipairs(out) do e.weight = e.area / math.max(total, 0.001) end
	return out
end

local function onBody(root, props)
	local skin = SKIN[root] or { { part = root, weight = 1 } }
	local rate = props.Rate or 0
	local made = {}
	for _, sk in ipairs(skin) do
		local copy = table.clone(props)
		copy.Shape = Enum.ParticleEmitterShape.Box
		copy.ShapeStyle = props.ShapeStyle or Enum.ParticleEmitterShapeStyle.Surface
		copy.ShapeInOut = props.ShapeInOut or Enum.ParticleEmitterShapeInOut.Outward
		copy.Rate = rate * sk.weight
		local e = emitter(sk.part, copy)
		table.insert(made, e)
		table.insert(CREATED[root], e)
	end
	return {
		Emit = function(_, n)
			for _ = 1, n do
				local r, acc = math.random(), 0
				for i, sk in ipairs(skin) do
					acc += sk.weight
					if r <= acc or i == #skin then made[i]:Emit(1) break end
				end
			end
		end,
	}
end

local highlights = 0

local RAINBOW_COLOURS = { rgb(255, 70, 80), rgb(255, 160, 40), rgb(255, 235, 60), rgb(70, 225, 100), rgb(60, 150, 255), rgb(185, 90, 255) }

FX.Rainbow = function(root, g)
	local k = g.k
	for _, c in ipairs(RAINBOW_COLOURS) do
		onBody(root, {
			Texture = TEX.star, Color = cseq(0, c, 1, c),
			Size = seq(0, 0.15 * k, 0.3, 0.7 * k, 1, 0), Transparency = seq(0, 0, 1, 0.2),
			Lifetime = NumberRange.new(0.6, 0.9), Rate = 7, Speed = NumberRange.new(0.2 * k, 0.6 * k),
			SpreadAngle = Vector2.new(60, 60), Rotation = NumberRange.new(0, 90), RotSpeed = NumberRange.new(-60, 60),
			LightEmission = 0.25,
		})
		onBody(root, {
			Texture = TEX.glow, Color = cseq(0, c, 1, c),
			Size = seq(0, 0.45 * k, 1, 0.15 * k), Transparency = seq(0, 0.15, 1, 1),
			Lifetime = NumberRange.new(0.9, 1.3), Rate = 4, Speed = NumberRange.new(0.6 * k, 1.2 * k),
			SpreadAngle = Vector2.new(70, 70), Drag = 1.5, LightEmission = 0.4,
		})
	end
	return function() end
end

FX.Galaxy = function(root, g)
	local k = g.k
	onBody(root, {
		Texture = TEX.nebula, Color = cseq(0, rgb(255, 255, 255), 1, rgb(255, 255, 255)),
		Size = seq(0, 1.2 * k, 1, 1.8 * k), Transparency = seq(0, 1, 0.3, 0.25, 0.7, 0.25, 1, 1),
		Lifetime = NumberRange.new(1.8, 2.4), Rate = 8, Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25), LockedToPart = true, LightEmission = 0.5,
		ZOffset = 0.2,
	})
	onBody(root, {
		Texture = TEX.star, Color = cseq(0, rgb(255, 255, 255), 1, rgb(215, 190, 255)),
		Size = seq(0, 0.1 * k, 0.4, 0.55 * k, 1, 0), Transparency = seq(0, 0, 1, 0.3),
		Lifetime = NumberRange.new(0.7, 1.2), Rate = 40, Speed = NumberRange.new(0, 0),
		LockedToPart = true, LightEmission = 1, ZOffset = 0.4,
	})
	local big = onBody(root, {
		Texture = TEX.star, Color = cseq(0, rgb(255, 250, 255), 1, rgb(200, 170, 255)),
		Size = seq(0, 0, 0.3, 1.1 * k, 1, 0), Transparency = seq(0, 0, 1, 0.2),
		Lifetime = NumberRange.new(0.45, 0.45), Speed = NumberRange.new(0, 0),
		RotSpeed = NumberRange.new(40, 40), LockedToPart = true, LightEmission = 1, ZOffset = 0.6,
	})
	local nextAt = 0
	return function(t)
		if t >= nextAt then
			big:Emit(1)
			nextAt = t + math.random(10, 18) / 10
		end
	end
end

FX.Shadow = function(root, g)
	local k = g.k
	for _, tex in ipairs(TEX.shadow) do
		onBody(root, {
			Texture = tex, Color = cseq(0, rgb(255, 255, 255), 1, rgb(255, 255, 255)),
			Size = seq(0, 0.35 * k, 0.4, 0.7 * k, 1, 0.5 * k), Transparency = seq(0, 0.1, 0.6, 0.35, 1, 1),
			Lifetime = NumberRange.new(0.8, 1.2), Rate = 8, Speed = NumberRange.new(0.5 * k, 0.9 * k),
			SpreadAngle = Vector2.new(60, 60), Acceleration = V3(0, 0.9 * k, 0), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
			Rotation = NumberRange.new(-100, -80), RotSpeed = NumberRange.new(-10, 10), ZOffset = 0.3,
		})
	end
	onBody(root, {
		Texture = TEX.glow, Color = cseq(0, rgb(190, 120, 255), 1, rgb(120, 60, 200)),
		Size = seq(0, 0.12 * k, 1, 0), Transparency = seq(0, 0, 1, 0.5),
		Lifetime = NumberRange.new(0.8, 1.2), Rate = 6, Speed = NumberRange.new(0.4 * k, 0.8 * k),
		Acceleration = V3(0, 1.2 * k, 0), LightEmission = 1,
	})
	return function() end
end

FX.Neon = function(root, g)
	local k = g.k
	local group = root.Parent
	local h
	if highlights < 24 then
		h = Instance.new("Highlight")
		h.Adornee = group
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.OutlineColor = rgb(60, 255, 240)
		h.FillColor = rgb(255, 70, 200)
		h.FillTransparency = 0.8
		h.OutlineTransparency = 0
		h.Parent = root
		highlights += 1
		h.Destroying:Connect(function() highlights -= 1 end)
	end
	onBody(root, {
		Texture = TEX.pulse, Color = cseq(0, rgb(255, 255, 255), 0.5, rgb(60, 255, 240), 1, rgb(255, 80, 210)),
		Size = seq(0, 0.5 * k, 1, 0.1 * k), Transparency = seq(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.25, 0.4), Rate = 26, Speed = NumberRange.new(2.5 * k, 3.5 * k),
		SpreadAngle = Vector2.new(75, 75), Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 1,
	})
	onBody(root, {
		Texture = TEX.glow, Color = cseq(0, rgb(60, 255, 240), 0.5, rgb(140, 200, 255), 1, rgb(255, 80, 210)),
		Size = seq(0, 0.85 * k, 1, 0.5 * k), Transparency = seq(0, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.6), Rate = 26, Speed = NumberRange.new(0, 0),
		LockedToPart = true, LightEmission = 1,
	})
	return function(t)
		if not h then return end
		local p = (math.sin(t * 4) + 1) / 2
		h.OutlineColor = rgb(60, 255, 240):Lerp(rgb(255, 80, 210), p)
		h.FillTransparency = 0.88 - 0.12 * p
	end
end

FX.Lava = function(root, g)
	local k = g.k
	onBody(root, {
		Texture = TEX.glow, Color = cseq(0, rgb(255, 150, 40), 1, rgb(230, 50, 20)),
		Size = seq(0, 0.75 * k, 1, 0.45 * k), Transparency = seq(0, 0.15, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.8), Rate = 20, Speed = NumberRange.new(0, 0),
		LockedToPart = true, LightEmission = 1,
	})
	onBody(root, {
		Texture = TEX.ember, Color = cseq(0, rgb(255, 230, 120), 0.4, rgb(255, 130, 30), 1, rgb(120, 25, 10)),
		Size = seq(0, 0.3 * k, 1, 0.12 * k), Transparency = seq(0, 0, 0.8, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.8, 1.3), Rate = 22, Speed = NumberRange.new(1.2 * k, 2.2 * k),
		SpreadAngle = Vector2.new(60, 60), Drag = 1, Acceleration = V3(0, 0.3 * k, 0), RotSpeed = NumberRange.new(-200, 200), Rotation = NumberRange.new(0, 360),
		LightEmission = 1,
	})
	local burst = onBody(root, {
		Texture = TEX.ember, Color = cseq(0, rgb(255, 240, 150), 0.5, rgb(255, 120, 20), 1, rgb(90, 20, 10)),
		Size = seq(0, 0.35 * k, 1, 0.15 * k), Transparency = seq(0, 0, 0.8, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(3 * k, 4.5 * k),
		SpreadAngle = Vector2.new(70, 70), Acceleration = V3(0, -6 * k, 0), RotSpeed = NumberRange.new(-300, 300), Rotation = NumberRange.new(0, 360),
		LightEmission = 1,
	})
	onBody(root, {
		Texture = TEX.wisp, Color = cseq(0, rgb(80, 60, 60), 1, rgb(50, 40, 40)),
		Size = seq(0, 0.35 * k, 1, 0.8 * k), Transparency = seq(0, 0.6, 1, 1),
		Lifetime = NumberRange.new(1.4, 1.8), Rate = 2, Speed = NumberRange.new(0.5 * k, 0.8 * k),
		Acceleration = V3(0, 0.6 * k, 0), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
	})
	local nextAt = 0.5
	return function(t)
		if t >= nextAt then
			burst:Emit(math.random(5, 8))
			nextAt = t + math.random(20, 32) / 10
		end
	end
end

FX.Frozen = function(root, g)
	local k = g.k
	onBody(root, {
		Texture = TEX.frost, Color = cseq(0, rgb(150, 215, 255), 1, rgb(110, 190, 255)),
		Size = seq(0, 0.42 * k, 1, 0.3 * k), Transparency = seq(0, 0, 0.8, 0.15, 1, 1),
		Lifetime = NumberRange.new(1.4, 2), Rate = 30, Speed = NumberRange.new(0.5 * k, 1 * k),
		SpreadAngle = Vector2.new(70, 70), Drag = 1.2, Acceleration = V3(0, -0.7 * k, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-70, 70), LightEmission = 0.3,
	})
	local mouth = attach(root, "FrostBreath", V3(0, g.eye.Y - 0.18 * k, g.min.Z - 0.05 * k), V3(0, -0.15, -1))
	local narrow = emitter(mouth, {
		Texture = TEX.breath, Color = cseq(0, rgb(215, 240, 255), 1, rgb(190, 225, 255)),
		Size = seq(0, 0.4 * k, 1, 0.8 * k), Transparency = seq(0, 0.15, 1, 1),
		Lifetime = NumberRange.new(0.45, 0.6), Speed = NumberRange.new(2.4 * k, 2.8 * k),
		EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(4, 4), Drag = 2,
		Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 0.3,
	})
	local puff = emitter(mouth, {
		Texture = TEX.breath, Color = cseq(0, rgb(225, 245, 255), 1, rgb(200, 230, 255)),
		Size = seq(0, 0.7 * k, 1, 1.8 * k), Transparency = seq(0, 0.3, 1, 1),
		Lifetime = NumberRange.new(1, 1.3), Speed = NumberRange.new(1 * k, 1.4 * k),
		EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(25, 18), Drag = 2.5,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), LightEmission = 0.2,
	})
	local feet = attach(root, "FrostFeet", V3(0, g.min.Y + 0.05, (g.min.Z + g.max.Z) / 2))
	emitter(feet, {
		Texture = TEX.dust, Color = cseq(0, rgb(205, 235, 255), 1, rgb(205, 235, 255)),
		Size = seq(0, 0.7 * k, 1, 1.1 * k), Transparency = seq(0, 0.6, 1, 1),
		Lifetime = NumberRange.new(1.2, 1.6), Rate = 3, Speed = NumberRange.new(0.15 * k, 0.3 * k),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(90, 90),
	})
	local nextBreath, puffAt = math.random() * 2, nil
	return function(t)
		if t >= nextBreath then
			narrow:Emit(4)
			puffAt = t + 0.16
			nextBreath = t + math.random(20, 30) / 10
		end
		if puffAt and t >= puffAt then
			puff:Emit(5)
			puffAt = nil
		end
	end
end

FX.Diamond = function(root, g)
	local k = g.k
	local COLOURS = { rgb(150, 245, 255), rgb(255, 255, 255), rgb(215, 195, 255) }
	for _, c in ipairs(COLOURS) do
		onBody(root, {
			Texture = TEX.star, Color = cseq(0, rgb(255, 255, 255), 1, c),
			Size = seq(0, 0.15 * k, 0.25, 0.85 * k, 1, 0), Transparency = seq(0, 0, 1, 0),
			Lifetime = NumberRange.new(0.3, 0.45), Rate = 28, Speed = NumberRange.new(0, 0),
			Rotation = NumberRange.new(0, 45), LockedToPart = true, LightEmission = 1, ZOffset = 0.3,
		})
	end
	local flash = onBody(root, {
		Texture = TEX.star, Color = cseq(0, rgb(255, 255, 255), 1, rgb(170, 245, 255)),
		Size = seq(0, 0, 0.2, 2.2 * k, 1, 0), Transparency = seq(0, 0, 1, 0),
		Lifetime = NumberRange.new(0.35, 0.35), Speed = NumberRange.new(0, 0),
		RotSpeed = NumberRange.new(90, 90), LockedToPart = true, LightEmission = 1, ZOffset = 0.6,
	})
	local nextAt = 0
	return function(t)
		if t >= nextAt then
			flash:Emit(1)
			nextAt = t + math.random(8, 14) / 10
		end
	end
end

FX.Golden = function(root, g)
	local k = g.k
	local s = g.torso
	onBody(root, {
		Texture = TEX.star, Color = cseq(0, rgb(255, 250, 220), 1, rgb(255, 200, 60)),
		Size = seq(0, 0, 0.35, 0.5 * k, 1, 0), Transparency = seq(0, 0, 1, 0.2),
		Lifetime = NumberRange.new(0.5, 0.8), Rate = 22, Speed = NumberRange.new(0, 0),
		LockedToPart = true, LightEmission = 1, ZOffset = 0.3,
	})
	onBody(root, {
		Texture = TEX.glow, Color = cseq(0, rgb(255, 215, 90), 1, rgb(255, 180, 40)),
		Size = seq(0, 0.8 * k, 1, 0.55 * k), Transparency = seq(0, 0.4, 1, 1),
		Lifetime = NumberRange.new(0.6, 0.9), Rate = 14, Speed = NumberRange.new(0, 0),
		LockedToPart = true, LightEmission = 0.8,
	})
	onBody(root, {
		Texture = TEX.flake, Color = cseq(0, rgb(255, 220, 100), 1, rgb(255, 190, 60)),
		Size = seq(0, 0.2 * k, 1, 0.15 * k), Transparency = seq(0, 0.05, 0.8, 0.3, 1, 1),
		Lifetime = NumberRange.new(1.4, 2), Rate = 9, Speed = NumberRange.new(0.5 * k, 0.9 * k), SpreadAngle = Vector2.new(70, 70),
		Drag = 1, Acceleration = V3(0, -0.8 * k, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(30, 90),
		LightEmission = 0.5,
	})
	local spots = {
		{ V3(s.X * 0.3, s.Y / 2 + 0.15 * k, -s.Z * 0.35), rgb(255, 185, 70) },
		{ V3(s.X * 0.3, s.Y / 2 + 0.15 * k, 0), rgb(255, 225, 110) },
		{ V3(s.X * 0.3, s.Y / 2 + 0.15 * k, s.Z * 0.35), rgb(255, 245, 215) },
	}
	local sheens = {}
	for i, f in ipairs(spots) do
		local a = attach(root, "Sheen" .. i, f[1])
		local _, img = billboard(a, root, TEX.sheen, 2.4 * k, 1.1 * k, f[2])
		img.ImageTransparency = 0.8
		sheens[i] = img
	end
	local CYCLE = 3.4
	return function(t)
		local c = t % CYCLE
		for i, img in ipairs(sheens) do
			local v = pulseAt(c, 0.5 + i * 0.32, 0.38)
			img.ImageTransparency = 0.8 - 0.75 * v
		end
	end
end

FX.Normal = function(root, g)
	local k = g.k
	local feet = attach(root, "DustFeet", V3(0, g.min.Y + 0.05, (g.min.Z + g.max.Z) / 2))
	local dust = emitter(feet, {
		Texture = TEX.dust, Color = cseq(0, rgb(205, 190, 165), 1, rgb(205, 190, 165)),
		Size = seq(0, 0.25 * k, 1, 0.45 * k), Transparency = seq(0, 0.35, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(1.5 * k, 2.2 * k),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(80, 10), Drag = 4,
	})
	local nextAt = 0
	return function(t, dt, speed)
		if speed > 6 and t >= nextAt then
			dust:Emit(math.random(1, 2))
			nextAt = t + 0.3
		end
	end
end


local active = {}

local function clear(root)
	SKIN[root] = nil
	local e = active[root]
	if not e then
		for _, inst in ipairs(CREATED[root] or {}) do if inst.Parent then inst:Destroy() end end
		CREATED[root] = nil
		return
	end
	CREATED[root] = nil
	active[root] = nil
	for _, inst in ipairs(e.made) do
		if inst.Parent then inst:Destroy() end
	end
end

local function build(root, kind)
	clear(root)
	local maker = FX[kind]
	if not maker or not root.Parent then return end
	local before = {}
	for _, c in ipairs(root:GetChildren()) do before[c] = true end
	local g = geometry(root)
	SKIN[root] = skinOf(root)
	CREATED[root] = {}
	local ok, update = pcall(maker, root, g)
	local made = {}
	for _, c in ipairs(root:GetChildren()) do
		if not before[c] then table.insert(made, c) end
	end
	for _, inst in ipairs(CREATED[root]) do table.insert(made, inst) end
	if not ok then
		warn("[MutationFx] " .. tostring(kind) .. ": " .. tostring(update))
		for _, c in ipairs(made) do c:Destroy() end
		return
	end
	active[root] = {
		kind = kind, update = update, made = made,
		phase = math.random() * 10, last = root.Position, speed = 0,
	}
end

local function track(root)
	if not root:IsA("BasePart") then return end
	local function inWorld() return root.Parent ~= nil and root:IsDescendantOf(workspace) end
	task.defer(function()
		if inWorld() then build(root, root:GetAttribute("Mutation") or "Normal") end
	end)
	root:GetAttributeChangedSignal("Mutation"):Connect(function()
		if inWorld() then build(root, root:GetAttribute("Mutation") or "Normal") end
	end)
	root.AncestryChanged:Connect(function()
		if inWorld() and not active[root] and not CREATED[root] then
			build(root, root:GetAttribute("Mutation") or "Normal")
		end
	end)
end

CollectionService:GetInstanceAddedSignal("MutationRoot"):Connect(track)
CollectionService:GetInstanceRemovedSignal("MutationRoot"):Connect(clear)
for _, r in ipairs(CollectionService:GetTagged("MutationRoot")) do track(r) end

local function largest(model)
	local best, size = nil, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > size then best, size = p, v end
		end
	end
	return best
end

task.spawn(function()
	local map = workspace:WaitForChild("GameWorld")
	local placed = map:WaitForChild("PlacedAnimals", 60)
	if not placed then return end
	local function add(m)
		if not m:IsA("Model") then return end
		task.wait(0.5)
		if m:GetAttribute("Mutation") or not m.Parent then return end
		local r = largest(m)
		if r and not active[r] then build(r, "Normal") end
	end
	placed.ChildAdded:Connect(add)
	for _, m in ipairs(placed:GetChildren()) do task.spawn(add, m) end
end)

local rainbowAcc = 0

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position
	local now = os.clock()
	for root, e in pairs(active) do
		if not root.Parent then
			clear(root)
		elseif root:IsDescendantOf(workspace) and (root.Position - camPos).Magnitude < RANGE then
			local pos = root.Position
			local v = (pos - e.last).Magnitude / math.max(dt, 1 / 240)
			e.last = pos
			e.speed += (v - e.speed) * math.min(1, dt * 8)
			local ok, err = pcall(e.update, now + e.phase, dt, e.speed)
			if not ok then
				warn("[MutationFx] " .. e.kind .. ": " .. tostring(err))
				clear(root)
			end
		else
			e.last = root.Position
		end
	end
	rainbowAcc += dt
	if rainbowAcc >= 0.08 then
		rainbowAcc = 0
		local shift = (now * 0.25) % 1
		for _, p in ipairs(CollectionService:GetTagged("MutationRainbow")) do
			if p:IsA("BasePart") and p:IsDescendantOf(workspace) and (p.Position - camPos).Magnitude < RANGE then
				local h = (tonumber(p:GetAttribute("RainbowH")) or 0) + shift
				p.Color = Color3.fromHSV(h % 1, 0.75, 1)
			end
		end
	end
end)
