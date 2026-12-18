local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Cfg = require(RS:WaitForChild("GameConfig"))
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))
local Rebirth = require(RS:WaitForChild("RebirthConfig"))
local Money = require(RS:WaitForChild("MonetizationConfig"))

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("Rebirth")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Rebirth"
	remote.Parent = remotes
end

local SKIP = Money.REBIRTH_SKIP or { productId = 0 }

local function count(player)
	local Profile = _G.Profile
	return Profile and Profile.value(player, "stats", "Rebirths") or 0
end

_G.RebirthMult = function(player)
	return Rebirth.mult(count(player))
end

local lastTry = {}

local function doRebirth(player, paid)
	local Profile = _G.Profile
	if not (Rebirth.ENABLED and Profile and Profile.get(player)) then
		return false, "Not ready yet"
	end
	local n = count(player)
	if Rebirth.maxed(n) then
		return false, "Max rebirth reached!"
	end
	if paid and Profile.value(player, "wallet", "Coins") < Rebirth.cost(n) then
		return false, "Not enough cash!"
	end
	local pet = Rebirth.pet(n)
	if paid and pet then
		local A = _G.Animals
		if not (A and A.hasSpecies and A.hasSpecies(player, pet)) then
			return false, ("You need a%s %s!"):format(pet:match("^[AEIOUaeiou]") and "n" or "", pet)
		end
		if Rebirth.CONSUME_PET ~= false and not (A.takeSpecies and A.takeSpecies(player, pet)) then
			return false, "Could not take your " .. pet .. " - try again"
		end
	end
	Profile.set(player, "Coins", Cfg.COINS_START or 0)
	Training.set(player, 0)
	Profile.set(player, "Rebirths", n + 1)
	if Profile.saveSoon then Profile.saveSoon(player) else task.spawn(Profile.save, player) end
	remote:FireClient(player, "done", n + 1)
	return true
end

remote.OnServerEvent:Connect(function(player, action)
	local now = os.clock()
	if lastTry[player] and now - lastTry[player] < 1 then
		return
	end
	lastTry[player] = now
	if action == "rebirth" then
		local ok, why = doRebirth(player, true)
		if not ok then
			remote:FireClient(player, "fail", why)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastTry[player] = nil
end)

task.spawn(function()
	while true do
		for _, player in ipairs(Players:GetPlayers()) do
			local pet = Rebirth.pet(count(player))
			local A = _G.Animals
			local has = false
			if pet and A and A.hasSpecies then
				local ok, r = pcall(A.hasSpecies, player, pet)
				has = ok and r == true
			end
			if player:GetAttribute("RebirthHasPet") ~= has then
				player:SetAttribute("RebirthHasPet", has)
			end
		end
		task.wait(1)
	end
end)

task.spawn(function()
	while not _G.Purchases do
		task.wait(0.25)
	end
	_G.Purchases.register("RebirthSkip", SKIP.productId, function(player)
		local Profile = _G.Profile
		if not (Profile and Profile.get(player)) then
			return false
		end
		if doRebirth(player, false) then
			return true
		end
		local bonus = _G.Shop and _G.Shop.cashPack and _G.Shop.cashPack(player, 2) or 0
		Profile.set(player, "Coins", Profile.value(player, "wallet", "Coins") + bonus)
		remote:FireClient(player, "fail", "Max rebirth reached - you got cash instead")
		return true
	end)
end)
