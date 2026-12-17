--!strict
-- Every number that changes how fishing *feels* lives here (server and client share it).
local C = {}

-- rod in the hand
C.ROD_TILT_DEG = 0 -- extra tilt on top of the hold pose
C.ROD_BEND_STIFFNESS = 260
C.ROD_BEND_DAMPING = 11
C.ROD_BEND_MAX = 55
C.ROD_REST_LOAD = 4
C.ROD_WATER_LOAD = 8
C.ROD_STRAIN_LOAD = 42
C.ROD_BEND_INERTIA = 0.06
C.ROD_BEND_POWER = 1.4 -- stiff base, soft tip

-- charging
C.CHARGE_PERIOD = 1.2 -- seconds for 0 -> 1
C.CHARGE_TILT_DEG = 12

-- cast zones on the power bar (bottom to top)
C.CAST_ZONES = {
	{ from = 0, name = "GOOD!", color = Color3.fromRGB(255, 104, 56), luck = 1 },
	{ from = 0.45, name = "GREAT!", color = Color3.fromRGB(255, 208, 48), luck = 1 },
	{ from = 0.72, name = "EXCELLENT!", color = Color3.fromRGB(84, 220, 96), luck = 1.15, bonus = "+LUCK!" },
	{ from = 0.9, name = "PERFECT!", color = Color3.fromRGB(176, 86, 255), luck = 1.5, bonus = "MEGA LUCK!" },
}
function C.zoneFor(power: number)
	local pick = C.CAST_ZONES[1]
	for _, z in ipairs(C.CAST_ZONES) do
		if power >= z.from then pick = z end
	end
	return pick
end

-- cast flight
C.CAST_MIN_DIST = 30 -- studs past the dock edge for a 0% cast
C.CAST_X_SPREAD = 22
C.CAST_FLIGHT_MIN = 0.7
C.CAST_FLIGHT_MAX = 2.6
C.CAST_FLIGHT_PER_STUD = 1 / 1100
C.SWING_FORWARD_DEG = 30
C.SWING_TIME = 0.12
C.SWING_RELEASE_DELAY = 0.07

-- waiting / bite
C.BITE_DELAY = { 2, 5 }
C.NIBBLE_COUNT = { 1, 5 }
C.NIBBLE_GAP = { 0.3, 0.85 }
C.BITE_REACT_WINDOW = 2.5
C.LATENCY = 0.45

-- minigame
C.MINIGAME_MAX_MISSES = 3
C.MINIGAME_KEY_GAP = 0.3
C.MINIGAME_PERFECT_FROM = 0.6
C.MINIGAME_PERFECT_MULT = 1.8
C.MINIGAME_WINDOW = { 1.7, 1.25 } -- zone 1 .. last zone (seconds for the ring to close)
C.MINIGAME_KEYS = { 3, 6 } -- hits needed (GOOD = 1 part, PERFECT = more) zone 1 .. last zone
C.MINIGAME_MIN_KEY_TIME = 0.18 -- server: fastest believable time per key

function C.minigameFor(zone: number, zones: number, rodIndex: number)
	local k = math.clamp((zone - 1) / math.max(1, zones - 1), 0, 1)
	local window = C.MINIGAME_WINDOW[1] + (C.MINIGAME_WINDOW[2] - C.MINIGAME_WINDOW[1]) * k
	window *= 1 + math.clamp((rodIndex - 1) * 0.008, 0, 0.25) -- better rods = a bit easier
	local keys = math.floor(C.MINIGAME_KEYS[1] + (C.MINIGAME_KEYS[2] - C.MINIGAME_KEYS[1]) * k + 0.5)
	return { window = window, keys = keys }
end

-- look
C.OUTLINE = Color3.fromRGB(58, 38, 28)
C.FONT = Enum.Font.FredokaOne

return C
