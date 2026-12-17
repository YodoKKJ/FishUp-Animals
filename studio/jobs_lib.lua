return function(log)
	local ssz = game.ServerStorage.Zones
	local total = 0
	local cow
	for _, z in ipairs(ssz:GetChildren()) do
		local a = z:FindFirstChild("Animals")
		total += a and #a:GetChildren() or 0
		for _, m in ipairs(a and a:GetChildren() or {}) do if m.Name:lower():find("cow") then cow = m end end
	end
	log("zones", #ssz:GetChildren(), "animals", total)
	local z1 = ssz:GetChildren()[1]
	for _, c in ipairs(z1:GetChildren()) do log("zone child", c.Name, c.ClassName) end
	for k, v in pairs(z1:GetAttributes()) do log(" zattr", k, v) end
	log("sample", cow:GetFullName(), cow.ClassName)
	for k, v in pairs(cow:GetAttributes()) do log(" attr", k, v) end
	local cf, size = cow:GetBoundingBox()
	log(" bbox", cf, size, "pivot", cow:GetPivot(), "primary", cow.PrimaryPart)
	local n = 0
	for _, c in ipairs(cow:GetDescendants()) do
		n += 1
		if n < 70 then
			local s = c:GetFullName():gsub("^.-Animals%.", "") .. " " .. c.ClassName
			if c:IsA("BasePart") then s ..= " " .. tostring(c.Size) .. " @" .. tostring(cf:PointToObjectSpace(c.Position)) end
			log(s)
		end
	end
	log("desc", n)
end
