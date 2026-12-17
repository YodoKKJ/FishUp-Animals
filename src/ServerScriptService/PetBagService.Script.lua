local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Remote = RS.Remotes:WaitForChild("PetBag")

local BAG_LIMIT = 500
local bagCalls = {}
Players.PlayerRemoving:Connect(function(plr) bagCalls[plr] = nil end)
Remote.OnServerEvent:Connect(function(plr, action, data)
    if plr:GetAttribute("TradeSaving") then return end
    if action ~= "BagState" and action ~= "BagSet" then return end
    local now = os.clock()
    local c = bagCalls[plr]
    if not c or now - c.at >= 1 then
        c = { at = now, n = 0 }
        bagCalls[plr] = c
    end
    c.n += 1
    if c.n > 20 then return end
    local profile = _G.Profile and _G.Profile.get(plr)
    if not profile then return end
    local bag = type(profile.BagState) == "table" and profile.BagState or {}
    bag.pets = type(bag.pets) == "table" and bag.pets or {}
    profile.BagState = bag
    if action == "BagSet" then
        if type(data) ~= "table" then return end
        if type(data.key) == "string" and #data.key > 0 and #data.key <= 64 then
            if data.on == true then
                local count = 0
                for _ in pairs(bag.pets) do count += 1 end
                if count >= BAG_LIMIT then
                    local live = {}
                    for _, e in ipairs(type(profile.PetInventory) == "table" and profile.PetInventory or {}) do
                        if type(e) == "table" and e.key then live[e.key] = true end
                    end
                    count = 0
                    for k in pairs(bag.pets) do
                        if live[k] then count += 1 else bag.pets[k] = nil end
                    end
                end
                if count < BAG_LIMIT then bag.pets[data.key] = true end
            else
                bag.pets[data.key] = nil
            end
        end
        return
    end
    Remote:FireClient(plr, "BagState", bag)
end)
