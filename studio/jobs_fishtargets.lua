return function(log)
	local LEVELS = require(game.ReplicatedStorage.DummyConfig).LEVELS
	local KEEP = { Hinge = true, Post = true, Ring1 = true, Ring2 = true, Ring3 = true, Bullseye = true }
	local TIER_GLOW = { Epic = true, Legendary = true, Mythic = true }
	local function part(parent, name, shape, size, cf, colour, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = parent
		return p
	end
	local function fishify(model, def)
		local body = model:FindFirstChild("Body")
		local hinge = body and body:FindFirstChild("Hinge")
		local bull = body and body:FindFirstChild("Bullseye")
		if not (hinge and bull) then return false end
		local H = hinge.CFrame
		for _, c in ipairs(body:GetChildren()) do
			if not KEEP[c.Name] then c:Destroy() end
		end
		local stand = model:FindFirstChild("Stand")
		for _, c in ipairs(stand and stand:GetChildren() or {}) do
			if c.Name == "StrawPile" then c:Destroy() end
		end
		local b = H:PointToObjectSpace(bull.Position)
		local C = H * CFrame.new(b.X + 0.35, b.Y, 0)
		local col = def.color
		local belly = col:Lerp(Color3.new(1, 1, 1), 0.55)
		local fin = col:Lerp(Color3.new(0, 0, 0), 0.25)
		local glow = TIER_GLOW[def.tier]
		local post = body:FindFirstChild("Post")
		if post then
			local top = b.Y - 1.3
			post.Size = Vector3.new(post.Size.X, top, post.Size.Z)
			post.CFrame = H * CFrame.new(0, top / 2, 0)
			post.Color = Color3.fromRGB(120, 82, 52)
			post.Material = Enum.Material.Wood
		end
		part(body, "FishBody", Enum.PartType.Ball, Vector3.new(4.8, 3, 1.35), C, col)
		part(body, "FishBelly", Enum.PartType.Ball, Vector3.new(3.6, 1.5, 1.4), C * CFrame.new(-0.1, -0.62, 0), belly)
		part(body, "Tail", Enum.PartType.Block, Vector3.new(1.5, 1.5, 0.3), C * CFrame.new(2.75, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), fin, glow and Enum.Material.Neon or nil)
		part(body, "TailTip", Enum.PartType.Block, Vector3.new(0.9, 0.9, 0.32), C * CFrame.new(3.35, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), col)
		part(body, "Dorsal", Enum.PartType.Block, Vector3.new(1.8, 0.9, 0.25), C * CFrame.new(0.2, 1.4, 0) * CFrame.Angles(0, 0, math.rad(-14)), fin, glow and Enum.Material.Neon or nil)
		part(body, "Fin", Enum.PartType.Block, Vector3.new(1, 0.55, 0.2), C * CFrame.new(-0.2, -0.3, -0.72) * CFrame.Angles(0, 0, math.rad(-30)), fin)
		for _, side in ipairs({ -1, 1 }) do
			part(body, "Eye", Enum.PartType.Ball, Vector3.new(0.95, 0.95, 0.4), C * CFrame.new(-1.55, 0.45, 0.5 * side), Color3.new(1, 1, 1))
			part(body, "Pupil", Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.3), C * CFrame.new(-1.68, 0.45, 0.62 * side), Color3.fromRGB(25, 20, 30))
			part(body, "Shine", Enum.PartType.Ball, Vector3.new(0.18, 0.18, 0.1), C * CFrame.new(-1.78, 0.6, 0.74 * side), Color3.new(1, 1, 1), Enum.Material.Neon)
		end
		part(body, "Mouth", Enum.PartType.Ball, Vector3.new(0.5, 0.36, 0.7), C * CFrame.new(-2.3, -0.25, 0), Color3.fromRGB(150, 50, 60))
		-- rings sit on the fish's side, slightly in front of it
		for _, n in ipairs({ "Ring1", "Ring2", "Ring3", "Bullseye" }) do
			local r = body:FindFirstChild(n)
			if r then
				local rel = H:ToObjectSpace(r.CFrame)
				r.CFrame = H * CFrame.new(rel.Position.X + 0.25, rel.Position.Y, math.min(rel.Position.Z, -0.73 - (n == "Bullseye" and 0.15 or n == "Ring3" and 0.1 or n == "Ring2" and 0.05 or 0))) * rel.Rotation
			end
		end
		if def.tier == "Mythic" then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = col
			sp.Parent = body:FindFirstChild("FishBody")
		end
		return true
	end
	local n = 0
	for i, def in ipairs(LEVELS) do
		local m = game.ReplicatedStorage.DummyLevels:FindFirstChild(def.model)
		if m and fishify(m, def) then n += 1 end
	end
	local w = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == "TargetDummy" and d:IsA("Model") then
			local lvl = tonumber(d:GetAttribute("Level")) or 1
			if fishify(d, LEVELS[math.clamp(lvl, 1, #LEVELS)]) then w += 1 end
		end
	end
	return ("levels %d, placed %d"):format(n, w)
end
