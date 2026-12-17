local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("GameConfig"))

local S = {}

S.PET_SECONDS = 100

S.ICON = {
    paw   = "rbxassetid://134369792947865",
    cash  = "rbxassetid://79883874158545",
}

function S.price(zone, tier, size, luck)
    local income = Cfg.petIncome(zone or 1, size or 1, tier or 1, luck)
    return math.floor(income * S.PET_SECONDS)
end

return S
