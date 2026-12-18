local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))

local Config = require(game.ReplicatedStorage.Shared.Config)
local Cfg = require(game.ReplicatedStorage:WaitForChild("GameConfig"))
local OfflineConfig = require(game.ReplicatedStorage:WaitForChild("OfflineEarningsConfig"))
local OfflineIncome = require(game.ReplicatedStorage.Shared:WaitForChild("OfflineEarnings"))
local HttpService = game:GetService("HttpService")

local function stampOfflineCheckpoint(data, player, now)
    local previous = data.OfflineEarnings
    local moneyMult = tonumber(player:GetAttribute("MoneyMult"))
        or (type(previous) == "table" and previous.MoneyMultiplier) or 1
    data.OfflineEarnings = OfflineIncome.Checkpoint(data.NestAnimals, function(record)
        return Cfg.petIncome(record.zone or 1, record.size or 1, record.tier or 1, record.luck, record)
    end, moneyMult, now, OfflineConfig, type(previous) == "table" and previous.ClaimToken or nil)
end

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStores.Profile)
	end)
	store = ok and result or nil
end

local LEADER = { Coins = Cfg.COINS_START or 0 }
local STATS = { RobuxSpent = 0, Playtime = 0, Rebirths = 0, Caught = 0 }
local DEFAULT_SETTINGS = Config.DefaultSettings
local SESSION_TTL = 90
local AUTOSAVE_EVERY = 60
local PLAYTIME_TICK = 1

local profiles = {}

local Profile = {}
_G.Profile = Profile

function Profile.get(player)
	return profiles[player]
end

local frozen = {}
function Profile.value(player, folder, key)
	local f = player:FindFirstChild(folder)
	local v = f and f:FindFirstChild(key)
	if v then return v.Value end
	local keep = frozen[player]
	return keep and keep[folder .. "." .. key] or 0
end

function Profile.set(player, key, amount)
	for _, folder in ipairs({ "wallet", "stats" }) do
		local f = player:FindFirstChild(folder)
		local v = f and f:FindFirstChild(key)
		if v then
			amount = tonumber(amount) or 0
			if amount ~= amount then amount = 0 end
			v.Value = math.clamp(math.floor(amount), 0, 9e18)
			local keep = frozen[player]
			if keep then keep[folder .. "." .. key] = v.Value end
			return v.Value
		end
	end
	local keep = frozen[player]
	if keep then
		for _, folder in ipairs({ "wallet", "stats" }) do
			local k = folder .. "." .. key
			if keep[k] ~= nil then
				amount = tonumber(amount) or 0
				if amount ~= amount then amount = 0 end
				keep[k] = math.clamp(math.floor(amount), 0, 9e18)
				return keep[k]
			end
		end
	end
	return nil
end

