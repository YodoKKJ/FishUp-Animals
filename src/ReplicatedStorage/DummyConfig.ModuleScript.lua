local D = {}

D.MAX_LEVEL = 30

local C = Color3.fromRGB
D.LEVELS = {
	{ name = "Minnow Pond",       tier = "Common",    color = C(222, 186, 98),  price = 0,      award = 2 },
	{ name = "Sardine Pond",       tier = "Common",    color = C(170, 112, 64),  price = 2e3,    award = 3.7 },
	{ name = "Perch Pond",   tier = "Common",    color = C(240, 204, 72),  price = 8e3,    award = 6.8 },
	{ name = "Trout Pond",      tier = "Common",    color = C(150, 92, 52),   price = 32e3,   award = 12.7 },
	{ name = "Bass Pond",  tier = "Common",    color = C(196, 150, 96),  price = 130e3,  award = 23.4 },
	{ name = "Carp Pond", tier = "Uncommon",  color = C(255, 140, 30),  price = 510e3,  award = 43.3 },
	{ name = "Catfish Pond",       tier = "Uncommon",  color = C(176, 184, 198), price = 2e6,    award = 80 },
	{ name = "Pike Pond",      tier = "Uncommon",  color = C(220, 40, 40),   price = 8.2e6,  award = 148 },
	{ name = "Salmon Pond",      tier = "Uncommon",  color = C(150, 160, 178), price = 33e6,   award = 274 },
	{ name = "Tuna Pond",    tier = "Uncommon",  color = C(150, 220, 255), price = 130e6,  award = 508 },
	{ name = "Clownfish Pond",     tier = "Rare",      color = C(84, 177, 39),   price = 520e6,  award = 939 },
	{ name = "Pufferfish Pond",        tier = "Rare",      color = C(40, 200, 170),  price = 2.1e9,  award = 1740 },
	{ name = "Angelfish Pond",      tier = "Rare",      color = C(255, 80, 160),  price = 8.4e9,  award = 3210 },
	{ name = "Lionfish Pond",       tier = "Rare",      color = C(60, 60, 80),    price = 34e9,   award = 5950 },
	{ name = "Marlin Pond",      tier = "Rare",      color = C(60, 120, 220),  price = 64e9,   award = 6420 },
	{ name = "Swordfish Pond",       tier = "Epic",      color = C(236, 224, 190), price = 120e9,  award = 6940 },
	{ name = "Anglerfish Pond",      tier = "Epic",      color = C(110, 190, 80),  price = 230e9,  award = 7490 },
	{ name = "Jelly Fish Pond",       tier = "Epic",      color = C(120, 255, 120), price = 440e9,  award = 8090 },
	{ name = "Robo Fish Pond",       tier = "Epic",      color = C(60, 170, 255),  price = 830e9,  award = 8740 },
	{ name = "Crystal Koi Pond",     tier = "Epic",      color = C(190, 110, 255), price = 1.6e12, award = 9440 },
	{ name = "Lava Koi Pond",        tier = "Legendary", color = C(255, 110, 30),  price = 3e12,   award = 10200 },
	{ name = "Frost Pike Pond",       tier = "Legendary", color = C(120, 210, 255), price = 5.7e12, award = 11000 },
	{ name = "Samurai Carp Pond",     tier = "Legendary", color = C(210, 40, 50),   price = 11e12,  award = 11900 },
	{ name = "Golden Arowana Pond",    tier = "Legendary", color = C(255, 200, 40),  price = 21e12,  award = 12800 },
	{ name = "Mecha Shark Pond",      tier = "Legendary", color = C(255, 150, 30),  price = 39e12,  award = 13900 },
	{ name = "Dragon Fish Pond",     tier = "Mythic",    color = C(200, 30, 60),   price = 74e12,  award = 15000 },
	{ name = "Galaxy Manta Pond",   tier = "Mythic",    color = C(120, 70, 255),  price = 140e12, award = 16200 },
	{ name = "Thunder Eel Pond",     tier = "Mythic",    color = C(255, 230, 40),  price = 270e12, award = 17500 },
	{ name = "King Fish Pond",       tier = "Mythic",    color = C(255, 210, 60),  price = 510e12, award = 18900 },
	{ name = "Rainbow Leviathan Pond",  tier = "Mythic",    color = C(255, 90, 200),  price = 970e12, award = 20400 },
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
