local D = {}

D.MAX_LEVEL = 30

local C = Color3.fromRGB
D.LEVELS = {
	{ name = "Minnow Pond",       tier = "Common",    color = C(222, 186, 98),  price = 0,      award = 6 },
	{ name = "Sardine Pond",       tier = "Common",    color = C(170, 112, 64),  price = 490,    award = 9.1 },
	{ name = "Perch Pond",   tier = "Common",    color = C(240, 204, 72),  price = 1100,    award = 13.7 },
	{ name = "Trout Pond",      tier = "Common",    color = C(150, 92, 52),   price = 2600,   award = 20.8 },
	{ name = "Bass Pond",  tier = "Common",    color = C(196, 150, 96),  price = 6100,  award = 31.5 },
	{ name = "Carp Pond", tier = "Uncommon",  color = C(255, 140, 30),  price = 1.4e4,  award = 47.6 },
	{ name = "Catfish Pond",       tier = "Uncommon",  color = C(176, 184, 198), price = 3.3e4,    award = 72 },
	{ name = "Pike Pond",      tier = "Uncommon",  color = C(220, 40, 40),   price = 7.6e4,  award = 110 },
	{ name = "Salmon Pond",      tier = "Uncommon",  color = C(150, 160, 178), price = 1.8e5,   award = 160 },
	{ name = "Tuna Pond",    tier = "Uncommon",  color = C(150, 220, 255), price = 4.1e5,  award = 250 },
	{ name = "Clownfish Pond",     tier = "Rare",      color = C(84, 177, 39),   price = 9.4e5,  award = 380 },
	{ name = "Pufferfish Pond",        tier = "Rare",      color = C(40, 200, 170),  price = 2.2e6,  award = 570 },
	{ name = "Angelfish Pond",      tier = "Rare",      color = C(255, 80, 160),  price = 5.1e6,  award = 860 },
	{ name = "Lionfish Pond",       tier = "Rare",      color = C(60, 60, 80),    price = 1.2e7,   award = 1300 },
	{ name = "Marlin Pond",      tier = "Rare",      color = C(60, 120, 220),  price = 2.7e7,   award = 2000 },
	{ name = "Swordfish Pond",       tier = "Epic",      color = C(236, 224, 190), price = 6.3e7,  award = 3000 },
	{ name = "Anglerfish Pond",      tier = "Epic",      color = C(110, 190, 80),  price = 1.5e8,  award = 4500 },
	{ name = "Jelly Fish Pond",       tier = "Epic",      color = C(120, 255, 120), price = 3.4e8,  award = 6900 },
	{ name = "Robo Fish Pond",       tier = "Epic",      color = C(60, 170, 255),  price = 7.9e8,  award = 10000 },
	{ name = "Crystal Koi Pond",     tier = "Epic",      color = C(190, 110, 255), price = 1.8e9, award = 16000 },
	{ name = "Lava Koi Pond",        tier = "Legendary", color = C(255, 110, 30),  price = 4.2e9,   award = 16000 },
	{ name = "Frost Pike Pond",       tier = "Legendary", color = C(120, 210, 255), price = 9.8e9, award = 17000 },
	{ name = "Samurai Carp Pond",     tier = "Legendary", color = C(210, 40, 50),   price = 2.3e10,  award = 18000 },
	{ name = "Golden Arowana Pond",    tier = "Legendary", color = C(255, 200, 40),  price = 5.3e10,  award = 19000 },
	{ name = "Mecha Shark Pond",      tier = "Legendary", color = C(255, 150, 30),  price = 1.2e11,  award = 20000 },
	{ name = "Dragon Fish Pond",     tier = "Mythic",    color = C(200, 30, 60),   price = 2.8e11,  award = 21000 },
	{ name = "Galaxy Manta Pond",   tier = "Mythic",    color = C(120, 70, 255),  price = 6.6e11, award = 22000 },
	{ name = "Thunder Eel Pond",     tier = "Mythic",    color = C(255, 230, 40),  price = 1.5e12, award = 23000 },
	{ name = "King Fish Pond",       tier = "Mythic",    color = C(255, 210, 60),  price = 3.6e12, award = 24000 },
	{ name = "Rainbow Leviathan Pond",  tier = "Mythic",    color = C(255, 90, 200),  price = 8.2e12, award = 26000 },
}
for i, e in ipairs(D.LEVELS) do
	e.level = i
	e.model = ("Level%02d"):format(i)
end

local function clamp(level)
	return math.clamp(math.floor(tonumber(level) or 1), 1, D.MAX_LEVEL)
end

function D.get(level) return D.LEVELS[clamp(level)] end
function D.award(level) return D.get(level).award end

function D.upgradePrice(level)
	local nxt = D.LEVELS[clamp(level) + 1]
	return nxt and nxt.price or math.huge
end

function D.model(level)
	local folder = script.Parent:FindFirstChild("DummyLevels")
	return folder and folder:FindFirstChild(D.get(level).model) or nil
end

return D
