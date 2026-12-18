local R = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

R.LIST = {
	{ id = "ToyRod", name = "Toy Rod", model = "Toy Rod", rarity = "Common", strength = 5, price = 0, color = rgb(255, 214, 40) },
	{ id = "StickRod", name = "Wooden Rod", model = "Wooden Rod", rarity = "Common", strength = 10, price = 120, color = rgb(176, 112, 60) },
	{ id = "BambooRod", name = "Bamboo Rod", model = "Bamboo Rod", rarity = "Common", strength = 25, price = 300, color = rgb(110, 200, 70) },
	{ id = "ClassicRod", name = "Classic Rod", model = "Classic Rod", rarity = "Common", strength = 50, price = 790, color = rgb(235, 50, 50) },
	{ id = "FishermanRod", name = "Fisherman Rod", model = "Fisherman Rod", rarity = "Common", strength = 100, price = 2100, color = rgb(50, 130, 255) },
	{ id = "CarbonRod", name = "Carbon Rod", model = "Carbon Rod", rarity = "Common", strength = 200, price = 5300, color = rgb(255, 140, 30) },
	{ id = "KelpRod", name = "Kelp Rod", model = "Kelp Rod", rarity = "Uncommon", strength = 400, price = 1.4e4, color = rgb(60, 190, 90) },
	{ id = "CoralRod", name = "Coral Rod", model = "Coral Rod", rarity = "Uncommon", strength = 800, price = 3.6e4, color = rgb(255, 90, 160) },
	{ id = "ShellRod", name = "Shell Rod", model = "Shell Rod", rarity = "Uncommon", strength = 1500, price = 9.4e4, color = rgb(255, 170, 130) },
	{ id = "PirateRod", name = "Pirate Rod", model = "Pirate Rod", rarity = "Uncommon", strength = 3000, price = 2.4e5, color = rgb(255, 196, 40) },
	{ id = "AnchorRod", name = "Anchor Rod", model = "Anchor Rod", rarity = "Uncommon", strength = 6000, price = 6.3e5, color = rgb(40, 90, 230) },
	{ id = "SwampRod", name = "Swamp Rod", model = "Swamp Rod", rarity = "Rare", strength = 12000, price = 1.6e6, color = rgb(120, 170, 50) },
	{ id = "DesertRod", name = "Desert Rod", model = "Desert Rod", rarity = "Rare", strength = 25000, price = 4.3e6, color = rgb(240, 180, 80) },
	{ id = "TropicalRod", name = "Tropical Rod", model = "Tropical Rod", rarity = "Rare", strength = 50000, price = 1.1e7, color = rgb(30, 200, 210) },
	{ id = "JungleRod", name = "Jungle Rod", model = "Jungle Rod", rarity = "Rare", strength = 1e5, price = 2.9e7, color = rgb(70, 170, 60) },
	{ id = "DeepSeaRod", name = "Deep Sea Rod", model = "Deep Sea Rod", rarity = "Rare", strength = 2e5, price = 7.5e7, color = rgb(30, 110, 230) },
	{ id = "IceRod", name = "Frost Rod", model = "Frost Rod", rarity = "Epic", strength = 4e5, price = 2e8, color = rgb(90, 200, 255) },
	{ id = "FossilRod", name = "Fossil Rod", model = "Fossil Rod", rarity = "Epic", strength = 8e5, price = 5.1e8, color = rgb(255, 150, 40) },
	{ id = "DinoRod", name = "Dino Rod", model = "Dino Rod", rarity = "Epic", strength = 1.6e6, price = 1.3e9, color = rgb(80, 200, 60) },
	{ id = "SharkRod", name = "Shark Rod", model = "Shark Rod", rarity = "Epic", strength = 3.2e6, price = 3.4e9, color = rgb(70, 130, 220) },
	{ id = "KrakenRod", name = "Kraken Rod", model = "Kraken Rod", rarity = "Epic", strength = 6.5e6, price = 9e9, color = rgb(220, 80, 200) },
	{ id = "EnchantedRod", name = "Fairy Rod", model = "Fairy Rod", rarity = "Legendary", strength = 1.3e7, price = 2.3e10, color = rgb(255, 110, 190) },
	{ id = "PharaohRod", name = "Pharaoh Rod", model = "Pharaoh Rod", rarity = "Legendary", strength = 2.6e7, price = 6.1e10, color = rgb(255, 200, 40) },
	{ id = "CrystalRod", name = "Crystal Rod", model = "Crystal Rod", rarity = "Legendary", strength = 5.2e7, price = 1.6e11, color = rgb(200, 110, 255) },
	{ id = "TridentRod", name = "Trident Rod", model = "Trident Rod", rarity = "Legendary", strength = 1e8, price = 4.1e11, color = rgb(255, 190, 30) },
	{ id = "LavaRod", name = "Magma Rod", model = "Magma Rod", rarity = "Mythic", strength = 2e8, price = 1.1e12, color = rgb(255, 100, 20) },
	{ id = "StormRod", name = "Thunder Rod", model = "Thunder Rod", rarity = "Mythic", strength = 4e8, price = 2.8e12, color = rgb(255, 220, 50) },
	{ id = "MechaRod", name = "Mecha Rod", model = "Mecha Rod", rarity = "Mythic", strength = 8e8, price = 7.2e12, color = rgb(240, 60, 60) },
	{ id = "GalaxyRod", name = "Galaxy Rod", model = "Galaxy Rod", rarity = "Divine", strength = 1.6e9, price = 1.9e13, color = rgb(60, 80, 230) },
	{ id = "VoidRod", name = "Void Rod", model = "Void Rod", rarity = "Divine", strength = 3.2e9, price = 4.9e13, color = rgb(190, 50, 230) },
	{ id = "RainbowLeviathanRod", name = "Rainbow Leviathan Rod", model = "Rainbow Leviathan Rod", rarity = "Divine", strength = 6.5e9, price = 1.3e14, color = rgb(255, 80, 140) },
	{ id = "DiamondRod", name = "Diamond Rod", model = "Diamond Rod", rarity = "Legendary", strength = 2.5e8, price = 0, robux = true, robuxPrice = 149, productId = 3742095487, color = rgb(70, 190, 255) },
	{ id = "VIPRod", name = "VIP Rod", model = "VIP Rod", rarity = "Legendary", strength = 3e8, price = 0, robux = true, vip = true, robuxPrice = "VIP", color = rgb(255, 205, 45) },
	{ id = "PhoenixRod", name = "Phoenix Rod", model = "Phoenix Rod", rarity = "Legendary", strength = 1.5e10, price = 0, robux = true, robuxPrice = 399, productId = 3742095493, color = rgb(255, 110, 30) },
}

local byId = {}
for i, r in ipairs(R.LIST) do
	r.tier = i
	byId[r.id] = r
end

R.DEFAULT = R.LIST[1].id

function R.byId(id)
	return byId[id]
end

return R
