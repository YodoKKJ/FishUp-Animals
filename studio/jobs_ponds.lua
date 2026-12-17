-- Turns the 30 training "targets" (ReplicatedStorage.DummyLevels + the 5 placed TargetDummy) into
-- little studded fishing ponds with the level's fish swimming inside.
-- Keeps the contract the scripts use: Body.Hinge (PrimaryPart, model pivot), Body.Bullseye (+AimPoint),
-- Stand.Platform (+InfoPoint), model attributes Level/Face/DummyModel/Tier. Every part has MillKeep.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local tmp = RS.DummyConfig:Clone()
	tmp.Name = "DummyConfigTmp"
	tmp.Parent = RS
	local okD, D = pcall(require, tmp)
	tmp:Destroy()
	if not okD then error(D) end
	local V, RGB = Vector3.new, Color3.fromRGB
	local G = -1.23 -- ground, relative to the hinge
	local C = V(0, G, 1.6) -- pond centre (local); the player stands at local -Z
	local STEP = 1.5
	local R_WATER, R_RIM = 4.2, 5.5

	local RIM = {
		Common = { RGB(150, 150, 160), RGB(125, 125, 135) },
		Uncommon = { RGB(120, 160, 110), RGB(100, 140, 95) },
		Rare = { RGB(90, 150, 230), RGB(70, 125, 210) },
		Epic = { RGB(170, 110, 240), RGB(145, 85, 220) },
		Legendary = { RGB(255, 205, 70), RGB(235, 170, 40) },
		Mythic = { RGB(255, 95, 120), RGB(235, 70, 100) },
		Divine = { RGB(255, 255, 255), RGB(215, 235, 255) },
	}
	local WATER = {
		Common = { RGB(80, 195, 240), RGB(60, 175, 228) },
		Uncommon = { RGB(70, 200, 200), RGB(55, 180, 185) },
		Rare = { RGB(60, 140, 240), RGB(45, 120, 225) },
		Epic = { RGB(150, 110, 245), RGB(125, 90, 230) },
		Legendary = { RGB(90, 215, 255), RGB(70, 195, 245) },
		Mythic = { RGB(255, 140, 200), RGB(235, 115, 180) },
		Divine = { RGB(200, 240, 255), RGB(175, 225, 255) },
	}
	local GLOW = { Epic = true, Legendary = true, Mythic = true, Divine = true }

	local function part(parent, name, size, cf, colour, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p:SetAttribute("MillKeep", true)
		if props then for k, v in pairs(props) do p[k] = v end end
		p.Parent = parent
		return p
	end

	local function build(model, def)
		local hinge = model:FindFirstChild("Hinge", true)
		local H = hinge and hinge.CFrame or model:GetPivot()
		local attrs = model:GetAttributes()
		for _, c in ipairs(model:GetChildren()) do c:Destroy() end
		for k, v in pairs(attrs) do model:SetAttribute(k, v) end
		model:SetAttribute("Pond", true)
		local tier = def.tier or "Common"
		local rim, water = RIM[tier] or RIM.Common, WATER[tier] or WATER.Common
		local function L(x, y, z) return H * CFrame.new(x, y, z) end

		local body = Instance.new("Model")
		body.Name = "Body"
		body.Parent = model
		local stand = Instance.new("Model")
		stand.Name = "Stand"
		stand.Parent = model
		local h = part(body, "Hinge", V(0.2, 0.2, 0.2), H, rim[1], { Transparency = 1 })
		body.PrimaryPart = h

		-- pixel-art circle: water tiles inside, studded stone ring around
		local n = math.ceil(R_RIM / STEP)
		for ix = -n, n do
			for iz = -n, n do
				local x, z = ix * STEP, iz * STEP
				local d = math.sqrt(x * x + z * z)
				local checker = (ix + iz) % 2 == 0
				if d <= R_WATER then
					part(stand, "Water", V(STEP, 0.4, STEP), L(C.X + x, G + 0.2, C.Z + z), checker and water[1] or water[2])
				elseif d <= R_RIM then
					local tall = 0.9 + ((ix * 7 + iz * 3) % 3) * 0.15
					local p = part(stand, "Rim", V(STEP, tall, STEP), L(C.X + x, G + tall / 2, C.Z + z), checker and rim[1] or rim[2])
					if GLOW[tier] and (ix + iz) % 4 == 0 then p.Material = Enum.Material.Neon end
				end
			end
		end
		-- lily pads + reeds
		for i, at in ipairs({ V(-2.2, 0, 1.6), V(2.4, 0, -1.2) }) do
			part(stand, "Lily", V(0.15, 1.6, 1.6), L(C.X + at.X, G + 0.47, C.Z + at.Z) * CFrame.Angles(0, 0, math.rad(90)), RGB(90, 190, 80), { Shape = Enum.PartType.Cylinder, TopSurface = Enum.SurfaceType.Smooth })
			if i == 1 then part(stand, "Flower", V(0.6, 0.6, 0.6), L(C.X + at.X + 0.2, G + 0.75, C.Z + at.Z), RGB(255, 150, 210), { Shape = Enum.PartType.Ball }) end
		end
		for i = 1, 3 do
			local x, z = C.X + 4.6 + (i - 2) * 0.5, C.Z + 2.8 + (i % 2) * 0.5
			local hgt = 2.4 + i * 0.4
			part(stand, "Reed", V(0.2, hgt, 0.2), L(x, G + hgt / 2, z), RGB(110, 160, 60))
			part(stand, "Cattail", V(0.35, 0.8, 0.35), L(x, G + hgt - 0.2, z), RGB(130, 85, 45))
		end
		-- the level's fish, swimming (the client moves it in circles and makes it jump on every cast)
		local fish = Instance.new("Model")
		fish.Name = "PondFish"
		fish.Parent = body
		local col = def.color or RGB(255, 170, 60)
		local F = L(C.X + 2.2, G + 0.55, C.Z)
		local fb = part(fish, "FishBody", V(1.6, 0.8, 0.6), F, col, { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Belly", V(1.2, 0.3, 0.62), F * CFrame.new(0.05, -0.3, 0), col:Lerp(Color3.new(1, 1, 1), 0.55), { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Tail", V(0.2, 0.8, 0.7), F * CFrame.new(-0.95, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Dorsal", V(0.7, 0.35, 0.12), F * CFrame.new(0, 0.5, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth, Material = GLOW[tier] and Enum.Material.Neon or Enum.Material.Plastic })
		for _, s in ipairs({ -1, 1 }) do
			part(fish, "Eye", V(0.28, 0.28, 0.1), F * CFrame.new(0.5, 0.12, s * 0.31), Color3.new(1, 1, 1), { TopSurface = Enum.SurfaceType.Smooth })
			part(fish, "Pupil", V(0.14, 0.14, 0.1), F * CFrame.new(0.55, 0.12, s * 0.34), RGB(20, 20, 25), { TopSurface = Enum.SurfaceType.Smooth })
		end
		fish.PrimaryPart = fb

		-- where the line lands + the info billboard anchor
		local bull = part(body, "Bullseye", V(0.4, 0.1, 0.4), L(C.X, G + 0.45, C.Z), Color3.new(1, 1, 1), { Transparency = 1 })
		local aim = Instance.new("Attachment")
		aim.Name = "AimPoint"
		aim.Parent = bull
		if tier == "Mythic" or tier == "Divine" or tier == "Legendary" then
			local fx = Instance.new("ParticleEmitter")
			fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			fx.Color = ColorSequence.new(rim[1], Color3.new(1, 1, 1))
			fx.LightEmission = 1
			fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
			fx.Lifetime = NumberRange.new(0.6, 1.2)
			fx.Speed = NumberRange.new(1, 3)
			fx.SpreadAngle = Vector2.new(60, 60)
			fx.Rate = 6
			fx.Parent = aim
		end
		local plat = part(stand, "Platform", V(1, 0.2, 1), L(C.X, G + 0.1, C.Z + R_RIM), rim[1], { Transparency = 1 })
		local info = Instance.new("Attachment")
		info.Name = "InfoPoint"
		info.Position = V(0, 5.5, 0)
		info.Parent = plat
		model.PrimaryPart = nil
		model.WorldPivot = H
	end

	local folder = RS.DummyLevels
	local done = 0
	for i, def in ipairs(D.LEVELS) do
		local m = folder:FindFirstChild(("Level%02d"):format(i))
		if m then build(m, def) done += 1 end
	end
	-- the 5 dummies already standing in the world
	local placed = 0
	for _, mill in ipairs(workspace.GameWorld.Treadmills:GetChildren()) do
		local cur = mill:FindFirstChild("TargetDummy")
		local hinge = cur and cur:FindFirstChild("Hinge", true)
		if hinge then
			local lvl = math.clamp(tonumber(cur:GetAttribute("Level")) or 1, 1, #D.LEVELS)
			local src = folder:FindFirstChild(("Level%02d"):format(lvl))
			local new = src:Clone()
			for k, v in pairs(cur:GetAttributes()) do new:SetAttribute(k, v) end
			new.Name = "TargetDummy"
			new:PivotTo(hinge.CFrame)
			cur:Destroy()
			new.Parent = mill
			placed += 1
		end
	end
	return ("ponds built: %d levels, %d placed"):format(done, placed)
end