local function build(player, saved)
	local wallet = player:FindFirstChild("wallet")
	if not wallet then
		wallet = Instance.new("Folder")
		wallet.Name = "wallet"
		wallet.Parent = player
	end
	for key, fallback in pairs(LEADER) do
		local v = wallet:FindFirstChild(key)
		if not v then
			v = Instance.new("IntValue")
			v.Name = key
			v.Parent = wallet
		end
		v.Value = tonumber(saved[key]) or fallback
	end

	local stats = player:FindFirstChild("stats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "stats"
		stats.Parent = player
	end
	for key, fallback in pairs(STATS) do
		local v = stats:FindFirstChild(key)
		if not v then
			v = Instance.new("IntValue")
			v.Name = key
			v.Parent = stats
		end
		v.Value = tonumber(saved[key]) or fallback
	end

	local xp = tonumber(saved.XP)
	if not xp then
		local old = tonumber(saved.Speed) or 0
		xp = old > (Cfg.SPEED_START or 1) and Training.fromOldStrength(old) or 0
	end
	Training.set(player, xp)
end

local function snapshot(player)
	local out = {}
	for key in pairs(LEADER) do out[key] = Profile.value(player, "wallet", key) end
	for key in pairs(STATS) do out[key] = Profile.value(player, "stats", key) end
	local profile = profiles[player]
	if profile then
		out.Settings = profile.Settings
		out.FreeRewardClaimed = profile.FreeRewardClaimed
		out.SpeedMult = profile.SpeedMult
		out.Speed = tonumber(player:GetAttribute("Speed")) or Cfg.SPEED_START or 1
		out.XP = Training.xp(player)
		out.PetIndex = profile.PetIndex
		out.IndexClaimed = profile.IndexClaimed
		out.IndexBackup = profile.IndexBackup
		out.NestAnimals = profile.NestAnimals
		out.TrailsOwned = profile.TrailsOwned
		out.TrailEquipped = profile.TrailEquipped
    out.FoodOwned = profile.FoodOwned
    out.FoodEquipped = profile.FoodEquipped
    out.RodsOwned = profile.RodsOwned
    out.RodEquipped = profile.RodEquipped
		out.AutoSell = profile.AutoSell -- Auto Sell rules (AutoSellService)
		out.RedeemedCodes = profile.RedeemedCodes -- promo codes already used (CodesService)
		out.FirstCatchDone = profile.FirstCatchDone == true -- the special first catch was given (ThrowService)
		out.StarterPackBought = profile.StarterPackBought == true -- StarterPackService
		out.StarterPackUntil = tonumber(profile.StarterPackUntil)
		out.PetInventory = profile.PetInventory
		out.LuckyThrows = math.max(0, math.floor(tonumber(player:GetAttribute("LuckyThrows")) or 0))
		out.PlotLevel = profile.PlotLevel
		out.MillLevel = profile.MillLevel
		out.BagState = profile.BagState
		out.Receipts = profile.Receipts
		out.GiftedPasses = profile.GiftedPasses
		out.Daily = profile.Daily
		out.PlaytimeRewardsClaimed = profile.PlaytimeRewardsClaimed
		out.TradePending = profile.TradePending
		out.OfflineEarnings = profile.OfflineEarnings
		out.OfflineReward = profile.OfflineReward
		out.OfflineClaim = profile.OfflineClaim
		stampOfflineCheckpoint(out, player, os.time())
	end
	return out
end

local function lockedByOther(old)
	return type(old) == "table" and type(old.SessionJob) == "string"
		and old.SessionJob ~= game.JobId
		and os.time() - (tonumber(old.SessionAt) or 0) < SESSION_TTL
end

local saveSeq = {}
local leaving = {}
local savingUser = {}

local profileLocks, pendingCommits = {}, {}
local function deepCopy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for key, item in pairs(value) do out[key] = deepCopy(item) end
    return out
end
local function equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for key, value in pairs(a) do if not equal(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end
local function acquireProfile(player, timeout)
    local deadline = os.clock() + (timeout or 30)
    while profileLocks[player] and os.clock() < deadline do task.wait(.05) end
    if profileLocks[player] or not profiles[player] then return false end
    profileLocks[player] = true
    return true
end
local function releaseProfile(player)
    profileLocks[player] = nil
    local busy = pendingCommits[player] ~= nil
    player:SetAttribute("ProfileCommitBusy", busy)
end
local function tradeConflict(player)
    local live = profiles[player]
    return player:GetAttribute("TradeSaving") == true
        or (live ~= nil and live.TradePending ~= nil)
end
local function persistCandidate(player, pending)
    if not store or not profiles[player] or tradeConflict(player) then return false end
    for attempt = 1, 3 do
        if tradeConflict(player) then return false end
        local wrote = false
        local ok, result = pcall(function()
            return store:UpdateAsync("p_" .. player.UserId, function(old)
                wrote = false
                if lockedByOther(old) or tradeConflict(player) then return nil end
                if pending.kind == "offline" then
                    if type(old) == "table" and type(old.OfflineClaim) == "table"
                        and old.OfflineClaim.Id == pending.rewardId then
                        wrote = true
                        return old
                    end
                    local data = deepCopy(snapshot(player))
                    if not OfflineIncome.ApplyClaim(data, pending.rewardId, os.time(), OfflineConfig) then return nil end
                    local checkpointNow = os.time()
                    stampOfflineCheckpoint(data, player, checkpointNow)
                    data.SessionJob, data.SessionAt = game.JobId, checkpointNow
                    wrote = true
                    return data
                end
                local data = deepCopy(snapshot(player))
                for _, key in ipairs(pending.fields) do
                    data[key] = deepCopy(pending.candidate[key])
                end
                local checkpointNow = os.time()
                stampOfflineCheckpoint(data, player, checkpointNow)
                data.SessionJob, data.SessionAt = game.JobId, checkpointNow
                wrote = true
                return data
            end)
        end)
        if ok and wrote and type(result) == "table" then
            local live = profiles[player]
            if not live then return false end
            if pending.kind == "offline" then
                live.OfflineReward = deepCopy(result.OfflineReward)
                live.OfflineClaim = deepCopy(result.OfflineClaim)
                local granted = type(result.OfflineClaim) == "table" and tonumber(result.OfflineClaim.Amount) or 0
                Profile.set(player, "Coins", Profile.value(player, "wallet", "Coins") + (granted or 0))
            else
                for _, key in ipairs(pending.fields) do
                    if key == "RobuxSpent" then
                        Profile.set(player, key, result[key] or 0)
                    else
                        live[key] = deepCopy(result[key])
                    end
                end
            end
            pendingCommits[player] = nil
            if pending.onCommitted then task.defer(pending.onCommitted, player) end
            return true
        end
        if not ok then warn("[Profile] candidate persistence failed: " .. tostring(result)) end
        if attempt < 3 then task.wait(attempt) end
    end
    pending.deferred = true
    return false
end
function Profile.claimOffline(player, rewardId)
    if type(rewardId) ~= "string" or #rewardId == 0 or #rewardId > 128
        or leaving[player] or tradeConflict(player) or not acquireProfile(player) then
        return { Ok = false, Message = "Please try again in a moment." }
    end
    local ok, response = pcall(function()
        if tradeConflict(player) then return { Ok = false, Message = "Please finish your trade first." } end
        if pendingCommits[player] and not persistCandidate(player, pendingCommits[player]) then
            return { Ok = false, Message = "Could not save your reward. Please try again." }
        end
        local live = profiles[player]
        local last = live and live.OfflineClaim
        if type(last) == "table" and last.Id == rewardId then
            return { Ok = true, Id = rewardId, Amount = tonumber(last.Amount) or 0, AlreadyClaimed = true }
        end
        local reward = OfflineIncome.GetReward(live, OfflineConfig)
        if not reward or reward.Id ~= rewardId then
            return { Ok = false, Message = "This reward is no longer available." }
        end
        player:SetAttribute("ProfileCommitBusy", true)
        pendingCommits[player] = { kind = "offline", rewardId = reward.Id }
        if not persistCandidate(player, pendingCommits[player]) then
            return { Ok = false, Message = "Could not save your reward. Please try again." }
        end
        local claimed = profiles[player] and profiles[player].OfflineClaim
        return { Ok = true, Id = rewardId, Amount = claimed and claimed.Amount or 0 }
    end)
    releaseProfile(player)
    if not ok then
        warn("[Profile] offline claim failed: " .. tostring(response))
        return { Ok = false, Message = "Could not collect your reward. Please try again." }
    end
    return response
end

local function saveUnlocked(player, release)
	if not store then return false end
	if not profiles[player] then return false end
	if leaving[player] and not release then return false end
	local data = deepCopy(snapshot(player))
	local key = "p_" .. player.UserId
	local seq = (saveSeq[player] or 0) + 1
	saveSeq[player] = seq
	for attempt = 1, 3 do
		if saveSeq[player] ~= seq then return false end
		local wrote, stale = false, false
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				if saveSeq[player] ~= seq then
					wrote, stale = false, true
					return nil
				end
				if lockedByOther(old) then
					wrote = false
					return nil
				end
				data.SessionJob = (not release) and game.JobId or nil
				data.SessionAt = os.time()
				stampOfflineCheckpoint(data, player, data.SessionAt)
				wrote = true
				return data
			end)
		end)
		if ok then
			if not wrote and not stale then
				warn(("[Profile] save skipped for %s: session locked by another server"):format(player.Name))
			end
			return wrote
		end
		warn(("[Profile] save %d/3 failed for %s: %s"):format(attempt, player.Name, tostring(err)))
		if attempt < 3 then task.wait(attempt * 2) end
	end
	return false
