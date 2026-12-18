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
-- Dice tiers: White = common (fair die), Gold = yellow (rarely rolls 1-2), Rainbow = golden (mostly 5-6),
-- Crystal = diamond (mostly 5-6, more 6s), Cosmic = the best (mostly 6). Luck = product of all faces.
-- Dice luck decides the SIZE and the MUTATION of a catch (the bait decides which animal, see CatchRolls).
-- Phoenix = only on the Phoenix Rod (almost always 6).
L.TIER_ORDER = { "White", "Gold", "Rainbow", "Crystal", "Cosmic", "Phoenix" }
L.TIER_MULT = { White = 1, Gold = 1, Rainbow = 1, Crystal = 1, Cosmic = 1, Phoenix = 1 }
L.TIER_NAME = { White = "Common", Gold = "Yellow", Rainbow = "Golden", Crystal = "Diamond", Cosmic = "Cosmic", Phoenix = "Phoenix" }
L.FACE_WEIGHTS = {
	White = { 1, 1, 1, 1, 1, 1 },
	Gold = { 0.45, 0.45, 1, 1, 1.05, 1.05 },
	Rainbow = { 0.3, 0.3, 0.6, 0.8, 2.2, 2.2 },
	Crystal = { 0.15, 0.15, 0.4, 0.7, 2.6, 3.0 },
	Cosmic = { 0.05, 0.1, 0.25, 0.6, 2.5, 4.5 },
	Phoenix = { 0, 0, 0, 0.1, 0.6, 5 },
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
	Crystal = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(225, 255, 255)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(110, 225, 255)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(40, 150, 235)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 245, 255)),
	}),
	Phoenix = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 150)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 170, 30)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(240, 60, 20)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 210, 80)),
	}),
	Cosmic = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 240)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(170, 80, 255)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(70, 50, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 220, 255)),
	}),
}
L.RAINBOW_TEXT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 70)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 110)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
})

-- The dice ladder: each step adds a White die or upgrades the worst die one tier, up to 7 Cosmic dice.
-- Every coin rod sits on a different step (so every purchase changes the dice); the Diamond Rod is equal
-- to the Rainbow Leviathan, the VIP Rod is the step above, and only the Phoenix Rod has 8 dice.
-- (Same ladder as tools/economia/sim_nova.py.)
L.SETS = {}
do
	local W, G, R, C, X = "White", "Gold", "Rainbow", "Crystal", "Cosmic"
	local code = { W = W, Y = G, G = R, D = C, C = X, P = "Phoenix" }
	local ladder = {
		"W", "WW", "YW", "YY", "GY", "GYW", "GYY", "GGY", "GGG", "DGG", "DGGW", "DGGY", "DGGG", "DDGG", "DDDG",
		"DDDGW", "DDDGY", "DDDGG", "DDDDG", "DDDDD", "DDDDDW", "DDDDDY", "DDDDDG", "DDDDDD", "CDDDDD",
		"CDDDDDW", "CDDDDDY", "CDDDDDG", "CDDDDDD", "CCDDDDD", "CCCDDDD", "CCCCDDD", "CCCCCDD", "CCCCCCD",
		"CCCCCCC", "PPPPPPPP",
	}
	for i, str in ipairs(ladder) do
		local set = {}
		for ch in str:gmatch(".") do table.insert(set, code[ch]) end
		L.SETS[i] = set
	end
end

-- ladder step of each rod: coin rods in shop order (the first ones skip a step so the start is quick)
L.rank = {}
L.RANKS = #L.SETS
do
	local COIN_STEPS = { 1, 3, 5, 7 }
	for i = 8, 34 do table.insert(COIN_STEPS, i) end -- 31 coin rods, the last (Rainbow Leviathan) = step 34
	local n = 0
	for _, d in ipairs(Guns.LIST) do
		if not d.robux then
			n += 1
			L.rank[d.id] = COIN_STEPS[math.min(n, #COIN_STEPS)]
		end
	end
	L.rank.DiamondRod = 34 -- = Rainbow Leviathan
	L.rank.VIPRod = 35 -- 7 Cosmic dice
	L.rank.PhoenixRod = 36 -- the only rod with 8 dice (Phoenix dice)
end

-- extra luck multiplier on top of the dice (shown as a chip in the reveal): the last coin rods ramp from
-- x1.1 (Fairy) to x3 (Rainbow Leviathan) so every late rod is clearly better; Diamond = Leviathan; the
-- paid VIP and Phoenix are far above
L.ROD_LUCK = { DiamondRod = 3, VIPRod = 8, PhoenixRod = 50 }
do
	local n = 0
	for _, d in ipairs(Guns.LIST) do
		if not d.robux then
			n += 1
			if n >= 22 then L.ROD_LUCK[d.id] = math.floor(3 ^ ((n - 21) / 10) * 100 + 0.5) / 100 end
		end
	end
end
function L.rodLuck(gunId)
	return L.ROD_LUCK[gunId or ""] or 1
end

function L.diceSet(step)
	local r = math.clamp(math.floor(tonumber(step) or 1), 1, #L.SETS)
	return table.clone(L.SETS[r])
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
