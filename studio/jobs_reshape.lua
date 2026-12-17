-- Shortens every sea zone (keeps the first NEW_LEN studs of each zone, deletes the rest and
-- slides the following zones forward), removes the walker tunnels ("Crossings"), the old
-- sea props / tints / waterfalls and the terrain water. Run once (guarded by an attribute).
-- DRY = true only counts.
return function(log)
	local DRY = false
	local gw = workspace.GameWorld
	if gw:GetAttribute("Reshaped") then return "already reshaped" end

	local ZONES = 20
	local Z0 = -108
	local function lenOld(n) return 200 + (n - 1) * 20 end
	local function removedOf(n) return 12 * math.floor((70 + 10 * (n - 1)) / 12 + 0.5) end
	local topOld, shift = {}, {}
	do
		local t, s = Z0, 0
		for n = 1, ZONES do
			topOld[n] = t
			shift[n] = s
			t -= lenOld(n)
			s += removedOf(n)
		end
		topOld[ZONES + 1] = t
		shift[ZONES + 1] = s
	end
	local END = topOld[ZONES + 1]

	local function zoneOfOld(z)
		if z > Z0 then return 0 end
		for n = 1, ZONES do
			if z > topOld[n + 1] then return n end
		end
		return ZONES + 1
	end
	-- the bottom slice (removedOf(n) studs) of each zone disappears; everything below slides up
	local function mapEdge(z)
		local n = zoneOfOld(z)
		if n == 0 then return z end
		if n > ZONES then return z + shift[ZONES + 1] end
		local bot = topOld[n + 1]
		if z > bot + removedOf(n) + 1 then return z + shift[n] end
		if z <= bot + 1 then return z + shift[n + 1] end
		return bot + 1 + shift[n + 1]
	end
	local function mapPoint(z)
		local n = zoneOfOld(z)
		if n == 0 then return z end
		if n > ZONES then return z + shift[ZONES + 1] end
		local bot = topOld[n + 1]
		if z > bot + removedOf(n) + 1 then return z + shift[n] end
		if z <= bot + 1 then return z + shift[n + 1] end
		return nil
	end

	-- 0) backup
	local SS = game:GetService("ServerStorage")
	if not DRY and not SS:FindFirstChild("GameWorld_Backup") then
		local b = gw:Clone()
		b.Name = "GameWorld_Backup"
		b.Parent = SS
		log("backup made", #b:GetDescendants())
	end

	-- 1) remember ground heights, delete tunnels / old sea stuff
	local deleted = 0
	for _, z in ipairs(gw.Zones:GetChildren()) do
		local cr = z:FindFirstChild("Crossings")
		if cr then
			local m = cr:FindFirstChildWhichIsA("Model")
			local gy = m and m:GetAttribute("GroundY")
			if gy and not DRY then z:SetAttribute("GroundY", gy) end
			deleted += #cr:GetDescendants()
			if not DRY then cr:Destroy() end
		end
		local sea = z:FindFirstChild("Sea")
		if sea then deleted += #sea:GetDescendants() if not DRY then sea:Destroy() end end
		local fl = z:FindFirstChild("Floor")
		local tiles = fl and fl:FindFirstChild("FloorSlabTiles")
		if tiles then deleted += #tiles:GetDescendants() if not DRY then tiles:Destroy() end end
		local decor = z:FindFirstChild("Decor")
		local lane = decor and decor:FindFirstChild("LaneDecor")
		if lane then
			for _, c in ipairs(lane:GetChildren()) do
				local p = c:IsA("BasePart") and c.Position or (c:IsA("Model") and c:GetPivot().Position)
				if p and math.abs(p.X - 1500) < 56 then
					deleted += 1 + #c:GetDescendants()
					if not DRY then c:Destroy() end
				end
			end
		end
	end
	local falls = gw:FindFirstChild("Waterfalls")
	if falls then deleted += #falls:GetDescendants() if not DRY then falls:Destroy() end end
	log("removed (tunnels, props, tiles)", deleted)

	-- 2) slide / cut everything
	local moved, cut, clipped = 0, 0, 0
	local function zExtent(p)
		local cf, s = p.CFrame, p.Size
		return (math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z) / 2
	end
	local function zAxis(p)
		local cf = p.CFrame
		if math.abs(cf.RightVector.Z) > 0.999 then return "X" end
		if math.abs(cf.UpVector.Z) > 0.999 then return "Y" end
		if math.abs(cf.LookVector.Z) > 0.999 then return "Z" end
		return nil
	end

	local function doPart(p)
		local z = p.Position.Z
		local hz = zExtent(p)
		if hz > 10 then
			local lo, hi = mapEdge(z - hz), mapEdge(z + hz)
			local newLen = hi - lo
			local ax = zAxis(p)
			if newLen < 0.5 then
				cut += 1
				if not DRY then p:Destroy() end
				return
			end
			if math.abs(newLen - 2 * hz) > 0.05 then
				if not ax then
					-- rotated long part: just move by its centre
					local nz = mapPoint(z)
					if not nz then cut += 1 if not DRY then p:Destroy() end return end
					if not DRY then p.CFrame = p.CFrame + Vector3.new(0, 0, nz - z) end
					moved += 1
					return
				end
				clipped += 1
				if not DRY then
					local s = p.Size
					local cf = p.CFrame
					if ax == "X" then p.Size = Vector3.new(newLen, s.Y, s.Z)
					elseif ax == "Y" then p.Size = Vector3.new(s.X, newLen, s.Z)
					else p.Size = Vector3.new(s.X, s.Y, newLen) end
					p.CFrame = cf.Rotation + Vector3.new(cf.X, cf.Y, (lo + hi) / 2)
				end
			else
				if not DRY and lo ~= z - hz then p.CFrame = p.CFrame + Vector3.new(0, 0, lo - (z - hz)) end
				if lo ~= z - hz then moved += 1 end
			end
			return
		end
		local nz = mapPoint(z)
		if not nz then
			cut += 1
			if not DRY then p:Destroy() end
		elseif nz ~= z then
			moved += 1
			if not DRY then p.CFrame = p.CFrame + Vector3.new(0, 0, nz - z) end
		end
	end

	local function walk(inst)
		if inst:IsA("Model") and inst ~= gw then
			local ok, cf, size = pcall(function() local a, b = inst:GetBoundingBox() return a, b end)
			if ok and cf and size and size.Z < 40 and size.X < 60 then
				-- a prop: move or delete as one piece
				local z = cf.Position.Z
				local nz = mapPoint(z)
				if not nz then
					cut += 1
					if not DRY then inst:Destroy() end
				elseif nz ~= z then
					moved += 1
					if not DRY then inst:PivotTo(inst:GetPivot() + Vector3.new(0, 0, nz - z)) end
				end
				return
			end
		end
		if inst:IsA("BasePart") then
			doPart(inst)
			return
		end
		for _, c in ipairs(inst:GetChildren()) do walk(c) end
	end
	for _, c in ipairs(gw:GetChildren()) do walk(c) end
	log(("moved %d, cut %d, clipped %d"):format(moved, cut, clipped))

	-- 3) terrain water out of the corridor
	if not DRY then
		local t = workspace.Terrain
		for z = Z0, END - 64, -512 do
			local region = Region3.new(Vector3.new(1400, -130, z - 520), Vector3.new(1600, 40, z + 8)):ExpandToGrid(4)
			t:ReplaceMaterial(region, 4, Enum.Material.Water, Enum.Material.Air)
		end
		gw:SetAttribute("Reshaped", true)
	end
	return ("done, end was %d now %d"):format(END, END + shift[ZONES + 1])
end
