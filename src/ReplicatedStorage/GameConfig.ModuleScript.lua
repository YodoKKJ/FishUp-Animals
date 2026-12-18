local C = {}

-- Strength icon (HUD counter + "+N / cast" over the pond). Empty = the 💪 emoji.
-- To use a picture: upload it (Studio > Asset Manager) and put its id here, e.g. "rbxassetid://1234567890".
C.STRENGTH_ICON = "rbxassetid://97097517771949" -- fishing rod with a lightning bolt (assets/icons/strength_icon.png)

C.ZONE_LIST = {}
local RunService = game:GetService("RunService")
if RunService:IsServer() or not RunService:IsRunning() then
	local loader = game:GetService("ServerStorage"):FindFirstChild("ZoneLoader")
	if loader then require(loader).extend(C.ZONE_LIST) end
else
	local reg = game:GetService("ReplicatedStorage"):WaitForChild("ZoneRegistry", 15)
	while not reg do
		warn("[GameConfig] still waiting for the world list from the server")
		reg = game:GetService("ReplicatedStorage"):WaitForChild("ZoneRegistry", 15)
	end
	if reg then
		local extra = reg:GetChildren()
		table.sort(extra, function(a, b) return (a:GetAttribute("Index") or 0) < (b:GetAttribute("Index") or 0) end)
		for _, z in ipairs(extra) do
			table.insert(C.ZONE_LIST, {
				name = z:GetAttribute("Name"), emoji = z:GetAttribute("Emoji"),
				color = z:GetAttribute("Color"), power = z:GetAttribute("Power"),
			})
		end
	end
end

C.ZONES  = #C.ZONE_LIST
C.SAFE_Z = -107
C.X_MIN, C.X_MAX = 1458, 1542

C.Z0, C.BASE, C.STEP = -108, 200, 20
-- zones were shortened: the bottom slice of each one (a multiple of 12 studs, the tile size) was cut away
function C.len(n)
	return C.BASE + (n - 1) * C.STEP - 12 * math.floor((70 + 10 * (n - 1)) / 12 + 0.5)
end
function C.bounds(n)
	local zTop = C.Z0
	for i = 1, n - 1 do zTop = zTop - C.len(i) end
	return zTop, zTop - C.len(n)
end
function C.zoneAt(z)
	if z > C.SAFE_Z then return 0 end
	for n = 1, C.ZONES do
		local a, b = C.bounds(n)
		if z <= a and z >= b then return n end
	end
	return nil
end

C.NAMES, C.COLORS, C.EMOJI, C.POWER_N = {}, {}, {}, {}
for n, z in ipairs(C.ZONE_LIST) do
	local prev, prev2 = C.POWER_N[n - 1], C.POWER_N[n - 2]
	local power = tonumber(z.power)
		or (prev and prev2 and prev2 > 0 and prev * math.clamp(prev / prev2, 4, 40))
		or (prev and prev * 10) or 1
	C.NAMES[n] = z.name or ("Zone " .. n)
	C.COLORS[n] = z.color or Color3.fromHSV((n * 0.137) % 1, 0.55, 0.92)
	C.EMOJI[n] = z.emoji or ""
	C.POWER_N[n] = power
end
-- strength is now the total trained (it goes up on every training award, the level just follows it).
-- The zone "Power" values were set in the old scale (4 strength per level), so each one becomes the
-- strength of that same level: the pace through the zones stays exactly the same.
C.POWER_LEVEL = {}
do
	local L = require(script.Parent:WaitForChild("LevelConfig"))
	for n, p in ipairs(C.POWER_N) do
		C.POWER_LEVEL[n] = L.levelForStrength(p)
		C.POWER_N[n] = L.xpForStrength(p)
	end
end

-- the player's Level is the zone their strength reaches (it only goes up when a new zone opens)
function C.levelOf(strength)
	strength = tonumber(strength) or 0
	local n = 1
	for i = 2, C.ZONES do
		if strength >= (C.POWER_N[i] or math.huge) then n = i else break end
	end
	return n
end

-- level, strength gained inside this zone, strength this zone needs to reach the next (0 at the last)
function C.levelProgress(strength)
	strength = tonumber(strength) or 0
	local n = C.levelOf(strength)
	local here, nextNeed = C.POWER_N[n] or 0, C.POWER_N[n + 1]
	if not nextNeed then return n, 0, 0 end
	return n, math.max(0, strength - here), nextNeed - here
end

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

C.TIER_TILES = {
	{ rgb(90, 225, 210), rgb(30, 170, 165) },
	{ rgb(120, 240, 120), rgb(40, 180, 70) },
	{ rgb(110, 190, 255), rgb(40, 120, 240) },
	{ rgb(255, 214, 90), rgb(255, 146, 24) },
}

