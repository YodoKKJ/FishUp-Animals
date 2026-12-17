return function(log)
	local zones = workspace.GameWorld.Zones
	for _, z in ipairs(zones:GetChildren()) do
		if z:IsA("Folder") then
			local slab = z:FindFirstChild("Floor") and z.Floor:FindFirstChild("FloorSlab")
			local cr = z:FindFirstChild("Crossings")
			local gy = cr and cr:GetChildren()[1] and cr:GetChildren()[1]:GetAttribute("GroundY")
			local nFloor = z:FindFirstChild("Floor") and #z.Floor:GetChildren() or 0
			local map = z:FindFirstChild("Decor") and z.Decor:FindFirstChild("Map")
			local mcf, msz
			if map then mcf, msz = map:GetBoundingBox() end
			log(z.Name, "slab", slab and tostring(slab.Position) or "-", slab and tostring(slab.Size) or "-", slab and slab.Material.Name or "-",
				"floorKids", nFloor, "groundY", tostring(gy), "cross", cr and #cr:GetChildren() or 0,
				"map", map and (tostring(mcf.Position) .. " / " .. tostring(msz)) or "-")
		end
	end
	local tz = workspace.GameWorld.ThrowZone
	local cf, sz = tz:GetBoundingBox()
	log("ThrowZone", tostring(cf.Position), tostring(sz))
	for _, c in ipairs(tz:GetChildren()) do log("  tz child", c.ClassName, c.Name) end
	local ls = workspace.GameWorld.LandSteps
	log("LandSteps kids", #ls:GetChildren())
	log("Terrain water color", tostring(workspace.Terrain.WaterColor), workspace.Terrain.WaterTransparency)
	return "ok"
end
