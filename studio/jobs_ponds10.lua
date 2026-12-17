-- 10 pond designs for the training upgrades (level 1 = puddle ... level 10 = golden shrine).
-- Levels 11+ reuse the level-10 design. Same contract as before: Body.Hinge (pivot), Body.Bullseye
-- (+AimPoint), Body.PondFish, Stand.Platform (+InfoPoint), attributes kept, every part MillKeep.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local tmp = RS.DummyConfig:Clone()
	tmp.Name = "DummyConfigTmp"
	tmp.Parent = RS
	local okD, Dm = pcall(require, tmp)
	tmp:Destroy()
	if not okD then error(Dm) end
	local V, RGB = Vector3.new, Color3.fromRGB
	local G = -1.23
	local STEP = 1.5
	local M = Enum.Material
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

	local function part(parent, name, size, cf, colour, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = M.Plastic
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
	local function emit(parent, props)
		local e = Instance.new("ParticleEmitter")
		e.LightEmission = 1
		e.LightInfluence = 0
		for k, v in pairs(props) do e[k] = v end
		e.Parent = parent
		return e
	end

	-- per-level look
	local LOOK = {
		{ name = "Puddle", rw = 3.0, rim = { RGB(150, 150, 160), RGB(125, 125, 135) }, water = { RGB(90, 190, 235), RGB(70, 170, 225) }, sparse = true },
		{ name = "Stone", rw = 3.3, rim = { RGB(160, 160, 170), RGB(135, 135, 145) }, water = { RGB(80, 195, 240), RGB(60, 175, 228) }, lilies = 1 },
		{ name = "Lily", rw = 3.6, rim = { RGB(120, 160, 110), RGB(100, 140, 95) }, water = { RGB(70, 200, 200), RGB(55, 180, 185) }, lilies = 3, reeds = true },
		{ name = "Dock", rw = 3.9, rim = { RGB(180, 120, 70), RGB(150, 95, 55) }, water = { RGB(60, 175, 235), RGB(45, 155, 220) }, lilies = 2, dock = true },
		{ name = "Garden", rw = 4.2, rim = { RGB(190, 185, 175), RGB(160, 155, 145) }, water = { RGB(70, 190, 240), RGB(55, 170, 228) }, lilies = 2, bushes = true, bridge = true },
		{ name = "Fountain", rw = 4.5, rim = { RGB(230, 225, 215), RGB(205, 200, 190) }, water = { RGB(90, 205, 255), RGB(70, 185, 245) }, fountain = true, bushes = true },
		{ name = "Waterfall", rw = 4.8, rim = { RGB(120, 125, 135), RGB(100, 105, 115) }, water = { RGB(60, 190, 235), RGB(40, 165, 220) }, waterfall = true, reeds = true },
		{ name = "Lagoon", rw = 5.0, rim = { RGB(250, 230, 170), RGB(235, 212, 150) }, water = { RGB(40, 225, 220), RGB(25, 205, 205) }, palm = true, coral = true },
		{ name = "Crystal", rw = 5.2, rim = { RGB(70, 55, 110), RGB(55, 42, 90) }, water = { RGB(150, 110, 255), RGB(90, 200, 255) }, crystals = true, glowWater = true },
		{ name = "Golden", rw = 5.4, rim = { RGB(255, 205, 60), RGB(230, 170, 35) }, water = { RGB(90, 220, 255), RGB(255, 230, 120) }, shrine = true, glowWater = true },
	}

	local function build(model, def, level)
		local L = LOOK[math.clamp(level, 1, #LOOK)]
		local hinge = model:FindFirstChild("Hinge", true)
		local H = hinge and hinge.CFrame or model:GetPivot()
		local attrs = model:GetAttributes()
		for _, c in ipairs(model:GetChildren()) do c:Destroy() end
		for k, v in pairs(attrs) do model:SetAttribute(k, v) end
		model:SetAttribute("Pond", true)
		model:SetAttribute("PondStyle", L.name)
		local RW = L.rw
		local RR = RW + (L.sparse and 1.0 or 1.35)
		local C = V(0, G, -4.0 + RR + 0.3)
		local function at(x, y, z) return H * CFrame.new(C.X + x, y, C.Z + z) end

		local body = Instance.new("Model"); body.Name = "Body"; body.Parent = model
		local stand = Instance.new("Model"); stand.Name = "Stand"; stand.Parent = model
		local h = part(body, "Hinge", V(0.2, 0.2, 0.2), H, L.rim[1], { Transparency = 1 })
		body.PrimaryPart = h

		-- water + rim, pixel-art circle
		local n = math.ceil(RR / STEP)
		for ix = -n, n do
			for iz = -n, n do
				local x, z = ix * STEP, iz * STEP
				local d = math.sqrt(x * x + z * z)
				local checker = (ix + iz) % 2 == 0
				if d <= RW then
					local w = part(stand, "Water", V(STEP, 0.4, STEP), at(x, G + 0.2, z), checker and L.water[1] or L.water[2])
					if L.glowWater and checker then w.Material = M.Neon w.Transparency = 0.15 end
				elseif d <= RR then
					if not (L.sparse and (ix * 3 + iz * 5) % 3 == 0) then
						local tall = (L.sparse and 0.5 or 0.9) + ((ix * 7 + iz * 3) % 3) * 0.15
						local p = part(stand, "Rim", V(STEP, tall, STEP), at(x, G + tall / 2, z), checker and L.rim[1] or L.rim[2])
						if L.shrine and (ix + iz) % 3 == 0 then p.Material = M.Neon end
					end
				end
			end
		end

		-- lily pads
		for i = 1, (L.lilies or 0) do
			local a = i * 2.1
			local r = RW * 0.6
			part(stand, "Lily", V(0.15, 1.6, 1.6), at(math.cos(a) * r, G + 0.47, math.sin(a) * r) * CFrame.Angles(0, 0, math.rad(90)), RGB(90, 190, 80), { Shape = Enum.PartType.Cylinder, TopSurface = Enum.SurfaceType.Smooth })
			if i % 2 == 1 then part(stand, "Flower", V(0.6, 0.6, 0.6), at(math.cos(a) * r + 0.2, G + 0.75, math.sin(a) * r), RGB(255, 150, 210), { Shape = Enum.PartType.Ball }) end
		end
		if L.reeds then
			for i = 1, 4 do
				local x, z = RR - 0.8 + (i % 2) * 0.5, RR * 0.4 + i * 0.35
				local hgt = 2.4 + i * 0.4
				part(stand, "Reed", V(0.2, hgt, 0.2), at(x, G + hgt / 2, z), RGB(110, 160, 60))
				part(stand, "Cattail", V(0.35, 0.8, 0.35), at(x, G + hgt - 0.2, z), RGB(130, 85, 45))
			end
		end
		if L.dock then
			for k = 0, 4 do
				part(stand, "Plank", V(2.4, 0.3, 0.55), at(0, G + 1.0, RR - 0.6 - k * 0.6), k % 2 == 0 and RGB(170, 110, 65) or RGB(150, 95, 55))
			end
			for _, s in ipairs({ -1, 1 }) do part(stand, "DockPost", V(0.4, 2.2, 0.4), at(s * 1.1, G + 0.8, RR - 3.0), RGB(120, 75, 40)) end
			part(stand, "LampPost", V(0.35, 4.5, 0.35), at(-RR + 0.6, G + 2.25, RR - 0.8), RGB(60, 50, 45))
			local lamp = part(stand, "Lamp", V(0.8, 0.9, 0.8), at(-RR + 0.6, G + 4.6, RR - 0.8), RGB(255, 220, 120), { Material = M.Neon })
			local pl = Instance.new("PointLight"); pl.Color = RGB(255, 210, 120); pl.Range = 12; pl.Parent = lamp
		end
		if L.bushes then
			for i = 1, 6 do
				local a = math.pi * 0.15 + i * math.pi * 0.14
				local x, z = math.cos(a) * (RR + 0.9), math.sin(a) * (RR + 0.9)
				part(stand, "Bush", V(1.6, 1.3, 1.6), at(x, G + 0.65, z), RGB(70, 170, 70), { Shape = Enum.PartType.Ball })
				part(stand, "Bloom", V(0.5, 0.5, 0.5), at(x + 0.3, G + 1.3, z), ({ RGB(255, 120, 180), RGB(255, 220, 80), RGB(170, 120, 255) })[i % 3 + 1], { Shape = Enum.PartType.Ball })
			end
		end
		if L.bridge then
			for k = -3, 3 do
				local y = G + 1.4 + (9 - k * k) * 0.12
				part(stand, "Bridge", V(1.0, 0.4, 2.2), at(k * 1.0, y, RR * 0.55) * CFrame.Angles(0, 0, -math.atan(k * 0.24)), RGB(200, 195, 185))
			end
		end
		if L.fountain then
			part(stand, "FountainBase", V(2.8, 1.2, 2.8), at(0, G + 0.8, RW * 0.45), L.rim[2])
			part(stand, "FountainBowl", V(0.6, 3.4, 3.4), at(0, G + 1.6, RW * 0.45) * CFrame.Angles(0, 0, math.rad(90)), L.rim[1], { Shape = Enum.PartType.Cylinder })
			local spout = part(stand, "Spout", V(0.5, 2.6, 0.5), at(0, G + 2.9, RW * 0.45), RGB(150, 230, 255), { Material = M.Neon, Transparency = 0.35 })
			local a = Instance.new("Attachment"); a.Position = V(0, 1.3, 0); a.Parent = spout
			emit(a, { Texture = SPARK, Color = ColorSequence.new(Color3.new(1, 1, 1), RGB(140, 220, 255)), Rate = 30, Lifetime = NumberRange.new(0.7, 1.1),
				Speed = NumberRange.new(5, 7), SpreadAngle = Vector2.new(25, 25), Acceleration = V(0, -16, 0),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.1) }) })
		end
		if L.waterfall then
			for k = 1, 9 do
				local x = (k - 5) * 1.1
				local hgt = 3 + ((k * 7) % 4) * 0.9 + (5 - math.abs(k - 5)) * 0.8
				part(stand, "Rock", V(1.6, hgt, 1.8), at(x, G + hgt / 2, RR + 0.5), (k % 2 == 0) and L.rim[1] or L.rim[2])
			end
			local fall = part(stand, "Fall", V(2.4, 5.8, 0.4), at(0, G + 3.1, RR - 0.6), RGB(170, 230, 255), { Material = M.Neon, Transparency = 0.3, TopSurface = Enum.SurfaceType.Smooth })
			local a = Instance.new("Attachment"); a.Position = V(0, -2.8, -0.4); a.Parent = fall
			emit(a, { Texture = SMOKE, Color = ColorSequence.new(Color3.new(1, 1, 1)), Rate = 18, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1, 3),
				SpreadAngle = Vector2.new(60, 30), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.3 })
		end
		if L.palm then
			local base = at(RR - 0.5, 0, RR * 0.5)
			for k = 0, 6 do
				part(stand, "PalmTrunk", V(0.7, 1.1, 0.7), base * CFrame.new(-k * 0.18, G + 0.55 + k * 1.0, 0) * CFrame.Angles(0, 0, math.rad(8)), k % 2 == 0 and RGB(150, 110, 70) or RGB(130, 95, 60))
			end
			local top = base * CFrame.new(-1.3, G + 7.2, 0)
			for k = 1, 6 do
				local a = k * math.pi / 3
				part(stand, "PalmLeaf", V(3.6, 0.25, 1.0), top * CFrame.Angles(0, a, 0) * CFrame.new(1.6, -0.4, 0) * CFrame.Angles(0, 0, math.rad(-22)), RGB(60, 190, 80))
			end
			for k = 1, 3 do part(stand, "Coconut", V(0.6, 0.6, 0.6), top * CFrame.new(0.2 * k - 0.4, -0.5, 0.25), RGB(120, 75, 40), { Shape = Enum.PartType.Ball }) end
		end
		if L.coral then
			for i = 1, 4 do
				local a = -0.6 + i * 0.55
				local x, z = math.cos(a) * RW * 0.75, math.sin(a) * RW * 0.75
				local col = ({ RGB(255, 110, 140), RGB(255, 170, 60), RGB(170, 90, 255), RGB(80, 220, 200) })[i]
				for k = 1, 3 do part(stand, "Coral", V(0.35, 1 + k * 0.35, 0.35), at(x + k * 0.25 - 0.5, G + 0.6 + k * 0.15, z), col, { Shape = Enum.PartType.Cylinder }).CFrame = at(x + k * 0.25 - 0.5, G + 0.6 + k * 0.15, z) * CFrame.Angles(0, 0, math.rad(90 + (k - 2) * 15)) end
			end
			part(stand, "Starfish", V(0.2, 1.1, 1.1), at(-RR + 0.8, G + 1.05, 0.5) * CFrame.Angles(0, 0, math.rad(90)), RGB(255, 140, 60), { Shape = Enum.PartType.Cylinder })
		end
		if L.crystals then
			for i = 1, 9 do
				local a = i * 2 * math.pi / 9
				local x, z = math.cos(a) * (RR - 0.4), math.sin(a) * (RR - 0.4)
				local hgt = 2 + (i % 3) * 1.1
				local col = ({ RGB(190, 110, 255), RGB(90, 210, 255), RGB(255, 120, 220) })[i % 3 + 1]
				part(stand, "Crystal", V(0.9, hgt, 0.9), at(x, G + 0.9 + hgt / 2, z) * CFrame.Angles(math.rad((i % 2) * 14 - 7), a, math.rad(((i + 1) % 2) * 12 - 6)), col, { Material = M.Neon, Transparency = 0.1, TopSurface = Enum.SurfaceType.Smooth })
			end
			local glow = part(stand, "Glow", V(0.5, 0.5, 0.5), at(0, G + 1.5, 0), RGB(180, 130, 255), { Transparency = 1 })
			local pl = Instance.new("PointLight"); pl.Color = RGB(170, 120, 255); pl.Range = 16; pl.Brightness = 2; pl.Parent = glow
			emit(glow, { Texture = SPARK, Color = ColorSequence.new(RGB(220, 180, 255), RGB(110, 220, 255)), Rate = 12, Lifetime = NumberRange.new(1, 2),
				Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }) })
		end
		if L.shrine then
			for i = 1, 4 do
				local a = math.pi / 4 + i * math.pi / 2
				local x, z = math.cos(a) * (RR + 0.4), math.sin(a) * (RR + 0.4)
				if z > -RR * 0.3 then
					part(stand, "Pillar", V(1.2, 5, 1.2), at(x, G + 2.5, z), RGB(255, 210, 70))
					part(stand, "PillarCap", V(1.6, 0.4, 1.6), at(x, G + 5.2, z), RGB(230, 170, 35))
					local bowl = part(stand, "TorchBowl", V(1.0, 0.5, 1.0), at(x, G + 5.6, z), RGB(120, 80, 40))
					local fa = Instance.new("Attachment"); fa.Position = V(0, 0.4, 0); fa.Parent = bowl
					emit(fa, { Texture = FIRE, Color = ColorSequence.new(RGB(255, 230, 120), RGB(255, 100, 20)), Rate = 25, Lifetime = NumberRange.new(0.4, 0.8),
						Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(15, 15), Acceleration = V(0, 3, 0),
						Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.0), NumberSequenceKeypoint.new(1, 0.1) }) })
					local pl = Instance.new("PointLight"); pl.Color = RGB(255, 170, 60); pl.Range = 12; pl.Parent = bowl
				end
			end
			for i = 1, 7 do
				local a, r = i * 2.4, (i % 3 + 1) * RW * 0.25
				part(stand, "Coin", V(0.12, 0.6, 0.6), at(math.cos(a) * r, G + 0.45, math.sin(a) * r) * CFrame.Angles(0, a, math.rad(90)), RGB(255, 210, 50), { Shape = Enum.PartType.Cylinder, Material = M.Neon })
			end
			local beamA = part(stand, "LightBeamBase", V(0.4, 0.4, 0.4), at(0, G + 0.5, 0), RGB(255, 240, 160), { Transparency = 1 })
			emit(beamA, { Texture = SPARK, Color = ColorSequence.new(RGB(255, 240, 150), RGB(255, 180, 255)), Rate = 22, Lifetime = NumberRange.new(1.2, 2),
				Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(10, 10),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }) })
		end

		-- the level's fish
		local fish = Instance.new("Model"); fish.Name = "PondFish"; fish.Parent = body
		local col = def.color or RGB(255, 170, 60)
		local FS = 1 + math.min(level, 10) * 0.05
		local F = at(RW * 0.55, G + 0.55, 0)
		local fb = part(fish, "FishBody", V(1.6, 0.8, 0.6) * FS, F, col, { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Belly", V(1.2, 0.3, 0.62) * FS, F * CFrame.new(0.05, -0.3 * FS, 0), col:Lerp(Color3.new(1, 1, 1), 0.55), { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Tail", V(0.2, 0.8, 0.7) * FS, F * CFrame.new(-0.95 * FS, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth })
		part(fish, "Dorsal", V(0.7, 0.35, 0.12) * FS, F * CFrame.new(0, 0.5 * FS, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth, Material = level >= 8 and M.Neon or M.Plastic })
		for _, s in ipairs({ -1, 1 }) do
			part(fish, "Eye", V(0.28, 0.28, 0.1) * FS, F * CFrame.new(0.5 * FS, 0.12 * FS, s * 0.31 * FS), Color3.new(1, 1, 1), { TopSurface = Enum.SurfaceType.Smooth })
			part(fish, "Pupil", V(0.14, 0.14, 0.1) * FS, F * CFrame.new(0.55 * FS, 0.12 * FS, s * 0.34 * FS), RGB(20, 20, 25), { TopSurface = Enum.SurfaceType.Smooth })
		end
		fish.PrimaryPart = fb

		local bull = part(body, "Bullseye", V(0.4, 0.1, 0.4), at(0, G + 0.45, 0), Color3.new(1, 1, 1), { Transparency = 1 })
		local aim = Instance.new("Attachment"); aim.Name = "AimPoint"; aim.Parent = bull
		local plat = part(stand, "Platform", V(1, 0.2, 1), at(0, G + 0.1, RR), L.rim[1], { Transparency = 1 })
		local info = Instance.new("Attachment"); info.Name = "InfoPoint"
		info.Position = V(0, (L.waterfall and 8) or (L.palm and 8.5) or (L.shrine and 7) or 5.5, 0)
		info.Parent = plat
		model.PrimaryPart = nil
		model.WorldPivot = H
	end

	local folder = RS.DummyLevels
	local done = 0
	for i, def in ipairs(Dm.LEVELS) do
		local m = folder:FindFirstChild(("Level%02d"):format(i))
		if m then build(m, def, i) done += 1 end
	end
	local placed = 0
	for _, mill in ipairs(workspace.GameWorld.Treadmills:GetChildren()) do
		local cur = mill:FindFirstChild("TargetDummy")
		local hinge = cur and cur:FindFirstChild("Hinge", true)
		if hinge then
			local lvl = math.clamp(tonumber(cur:GetAttribute("Level")) or 1, 1, #Dm.LEVELS)
			local new = folder:FindFirstChild(("Level%02d"):format(lvl)):Clone()
			for k, v in pairs(cur:GetAttributes()) do new:SetAttribute(k, v) end
			new.Name = "TargetDummy"
			new:PivotTo(hinge.CFrame)
			cur:Destroy()
			new.Parent = mill
			placed += 1
		end
	end
	return ("ponds: %d levels, %d placed"):format(done, placed)
end
