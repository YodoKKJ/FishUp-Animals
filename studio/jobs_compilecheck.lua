return function(log)
	local src = [[
-- Builds training pond levels 11..30 from the Blender decor meshes imported into the workspace
-- (models Pond11 .. Pond30, each with an "OriginMarker" part at the pond centre).
-- Water tiles, the fish, Bullseye and the info anchor are built here like levels 1..10.
-- Contract: Body.Hinge (pivot), Body.Bullseye (+AimPoint), Body.PondFish, Stand.Platform (+InfoPoint), MillKeep.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local tmp = RS.DummyConfig:Clone()
	tmp.Name = "DummyConfigTmp"
	tmp.Parent = RS
	local okD, Dm = pcall(require, tmp)
	tmp:Destroy()
	if not okD then error(Dm) end

	local MATS = {
		["OriginMarker"] = { 255, 0, 255, 0.0 },
		["PStone"] = { 175, 175, 180, 0.0 },
		["PStone2"] = { 145, 145, 152, 0.0 },
		["ToriiRed"] = { 225, 50, 40, 0.0 },
		["ToriiBlack"] = { 40, 35, 35, 0.0 },
		["LanternGlow"] = { 255, 220, 140, 2.0 },
		["SakTrunk"] = { 110, 70, 55, 0.0 },
		["Sakura"] = { 255, 170, 210, 0.0 },
		["Sakura2"] = { 255, 205, 230, 0.0 },
		["Moss"] = { 95, 135, 60, 0.0 },
		["Moss2"] = { 75, 110, 50, 0.0 },
		["Bark"] = { 85, 60, 40, 0.0 },
		["Stem"] = { 235, 230, 215, 0.0 },
		["SwampGlow"] = { 170, 255, 120, 2.5 },
		["SwampCap"] = { 150, 90, 200, 0.0 },
		["SnowP"] = { 245, 250, 255, 0.0 },
		["IceP"] = { 170, 225, 255, 0.0 },
		["IceP2"] = { 130, 200, 245, 0.0 },
		["Carrot"] = { 255, 140, 30, 0.0 },
		["Sandstone"] = { 225, 185, 120, 0.0 },
		["Sandstone2"] = { 200, 160, 100, 0.0 },
		["PalmTrunk"] = { 150, 110, 70, 0.0 },
		["OasisPalm"] = { 70, 180, 70, 0.0 },
		["OasisCactus"] = { 90, 170, 80, 0.0 },
		["Plank"] = { 165, 110, 65, 0.0 },
		["Plank2"] = { 135, 88, 50, 0.0 },
		["Gold"] = { 255, 205, 50, 0.6 },
		["FlagBlack"] = { 30, 30, 35, 0.0 },
		["SkullW"] = { 245, 245, 240, 0.0 },
		["BasaltP"] = { 60, 45, 45, 0.0 },
		["BasaltP2"] = { 40, 30, 30, 0.0 },
		["LavaP"] = { 255, 110, 20, 2.5 },
		["RuinStone"] = { 215, 205, 180, 0.0 },
		["RuinStone2"] = { 185, 175, 150, 0.0 },
		["RuinVine"] = { 80, 165, 70, 0.0 },
		["ForestGrass"] = { 90, 170, 70, 0.0 },
		["ForestGrass2"] = { 70, 145, 60, 0.0 },
		["MushStemW"] = { 245, 240, 225, 0.0 },
		["MushRed"] = { 230, 50, 60, 0.0 },
		["MushDot"] = { 255, 255, 255, 0.0 },
		["MushBlue"] = { 70, 160, 255, 1.0 },
		["MushPink"] = { 255, 120, 200, 1.0 },
		["ReefSand"] = { 250, 225, 170, 0.0 },
		["ReefPink"] = { 255, 100, 150, 0.0 },
		["ReefOrange"] = { 255, 160, 60, 0.0 },
		["ReefPurple"] = { 170, 90, 255, 0.0 },
		["Clam"] = { 120, 140, 200, 0.0 },
		["PearlGlow"] = { 255, 245, 250, 1.5 },
		["RuneStone"] = { 130, 135, 140, 0.0 },
		["VikWood2"] = { 110, 70, 40, 0.0 },
		["VikWood"] = { 140, 90, 55, 0.0 },
		["Horn"] = { 240, 230, 200, 0.0 },
		["ShieldBlue"] = { 50, 100, 200, 0.0 },
		["ShieldRed"] = { 210, 50, 45, 0.0 },
		["RuneGlow"] = { 110, 220, 255, 2.0 },
		["CandyWhite"] = { 255, 250, 250, 0.0 },
		["CandyRed"] = { 240, 50, 70, 0.0 },
		["CandyPink"] = { 255, 130, 200, 0.0 },
		["CandyBlue"] = { 90, 170, 255, 0.0 },
		["CandyYellow"] = { 255, 220, 70, 0.0 },
		["CandyGreen"] = { 100, 220, 120, 0.0 },
		["Moon"] = { 190, 190, 200, 0.0 },
		["Moon2"] = { 150, 150, 165, 0.0 },
		["RocketWhite"] = { 240, 240, 245, 0.0 },
		["RocketRed"] = { 230, 55, 55, 0.0 },
		["PlanetTeal"] = { 70, 210, 200, 0.0 },
		["RocketFlame"] = { 255, 170, 40, 2.5 },
		["PlanetOrange"] = { 255, 150, 70, 0.0 },
		["CyberDark"] = { 30, 30, 45, 0.0 },
		["CyberDark2"] = { 45, 45, 65, 0.0 },
		["NeonCyan"] = { 60, 255, 240, 2.5 },
		["NeonMagenta"] = { 255, 60, 220, 2.5 },
		["NeonYellow"] = { 255, 240, 60, 2.0 },
		["LairRock"] = { 70, 55, 60, 0.0 },
		["LairRock2"] = { 50, 40, 45, 0.0 },
		["DragonBone"] = { 240, 232, 210, 0.0 },
		["LairGold"] = { 255, 200, 40, 0.5 },
		["LairRuby"] = { 255, 40, 80, 1.2 },
		["LairEmerald"] = { 60, 255, 120, 1.2 },
		["CloudB"] = { 225, 238, 255, 0.0 },
		["CloudW"] = { 255, 255, 255, 0.0 },
		["Rbw0"] = { 255, 90, 90, 0.6 },
		["Rbw1"] = { 255, 170, 60, 0.6 },
		["Rbw2"] = { 255, 235, 80, 0.6 },
		["Rbw3"] = { 100, 225, 110, 0.6 },
		["Rbw4"] = { 80, 170, 255, 0.6 },
		["Rbw5"] = { 170, 100, 255, 0.6 },
		["FairyGrass"] = { 120, 210, 140, 0.0 },
		["FairyGrass2"] = { 100, 185, 125, 0.0 },
		["FairyHouse"] = { 250, 225, 190, 0.0 },
		["FairyCap"] = { 255, 150, 220, 1.0 },
		["FairyCrystal"] = { 190, 150, 255, 1.5 },
		["FairyOrb"] = { 255, 250, 180, 3.0 },
		["DoorWood"] = { 140, 90, 55, 0.0 },
		["Obsidian"] = { 35, 20, 45, 0.0 },
		["Obsidian2"] = { 55, 30, 70, 0.0 },
		["PurpleFire"] = { 180, 60, 255, 2.5 },
		["UnderSkull"] = { 220, 215, 200, 0.0 },
		["Marble"] = { 250, 250, 255, 0.0 },
		["Marble2"] = { 230, 232, 245, 0.0 },
		["TempleGold"] = { 255, 210, 70, 0.6 },
		["TempleStar"] = { 255, 245, 200, 2.5 },
		["RainbowSparkle"] = { 255, 255, 255, 2.0 },
		["Cosmos"] = { 40, 25, 110, 0.0 },
		["Cosmos2"] = { 70, 35, 150, 0.0 },
		["PortalCyan"] = { 90, 230, 255, 2.5 },
		["CosmicStar"] = { 255, 255, 235, 3.0 },
		["CosmicPlanetA"] = { 255, 160, 80, 0.0 },
		["CosmicPlanetB"] = { 120, 255, 200, 0.0 },
		["PortalPink"] = { 255, 90, 230, 2.5 },
	}


	local V, RGB = Vector3.new, Color3.fromRGB
	local G = -1.23
	local STEP = 1.5
	local STUD_TEX = "rbxassetid://138926013267839"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

	-- water colours (checker a/b), glowing water, ambient particles per level
	local WATER = {
		[11] = { RGB(80, 200, 235), RGB(60, 180, 225) },
		[12] = { RGB(70, 150, 110), RGB(55, 130, 95), fx = { tex = SPARK, c = RGB(190, 255, 120), rate = 8 } },
		[13] = { RGB(170, 225, 250), RGB(140, 205, 245), fx = { tex = SPARK, c = RGB(255, 255, 255), rate = 10 } },
		[14] = { RGB(40, 215, 215), RGB(25, 195, 205) },
		[15] = { RGB(40, 140, 200), RGB(30, 120, 180), fx = { tex = SPARK, c = RGB(255, 215, 80), rate = 6 } },
		[16] = { RGB(255, 140, 60), RGB(240, 100, 40), glow = true, fx = { tex = SMOKE, c = RGB(255, 255, 255), rate = 14, steam = true } },
		[17] = { RGB(70, 190, 175), RGB(55, 170, 160) },
		[18] = { RGB(90, 140, 230), RGB(70, 120, 215), fx = { tex = SPARK, c = RGB(160, 220, 255), rate = 10 } },
		[19] = { RGB(40, 220, 230), RGB(30, 195, 215), fx = { tex = SPARK, c = RGB(220, 255, 255), rate = 8 } },
		[20] = { RGB(40, 110, 170), RGB(30, 90, 150) },
		[21] = { RGB(255, 150, 210), RGB(240, 120, 190), fx = { tex = SPARK, c = RGB(255, 230, 250), rate = 10 } },
		[22] = { RGB(40, 30, 90), RGB(70, 40, 140), glow = true, fx = { tex = SPARK, c = RGB(255, 255, 255), rate = 14 } },
		[23] = { RGB(20, 40, 70), RGB(60, 255, 240), glow = true, fx = { tex = SPARK, c = RGB(255, 80, 230), rate = 14 } },
		[24] = { RGB(255, 170, 40), RGB(230, 120, 20), glow = true, fx = { tex = FIRE, c = RGB(255, 150, 40), rate = 14 } },
		[25] = { RGB(170, 225, 255), RGB(145, 210, 255), fx = { tex = SPARK, c = RGB(255, 255, 255), rate = 12 } },
		[26] = { RGB(150, 120, 255), RGB(255, 150, 230), glow = true, fx = { tex = SPARK, c = RGB(255, 250, 180), rate = 16 } },
		[27] = { RGB(60, 15, 90), RGB(170, 60, 255), glow = true, fx = { tex = FIRE, c = RGB(180, 70, 255), rate = 16 } },
		[28] = { RGB(220, 240, 255), RGB(255, 225, 120), glow = true, fx = { tex = SPARK, c = RGB(255, 240, 170), rate = 18 } },
		[29] = { RGB(255, 120, 160), RGB(120, 200, 255), glow = true, fx = { tex = SPARK, c = RGB(255, 255, 255), rate = 20, rainbow = true } },
		[30] = { RGB(30, 15, 80), RGB(255, 90, 230), glow = true, fx = { tex = SPARK, c = RGB(140, 230, 255), rate = 24 } },
	}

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

	local backup = SS:FindFirstChild("PondImports") or Instance.new("Folder")
	backup.Name = "PondImports"
	backup.Parent = SS
	local folder = RS.DummyLevels
	local done, missing = 0, {}

	for L = 11, 30 do
		local imp = workspace:FindFirstChild(("Pond%02d"):format(L)) or backup:FindFirstChild(("Pond%02d"):format(L))
		local model = folder:FindFirstChild(("Level%02d"):format(L))
		local def = Dm.LEVELS[L]
		if not (imp and model and def) then table.insert(missing, L) continue end
		local marker
		for _, d in ipairs(imp:GetDescendants()) do
			if d:IsA("MeshPart") and d.Name:find("OriginMarker") then marker = d end
		end
		if not marker then table.insert(missing, L .. "(no marker)") continue end
		local origin = CFrame.new(marker.Position)

		local hinge = model:FindFirstChild("Hinge", true)
		local H = hinge and hinge.CFrame or model:GetPivot()
		local attrs = model:GetAttributes()
		for _, c in ipairs(model:GetChildren()) do c:Destroy() end
		for k, v in pairs(attrs) do model:SetAttribute(k, v) end
		model:SetAttribute("Pond", true)
		model:SetAttribute("PondStyle", "Mesh" .. L)

		local RW = 5.5 + (L - 11) * 0.04
		local RR = RW + 1.35
		local C = V(0, G, -4.0 + RR + 0.3)
		local function at(x, y, z) return H * CFrame.new(C.X + x, y, C.Z + z) end
		local body = Instance.new("Model"); body.Name = "Body"; body.Parent = model
		local stand = Instance.new("Model"); stand.Name = "Stand"; stand.Parent = model
		local h = part(body, "Hinge", V(0.2, 0.2, 0.2), H, RGB(200, 200, 200), { Transparency = 1 })
		body.PrimaryPart = h

		-- water (studded checker, like the sea)
		local W = WATER[L] or WATER[11]
		local n = math.ceil(RW / STEP)
		for ix = -n, n do
			for iz = -n, n do
				local x, z = ix * STEP, iz * STEP
				if math.sqrt(x * x + z * z) <= RW then
					local checker = (ix + iz) % 2 == 0
					local w = part(stand, "Water", V(STEP, 0.4, STEP), at(x, G + 0.2, z), checker and W[1] or W[2])
					if W.glow and checker then w.Material = Enum.Material.Neon w.Transparency = 0.12 end
				end
			end
		end

		-- the Blender decor: same layout as in Blender (its +Y = the back of the pond)
		local decor = Instance.new("Model"); decor.Name = "Decor"; decor.Parent = stand
		for _, p in ipairs(imp:GetDescendants()) do
			if p:IsA("MeshPart") and p ~= marker then
				local c = p:Clone()
				for _, k in ipairs(c:GetChildren()) do k:Destroy() end
				c.CFrame = H * CFrame.new(C) * origin:ToObjectSpace(p.CFrame)
				local mt = MATS[p.Name] or MATS[(p.Name:gsub("%.%d+$", ""))]
				c.Color = mt and RGB(mt[1], mt[2], mt[3]) or RGB(200, 200, 200)
				local glow = mt and mt[4] or 0
				c.Material = glow >= 1 and Enum.Material.Neon or Enum.Material.SmoothPlastic
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
				c.TextureID = ""
				c:SetAttribute("MillKeep", true)
				if glow < 1 then
					for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
						local t = Instance.new("Texture")
						t.Name = "Studs"
						t.Texture = STUD_TEX
						t.Face = face
						t.StudsPerTileU, t.StudsPerTileV = 1, 1
						t.Transparency = 0.6
						t.Parent = c
					end
				end
				c.Parent = decor
			end
		end

		-- ambient particles over the water
		if W.fx then
			local a = part(stand, "Ambient", V(RW * 1.6, 0.2, RW * 1.6), at(0, G + 0.6, 0), RGB(255, 255, 255), { Transparency = 1 })
			local e = Instance.new("ParticleEmitter")
			e.Texture = W.fx.tex
			e.Color = W.fx.rainbow and ColorSequence.new({
				ColorSequenceKeypoint.new(0, RGB(255, 90, 90)), ColorSequenceKeypoint.new(0.33, RGB(255, 230, 80)),
				ColorSequenceKeypoint.new(0.66, RGB(90, 230, 120)), ColorSequenceKeypoint.new(1, RGB(120, 150, 255)),
			}) or ColorSequence.new(W.fx.c)
			e.Rate = W.fx.rate
			e.LightEmission = W.fx.steam and 0.3 or 1
			e.LightInfluence = 0
			e.Lifetime = NumberRange.new(1.2, 2.4)
			e.Speed = NumberRange.new(W.fx.steam and 1.5 or 0.6, W.fx.steam and 3 or 1.6)
			e.SpreadAngle = Vector2.new(20, 20)
			e.EmissionDirection = Enum.NormalId.Top
			e.Size = W.fx.steam and NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
				or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, W.fx.steam and 0.6 or 0.1), NumberSequenceKeypoint.new(1, 1) })
			e.Parent = a
			if W.glow then
				local pl = Instance.new("PointLight"); pl.Color = W[2]; pl.Range = 16; pl.Brightness = 1.5; pl.Parent = a
			end
		end

		-- the level's fish
		local fish = Instance.new("Model"); fish.Name = "PondFish"; fish.Parent = body
		local col = def.color or RGB(255, 170, 60)
		local FS = 1.5 + (L - 10) * 0.02
		local F = at(RW * 0.55, G + 0.6, 0)
		local smooth = { TopSurface = Enum.SurfaceType.Smooth }
		local fb = part(fish, "FishBody", V(1.6, 0.8, 0.6) * FS, F, col, smooth)
		part(fish, "Belly", V(1.2, 0.3, 0.62) * FS, F * CFrame.new(0.05, -0.3 * FS, 0), col:Lerp(Color3.new(1, 1, 1), 0.55), smooth)
		part(fish, "Tail", V(0.2, 0.8, 0.7) * FS, F * CFrame.new(-0.95 * FS, 0, 0) * CFrame.Angles(math.rad(45), 0, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), smooth)
		part(fish, "Dorsal", V(0.7, 0.35, 0.12) * FS, F * CFrame.new(0, 0.5 * FS, 0), col:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth, Material = Enum.Material.Neon })
		for _, s in ipairs({ -1, 1 }) do
			part(fish, "Eye", V(0.28, 0.28, 0.1) * FS, F * CFrame.new(0.5 * FS, 0.12 * FS, s * 0.31 * FS), Color3.new(1, 1, 1), smooth)
			part(fish, "Pupil", V(0.14, 0.14, 0.1) * FS, F * CFrame.new(0.55 * FS, 0.12 * FS, s * 0.34 * FS), RGB(20, 20, 25), smooth)
		end
		fish.PrimaryPart = fb

		local bull = part(body, "Bullseye", V(0.4, 0.1, 0.4), at(0, G + 0.45, 0), Color3.new(1, 1, 1), { Transparency = 1 })
		local aim = Instance.new("Attachment"); aim.Name = "AimPoint"; aim.Parent = bull
		local plat = part(stand, "Platform", V(1, 0.2, 1), at(0, G + 0.1, RR), RGB(200, 200, 200), { Transparency = 1 })
		local info = Instance.new("Attachment"); info.Name = "InfoPoint"; info.Position = V(0, 10, 0); info.Parent = plat
		model.PrimaryPart = nil
		model.WorldPivot = H
		if imp.Parent == workspace then imp.Parent = backup end
		done += 1
	end

	-- refresh the ponds already standing in the world
	local placed = 0
	for _, mill in ipairs(workspace.GameWorld.Treadmills:GetChildren()) do
		local cur = mill:FindFirstChild("TargetDummy")
		local hinge = cur and cur:FindFirstChild("Hinge", true)
		local lvl = cur and math.clamp(tonumber(cur:GetAttribute("Level")) or 1, 1, #Dm.LEVELS)
		if hinge and lvl and lvl >= 11 then
			local new = folder:FindFirstChild(("Level%02d"):format(lvl)):Clone()
			for k, v in pairs(cur:GetAttributes()) do new:SetAttribute(k, v) end
			new.Name = "TargetDummy"
			new:PivotTo(hinge.CFrame)
			cur:Destroy()
			new.Parent = mill
			placed += 1
		end
	end
	log("missing:", table.concat(missing, ", "))
	return ("pond levels built: %d, placed refreshed: %d"):format(done, placed)
end
]]
	local m = Instance.new("ModuleScript")
	m.Source = src
	m.Parent = workspace
	local ok, err = pcall(require, m)
	m:Destroy()
	return ok and (type(err) == 'function' and 'compiles' or 'odd') or ('ERR ' .. tostring(err))
end
