-- Rebuilds every model in ReplicatedStorage.RodModels as a fishing rod.
-- Layout matches the old guns: "Handle" at the origin, rod along +X (tilted up),
-- "Tip" at the end with its UpVector pointing along the rod.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local folder = RS.RodModels
	local MAP = {
	["Wooden Pistol"] = "Wooden Rod",
	["Bamboo Blaster"] = "Bamboo Rod",
	["Classic Revolver"] = "Classic Rod",
	["Hunter Rifle"] = "Fisherman Rod",
	["Carbon SMG"] = "Carbon Rod",
	["Camo Shotgun"] = "Kelp Rod",
	["Bubble Blaster"] = "Coral Rod",
	["Shell Launcher"] = "Shell Rod",
	["Pirate Flintlock"] = "Pirate Rod",
	["Anchor Cannon"] = "Anchor Rod",
	["Swamp Crossbow"] = "Swamp Rod",
	["Desert Sniper"] = "Desert Rod",
	["Splash Blaster"] = "Tropical Rod",
	["Jungle Rifle"] = "Jungle Rod",
	["Harpoon Gun"] = "Deep Sea Rod",
	["Frost Rifle"] = "Frost Rod",
	["Bone Blunderbuss"] = "Fossil Rod",
	["Dino Launcher"] = "Dino Rod",
	["Shark Minigun"] = "Shark Rod",
	["Kraken Blaster"] = "Kraken Rod",
	["Fairy Blaster"] = "Fairy Rod",
	["Pharaoh Rifle"] = "Pharaoh Rod",
	["Crystal Sniper"] = "Crystal Rod",
	["Trident Shotgun"] = "Trident Rod",
	["Magma Cannon"] = "Magma Rod",
	["Thunder Railgun"] = "Thunder Rod",
	["Mecha Gatling"] = "Mecha Rod",
	["Galaxy Ray Gun"] = "Galaxy Rod",
	["Void Blaster"] = "Void Rod",
	["Rainbow Leviathan"] = "Rainbow Leviathan Rod",
	["Diamond Sniper"] = "Diamond Rod",
	["Phoenix Rifle"] = "Phoenix Rod",
}


	-- current RodConfig (already renamed) gives colour / rarity / order
	local cfgSrc = RS.RodConfig
	local tmp = cfgSrc:Clone()
	local Rods = require(tmp)
	tmp:Destroy()

	local RARITY_ACCENT = {
		Common = Color3.fromRGB(215, 215, 222),
		Uncommon = Color3.fromRGB(120, 225, 120),
		Rare = Color3.fromRGB(90, 170, 255),
		Epic = Color3.fromRGB(190, 110, 255),
		Legendary = Color3.fromRGB(255, 200, 60),
		Mythic = Color3.fromRGB(255, 80, 80),
		Divine = Color3.fromRGB(255, 255, 255),
	}
	local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }
	local GLASS = { CrystalRod = true, DiamondRod = true, IceRod = true }
	local NEON = { LavaRod = true, PhoenixRod = true, StormRod = true, GalaxyRod = true, VoidRod = true, RainbowLeviathanRod = true }

	local A = math.rad(25)
	local D = Vector3.new(math.cos(A), math.sin(A), 0) -- along the rod
	local N = Vector3.new(-math.sin(A), math.cos(A), 0) -- rod "up"
	local ALONG = CFrame.Angles(0, 0, A) -- cylinder X axis -> along rod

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
		p.Massless = true
		p.Parent = m
		return p
	end
	local function onRod(s, off) return CFrame.new(D * s + (off or Vector3.zero)) * ALONG end

	local function build(m, def, index)
		for _, c in ipairs(m:GetChildren()) do c:Destroy() end
		local rank = RANK[def.rarity] or 1
		local accent = RARITY_ACCENT[def.rarity] or RARITY_ACCENT.Common
		local col = def.color
		local L = 9 + math.min(index - 1, 30) * 0.12
		local blankMat = (GLASS[def.id] and Enum.Material.Glass) or (NEON[def.id] and Enum.Material.Neon) or (def.id == "BambooRod" and Enum.Material.Wood) or Enum.Material.SmoothPlastic
		local metal = rank >= 5 and accent or Color3.fromRGB(170, 175, 185)

		local h = part(m, "Handle", Enum.PartType.Block, Vector3.new(0.5, 1, 0.5), CFrame.new(), col)
		h.Transparency = 1
		m.PrimaryPart = h

		-- grip + butt
		local cork = rank <= 2 and Color3.fromRGB(196, 150, 96) or Color3.fromRGB(45, 45, 55)
		part(m, "Grip", Enum.PartType.Cylinder, Vector3.new(2.4, 0.42, 0.42), onRod(0.3), cork, rank <= 2 and Enum.Material.Wood or Enum.Material.Fabric)
		part(m, "Butt", Enum.PartType.Cylinder, Vector3.new(0.3, 0.5, 0.5), onRod(-1.0), accent, Enum.Material.Metal)
		part(m, "Seat", Enum.PartType.Cylinder, Vector3.new(0.35, 0.48, 0.48), onRod(1.6), metal, Enum.Material.Metal)

		-- reel (hangs under the rod)
		local reelAt = D * 0.8 - N * 0.62
		part(m, "ReelStem", Enum.PartType.Block, Vector3.new(0.18, 0.5, 0.18), CFrame.new(D * 0.8 - N * 0.3) * ALONG, metal, Enum.Material.Metal)
		part(m, "Reel", Enum.PartType.Cylinder, Vector3.new(0.45, 0.95, 0.95), CFrame.new(reelAt) * CFrame.Angles(0, math.rad(90), 0), col, Enum.Material.Metal)
		part(m, "ReelCap", Enum.PartType.Cylinder, Vector3.new(0.12, 0.6, 0.6), CFrame.new(reelAt + Vector3.new(0, 0, 0.28)) * CFrame.Angles(0, math.rad(90), 0), accent, Enum.Material.Metal)
		part(m, "Crank", Enum.PartType.Block, Vector3.new(0.12, 0.55, 0.1), CFrame.new(reelAt + Vector3.new(0, -0.2, 0.38)), metal, Enum.Material.Metal)
		part(m, "Knob", Enum.PartType.Ball, Vector3.new(0.22, 0.22, 0.22), CFrame.new(reelAt + Vector3.new(0, -0.45, 0.42)), accent)

		-- blank in three tapering sections
		local s0 = 1.75
		local seg = (L - s0) / 3
		local dias = { 0.34, 0.25, 0.17 }
		for i = 1, 3 do
			local a, b = s0 + seg * (i - 1), s0 + seg * i
			local p = part(m, "Blank" .. i, Enum.PartType.Cylinder, Vector3.new(seg + 0.02, dias[i], dias[i]), onRod((a + b) / 2), col, blankMat)
			if GLASS[def.id] then p.Transparency = 0.15 end
			-- ferrule / joint ring
			if i < 3 then
				local ring = part(m, "Joint" .. i, Enum.PartType.Cylinder, Vector3.new(0.16, dias[i] + 0.08, dias[i] + 0.08), onRod(b), rank >= 4 and accent or metal, rank >= 4 and Enum.Material.Neon or Enum.Material.Metal)
				ring.Name = "Joint" .. i
			end
			if def.id == "BambooRod" then
				for k = 1, 2 do
					part(m, "Node" .. i .. k, Enum.PartType.Cylinder, Vector3.new(0.1, dias[i] + 0.06, dias[i] + 0.06), onRod(a + seg * k / 3), col:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Wood)
				end
			end
		end
		-- line guides on top of the blank
		local guides = 4
		for g = 1, guides do
			local s = s0 + (L - s0) * (g - 0.35) / guides
			part(m, "Guide" .. g, Enum.PartType.Cylinder, Vector3.new(0.06, 0.2, 0.2), CFrame.new(D * s + N * 0.16) * ALONG, metal, Enum.Material.Metal)
		end
		-- the line running along the rod (thin)
		local lineA, lineB = D * (s0 - 0.6) + N * 0.12, D * (L - 0.1) + N * 0.12
		local line = part(m, "RodLine", Enum.PartType.Block, Vector3.new(0.03, 0.03, (lineB - lineA).Magnitude), CFrame.lookAt((lineA + lineB) / 2, lineB), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic)
		line.Transparency = 0.2

		-- tip: UpVector along the rod (this is where the cast leaves from)
		local tip = part(m, "Tip", Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), CFrame.new(D * L) * CFrame.Angles(0, 0, A - math.pi / 2), accent, rank >= 4 and Enum.Material.Neon or Enum.Material.SmoothPlastic)
		if rank >= 6 then
			local at = Instance.new("Attachment")
			at.Name = "Sparkle"
			at.Parent = tip
			local fx = Instance.new("ParticleEmitter")
			fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			fx.Color = ColorSequence.new(accent, col)
			fx.LightEmission = 1
			fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
			fx.Lifetime = NumberRange.new(0.4, 0.8)
			fx.Speed = NumberRange.new(0.5, 1.5)
			fx.SpreadAngle = Vector2.new(180, 180)
			fx.Rate = 8
			fx.Parent = at
		end
		m:SetAttribute("Gun", true)
		m:SetAttribute("HoldScale", 0.55)
		m:SetAttribute("Rod", true)
		m.WorldPivot = CFrame.new()
	end

	local byModel = {}
	for i, def in ipairs(Rods.LIST) do byModel[def.model] = { def = def, i = i } end

	local done = 0
	for oldName, newName in pairs(MAP) do
		local m = folder:FindFirstChild(oldName) or folder:FindFirstChild(newName)
		local info = byModel[newName]
		if m and info then
			m.Name = newName
			build(m, info.def, info.i)
			done += 1
		else
			log("skip", oldName, newName, m ~= nil, info ~= nil)
		end
	end

	-- shop displays in the world
	local guns = workspace.GameWorld.Shops.ShopRod:FindFirstChild("Guns")
	local disp = 0
	if guns then
		guns.Name = "Rods"
		for _, d in ipairs(guns:GetChildren()) do
			local oldName = d.Name:gsub("^Display_", "")
			local newName = MAP[oldName]
			local src = newName and folder:FindFirstChild(newName)
			if src then
				local cf, size = d:GetBoundingBox()
				local rot = d:GetPivot().Rotation
				local c = src:Clone()
				c.Name = "Display_" .. newName
				local _, s2 = c:GetBoundingBox()
				local k = math.max(size.X, size.Y, size.Z) / math.max(s2.X, s2.Y, s2.Z)
				c:ScaleTo(c:GetScale() * k * 1.15)
				c:PivotTo(CFrame.new(cf.Position) * rot)
				local c2, _ = c:GetBoundingBox()
				c:PivotTo(c:GetPivot() + (cf.Position - c2.Position))
				for attr, v in pairs(d:GetAttributes()) do c:SetAttribute(attr, v) end
				c.Parent = guns
				d:Destroy()
				disp += 1
			end
		end
	end
	return ("rods rebuilt: %d, displays: %d"):format(done, disp)
end
