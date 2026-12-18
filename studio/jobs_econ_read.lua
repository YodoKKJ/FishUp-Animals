return function(log)
	local Cfg = require(game.ReplicatedStorage.GameConfig)
	local Rarity = require(game.ReplicatedStorage.AnimalRarity)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	for n = 1, Cfg.ZONES do
		local folder = lib and lib:FindFirstChild("Zone" .. n)
		local c = {0,0,0,0}
		local names = {}
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			local t = Rarity[m.Name] or 1
			c[t] = (c[t] or 0) + 1
			table.insert(names, m.Name .. ":" .. t)
		end
		log(("Z%d %s powerXP=%s lvl=%s tiers=%d/%d/%d/%d"):format(n, Cfg.NAMES[n], tostring(Cfg.POWER_N[n]), tostring(Cfg.POWER_LEVEL[n]), c[1], c[2], c[3], c[4]))
	end
	return Cfg.ZONES
end
