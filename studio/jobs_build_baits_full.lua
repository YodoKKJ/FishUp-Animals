-- Rebuilds ReplicatedStorage.BaitModels: each bait hangs on a hook under a bobber.
-- Built upright: bobber at +Y (the leading end when cast), bait at -Y.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local folder = RS.BaitModels
	local MAP = {
	["Basic Bullet"] = { new = "Worm", id = "Worm" },
	["Copper Bullet"] = { new = "Bread Crumb", id = "BreadCrumb" },
	["Buckshot Shell"] = { new = "Sweet Corn", id = "SweetCorn" },
	["Hollow Point"] = { new = "Krill", id = "Krill" },
	["Steel Slug"] = { new = "Cheese Cube", id = "CheeseCube" },
	["Tracer Bullet"] = { new = "Spinner Lure", id = "SpinnerLure" },
	["Fire Bullet"] = { new = "Fly Lure", id = "FlyLure" },
	["Frost Bullet"] = { new = "Sardine", id = "Sardine" },
	["Toxic Bullet"] = { new = "Glow Worm", id = "GlowWorm" },
	["Shock Bullet"] = { new = "Squid Chunk", id = "SquidChunk" },
	["Golden Bullet"] = { new = "Golden Spinner", id = "GoldenSpinner" },
	["Plasma Bullet"] = { new = "Pearl Bait", id = "PearlBait" },
	["Crystal Bullet"] = { new = "Crystal Lure", id = "CrystalLure" },
	["Rainbow Bullet"] = { new = "Rainbow Lure", id = "RainbowLure" },
	["Galaxy Bullet"] = { new = "Cosmic Bait", id = "CosmicBait" },
	["Lucky Bullet"] = { new = "Golden Worm", id = "GoldenWorm" },
	["Dragon Bullet"] = { new = "Royal Squid", id = "RoyalSquid" },
}
	local tmp = RS.FoodConfig:Clone()
	local Foods = require(tmp)
	tmp:Destroy()
	local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }

	local function part(m, name, shape, size, cf, color, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Parent = m
		return p
	end
	local V = Vector3.new
	local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y

	local function bobber(m, accent)
		part(m, "Root", Enum.PartType.Ball, V(1, 1, 1), CFrame.new(0, 1.15, 0), Color3.fromRGB(245, 245, 245))
		part(m, "Cap", Enum.PartType.Ball, V(0.98, 0.98, 0.98), CFrame.new(0, 1.42, 0), Color3.fromRGB(235, 45, 45))
		part(m, "Band", Enum.PartType.Cylinder, V(0.08, 1.02, 1.02), CFrame.new(0, 1.28, 0) * UP, Color3.fromRGB(30, 30, 30))
		part(m, "Antenna", Enum.PartType.Cylinder, V(0.55, 0.12, 0.12), CFrame.new(0, 2.05, 0) * UP, accent)
		part(m, "AntennaTip", Enum.PartType.Ball, V(0.2, 0.2, 0.2), CFrame.new(0, 2.33, 0), accent, Enum.Material.Neon)
		part(m, "Leader", Enum.PartType.Cylinder, V(1.1, 0.04, 0.04), CFrame.new(0, 0.2, 0) * UP, Color3.fromRGB(240, 240, 240))
	end
	local function hook(m)
		local steel = Color3.fromRGB(150, 155, 165)
		part(m, "Shank", Enum.PartType.Cylinder, V(0.7, 0.08, 0.08), CFrame.new(0, -0.6, 0) * UP, steel, Enum.Material.Metal)
		part(m, "Bend", Enum.PartType.Cylinder, V(0.35, 0.08, 0.08), CFrame.new(0.13, -0.98, 0) * CFrame.Angles(0, 0, math.rad(20)), steel, Enum.Material.Metal)
		part(m, "Barb", Enum.PartType.Cylinder, V(0.3, 0.07, 0.07), CFrame.new(0.3, -0.82, 0) * UP, steel, Enum.Material.Metal)
	end

	local STYLE = {
		Worm = "worm", GlowWorm = "worm", GoldenWorm = "worm",
		BreadCrumb = "crumb", CheeseCube = "cheese", SweetCorn = "corn", Krill = "krill",
		SpinnerLure = "lure", FlyLure = "fly", GoldenSpinner = "lure", CrystalLure = "lure", RainbowLure = "lure",
		Sardine = "fish", SquidChunk = "squid", RoyalSquid = "squid", PearlBait = "pearl", CosmicBait = "pearl",
	}

	local function bait(m, def, style, mat)
		local c = def.color
		if style == "worm" then
			local pts = { V(0.15, -0.75, 0), V(0.32, -0.95, 0.05), V(0.2, -1.15, 0), V(0, -1.3, -0.05), V(-0.18, -1.45, 0), V(-0.3, -1.62, 0.05) }
			for i, p in ipairs(pts) do
				local d = 0.3 - i * 0.02
				part(m, "Worm" .. i, Enum.PartType.Ball, V(d, d, d), CFrame.new(p), c, mat)
			end
		elseif style == "crumb" then
			part(m, "Crumb", Enum.PartType.Block, V(0.55, 0.45, 0.5), CFrame.new(0.12, -1.0, 0) * CFrame.Angles(0.3, 0.4, 0.2), c, Enum.Material.Sand)
		elseif style == "cheese" then
			part(m, "Cheese", Enum.PartType.Block, V(0.55, 0.55, 0.55), CFrame.new(0.12, -1.0, 0) * CFrame.Angles(0.2, 0.5, 0), c, mat)
			part(m, "Hole", Enum.PartType.Ball, V(0.15, 0.15, 0.15), CFrame.new(0.12, -0.9, 0.27), c:Lerp(Color3.new(0, 0, 0), 0.3))
		elseif style == "corn" then
			for i, p in ipairs({ V(0.05, -0.85, 0), V(0.25, -1.0, 0.1), V(0.05, -1.15, -0.05) }) do
				part(m, "Kernel" .. i, Enum.PartType.Ball, V(0.32, 0.36, 0.3), CFrame.new(p), c, mat)
			end
		elseif style == "krill" then
			for i = 1, 5 do
				local a = math.rad(-40 + i * 30)
				local d = 0.32 - i * 0.03
				part(m, "Krill" .. i, Enum.PartType.Ball, V(d, d, d), CFrame.new(0.05 + 0.3 * math.sin(a), -0.85 - 0.3 * (1 - math.cos(a)) - i * 0.08, 0), c, mat)
			end
			part(m, "Eye", Enum.PartType.Ball, V(0.08, 0.08, 0.08), CFrame.new(0.05, -0.75, 0.14), Color3.new(0, 0, 0))
		elseif style == "lure" or style == "fish" or style == "fly" then
			local body = part(m, "Body", Enum.PartType.Ball, V(0.42, 0.85, 0.32), CFrame.new(0.1, -1.05, 0), c, mat)
			part(m, "Tail", Enum.PartType.Block, V(0.4, 0.3, 0.05), CFrame.new(0.1, -1.55, 0) * CFrame.Angles(0, 0, math.rad(45)), c:Lerp(Color3.new(1, 1, 1), 0.2), mat)
			part(m, "Eye", Enum.PartType.Ball, V(0.1, 0.1, 0.1), CFrame.new(0.1, -0.8, 0.15), Color3.new(0, 0, 0))
			if style == "lure" then
				part(m, "Blade", Enum.PartType.Ball, V(0.45, 0.6, 0.05), CFrame.new(-0.25, -0.75, 0) * CFrame.Angles(0, 0, 0.5), Color3.fromRGB(235, 235, 240), Enum.Material.Metal)
			elseif style == "fly" then
				part(m, "WingL", Enum.PartType.Block, V(0.5, 0.25, 0.04), CFrame.new(-0.2, -0.9, 0.1) * CFrame.Angles(0, 0, 0.6), Color3.fromRGB(255, 230, 120), Enum.Material.Neon)
				part(m, "WingR", Enum.PartType.Block, V(0.5, 0.25, 0.04), CFrame.new(0.4, -0.9, 0.1) * CFrame.Angles(0, 0, -0.6), Color3.fromRGB(255, 230, 120), Enum.Material.Neon)
			else
				body.Color = Color3.fromRGB(170, 190, 210)
				part(m, "Stripe", Enum.PartType.Ball, V(0.44, 0.7, 0.2), CFrame.new(0.1, -1.05, 0.06), c, mat)
			end
		elseif style == "squid" then
			part(m, "Mantle", Enum.PartType.Ball, V(0.5, 0.75, 0.5), CFrame.new(0.1, -0.9, 0), c, mat)
			for i = 1, 4 do
				local x = -0.1 + (i - 1) * 0.13
				part(m, "Tentacle" .. i, Enum.PartType.Cylinder, V(0.55, 0.07, 0.07), CFrame.new(x + 0.02, -1.45, 0) * UP * CFrame.Angles(0.2 * (i - 2.5), 0, 0), c:Lerp(Color3.new(1, 1, 1), 0.25), mat)
			end
		else -- pearl / cosmic
			part(m, "Orb", Enum.PartType.Ball, V(0.6, 0.6, 0.6), CFrame.new(0.1, -1.0, 0), c, Enum.Material.Neon)
			part(m, "Shine", Enum.PartType.Ball, V(0.18, 0.18, 0.18), CFrame.new(0.0, -0.88, 0.22), Color3.new(1, 1, 1), Enum.Material.Neon)
		end
	end

	local function build(m, def)
		for _, ch in ipairs(m:GetChildren()) do ch:Destroy() end
		local rank = def and (RANK[def.rarity] or 1) or 1
		local accent = def and def.color or Color3.fromRGB(255, 220, 60)
		bobber(m, accent)
		hook(m)
		if def then
			local mat = rank >= 5 and Enum.Material.Neon or (def.id == "CrystalLure" and Enum.Material.Glass) or Enum.Material.SmoothPlastic
			bait(m, def, STYLE[def.id] or "worm", mat)
			if rank >= 3 then
				local glow = part(m, "Glow", Enum.PartType.Ball, V(0.1, 0.1, 0.1), CFrame.new(0.1, -1.0, 0), accent, Enum.Material.Neon)
				glow.Transparency = 1
				local l = Instance.new("PointLight")
				l.Color = accent
				l.Range = 6
				l.Brightness = 1.5
				l.Parent = glow
			end
			if rank >= 6 then
				local at = Instance.new("Attachment")
				at.Parent = m:FindFirstChild("Root")
				local fx = Instance.new("ParticleEmitter")
				fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				fx.Color = ColorSequence.new(accent, Color3.new(1, 1, 1))
				fx.LightEmission = 1
				fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
				fx.Lifetime = NumberRange.new(0.4, 0.8)
				fx.Speed = NumberRange.new(0.5, 1.5)
				fx.SpreadAngle = Vector2.new(180, 180)
				fx.Rate = 10
				fx.Parent = at
			end
		end
		m.PrimaryPart = m:FindFirstChild("Root")
		m:SetAttribute("Ammo", true)
		m:SetAttribute("Bait", true)
		m.WorldPivot = CFrame.new()
	end

	local byId = {}
	for _, def in ipairs(Foods.LIST) do byId[def.id] = def end
	local n = 0
	for oldName, info in pairs(MAP) do
		local m = folder:FindFirstChild(oldName) or folder:FindFirstChild(info.new)
		if m then
			m.Name = info.new
			build(m, byId[info.id])
			n += 1
		else
			log("missing", oldName)
		end
	end
	local nb = folder:FindFirstChild("NoBait")
	if nb then build(nb, nil) n += 1 end
	return "baits rebuilt: " .. n
end
