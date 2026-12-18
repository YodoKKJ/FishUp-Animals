-- Aura around every player whose equipped rod is tagged with an "Aura" (the Robux rods).
-- Runs on every client for every player, so everybody sees everybody's aura.
-- Ground circle + rising particles + orbs with trails orbiting the player + a coloured light.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rods = require(RS:WaitForChild("RodConfig"))
local rodModels = RS:WaitForChild("RodModels")

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local holder = Instance.new("Folder")
holder.Name = "RodAuras"
holder.Parent = workspace

local auras = {} -- [player] = aura

local function part(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

local function auraKind(plr)
	local def = Rods.byId(plr:GetAttribute("Rod") or "")
	local m = def and rodModels:FindFirstChild(def.model)
	if not (m and m:GetAttribute("Aura")) then return nil end
	return m:GetAttribute("Aura"), m:GetAttribute("AuraColorA") or Color3.new(1, 1, 1), m:GetAttribute("AuraColorB") or Color3.new(1, 1, 1)
end

local function destroy(plr)
	local a = auras[plr]
	if a then
		a.model:Destroy()
		if a.light then a.light:Destroy() end
		for _, e in ipairs(a.bodyFx) do e:Destroy() end
		auras[plr] = nil
	end
end

local function build(plr, kind, cA, cB)
	destroy(plr)
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	local fire = kind == "fire"
	local colour = ColorSequence.new(cA, cB)
	local m = Instance.new("Model")
	m.Name = plr.Name .. "_Aura"
	m.Parent = holder

	-- glowing circle on the ground + a softer outer ring
	local disc = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 7, 7), Material = Enum.Material.Neon, Color = cB, Transparency = 0.7, Parent = m })
	local ring = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 9, 9), Material = Enum.Material.Neon, Color = cA, Transparency = 0.82, Parent = m })
	-- particles rising from the circle
	emitter(disc, {
		Name = "Rise", Texture = fire and FIRE or SPARK, Color = colour, Rate = fire and 45 or 30,
		Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		EmissionDirection = Enum.NormalId.Right, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(3, 7),
		Acceleration = fire and Vector3.new(0, 4, 0) or Vector3.new(0, -1, 0), Drag = 1.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, fire and 1.1 or 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
	})
	emitter(ring, {
		Name = "Glints", Texture = SPARK, Color = ColorSequence.new(Color3.new(1, 1, 1), cA), Rate = 18,
		Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Right, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(1, 3),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
	})

	-- orbs orbiting the player, each with a trail
	local orbs = {}
	for i = 1, 3 do
		local orb = part({ Name = "Orb" .. i, Size = Vector3.new(0.7, 0.7, 0.7), Material = Enum.Material.Neon, Color = i == 2 and cA or cB, Parent = m })
		if fire then
			orb.Shape = Enum.PartType.Ball
		else
			orb.Size = Vector3.new(0.5, 0.9, 0.5)
		end
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.3, 0)
		a0.Parent = orb
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.3, 0)
		a1.Parent = orb
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = colour
		tr.LightEmission = 1
		tr.Lifetime = 0.45
		tr.FaceCamera = true
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		tr.Parent = orb
		emitter(orb, {
			Name = "OrbFx", Texture = fire and FIRE or SPARK, Color = colour, Rate = 20,
			Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(0.2, 1), SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, fire and 0.9 or 0.5), NumberSequenceKeypoint.new(1, 0) }),
		})
		orbs[i] = orb
	end

	-- on the body itself: flames / frost sparkles and a light
	local bodyFx = {}
	local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or root
	table.insert(bodyFx, emitter(torso, {
		Name = "AuraBody", Texture = fire and FIRE or SPARK, Color = colour, Rate = fire and 25 or 14,
		Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(70, 70),
		Acceleration = fire and Vector3.new(0, 6, 0) or Vector3.new(0, 1, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, fire and 1 or 0.45), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	}))
	if not fire then
		table.insert(bodyFx, emitter(torso, {
			Name = "AuraSnow", Texture = SMOKE, Color = ColorSequence.new(Color3.new(1, 1, 1), cB), Rate = 8,
			Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.4) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) }),
		}))
	end
	local light = Instance.new("PointLight")
	light.Name = "RodAuraLight" -- PerfClient turns it off on phones / low graphics (LowFx)
	light.Color = cB
	light.Range = 14
	light.Brightness = 2
	light.Parent = root

	auras[plr] = { model = m, disc = disc, ring = ring, orbs = orbs, light = light, bodyFx = bodyFx, root = root, hum = hum, fire = fire, t0 = os.clock() + math.random() }
end

local function refresh(plr)
	local kind, a, b = auraKind(plr)
	if kind and plr.Character then
		local cur = auras[plr]
		if not (cur and cur.root == plr.Character:FindFirstChild("HumanoidRootPart")) then
			build(plr, kind, a, b)
		end
	else
		destroy(plr)
	end
end

local function bind(plr)
	plr:GetAttributeChangedSignal("Rod"):Connect(function()
		destroy(plr)
		refresh(plr)
	end)
	plr.CharacterAdded:Connect(function()
		destroy(plr)
		task.wait(0.5)
		refresh(plr)
	end)
	plr.CharacterRemoving:Connect(function() destroy(plr) end)
	refresh(plr)
end
for _, p in ipairs(Players:GetPlayers()) do task.spawn(bind, p) end
Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(destroy)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for plr, a in pairs(auras) do
		local root = a.root
		if not (root and root.Parent) then
			destroy(plr)
			continue
		end
		local t = now - a.t0
		local feet = root.Position - Vector3.new(0, a.hum.HipHeight + root.Size.Y / 2 - 0.08, 0)
		local up = CFrame.Angles(0, 0, math.rad(90))
		a.disc.CFrame = CFrame.new(feet) * CFrame.Angles(0, t * 1.2, 0) * up
		a.ring.CFrame = CFrame.new(feet + Vector3.new(0, 0.02, 0)) * up
		local pulse = 0.5 + 0.5 * math.sin(t * 3)
		a.disc.Transparency = 0.62 + 0.15 * pulse
		a.ring.Size = Vector3.new(0.14, 8.5 + pulse, 8.5 + pulse)
		for i, orb in ipairs(a.orbs) do
			local ang = t * 2.2 + i * (math.pi * 2 / 3)
			local r = 3.2
			local h = 1.2 + math.sin(t * 2 + i) * 0.9
			orb.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(ang) * r, h, math.sin(ang) * r)) * CFrame.Angles(t * 3, t * 2, 0)
		end
		a.light.Brightness = 1.6 + pulse
	end
end)
