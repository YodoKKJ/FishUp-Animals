-- Gives every land animal fish features: a dorsal fin, two side (pectoral) fins, a forked tail fin
-- and gill slits. Parts are named so AnimalRig animates them (TailFin* wags with the tail).
-- Re-runnable: parts tagged FishFin are removed first. Sea animals that already have fins are skipped.
return function(log)
	local zones = game.ServerStorage.Zones
	local RGB = Color3.fromRGB
	local AQUA = RGB(70, 195, 240)
	local SKIP_NAME = { "shark", "whale", "dolphin", "fish", "orca", "eel", "ray", "seal", "squid", "octopus", "jelly", "crab", "lobster", "turtle", "seahorse", "narwhal", "manatee", "walrus", "penguin" }

	local function isSea(m)
		local n = m.Name:lower()
		for _, w in ipairs(SKIP_NAME) do
			if n:find(w) then return true end
		end
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and not p:GetAttribute("FishFin") then
				local pn = p.Name:lower()
				if pn:find("fin") and not pn:find("finger") or pn:find("fluke") then return true end
			end
		end
		return false
	end

	local function rootOf(m)
		local name = m:GetAttribute("RootPart")
		local r = name and m:FindFirstChild(name, true)
		if r and r:IsA("BasePart") then return r end
		if m.PrimaryPart then return m.PrimaryPart end
		local best, vol = nil, 0
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				local v = p.Size.X * p.Size.Y * p.Size.Z
				if v > vol then best, vol = p, v end
			end
		end
		return best
	end

	local function headOf(m)
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.Name:lower() == "head" then return p end
		end
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and p.Name:lower():find("head") then return p end
		end
		return nil
	end

	local function add(m, class, name, size, cf, colour)
		local p = Instance.new(class)
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = colour
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Massless = true
		p:SetAttribute("FishFin", true)
		p.Parent = m
		return p
	end

	local done, skipped = 0, {}
	for _, zone in ipairs(zones:GetChildren()) do
		local animals = zone:FindFirstChild("Animals")
		for _, m in ipairs(animals and animals:GetChildren() or {}) do
			for _, p in ipairs(m:GetDescendants()) do
				if p:GetAttribute("FishFin") then p:Destroy() end
			end
			if isSea(m) then table.insert(skipped, m.Name) continue end
			local root = rootOf(m)
			if not root then table.insert(skipped, m.Name .. "(noroot)") continue end
			-- frame: -Z = where the head is, Y = up
			local head = headOf(m)
			local up = Vector3.yAxis
			local fwd = -root.CFrame.LookVector
			if head then
				local d = (head.Position - root.Position) * Vector3.new(1, 0, 1)
				if d.Magnitude > 0.05 then fwd = d.Unit end
			end
			fwd = (fwd * Vector3.new(1, 0, 1)).Unit
			local F = CFrame.lookAt(root.Position, root.Position + fwd, up)
			-- body extents in that frame (all parts) and the root's own size
			local minZ, maxZ, maxY, minY = math.huge, -math.huge, -math.huge, math.huge
			for _, p in ipairs(m:GetDescendants()) do
				if p:IsA("BasePart") then
					local c = F:PointToObjectSpace(p.Position)
					local e = p.Size.Magnitude / 2 * 0.6
					minZ, maxZ = math.min(minZ, c.Z - e), math.max(maxZ, c.Z + e)
					minY, maxY = math.min(minY, c.Y - e), math.max(maxY, c.Y + e)
				end
			end
			local rs = root.Size
			local rx = math.abs(F:VectorToObjectSpace(root.CFrame.RightVector).X) > 0.7 and rs.X or rs.Z
			local rz = math.abs(F:VectorToObjectSpace(root.CFrame.LookVector).Z) > 0.7 and rs.Z or rs.X
			local hx, hy, hz = rx / 2, rs.Y / 2, rz / 2
			local H = maxY - minY
			local t = math.clamp(rx * 0.09, 0.06, 0.25)
			local base = root.Color
			local fin = base:Lerp(AQUA, 0.6)
			local finDark = fin:Lerp(Color3.new(0, 0, 0), 0.2)

			-- dorsal fin: a wedge standing on the back, tall edge at the rear (rear = +Z)
			local dh = math.clamp(H * 0.32, 0.25, 3)
			local dl = math.clamp(hz * 1.3, 0.3, 4)
			add(m, "WedgePart", "DorsalFin", Vector3.new(t, dh, dl), F * CFrame.new(0, hy + dh / 2 - 0.02, hz * 0.15), fin)
			add(m, "Part", "DorsalFinEdge", Vector3.new(t * 1.05, dh * 0.92, math.max(0.05, dl * 0.1)), F * CFrame.new(0, hy + dh * 0.46, hz * 0.15 + dl * 0.45), finDark)

			-- side fins, swept back and angled down
			for _, s in ipairs({ -1, 1 }) do
				local sl = math.clamp(hz * 0.8, 0.2, 2.5)
				local sh = math.clamp(hy * 0.9, 0.15, 2)
				add(m, "WedgePart", (s < 0 and "Left" or "Right") .. "SideFin",
					Vector3.new(t, sh, sl),
					F * CFrame.new(s * hx, -hy * 0.3, -hz * 0.3) * CFrame.Angles(0, 0, -s * math.rad(120)) * CFrame.new(0, sh / 2, 0),
					fin)
				-- gill slits on the front of the body
				for k = 1, 2 do
					add(m, "Part", (s < 0 and "Left" or "Right") .. "Gill" .. k,
						Vector3.new(0.03, math.clamp(hy * 1.1, 0.12, 1.6), math.clamp(hz * 0.06, 0.03, 0.15)),
						F * CFrame.new(s * (hx + 0.012), hy * 0.05, -hz * 0.75 + (k - 1) * hz * 0.18),
						base:Lerp(Color3.new(0, 0, 0), 0.5))
				end
			end

			-- forked tail fin at the very back
			local tl = math.clamp(H * 0.38, 0.25, 3)
			local rear = maxZ - 0.05
			local ty = hy * 0.1
			for _, s in ipairs({ 1, -1 }) do
				add(m, "Part", s > 0 and "TailFinTop" or "TailFinBottom",
					Vector3.new(t, tl, math.clamp(tl * 0.45, 0.12, 1.4)),
					F * CFrame.new(0, ty, rear) * CFrame.Angles(math.rad(40) * s, 0, 0) * CFrame.new(0, s * tl * 0.45, 0),
					fin)
			end
			add(m, "Part", "TailFinBase", Vector3.new(t * 1.4, math.clamp(tl * 0.35, 0.1, 1), math.clamp(tl * 0.35, 0.1, 1)), F * CFrame.new(0, ty, rear), finDark)
			done += 1
		end
	end
	log("skipped (sea or no root):", table.concat(skipped, ", "))
	return ("fins added to %d animals"):format(done)
end
