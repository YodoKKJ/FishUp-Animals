local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameCfg = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))
local Config = require(ReplicatedStorage.Shared.Config)

local remote = ReplicatedStorage.Remotes:WaitForChild("Admin")
local A = Config.Admin
local PREFIX = "/admin"

local banStore
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStores.Bans)
	end)
	banStore = ok and result or nil
end

local authCache = {}

local function isAdmin(player)
	if not player then return false end
	if authCache[player.UserId] ~= nil then return authCache[player.UserId] end

	local ok = false
	local failed = false
	for _, id in ipairs(A.UserIds) do
		if player.UserId == id then ok = true break end
	end
	if not ok and (A.GroupId or 0) > 0 then
		local good, rank = pcall(function() return player:GetRankInGroup(A.GroupId) end)
		if not good then failed = true end
		if good and type(rank) == "number" and rank >= (A.MinRank or 255) then ok = true end
	end
	if not ok and A.OwnerIsAdmin then
		if game.CreatorType == Enum.CreatorType.User then
			ok = player.UserId == game.CreatorId
		elseif game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
			local good, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
			if not good then failed = true end
			ok = good and rank == 255
		end
	end
	if not ok and A.StudioAlwaysAdmin and RunService:IsStudio() then ok = true end

	if ok or not failed then authCache[player.UserId] = ok end
	return ok
end
Players.PlayerRemoving:Connect(function(player) authCache[player.UserId] = nil end)

local function audit(admin, action, target, args, result)
	print(("[Admin] %s | %s -> %s | %s | %s"):format(
		admin and admin.Name or "SYSTEM", action, tostring(target),
		tostring(args or ""), tostring(result or "ok")))
end

