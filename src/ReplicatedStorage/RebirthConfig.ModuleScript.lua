local R = {}

R.ENABLED = true

R.LEVELS = {
	{ cost = 5e+08, speed = 1.1 },
	{ cost = 1.1e+09, speed = 1.2 },
	{ cost = 2.4e+09, speed = 1.3 },
	{ cost = 5.3e+09, speed = 1.4 },
	{ cost = 1.2e+10, speed = 1.5 },
	{ cost = 2.6e+10, speed = 1.6 },
	{ cost = 5.7e+10, speed = 1.7 },
	{ cost = 1.2e+11, speed = 1.8 },
	{ cost = 2.7e+11, speed = 1.9 },
	{ cost = 6e+11, speed = 2.0 },
	{ cost = 1.3e+12, speed = 2.1 },
	{ cost = 2.9e+12, speed = 2.2 },
	{ cost = 6.4e+12, speed = 2.3 },
	{ cost = 1.4e+13, speed = 2.4 },
	{ cost = 3.1e+13, speed = 2.5 },
	{ cost = 6.8e+13, speed = 2.6 },
	{ cost = 1.5e+14, speed = 2.7 },
	{ cost = 3.3e+14, speed = 2.8 },
	{ cost = 7.3e+14, speed = 2.9 },
	{ cost = 1.6e+15, speed = 3.0 },
	{ cost = 3.5e+15, speed = 3.1 },
	{ cost = 7.8e+15, speed = 3.2 },
	{ cost = 1.7e+16, speed = 3.3 },
	{ cost = 3.8e+16, speed = 3.4 },
	{ cost = 8.3e+16, speed = 3.5 },
}

R.CONSUME_PET = true

R.PETS = {
	"Oryx", "Ostrich", "Cassowary", "Komodo Dragon", "Jaguar",
	"Tiger", "Leatherback Turtle", "Orca", "Walrus", "Narwhal",
	"Megatherium", "Smilodon", "Brachiosaurus", "Spinosaurus", "Unicorn",
	"Griffin", "Sleipnir", "Tarasque", "Crystal Rhino", "Lava Cerberus",
	"Winged Elephant", "Turbine Stegosaurus", "Space Whale", "Void Leviathan", "Void Hydra",
}

function R.pet(rebirths)
	if R.maxed(rebirths) then return nil end
	return R.PETS[math.clamp((rebirths or 0) + 1, 1, #R.LEVELS)]
end

function R.cost(rebirths)
	local level = R.LEVELS[math.clamp((rebirths or 0) + 1, 1, #R.LEVELS)]
	return math.floor(level and level.cost or 0)
end

function R.mult(rebirths)
	rebirths = rebirths or 0
	if rebirths <= 0 then
		return 1
	end
	local level = R.LEVELS[math.min(rebirths, #R.LEVELS)]
	return level and level.speed or 1
end

function R.maxed(rebirths)
	return (rebirths or 0) >= #R.LEVELS
end

return R
