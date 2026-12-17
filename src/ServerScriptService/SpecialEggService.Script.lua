local RS = game:GetService("ReplicatedStorage")

local Cfg = require(RS:WaitForChild("GameConfig"))
local T = require(RS:WaitForChild("ThrowConfig"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local SE = require(RS:WaitForChild("SpecialEggConfig"))

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("SpecialEgg")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SpecialEgg"
	remote.Parent = remotes
end

local rng = Random.new()

local function bestZone(plr)
	local z = tonumber(plr:GetAttribute("BestThrowZone")) or 0
	local prof = _G.Profile and _G.Profile.get(plr)
	local inv = prof and prof.PetInventory
	for _, e in ipairs(type(inv) == "table" and inv or {}) do
		local ez = type(e) == "table" and tonumber(e.zone) or 0
		if ez > z then z = ez end
	end
	local nest = prof and prof.NestAnimals
	for _, e in ipairs(type(nest) == "table" and nest or {}) do
		local ez = type(e) == "table" and tonumber(e.zone) or 0
		if ez > z then z = ez end
	end
	return math.clamp(math.floor(z), 1, Cfg.ZONES or 20)
end

local function rollOne(egg)
	local total = 0
	for _, a in ipairs(egg.animals) do total += a.chance end
	local r = rng:NextNumber() * total
	local pick = egg.animals[#egg.animals]
	for _, a in ipairs(egg.animals) do
		r -= a.chance
		if r <= 0 then
			pick = a
			break
		end
	end
	local _, size = Cfg.pickWeighted(T.sizeWeights(1, Cfg.SIZES), rng)
	size = math.clamp(size or 1, 1, #Cfg.SIZES)
	local mutation = Mutations.roll(rng, 1)
	local mutLuck = Mutations.luckOf(mutation) or 0
	local luck = ((1 + pick.bonus / 100) * (1 + mutLuck / 100) - 1) * 100
	local names, shown = {}, {}
	for _, a in ipairs(egg.animals) do
		names[a.species] = total / math.max(a.chance, 1e-6)
		table.insert(shown, a.species)
	end
	local odds = { species = names[pick.species] }
	local sTotal, sUp = 0, 0
	for i, s in ipairs(T.sizeWeights(1, Cfg.SIZES)) do
		sTotal += s.weight
		if i >= size then sUp += s.weight end
	end
	odds.size = sTotal / math.max(sUp, 1e-6)
	local chance = odds.species * odds.size
	local def = Mutations.byId(mutation)
	if def then
		odds.mutation = def.chance
		chance *= def.chance
	end
	luck = math.floor(luck * 100 + 0.5) / 100
	return {
		species = pick.species, tier = pick.tier, size = size, mutation = mutation, luck = luck, petLuck = luck,
		names = names, list = shown, odds = odds, chance = math.max(1, math.floor(chance + 0.5)),
	}
end

local function idle(plr, seconds)
	local deadline = os.clock() + seconds
	while plr.Parent and plr:GetAttribute("ProfileCommitBusy") and os.clock() < deadline do task.wait(0.2) end
	return plr.Parent ~= nil and not plr:GetAttribute("ProfileCommitBusy")
end

local function hatch(plr, eggId, count)
	local egg = SE.EGGS[eggId]
	if not (egg and plr.Parent and _G.Animals and _G.Animals.grant) then return false end
	if not idle(plr, 20) then return false end
	if not plr:FindFirstChildOfClass("Backpack") then return false end
	for _, a in ipairs(egg.animals) do
		if not SE.model(a.species) then
			warn("[SpecialEgg] missing model " .. tostring(a.species))
			return false
		end
	end
	local zone = bestZone(plr)
	local list = {}
	for _ = 1, count do
		local h = rollOne(egg)
		local ok, tool
		for _ = 1, 3 do
			idle(plr, 10)
			ok, tool = pcall(_G.Animals.grant, plr, zone, h.tier, h.size,
				{ species = h.species, mutation = h.mutation, luck = h.luck })
			if not ok or tool ~= nil then break end
		end
		if not ok or tool == nil then
			local P = _G.Profile
			local price = require(RS:WaitForChild("SellConfig")).price(zone, h.tier, h.size, h.luck)
			if P and P.get(plr) then P.set(plr, "Coins", (P.value(plr, "wallet", "Coins") or 0) + price) end
			tool = false
		end
		h.sold = tool == false
		table.insert(list, h)
	end
	remote:FireClient(plr, "hatched", { egg = eggId, zone = zone, list = list })
	return true
end

task.spawn(function()
	for _ = 1, 200 do
		if _G.Purchases and _G.Purchases.register then break end
		task.wait(0.1)
	end
	local Purchases = _G.Purchases
	if not (Purchases and Purchases.register) then
		warn("[SpecialEgg] PurchaseService not found - special pack offers are disabled")
		return
	end
	for eggId, egg in pairs(SE.EGGS) do
		for _, o in ipairs(egg.offers) do
			Purchases.register(o.key, o.productId, function(plr)
				return hatch(plr, eggId, o.count)
			end)
		end
	end
end)
