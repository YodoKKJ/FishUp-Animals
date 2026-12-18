local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Rods = require(RS:WaitForChild("RodConfig"))

local Remotes = RS:WaitForChild("Remotes")
local remote = Remotes:FindFirstChild("Rods")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Rods"
	remote.Parent = Remotes
end

local function profileOf(plr)
	local P = _G.Profile
	return P and P.get(plr)
end

local function ownedSet(prof)
	local set = {}
	for _, f in ipairs(Rods.LIST) do
		if f.price <= 0 and not f.robux then set[f.id] = true end
	end
	if prof and type(prof.RodsOwned) == "table" then
		for _, id in ipairs(prof.RodsOwned) do
			if Rods.byId(id) then set[id] = true end
		end
	end
	return set
end

local function equippedOf(prof)
	local id = prof and prof.RodEquipped
	if Rods.byId(id) and ownedSet(prof)[id] then return id end
	return Rods.DEFAULT
end

local function apply(plr)
	local prof = profileOf(plr)
	if not (prof and plr.Parent) then return end
	local id = equippedOf(prof)
	plr:SetAttribute("Rod", id)
	remote:FireClient(plr, "state", { owned = ownedSet(prof), equipped = id })
end

local function equip(plr, id)
	local prof = profileOf(plr)
	if not (prof and Rods.byId(id) and ownedSet(prof)[id]) then return end
	prof.RodEquipped = id
	apply(plr)
	remote:FireClient(plr, "equipped", Rods.byId(id).name)
end

local function buy(plr, id)
	local def = Rods.byId(id)
	local prof = profileOf(plr)
	local P = _G.Profile
	if not (def and prof and P) then return end
	if ownedSet(prof)[id] then
		equip(plr, id)
		return
	end
	if def.robux then
		remote:FireClient(plr, "deny", "This rod is Robux only")
		return
	end
	local have = P.value(plr, "wallet", "Coins") or 0
	if have < def.price then
		remote:FireClient(plr, "deny", "Not enough money")
		return
	end
	P.set(plr, "Coins", have - def.price)
	if type(prof.RodsOwned) ~= "table" then prof.RodsOwned = {} end
	table.insert(prof.RodsOwned, id)
	prof.RodEquipped = id
	apply(plr)
	remote:FireClient(plr, "bought", def.name)
end

local MarketplaceService = game:GetService("MarketplaceService")

-- VIP: owning the VIP game pass gives the golden VIP Rod (kept in the profile once granted)
local Money = require(RS:WaitForChild("MonetizationConfig"))
local VIP_PASS = tonumber(Money.VIP_PASS_ID) or 0
local function grantVip(plr)
	local prof = profileOf(plr)
	if not prof then return end
	plr:SetAttribute("VIP", true)
	if type(prof.RodsOwned) ~= "table" then prof.RodsOwned = {} end
	if not table.find(prof.RodsOwned, "VIPRod") then
		table.insert(prof.RodsOwned, "VIPRod")
		remote:FireClient(plr, "bought", "VIP Rod")
	end
	apply(plr)
end
local function checkVip(plr)
	if VIP_PASS <= 0 then return end
	local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, VIP_PASS) end)
	if ok and owns then grantVip(plr) end
end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
	if bought and passId == VIP_PASS and VIP_PASS > 0 then grantVip(plr) end
end)
_G.GrantVip = grantVip

-- dev panel: give a rod ("all" = every rod) and equip it
_G.GrantRod = function(plr, id)
	local prof = profileOf(plr)
	if not prof then return false, "profile is not loaded" end
	if type(prof.RodsOwned) ~= "table" then prof.RodsOwned = {} end
	local list = {}
	if id == "all" then
		for _, f in ipairs(Rods.LIST) do table.insert(list, f.id) end
	elseif Rods.byId(id) then
		list = { id }
	else
		return false, "no such rod: " .. tostring(id)
	end
	for _, rid in ipairs(list) do
		if not table.find(prof.RodsOwned, rid) then table.insert(prof.RodsOwned, rid) end
	end
	if id ~= "all" then prof.RodEquipped = id end
	apply(plr)
	return true, #list
end

local function robux(plr, id)
	local def = Rods.byId(id)
	local prof = profileOf(plr)
	if not (def and def.robux and prof) then return end
	if ownedSet(prof)[id] then
		equip(plr, id)
		return
	end
	if def.vip then
		if VIP_PASS <= 0 then
			remote:FireClient(plr, "deny", "VIP is not on sale yet")
		else
			MarketplaceService:PromptGamePassPurchase(plr, VIP_PASS)
		end
		return
	end
	local productId = tonumber(def.productId) or 0
	if productId <= 0 then
		remote:FireClient(plr, "deny", "This rod is not on sale yet")
		return
	end
	MarketplaceService:PromptProductPurchase(plr, productId)
end

task.spawn(function()
	local deadline = os.clock() + 30
	while not _G.Purchases and os.clock() < deadline do task.wait(0.5) end
	local Purchases = _G.Purchases
	if not Purchases then return end
	for _, def in ipairs(Rods.LIST) do
		if def.robux and (tonumber(def.productId) or 0) > 0 then
			Purchases.register("Gun", def.productId, function(player)
				local prof = profileOf(player)
				if not prof then return false end
				if not ownedSet(prof)[def.id] then
					if type(prof.RodsOwned) ~= "table" then prof.RodsOwned = {} end
					table.insert(prof.RodsOwned, def.id)
				end
				prof.RodEquipped = def.id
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
	if plr.Parent and profileOf(plr) then
		apply(plr)
		checkVip(plr)
	end
end

Players.PlayerAdded:Connect(function(plr) task.spawn(watch, plr) end)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(watch, plr) end
Players.PlayerRemoving:Connect(function(plr)
	lastAction[plr] = nil
	lastState[plr] = nil
end)
