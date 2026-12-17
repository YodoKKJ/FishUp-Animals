return function(log)
	for _, c in ipairs(workspace:GetChildren()) do
		local n = 0
		for _, d in ipairs(c:GetDescendants()) do if d:IsA("MeshPart") then n += 1 end end
		if n > 0 or c.Name:find("Rod") then
			local cf, size = c:IsA("Model") and c:GetBoundingBox() or CFrame.new(), Vector3.zero
			if c:IsA("Model") then cf, size = c:GetBoundingBox() end
			log(c.Name, c.ClassName, "meshparts", n, "bbox", size, "at", cf.Position)
			if c.Name:find("Rod") then
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("MeshPart") then log("   ", d:GetFullName():gsub("^Workspace%.", ""), d.Size, "@", cf:PointToObjectSpace(d.Position), tostring(d.Color), d.MeshId ~= "" and "mesh" or "nomesh", d.TextureID) end
				end
			end
		end
	end
end
