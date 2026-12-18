-- The 4 secret animals (one per band of zones, see CatchRolls.SECRET_BANDS), built from blocks in the same
-- style as the other animals: stud texture on every block, glowing (Neon) accents, particle effects.
-- Original designs from Greek myth: Golden Hind, Hydra, Cerberus, Cosmic Pegasus.
-- Pivot = body centre, front = -Z (like the zone animals). Rebuilds ReplicatedStorage.SpecialEggs.Secrets.Animals.
-- Optional preview: set PREVIEW = true to also place copies at (0, 400, 0) and aim the camera at them.
local PREVIEW = false

local STUDS = "rbxassetid://138926013267839"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function studs(p)
	for _, face in ipairs(Enum.NormalId:GetEnumItems()) do
		local t = Instance.new("Texture")
		t.Name = "OriginalStudTexture_" .. face.Name
		t.Face = face
		t.Texture = STUDS
		t.StudsPerTileU = 0.265
		t.StudsPerTileV = 0.265
		t.Transparency = 0.58
		t.Parent = p
	end
end

-- block(model, name, size, pos, colour, opts) ; opts.rot = {x, y, z} degrees, opts.neon, opts.alpha
local function block(m, name, size, pos, colour, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(size[1], size[2], size[3])
	local r = opts.rot or { 0, 0, 0 }
	p.CFrame = CFrame.new(pos[1], pos[2], pos[3]) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	p.Color = colour
	p.Material = opts.neon and Enum.Material.Neon or Enum.Material.Plastic
	p.Transparency = opts.alpha or 0
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = not opts.neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if not opts.neon and math.min(size[1], size[2], size[3]) >= 0.14 then studs(p) end
	p.Parent = m
	return p
end

-- left/right pair: name gets Left/Right, x mirrored, z-rotation mirrored
local function pair(m, name, size, pos, colour, opts)
	opts = opts or {}
	local r = opts.rot or { 0, 0, 0 }
	-- rotations are written for the right side (+X); the left side is its mirror
	local a = table.clone(opts)
	a.rot = { r[1], -r[2], -r[3] }
	local b = table.clone(opts)
	b.rot = { r[1], r[2], r[3] }
	block(m, (name:gsub("#", "Left")), size, { -pos[1], pos[2], pos[3] }, colour, a)
	block(m, (name:gsub("#", "Right")), size, { pos[1], pos[2], pos[3] }, colour, b)
end

local function emitter(part, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = props.texture or SPARK
	e.Rate = props.rate or 6
	e.Lifetime = NumberRange.new(props.life or 1.2, (props.life or 1.2) * 1.5)
	e.Speed = NumberRange.new(props.speed or 0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, props.size or 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Color = ColorSequence.new(props.c1, props.c2 or props.c1)
	e.LightEmission = props.glow or 0.8
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Acceleration = props.accel or Vector3.zero
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.EmissionDirection = props.dir or Enum.NormalId.Top
	if props.spread then e.SpreadAngle = props.spread end
	e.Parent = part
	return e
end

local function light(part, colour, range)
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Brightness = 1.6
	l.Range = range or 8
	l.Parent = part
end

local function finish(m, species, zone)
	local root = Instance.new("Part")
	root.Name = "RootPart"
	root.Size = Vector3.new(0.06, 0.06, 0.06)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = CFrame.new()
	root.Parent = m
	local front = Instance.new("Attachment")
	front.Name = "DisplayFront"
	front.Position = Vector3.new(0, 0, -1)
	front.Parent = root
	m.PrimaryPart = root
	m.Name = species
	m:SetAttribute("Zone", zone)
	m:SetAttribute("Rarity", "Legendary")
	m:SetAttribute("Species", species)
	m:SetAttribute("RootPart", "RootPart")
	m:SetAttribute("SpecialEgg", "Secrets")
	m:SetAttribute("Secret", true)
	return m
end

-- ===== Golden Hind (Artemis' deer) =====
local function goldenHind()
	local m = Instance.new("Model")
	local GOLD, CREAM, BRONZE, DARK = rgb(240, 180, 40), rgb(255, 236, 170), rgb(150, 95, 30), rgb(25, 20, 30)
	local ANT, TIP = rgb(255, 214, 70), rgb(255, 245, 150)
	local torso = block(m, "Torso", { 1.0, 0.9, 1.7 }, { 0, 0, 0 }, GOLD)
	block(m, "Belly", { 0.9, 0.25, 1.4 }, { 0, -0.5, 0 }, CREAM)
	block(m, "Chest", { 0.95, 0.85, 0.45 }, { 0, 0.05, -0.95 }, GOLD)
	block(m, "Neck", { 0.5, 0.9, 0.5 }, { 0, 0.7, -1.1 }, GOLD, { rot = { -20, 0, 0 } })
	local head = block(m, "Head", { 0.7, 0.6, 0.8 }, { 0, 1.2, -1.4 }, GOLD)
	block(m, "Snout", { 0.5, 0.4, 0.45 }, { 0, 1.05, -1.9 }, CREAM)
	block(m, "Nose", { 0.24, 0.16, 0.1 }, { 0, 1.15, -2.13 }, DARK)
	pair(m, "Eye#", { 0.1, 0.16, 0.16 }, { 0.36, 1.28, -1.55 }, DARK)
	pair(m, "Ear#", { 0.14, 0.4, 0.12 }, { 0.42, 1.55, -1.25 }, GOLD, { rot = { 0, 0, -35 } })
	pair(m, "Antler#", { 0.1, 0.7, 0.1 }, { 0.2, 1.8, -1.25 }, ANT, { rot = { 0, 0, -15 } })
	pair(m, "Antler#Tine", { 0.09, 0.42, 0.09 }, { 0.43, 2.05, -1.2 }, ANT, { rot = { 0, 0, -55 } })
	pair(m, "Antler#TineBack", { 0.09, 0.36, 0.09 }, { 0.16, 2.2, -1.12 }, ANT, { rot = { 25, 0, 10 } })
	pair(m, "Antler#Tip", { 0.15, 0.15, 0.15 }, { 0.62, 2.22, -1.2 }, TIP, { neon = true })
	pair(m, "Antler#Glint", { 0.13, 0.13, 0.13 }, { 0.3, 2.18, -1.25 }, TIP, { neon = true })
	for _, end_ in ipairs({ { "Front", -0.6 }, { "Hind", 0.6 } }) do
		local n, z = end_[1], end_[2]
		pair(m, n .. "#Leg", { 0.28, 0.72, 0.3 }, { 0.33, -0.8, z }, GOLD)
		pair(m, n .. "#Shin", { 0.22, 0.6, 0.24 }, { 0.33, -1.42, z }, CREAM)
		pair(m, n .. "#Hoof", { 0.27, 0.18, 0.3 }, { 0.33, -1.8, z - 0.02 }, BRONZE)
	end
	block(m, "Tail", { 0.22, 0.38, 0.22 }, { 0, 0.32, 0.94 }, CREAM, { rot = { -30, 0, 0 } })
	pair(m, "Spot#", { 0.05, 0.2, 0.2 }, { 0.5, 0.15, 0.3 }, CREAM)
	emitter(torso, { c1 = rgb(255, 225, 90), c2 = rgb(255, 255, 200), rate = 7, size = 0.22, life = 1.6, speed = 0.6 })
	emitter(torso, { c1 = rgb(120, 230, 90), c2 = rgb(60, 180, 60), rate = 3, size = 0.18, life = 2.2, speed = 0.4,
		accel = Vector3.new(0, -0.6, 0), glow = 0.3 })
	emitter(head, { c1 = rgb(255, 245, 150), rate = 4, size = 0.3, life = 0.9, speed = 0.8 })
	light(torso, rgb(255, 210, 90), 9)
	return finish(m, "Golden Hind", 2)
end

-- ===== Hydra (three-headed sea serpent) =====
local function hydra()
	local m = Instance.new("Model")
	local TEAL, DEEP, BELLY, FIN = rgb(40, 190, 170), rgb(20, 120, 125), rgb(170, 240, 210), rgb(80, 225, 255)
	local EYE = rgb(255, 240, 80)
	local torso = block(m, "Torso", { 1.25, 0.8, 1.6 }, { 0, -0.55, 0 }, TEAL)
	block(m, "Belly", { 1.05, 0.2, 1.4 }, { 0, -0.95, -0.05 }, BELLY)
	block(m, "BodyBack", { 1.0, 0.7, 0.9 }, { 0, -0.7, 1.15 }, TEAL)
	block(m, "Tail", { 0.8, 0.55, 0.8 }, { 0.25, -0.82, 1.85 }, DEEP, { rot = { 0, 20, 0 } })
	block(m, "TailMid", { 0.55, 0.4, 0.7 }, { 0.55, -0.9, 2.4 }, TEAL, { rot = { 0, 35, 0 } })
	block(m, "TailFluke", { 0.95, 0.1, 0.5 }, { 0.82, -0.92, 2.8 }, FIN, { rot = { 0, 35, 0 } })
	block(m, "BackCrest", { 0.1, 0.45, 0.6 }, { 0, -0.05, 0.15 }, FIN)
	block(m, "BackCrestRear", { 0.1, 0.35, 0.5 }, { 0, -0.2, 1.05 }, FIN)
	pair(m, "#Flipper", { 0.6, 0.12, 0.5 }, { 0.78, -0.85, -0.25 }, FIN, { rot = { 0, 0, -20 } })
	local heads = {}
	-- middle head stands tallest, the side heads lean out
	for _, h in ipairs({ { "Mid", 0, 1.15, 0 }, { "Left", -0.75, 0.85, 25 }, { "Right", 0.75, 0.85, -25 } }) do
		local id, x, y, lean = h[1], h[2], h[3], h[4]
		block(m, "Neck" .. id, { 0.42, 1.1, 0.42 }, { x * 0.6, y - 0.75, -0.55 }, TEAL, { rot = { 15, 0, lean } })
		local head = block(m, "Head" .. id, { 0.6, 0.5, 0.78 }, { x, y, -0.85 }, TEAL)
		block(m, "Jaw" .. id, { 0.5, 0.18, 0.5 }, { x, y - 0.25, -1.2 }, BELLY)
		block(m, "Snout" .. id, { 0.44, 0.28, 0.42 }, { x, y - 0.05, -1.32 }, TEAL)
		block(m, "Eye" .. id .. "L", { 0.1, 0.12, 0.12 }, { x - 0.28, y + 0.1, -1.0 }, EYE, { neon = true })
		block(m, "Eye" .. id .. "R", { 0.1, 0.12, 0.12 }, { x + 0.28, y + 0.1, -1.0 }, EYE, { neon = true })
		block(m, "Crest" .. id, { 0.1, 0.32, 0.42 }, { x, y + 0.35, -0.75 }, FIN)
		table.insert(heads, head)
	end
	emitter(torso, { c1 = rgb(170, 240, 255), c2 = rgb(255, 255, 255), rate = 6, size = 0.2, life = 2, speed = 0.3,
		accel = Vector3.new(0, 1.2, 0), glow = 0.4 })
	for _, h in ipairs(heads) do
		emitter(h, { c1 = rgb(80, 225, 255), rate = 2, size = 0.22, life = 0.8, speed = 1, dir = Enum.NormalId.Front,
			spread = Vector2.new(25, 25) })
	end
	light(torso, rgb(80, 225, 255), 9)
	return finish(m, "Hydra", 7)
end

-- ===== Cerberus (three-headed lava hound) =====
local function cerberus()
	local m = Instance.new("Model")
	local ROCK, ROCK2, LAVA, EMBER, EYE = rgb(58, 38, 36), rgb(85, 50, 40), rgb(255, 110, 20), rgb(255, 190, 60), rgb(255, 235, 90)
	local torso = block(m, "Torso", { 1.2, 0.95, 1.7 }, { 0, 0, 0 }, ROCK)
	block(m, "Chest", { 1.15, 0.9, 0.5 }, { 0, 0.1, -0.95 }, ROCK2)
	block(m, "CrackTop", { 0.15, 0.06, 1.3 }, { 0, 0.49, 0.05 }, LAVA, { neon = true })
	pair(m, "Crack#Side", { 0.06, 0.5, 0.12 }, { 0.61, 0.05, -0.25 }, LAVA, { neon = true })
	pair(m, "Crack#Hip", { 0.06, 0.4, 0.12 }, { 0.61, 0.0, 0.45 }, LAVA, { neon = true })
	block(m, "ManeCollar", { 1.45, 0.3, 0.42 }, { 0, 0.55, -0.85 }, EMBER)
	local heads = {}
	for _, h in ipairs({ { "Mid", 0, 0.98, -1.45, 0 }, { "Left", -0.78, 0.8, -1.25, 22 }, { "Right", 0.78, 0.8, -1.25, -22 } }) do
		local id, x, y, z, lean = h[1], h[2], h[3], h[4], h[5]
		block(m, "Neck" .. id, { 0.5, 0.55, 0.5 }, { x * 0.7, y - 0.4, z + 0.3 }, ROCK2, { rot = { 0, 0, lean } })
		local head = block(m, "Head" .. id, { 0.72, 0.62, 0.68 }, { x, y, z }, ROCK)
		block(m, "Snout" .. id, { 0.5, 0.34, 0.5 }, { x, y - 0.15, z - 0.5 }, ROCK2)
		block(m, "Nose" .. id, { 0.2, 0.14, 0.1 }, { x, y - 0.02, z - 0.78 }, rgb(20, 14, 14))
		block(m, "Mouth" .. id, { 0.42, 0.06, 0.1 }, { x, y - 0.3, z - 0.76 }, LAVA, { neon = true })
		block(m, "Eye" .. id .. "L", { 0.12, 0.1, 0.08 }, { x - 0.2, y + 0.1, z - 0.35 }, EYE, { neon = true })
		block(m, "Eye" .. id .. "R", { 0.12, 0.1, 0.08 }, { x + 0.2, y + 0.1, z - 0.35 }, EYE, { neon = true })
		block(m, "Ear" .. id .. "L", { 0.15, 0.32, 0.15 }, { x - 0.26, y + 0.42, z + 0.05 }, ROCK, { rot = { 0, 0, 18 } })
		block(m, "Ear" .. id .. "R", { 0.15, 0.32, 0.15 }, { x + 0.26, y + 0.42, z + 0.05 }, ROCK, { rot = { 0, 0, -18 } })
		table.insert(heads, head)
	end
	for _, end_ in ipairs({ { "Front", -0.6 }, { "Hind", 0.6 } }) do
		local n, z = end_[1], end_[2]
		pair(m, n .. "#Leg", { 0.38, 0.8, 0.42 }, { 0.38, -0.82, z }, ROCK)
		pair(m, n .. "#Paw", { 0.44, 0.24, 0.52 }, { 0.38, -1.32, z - 0.06 }, ROCK2)
		pair(m, n .. "#Claw", { 0.4, 0.06, 0.1 }, { 0.38, -1.38, z - 0.34 }, LAVA, { neon = true })
	end
	block(m, "Tail", { 0.26, 0.26, 0.8 }, { 0, 0.32, 1.15 }, ROCK, { rot = { -35, 0, 0 } })
	block(m, "TailTip", { 0.3, 0.3, 0.3 }, { 0, 0.62, 1.48 }, LAVA, { neon = true })
	emitter(torso, { texture = FIRE, c1 = rgb(255, 170, 40), c2 = rgb(255, 60, 20), rate = 14, size = 0.55, life = 0.8,
		speed = 1.2, spread = Vector2.new(20, 20), glow = 1 })
	emitter(torso, { c1 = rgb(255, 200, 80), rate = 6, size = 0.12, life = 1.4, speed = 1.5, accel = Vector3.new(0, 1, 0) })
	for _, h in ipairs(heads) do
		emitter(h, { texture = SMOKE, c1 = rgb(60, 50, 50), rate = 2, size = 0.4, life = 1.5, speed = 0.6, glow = 0,
			spread = Vector2.new(15, 15) })
	end
	light(torso, rgb(255, 120, 30), 10)
	return finish(m, "Cerberus", 12)
end

-- ===== Cosmic Pegasus (winged horse made of night sky) =====
local function pegasus()
	local m = Instance.new("Model")
	local NAVY, NIGHT, PURPLE, GLOW, STAR, HOOF = rgb(45, 32, 120), rgb(28, 20, 80), rgb(125, 65, 225), rgb(190, 130, 255), rgb(255, 255, 255), rgb(235, 200, 90)
	local torso = block(m, "Torso", { 1.0, 0.9, 1.7 }, { 0, 0, 0 }, NAVY)
	block(m, "Chest", { 0.95, 0.85, 0.45 }, { 0, 0.05, -0.95 }, NAVY)
	block(m, "Neck", { 0.5, 0.95, 0.55 }, { 0, 0.75, -1.1 }, NAVY, { rot = { -25, 0, 0 } })
	local head = block(m, "Head", { 0.6, 0.6, 0.85 }, { 0, 1.25, -1.45 }, NAVY)
	block(m, "Muzzle", { 0.5, 0.42, 0.4 }, { 0, 1.1, -1.95 }, NIGHT)
	pair(m, "Eye#", { 0.1, 0.14, 0.16 }, { 0.31, 1.35, -1.6 }, rgb(120, 240, 255), { neon = true })
	pair(m, "Ear#", { 0.14, 0.32, 0.14 }, { 0.2, 1.68, -1.3 }, NAVY, { rot = { 0, 0, -12 } })
	block(m, "ManeCrest", { 0.2, 0.95, 0.45 }, { 0, 1.05, -0.9 }, GLOW, { neon = true, rot = { -25, 0, 0 } })
	block(m, "Forelock", { 0.22, 0.28, 0.22 }, { 0, 1.6, -1.6 }, GLOW, { neon = true })
	pair(m, "#Wing", { 1.4, 0.12, 0.85 }, { 1.15, 0.75, -0.2 }, PURPLE, { rot = { 0, 0, -25 } })
	pair(m, "#WingPrimary", { 1.05, 0.1, 0.55 }, { 2.05, 1.18, -0.05 }, GLOW, { neon = true, alpha = 0.15, rot = { 0, 0, -32 } })
	pair(m, "#WingCovert", { 0.8, 0.1, 0.5 }, { 1.0, 0.86, 0.35 }, NIGHT, { rot = { 0, 0, -25 } })
	for _, end_ in ipairs({ { "Front", -0.6 }, { "Hind", 0.6 } }) do
		local n, z = end_[1], end_[2]
		pair(m, n .. "#Leg", { 0.27, 0.72, 0.3 }, { 0.33, -0.8, z }, NAVY)
		pair(m, n .. "#Shin", { 0.22, 0.6, 0.26 }, { 0.33, -1.42, z }, NIGHT)
		pair(m, n .. "#Hoof", { 0.28, 0.18, 0.32 }, { 0.33, -1.8, z - 0.02 }, HOOF)
	end
	block(m, "Tail", { 0.26, 0.85, 0.3 }, { 0, 0.1, 1.0 }, GLOW, { neon = true, rot = { -30, 0, 0 } })
	-- little stars on the coat
	local spots = { { 0.51, 0.2, -0.4 }, { 0.51, -0.15, 0.3 }, { -0.51, 0.25, 0.1 }, { -0.51, -0.2, -0.5 }, { 0.2, 0.46, 0.5 }, { -0.25, 0.46, -0.2 } }
	for i, s in ipairs(spots) do block(m, "Glint" .. i, { 0.09, 0.09, 0.09 }, s, STAR, { neon = true }) end
	emitter(torso, { c1 = rgb(255, 255, 255), c2 = rgb(190, 130, 255), rate = 9, size = 0.2, life = 2, speed = 0.35 })
	emitter(head, { c1 = rgb(120, 240, 255), rate = 3, size = 0.25, life = 1.2, speed = 0.5 })
	light(torso, rgb(170, 110, 255), 10)
	return finish(m, "Cosmic Pegasus", 17)
end

return function(log)
	local root = game.ReplicatedStorage.SpecialEggs
	local folder = root:FindFirstChild("Secrets") or Instance.new("Folder")
	folder.Name = "Secrets"
	folder.Parent = root
	local animals = folder:FindFirstChild("Animals") or Instance.new("Folder")
	animals.Name = "Animals"
	animals.Parent = folder
	for _, old in ipairs(animals:GetChildren()) do old:Destroy() end
	local built = { goldenHind(), hydra(), cerberus(), pegasus() }
	for _, m in ipairs(built) do
		m.Parent = animals
		local n = 0
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then n += 1 end end
		log(m.Name .. ": " .. n .. " blocks")
	end
	local prev = workspace:FindFirstChild("SecretPreview")
	if prev then prev:Destroy() end
	if PREVIEW then
		local f = Instance.new("Model")
		f.Name = "SecretPreview"
		f.Parent = workspace
		local base = Vector3.new(0, 400, 0)
		local floor = Instance.new("Part")
		floor.Anchored = true
		floor.Size = Vector3.new(40, 1, 14)
		floor.Position = base + Vector3.new(0, -2.4, 0)
		floor.Color = rgb(40, 44, 70)
		floor.Parent = f
		for i, m in ipairs(built) do
			local c = m:Clone()
			c:PivotTo(CFrame.new(base + Vector3.new((i - 2.5) * 6, 0, 0)) * CFrame.Angles(0, math.rad(150), 0))
			c.Parent = f
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(base + Vector3.new(0, 4, -17), base + Vector3.new(0, 0.3, 0))
		task.wait(0.3)
		cam.CameraType = Enum.CameraType.Fixed
	end
	return "ok"
end
