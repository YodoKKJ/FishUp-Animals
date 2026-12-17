local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))
local L = require(game:GetService("ReplicatedStorage"):WaitForChild("LevelConfig"))

local remote = RS:WaitForChild("Remotes"):FindFirstChild("Shop")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "Shop"
    remote.Parent = RS.Remotes
end

local Money = require(RS:WaitForChild("MonetizationConfig"))
local PASSES = {
    { key = "Money2",  name = "x2 Money",  blurb = "Get x2 Money!",   icon = "cash", tint = "gold" },
    { key = "Luck2",   name = "x2 Luck",   blurb = "Get x2 Luck!",    icon = "luck", tint = "green" },
}
for _, p in ipairs(PASSES) do
    local m = Money.GAME_PASSES[p.key] or {}
    p.passId = tonumber(m.passId) or 0
    p.price = tonumber(m.price) or 0
    local g = (Money.GIFT_PASS_PRODUCTS or {})[p.key] or {}
    p.giftProductId = tonumber(g.productId) or 0
    p.giftPrice = tonumber(g.price) or p.price
end

local SPEED = Money.SPEED_PACKS

local MONEY = Money.CASH_PACKS

local Cfg = require(RS:WaitForChild("GameConfig"))
local Daily = require(RS:WaitForChild("DailyConfig"))

local function zoneIndex(strength)
    local n = 1
    for i = 1, Cfg.ZONES do
        if strength >= (Cfg.POWER_N[i] or math.huge) then n = i end
    end
    return n
end
local function strengthAfter(strength, zones)
    local s = strength
    local left = zones
    while left > 0 do
        local n = zoneIndex(s)
        local nextNeed = Cfg.POWER_N[n + 1]
        local here = Cfg.POWER_N[n] or 1
        local step = math.min(1, left)
        if nextNeed then
            local gap = nextNeed - here
            s = math.min(nextNeed, s + gap * step)
        else
            s = s * (1 + 0.5 * step)
        end
        left -= step
    end
    return s
end
local function nice(v)
    if v < 100 then return math.floor(v + 0.5) end
    local e = 10 ^ (math.floor(math.log10(v)) - 1)
    return math.floor(v / e + 0.5) * e
end
local function packAmount(plr, e)
    if e.zones then
        local s = tonumber(plr:GetAttribute("Speed")) or 1
        local step = L.STRENGTH_PER_LEVEL
        local gain = math.max(e.amount or 0, strengthAfter(s, e.zones) - s)
        return math.max(step, math.ceil(gain / step) * step)
    end
    if e.minutes then
        local ok, income = pcall(Daily.Income, plr)
        return nice(math.max(e.amount or 0, (ok and income or 0) * e.minutes * 60))
    end
    return e.amount or 0
end
local function packLabel(plr, e, kind)
    local n = packAmount(plr, e)
    if kind == "speed" then return "+" .. Cfg.fmtShort(n) .. " STRENGTH" end
    if kind == "money" then return Cfg.fmtMoney(n) end
    return e.label
end

local function addSpeed(plr, amount)
    local s = tonumber(plr:GetAttribute("Speed")) or 1
    Training.set(plr, math.max(Training.xp(plr), L.xpForStrength(s + amount)))
end

local function addCoins(plr, amount)
    local Profile = _G.Profile
    if not (Profile and Profile.get(plr)) then return false end
    local have = Profile.value(plr, "wallet", "Coins") or 0
    return Profile.set(plr, "Coins", have + math.floor(amount)) ~= nil
end

local function giftedPass(plr, key)
    local prof = _G.Profile and _G.Profile.get(plr)
    return prof and type(prof.GiftedPasses) == "table" and prof.GiftedPasses[key] == true
end

local passRetries = {}
local function refreshPasses(plr)
    local failed = false
    for _, p in ipairs(PASSES) do
        local owns = plr:GetAttribute("Pass_" .. p.key) == true or giftedPass(plr, p.key)
        if not owns and (p.passId or 0) > 0 then
            local ok, res = pcall(function()
                return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, p.passId)
            end)
            if ok then owns = res == true else failed = true end
            owns = owns or plr:GetAttribute("Pass_" .. p.key) == true or giftedPass(plr, p.key)
        end
        plr:SetAttribute("Pass_" .. p.key, owns)
    end
    local tries = passRetries[plr] or 0
    if failed and tries < 5 then
        passRetries[plr] = tries + 1
        task.delay(15, function()
            if plr.Parent then refreshPasses(plr) end
        end)
    end
    plr:SetAttribute("MoneyMult", plr:GetAttribute("Pass_Money2") and 2 or 1)
