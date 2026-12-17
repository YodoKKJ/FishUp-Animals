local T = {}

T.STRIP = { xMin = 1420, xMax = 1580, zMin = -121, zMax = -106, yMin = 8, yMax = 30 }
T.CENTER = Vector3.new(1500, 14, -114)
T.LEAVE_Z = -98
T.LINE_Z = -108
T.LAST_ZONE_SPREAD = 4

T.WALK_SPEED = 11
T.WALK_MIN = 1.1
T.WALK_MAX = 2.2
T.CUTSCENE_TIME = 1.6
T.CAMERA_FOLLOW = 2.2

T.LUCK_MIN = 0.5
T.LUCK_PASS = 2

T.SHOT_FLIGHT_BASE = 1.8
T.SHOT_FLIGHT_PER_STUD = 1 / 1300
T.SHOT_FLIGHT_MIN = 2.2
T.SHOT_FLIGHT_MAX = 4.6

T.ROLL_TIME = 1.2
T.CHANCE_COUNT_TIME = 1.3
T.CINE_BAR = 0.11
T.APPEAR_TIME = 0.4
T.EAT_TIME = 1.8
T.SHOW_TIME = 1.0
T.FADE_TIME = 0.6

T.EPIC_TIER = 4
T.EPIC_CHANCE = 1000
T.EPIC_SUSPENSE = 2.2
T.EPIC_HERO = 2.8
T.EPIC_SUSPENSE_RANK = { 3.2, 3.6, 4.0, 4.4, 4.8, 5.2, 5.8, 6.6 }
T.EPIC_HERO_STEP = 0.25
T.EPIC_WALK_EXTRA = 2.5
T.EPIC_TRANSFORM = 1.0
T.EPIC_CHANGE = 2.8

function T.epicSuspense(rank)
	return T.EPIC_SUSPENSE_RANK[rank or 0] or T.EPIC_SUSPENSE
end

function T.epicTime(rank)
	return T.epicSuspense(rank) + T.EPIC_HERO + T.EPIC_HERO_STEP * (rank or 0) + T.EPIC_WALK_EXTRA + T.EPIC_TRANSFORM
		+ ((rank or 0) > 0 and T.EPIC_CHANGE or 0) + 0.2
end

function T.isEpic(tier, mutation, chance)
	return (mutation ~= nil and mutation ~= "Normal") or (tier or 1) >= T.EPIC_TIER or (chance or 0) >= T.EPIC_CHANCE
end

T.LUCK_TIERS = {
	{ min = 0, top = Color3.fromRGB(255, 255, 255), bottom = Color3.fromRGB(200, 205, 215) },
	{ min = 3, top = Color3.fromRGB(170, 255, 140), bottom = Color3.fromRGB(50, 210, 70) },
	{ min = 10, top = Color3.fromRGB(150, 220, 255), bottom = Color3.fromRGB(40, 125, 255) },
	{ min = 30, top = Color3.fromRGB(235, 165, 255), bottom = Color3.fromRGB(155, 60, 240) },
	{ min = 100, top = Color3.fromRGB(255, 245, 140), bottom = Color3.fromRGB(255, 160, 20) },
	{ min = 400, rainbow = true },
}
T.SIZE_LUCK_POWER = 0.6

function T.sizeWeights(luck, sizes)
	luck = math.max(T.LUCK_MIN, luck or 1)
	local n = #sizes
	local out = {}
	for i, s in ipairs(sizes) do
		out[i] = { weight = s.weight * luck ^ (T.SIZE_LUCK_POWER * (i - 1) / math.max(1, n - 1)) }
	end
	return out
end

function T.walkTime(size)
	return 3.4 + 0.35 * math.max(0, (size or 1) - 1)
end

function T.afterLanding(size, epic, rank)
	return T.ROLL_TIME + T.APPEAR_TIME + T.walkTime(size) + T.EAT_TIME + T.SHOW_TIME
		+ (epic and T.epicTime(rank) or 0)
end

function T.inStrip(p)
	local s = T.STRIP
	return p.X >= s.xMin and p.X <= s.xMax and p.Z >= s.zMin and p.Z <= s.zMax and p.Y >= s.yMin and p.Y <= s.yMax
end

T.SCOPE_UI = {
	ZOOMS = { 55 },
	YAW = math.rad(55),
	PITCH = { math.rad(-55), math.rad(12) },
	START_PITCH = math.rad(-11),
	CAM_UP = 20,
	CAM_X = 1500,
	START_BACK = 4,
	STOP_BEFORE = 90,
	STEP = 40,
	HOLD_SPEED = 240,
	FOLLOW = 6,
	RELOAD = 0.9,
	MOUSE = 0.0022,
	TOUCH = 0.0045,
	STICK = 1.7,
	OUT_X = { 1426, 1574 },
	RANGE_SLACK = 4,
	TAG_DIST = 170,
	FLY_TIME = 1.8,
	NORMAL_FOV = 70,
	ZOOM_IN_TIME = 2.1,
	ZOOM_IN_SWING = 0.55,
	ZOOM_IN_DOLLY_AT = 0.3,
	ZOOM_IN_AIM = 120,
	ZOOM_IN_WIDE = 1.6,
	ZOOM_IN_LIFT = 18,
	ZOOM_IN_LENS = 0.8,
	ZOOM_IN_ZONES = 3,
	ZOOM_IN_BLINK = 0.12,
	ZOOM_IN_UNBLINK = 0.3,
	CUT_GLIDE = 1.5,
	CROSS_VIEW = 110,
	MESSAGE_TIME = 1.1,
	TOUCH_SLIDER = 0.15,
	TOUCH_KEY_MIN = 44,
}

return T