end

local SAVE_SOON_DELAY = 8
local saveQueued = {}
function Profile.saveSoon(player)
	if saveQueued[player] then return end
	saveQueued[player] = true
	task.delay(SAVE_SOON_DELAY, function()
		saveQueued[player] = nil
		if player.Parent and profiles[player] and not leaving[player] then Profile.save(player) end
	end)
end

function Profile.save(player, release)
    if not acquireProfile(player, release and 90 or 30) then return false end
    local ok, result = pcall(function()
        if pendingCommits[player] and not persistCandidate(player, pendingCommits[player]) then
            if not release then return false end
            pendingCommits[player] = nil
        end
        return saveUnlocked(player, release)
    end)
    releaseProfile(player)
    return ok and result == true
end

local loaded = Instance.new("BindableEvent")
loaded.Name = "ProfileLoaded"
Profile.Loaded = loaded.Event

local function releaseLock(player)
	if not store then return end
	pcall(function()
		store:UpdateAsync("p_" .. player.UserId, function(old)
			if type(old) == "table" and old.SessionJob == game.JobId then
				old.SessionJob = nil
				return old
			end
			return nil
		end)
	end)
end

local function load(player)
	local saved = {}
	local offlineClaimToken = HttpService:GenerateGUID(false)
	if store then
		while savingUser[player.UserId] and player.Parent do task.wait(0.1) end
		if not player.Parent then return end
		local key = "p_" .. player.UserId
		local loadedOk = false
		for attempt = 1, 32 do
			local busy = false
			local ok, result = pcall(function()
				return store:UpdateAsync(key, function(old)
					if lockedByOther(old) then
						busy = true
						return nil
					end
					old = type(old) == "table" and old or {}
					local now = os.time()
					OfflineIncome.Reserve(old, now, OfflineConfig, offlineClaimToken)
					old.SessionJob = game.JobId
					old.SessionAt = now
					return old
				end)
			end)
			if ok and not busy then
				if type(result) == "table" then saved = result end
				loadedOk = true
				break
			end
			if not ok then
				warn("[Profile] load failed for " .. player.Name .. ": " .. tostring(result))
				if RunService:IsStudio() and tostring(result):find("403", 1, true) then break end
			end
			if not player.Parent then return end
			task.wait(3)
		end
		if not loadedOk and RunService:IsStudio() then
			warn("[Profile] DataStores unavailable in Studio (Game Settings > Security > Enable Studio Access to API Services). Using a fresh profile that will not be saved.")
			store = nil
			loadedOk = true
		end
		if not loadedOk then
			player:Kick("Could not load your data. Please rejoin in a minute.")
			return
		end
		if not player.Parent then
			releaseLock(player)
			return
		end
	end

	local recovery = require(game.ServerScriptService:WaitForChild("TradeTransactions"))
	if not recovery.recover(saved) then
		releaseLock(player)
		player:Kick("Could not recover your trade. Please rejoin in a minute.")
		return
	end
	if not player.Parent then
		releaseLock(player)
		return
	end
	local settings = {}
	for key, value in pairs(DEFAULT_SETTINGS) do settings[key] = value end
	if type(saved.Settings) == "table" then
		for key, value in pairs(saved.Settings) do
			if settings[key] ~= nil and type(value) == type(settings[key]) then
				settings[key] = value
			end
		end
	end

	profiles[player] = {
		Settings = settings,
		FreeRewardClaimed = saved.FreeRewardClaimed == true,
		SpeedMult = tonumber(saved.SpeedMult) or 1,
		NestAnimals = type(saved.NestAnimals) == "table" and saved.NestAnimals or {},
		PetIndex = type(saved.PetIndex) == "table" and saved.PetIndex or {},
		IndexClaimed = type(saved.IndexClaimed) == "table" and saved.IndexClaimed or {},
		IndexBackup = type(saved.IndexBackup) == "table" and saved.IndexBackup or nil,
		TrailsOwned = type(saved.TrailsOwned) == "table" and saved.TrailsOwned or {},
		TrailEquipped = type(saved.TrailEquipped) == "string" and saved.TrailEquipped or "",
        FoodOwned = type(saved.FoodOwned) == "table" and saved.FoodOwned or {},
        FoodEquipped = type(saved.FoodEquipped) == "string" and saved.FoodEquipped or "",
        RodsOwned = type(saved.RodsOwned) == "table" and saved.RodsOwned or {},
        RodEquipped = type(saved.RodEquipped) == "string" and saved.RodEquipped or "",
		AutoSell = type(saved.AutoSell) == "table" and saved.AutoSell or nil,
		RedeemedCodes = type(saved.RedeemedCodes) == "table" and saved.RedeemedCodes or {},
		FirstCatchDone = saved.FirstCatchDone == true,
		StarterPackBought = saved.StarterPackBought == true,
		StarterPackUntil = tonumber(saved.StarterPackUntil),
		PetInventory = type(saved.PetInventory) == "table" and saved.PetInventory or {},
		PlotLevel = tonumber(saved.PlotLevel) or 1,
		MillLevel = tonumber(saved.MillLevel) or 1,
		BagState = type(saved.BagState) == "table" and saved.BagState or nil,
		Receipts = type(saved.Receipts) == "table" and saved.Receipts or {},
		GiftedPasses = type(saved.GiftedPasses) == "table" and saved.GiftedPasses or {},
		Daily = type(saved.Daily) == "table" and saved.Daily or nil,
		PlaytimeRewardsClaimed = type(saved.PlaytimeRewardsClaimed) == "table" and saved.PlaytimeRewardsClaimed or {},
		OfflineEarnings = type(saved.OfflineEarnings) == "table" and saved.OfflineEarnings or nil,
		OfflineReward = type(saved.OfflineReward) == "table" and saved.OfflineReward or nil,
		OfflineClaim = type(saved.OfflineClaim) == "table" and saved.OfflineClaim or nil,
	}
	player:SetAttribute("LuckyThrows", math.max(0, math.floor(tonumber(saved.LuckyThrows) or 0)))
	build(player, saved)
	loaded:Fire(player)