end

local GIFT_TTL = 600
local pendingGift = {}
local function takeGift(buyer, key)
    local g = pendingGift[buyer]
    if not g or g.key ~= key or os.clock() - g.at > GIFT_TTL then return nil end
    pendingGift[buyer] = nil
    return Players:GetPlayerByUserId(g.target), g
end
local function tellGift(buyer, target, name)
    if target and target ~= buyer then
        if _G.Profile and _G.Profile.save then task.spawn(_G.Profile.save, target) end
        remote:FireClient(target, "gifted", { from = buyer.DisplayName, name = name })
        remote:FireClient(buyer, "giftSent", { to = target.DisplayName, name = name })
    end
end
local function giftRefund(plr, what)
    local e = MONEY[3] or MONEY[1]
    local ok = addCoins(plr, e and packAmount(plr, e) or 0)
    if ok then remote:FireClient(plr, "note", what .. " is already owned - you got cash instead") end
    return ok
end

task.spawn(function()
    for _ = 1, 200 do
        if _G.Purchases and _G.Purchases.register then break end
        task.wait(0.1)
    end
    local Purchases = _G.Purchases
    if not (Purchases and Purchases.register) then
        warn("[Shop] purchase service missing - products not registered")
        return
    end
    for _, e in ipairs(SPEED) do
        Purchases.register(e.key, e.productId, function(plr)
            local target = takeGift(plr, e.key) or plr
            if not (_G.Profile and _G.Profile.get(target)) then target = plr end
            addSpeed(target, packAmount(target, e))
            tellGift(plr, target, packLabel(target, e, "speed"))
            return true
        end)
    end
    for _, e in ipairs(MONEY) do
        Purchases.register(e.key, e.productId, function(plr)
            local target = takeGift(plr, e.key) or plr
            if not (_G.Profile and _G.Profile.get(target)) then target = plr end
            local ok = addCoins(target, packAmount(target, e))
            if ok then tellGift(plr, target, packLabel(target, e, "money")) end
            return ok
        end)
    end
    for _, p in ipairs(PASSES) do
        Purchases.register("Gift_" .. p.key, p.giftProductId, function(plr)
            local target = takeGift(plr, p.key)
            if not target or giftedPass(target, p.key) or target:GetAttribute("Pass_" .. p.key) then
                target = plr
                if giftedPass(plr, p.key) or plr:GetAttribute("Pass_" .. p.key) then
                    return giftRefund(plr, p.name)
                end
            end
            local prof = _G.Profile and _G.Profile.get(target)
            if not prof then return false end
            prof.GiftedPasses = type(prof.GiftedPasses) == "table" and prof.GiftedPasses or {}
            prof.GiftedPasses[p.key] = true
            target:SetAttribute("Pass_" .. p.key, true)
            if p.key == "Money2" then target:SetAttribute("MoneyMult", 2) end
            task.spawn(refreshPasses, target)
            tellGift(plr, target, p.name)
            if _G.Shop then task.spawn(_G.Shop.push, target) end
            return true
        end)
    end
    local SB = Money.SERVER_BOOST or {}
    for _, u in ipairs(SB.upgrades or {}) do
        Purchases.register(u.key, u.productId, function()
            local B = _G.GlobalBoost
            if not (B and B.upgradeServer) then return false end
            B.upgradeServer(u.mult)
            return true
        end)
    end
    if SB.extend then
        Purchases.register(SB.extend.key, SB.extend.productId, function()
            local B = _G.GlobalBoost
            if not (B and B.extendServer) then return false end
            B.extendServer(SB.extend.minutes)
            return true
        end)
    end
    for _, t in ipairs(Money.SPEED_PASS_TIERS) do
        Purchases.register("Gift_SpeedPass_" .. t.mult, t.giftProductId, function(plr)
            local SS = _G.SpeedShop
            if not SS then return false end
            local target, g = takeGift(plr, "SpeedPass")
            if not target or (g and g.mult ~= t.mult) or SS.get(target) >= t.mult then target = plr end
            if not (_G.Profile and _G.Profile.get(target)) then return false end
            if SS.get(target) >= t.mult then return giftRefund(plr, ("x%d Training"):format(t.mult)) end
            SS.set(target, t.mult)
            tellGift(plr, target, ("x%d Training"):format(t.mult))
            if _G.Shop then task.spawn(_G.Shop.push, target) end
            return true
        end)
    end
    if _G.Shop then for _, player in ipairs(Players:GetPlayers()) do _G.Shop.push(player) end end
end)

