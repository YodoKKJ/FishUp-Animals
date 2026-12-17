return function(log)
	local seen = {}
	for _, t in ipairs(workspace.GameWorld:GetDescendants()) do
		if t:IsA("Texture") then
			local k = t.Texture .. " " .. t.Parent.Name
			if not seen[k] then seen[k] = true log(t.Texture, t.Parent.Name, t.Parent.Parent.Name, t.Face.Name, t.StudsPerTileU, t.Transparency, tostring(t.Color3)) end
		end
	end
	local z2 = workspace.GameWorld.Zones:FindFirstChild("Zone2_Forest")
	local tile = z2.Floor.FloorSlabTiles:GetChildren()[1]
	log("tile", tile.ClassName, tile.Size, tile.Material.Name, tostring(tile.Color))
	for _, c in ipairs(tile:GetChildren()) do log(" tilechild", c.ClassName, c.Name, c:IsA("Decal") and c.Texture or "") end
	local wallTile = workspace.GameWorld.Walls:FindFirstChildWhichIsA("Folder"):FindFirstChildWhichIsA("BasePart")
	log("walltile", wallTile.ClassName, wallTile.Size, wallTile.Material.Name, tostring(wallTile.Color))
	for _, c in ipairs(wallTile:GetChildren()) do log(" wchild", c.ClassName, c.Name, c:IsA("Decal") and c.Texture or "") end
	for _, z in ipairs(workspace.GameWorld.Zones:GetChildren()) do
		local a = z:GetAttributes()
		local s = z.Name
		for k, v in pairs(a) do s = s .. " " .. k .. "=" .. tostring(v) end
		local cr = z:FindFirstChild("Crossings")
		local gy = cr and cr:FindFirstChildWhichIsA("Model") and cr:FindFirstChildWhichIsA("Model"):GetAttribute("GroundY")
		log(s, "GroundY", gy)
	end
	local tints = 0
	for _, d in ipairs(workspace.GameWorld:GetDescendants()) do if d.Name == "SeaTint" then tints += 1 if tints < 3 then log("tint at", d:GetFullName()) end end end
	log("tints", tints)
end
