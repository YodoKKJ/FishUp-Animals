local RS = game:GetService("ReplicatedStorage")
local L = require(RS:WaitForChild("LevelConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local M = {}
local MAX_XP = L.totalFor(L.MAX_LEVEL)
local carry = setmetatable({}, { __mode = "k" }) -- odd leftovers of rewards, per player

function M.xp(plr)
	return tonumber(plr:GetAttribute("XP")) or 0
end

function M.set(plr, xp)
	xp = tonumber(xp) or 0
	if xp ~= xp then xp = 0 end
	xp = math.clamp(xp, 0, MAX_XP)
	xp = 2 * math.floor(xp / 2) -- strength is always an even number
	local level = Cfg.levelOf(xp) -- Level = the zone the player's strength reaches
	plr:SetAttribute("XP", xp)
	if plr:GetAttribute("Level") ~= level then
		plr:SetAttribute("Level", level)
	end
	-- strength is the total trained: it grows on every award, the level is just a consequence of it
	local strength = math.floor(xp)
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
	-- only even steps are added; an odd leftover (e.g. a reward of 25) is kept for the next one
	local total = amount + (carry[plr] or 0)
	local even = 2 * math.floor(total / 2)
	carry[plr] = total - even
	if even <= 0 then return M.xp(plr) end
	return M.set(plr, M.xp(plr) + even)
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
