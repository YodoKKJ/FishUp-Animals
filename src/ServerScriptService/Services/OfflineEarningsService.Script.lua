local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("OfflineEarningsConfig"))
local Core = require(RS:WaitForChild("Shared"):WaitForChild("OfflineEarnings"))
local GameCfg = require(RS:WaitForChild("GameConfig"))
local remotes = RS:WaitForChild("Remotes")
local claimRemote = remotes:WaitForChild("OfflineEarningsClaim")
local requestTimes, requesting = {}, {}

local function incomeOf(record)
    return GameCfg.petIncome(record.zone or 1, record.size or 1, record.tier or 1, record.luck, record)
end

local function attribute(player, name, value)
    if player:GetAttribute(name) ~= value then player:SetAttribute(name, value) end
end

local function update(player)
    local profile = _G.Profile and _G.Profile.get(player)
    local ready = profile ~= nil and Config.Enabled
    local rate = ready and Core.Rate(profile.NestAnimals, incomeOf, (tonumber(player:GetAttribute("MoneyMult")) or 1) * math.max(1, tonumber(player:GetAttribute("IndexBonus")) or 1), Config) or 0
    attribute(player, "OfflineEarningsPerDay", rate * Config.SecondsPerDay)
    attribute(player, "OfflineEarningsReady", ready)
    local reward = profile and Core.GetReward(profile, Config)
    attribute(player, "OfflineRewardAmount", reward and reward.Amount or 0)
    attribute(player, "OfflineRewardSeconds", reward and reward.Seconds or 0)
    attribute(player, "OfflineRewardId", reward and reward.Id or "")
    attribute(player, "OfflineRewardReady", profile ~= nil)
end

claimRemote.OnServerInvoke = function(player, rewardId)
    if type(rewardId) ~= "string" or #rewardId == 0 or #rewardId > 128 then
        return { Ok = false, Message = "This reward is no longer available." }
    end
    local now = os.clock()
    if requesting[player] or now - (requestTimes[player] or -math.huge) < 0.75 then
        return { Ok = false, Message = "Please try again in a moment." }
    end
    requestTimes[player], requesting[player] = now, true
    local ok, response = pcall(function()
        if not _G.Profile or not _G.Profile.claimOffline then
            return { Ok = false, Message = "Your data is still loading." }
        end
        return _G.Profile.claimOffline(player, rewardId)
    end)
    requesting[player] = nil
    if player.Parent then update(player) end
    if not ok then
        warn("[OfflineEarnings] claim request failed: " .. tostring(response))
        return { Ok = false, Message = "Could not collect your reward. Please try again." }
    end
    return response
end

Players.PlayerAdded:Connect(update)
Players.PlayerRemoving:Connect(function(player)
    requestTimes[player], requesting[player] = nil, nil
end)
for _, player in ipairs(Players:GetPlayers()) do update(player) end
while true do
    task.wait(Config.RefreshEvery)
    for _, player in ipairs(Players:GetPlayers()) do update(player) end
end
