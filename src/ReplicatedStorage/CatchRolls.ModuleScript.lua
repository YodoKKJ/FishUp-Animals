-- What a catch turns out to be. Shared so the shop/index can show the same chances the server rolls.
--   * WHICH animal (rarity + species, and the secret): bait luck only (x the Luck pass).
--   * HOW GOOD it is (size, mutation): the rod's dice luck (x the Luck pass and the cast grade).
-- Tuned with tools/economia (sim_nova.py).
local RS = game:GetService("ReplicatedStorage")
local Mutations = require(RS:WaitForChild("MutationConfig"))

local R = {}

-- chance of each rarity with no bait (whole rarity, shared by its animals), and how much bait luck helps it
-- (chance * baitLuck ^ exponent, then normalised)
R.TIER_BASE = { 0.789, 0.20, 0.01, 0.001 }
R.TIER_BAIT_EXP = { 0, 0.4, 0.7, 1.0 }

-- sizes that can be fished (index into GameConfig.SIZES) with their base weights
R.SIZE_FROM = 2
R.SIZE_WEIGHTS = { 40, 35, 18, 6, 1 } -- Small, Normal, Large, Huge, Giant
R.SIZE_LUCK_POWER = 0.28 -- Giant gets luck ^ 0.28, the sizes between get a share of it

-- secret animals (Greek myth, models built by studio/jobs_secret_models.lua): one per band of zones, not in the index, pay a lot. The chance starts tiny in the first
-- zone of the band and grows zone by zone; the next band starts over (with a new secret).
R.SECRET_BASE = 1 / 50000
R.SECRET_STEP = 2.5
R.SECRET_BANDS = {
	{ from = 2, to = 6, species = "Golden Hind", color = Color3.fromRGB(80, 230, 120) },
	{ from = 7, to = 11, species = "Hydra", color = Color3.fromRGB(40, 200, 255) },
	{ from = 12, to = 16, species = "Cerberus", color = Color3.fromRGB(255, 140, 40) },
	{ from = 17, to = 20, species = "Cosmic Pegasus", color = Color3.fromRGB(190, 90, 255) },
}
R.SECRET_BONUS = 1900 -- % extra income: a secret earns 20x a legendary of the same zone and size
R.SECRET_TIER = 4 -- counts as Legendary for colours and tables

function R.secretBand(zone)
	for _, b in ipairs(R.SECRET_BANDS) do
		if zone >= b.from and zone <= b.to then return b end
	end
	return nil
end

function R.secretChance(zone, baitLuck)
	local b = R.secretBand(zone)
	if not b then return 0 end
	return math.min(0.5, R.SECRET_BASE * R.SECRET_STEP ^ (zone - b.from) * math.max(1, baitLuck or 1))
end

local function pick(rng, weights)
	local total = 0
	for _, w in ipairs(weights) do total += w end
	local r = rng:NextNumber() * total
	for i, w in ipairs(weights) do
		r -= w
		if r <= 0 then return i end
	end
	return #weights
end

-- chances of each rarity that exists in this zone; byTier[t] = list of species names
function R.tierChances(byTier, baitLuck)
	baitLuck = math.max(1, baitLuck or 1)
	local w, total = {}, 0
	for t = 1, #R.TIER_BASE do
		local has = byTier[t] and #byTier[t] > 0
		w[t] = has and R.TIER_BASE[t] * baitLuck ^ R.TIER_BAIT_EXP[t] or 0
		total += w[t]
	end
	for t = 1, #w do w[t] = total > 0 and w[t] / total or 0 end
	return w
end

-- returns tier, species, isSecret, chance (0..1) of that exact species
function R.rollSpecies(rng, zone, byTier, baitLuck)
	local sc = R.secretChance(zone, baitLuck)
	if sc > 0 and rng:NextNumber() < sc then
		return R.SECRET_TIER, R.secretBand(zone).species, true, sc
	end
	local w = R.tierChances(byTier, baitLuck)
	local t = pick(rng, w)
	local names = byTier[t]
	if not names or #names == 0 then return nil, nil, false, 0 end
	return t, names[rng:NextInteger(1, #names)], false, (1 - sc) * w[t] / #names
end

function R.sizeWeights(luck)
	luck = math.max(1, luck or 1)
	local n = #R.SIZE_WEIGHTS
	local out = {}
	for k, w in ipairs(R.SIZE_WEIGHTS) do
		out[k] = w * luck ^ (R.SIZE_LUCK_POWER * (k - 1) / (n - 1))
	end
	return out
end

-- returns size (index into GameConfig.SIZES) and its chance (0..1)
function R.rollSize(rng, luck)
	local w = R.sizeWeights(luck)
	local k = pick(rng, w)
	local total = 0
	for _, x in ipairs(w) do total += x end
	return R.SIZE_FROM + k - 1, w[k] / total
end

-- returns mutation id (or nil) and its chance (0..1, 1 for none)
function R.rollMutation(rng, luck)
	local id = Mutations.roll(rng, luck)
	local m = Mutations.byId(id)
	if not m then return nil, 1 end
	return id, math.min(1, Mutations.chanceOf(m, luck))
end

-- the very first catch of a new player: always something to brag about, but not the same for everyone
function R.firstCatch(rng)
	local tier = rng:NextNumber() < 0.5 and 4 or 3
	local size = rng:NextNumber() < 0.4 and 6 or 5 -- Giant or Huge
	local mutation = nil
	if rng:NextNumber() < 0.6 then
		local options = { "Diamond", "Frozen", "Lava", "Neon", "Golden" }
		mutation = options[rng:NextInteger(1, #options)]
	end
	return tier, size, mutation
end

return R
