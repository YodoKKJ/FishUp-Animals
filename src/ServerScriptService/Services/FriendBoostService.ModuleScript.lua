local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("FriendBoostConfig"))
local Presence = require(RS:WaitForChild("Shared"):WaitForChild("FriendPresence"))

local function capped(percent)
    return math.clamp(percent, 0, Config.MaxPercent)
end

local presence = Presence.New({
    PercentPerFriend = Config.PercentPerFriend,
    MaxConcurrent = Config.MaxConcurrent,
    TrueTTL = Config.TrueTTL,
    FalseTTL = Config.FalseTTL,
    ErrorTTL = Config.ErrorTTL,
    Check = function(a, b)
        return a:IsFriendsWithAsync(b.UserId)
    end,
    OnChange = function(player, rows, percent)
        player:SetAttribute("FriendBoostPercent", capped(percent))
    end,
})

Players.PlayerAdded:Connect(function(player) presence.Add(player) end)
Players.PlayerRemoving:Connect(function(player) presence.Remove(player) end)
for _, player in ipairs(Players:GetPlayers()) do presence.Add(player) end
task.spawn(function()
    while true do
        task.wait(Config.RefreshEvery)
        presence.Refresh()
    end
end)

local Service = {}
function Service.Percent(player)
    return capped(presence.Percent(player))
end
function Service.Multiplier(player)
    return 1 + Service.Percent(player) / 100
end
return Service