local function catalogue(plr)
    local function copy(list, kind)
        local out = {}
        for i, e in ipairs(list) do
            out[i] = {
                key = e.key, name = e.name, label = (kind == "pass") and e.label or packLabel(plr, e, kind), blurb = e.blurb,
                price = Money.displayPrice(e.productId or e.passId, e.passId ~= nil, e.price), stack = e.stack, icon = e.icon, tint = e.tint,
                kind = kind,
                ready = ((e.productId or e.passId or 0) > 0),
                giftReady = (kind == "pass") and ((e.giftProductId or 0) > 0) or ((e.productId or 0) > 0),
                owned = (kind == "pass") and (plr:GetAttribute("Pass_" .. e.key) == true) or nil,
            }
        end
        return out
    end
    local passes = copy(PASSES, "pass")
    local SP = require(RS:WaitForChild("SpeedPassConfig"))
    local mult = math.max(1, tonumber(plr:GetAttribute("SpeedMult")) or 1)
    local tier = SP.nextAfter(mult)
    local giftAny = false
    for _, t in ipairs(SP.TIERS) do
        if (tonumber(t.giftProductId) or 0) > 0 then giftAny = true break end
    end
    local shown = tier and tier.mult or mult
    table.insert(passes, 1, {
        key = "SpeedPass", kind = "pass",
        name = ("x%d Training"):format(shown),
        blurb = ('Get <font color="#5CFF3F">x%d</font> XP from training!'):format(shown),
        price = tier and Money.displayPrice(tier.passId, true, tier.price) or 0,
        ready = tier ~= nil and (tier.passId or 0) > 0,
        giftReady = giftAny, owned = tier == nil, maxed = tier == nil, next = shown,
    })
    return { passes = passes, speed = copy(SPEED, "speed"), money = copy(MONEY, "money") }
end

local function find(key)
    for _, list in ipairs({ PASSES, SPEED, MONEY }) do
        for _, e in ipairs(list) do
            if e.key == key then return e end
        end
    end
end

local lastPassCheck = {}
local lastAct = {}
Players.PlayerRemoving:Connect(function(plr) lastPassCheck[plr] = nil passRetries[plr] = nil lastAct[plr] = nil end)

