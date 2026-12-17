local Money = require(script.Parent:WaitForChild("MonetizationConfig"))
local Dummies = require(script.Parent:WaitForChild("DummyConfig"))
local U = {}

U.PEN = {
    name = "Pen", title = "Upgrade Pen",
    maxLevel = 12,
    icon = "rbxassetid://99008537305574",
    prices = { 20e3, 300e3, 3e6, 25e6, 200e6, 1.5e9, 12e9, 100e9, 800e9, 6e12, 40e12 },
    petsBase = 3, petsPerLevel = 1,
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
