return function(log)
	local names = {}
	for _, c in ipairs(workspace:GetChildren()) do
		if c:IsA("Model") and c.Name:match("Rod$") then
			local n = 0
			for _, d in ipairs(c:GetDescendants()) do if d:IsA("MeshPart") then n += 1 end end
			table.insert(names, c.Name .. "(" .. n .. ")")
		end
	end
	table.sort(names)
	log(#names, table.concat(names, ", "))
end
