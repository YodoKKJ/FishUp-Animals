-- Builds the 29 Blender rods (second import) into ReplicatedStorage.RodModels and gives each one
-- VFX that grows with its rarity. Robux rods are tagged Aura = theme for RodAuraClient.
return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local folder = RS.RodModels
	local tmp = RS.RodConfig:Clone()
	tmp.Name = "RodConfigTmp"
	tmp.Parent = RS
	local okR, Rods = pcall(require, tmp)
	tmp:Destroy()
	if not okR then error(Rods) end
	local byModel = {}
	for _, d in ipairs(Rods.LIST) do byModel[d.model] = d end

	--@@DATA@@

	local A = math.rad(25)
	local ALONG = CFrame.Angles(0, 0, A)
	local D = Vector3.new(math.cos(A), math.sin(A), 0)
	local STUD_TEX = "rbxassetid://138926013267839"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	local RGB = Color3.fromRGB
	local NO_STUDS = { Line = true }

	-- theme: colours + which textures
	local THEME = {
		Phoenix = { c1 = RGB(255, 220, 80), c2 = RGB(255, 70, 20), tex = FIRE, light = RGB(255, 140, 40), aura = "fire" },
		Magma = { c1 = RGB(255, 200, 60), c2 = RGB(255, 60, 10), tex = FIRE, light = RGB(255, 110, 30) },
		Diamond = { c1 = RGB(255, 255, 255), c2 = RGB(120, 220, 255), tex = SPARK, light = RGB(150, 230, 255), aura = "ice" },
		Frost = { c1 = RGB(255, 255, 255), c2 = RGB(140, 215, 255), tex = SPARK, light = RGB(160, 225, 255) },
		Thunder = { c1 = RGB(255, 255, 180), c2 = RGB(255, 220, 40), tex = SPARK, light = RGB(255, 230, 90) },
		Void = { c1 = RGB(200, 100, 255), c2 = RGB(40, 0, 70), tex = SMOKE, light = RGB(170, 70, 255) },
		Galaxy = { c1 = RGB(255, 255, 255), c2 = RGB(200, 90, 255), tex = SPARK, light = RGB(160, 110, 255) },
		RainbowLeviathan = { c1 = RGB(255, 90, 90), c2 = RGB(90, 170, 255), tex = SPARK, light = RGB(255, 200, 255), rainbow = true },
		Crystal = { c1 = RGB(255, 210, 255), c2 = RGB(190, 110, 255), tex = SPARK, light = RGB(220, 140, 255) },
		Fairy = { c1 = RGB(255, 245, 150), c2 = RGB(255, 150, 220), tex = SPARK, light = RGB(255, 190, 240) },
		Pharaoh = { c1 = RGB(255, 230, 120), c2 = RGB(60, 210, 200), tex = SPARK, light = RGB(255, 210, 90) },
		Mecha = { c1 = RGB(150, 230, 255), c2 = RGB(60, 160, 255), tex = SPARK, light = RGB(90, 200, 255) },
		DeepSea = { c1 = RGB(160, 255, 235), c2 = RGB(60, 200, 220), tex = SPARK, light = RGB(110, 255, 230) },
		Shark = { c1 = RGB(220, 240, 255), c2 = RGB(150, 200, 240), tex = SMOKE },
		Kraken = { c1 = RGB(220, 140, 255), c2 = RGB(120, 40, 150), tex = SMOKE, light = RGB(200, 90, 230) },
		Fossil = { c1 = RGB(255, 200, 90), c2 = RGB(255, 140, 30), tex = SPARK, light = RGB(255, 170, 60) },
	}
	THEME.VIP = { c1 = RGB(255, 245, 170), c2 = RGB(255, 190, 30), tex = SPARK, light = RGB(255, 210, 80), aura = "gold" }
	--@@PACK@@
	-- these rods use the effects from the staff VFX pack instead of the generic ones
	local PACK_FOR = { Diamond = "Blue", VIP = "Gold", Phoenix = "Fire" }
	local PACK_LIGHT = { Blue = RGB(120, 190, 255), Gold = RGB(255, 200, 80), Fire = RGB(255, 130, 40) }
	local function applyPack(m, packName, tipPart, handle, len)
		local head = Instance.new("Attachment")
		head.Name = "PackHead"
		head.Position = Vector3.new(0, 0.6, 0)
		head.Parent = tipPart
		local body = Instance.new("Attachment")
		body.Name = "PackBody"
		body.Position = Vector3.new(math.cos(math.rad(25)), math.sin(math.rad(25)), 0) * (len * 0.55)
		body.Parent = handle
		local made = 0
		for _, def in ipairs(PACK[packName] or {}) do
			local e = Instance.new("ParticleEmitter")
			for k, v in pairs(def.props) do
				pcall(function() e[k] = v end)
			end
			e.Parent = (def.at == "Flame Aura L") and body or head
			made += 1
		end
		local l = Instance.new("PointLight")
		l.Color = PACK_LIGHT[packName] or Color3.new(1, 1, 1)
		l.Range = 12
		l.Brightness = 2.5
		l.Parent = tipPart
		return made
	end
	local LEVEL = { Common = 0, Uncommon = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Divine = 5 }

	local function seq(a, b) return ColorSequence.new(a, b) end
	local function emitter(att, props)
		local e = Instance.new("ParticleEmitter")
		e.LightEmission = 1
		e.LightInfluence = 0
		for k, v in pairs(props) do e[k] = v end
		e.Parent = att
		return e
	end
	local function attach(part, name, pos)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		a.Parent = part
		return a
	end

	local function vfx(m, key, rarity, robux, tipPart, handle, len)
		if PACK_FOR[key] then
			applyPack(m, PACK_FOR[key], tipPart, handle, len)
			local th = THEME[key]
			if th then
				m:SetAttribute("Aura", th.aura or "sparkle")
				m:SetAttribute("AuraColorA", th.c1)
				m:SetAttribute("AuraColorB", th.c2)
			end
			return
		end
		local lvl = LEVEL[rarity] or 0
		if robux then lvl = 6 end
		if lvl <= 0 then return end
		local def = byModel[m.Name]
		local th = THEME[key] or { c1 = Color3.new(1, 1, 1), c2 = def and def.color or RGB(255, 255, 255), tex = SPARK, light = def and def.color }
		local colour = th.rainbow and ColorSequence.new({
			ColorSequenceKeypoint.new(0, RGB(255, 80, 80)), ColorSequenceKeypoint.new(0.2, RGB(255, 180, 60)),
			ColorSequenceKeypoint.new(0.4, RGB(255, 240, 80)), ColorSequenceKeypoint.new(0.6, RGB(90, 230, 110)),
			ColorSequenceKeypoint.new(0.8, RGB(80, 170, 255)), ColorSequenceKeypoint.new(1, RGB(190, 100, 255)),
		}) or seq(th.c1, th.c2)
		local tipAtt = attach(tipPart, "VfxTip", Vector3.new(0, 0.4, 0))
		-- 1+: sparkle at the tip
		emitter(tipAtt, {
			Name = "TipSparkle", Texture = SPARK, Color = colour, Rate = 3 + lvl * 4,
			Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(0.5, 1.5 + lvl * 0.3), SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + lvl * 0.06), NumberSequenceKeypoint.new(1, 0) }),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180),
		})
		if lvl >= 2 then
			-- themed puff at the tip + light
			emitter(tipAtt, {
				Name = "TipTheme", Texture = th.tex, Color = colour, Rate = 6 + lvl * 4,
				Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(0.8, 2.2), SpreadAngle = Vector2.new(35, 35),
				Acceleration = th.tex == FIRE and Vector3.new(0, 4, 0) or Vector3.zero, Drag = 2,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 + lvl * 0.08), NumberSequenceKeypoint.new(1, 0.05) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
			})
			if th.light then
				local l = Instance.new("PointLight")
				l.Color = th.light
				l.Range = 6 + lvl * 2
				l.Brightness = 1 + lvl * 0.4
				l.Parent = tipPart
			end
		end
		if lvl >= 3 then
			-- particles flowing along the whole blank
			for i, s in ipairs({ 0.35, 0.6, 0.82 }) do
				local a = attach(handle, "VfxBlank" .. i, D * (len * s))
				emitter(a, {
					Name = "BlankFlow", Texture = th.tex == SMOKE and SPARK or th.tex, Color = colour, Rate = 2 + lvl * 2,
					Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(180, 180),
					Acceleration = th.tex == FIRE and Vector3.new(0, 3, 0) or Vector3.new(0, 0.6, 0),
					Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18 + lvl * 0.04), NumberSequenceKeypoint.new(1, 0) }),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
				})
			end
		end
		if lvl >= 4 then
			-- a ring of light pulsing out of the tip
			emitter(tipAtt, {
				Name = "TipPulse", Texture = SPARK, Color = colour, Rate = 2.5,
				Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0), LockedToPart = true,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.4 + lvl * 0.2) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
			})
			-- glow shell around the handle
			local h = attach(handle, "VfxHandle", D * 0.8)
			emitter(h, {
				Name = "HandleGlow", Texture = th.tex == FIRE and FIRE or SPARK, Color = colour, Rate = 6 + lvl,
				Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.5, 1.2), SpreadAngle = Vector2.new(180, 180),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) }),
			})
		end
		if lvl >= 5 then
			-- a beam of energy running down the rod
			local a0 = attach(handle, "BeamA", D * (len * 0.25))
			local a1 = attach(handle, "BeamB", D * (len * 0.98))
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Color = colour
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Width0, b.Width1 = 0.5, 0.2
			b.FaceCamera = true
			b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			b.TextureSpeed = 1.5
			b.TextureLength = 2
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.6) })
			b.Parent = handle
		end
		if robux then
			m:SetAttribute("Aura", th.aura or "sparkle")
			m:SetAttribute("AuraColorA", th.c1)
			m:SetAttribute("AuraColorB", th.c2)
		end
	end

	local backup = SS:FindFirstChild("RodImports") or Instance.new("Folder")
	backup.Name = "RodImports"
	backup.Parent = SS
	local done, missing = {}, {}
	for _, r in ipairs(ROD) do
		local imp = workspace:FindFirstChild(r.src) or backup:FindFirstChild(r.src)
		if not imp then table.insert(missing, r.src) continue end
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
		for k in pairs(m:GetAttributes()) do m:SetAttribute(k, nil) end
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
				c.CFrame = ALONG * CFrame.new(dx, dy, dz) * CFrame.Angles(0, math.pi, 0) * bbox:ToObjectSpace(p.CFrame)
				local matName = p.Name:gsub("^Handle_", ""):gsub("^Seg%d_", "")
				local mt = MATS[matName]
				c.Color = mt and RGB(mt[1], mt[2], mt[3]) or RGB(200, 200, 200)
				local glow = mt and mt[4] or 0
				if glow >= 1.0 then
					c.Material = Enum.Material.Neon
				elseif glow > 0 then
					c.Material = Enum.Material.Glass
					c.Transparency = 0.1
				else
					c.Material = Enum.Material.SmoothPlastic
				end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Massless, c.CastShadow = true, false, false, false, true, false
				c.TextureID = ""
				if glow == 0 and not NO_STUDS[matName] then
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
		local def = byModel[r.model]
		vfx(m, r.key, def and def.rarity or "Common", def and def.robux == true, tip, h, r.maxX)
		if imp.Parent == workspace then imp.Parent = backup end
		table.insert(done, r.key .. "=" .. n)
	end

	-- the Trident from the first batch gets its legendary VFX too
	local tri = folder:FindFirstChild("Trident Rod")
	if tri and tri:FindFirstChild("Tip") and not tri.Tip:FindFirstChild("VfxTip") then
		THEME.Trident = THEME.Pharaoh
		vfx(tri, "Trident", "Legendary", false, tri.Tip, tri.Handle, 12.35)
	end

	-- world shop displays
	local shops = workspace.GameWorld:FindFirstChild("Shops")
	local disp = shops and shops:FindFirstChild("ShopRod", true)
	local rods = disp and (disp:FindFirstChild("Rods") or disp:FindFirstChild("Guns"))
	local replaced = 0
	for _, d in ipairs(rods and rods:GetChildren() or {}) do
		local name = d.Name:gsub("^Display_", "")
		local src = folder:FindFirstChild(name)
		if src and src:GetAttribute("MeshRod") and d:IsA("Model") and not d:GetAttribute("MeshRod") then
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
	log("missing imports:", table.concat(missing, ", "))
	return ("built %d rods | displays %d"):format(#done, replaced)
end
