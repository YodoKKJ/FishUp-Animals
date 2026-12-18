-- Sanity check of the catch rules with the real modules (edit mode, no Play needed).
return function(log)
	local RS = game.ReplicatedStorage
	local function fresh0(m) local c = m:Clone() c.Parent = m.Parent local r = require(c) c:Destroy() return r end
	local R = require(RS.CatchRolls)
	local SL = fresh0(RS.ShotLuck)
	local Rods = require(RS.RodConfig)
	local Foods = require(RS.FoodConfig)
	local function fresh(m) local c = m:Clone() c.Parent = m.Parent local r = require(c) c:Destroy() return r end
	local Cfg = fresh(RS.GameConfig)
	local rng = Random.new(7)
	local byTier = { { "a", "b", "c", "d" }, { "e", "f" }, { "g" }, { "h" } }
	local N = 100000
	for _, bait in ipairs({ 1, Foods.LIST[15].luck, 25 }) do
		local c = { 0, 0, 0, 0 }
		for _ = 1, N do
			local t = R.rollSpecies(rng, 1, byTier, bait)
			c[t] += 1
		end
		log(("bait x%g: common %.1f%% unc %.1f%% rare %.2f%% legend %.3f%%"):format(bait, c[1] / N * 100, c[2] / N * 100, c[3] / N * 100, c[4] / N * 100))
	end
	for _, z in ipairs({ 2, 4, 6, 7, 11, 20 }) do
		log(("secret zone %d: no bait 1 in %d, best coin bait 1 in %d"):format(z, math.floor(1 / R.secretChance(z, 1)), math.floor(1 / R.secretChance(z, Foods.LIST[15].luck))))
	end
	for _, id in ipairs({ "EnchantedRod", "PharaohRod", "MechaRod", "VoidRod", "RainbowLeviathanRod", "DiamondRod", "VIPRod", "PhoenixRod" }) do
		local set = SL.diceFor(id)
		local giant, mut, gold = 0, 0, 0
		local n = 20000
		for _ = 1, n do
			local _, luck = SL.roll(rng, set)
			luck *= 1.1 * SL.rodLuck(id)
			local size = R.rollSize(rng, luck)
			local m = R.rollMutation(rng, luck)
			if size == 6 then giant += 1 end
			if m then mut += 1 end
			if m == "Golden" then gold += 1 end
		end
		log(("%-20s %d dice [%s]: giant %.1f%% mutation %.1f%% golden %.2f%%"):format(id, #set, table.concat(set, ","), giant / n * 100, mut / n * 100, gold / n * 100))
	end
	-- every coin rod has different dice
	local prev, same = nil, 0
	for _, d in ipairs(Rods.LIST) do
		if not d.robux then
			local k = table.concat(SL.diceFor(d.id), ",")
			if k == prev then same += 1 end
			prev = k
		end
	end
	log("coin rods with the same dice as the previous one: " .. same)
	log(("levelOf: 0->%d, %d->%d, %d->%d"):format(Cfg.levelOf(0), Cfg.POWER_N[5], Cfg.levelOf(Cfg.POWER_N[5]), Cfg.POWER_N[20], Cfg.levelOf(Cfg.POWER_N[20])))
	local lv, have, need = Cfg.levelProgress((Cfg.POWER_N[3] + Cfg.POWER_N[4]) / 2)
	log(("halfway zone 3->4: level %d, %d/%d"):format(lv, have, need))
	log(("income zone 1 small common %.2f/s, zone 20 giant legendary %.3g/s"):format(Cfg.animalIncome(1, 2, 1), Cfg.animalIncome(20, 6, 4)))
	local special = require(RS.SpecialEggConfig)
	log("secret model found: " .. tostring(special.model("Wild Secret") ~= nil) .. ", isSecret " .. tostring(special.isSecret("Cosmic Secret")))
	log(("first catch samples: %s"):format((function()
		local t = {}
		for i = 1, 6 do
			local a, b, c = R.firstCatch(rng)
			table.insert(t, a .. "/" .. b .. "/" .. tostring(c))
		end
		return table.concat(t, "  ")
	end)()))
	return "ok"
end
