return function(log)
	local gw = workspace.GameWorld
	local function ext(inst)
		local lo, hi, xlo, xhi, ylo, yhi = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
		local n = 0
		for _, p in ipairs(inst:IsA("BasePart") and { inst } or inst:GetDescendants()) do
			if p:IsA("BasePart") then
				n += 1
				local cf, s = p.CFrame, p.Size
				local hz = (math.abs(cf.LookVector.Z) * s.Z + math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y) / 2
				local hx = (math.abs(cf.LookVector.X) * s.Z + math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y) / 2
				local hy = (math.abs(cf.LookVector.Y) * s.Z + math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y) / 2
				lo = math.min(lo, p.Position.Z - hz); hi = math.max(hi, p.Position.Z + hz)
				xlo = math.min(xlo, p.Position.X - hx); xhi = math.max(xhi, p.Position.X + hx)
				ylo = math.min(ylo, p.Position.Y - hy); yhi = math.max(yhi, p.Position.Y + hy)
			end
		end
		return ("n=%d x[%.0f,%.0f] y[%.0f,%.0f] z[%.0f,%.0f]"):format(n, xlo, xhi, ylo, yhi, lo, hi)
	end
	for _, name in ipairs({ "Walls", "Terrace", "Dividers", "SpawnRim", "SpawnNature", "Waterfalls" }) do
		local f = gw:FindFirstChild(name, true)
		if f then
			log(name, ext(f))
			local i = 0
			for _, c in ipairs(f:GetChildren()) do i += 1 if i <= 8 then log("   ", c.Name, c.ClassName, ext(c)) end end
			log("   children", #f:GetChildren())
		end
	end
	local z2
	for _, z in ipairs(gw.Zones:GetChildren()) do if z.Name:match("^Zone2_") then z2 = z end end
	log("Zone2 attrs")
	for k, v in pairs(z2:GetAttributes()) do log("  ", k, v) end
	for _, c in ipairs(z2:GetChildren()) do
		log(" ", c.Name, c.ClassName, ext(c))
		local i = 0
		for _, cc in ipairs(c:GetChildren()) do i += 1 if i <= 6 then log("     ", cc.Name, cc.ClassName, ext(cc)) end end
		log("     count", #c:GetChildren())
	end
	for _, c in ipairs(gw:GetChildren()) do log("GW", c.Name, c.ClassName) end
end
