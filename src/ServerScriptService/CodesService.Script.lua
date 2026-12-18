-- Promo codes: RemoteFunction Remotes.RedeemCode(text) -> { ok = bool, msg = string }.
-- Codes live in ReplicatedStorage.CodesConfig. One redeem per player per code, saved in the
-- profile as prof.RedeemedCodes = { [CODE] = true }.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Codes = require(RS:WaitForChild("CodesConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Training = require(SSS:WaitForChild("Training"))

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("RedeemCode")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "RedeemCode"
	remote.Parent = remotes
end

local MIN_GAP = 1.5 -- seconds between two tries
local MAX_PER_MINUTE = 8
local MAX_LEN = 40

local lastTry, tries = {}, {}

local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
local function short(n)
	n = math.floor(tonumber(n) or 0)
	if n < 1000 then return tostring(n) end
	local i = 0
	while n >= 1000 and i < #SUFFIX do
		n = n / 1000
		i += 1
	end
	local s = n >= 100 and string.format("%d", math.floor(n)) or string.format("%.1f", math.floor(n * 10) / 10)
	s = string.gsub(s, "%.0$", "")
	return s .. SUFFIX[i]
end

-- the $/s the player sees (same value the leaderboard shows); computed from the pen as a fallback
local function incomeOf(plr)
	local ls = plr:FindFirstChild("leaderstats")
	local rate = ls and ls:FindFirstChild("$/s")
	if rate and tonumber(rate.Value) then return rate.Value end
	local sum = 0
	local map = workspace:FindFirstChild("GameWorld")
	local folder = map and map:FindFirstChild("PlacedAnimals")
	for _, a in ipairs(folder and folder:GetChildren() or {}) do
		if a:GetAttribute("OwnerUserId") == plr.UserId then
			sum += tonumber(a:GetAttribute("Income")) or 0
		end
	end
	return sum * math.max(1, tonumber(plr:GetAttribute("IndexBonus")) or 1)
end

local function moneyFor(plr, seconds)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then return 0 end
	return math.max(Codes.MIN_MONEY or 100, math.floor(incomeOf(plr) * seconds))
end

local function strengthFor(plr, fraction)
	fraction = tonumber(fraction) or 0
	if fraction <= 0 then return 0 end
	local level = tonumber(plr:GetAttribute("Level")) or Cfg.levelOf(Training.xp(plr))
	local here, nextNeed = Cfg.POWER_N[level] or 0, Cfg.POWER_N[level + 1]
	local gap = nextNeed and (nextNeed - here) or (Cfg.POWER_N[Cfg.ZONES] or here)
	return math.max(Codes.MIN_STRENGTH or 2, math.floor(gap * fraction))
end

local function reply(ok, msg)
	return { ok = ok, msg = msg }
end

local function redeem(plr, text)
	local now = os.clock()
	if lastTry[plr] and now - lastTry[plr] < MIN_GAP then
		return reply(false, "Slow down! Try again in a moment.")
	end
	lastTry[plr] = now
	local list = tries[plr] or {}
	tries[plr] = list
	while list[1] and now - list[1] > 60 do table.remove(list, 1) end
	if #list >= MAX_PER_MINUTE then
		return reply(false, "Too many tries. Wait a minute.")
	end
	table.insert(list, now)

	if type(text) ~= "string" or #text == 0 or #text > MAX_LEN then
		return reply(false, "Invalid code")
	end
	local P = _G.Profile
	local prof = P and P.get(plr)
	if not prof then
		return reply(false, "Still loading, try again soon.")
	end
	local entry = Codes.find(text)
	if not entry then
		return reply(false, "Invalid code")
	end
	local code = Codes.normalize(entry.code)
	if type(prof.RedeemedCodes) ~= "table" then prof.RedeemedCodes = {} end
	if prof.RedeemedCodes[code] then
		return reply(false, "Already redeemed")
	end
	if entry.expires and os.time() > entry.expires then
		return reply(false, "Code expired")
	end

	local reward = entry.reward or {}
	local coins = moneyFor(plr, reward.money)
	local strength = strengthFor(plr, reward.strength)
	-- mark first, then give: a second call can never pay twice
	prof.RedeemedCodes[code] = true

	local parts = {}
	if coins > 0 then
		P.set(plr, "Coins", (P.value(plr, "wallet", "Coins") or 0) + coins)
		table.insert(parts, "+$" .. short(coins))
	end
	if strength > 0 then
		Training.add(plr, strength)
		table.insert(parts, "+" .. short(strength) .. " Strength")
	end
	print(("[Codes] %s redeemed %s (%d coins, %d strength)"):format(plr.Name, code, coins, strength))
	if #parts == 0 then
		return reply(true, "Code redeemed!")
	end
	return reply(true, "Redeemed! " .. table.concat(parts, "  "))
end

remote.OnServerInvoke = function(plr, text)
	local ok, res = pcall(redeem, plr, text)
	if ok then return res end
	warn("[Codes] " .. tostring(res))
	return reply(false, "Something went wrong, try again.")
end

Players.PlayerRemoving:Connect(function(plr)
	lastTry[plr], tries[plr] = nil, nil
end)