local function findPlayer(name)
	if type(name) ~= "string" or name == "" then return nil, "give a player name" end
	local id = name:match("^#(%d+)$")
	if id then
		local player = Players:GetPlayerByUserId(tonumber(id))
		if player then return player end
		return nil, "that player is not on this server"
	end
	local needle = name:lower()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Name:lower() == needle or player.DisplayName:lower() == needle then
			return player
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Name:lower():sub(1, #needle) == needle then return player end
	end
	return nil, "no such player: " .. name
end

local function num(v)
	local n = tonumber(v)
	if n and n == n and math.abs(n) ~= math.huge then return n end
	return nil
end

local function stat(player, key)
	local Profile = _G.Profile
	return Profile and Profile.value(player, "wallet", key) or 0
end

local function setStat(player, key, amount)
	local Profile = _G.Profile
	if Profile then Profile.set(player, key, amount) end
end

local handlers = {}

handlers.coins = function(admin, who, amount)
	local player, err = findPlayer(who)
	if not player then return err end
	local n = num(amount)
	if not n then return "give a number" end
	setStat(player, "Coins", stat(player, "Coins") + math.floor(n))
	audit(admin, "ADD_COINS", player.UserId, n)
	return ("%s: +%s cash"):format(player.Name, GameCfg.fmtMoney(math.floor(n)))
end

handlers.removecoins = function(admin, who, amount)
	local player, err = findPlayer(who)
	if not player then return err end
	local n = num(amount)
	if not n then return "give a number" end
	setStat(player, "Coins", math.max(0, stat(player, "Coins") - math.floor(n)))
	audit(admin, "REMOVE_COINS", player.UserId, n)
	return ("%s: -%s cash"):format(player.Name, GameCfg.fmtMoney(math.floor(n)))
end

handlers.setcoins = function(admin, who, amount)
	local player, err = findPlayer(who)
	if not player then return err end
	local n = num(amount)
	if not n then return "give a number" end
	setStat(player, "Coins", math.max(0, math.floor(n)))
	audit(admin, "SET_COINS", player.UserId, n)
	return ("%s: cash = %s"):format(player.Name, GameCfg.fmtMoney(math.floor(n)))
end

handlers.boost = function(admin, kind, mult, minutes, scope)
	local Boost = _G.GlobalBoost
	if not Boost then return "GlobalBoostService is not running" end

	local kinds = table.concat(Boost.kinds(), " | ")

	if tostring(kind):lower() == "off" then
		Boost.clear(admin and admin.Name)
		audit(admin, "BOOST", 0, "off")
		return "every boost is off, on every server"
	end

	kind = tostring(kind):lower()
	local n = num(mult)
	if not n then
		return ("usage: boost <%s> <multiplier> [minutes] [here|all]   |   boost off")
			:format(kinds)
	end

	local everywhere = tostring(scope or "all"):lower() ~= "here"
	local mins = num(minutes) or 0

	local now, why = Boost.set(kind, n, mins, everywhere, admin and admin.Name)
	if not now then
		return ("%s - pick one of: %s"):format(tostring(why), kinds)
	end

	audit(admin, "BOOST", 0, ("%s x%.2f %s"):format(kind, now, everywhere and "all" or "here"))

	local where = everywhere and "on every server" or "on this server only"
	if now <= 1 then
		return ("%s boost is off %s"):format(kind, where)
	end
	if mins > 0 then
		return ("%s boost x%.2f for %d minutes, %s"):format(kind, now, mins, where)
	end
	return ("%s boost x%.2f with no time limit, %s"):format(kind, now, where)
end

handlers.kick = function(admin, who, ...)
	local player, err = findPlayer(who)
	if not player then return err end
	local reason = table.concat({ ... }, " ")
	audit(admin, "KICK", player.UserId, reason)
	player:Kick(reason ~= "" and reason or "Kicked by admin")
	return ("kicked %s"):format(player.Name)
end

handlers.ban = function(admin, who, ...)
	local player, err = findPlayer(who)
	if not player then return err end
	local reason = table.concat({ ... }, " ")
	if not banStore then return "no DataStore, cannot save the ban" end
	local ok = pcall(function()
		banStore:SetAsync("b_" .. player.UserId, { reason = reason, at = os.time() })
	end)
	audit(admin, "BAN", player.UserId, reason, ok and "ok" or "error")
	if ok then
		player:Kick(reason ~= "" and reason or "Banned by admin")
		return ("banned %s"):format(player.Name)
	end
	return "could not save the ban"
end

handlers.unban = function(admin, id)
	local userId = num(id)
	if not userId then return "give a UserId - the player is offline" end
	if not banStore then return "no DataStore" end
	local ok = pcall(function() banStore:RemoveAsync("b_" .. math.floor(userId)) end)
	audit(admin, "UNBAN", userId, "", ok and "ok" or "error")
	return ok and ("unbanned %d"):format(userId) or "failed"
end

handlers.teleport = function(admin, who)
	local player, err = findPlayer(who)
	if not player then return err end
	local from = admin.Character and admin.Character:FindFirstChild("HumanoidRootPart")
	local to = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (from and to) then return "both players need to be spawned" end
	from.CFrame = to.CFrame * CFrame.new(0, 0, 4)
	audit(admin, "TELEPORT", player.UserId, "")
	return ("teleported to %s"):format(player.Name)
end

handlers.give = function(admin, amount)
	local n = num(amount)
	if not n then return "give a number" end
	for _, player in ipairs(Players:GetPlayers()) do
		setStat(player, "Coins", stat(player, "Coins") + math.floor(n))
	end
	remote:FireAllClients("announce", {
		text = ("Everyone got %s!"):format(GameCfg.fmtMoney(math.floor(n))),
		fromUserId = admin and admin.UserId or 0,
		fromName = admin and admin.Name or "ADMIN",
	})
	audit(admin, "GIVE_ALL", 0, n)
	return ("+%s cash for everyone here"):format(GameCfg.fmtMoney(math.floor(n)))
end

handlers.freereset = function(admin, who)
	local player, err = findPlayer(who)
	if not player then return err end
	if not _G.FreeReward then return "free reward not ready" end
	local ok, why = _G.FreeReward.reset(player)
	if not ok then return tostring(why) end
	audit(admin, "FREE_RESET", player.UserId, "")
	return ("%s: free reward can be claimed again"):format(player.Name)
end

handlers.freegive = function(admin, who)
	local player, err = findPlayer(who)
	if not player then return err end
	if not _G.FreeReward then return "free reward not ready" end
	local ok, coins = _G.FreeReward.grant(player)
	if not ok then return tostring(coins) end
	audit(admin, "FREE_GRANT", player.UserId, coins)
	return ("%s: free reward paid, +%d XP"):format(player.Name, coins)
end

handlers.speed = function(admin, who, amount)
    local player, err = findPlayer(who)
    if not player then return err end

    local n = num(amount)
    if not n then

        local txt = tostring(amount):upper()
        local base, suffix = txt:match("^([%d%.]+)([KMBT]?)$")
        local mult = ({ K = 1e3, M = 1e6, B = 1e9, T = 1e12 })[suffix] or 1
        n = base and (tonumber(base) or 0) * mult or nil
    end
    if not n then return "give a level, e.g. 1, 50, 500" end

    local L = require(game:GetService("ReplicatedStorage"):WaitForChild("LevelConfig"))
    n = math.clamp(math.floor(n), 1, L.MAX_LEVEL)
    Training.set(player, L.totalFor(n))
    audit(admin, "SET_LEVEL", player.UserId, n)
    return ("%s: Level %d = Strength %d"):format(
        player.Name, n, tonumber(player:GetAttribute("Speed")) or 0)
end

handlers.level = function(admin, who, kind, level)
	local player, err = findPlayer(who)
	if not player then return err end
	local U = require(ReplicatedStorage:WaitForChild("UpgradeConfig"))
	local key = ({ mill = "MILL", treadmill = "MILL", plot = "PEN", pen = "PEN" })[tostring(kind):lower()]
	local n = num(level)
	if not key or not n then
		return ("usage: level <player> <mill|plot> <1-%d>"):format(U.maxLevel("MILL"))
	end
	local PU = _G.PlotUpgrade
	if not (PU and PU.setLevel) then return "upgrade service is not running" end
	if not PU.levelOf(player, key) then return player.Name .. " has no plot yet" end
	n = math.clamp(math.floor(n), 1, U.maxLevel(key))
	PU.setLevel(player, key, n)
	audit(admin, "SET_LEVEL", player.UserId, ("%s %d"):format(key, n))
	return ("%s: %s level = %d"):format(player.Name, key == "MILL" and "dummy" or "plot", n)
end

handlers.announce = function(admin, ...)
	local text = table.concat({ ... }, " ")
	if text == "" then return "nothing to announce" end
	local okFilter, filtered = pcall(function()
		return game:GetService("TextService"):FilterStringAsync(text, admin and admin.UserId or 0):GetNonChatStringForBroadcastAsync()
	end)
	if not okFilter or type(filtered) ~= "string" then return "text filter failed, try again" end
	text = filtered
	remote:FireAllClients("announce", {
		text = text,
		fromUserId = admin and admin.UserId or 0,
		fromName = admin and admin.Name or "ADMIN",
	})
	audit(admin, "ANNOUNCE", 0, text)
	return "sent"
end

local Rarity = require(ReplicatedStorage:WaitForChild("AnimalRarity"))

local function animalFolder(zone)
	local lib = workspace:FindFirstChild("AnimalLibrary") or ReplicatedStorage:FindFirstChild("AnimalLibrary")
	return lib and lib:FindFirstChild("Zone" .. zone)
end

handlers.pet = function(admin, who, zone, species, size, mutation)
	local player, err = findPlayer(who)
	if not player then return err end
	local Cfg = require(ReplicatedStorage:WaitForChild("GameConfig"))
	local Mutations = require(ReplicatedStorage:WaitForChild("MutationConfig"))
	local z = num(zone)
	z = z and math.floor(z)
	species = (tostring(species or ""):gsub("_", " "))
	local folder = z and animalFolder(z)
	if not (folder and folder:FindFirstChild(species)) then
		return "usage: pet <player> <zone> <Species_Name> <size 1-6> [mutation|none]"
	end
	if not (_G.Animals and _G.Animals.grant) then return "animals are not ready" end
	local tier = math.clamp(tonumber(Rarity[species]) or 1, 1, #Cfg.TIERS)
	local s = math.clamp(math.floor(num(size) or 3), 1, #Cfg.SIZES)
	local mut = Mutations.byId(mutation) and mutation or nil
	local tool = _G.Animals.grant(player, z, tier, s, { species = species, mutation = mut })
	if tool == false then return player.Name .. ": backpack is full" end
	if not tool then return "could not create the pet" end
	audit(admin, "GIVE_PET", player.UserId, ("%d %s %d %s"):format(z, species, s, mut or "none"))
	return ("%s: +%s%s (%s, %s)"):format(player.Name, mut and (mut .. " ") or "", species,
		Cfg.TIERS[tier].name, Cfg.SIZES[s].name)
end

handlers.food = function(admin, who, id)
	local player, err = findPlayer(who)
	if not player then return err end
	if not (_G.Food and _G.Food.grant) then return "bait service is not ready" end
	if not (_G.Profile and _G.Profile.get(player)) then return "profile is not loaded" end
	local Foods = require(ReplicatedStorage:WaitForChild("FoodConfig"))
	local list = {}
	if tostring(id):lower() == "all" then
		for _, f in ipairs(Foods.LIST) do table.insert(list, f.id) end
	elseif Foods.byId(id) then
		list = { id }
	else
		return "unknown bait: " .. tostring(id)
	end
	local given = 0
	for _, foodId in ipairs(list) do
		if _G.Food.grant(player, foodId) then given += 1 end
	end
	audit(admin, "GIVE_FOOD", player.UserId, tostring(id))
	return ("%s: +%d bait (already owned: %d)"):format(player.Name, given, #list - given)
end
handlers.bait = handlers.food

handlers.trail = function(admin, who, id)
	local player, err = findPlayer(who)
	if not player then return err end
	if not (_G.Trails and _G.Trails.grant) then return "trail service is not ready" end
	if not (_G.Profile and _G.Profile.get(player)) then return "profile is not loaded" end
	local Trails = require(ReplicatedStorage:WaitForChild("TrailConfig"))
	local list = {}
	if tostring(id):lower() == "all" then
		for _, t in ipairs(Trails.LIST) do table.insert(list, t.id) end
	elseif Trails.byId(id) then
		list = { id }
	else
		return "unknown trail: " .. tostring(id)
	end
	local given = 0
	for _, trailId in ipairs(list) do
		if _G.Trails.grant(player, trailId) then given += 1 end
	end
	audit(admin, "GIVE_TRAIL", player.UserId, tostring(id))
	return ("%s: +%d trails (already owned: %d)"):format(player.Name, given, #list - given)
end

handlers.rebirths = function(admin, who, amount)
	local player, err = findPlayer(who)
	if not player then return err end
	local n = num(amount)
	if not n then return "give a number" end
	local Profile = _G.Profile
	if not (Profile and Profile.get(player)) then return "profile is not loaded" end
	local Rebirth = require(ReplicatedStorage:WaitForChild("RebirthConfig"))
	n = math.clamp(math.floor(n), 0, #Rebirth.LEVELS)
	Profile.set(player, "Rebirths", n)
	audit(admin, "SET_REBIRTHS", player.UserId, n)
	return ("%s: Rebirths = %d"):format(player.Name, n)
end

handlers.index = function(admin, who)
	local player, err = findPlayer(who)
	if not player then return err end
	if not (_G.PetIndex and _G.PetIndex.discover) then return "index is not ready" end
	local Cfg = require(ReplicatedStorage:WaitForChild("GameConfig"))
	local added = 0
	for zone = 1, Cfg.ZONES do
		for slot = 1, 8 do
			if _G.PetIndex.discover(player, zone, slot, true) then added += 1 end
		end
	end
	audit(admin, "UNLOCK_INDEX", player.UserId, added)
	return ("%s: %d index entries unlocked (rewards can be claimed in the Index)"):format(player.Name, added)
end

local function run(admin, line)
	local parts = {}
	for word in tostring(line):gmatch("%S+") do parts[#parts + 1] = word end
	if parts[1] ~= PREFIX then
		return ("commands start with %s"):format(PREFIX)
	end
	local verb = (parts[2] or ""):lower()
	local handler = handlers[verb]
	if not handler then
		local names = {}
		for key in pairs(handlers) do names[#names + 1] = key end
		table.sort(names)
		return "unknown command. try: " .. table.concat(names, ", ")
	end
	local ok, result = pcall(handler, admin, table.unpack(parts, 3))
	if not ok then return "error: " .. tostring(result) end
	return tostring(result)
end

local function roster()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		list[#list + 1] = {
			userId = player.UserId,
			name = player.Name,
			coins = stat(player, "Coins"),
		}
	end
	return list
end

remote.OnServerEvent:Connect(function(player, action, payload)
	if action == "auth" then
		local ok = isAdmin(player)
		remote:FireClient(player, "auth", ok)
		if ok then remote:FireClient(player, "state", roster()) end
		return
	end

	if not isAdmin(player) then
		remote:FireClient(player, "denied")
		return
	end

	if action == "state" then
		remote:FireClient(player, "state", roster())
	elseif action == "cmd" and type(payload) == "string" then
		remote:FireClient(player, "reply", run(player, payload))
		remote:FireClient(player, "state", roster())
	end
end)

if banStore then
	Players.PlayerAdded:Connect(function(player)
		local ok, record = pcall(function()
			return banStore:GetAsync("b_" .. player.UserId)
		end)
		if ok and type(record) == "table" then
			player:Kick(record.reason ~= "" and record.reason or "Banned")
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	task.delay(2, function()
		if player.Parent and isAdmin(player) then
			remote:FireClient(player, "auth", true)
		end
	end)
end)
