-- Fishing-themed props along the sea banks (studded, blocky, low part count) + a lighthouse at the
-- start of the sea. Everything lives in GameWorld.FishDecor and is rebuilt on every run.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local tmp = RS.GameConfig:Clone()
	tmp.Name = "GameConfigTmp2"
	tmp.Parent = RS
	local okC, Cfg = pcall(require, tmp)
	tmp:Destroy()
	if not okC then error(Cfg) end
	local gw = workspace.GameWorld
	local V, RGB = Vector3.new, Color3.fromRGB
	local rng = Random.new(77)
	local old = gw:FindFirstChild("FishDecor")
	if old then old:Destroy() end
	local root = Instance.new("Model")
	root.Name = "FishDecor"
	root.Parent = gw

	local WOOD, WOOD2, DARK = RGB(160, 105, 60), RGB(130, 82, 45), RGB(95, 60, 35)
	local RED, WHITE, YELLOW = RGB(235, 60, 55), RGB(250, 250, 250), RGB(255, 210, 60)

	local function part(parent, size, cf, colour, props)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		if props then for k, v in pairs(props) do p[k] = v end end
		p.Parent = parent
		return p
	end
	local function model(name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = root
		return m
	end
	local CYL_UP = CFrame.Angles(0, 0, math.rad(90))

	local P = {}
	-- base: CFrame on the ground, facing the water along -X/+X handled by the caller via yaw
	function P.crates(at)
		local m = model("FishCrates")
		local n = rng:NextInteger(2, 3)
		for i = 1, n do
			local s = 2.4
			local off = i == 3 and V(0.6, s, 0.4) or V((i - 1.5) * 2.6, 0, rng:NextNumber(-0.3, 0.3))
			local cf = at * CFrame.new(off + V(0, s / 2, 0)) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0)
			part(m, V(s, s, s), cf, i % 2 == 0 and WOOD or WOOD2)
			part(m, V(s + 0.05, 0.3, s + 0.05), cf * CFrame.new(0, 0.5, 0), DARK)
			if i == 1 then
				-- fish sticking out of the top
				for k = 1, 3 do
					local fc = ({ RGB(80, 170, 240), RGB(255, 150, 60), RGB(120, 210, 120) })[k]
					part(m, V(1.2, 0.5, 0.45), cf * CFrame.new((k - 2) * 0.6, s / 2 + 0.1, 0) * CFrame.Angles(0, 0, math.rad(60 + k * 10)), fc, { TopSurface = Enum.SurfaceType.Smooth })
				end
			end
		end
	end
	function P.barrels(at)
		local m = model("Barrels")
		for i = 1, rng:NextInteger(1, 3) do
			local cf = at * CFrame.new((i - 2) * 2.2, 1.4, rng:NextNumber(-0.8, 0.8))
			part(m, V(2.8, 2, 2), cf * CYL_UP, WOOD, { Shape = Enum.PartType.Cylinder })
			part(m, V(0.3, 2.1, 2.1), cf * CFrame.new(0, 0.8, 0) * CYL_UP, DARK, { Shape = Enum.PartType.Cylinder })
			part(m, V(0.3, 2.1, 2.1), cf * CFrame.new(0, -0.8, 0) * CYL_UP, DARK, { Shape = Enum.PartType.Cylinder })
		end
	end
	function P.lifering(at)
		local m = model("LifeRingPost")
		part(m, V(0.9, 5, 0.9), at * CFrame.new(0, 2.5, 0), WOOD)
		local c = at * CFrame.new(0, 3.4, 0.6)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			part(m, V(0.55, 0.9, 0.4), c * CFrame.Angles(0, 0, a) * CFrame.new(0, 1, 0), k % 2 == 0 and RED or WHITE, { TopSurface = Enum.SurfaceType.Smooth })
		end
	end
	function P.lantern(at)
		local m = model("Lantern")
		part(m, V(0.7, 6, 0.7), at * CFrame.new(0, 3, 0), DARK)
		part(m, V(1.6, 0.3, 0.3), at * CFrame.new(0.5, 5.9, 0), DARK)
		part(m, V(0.9, 1.1, 0.9), at * CFrame.new(1.1, 5.2, 0), YELLOW, { Material = Enum.Material.Neon })
		part(m, V(1.1, 0.25, 1.1), at * CFrame.new(1.1, 5.85, 0), DARK)
	end
	function P.dryrack(at)
		local m = model("FishDryingRack")
		for _, x in ipairs({ -2, 2 }) do part(m, V(0.6, 4.4, 0.6), at * CFrame.new(x, 2.2, 0), WOOD2) end
		part(m, V(4.8, 0.4, 0.4), at * CFrame.new(0, 4.3, 0), WOOD)
		for k = 1, 3 do
			local fc = ({ RGB(90, 160, 220), RGB(230, 130, 70), RGB(200, 200, 90) })[k]
			local x = (k - 2) * 1.3
			part(m, V(0.12, 0.8, 0.12), at * CFrame.new(x, 3.8, 0), RGB(230, 230, 230))
			part(m, V(0.5, 1.3, 0.35), at * CFrame.new(x, 2.9, 0), fc, { TopSurface = Enum.SurfaceType.Smooth })
			part(m, V(0.7, 0.4, 0.2), at * CFrame.new(x, 2.15, 0), fc:Lerp(Color3.new(0, 0, 0), 0.2), { TopSurface = Enum.SurfaceType.Smooth })
		end
	end
	function P.rods(at)
		-- a little fishing spot: stool, bucket and a rod stuck in a holder
		local m = model("FishingSpot")
		part(m, V(1.6, 1.2, 1.6), at * CFrame.new(0, 0.6, 0), WOOD)
		part(m, V(1.2, 1.2, 1.2), at * CFrame.new(1.8, 0.6, 0.6) * CYL_UP, RGB(120, 140, 160), { Shape = Enum.PartType.Cylinder })
		part(m, V(0.2, 1.1, 1.1), at * CFrame.new(1.8, 1.2, 0.6) * CYL_UP, RGB(60, 120, 200), { Shape = Enum.PartType.Cylinder })
		part(m, V(0.25, 7, 0.25), at * CFrame.new(-1.4, 3.2, 0) * CFrame.Angles(0, 0, math.rad(-30)), WOOD2)
		part(m, V(0.5, 0.5, 0.5), at * CFrame.new(-1.0, 1.0, 0), RGB(80, 80, 90))
	end
	function P.boat(at)
		-- rowboat floating at the bank (at = on the water surface)
		local m = model("Rowboat")
		local hull = RGB(rng:NextInteger(0, 1) == 1 and 70 or 235, 140, 210):Lerp(WOOD, 0.4)
		part(m, V(6, 0.5, 2.6), at * CFrame.new(0, 0.1, 0), WOOD2)
		for _, s in ipairs({ -1, 1 }) do
			part(m, V(6, 1.1, 0.35), at * CFrame.new(0, 0.85, s * 1.3), hull)
			part(m, V(6.1, 0.25, 0.45), at * CFrame.new(0, 1.45, s * 1.3), WHITE)
		end
		part(m, V(0.35, 1.1, 2.6), at * CFrame.new(-3, 0.85, 0), hull)
		part(m, V(1.4, 1.1, 1.4), at * CFrame.new(3.2, 0.85, 0) * CFrame.Angles(0, math.rad(45), 0), hull)
		part(m, V(0.6, 0.25, 2.4), at * CFrame.new(0.4, 1.0, 0), WOOD)
		part(m, V(4.5, 0.2, 0.25), at * CFrame.new(0.4, 1.3, 1.6) * CFrame.Angles(0, math.rad(15), math.rad(-10)), WOOD)
	end
	function P.buoy(at)
		local m = model("Buoy")
		part(m, V(1.6, 2.2, 2.2), at * CFrame.new(0, 0.4, 0) * CYL_UP, RED, { Shape = Enum.PartType.Cylinder })
		part(m, V(0.5, 2.25, 2.25), at * CFrame.new(0, 0.9, 0) * CYL_UP, WHITE, { Shape = Enum.PartType.Cylinder })
		part(m, V(0.4, 1.6, 0.4), at * CFrame.new(0, 2, 0), DARK)
		part(m, V(0.6, 0.6, 0.6), at * CFrame.new(0, 3, 0), YELLOW, { Material = Enum.Material.Neon })
	end

	local function lighthouse(base)
		local m = model("Lighthouse")
		local y = 0
		local w = 7
		for k = 1, 6 do
			local h = 4.5
			part(m, V(w, h, w), base * CFrame.new(0, y + h / 2, 0), k % 2 == 1 and RED or WHITE)
			y += h
			w -= 0.5
		end
		part(m, V(w + 2, 0.6, w + 2), base * CFrame.new(0, y + 0.3, 0), DARK)
		part(m, V(w - 1, 3, w - 1), base * CFrame.new(0, y + 2.1, 0), YELLOW, { Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Color = YELLOW
		light.Range = 30
		light.Brightness = 2
		light.Parent = m:GetChildren()[#m:GetChildren()]
		part(m, V(w + 1, 0.5, w + 1), base * CFrame.new(0, y + 3.85, 0), DARK)
		for k = 1, 3 do
			local s = w + 1 - k * 2
			part(m, V(s, 1, s), base * CFrame.new(0, y + 3.6 + k, 0), RED)
		end
		part(m, V(1.6, 2.6, 0.3), base * CFrame.new(0, 1.3, -w / 2 - 1.1), DARK)
	end

	-- is there room? (ignore the sea itself and the floor)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { root }
	for _, z in ipairs(gw.Zones:GetChildren()) do
		local s = z:FindFirstChild("StudSea")
		if s then table.insert(ignore, s) end
		local f = z:FindFirstChild("Floor")
		if f then table.insert(ignore, f) end
	end
	params.FilterDescendantsInstances = ignore
	local function free(pos, size)
		return #workspace:GetPartBoundsInBox(CFrame.new(pos), size, params) == 0
	end

	local BANK_PROPS = { "crates", "barrels", "lifering", "lantern", "dryrack", "rods" }
	local NO_WATER = { Volcano = true, Space = true, Void = true, SkyKingdom = true }
	local placed, skipped = 0, 0
	local zones = gw.Zones
	local function folderOf(n)
		for _, z in ipairs(zones:GetChildren()) do
			if tonumber(z.Name:match("^Zone(%d+)_")) == n then return z end
		end
	end
	for n = 1, Cfg.ZONES do
		local f = folderOf(n)
		if not f then continue end
		local gy = f:GetAttribute("GroundY") or 0
		local water = f:GetAttribute("WaterY") or gy - 0.3
		local theme = f:GetAttribute("SeaTheme") or ""
		local top, bot = Cfg.bounds(n)
		local bankTop = gy + 0.6
		for _, side in ipairs({ -1, 1 }) do
			local z = top - rng:NextNumber(8, 16)
			while z > bot + 10 do
				local x = 1500 + side * rng:NextNumber(62, 72)
				local pos = V(x, bankTop, z)
				if free(pos + V(0, 3, 0), V(6, 5, 6)) then
					local kind = BANK_PROPS[rng:NextInteger(1, #BANK_PROPS)]
					local yaw = side < 0 and 0 or math.pi
					P[kind](CFrame.new(pos) * CFrame.Angles(0, yaw + rng:NextNumber(-0.3, 0.3), 0))
					placed += 1
				else
					skipped += 1
				end
				z -= rng:NextNumber(26, 40)
			end
			-- one rowboat per side per zone, tied to the bank
			if not NO_WATER[theme] then
				local bz = rng:NextNumber(bot + 20, top - 20)
				P.boat(CFrame.new(1500 + side * 48, water, bz) * CFrame.Angles(0, math.rad(90) + rng:NextNumber(-0.2, 0.2), 0))
				-- buoys line the safe lane
				local by = top - 30
				while by > bot + 20 do
					P.buoy(CFrame.new(1500 + side * 38, water - 0.2, by))
					by -= 55
				end
				placed += 1
			end
		end
	end
	-- lighthouse on the left bank where the sea starts
	local f1 = folderOf(1)
	local gy1 = f1 and f1:GetAttribute("GroundY") or 0
	lighthouse(CFrame.new(1433, gy1 + 0.6, -134))
	return ("fish decor: %d props placed, %d spots skipped (busy)"):format(placed, skipped)
end
