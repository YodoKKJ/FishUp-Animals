local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Foods = require(RS:WaitForChild("FoodConfig"))

local Remotes = RS:WaitForChild("Remotes")
local remote = Remotes:FindFirstChild("Food")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Food"
	remote.Parent = Remotes
end

local function profileOf(plr)
	local P = _G.Profile
	return P and P.get(plr)
end

local function ownedSet(prof)
	local set = {}
	for _, f in ipairs(Foods.LIST) do
		if f.price <= 0 and not f.robux then set[f.id] = true end
	end
	if prof and type(prof.FoodOwned) == "table" then
		for _, id in ipairs(prof.FoodOwned) do
			if Foods.byId(id) then set[id] = true end
		end
	end
	return set
end

local function equippedOf(prof)
	local id = prof and prof.FoodEquipped
	if Foods.byId(id) and ownedSet(prof)[id] then return id end
	return ""
end

local function apply(plr)
	local prof = profileOf(plr)
	if not (prof and plr.Parent) then return end
	local id = equippedOf(prof)
	plr:SetAttribute("Food", id)
	remote:FireClient(plr, "state", { owned = ownedSet(prof), equipped = id })
end

local function equip(plr, id)
	local prof = profileOf(plr)
	if not (prof and Foods.byId(id) and ownedSet(prof)[id]) then return end
	prof.FoodEquipped = id
	apply(plr)
	remote:FireClient(plr, "equipped", Foods.byId(id).name)
end

local function buy(plr, id)
	local def = Foods.byId(id)
	local prof = profileOf(plr)
	local P = _G.Profile
	if not (def and prof and P) then return end
	if ownedSet(prof)[id] then
		equip(plr, id)
		return
	end
	if def.robux then
		remote:FireClient(plr, "deny", "This bait is Robux only")
		return
	end
	local have = P.value(plr, "wallet", "Coins") or 0
	if have < def.price then
		remote:FireClient(plr, "deny", "Not enough money")
		return
	end
	P.set(plr, "Coins", have - def.price)
	if type(prof.FoodOwned) ~= "table" then prof.FoodOwned = {} end
	table.insert(prof.FoodOwned, id)
	prof.FoodEquipped = id
	apply(plr)
	remote:FireClient(plr, "bought", def.name)
end

local function grant(plr, id)
	local prof = profileOf(plr)
	if not (prof and Foods.byId(id)) or ownedSet(prof)[id] then return false end
	if type(prof.FoodOwned) ~= "table" then prof.FoodOwned = {} end
	table.insert(prof.FoodOwned, id)
	apply(plr)
	return true
end

_G.Food = { grant = grant }

local MarketplaceService = game:GetService("MarketplaceService")

local function robux(plr, id)
	local def = Foods.byId(id)
	local prof = profileOf(plr)
	if not (def and def.robux and prof) then return end
	if ownedSet(prof)[id] then
		equip(plr, id)
		return
	end
	local productId = tonumber(def.productId) or 0
	if productId <= 0 then
		remote:FireClient(plr, "deny", "This bait is not on sale yet")
		return
	end
	MarketplaceService:PromptProductPurchase(plr, productId)
end

task.spawn(function()
	local deadline = os.clock() + 30
	while not _G.Purchases and os.clock() < deadline do task.wait(0.5) end
	local Purchases = _G.Purchases
	if not Purchases then return end
	for _, def in ipairs(Foods.LIST) do
		if def.robux and (tonumber(def.productId) or 0) > 0 then
			Purchases.register("Ammo", def.productId, function(player)
				local prof = profileOf(player)
				if not prof then return false end
				if not ownedSet(prof)[def.id] then
					if type(prof.FoodOwned) ~= "table" then prof.FoodOwned = {} end
					table.insert(prof.FoodOwned, def.id)
				end
				prof.FoodEquipped = def.id
				apply(player)
				remote:FireClient(player, "bought", def.name)
				return true
			end)
		end
	end
end)

local lastAction = {}
local lastState = {}

remote.OnServerEvent:Connect(function(plr, action, id)
	if action == "state" then
		local t = os.clock()
		if (lastState[plr] or 0) + 0.25 > t then return end
		lastState[plr] = t
		apply(plr)
		return
	end
	local now = os.clock()
	if (lastAction[plr] or 0) + 0.25 > now then return end
	lastAction[plr] = now
	if type(id) ~= "string" then return end
	if action == "buy" then
		buy(plr, id)
	elseif action == "equip" then
		equip(plr, id)
	elseif action == "robux" then
		robux(plr, id)
	end
end)

local function watch(plr)
	while plr.Parent and not profileOf(plr) do
		task.wait(0.2)
	end
	if plr.Parent and profileOf(plr) then apply(plr) end
end

Players.PlayerAdded:Connect(function(plr) task.spawn(watch, plr) end)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(watch, plr) end
Players.PlayerRemoving:Connect(function(plr)
	lastAction[plr] = nil
	lastState[plr] = nil
end)
