local RS = game:GetService("ReplicatedStorage")

local M = {}

M.EGGS = {
	StarPirate = {
		name = "Star Pirate Egg",
		atlas = "rbxassetid://126879941691280",
		eggCell = 6,
		animals = {
			{ species = "Pirate Kitty", tier = 1, chance = 45, bonus = 10, cell = 1, color = Color3.fromRGB(70, 170, 255) },
			{ species = "Pirate Parrot", tier = 2, chance = 30, bonus = 75, cell = 2, color = Color3.fromRGB(70, 220, 90) },
			{ species = "Pirate Pup", tier = 3, chance = 17, bonus = 200, cell = 3, color = Color3.fromRGB(40, 205, 230) },
			{ species = "Shark Captain", tier = 4, chance = 6, bonus = 100, cell = 4, color = Color3.fromRGB(255, 200, 40) },
			{ species = "Kraken Captain", tier = 4, chance = 2, bonus = 400, cell = 5, color = Color3.fromRGB(255, 140, 40) },
		},
		offers = {
			{ key = "StarPirate_x1", count = 1, productId = 3742095502, price = 79, old = 99 },
			{ key = "StarPirate_x3", count = 3, productId = 3742095510, price = 199, old = 297 },
			{ key = "StarPirate_x10", count = 10, productId = 3742095518, price = 499, old = 990 },
			{ key = "StarPirate_x25", count = 25, productId = 3742095524, price = 1199, old = 2475 },
		},
	},
}

-- secret animals (see CatchRolls.SECRET_BANDS): caught while fishing, not in the index, models in
-- ReplicatedStorage.SpecialEggs.Secrets.Animals (placeholder cubes made by studio/jobs_secrets.lua for now)
M.SECRET_ID = "Secrets"
local secretSet
local function secretOf(species)
	if not secretSet then
		secretSet = {}
		local ok, Rolls = pcall(require, RS:WaitForChild("CatchRolls"))
		for _, b in ipairs(ok and Rolls.SECRET_BANDS or {}) do secretSet[b.species] = b end
	end
	return secretSet[species]
end
M.isSecret = function(species) return type(species) == "string" and secretOf(species) ~= nil end

function M.find(species)
	if type(species) ~= "string" then return nil end
	local secret = secretOf(species)
	if secret then return M.SECRET_ID, { species = species, tier = 4, chance = 0, bonus = 0, color = secret.color } end
	for id, egg in pairs(M.EGGS) do
		for _, a in ipairs(egg.animals) do
			if a.species == species then return id, a end
		end
	end
	return nil
end

function M.model(species)
	local id = M.find(species)
	if not id then return nil end
	local root = RS:FindFirstChild("SpecialEggs")
	local egg = root and root:FindFirstChild(id)
	local animals = egg and egg:FindFirstChild("Animals")
	return animals and animals:FindFirstChild(species)
end

function M.icon(img, egg, n)
	img.Image = egg.atlas
	img.ImageRectOffset = Vector2.new(((n - 1) % 4) * 256, math.floor((n - 1) / 4) * 256)
	img.ImageRectSize = Vector2.new(256, 256)
end

return M
