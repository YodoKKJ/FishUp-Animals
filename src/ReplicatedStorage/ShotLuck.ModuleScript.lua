local RS = game:GetService("ReplicatedStorage")
local Guns = require(RS:WaitForChild("RodConfig"))

local L = {}

L.DICE_MAX = 11
L.PIP_LUCK = 0.1
L.ZONE_FALLOFF = 0
L.FACES = {
	"rbxassetid://109304102726067", "rbxassetid://115133294289107", "rbxassetid://78552049390701",
	"rbxassetid://111329978305847", "rbxassetid://122743159412976", "rbxassetid://83468632190111",
}
L.DICE_ICON = L.FACES[6]
-- Dice tiers: White = common (fair die), Gold = yellow (rarely rolls 1-2),
-- Rainbow = golden (mostly rolls 5-6). Luck = product of all faces.
L.TIER_MULT = { White = 1, Gold = 1, Rainbow = 1 }
L.TIER_NAME = { White = "Common", Gold = "Yellow", Rainbow = "Golden" }
L.FACE_WEIGHTS = {
	White = { 1, 1, 1, 1, 1, 1 },
	Gold = { 0.45, 0.45, 1, 1, 1.05, 1.05 },
	Rainbow = { 0.3, 0.3, 0.6, 0.8, 2.2, 2.2 },
}
L.TIER_COLOUR = {
	White = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(225, 230, 240)),
	Gold = ColorSequence.new(Color3.fromRGB(255, 250, 150), Color3.fromRGB(255, 215, 40)),
	Rainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 190)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 205, 60)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(214, 140, 18)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(255, 196, 50)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 236, 150)),
	}),
}
L.RAINBOW_TEXT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 70)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 110)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
})

-- Each rod rank moves one step along this list (add a die, or upgrade one).
L.SETS = {
	{ "White" },
	{ "White", "White" },
	{ "Gold", "White" },
	{ "Gold", "Gold" },
	{ "Gold", "Gold", "White" },
	{ "Rainbow", "Gold", "White" },
	{ "Rainbow", "Gold", "Gold" },
	{ "Rainbow", "Rainbow", "Gold" },
	{ "Rainbow", "Rainbow", "Gold", "White" },
	{ "Rainbow", "Rainbow", "Gold", "Gold" },
	{ "Rainbow", "Rainbow", "Rainbow", "Gold" },
	{ "Rainbow", "Rainbow", "Rainbow", "Rainbow" },
}

L.rank = {}
L.RANKS = 1
do
	local order = table.clone(Guns.LIST)
	table.sort(order, function(a, b) return (a.strength or 0) < (b.strength or 0) end)
	for r, d in ipairs(order) do L.rank[d.id] = r end
	L.RANKS = math.max(1, #order)
end

function L.diceSet(points)
	local r = math.clamp(math.floor(tonumber(points) or 1), 1, L.RANKS)
	local step = 1 + math.floor((r - 1) * (#L.SETS - 1) / math.max(1, L.RANKS - 1) + 0.5)
	return table.clone(L.SETS[math.clamp(step, 1, #L.SETS)])
end

function L.diceFor(gunId)
	return L.diceSet(L.rank[gunId or ""] or 1)
end

function L.rollFace(rng, tier)
	local w = L.FACE_WEIGHTS[tier] or L.FACE_WEIGHTS.White
	local total = 0
	for _, x in ipairs(w) do total += x end
	local r = rng:NextNumber() * total
	for f, x in ipairs(w) do
		r -= x
		if r <= 0 then return f end
	end
	return 6
end

function L.roll(rng, set)
	local faces, luck = {}, 1
	for i, tier in ipairs(set) do
		local f = L.rollFace(rng, tier)
		faces[i] = f
		luck *= f
	end
	return faces, luck
end

-- what one die contributes (a multiplier)
function L.pips(tier, face)
	return face or 1
end

L.DICE_START = 0.3
L.DICE_DROP = 0.28
L.DICE_ROLL = 0.6
L.DICE_FLY = 0.48
L.RESULT_HOLD = 0.7
L.RELEASE_MIN = 2.6
function L.sweep(n)
	return math.clamp(0.07 * (n or 1), 0.25, 0.7)
end
function L.stopGap(n)
	return math.min(0.2, 0.7 / math.max(1, n or 1))
end
function L.flyGap(n)
	return math.min(0.18, 0.7 / math.max(1, n or 1))
end
function L.releaseFor(nDice, nMults)
	local n = math.max(1, nDice or 1)
	return math.max(L.RELEASE_MIN, L.DICE_START + L.sweep(n) + L.DICE_DROP + L.DICE_ROLL + L.stopGap(n) * (n - 1)
		+ L.RESULT_HOLD + L.flyGap(n) * (n - 1) + L.DICE_FLY + 0.1 + 0.3 * (nMults or 0) + 0.5)
end

L.HIT_MIN_SIZE = 2

function L.zoneLuck(luck, zone)
	luck = math.max(1, tonumber(luck) or 1)
	zone = math.max(1, tonumber(zone) or 1)
	return luck ^ (1 / (1 + L.ZONE_FALLOFF * (zone - 1)))
end

L.FLIGHT_CUT = false
L.FLIGHT_ZONES = 3
L.FLIGHT_LEAD = 40
L.FLIGHT_DASH = 0.25
function L.flightFrom(from, land, zone, bounds)
	if not L.FLIGHT_CUT then return nil end
	local first = (tonumber(zone) or 1) - L.FLIGHT_ZONES + 1
	if first <= 1 or type(bounds) ~= "function" then return nil end
	local z = bounds(first) + L.FLIGHT_LEAD
	if from.Z <= z or land.Z >= z then return nil end
	return from:Lerp(land, (from.Z - z) / (from.Z - land.Z))
end

return L
