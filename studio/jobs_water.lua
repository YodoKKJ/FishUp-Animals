-- Stylised "studs" sea for every zone: checker water tiles, grass banks on both sides with a
-- sandy rim, and studded waterfalls where the sea steps down. Safe to re-run.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local tmp = RS.GameConfig:Clone()
	tmp.Name = "GameConfigTmp"
	tmp.Parent = RS
	local okC, Cfg = pcall(require, tmp)
	tmp:Destroy()
	if not okC then error(Cfg) end
	local gw = workspace.GameWorld
	local zones = gw.Zones
	local V, RGB = Vector3.new, Color3.fromRGB

	local X0, X1 = 1420, 1580
	local BANK = 26
	local WX0, WX1 = X0 + BANK, X1 - BANK
	local TILE = 12
	local LIFT = 0.7 -- water surface above the old water line

	-- water (a, b) / bank (a, b) / rim colours per theme
	local THEME = {
		Ranch = { w = { RGB(70, 190, 240), RGB(55, 170, 225) }, b = { RGB(120, 215, 70), RGB(100, 195, 60) }, rim = RGB(240, 215, 140) },
		Forest = { w = { RGB(60, 175, 200), RGB(45, 155, 185) }, b = { RGB(90, 190, 70), RGB(75, 170, 60) }, rim = RGB(170, 130, 85) },
		Mountains = { w = { RGB(90, 185, 240), RGB(70, 165, 225) }, b = { RGB(150, 155, 165), RGB(130, 135, 145) }, rim = RGB(200, 200, 205) },
		Wetlands = { w = { RGB(70, 165, 150), RGB(55, 145, 130) }, b = { RGB(95, 150, 60), RGB(80, 130, 50) }, rim = RGB(120, 95, 60) },
		Savanna = { w = { RGB(80, 185, 215), RGB(65, 165, 200) }, b = { RGB(215, 185, 95), RGB(200, 165, 80) }, rim = RGB(235, 210, 140) },
		DesertOasis = { w = { RGB(40, 210, 215), RGB(30, 190, 200) }, b = { RGB(240, 210, 140), RGB(225, 195, 120) }, rim = RGB(250, 230, 175) },
		TropicalIslands = { w = { RGB(40, 225, 220), RGB(25, 205, 205) }, b = { RGB(250, 235, 180), RGB(240, 220, 160) }, rim = RGB(255, 245, 210) },
		Jungle = { w = { RGB(50, 160, 120), RGB(40, 140, 105) }, b = { RGB(60, 165, 60), RGB(45, 145, 50) }, rim = RGB(120, 90, 55) },
		Ocean = { w = { RGB(30, 110, 220), RGB(20, 90, 200) }, b = { RGB(240, 225, 170), RGB(225, 210, 150) }, rim = RGB(255, 245, 215) },
		IceRealm = { w = { RGB(150, 220, 250), RGB(125, 205, 245) }, b = { RGB(240, 248, 255), RGB(220, 235, 250) }, rim = RGB(180, 225, 250) },
		PrehistoricMammals = { w = { RGB(90, 160, 175), RGB(75, 140, 160) }, b = { RGB(160, 130, 85), RGB(140, 112, 72) }, rim = RGB(200, 175, 130) },
		PrehistoricReptiles = { w = { RGB(70, 140, 110), RGB(55, 120, 95) }, b = { RGB(110, 140, 60), RGB(95, 120, 50) }, rim = RGB(140, 110, 70) },
		EnchantedForest = { w = { RGB(185, 110, 240), RGB(165, 90, 225) }, b = { RGB(100, 200, 130), RGB(85, 180, 115) }, rim = RGB(255, 190, 240) },
		AncientRuins = { w = { RGB(70, 190, 175), RGB(55, 170, 160) }, b = { RGB(215, 190, 135), RGB(195, 170, 118) }, rim = RGB(235, 215, 165) },
		CrystalCaves = { w = { RGB(110, 90, 230), RGB(90, 70, 210) }, b = { RGB(75, 65, 120), RGB(62, 54, 105) }, rim = RGB(170, 230, 255) },
		Volcano = { w = { RGB(255, 120, 30), RGB(240, 80, 20) }, b = { RGB(70, 55, 55), RGB(55, 42, 42) }, rim = RGB(255, 190, 60), lava = true },
		SkyKingdom = { w = { RGB(185, 230, 255), RGB(165, 215, 250) }, b = { RGB(255, 255, 255), RGB(235, 242, 250) }, rim = RGB(255, 230, 140) },
		MechanicalFactory = { w = { RGB(70, 120, 160), RGB(55, 100, 140) }, b = { RGB(130, 135, 145), RGB(110, 115, 125) }, rim = RGB(255, 190, 40) },
		Space = { w = { RGB(40, 30, 110), RGB(28, 20, 90) }, b = { RGB(90, 90, 105), RGB(75, 75, 90) }, rim = RGB(200, 200, 230) },
		Void = { w = { RGB(90, 30, 140), RGB(70, 20, 115) }, b = { RGB(45, 25, 65), RGB(35, 18, 52) }, rim = RGB(190, 110, 255) },
	}

	local function tile(parent, name, size, pos, color, studs)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Color = color
		p.Material = Enum.Material.Plastic
		p.TopSurface = studs and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Parent = parent
		return p
	end

	local function folderOf(n)
		for _, z in ipairs(zones:GetChildren()) do
			if tonumber(z.Name:match("^Zone(%d+)_")) == n then return z end
		end
	end

	local count = 0
	local levels = {}
	for n = 1, Cfg.ZONES do
		local f = folderOf(n)
		if not f then continue end
		local old = f:FindFirstChild("StudSea")
		if old then old:Destroy() end
		local th = THEME[f:GetAttribute("SeaTheme") or ""] or THEME.Ranch
		local gy = f:GetAttribute("GroundY") or 0
		local surface = gy - 1 + LIFT
		local floorTop = gy - 7
		local top, bot = Cfg.bounds(n)
		f:SetAttribute("WaterY", surface)
		f:SetAttribute("SurfaceY", nil)
		levels[n] = { surface = surface, top = top, bot = bot, gy = gy, th = th }

		local sea = Instance.new("Model")
		sea.Name = "StudSea"
		sea.Parent = f
		local rows = math.ceil((top - bot) / TILE)
		local rowLen = (top - bot) / rows
		local cols = math.floor((WX1 - WX0) / TILE + 0.5)
		local colW = (WX1 - WX0) / cols
		-- one deep base under the tiles so nothing shows through
		tile(sea, "SeaBase", V(WX1 - WX0, math.max(1, surface - 1 - floorTop), top - bot), V((WX0 + WX1) / 2, (surface - 1 + floorTop) / 2, (top + bot) / 2), th.w[2], false)
		for r = 1, rows do
			local z = top - (r - 0.5) * rowLen
			for c = 1, cols do
				local x = WX0 + (c - 0.5) * colW
				local col = ((r + c) % 2 == 0) and th.w[1] or th.w[2]
				local p = tile(sea, "Water", V(colW, 1, rowLen), V(x, surface - 0.5, z), col, true)
				if th.lava then p.Material = Enum.Material.Neon p.Color = col:Lerp(Color3.new(0, 0, 0), 0.25) end
				count += 1
			end
			-- banks + rim on both sides
			for side = -1, 1, 2 do
				local inner = side < 0 and WX0 or WX1
				local outer = side < 0 and X0 or X1
				local bankTop = gy + 0.6
				local rimX = inner + side * 1.5
				tile(sea, "Rim", V(3, bankTop - floorTop, rowLen), V(rimX, (bankTop + floorTop) / 2, z), th.rim, true)
				local w = math.abs(outer - (inner + side * 3))
				local bx = (outer + inner + side * 3) / 2
				local half = w / 2
				for k = 1, 2 do
					local cx = bx + (k - 1.5) * half
					local colB = ((r + k) % 2 == 0) and th.b[1] or th.b[2]
					tile(sea, "Bank", V(half, bankTop - floorTop, rowLen), V(cx, (bankTop + floorTop) / 2, z), colB, true)
				end
				count += 3
			end
		end
	end

	-- waterfalls where the sea steps down
	local falls = gw:FindFirstChild("StudFalls")
	if falls then falls:Destroy() end
	falls = Instance.new("Model")
	falls.Name = "StudFalls"
	falls.Parent = gw
	for n = 2, Cfg.ZONES do
		local a, b = levels[n - 1], levels[n]
		if a and b and b.surface < a.surface - 0.5 then
			local z = b.top
			local h = a.surface - b.surface
			local cols = math.floor((WX1 - WX0) / TILE + 0.5)
			local colW = (WX1 - WX0) / cols
			for c = 1, cols do
				local x = WX0 + (c - 0.5) * colW
				local col = (c % 2 == 0) and a.th.w[1]:Lerp(Color3.new(1, 1, 1), 0.35) or a.th.w[1]:Lerp(Color3.new(1, 1, 1), 0.55)
				local p = tile(falls, "Fall", V(colW, h, 1.2), V(x, b.surface + h / 2, z - 0.6), col, false)
				p.FrontSurface = Enum.SurfaceType.Studs
				p.BackSurface = Enum.SurfaceType.Studs
				-- foam blocks at the bottom
				tile(falls, "Foam", V(colW * 0.9, 1.2, 3), V(x + (c % 2 == 0 and 1 or -1), b.surface + 0.2, z - 2.5), Color3.new(1, 1, 1), true)
				count += 2
			end
			-- banks continue down the step
			for side = -1, 1, 2 do
				local inner = side < 0 and WX0 or WX1
				local outer = side < 0 and X0 or X1
				local w = math.abs(outer - inner)
				tile(falls, "BankStep", V(w, a.gy + 0.6 - (b.gy + 0.6), 1.2), V((outer + inner) / 2, (a.gy + b.gy) / 2 + 0.6, z - 0.6), b.th.b[2], false)
			end
		end
	end
	return "stud sea parts: " .. count .. " zones " .. Cfg.ZONES
end
