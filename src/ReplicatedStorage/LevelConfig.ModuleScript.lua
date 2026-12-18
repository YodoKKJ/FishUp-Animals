local L = {}

L.XP_BASE = 4.24
L.XP_POWER = 3
L.MAX_LEVEL = 30000
L.STRENGTH_PER_LEVEL = 4

function L.totalFor(level)
	level = math.clamp(math.floor(tonumber(level) or 1), 1, L.MAX_LEVEL)
	-- always an even number (level and zone requirements never end in an odd digit)
	return 2 * math.floor(L.XP_BASE * (level - 1) ^ L.XP_POWER / 2 + 0.5)
end

function L.levelFor(xp)
	xp = math.max(0, tonumber(xp) or 0)
	local level = math.floor((xp / L.XP_BASE) ^ (1 / L.XP_POWER)) + 1
	level = math.clamp(level, 1, L.MAX_LEVEL)
	while level < L.MAX_LEVEL and L.totalFor(level + 1) <= xp do
		level += 1
	end
	while level > 1 and L.totalFor(level) > xp do
		level -= 1
	end
	return level
end

function L.progress(xp)
	xp = math.max(0, tonumber(xp) or 0)
	local level = L.levelFor(xp)
	if level >= L.MAX_LEVEL then
		return level, 0, 0
	end
	local base = L.totalFor(level)
	return level, math.max(0, xp - base), L.totalFor(level + 1) - base
end

function L.strengthFor(level)
	level = math.clamp(math.floor(tonumber(level) or 1), 1, L.MAX_LEVEL)
	return level * L.STRENGTH_PER_LEVEL
end

function L.levelForStrength(strength)
	local level = math.ceil((tonumber(strength) or 0) / L.STRENGTH_PER_LEVEL)
	return math.clamp(level, 1, L.MAX_LEVEL)
end

function L.xpForStrength(strength)
	return L.totalFor(L.levelForStrength(strength))
end

return L