local SHOP_ACTIONS = { state = true, gift = true, serverBoost = true, buy = true }
remote.OnServerEvent:Connect(function(plr, action, key, ...)
    if not SHOP_ACTIONS[action] then return end
    local tick0 = os.clock()
    local acts = lastAct[plr] or {}
    lastAct[plr] = acts
    local slot = tostring(action)
    if (acts[slot] or 0) + 0.25 > tick0 then return end
    acts[slot] = tick0
    if action == "state" then
        local now = os.clock()
        if (lastPassCheck[plr] or 0) + 5 <= now then
            lastPassCheck[plr] = now
            refreshPasses(plr)
        end
        remote:FireClient(plr, "state", catalogue(plr))
        return
    end
    if action == "gift" then
        local targetId = tonumber(select(1, ...))
        if key == "SpeedPass" then
            local target = targetId and Players:GetPlayerByUserId(targetId)
            if not target or target == plr then return end
            local SP = require(RS:WaitForChild("SpeedPassConfig"))
            local tier = SP.nextAfter(tonumber(target:GetAttribute("SpeedMult")) or 1)
            if not tier then
                remote:FireClient(plr, "note", target.DisplayName .. " already has max Training")
                return
            end
            local id = tonumber(tier.giftProductId) or 0
            if id <= 0 then
                remote:FireClient(plr, "noProduct", ("Gift x%d Training"):format(tier.mult))
                return
            end
            pendingGift[plr] = { key = "SpeedPass", target = target.UserId, at = os.clock(), mult = tier.mult }
            MarketplaceService:PromptProductPurchase(plr, id)
            return
        end
        local e = find(key)
        local target = targetId and Players:GetPlayerByUserId(targetId)
        if not e or not target or target == plr then return end
        local isPass = e.passId ~= nil
        if isPass and (target:GetAttribute("Pass_" .. e.key) or giftedPass(target, e.key)) then
            remote:FireClient(plr, "note", target.DisplayName .. " already owns " .. e.name)
            return
        end
        local id = isPass and e.giftProductId or e.productId or 0
        if id <= 0 then
            remote:FireClient(plr, "noProduct", "Gift " .. (e.name or e.label or key))
            return
        end
        pendingGift[plr] = { key = e.key, target = target.UserId, at = os.clock() }
        MarketplaceService:PromptProductPurchase(plr, id)
        return
    end
    if action == "serverBoost" then
        local cfg = Money.SERVER_BOOST or {}
        local B = _G.GlobalBoost
        if not (B and B.serverMult and B.serverNext) then return end
        local live = B.serverMult()
        local e
        if key == "upgrade" then
            local nextMult = B.serverNext()
            if nextMult <= live then
                remote:FireClient(plr, "note", "Server boost is already at max!")
                return
            end
            for _, u in ipairs(cfg.upgrades or {}) do
                if u.mult == nextMult then e = u end
            end
        elseif key == "extend" then
            if live <= 1 then
                remote:FireClient(plr, "note", "Start a server boost first!")
                return
            end
            local room = os.time() + math.floor((cfg.maxMinutes or 180) * 60) - 60
            if (tonumber(workspace:GetAttribute("ServerBoostEnds")) or 0) >= room then
                remote:FireClient(plr, "note", "Server boost time is already at max!")
                return
            end
            e = cfg.extend
        end
        if not e then return end
        local id = tonumber(e.productId) or 0
        if id <= 0 then
            remote:FireClient(plr, "noProduct", "Server Boost")
            return
        end
        pendingGift[plr] = nil
        MarketplaceService:PromptProductPurchase(plr, id)
        return
    end
    if action ~= "buy" then return end
    pendingGift[plr] = nil

    if key == "SpeedPass" then
        local SS = _G.SpeedShop
        if SS and SS.buy then
            local _, reason, tier = SS.buy(plr)
            if reason == "noProduct" and tier then
                remote:FireClient(plr, "noProduct", ("x%d Training"):format(tier.mult))
            end
        end
        return
    end

    local e = find(key)
    if not e then return end
    local id = e.productId or e.passId or 0
    if id <= 0 then
        remote:FireClient(plr, "noProduct", e.name or e.label or key)
        return
    end
    if e.passId then
        MarketplaceService:PromptGamePassPurchase(plr, id)
    else
        MarketplaceService:PromptProductPurchase(plr, id)
    end
end)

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
    for _, p in ipairs(PASSES) do
        if (p.passId or 0) > 0 and p.passId == passId then
            local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, passId)
            if ok and owns == true and plr.Parent then
                plr:SetAttribute("Pass_" .. p.key, true)
                countPassRobux(plr, passId)
            end
        end
    end
    refreshPasses(plr)
    remote:FireClient(plr, "state", catalogue(plr))
end)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
    if bought then return end
    local buyer = Players:GetPlayerByUserId(userId)
    if buyer then
        pendingGift[buyer] = nil
    end
end)
Players.PlayerRemoving:Connect(function(plr) pendingGift[plr] = nil end)

Players.PlayerAdded:Connect(function(plr)
    task.spawn(function()
        task.wait(1)
        refreshPasses(plr)
    end)
end)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(refreshPasses, plr) end

task.spawn(function()
    while not (_G.Profile and _G.Profile.Loaded) do task.wait(0.1) end
    _G.Profile.Loaded:Connect(function(plr)
        refreshPasses(plr)
        if _G.Shop then _G.Shop.push(plr) end
    end)
end)

task.spawn(function()
    while true do
        task.wait(8)
        for _, player in ipairs(Players:GetPlayers()) do
            if _G.Shop then _G.Shop.push(player) end
        end
    end
end)

_G.Shop = {
    cashPack = function(plr, index)
        local e = MONEY[index] or MONEY[1]
        return e and packAmount(plr, e) or 0
    end,

    push = function(plr)
        if not plr.Parent then return end
        remote:FireClient(plr, "state", catalogue(plr))
    end,
}
