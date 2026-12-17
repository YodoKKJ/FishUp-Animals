local C, U, R, L = 1, 2, 3, 4
local LIST = {
	["Dog"] = C, ["Pig"] = C, ["Sheep"] = C, ["Turkey"] = C, ["Goat"] = U, ["Cow"] = U, ["Llama"] = R, ["Horse"] = L,
	["Fox"] = C, ["Badger"] = C, ["Boar"] = C, ["Lynx"] = C, ["Wolf"] = U, ["Bison"] = U, ["Moose"] = R, ["Brown Bear"] = L,
	["Alpine Ibex"] = C, ["Japanese Macaque"] = C, ["Condor"] = C, ["Takin"] = C, ["Yak"] = U, ["Cougar"] = U, ["Panda"] = R, ["Snow Leopard"] = L,
	["Capybara"] = C, ["Beaver"] = C, ["Giant Otter"] = C, ["Tapir"] = C, ["Anaconda"] = U, ["Alligator Snapping Turtle"] = U, ["Crocodile"] = R, ["Hippopotamus"] = L,
	["Warthog"] = C, ["Zebra"] = C, ["Wildebeest"] = C, ["Cheetah"] = C, ["Giraffe"] = U, ["Rhino"] = U, ["Lion"] = R, ["Elephant"] = L,
	["Caracal"] = C, ["Hyena"] = C, ["African Porcupine"] = C, ["Hamadryas Baboon"] = C, ["Oryx"] = U, ["Secretary Bird"] = U, ["Ostrich"] = R, ["Dromedary"] = L,
	["Kangaroo"] = C, ["Wombat"] = C, ["Pelican"] = C, ["Sea Lion"] = C, ["Cassowary"] = U, ["Dugong"] = U, ["Komodo Dragon"] = R, ["Giant Tortoise"] = L,
	["Giant Anteater"] = C, ["Giant Pangolin"] = C, ["Okapi"] = C, ["Mandrill"] = C, ["Orangutan"] = U, ["Jaguar"] = U, ["Tiger"] = R, ["Gorilla"] = L,
	["Dolphin"] = C, ["Hammerhead"] = C, ["Manta"] = C, ["Swordfish"] = C, ["Leatherback Turtle"] = U, ["Giant Octopus"] = U, ["Orca"] = R, ["Humpback Whale"] = L,
	["Seal"] = C, ["Emperor Penguin"] = C, ["Wolverine"] = C, ["Reindeer"] = C, ["Musk Ox"] = U, ["Walrus"] = U, ["Narwhal"] = R, ["Polar Bear"] = L,
	["Glyptodon"] = C, ["Megaloceros"] = C, ["Arsinoitherium"] = C, ["Entelodon"] = C, ["Megatherium"] = U, ["Indricotherium"] = U, ["Smilodon"] = R, ["Mammoth"] = L,
	["Triceratops"] = C, ["Stegosaurus"] = C, ["Ankylosaurus"] = C, ["Pteranodon"] = C, ["Brachiosaurus"] = U, ["Mosasaurus"] = U, ["Spinosaurus"] = R, ["Tyrannosaurus"] = L,
	["Woodland Deer"] = C, ["Bamboo Panda"] = C, ["Thorn Boar"] = C, ["Garden Hippo"] = C, ["Unicorn"] = U, ["Rootbound Bear"] = U, ["Griffin"] = R, ["Nine-Tail Kitsune"] = L,
	["Ammit"] = C, ["Serpopard"] = C, ["Makara"] = C, ["Hippocamp"] = C, ["Basilisk"] = U, ["Sleipnir"] = U, ["Tarasque"] = R, ["Sphinx"] = L,
	["Crystal Turtle"] = C, ["Crystal Ram"] = C, ["Crystal Anaconda"] = C, ["Crystal Bison"] = C, ["Crystal Gorilla"] = U, ["Crystal Crocodile"] = U, ["Crystal Rhino"] = R, ["Crystal Ankylosaurus"] = L,
	["Lava Bull"] = C, ["Lava Glyptodon"] = C, ["Lava Komodo Dragon"] = C, ["Lava Smilodon"] = C, ["Lava Triceratops"] = U, ["Lava Chimera"] = U, ["Lava Cerberus"] = R, ["Lava Phoenix"] = L,
	["Alpaca"] = C, ["Swan"] = C, ["Sky Manta"] = C, ["Pegasus"] = C, ["Roc"] = U, ["Kirin"] = U, ["Winged Elephant"] = R, ["Storm Dragon"] = L,
	["Excavator Gorilla"] = C, ["Drill Rhino"] = C, ["Spring Kangaroo"] = C, ["Armored Turtle"] = C, ["Saw Crocodile"] = U, ["Jet Eagle"] = U, ["Turbine Stegosaurus"] = R, ["Crane Mammoth"] = L,
	["Space Tiger"] = C, ["Space Kangaroo"] = C, ["Space Ostrich"] = C, ["Space Walrus"] = C, ["Space Giraffe"] = U, ["Space Shark"] = U, ["Space Whale"] = R, ["Space Kraken"] = L,
	["Void Buffalo"] = C, ["Void Panther"] = C, ["Void Bone Bear"] = C, ["Void Wyvern"] = C, ["Void Manticore"] = U, ["Void Behemoth"] = U, ["Void Leviathan"] = R, ["Void Hydra"] = L,
}

local BY_NAME = { common = C, uncommon = U, rare = R, legendary = L }

local function fromModel(m)
	local v = m:GetAttribute("Rarity")
	if type(v) == "number" then return math.clamp(math.floor(v), 1, 4) end
	if type(v) == "string" then return BY_NAME[v:lower()] end
	return nil
end

local function lookup(species)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	if lib then
		for _, zone in ipairs(lib:GetChildren()) do
			local m = zone:FindFirstChild(species)
			if m then
				local t = fromModel(m)
				if t then return t end
			end
		end
	end
	local zones = game:GetService("ServerStorage"):FindFirstChild("Zones")
	if zones then
		for _, zone in ipairs(zones:GetChildren()) do
			local animals = zone:FindFirstChild("Animals")
			local m = animals and animals:FindFirstChild(species)
			if m then
				local t = fromModel(m)
				if t then return t end
			end
		end
	end
	return LIST[species]
end

return setmetatable({}, {
	__index = function(_, species)
		if type(species) ~= "string" then return nil end
		return lookup(species)
	end,
})
