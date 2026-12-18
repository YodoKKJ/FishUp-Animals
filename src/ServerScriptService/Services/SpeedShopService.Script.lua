local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpeedPass = require(ReplicatedStorage:WaitForChild("SpeedPassConfig"))
local TIERS = SpeedPass.TIERS
local MAX_MULT = SpeedPass.max()

local function profileOf(plr)
    return _G.Profile and _G.Profile.get(plr) or nil
end

local function multOf(plr)
    local m = tonumber(plr:GetAttribute("SpeedMult")) or 1
    return math.clamp(m, 1, MAX_MULT)
end

local function nextTier(plr)
    return SpeedPass.nextAfter(multOf(plr))
end

local function push(plr)
    if _G.Shop and _G.Shop.push then
        task.spawn(pcall, _G.Shop.push, plr)
    end
end

local function setMult(plr, value)
    local m = math.clamp(tonumber(value) or 1, 1, MAX_MULT)
    plr:SetAttribute("SpeedMult", m)
    local profile = profileOf(plr)
    if profile then
        profile.SpeedMult = m
        if _G.Profile.save then task.spawn(_G.Profile.save, plr) end
    end
    task.spawn(push, plr)
    return m
end

_G.SpeedMult = multOf

local function ownedPassMult(plr)
    local best = 1
    for _, tier in ipairs(TIERS) do
        for _, id in ipairs({ tier.passId or 0, tier.offerPassId or 0 }) do
            if id > 0 and tier.mult > best then
                local ok, owns = pcall(function()
                    return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, id)
                end)
                if ok and owns == true then best = tier.mult end
            end
        end
    end
    return best
end

local function buy(plr, offer)
    local tier = nextTier(plr)
    if not tier then
        push(plr)
        return false, "maxed"
    end
    -- from the offer banner: the 5%-off twin pass, when it exists
    local id = (offer and (tier.offerPassId or 0) > 0) and tier.offerPassId or (tier.passId or 0)
    if id > 0 then
        local ok = pcall(function()
            MarketplaceService:PromptGamePassPurchase(plr, id)
        end)
        if not ok then push(plr) end
        return ok, "prompted", tier
    end
    return false, "noProduct", tier
end

local function countPassRobux(plr, passId)
    task.spawn(function()
        local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, passId, Enum.InfoType.GamePass)
        local price = ok and type(info) == "table" and tonumber(info.PriceInRobux) or 0
        local P = _G.Profile
        if price > 0 and P and plr.Parent then
            P.set(plr, "RobuxSpent", (P.value(plr, "stats", "RobuxSpent") or 0) + price)
        end
    end)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
    if not bought then return end
    local tier = SpeedPass.byPassId(passId)
    if not tier then return end
    local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, passId)
    if not (ok and owns == true) or not plr.Parent then return end
    countPassRobux(plr, passId)
    if tier.mult > multOf(plr) then
        setMult(plr, tier.mult)
    else
        push(plr)
    end
end)

local function attach(plr)
    local profile = profileOf(plr)
    local saved = (profile and tonumber(profile.SpeedMult)) or tonumber(plr:GetAttribute("SpeedMult")) or 1
    plr:SetAttribute("SpeedMult", math.clamp(saved, 1, MAX_MULT))
    push(plr)
    task.spawn(function()
        local fromPasses = ownedPassMult(plr)
        if plr.Parent and fromPasses > multOf(plr) then
            setMult(plr, fromPasses)
        end
    end)
end

Players.PlayerAdded:Connect(function(plr)
    task.delay(3, function() if plr.Parent then attach(plr) end end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
    task.delay(3, function() if plr.Parent then attach(plr) end end)
end

task.defer(function()
    while not (_G.Profile and _G.Profile.Loaded) do task.wait(0.1) end
    if _G.Profile and _G.Profile.Loaded then
        _G.Profile.Loaded:Connect(attach)
    end
end)

_G.SpeedShop = {
    set = setMult,
    get = multOf,
    buy = buy,
}
