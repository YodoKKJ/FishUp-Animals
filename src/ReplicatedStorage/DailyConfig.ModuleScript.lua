local C = {
    CooldownHours = 24,
    ResetHours = 48,
    LegendaryZoneFalloff = 0.65,
}

local rgb = Color3.fromRGB
C.Days = {
    { Kind = "Speed", Percent = 0.25, Min = 200, CardColor = rgb(30, 140, 255) },
    { Kind = "Coins", Minutes = 10, Min = 1000, CardColor = rgb(255, 140, 20) },
    { Kind = "Pet", Zone = 5, Tier = 4, Species = "Elephant", CardColor = rgb(255, 60, 60) },
    { Kind = "Coins", Minutes = 30, Min = 5000, CardColor = rgb(255, 80, 150) },
    { Kind = "Speed", Percent = 0.5, Min = 2000, CardColor = rgb(255, 140, 20) },
    { Kind = "Pet", Zone = 10, Tier = 4, Species = "Polar Bear", CardColor = rgb(30, 140, 255) },
    { Kind = "Pet", Zone = 2, Tier = 4, Size = 5, Mutation = "Rainbow", Species = "Brown Bear", CardColor = rgb(255, 50, 70) },
}

function C.PetName(def)
    return def.Species or "Pet"
end

local function nice(n)
    n = math.max(0, n)
    if n < 100 then return math.floor(n + 0.5) end
    local step = 10 ^ (math.floor(math.log10(n)) - 1)
    return math.floor(n / step + 0.5) * step
end

function C.Income(player)
    local map = workspace:FindFirstChild("GameWorld")
    local folder = map and map:FindFirstChild("PlacedAnimals")
    local total = 0
    if folder then
        for _, m in ipairs(folder:GetChildren()) do
            if m:GetAttribute("OwnerUserId") == player.UserId then
                total += tonumber(m:GetAttribute("Income")) or 0
            end
        end
    end
    return total * (tonumber(player:GetAttribute("MoneyMult")) or 1)
end

function C.Amount(day, player)
    local d = C.Days[day]
    if not d then return 0 end
    if d.Fixed then return d.Fixed end
    if d.Kind == "Speed" then
        local xp = tonumber(player:GetAttribute("XP")) or 0
        return nice(math.max(d.Min or 0, xp * d.Percent))
    end
    if d.Kind == "Coins" then
        return nice(math.max(d.Min or 0, C.Income(player) * (d.Minutes or 10) * 60))
    end
    return 0
end

return C
