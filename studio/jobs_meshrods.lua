-- Builds RodModels entries from the meshes imported from Blender (workspace.ToyRod, WoodenRod, ...).
-- Same contract as the part-built rods: invisible "Handle" at the origin (PrimaryPart), rod along
-- D = 25 deg up in XY, "Tip" at the end with UpVector along the rod, attributes Gun/Rod/HoldScale.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local folder = RS.RodModels
	local A = math.rad(25)
	local ALONG = CFrame.Angles(0, 0, A)
	local D = Vector3.new(math.cos(A), math.sin(A), 0)
	local STUD_TEX = "rbxassetid://138926013267839"
	local RGB = Color3.fromRGB

	-- Blender extents (x along the rod, the hand at x = 0; Blender z is up, Blender y is sideways)
	local ROD = {
		{ src = "ToyRod", model = "Toy Rod", minX = -1.95, maxX = 8.1493, zc = (-2.24 + 0.6) / 2, yc = (-0.86 + 0.6) / 2 },
		{ src = "WoodenRod", model = "Wooden Rod", minX = -1.3, maxX = 10.4752, zc = (-1.77 + 1.408) / 2, yc = (-0.512 + 0.57) / 2 },
		{ src = "ClassicRod", model = "Classic Rod", minX = -1.55, maxX = 10.7, zc = (-1.8201 + 0.46) / 2, yc = (-0.565 + 0.83) / 2 },
		{ src = "TridentRod", model = "Trident Rod", minX = -2.2058, maxX = 12.3525, zc = (-1.83 + 1.215) / 2, yc = (-0.5691 + 0.5776) / 2 },
	}
	local COL = {
		Chrome = RGB(200, 205, 215), Classic_Red = RGB(230, 45, 45), Classic_White = RGB(250, 250, 250),
		Grip_Black = RGB(40, 40, 48), Grip_Ridge = RGB(70, 70, 80), Leaf = RGB(110, 215, 70), Line = RGB(250, 250, 250),
		Pearl = RGB(255, 228, 235), Reel_Grey = RGB(95, 100, 115), Rope = RGB(240, 212, 150), Tip_Yellow = RGB(255, 215, 50),
		Toy_Black = RGB(30, 30, 35), Toy_Blue = RGB(40, 130, 245), Toy_Orange = RGB(255, 140, 30), Toy_Red = RGB(240, 55, 60),
		Toy_Sky = RGB(110, 205, 255), Toy_White = RGB(252, 252, 252), Toy_Yellow = RGB(255, 214, 40),
		Trident_Deep = RGB(25, 70, 160), Trident_Gem = RGB(60, 255, 230), Trident_Gold = RGB(255, 200, 40),
		Trident_GoldDark = RGB(215, 145, 25), Trident_Sea = RGB(30, 195, 210), Wood_Dark = RGB(120, 74, 40), Wood_Light = RGB(196, 128, 66),
	}
	local NEON = { Trident_Gem = true }
	local NO_STUDS = { Line = true, Trident_Gem = true, Toy_Black = true, Pearl = true }

	local backup = SS:FindFirstChild("RodImports") or Instance.new("Folder")
	backup.Name = "RodImports"
	backup.Parent = SS

	local done = {}
	for _, r in ipairs(ROD) do
		local imp = workspace:FindFirstChild(r.src) or backup:FindFirstChild(r.src)
		if not imp then log("missing import", r.src) continue end
		local bbox, size = imp:GetBoundingBox()
		local L = size.X
		local dx, dy, dz = r.minX + L / 2, r.zc, -r.yc
		local m = folder:FindFirstChild(r.model)
		if not m then
			m = Instance.new("Model")
			m.Name = r.model
			m.Parent = folder
		end
		for _, c in ipairs(m:GetChildren()) do c:Destroy() end

		local h = Instance.new("Part")
		h.Name = "Handle"
		h.Size = Vector3.new(0.5, 1, 0.5)
		h.CFrame = CFrame.new()
		h.Transparency = 1
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.Massless, h.CastShadow = true, false, false, false, true, false
		h.Parent = m
		m.PrimaryPart = h

		local n = 0
		for _, p in ipairs(imp:GetDescendants()) do
			if p:IsA("MeshPart") then
				local c = p:Clone()
				for _, k in ipairs(c:GetChildren()) do k:Destroy() end
				local rel = bbox:ToObjectSpace(p.CFrame)
				c.CFrame = ALONG * CFrame.new(dx, dy, dz) * CFrame.Angles(0, math.pi, 0) * rel
				local matName = p.Name:gsub("^Handle_", ""):gsub("^Seg%d_", "")
				c.Color = COL[matName] or RGB(200, 200, 200)
				c.Material = NEON[matName] and Enum.Material.Neon or Enum.Material.SmoothPlastic
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Massless, c.CastShadow = true, false, false, false, true, false
				c.TextureID = ""
				if not NO_STUDS[matName] then
					for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
						local t = Instance.new("Texture")
						t.Name = "Studs"
						t.Texture = STUD_TEX
						t.Face = face
						t.StudsPerTileU, t.StudsPerTileV = 0.6, 0.6
						t.Transparency = 0.6
						t.Parent = c
					end
				end
				c.Parent = m
				n += 1
			end
		end
		local tip = Instance.new("Part")
		tip.Name = "Tip"
		tip.Shape = Enum.PartType.Ball
		tip.Size = Vector3.new(0.2, 0.2, 0.2)
		tip.CFrame = CFrame.new(D * r.maxX) * CFrame.Angles(0, 0, A - math.pi / 2)
		tip.Transparency = 1
		tip.Anchored, tip.CanCollide, tip.CanQuery, tip.CanTouch, tip.Massless, tip.CastShadow = true, false, false, false, true, false
		tip.Parent = m
		m:SetAttribute("Gun", true)
		m:SetAttribute("Rod", true)
		m:SetAttribute("HoldScale", 0.55)
		m:SetAttribute("MeshRod", true)
		m.WorldPivot = CFrame.new()
		-- keep the imported originals out of the world
		if imp.Parent == workspace then imp.Parent = backup end
		table.insert(done, ("%s=%d"):format(r.model, n))
	end

	-- shop displays in the world: replace the matching ones, scaled to the old size
	local shops = workspace.GameWorld:FindFirstChild("Shops")
	local disp = shops and shops:FindFirstChild("ShopRod", true)
	local rods = disp and (disp:FindFirstChild("Rods") or disp:FindFirstChild("Guns"))
	local replaced = 0
	for _, d in ipairs(rods and rods:GetChildren() or {}) do
		local name = d.Name:gsub("^Display_", "")
		local src = folder:FindFirstChild(name)
		if src and src:GetAttribute("MeshRod") and d:IsA("Model") then
			local cf, size = d:GetBoundingBox()
			local rot = d:GetPivot().Rotation
			local c = src:Clone()
			c.Name = d.Name
			local _, s2 = c:GetBoundingBox()
			c:ScaleTo(c:GetScale() * math.max(size.X, size.Y, size.Z) / math.max(s2.X, s2.Y, s2.Z))
			c:PivotTo(CFrame.new(cf.Position) * rot)
			local c2 = c:GetBoundingBox()
			c:PivotTo(c:GetPivot() + (cf.Position - c2.Position))
			for k, v in pairs(d:GetAttributes()) do c:SetAttribute(k, v) end
			c.Parent = rods
			d:Destroy()
			replaced += 1
		end
	end
	return table.concat(done, ", ") .. (" | shop displays replaced: %d"):format(replaced)
end
