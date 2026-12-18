local F = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

F.LIST = {
	{ id = "Worm", name = "Worm", model = "Worm", rarity = "Common", tier = 1, price = 230, luck = 1.25, color = rgb(255, 120, 165) },
	{ id = "BreadCrumb", name = "Bread Crumb", model = "Bread Crumb", rarity = "Common", tier = 2, price = 1500, luck = 1.45, color = rgb(232, 158, 66) },
	{ id = "SweetCorn", name = "Sweet Corn", model = "Sweet Corn", rarity = "Common", tier = 3, price = 9500, luck = 1.68, color = rgb(255, 196, 30) },
	{ id = "Krill", name = "Krill", model = "Krill", rarity = "Uncommon", tier = 4, price = 6.1e4, luck = 1.95, color = rgb(255, 128, 108) },
	{ id = "CheeseCube", name = "Cheese Cube", model = "Cheese Cube", rarity = "Uncommon", tier = 5, price = 3.9e5, luck = 2.26, color = rgb(255, 208, 50) },
	{ id = "SpinnerLure", name = "Spinner Lure", model = "Spinner Lure", rarity = "Uncommon", tier = 6, price = 2.5e6, luck = 2.63, color = rgb(120, 170, 230) },
	{ id = "FlyLure", name = "Fly Lure", model = "Fly Lure", rarity = "Rare", tier = 7, price = 1.6e7, luck = 3.05, color = rgb(255, 86, 86) },
	{ id = "Sardine", name = "Sardine", model = "Sardine", rarity = "Rare", tier = 8, price = 1e8, luck = 3.54, color = rgb(60, 140, 225) },
	{ id = "GlowWorm", name = "Glow Worm", model = "Glow Worm", rarity = "Rare", tier = 9, price = 6.5e8, luck = 4.1, color = rgb(90, 215, 70) },
	{ id = "SquidChunk", name = "Squid Chunk", model = "Squid Chunk", rarity = "Epic", tier = 10, price = 4.2e9, luck = 4.76, color = rgb(205, 90, 230) },
	{ id = "GoldenSpinner", name = "Golden Spinner", model = "Golden Spinner", rarity = "Epic", tier = 11, price = 2.7e10, luck = 5.52, color = rgb(255, 186, 20) },
	{ id = "PearlBait", name = "Pearl Bait", model = "Pearl Bait", rarity = "Legendary", tier = 12, price = 1.7e11, luck = 6.4, color = rgb(255, 140, 195) },
	{ id = "CrystalLure", name = "Crystal Lure", model = "Crystal Lure", rarity = "Legendary", tier = 13, price = 1.1e12, luck = 7.43, color = rgb(150, 85, 240) },
	{ id = "RainbowLure", name = "Rainbow Lure", model = "Rainbow Lure", rarity = "Mythic", tier = 14, price = 6.9e12, luck = 8.62, color = rgb(255, 96, 180) },
	{ id = "CosmicBait", name = "Cosmic Bait", model = "Cosmic Bait", rarity = "Divine", tier = 15, price = 4.4e13, luck = 10.0, color = rgb(110, 60, 235) },
	{ id = "GoldenWorm", name = "Golden Worm", model = "Golden Worm", rarity = "Divine", tier = 16, price = 0, luck = 15, robux = true, robuxPrice = 149, productId = 3742095478, color = rgb(255, 196, 30) },
	{ id = "RoyalSquid", name = "Royal Squid", model = "Royal Squid", rarity = "Divine", tier = 17, price = 0, luck = 25, robux = true, robuxPrice = 399, productId = 3742095484, color = rgb(170, 70, 235) },
}

local byId = {}
for i, f in ipairs(F.LIST) do
	f.order = i
	byId[f.id] = f
end

function F.byId(id)
	return byId[id]
end

return F
