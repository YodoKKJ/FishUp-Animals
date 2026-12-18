-- Starter pack: a cheap one-time Robux bundle for new players (MonetizationConfig.STARTER_PACK): a good bait,
-- a rod and money. It is offered for `hours` after the player's first visit (a real deadline, saved in the
-- profile), then never again; buying it hides it for good.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Money = require(RS:WaitForChild("MonetizationConfig"))
local PACK = Money.STARTER_PACK or {}

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("StarterPack")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "StarterPack"
	remote.Parent = remotes
end

local function profileOf(plr)
	local P = _G.Profile
	return P and P.get(plr)
end

local function income(plr)
	local ls = plr:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("$/s")
	if v and tonumber(v.Value) then return tonumber(v.Value) end
	local total = 0
	local map = workspace:FindFirstChild("GameWorld")
	local folder = map and map:FindFirstChild("PlacedAnimals")
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		if m:GetAttribute("OwnerUserId") == plr.UserId then total += tonumber(m:GetAttribute("Income")) or 0 end
	end
	return total
end

local function coinsFor(plr)
	return math.floor(math.max(PACK.minCoins or 0, income(plr) * (PACK.incomeMinutes or 20) * 60))
end

-- attributes the client reads: StarterPackEnds (os.time, 0 = not offered), StarterPackCoins (preview)
local function publish(plr)
	local prof = profileOf(plr)
	if not prof then return end
	local ends = 0
	if not prof.StarterPackBought and (tonumber(PACK.productId) or 0) >= 0 then
		prof.StarterPackUntil = tonumber(prof.StarterPackUntil) or (os.time() + (PACK.hours or 48) * 3600)
		if os.time() < prof.StarterPackUntil then ends = prof.StarterPackUntil end
	end
	plr:SetAttribute("StarterPackEnds", ends)
	plr:SetAttribute("StarterPackCoins", coinsFor(plr))
end

local function grant(plr)
	local prof = profileOf(plr)
	local P = _G.Profile
	if not (prof and P) then return false end
	if PACK.bait and _G.Food and _G.Food.grant then pcall(_G.Food.grant, plr, PACK.bait) end
	if PACK.rod and _G.GrantRod then pcall(_G.GrantRod, plr, PACK.rod) end
	P.set(plr, "Coins", (P.value(plr, "wallet", "Coins") or 0) + coinsFor(plr))
	prof.StarterPackBought = true
	publish(plr)
	remote:FireClient(plr, "bought")
	return true
end

remote.OnServerEvent:Connect(function(plr, action)
	if action ~= "buy" then return end
	local prof = profileOf(plr)
	if not prof or prof.StarterPackBought then return end
	if (tonumber(plr:GetAttribute("StarterPackEnds")) or 0) <= os.time() then return end
	local id = tonumber(PACK.productId) or 0
	if id <= 0 then
		remote:FireClient(plr, "soon")
		return
	end
	pcall(function() MarketplaceService:PromptProductPurchase(plr, id) end)
end)

task.spawn(function()
	while not _G.Purchases do task.wait(0.5) end
	_G.Purchases.register("StarterPack", PACK.productId, grant)
end)

local function joined(plr)
	for _ = 1, 60 do
		if profileOf(plr) then break end
		task.wait(1)
	end
	publish(plr)
end
Players.PlayerAdded:Connect(function(plr) task.spawn(joined, plr) end)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(joined, plr) end

-- keep the money preview fresh and close the offer when the time runs out
task.spawn(function()
	while true do
		task.wait(15)
		for _, plr in ipairs(Players:GetPlayers()) do pcall(publish, plr) end
	end
end)
