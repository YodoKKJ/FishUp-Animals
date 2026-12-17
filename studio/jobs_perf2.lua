return function(log)
	local gw = workspace.GameWorld
	local shadow, unanch, touch, query, tiny, total = 0, 0, 0, 0, 0, 0
	local mats = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			total += 1
			if d.CastShadow then shadow += 1 end
			if not d.Anchored then unanch += 1 end
			if d.CanTouch then touch += 1 end
			if d.CanQuery then query += 1 end
			if d.Size.Magnitude < 3 then tiny += 1 end
			mats[d.Material.Name] = (mats[d.Material.Name] or 0) + 1
		end
	end
	log("parts", total, "shadow", shadow, "unanchored", unanch, "canTouch", touch, "canQuery", query, "tiny", tiny)
	for k, v in pairs(mats) do if v > 1000 then log(" mat", k, v) end end
	local z = gw.Zones
	for _, c in ipairs(z:GetChildren()) do
		local line = c.Name .. " " .. #c:GetDescendants() .. ":"
		for _, cc in ipairs(c:GetChildren()) do
			local n = #cc:GetDescendants()
			if n > 150 then line = line .. " " .. cc.Name .. "=" .. n end
		end
		log(line)
	end
	for _, c in ipairs(gw.Terrace:GetChildren()) do local n = #c:GetDescendants(); if n > 400 then log("Terrace", c.Name, n) end end
	for _, c in ipairs(gw.Leaderboards:GetChildren()) do log("LB", c.Name, #c:GetDescendants()) end
	local un = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d.Anchored then
			local m = d:FindFirstAncestorOfClass("Model")
			local k = (m and m:GetFullName() or d:GetFullName())
			un[k] = (un[k] or 0) + 1
		end
	end
	local i = 0
	for k, v in pairs(un) do i += 1 if i < 25 then log("unanch", k, v) end end
end