C.TIERS = {
	{ name = "Common", weight = 60,    color = Color3.fromRGB(238, 232, 214),
		glow = false },
	{ name = "Uncommon", weight = 28,  color = Color3.fromRGB(150, 214, 158),
		glow = false },
	{ name = "Rare", weight = 10,      color = Color3.fromRGB(126, 178, 246),
		glow = true },
	{ name = "Legendary", weight = 2, color = Color3.fromRGB(248, 196,  92),
		glow = true },
}

C.SIZES = {
	{ name = "Tiny",   weight = 30.0 },
	{ name = "Small",  weight = 34.0 },
	{ name = "Normal", weight = 24.0 },
	{ name = "Large",  weight =  9.0 },
	{ name = "Huge",   weight =  2.5 },
	{ name = "Giant",  weight =  0.5 },
}

C.MAX_PETS = 300

C.SPEED_START = 1
C.COINS_START = 0
C.WALK_MAX    = 100e12
C.SPEED_MAX   = math.max(C.WALK_MAX, (C.POWER_N[C.ZONES] or 0) * 20)

local UNITS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function C.fmtShort(v)
	v = tonumber(v) or 0
	if v < 0 then return "-" .. C.fmtShort(-v) end
	if v < 1000 then
		if v == math.floor(v) then return string.format("%d", v) end
		return (string.format("%.1f", math.floor(v * 10) / 10):gsub("%.0$", ""))
	end
	local big = v >= 1e5
	local step = 1
	while v >= 1000 and step < #UNITS do
		v = v / 1000
		step += 1
	end
	local d = big and 100 or 10
	local text = string.format(big and "%.2f" or "%.1f", math.floor(v * d) / d)
	text = text:gsub("%.?0+$", "")
	return text .. UNITS[step]
end

function C.fmtMoney(v)
	return "$" .. C.fmtShort(v)
end

function C.fmtSpeed(v)
	v = tonumber(v) or 0
	if v >= 1000 then return C.fmtShort(v) end
	if v >= 10 then return string.format("%d", math.floor(v)) end
	return string.format("%.2f", math.floor(v * 100) / 100)
end

C.PET_PAYOUT_EVERY = 1.0

C.INDEX = {
	MONEY_SECONDS = 60, MONEY_SIZE = 3, MONEY_TIER = 2,
	SPEED_NEXT_ZONE_SHARE = 0.04, SPEED_LAST_ZONE_MULT = 0.1,
	SLOT_DIVISOR = 4, TIER_MULT = { 1, 1.5, 3, 5 },
}

function C.pickWeighted(list, rng)
	local total = 0
	for _, e in ipairs(list) do total = total + (e.weight or 1) end
	local r = (rng and rng:NextNumber() or math.random()) * total
	for i, e in ipairs(list) do
		r = r - (e.weight or 1)
		if r <= 0 then return e, i end
	end
	return list[#list], #list
end


C.ANIMAL_SCALE = { 0.75, 1.05, 1.5, 3.0, 7.0, 15.0 }
C.ANIMAL_HOLD = { 2.2, 2.5, 2.8, 3.2, 3.6, 4.0 }

C.ANIMAL_PEN_FILL = 0.80

C.ANIMAL_INCOME_BASE = 3.89
C.ANIMAL_INCOME_SIZE = { 0.5, 0.75, 1, 1.5, 2, 3 } -- Tiny..Giant (tuned in tools/economia)
C.ANIMAL_INCOME_TIER = { 1, 4, 25, 200 }
C.ANIMAL_INCOME_ZONE = 2.79

function C.animalIncome(zone, size, tier)
	zone = math.clamp(math.floor(tonumber(zone) or 1), 1, math.max(C.ZONES, 1))
	size = math.clamp(math.floor(tonumber(size) or 1), 1, #C.ANIMAL_INCOME_SIZE)
	tier = math.clamp(math.floor(tonumber(tier) or 1), 1, #C.ANIMAL_INCOME_TIER)
	return C.ANIMAL_INCOME_BASE
		* C.ANIMAL_INCOME_SIZE[size]
		* C.ANIMAL_INCOME_TIER[tier]
		* C.ANIMAL_INCOME_ZONE ^ (zone - 1)
end

function C.petIncome(zone, size, tier, luck)
	return C.animalIncome(zone, size, tier) * (1 + (tonumber(luck) or 0) / 100)
end


if RunService:IsServer() and RunService:IsRunning() then
	local loader = game:GetService("ServerStorage"):FindFirstChild("ZoneLoader")
	if loader then require(loader).build(C) end
end

return C
