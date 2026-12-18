local D = {}

D.MAX_LEVEL = 30

local C = Color3.fromRGB
D.LEVELS = {
	{ name = "Minnow Pond",       tier = "Common",    color = C(222, 186, 98),  price = 0,      award = 6 },
	{ name = "Sardine Pond",       tier = "Common",    color = C(170, 112, 64),  price = 380,    award = 8.4 },
	{ name = "Perch Pond",   tier = "Common",    color = C(240, 204, 72),  price = 810,    award = 11.7 },
	{ name = "Trout Pond",      tier = "Common",    color = C(150, 92, 52),   price = 1700,   award = 16.4 },
	{ name = "Bass Pond",  tier = "Common",    color = C(196, 150, 96),  price = 3800,  award = 22.9 },
	{ name = "Carp Pond", tier = "Uncommon",  color = C(255, 140, 30),  price = 8100,  award = 32.1 },
	{ name = "Catfish Pond",       tier = "Uncommon",  color = C(176, 184, 198), price = 1.7e4,    award = 44.8 },
	{ name = "Pike Pond",      tier = "Uncommon",  color = C(220, 40, 40),   price = 3.8e4,  award = 62.7 },
	{ name = "Salmon Pond",      tier = "Uncommon",  color = C(150, 160, 178), price = 8.1e4,   award = 87.7 },
	{ name = "Tuna Pond",    tier = "Uncommon",  color = C(150, 220, 255), price = 1.7e5,  award = 120 },
	{ name = "Clownfish Pond",     tier = "Rare",      color = C(84, 177, 39),   price = 3.7e5,  award = 170 },
	{ name = "Pufferfish Pond",        tier = "Rare",      color = C(40, 200, 170),  price = 8e5,  award = 240 },
	{ name = "Angelfish Pond",      tier = "Rare",      color = C(255, 80, 160),  price = 1.7e6,  award = 340 },
	{ name = "Lionfish Pond",       tier = "Rare",      color = C(60, 60, 80),    price = 3.7e6,   award = 470 },
	{ name = "Marlin Pond",      tier = "Rare",      color = C(60, 120, 220),  price = 8e6,   award = 660 },
	{ name = "Swordfish Pond",       tier = "Epic",      color = C(236, 224, 190), price = 1.7e7,  award = 920 },
	{ name = "Anglerfish Pond",      tier = "Epic",      color = C(110, 190, 80),  price = 3.7e7,  award = 1300 },
	{ name = "Jelly Fish Pond",       tier = "Epic",      color = C(120, 255, 120), price = 8e7,  award = 1800 },
	{ name = "Robo Fish Pond",       tier = "Epic",      color = C(60, 170, 255),  price = 1.7e8,  award = 2500 },
	{ name = "Crystal Koi Pond",     tier = "Epic",      color = C(190, 110, 255), price = 3.7e8, award = 3500 },
	{ name = "Lava Koi Pond",        tier = "Legendary", color = C(255, 110, 30),  price = 8e8,   award = 4900 },
	{ name = "Frost Pike Pond",       tier = "Legendary", color = C(120, 210, 255), price = 1.7e9, award = 6800 },
	{ name = "Samurai Carp Pond",     tier = "Legendary", color = C(210, 40, 50),   price = 3.7e9,  award = 9600 },
	{ name = "Golden Arowana Pond",    tier = "Legendary", color = C(255, 200, 40),  price = 7.9e9,  award = 13000 },
	{ name = "Mecha Shark Pond",      tier = "Legendary", color = C(255, 150, 30),  price = 1.7e10,  award = 19000 },
	{ name = "Dragon Fish Pond",     tier = "Mythic",    color = C(200, 30, 60),   price = 3.7e10,  award = 26000 },
	{ name = "Galaxy Manta Pond",   tier = "Mythic",    color = C(120, 70, 255),  price = 7.9e10, award = 37000 },
	{ name = "Thunder Eel Pond",     tier = "Mythic",    color = C(255, 230, 40),  price = 1.7e11, award = 51000 },
	{ name = "King Fish Pond",       tier = "Mythic",    color = C(255, 210, 60),  price = 3.7e11, award = 72000 },
	{ name = "Rainbow Leviathan Pond",  tier = "Mythic",    color = C(255, 90, 200),  price = 7.9e11, award = 100000 },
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
