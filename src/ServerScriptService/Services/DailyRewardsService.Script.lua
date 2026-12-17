local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local D = require(RS:WaitForChild("DailyConfig"))
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Rarity = require(RS:WaitForChild("AnimalRarity"))

local Remotes = RS:WaitForChild("Remotes")
local remote = Remotes:FindFirstChild("DailyRewards")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "DailyRewards"
    remote.Parent = Remotes
end

local COOLDOWN = D.CooldownHours * 3600
local RESET = D.ResetHours * 3600
local rng = Random.new()
local busy = {}

local function now() return workspace:GetServerTimeNow() end

local function stateOf(player)
    local Profile = _G.Profile
    local profile = Profile and Profile.get(player)
    if not profile then return nil end
    local s = profile.Daily
    if type(s) ~= "table" then
        s = { Day = 1, Streak = 0, Last = 0 }
        profile.Daily = s
    end
    s.Day = math.clamp(math.floor(tonumber(s.Day) or 1), 1, #D.Days)
    s.Streak = math.max(0, math.floor(tonumber(s.Streak) or 0))
    s.Last = tonumber(s.Last) or 0
    return s, profile
end

local function current(s)
    if s.Last > 0 and now() - s.Last >= RESET then return 1, 0 end
    return s.Day, s.Streak
end

local function publish(player)
    local s = stateOf(player)
    if not s or not player.Parent then return end
    local day, streak = current(s)
    player:SetAttribute("DailyDay", day)
    player:SetAttribute("DailyStreak", streak)
    player:SetAttribute("DailyNext", s.Last > 0 and s.Last + COOLDOWN or 0)
end

local function sizeRoll()
    local _, index = Cfg.pickWeighted(Cfg.SIZES, rng)
    return index or 1
end

local function legendaryZone()
    local total, weights = 0, {}
    for z = 1, Cfg.ZONES do
        weights[z] = (D.LegendaryZoneFalloff or 0.65) ^ (z - 1)
        total += weights[z]
    end
    local r = rng:NextNumber(0, total)
    for z = 1, Cfg.ZONES do
        r -= weights[z]
        if r <= 0 then return z end
    end
    return 1
end

local function pickSpecies(zone, tier)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	local set = lib and lib:FindFirstChild("Zone" .. zone)
	local all, list = {}, {}
	for _, m in ipairs(set and set:GetChildren() or {}) do
		table.insert(all, m.Name)
		if Rarity[m.Name] == tier then table.insert(list, m.Name) end
	end
	if #list == 0 then list = all end
	if #list == 0 then return nil end
	return list[rng:NextInteger(1, #list)]
end

local function grant(player, day)
    local def = D.Days[day]
    if def.Kind == "Speed" then
        local amount = D.Amount(day, player)
        Training.add(player, amount)
        return true, "+" .. Cfg.fmtShort(amount) .. " XP"
    elseif def.Kind == "Coins" then
        local Profile = _G.Profile
        local amount = D.Amount(day, player)
        local have = Profile.value(player, "wallet", "Coins")
        Profile.set(player, "Coins", have + amount)
        return true, "+" .. Cfg.fmtMoney(amount)
    elseif def.Kind == "Pet" then
        if not (_G.Animals and _G.Animals.grant) then return false, "" end
        if not player:FindFirstChildOfClass("Backpack") then return false, "" end
        local zone, tier = def.Zone or legendaryZone(), def.Tier or #Cfg.TIERS
        local species = def.Species or pickSpecies(zone, tier)
        local size = def.Size or sizeRoll()
        local prof = _G.Profile and _G.Profile.get(player)
        if prof and type(prof.PetInventory) == "table" and #prof.PetInventory >= (Cfg.MAX_PETS or 300) then
            return false, "Your backpack is full! Sell some pets first."
        end
        local tool = _G.Animals.grant(player, zone, tier, size, { species = species, mutation = def.Mutation })
        if tool == false then return false, "Your backpack is full! Sell some pets first." end
        local tierName = Cfg.TIERS[tier] and Cfg.TIERS[tier].name or "Legendary"
        local name = D.PetName({ Species = species })
        return tool ~= nil, name .. " (" .. tierName .. (def.Mutation and (", " .. def.Mutation) or "") .. ")"
    end
    return false, ""
end

local function claim(player)
    if busy[player] then return end
    local s = stateOf(player)
    if not s then return end
    if s.Last > 0 and now() < s.Last + COOLDOWN then return end
    busy[player] = true
    local day, streak = current(s)
    local before = { s.Day, s.Streak, s.Last }
    s.Day = day % #D.Days + 1
    s.Streak = streak + 1
    s.Last = now()
    publish(player)
    local ok, given, text = pcall(grant, player, day)
    if not ok then
        warn("[Daily] reward for day " .. day .. " failed for " .. player.Name .. ": " .. tostring(given))
        given, text = false, ""
    end
    local granted = given == true
    if not granted then
        s.Day, s.Streak, s.Last = before[1], before[2], before[3]
        publish(player)
    end
    if player.Parent then
        remote:FireClient(player, "Claimed", { Day = day, Text = text, Ok = granted })
    end
    if granted and _G.Profile and _G.Profile.saveSoon then _G.Profile.saveSoon(player) end
    busy[player] = nil
end

remote.OnServerEvent:Connect(function(player, action)
    if action == "Claim" then claim(player) end
end)

local function watch(player)
    for _ = 1, 300 do
        if not player.Parent then return end
        if stateOf(player) then break end
        task.wait(0.2)
    end
    publish(player)
end

Players.PlayerAdded:Connect(function(player) task.spawn(watch, player) end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(watch, player) end
Players.PlayerRemoving:Connect(function(player) busy[player] = nil end)

task.spawn(function()
    while task.wait(30) do
        for _, player in ipairs(Players:GetPlayers()) do publish(player) end
    end
end)
