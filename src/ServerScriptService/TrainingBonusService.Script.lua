local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))

local C = require(RS:WaitForChild("TrainingBonusConfig"))
local U = require(RS:WaitForChild("UpgradeConfig"))

local remote = RS:WaitForChild("Remotes"):FindFirstChild("TrainingBonus")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "TrainingBonus"
	remote.Parent = RS.Remotes
end

local rng = Random.new()
local states = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function millLevel(plr)
	local map = workspace:FindFirstChild("GameWorld")
	local pens = map and map:FindFirstChild("SpawnPens")
	local mills = map and map:FindFirstChild("Treadmills")
	if not (pens and mills) then return 1 end
	for _, pen in ipairs(pens:GetChildren()) do
		if pen:GetAttribute("OwnerUserId") == plr.UserId then
			local mill = mills:FindFirstChild("Mill_" .. pen.Name)
			return mill and math.max(1, math.floor(tonumber(mill:GetAttribute("MillLevel")) or 1)) or 1
		end
	end
	return 1
end

local function training(plr)
	return plr:GetAttribute("OnTreadmill") == true
end

local function hide(plr, s)
	s.offer = nil
	if plr.Parent then remote:FireClient(plr, { Action = "Hide" }) end
end

-- what one bubble is worth: training reward x the bubble's multiplier x BonusReps (same boosts as the pond)
local function amountFor(plr, mult)
	local award = U.award(millLevel(plr))
		* (_G.SpeedMult and _G.SpeedMult(plr) or 1)
		* (_G.GlobalBoost and _G.GlobalBoost.value("speed") or 1)
		* (tonumber(plr:GetAttribute("TrailTrain")) or 1)
		* math.max(1, tonumber(plr:GetAttribute("IndexBonus")) or 1)
	return math.max(1, math.floor(award * mult * C.BonusReps))
end

local function step(plr, t)
	local s = states[plr]
	if not training(plr) then
		if s then
			if s.offer then hide(plr, s) end
			states[plr] = nil
		end
		return
	end
	if not s then
		s = { nextAt = t + rng:NextNumber(C.MinDelay, C.MaxDelay) }
		states[plr] = s
	end
	if s.offer and t > s.offer.expires then hide(plr, s) end
	if s.offer or t < s.nextAt then return end
	-- only whole numbers: 2x most of the time, 3x a bit rarer (60% / 40%)
	local mult = rng:NextNumber() < 0.4 and 3 or 2
	s.offer = { id = Http:GenerateGUID(false), mult = mult, expires = t + C.Lifetime }
	s.nextAt = t + C.Lifetime + rng:NextNumber(C.MinDelay, C.MaxDelay)
	remote:FireClient(plr, { Action = "Show", Id = s.offer.id, Multiplier = mult, Expires = s.offer.expires, Amount = amountFor(plr, mult) })
end

remote.OnServerEvent:Connect(function(plr, id)
	local s = states[plr]
	local t = now()
	if not s or not training(plr) or type(id) ~= "string" then return end
	if t - (s.lastClick or -10) < 0.3 then return end
	s.lastClick = t
	local offer = s.offer
	if not offer or offer.id ~= id or t > offer.expires then return end
	s.offer = nil
	local amount = amountFor(plr, offer.mult)
	Training.add(plr, amount)
	remote:FireClient(plr, { Action = "Claimed", Multiplier = offer.mult, Amount = amount })
end)

Players.PlayerRemoving:Connect(function(plr) states[plr] = nil end)

task.spawn(function()
	while true do
		task.wait(0.2)
		local t = now()
		for _, plr in ipairs(Players:GetPlayers()) do
			local ok, err = pcall(step, plr, t)
			if not ok then warn("[TrainingBonus] " .. tostring(err)) end
		end
	end
end)
