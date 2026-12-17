return function(log)
	local out = {}
	for _, c in ipairs(workspace:GetChildren()) do
		if c:IsA("Model") and c.Name:match("^Pond%d%d$") then
			local n, marker = 0, false
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("MeshPart") then n += 1 if d.Name:find("OriginMarker") then marker = true end end
			end
			table.insert(out, c.Name .. "(" .. n .. (marker and "" or ",NOMARKER") .. ")")
		end
	end
	table.sort(out)
	local s = workspace:FindFirstChild("Pond11")
	if s then for _, d in ipairs(s:GetDescendants()) do if d:IsA("MeshPart") then log(" part", d.Name) end end end
	return #out .. " " .. table.concat(out, ", ")
end