end

task.spawn(function()
	while true do
		task.wait(PLAYTIME_TICK)
		for _, player in ipairs(Players:GetPlayers()) do
			if profiles[player] then
				Profile.set(player, "Playtime", (Profile.value(player, "stats", "Playtime") or 0) + PLAYTIME_TICK)
			end
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	load(player)
end)
Players.PlayerRemoving:Connect(function(player)
	leaving[player] = true
	local keep = {}
	for key in pairs(LEADER) do keep["wallet." .. key] = Profile.value(player, "wallet", key) end
	for key in pairs(STATS) do keep["stats." .. key] = Profile.value(player, "stats", key) end
	frozen[player] = keep
	local uid = player.UserId
	savingUser[uid] = (savingUser[uid] or 0) + 1
	task.defer(function()
		if not Profile.save(player, true) then releaseLock(player) end
		profiles[player] = nil
		pendingCommits[player], profileLocks[player] = nil, nil
		saveSeq[player] = nil
		leaving[player] = nil
		frozen[player] = nil
		local left = (savingUser[uid] or 1) - 1
		savingUser[uid] = left > 0 and left or nil
	end)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(load, player)
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_EVERY)
		for player in pairs(profiles) do
			if player.Parent and not leaving[player] then
				task.spawn(Profile.save, player)
			end
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then return end
	local pending = 0
	for player in pairs(profiles) do
		if not leaving[player] then
			pending += 1
			task.spawn(function()
				Profile.save(player, true)
				pending -= 1
			end)
		end
	end
	local deadline = os.clock() + 25
	while (pending > 0 or next(leaving)) and os.clock() < deadline do
		task.wait(0.25)
	end
end)
