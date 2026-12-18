return function(log)
	local Rarity = require(game.ReplicatedStorage.AnimalRarity)
	local zones = game.ServerStorage:FindFirstChild("Zones")
	local list = zones and zones:GetChildren() or {}
	table.sort(list, function(a, b) return (a:GetAttribute("Index") or 0) < (b:GetAttribute("Index") or 0) end)
	for _, z in ipairs(list) do
		local a = z:FindFirstChild("Animals")
		local c, names = {0,0,0,0}, {}
		for _, m in ipairs(a and a:GetChildren() or {}) do
			local t = Rarity[m.Name] or 1
			c[t] += 1
			table.insert(names, m.Name .. t)
		end
		log(("%s idx=%s power=%s n=%d tiers=%d/%d/%d/%d"):format(z.Name, tostring(z:GetAttribute("Index")), tostring(z:GetAttribute("Power")), #names, c[1], c[2], c[3], c[4]))
	end
	return #list
end
