local Money = require(script.Parent:WaitForChild("MonetizationConfig"))
local Dummies = require(script.Parent:WaitForChild("DummyConfig"))
local U = {}

U.PEN = {
    name = "Pen", title = "Upgrade Pen",
    maxLevel = 12,
    icon = "rbxassetid://99008537305574",
    prices = { 3.3e4, 2.2e5, 1.5e6, 9.8e6, 6.5e7, 4.3e8, 2.9e9, 1.9e10, 1.3e11, 8.6e11, 5.7e12 },
    petsBase = 12, petsPerLevel = 3,
    robux = Money.UPGRADES.PEN.prices,
    productIds = Money.UPGRADES.PEN.productIds,
}

U.MILL = {
    name = "Fishing Pond", title = "Upgrade Pond",
    icon = "rbxassetid://127366082699138",
    maxLevel = Dummies.MAX_LEVEL,
    awardEvery = 0.5,
    robux = Money.UPGRADES.MILL.prices,
    productIds = Money.UPGRADES.MILL.productIds,
}

U.MAX_LEVEL = U.PEN.maxLevel

function U.maxLevel(kind)
    local d = U[kind]
    return d and d.maxLevel or U.MAX_LEVEL
end

function U.price(kind, level)
    local d = U[kind]
    if not d then return math.huge end
    level = math.max(1, level)
    if kind == "MILL" then return Dummies.upgradePrice(level) end
    return d.prices and d.prices[level] or math.huge
end

function U.award(level)
    return Dummies.award(level)
end

function U.petCap(level)
    local lv = math.clamp(math.floor(tonumber(level) or 1), 1, U.MAX_LEVEL)
    return U.PEN.petsBase + (lv - 1) * U.PEN.petsPerLevel
end

function U.robux(kind, level)
    local d = U[kind]
    if not d then return 0 end
    return d.robux[level] or d.robux[#d.robux]
end

function U.productId(kind, level)
    local d = U[kind]
    return d and tonumber(d.productIds[level]) or 0
end

return U
