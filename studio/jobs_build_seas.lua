-- Turns the 20 walking strips into themed seas (terrain water + sea floor + props).
-- Safe to re-run: props live in <Zone>/Sea and the floor is only lowered once.
return function(log)
	local Z0, BASE, STEP = -108, 200, 20
	local function len(n) return BASE + (n - 1) * STEP end
	local function bounds(n)
		local top = Z0
		for i = 1, n - 1 do top -= len(i) end
		return top, top - len(n)
	end
	local DEPTH = 7 -- water depth below the old ground
	local X0, X1 = 1421, 1579

	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(40, 150, 175)
	terrain.WaterTransparency = 0.8
	terrain.WaterReflectance = 0.35
	terrain.WaterWaveSize = 0.15
	terrain.WaterWaveSpeed = 12

	local rng = Random.new(1234)
	local V = Vector3.new
	local RGB = Color3.fromRGB
	local M = Enum.Material

	local function part(parent, shape, size, cf, color, mat, extra)
		local p = Instance.new("Part")
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or M.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		if extra then for k, v in pairs(extra) do p[k] = v end end
		p.Parent = parent
		return p
	end
	local UPCYL = CFrame.Angles(0, 0, math.rad(90))

	-- props: (parent, pos on water surface, surfaceY, floorY, theme)
	local P = {}
	function P.rock(m, at, sy, fy, th)
		local s = rng:NextNumber(4, 9)
		part(m, Enum.PartType.Ball, V(s * 1.3, s, s), CFrame.new(at.X, sy - s * 0.25, at.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), th.rock or RGB(120, 120, 128), th.rockMat or M.Slate)
		if rng:NextNumber() < 0.6 then
			local s2 = s * 0.55
			part(m, Enum.PartType.Ball, V(s2, s2, s2), CFrame.new(at.X + s * 0.6, sy - s2 * 0.3, at.Z + s * 0.3), (th.rock or RGB(120, 120, 128)):Lerp(Color3.new(1, 1, 1), 0.08), th.rockMat or M.Slate)
		end
	end
	function P.lily(m, at, sy)
		local d = rng:NextNumber(3, 5)
		part(m, Enum.PartType.Cylinder, V(0.25, d, d), CFrame.new(at.X, sy + 0.05, at.Z) * UPCYL, RGB(70, 170, 70), M.SmoothPlastic)
		if rng:NextNumber() < 0.5 then
			part(m, Enum.PartType.Ball, V(1, 0.8, 1), CFrame.new(at.X + 0.6, sy + 0.5, at.Z), RGB(255, 150, 200), M.SmoothPlastic)
		end
	end
	function P.reed(m, at, sy, fy)
		for i = 1, 4 do
			local h = rng:NextNumber(5, 9)
			local x, z = at.X + rng:NextNumber(-1.5, 1.5), at.Z + rng:NextNumber(-1.5, 1.5)
			part(m, Enum.PartType.Cylinder, V(h + (sy - fy), 0.3, 0.3), CFrame.new(x, fy + (h + (sy - fy)) / 2, z) * UPCYL * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, 0), RGB(110, 150, 60), M.Grass)
			part(m, Enum.PartType.Cylinder, V(1.4, 0.5, 0.5), CFrame.new(x, sy + h - 0.6, z) * UPCYL, RGB(120, 80, 45), M.Fabric)
		end
	end
	function P.log(m, at, sy)
		local l = rng:NextNumber(7, 12)
		part(m, Enum.PartType.Cylinder, V(l, 1.6, 1.6), CFrame.new(at.X, sy + 0.1, at.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), RGB(115, 80, 50), M.Wood)
	end
	function P.coral(m, at, sy, fy)
		local cols = { RGB(255, 110, 140), RGB(255, 170, 60), RGB(170, 90, 255), RGB(80, 220, 200) }
		for i = 1, 5 do
			local h = rng:NextNumber(2, (sy - fy) + 1.5)
			local c = cols[rng:NextInteger(1, #cols)]
			local x, z = at.X + rng:NextNumber(-2.5, 2.5), at.Z + rng:NextNumber(-2.5, 2.5)
			part(m, Enum.PartType.Cylinder, V(h, 0.7, 0.7), CFrame.new(x, fy + h / 2, z) * UPCYL, c, M.SmoothPlastic)
			part(m, Enum.PartType.Ball, V(1.4, 1.4, 1.4), CFrame.new(x, fy + h, z), c, M.SmoothPlastic)
		end
	end
	function P.island(m, at, sy, fy)
		local r = rng:NextNumber(9, 14)
		part(m, Enum.PartType.Ball, V(r, r * 0.45, r), CFrame.new(at.X, sy - r * 0.08, at.Z), RGB(240, 220, 160), M.Sand)
		local h = rng:NextNumber(7, 10)
		local top = V(at.X + 1.2, sy + h, at.Z)
		part(m, Enum.PartType.Cylinder, V(h, 0.8, 0.8), CFrame.new(V(at.X + 0.6, sy + h / 2, at.Z)) * UPCYL * CFrame.Angles(0.1, 0, 0), RGB(150, 110, 70), M.Wood)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			part(m, Enum.PartType.Block, V(5, 0.25, 1.4), CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.new(2.2, -0.6, 0) * CFrame.Angles(0, 0, -0.35), RGB(60, 170, 70), M.Grass)
		end
	end
	function P.iceberg(m, at, sy)
		local s = rng:NextNumber(6, 12)
		part(m, Enum.PartType.Block, V(s, s * 0.9, s * 0.8), CFrame.new(at.X, sy + s * 0.15, at.Z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), RGB(220, 240, 255), M.Ice)
		part(m, Enum.PartType.Wedge, V(s * 0.5, s * 0.6, s * 0.5), CFrame.new(at.X + s * 0.2, sy + s * 0.7, at.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), RGB(235, 248, 255), M.Ice)
	end
	function P.bone(m, at, sy)
		local l = rng:NextNumber(6, 10)
		part(m, Enum.PartType.Cylinder, V(l, 0.9, 0.9), CFrame.new(at.X, sy + 0.2, at.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.4), RGB(240, 232, 210), M.SmoothPlastic)
		for _, s in ipairs({ -1, 1 }) do
			part(m, Enum.PartType.Ball, V(1.8, 1.8, 1.8), CFrame.new(at.X, sy + 0.2, at.Z) * CFrame.Angles(0, 0, 0.4) * CFrame.new(s * l / 2, 0, 0), RGB(240, 232, 210), M.SmoothPlastic)
		end
	end
	function P.pillar(m, at, sy, fy)
		local h = rng:NextNumber(4, 10) + (sy - fy)
		part(m, Enum.PartType.Cylinder, V(h, 3, 3), CFrame.new(at.X, fy + h / 2, at.Z) * UPCYL * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, 0), RGB(214, 190, 140), M.Sandstone)
		part(m, Enum.PartType.Block, V(4, 1, 4), CFrame.new(at.X, fy + h + 0.3, at.Z), RGB(200, 176, 128), M.Sandstone)
	end
	function P.crystal(m, at, sy, fy, th)
		local cols = th.crystals or { RGB(120, 220, 255), RGB(200, 120, 255) }
		for i = 1, 3 do
			local h = rng:NextNumber(4, 9) + (sy - fy)
			local c = cols[rng:NextInteger(1, #cols)]
			part(m, Enum.PartType.Block, V(1.6, h, 1.6), CFrame.new(at.X + rng:NextNumber(-2, 2), fy + h / 2, at.Z + rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, 6), rng:NextNumber(-0.35, 0.35)), c, M.Neon, { Transparency = 0.15 })
		end
	end
	function P.mushroom(m, at, sy, fy)
		local h = rng:NextNumber(3, 6) + (sy - fy)
		local cap = ({ RGB(255, 90, 200), RGB(120, 230, 255), RGB(190, 120, 255) })[rng:NextInteger(1, 3)]
		part(m, Enum.PartType.Cylinder, V(h, 1, 1), CFrame.new(at.X, fy + h / 2, at.Z) * UPCYL, RGB(245, 235, 220), M.SmoothPlastic)
		part(m, Enum.PartType.Ball, V(4.5, 2, 4.5), CFrame.new(at.X, fy + h, at.Z), cap, M.Neon)
	end
	function P.lava(m, at, sy)
		local s = rng:NextNumber(4, 8)
		part(m, Enum.PartType.Ball, V(s * 1.3, s, s), CFrame.new(at.X, sy - s * 0.2, at.Z), RGB(45, 35, 35), M.Basalt)
		part(m, Enum.PartType.Ball, V(s * 0.6, s * 0.4, s * 0.6), CFrame.new(at.X, sy + s * 0.25, at.Z), RGB(255, 110, 20), M.Neon)
	end
	function P.cloud(m, at, sy)
		local y = sy + rng:NextNumber(1, 4)
		for i = 1, 4 do
			local s = rng:NextNumber(3, 6)
			part(m, Enum.PartType.Ball, V(s, s * 0.8, s), CFrame.new(at.X + rng:NextNumber(-3, 3), y + rng:NextNumber(-0.5, 0.8), at.Z + rng:NextNumber(-3, 3)), RGB(255, 255, 255), M.SmoothPlastic)
		end
	end
	function P.gear(m, at, sy)
		local d = rng:NextNumber(7, 11)
		local cf = CFrame.new(at.X, sy + d * 0.15, at.Z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		part(m, Enum.PartType.Cylinder, V(1.5, d, d), cf, RGB(150, 155, 165), M.DiamondPlate)
		for i = 1, 8 do
			part(m, Enum.PartType.Block, V(1.5, 1.6, 1.4), cf * CFrame.Angles(i / 8 * math.pi * 2, 0, 0) * CFrame.new(0, d / 2 + 0.4, 0), RGB(130, 135, 145), M.Metal)
		end
		part(m, Enum.PartType.Cylinder, V(1.7, d * 0.3, d * 0.3), cf, RGB(255, 190, 40), M.Metal)
	end
	function P.asteroid(m, at, sy)
		local s = rng:NextNumber(4, 9)
		local y = sy + rng:NextNumber(1, 6)
		part(m, Enum.PartType.Ball, V(s, s * 0.85, s), CFrame.new(at.X, y, at.Z), RGB(110, 100, 95), M.Slate)
		part(m, Enum.PartType.Ball, V(s * 0.3, s * 0.3, s * 0.3), CFrame.new(at.X + s * 0.35, y + s * 0.2, at.Z + s * 0.3), RGB(80, 72, 70), M.Slate)
	end
	function P.star(m, at, sy, fy)
		for i = 1, 6 do
			part(m, Enum.PartType.Ball, V(0.6, 0.6, 0.6), CFrame.new(at.X + rng:NextNumber(-6, 6), fy + 0.4, at.Z + rng:NextNumber(-6, 6)), RGB(255, 255, 230), M.Neon)
		end
	end
	function P.voidshard(m, at, sy, fy)
		for i = 1, 3 do
			local h = rng:NextNumber(5, 11) + (sy - fy)
			part(m, Enum.PartType.Wedge, V(1.8, h, 2.4), CFrame.new(at.X + rng:NextNumber(-2, 2), fy + h / 2, at.Z + rng:NextNumber(-2, 2)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), ({ RGB(150, 60, 255), RGB(60, 20, 90) })[rng:NextInteger(1, 2)], M.Neon)
		end
	end

	local THEMES = {
		{ name = "Ranch",        floor = RGB(214, 190, 140), mat = M.Sand,     props = { lily = 3, rock = 1, reed = 2 } },
		{ name = "Forest",       floor = RGB(110, 120, 70),  mat = M.Mud,      props = { log = 2, lily = 2, reed = 2, rock = 1 } },
		{ name = "Mountains",    floor = RGB(120, 125, 130), mat = M.Slate,    props = { rock = 4 }, rock = RGB(140, 140, 150) },
		{ name = "Wetlands",     floor = RGB(80, 95, 55),    mat = M.Mud,      props = { reed = 4, lily = 3, log = 1 } },
		{ name = "Savanna",      floor = RGB(200, 160, 90),  mat = M.Sand,     props = { rock = 3, reed = 1 }, rock = RGB(170, 130, 90) },
		{ name = "DesertOasis",  floor = RGB(235, 205, 140), mat = M.Sand,     props = { island = 1, rock = 2 }, rock = RGB(210, 170, 110), rockMat = M.Sandstone },
		{ name = "TropicalIslands", floor = RGB(250, 235, 190), mat = M.Sand,  props = { island = 2, coral = 3 } },
		{ name = "Jungle",       floor = RGB(70, 90, 50),    mat = M.Mud,      props = { log = 2, lily = 3, reed = 2 } },
		{ name = "Ocean",        floor = RGB(40, 70, 120),   mat = M.Slate,    props = { coral = 4, rock = 1 }, rock = RGB(60, 80, 110) },
		{ name = "IceRealm",     floor = RGB(190, 225, 245), mat = M.Ice,      props = { iceberg = 4 } },
		{ name = "PrehistoricMammals", floor = RGB(130, 100, 70), mat = M.Ground, props = { bone = 2, rock = 2 } },
		{ name = "PrehistoricReptiles", floor = RGB(90, 80, 60), mat = M.Ground, props = { bone = 2, reed = 2, rock = 1 } },
		{ name = "EnchantedForest", floor = RGB(120, 70, 160), mat = M.Glass,  props = { mushroom = 4, lily = 1 } },
		{ name = "AncientRuins", floor = RGB(200, 175, 125), mat = M.Sandstone, props = { pillar = 4, rock = 1 }, rock = RGB(190, 165, 115), rockMat = M.Sandstone },
		{ name = "CrystalCaves", floor = RGB(60, 50, 110),   mat = M.Glass,    props = { crystal = 5 } },
		{ name = "Volcano",      floor = RGB(255, 90, 20),   mat = M.Neon,     props = { lava = 5 } },
		{ name = "SkyKingdom",   floor = RGB(170, 220, 255), mat = M.SmoothPlastic, props = { cloud = 5 } },
		{ name = "MechanicalFactory", floor = RGB(90, 95, 105), mat = M.DiamondPlate, props = { gear = 4 } },
		{ name = "Space",        floor = RGB(15, 15, 35),    mat = M.SmoothPlastic, props = { asteroid = 3, star = 4 } },
		{ name = "Void",         floor = RGB(35, 10, 55),    mat = M.Neon,     props = { voidshard = 4, star = 2 }, crystals = { RGB(150, 60, 255) } },
	}

	local zones = workspace.GameWorld.Zones
	local function folderOf(n)
		for _, z in ipairs(zones:GetChildren()) do
			if z.Name:match("^Zone" .. n .. "_") then return z end
		end
	end

	local totalProps = 0
	for n = 1, 20 do
		local f = folderOf(n)
		local th = THEMES[n]
		if not f then log("no folder", n) continue end
		local top, bot = bounds(n)
		local cr = f:FindFirstChild("Crossings")
		local gy = 0
		for _, c in ipairs(cr and cr:GetChildren() or {}) do
			if c:GetAttribute("GroundY") then gy = c:GetAttribute("GroundY") break end
		end
		local surface = gy - 1
		local floorTop = gy - DEPTH
		f:SetAttribute("WaterY", surface)
		f:SetAttribute("SeaTheme", th.name)

		-- sea floor: lower + restyle the strip's floor once
		local fl = f:FindFirstChild("Floor")
		if fl and not fl:GetAttribute("Lowered") then
			for _, p in ipairs(fl:GetDescendants()) do
				if p:IsA("BasePart") then p.CFrame = p.CFrame - V(0, DEPTH, 0) end
			end
			fl:SetAttribute("Lowered", true)
		end
		for _, p in ipairs(fl and fl:GetDescendants() or {}) do
			if p:IsA("BasePart") then
				p.Color = th.floor
				p.Material = th.mat
				p.CanCollide = true
			end
		end

		-- water
		local zlen = top - bot
		terrain:FillBlock(CFrame.new((X0 + X1) / 2, (floorTop + surface) / 2, (top + bot) / 2), V(X1 - X0, surface - floorTop, zlen), M.Water)

		-- props
		local sea = f:FindFirstChild("Sea")
		if sea then sea:Destroy() end
		sea = Instance.new("Model")
		sea.Name = "Sea"
		sea.Parent = f
		local kinds = {}
		for k, w in pairs(th.props) do for _ = 1, w do table.insert(kinds, k) end end
		table.sort(kinds)
		local count = math.floor(zlen / 9)
		for i = 1, count do
			local side = rng:NextNumber()
			local x
			if side < 0.42 then x = rng:NextNumber(X0 + 4, 1452)
			elseif side < 0.84 then x = rng:NextNumber(1548, X1 - 4)
			else x = rng:NextNumber(1462, 1538) end
			local z = rng:NextNumber(bot + 6, top - 6)
			local k = kinds[rng:NextInteger(1, #kinds)]
			local ok, err = pcall(P[k], sea, V(x, surface, z), surface, floorTop, th)
			if not ok then log("prop error", n, k, err) end
			totalProps += 1
		end
		log(("zone %d %s surface %.0f len %d props %d"):format(n, th.name, surface, zlen, count))
	end

	-- waterfalls where the floor steps down
	local falls = workspace.GameWorld:FindFirstChild("Waterfalls")
	if falls then falls:Destroy() end
	falls = Instance.new("Model")
	falls.Name = "Waterfalls"
	falls.Parent = workspace.GameWorld
	local prevY
	for n = 1, 20 do
		local f = folderOf(n)
		local y = f and f:GetAttribute("WaterY")
		if prevY and y and y < prevY - 0.5 then
			local top = bounds(n)
			local h = prevY - y
			local sheet = part(falls, Enum.PartType.Block, V(X1 - X0, h, 0.6), CFrame.new((X0 + X1) / 2, y + h / 2, top), RGB(200, 235, 255), M.Glass, { Transparency = 0.35 })
			sheet.Name = "Fall" .. n
			local foam = part(falls, Enum.PartType.Block, V(X1 - X0, 1, 5), CFrame.new((X0 + X1) / 2, y + 0.2, top - 2.5), RGB(255, 255, 255), M.SmoothPlastic, { Transparency = 0.15 })
			foam.Name = "Foam" .. n
			local fx = Instance.new("ParticleEmitter")
			fx.Texture = "rbxasset://textures/particles/smoke_main.dds"
			fx.Color = ColorSequence.new(Color3.new(1, 1, 1))
			fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 6) })
			fx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
			fx.Lifetime = NumberRange.new(0.8, 1.4)
			fx.Speed = NumberRange.new(2, 5)
			fx.SpreadAngle = Vector2.new(40, 40)
			fx.Rate = 25
			fx.Parent = foam
		end
		if y then prevY = y end
	end
	return "seas built, props: " .. totalProps
end
