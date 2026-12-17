local RS = game:GetService("ReplicatedStorage")
local L = require(RS:WaitForChild("LevelConfig"))

local M = {}
local MAX_XP = L.totalFor(L.MAX_LEVEL)

function M.xp(plr)
	return tonumber(plr:GetAttribute("XP")) or 0
end

function M.set(plr, xp)
	xp = tonumber(xp) or 0
	if xp ~= xp then xp = 0 end
	xp = math.clamp(xp, 0, MAX_XP)
	local level = L.levelFor(xp)
	plr:SetAttribute("XP", xp)
	if plr:GetAttribute("Level") ~= level then
		plr:SetAttribute("Level", level)
	end
	local strength = L.strengthFor(level)
	if plr:GetAttribute("Speed") ~= strength then
		plr:SetAttribute("Speed", strength)
	end
	return xp
end

function M.add(plr, amount)
	amount = tonumber(amount) or 0
	if amount ~= amount or amount <= 0 then
		return M.xp(plr)
	end
	return M.set(plr, M.xp(plr) + amount)
end

function M.fromOldStrength(old)
	old = math.max(0, tonumber(old) or 0)
	local level = L.levelFor(old)
	if L.totalFor(level) < old and level < L.MAX_LEVEL then
		level += 1
	end
	return L.totalFor(level)
end

return M
