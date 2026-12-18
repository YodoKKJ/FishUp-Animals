local MarketplaceService = game:GetService("MarketplaceService")

local M = {}

M.GAME_PASSES = {
    -- price here is only what the game shows: set the same price on the pass page in the Creator Hub
    -- offerPassId: a twin pass 5% cheaper, sold only from the offer banner (OfferPopupClient). 0 = not made yet
    Money2  = { passId = 2114573735, price = 120, offerPassId = 0, offerPrice = 114 },
    -- luck passes multiply together (Lucky x1.5, Super Lucky x2.5 -> x3.75 with both)
    Lucky      = { passId = 2113621831, price = 150, luck = 1.5 }, -- TODO (owner): still the template's x2 Luck pass
    SuperLucky = { passId = 0, price = 350, luck = 2.5 },
    -- casts at PERFECT, hooks and wins the fight by itself (free to try in Studio)
    AutoFish   = { passId = 0, price = 250 },
}

M.GIFT_PASS_PRODUCTS = {
    Money2  = { productId = 3742094984, price = 120 },
    Lucky   = { productId = 3742094986, price = 150 },
}

-- VIP game pass (gives the golden VIP Rod). Put the pass id here after creating it in the Creator Hub.
M.VIP_PASS_ID = 0

-- Training passes, bought in order (each one shows up after the previous): x2 -> x3 -> x4 -> x5.
-- TODO (owner): these pass ids are still the template's; create our own passes with these prices.
M.SPEED_PASS_TIERS = {
    -- offerPassId / offerPrice: the 5%-off twin pass sold from the offer banner (0 = not made yet)
    { mult = 2, price =  19, passId = 2114375896, giftProductId = 3742094990, offerPassId = 0, offerPrice =  18 },
    { mult = 3, price =  49, passId = 2113591706, giftProductId = 3742094997, offerPassId = 0, offerPrice =  47 },
    { mult = 4, price =  99, passId = 2113935797, giftProductId = 3742095000, offerPassId = 0, offerPrice =  94 },
    { mult = 5, price = 199, passId = 2114327734, giftProductId = 3742095004, offerPassId = 0, offerPrice = 189 },
}

M.SPEED_PACKS = {
    { key = "Speed150K", amount = 4,     zones = 0.25, label = "+STRENGTH", price =   79, productId = 3742095032, stack = 1 },
    { key = "Speed1M",   amount = 12,    zones = 0.5,  label = "+STRENGTH", price =  249, productId = 3742095037, stack = 2 },
    { key = "Speed10M",  amount = 20,    zones = 1,    label = "+STRENGTH", price =  699, productId = 3742095048, stack = 3 },
    { key = "Speed50M",  amount = 40,    zones = 2,    label = "+STRENGTH", price = 1499, productId = 3742095051, stack = 4 },
    { key = "Speed500M", amount = 80,    zones = 3,    label = "+STRENGTH", price = 1999, productId = 3742095061, stack = 5 },
    { key = "Speed1B",   amount = 160,   zones = 5,    label = "+STRENGTH", price = 2999, productId = 3742095073, stack = 6 },
}

M.CASH_PACKS = {
    { key = "Cash24K",  amount = 5e3,   minutes = 10,  label = "$", price =  49, productId = 3742095076, stack = 1 },
    { key = "Cash200K", amount = 15e3,  minutes = 25,  label = "$", price =  99, productId = 3742095081, stack = 2 },
    { key = "Cash800K", amount = 50e3,  minutes = 70,  label = "$", price = 249, productId = 3742095091, stack = 3 },
    { key = "Cash4M",   amount = 120e3, minutes = 150, label = "$", price = 499, productId = 3742095097, stack = 4 },
    { key = "Cash8M",   amount = 250e3, minutes = 260, label = "$", price = 799, productId = 3742095105, stack = 5 },
}

M.TRAILS = {
    White  = { productId = 3742095112, price = 19 },
    Green  = { productId = 3742095119, price = 29 },
    Blue   = { productId = 3742095132, price = 49 },
    Purple = { productId = 3742095137, price = 99 },
    Golden = { productId = 3742095140, price = 199 },
    Orange = { productId = 3742095148, price = 499 },
    Red    = { productId = 3742095155, price = 999 },
}

M.UPGRADES = {
    PEN  = { prices = { 19, 29, 49, 79, 129, 199, 349, 599, 999, 1499, 2499 },
             productIds = {
                            3742095162, 3742095168, 3742095178, 3742095183, 3742095189, 3742095194,
                            3742095203, 3742095210, 3742095222, 3742095229, 3742095235 } },
    MILL = { prices = {
                   25, 28, 32, 36, 41, 47, 53, 60, 68, 78, 88, 100, 109, 129, 149,
                   169, 189, 209, 239, 269, 309, 349, 399, 449, 509, 579, 659, 749, 849 },
             productIds = {
                   3742095241, 3742095245, 3742095251, 3742095256, 3742095262, 3742095267,
                   3742095274, 3742095278, 3742095282, 3742095290, 3742095298, 3742095303,
                   3742095314, 3742095317, 3742095320, 3742095326, 3742095334, 3742095341,
                   3742095351, 3742095361, 3742095372, 3742095378, 3742095391, 3742095400,
                   3742095410, 3742095417, 3742095427, 3742095437, 3742095445 } },
}

-- Starter pack (developer product, bought once): shown to new players for HOURS after their first visit
-- (StarterPackService / StarterPackClient). TODO (owner): create the product and put its id here.
M.STARTER_PACK = {
    productId = 0, price = 49,
    bait = "FlyLure", rod = "CoralRod",
    incomeMinutes = 20, minCoins = 50000, -- money: 20 minutes of the player's income, at least $50K
    hours = 48,
}

M.REBIRTH_SKIP = { productId = 3742095451, price = 99 }

M.SERVER_BOOST = {
    steps = { 2, 4, 8 },
    minutes = 15,
    maxMinutes = 180,
    upgrades = {
        { key = "ServerBoostX2", mult = 2, price =  79, productId = 3742095454 },
        { key = "ServerBoostX4", mult = 4, price = 149, productId = 3742095460 },
        { key = "ServerBoostX8", mult = 8, price = 249, productId = 3742095466 },
    },
    extend = { key = "ServerBoostTime", minutes = 15, price = 49, productId = 3742095468 },
}

local priceCache = {}
function M.displayPrice(id, isPass, fallback)
    id = tonumber(id) or 0
    if id <= 0 then return fallback end
    local c = priceCache[id]
    if c and os.clock() - c.at < 600 then return c.price or fallback end
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
    end)
    local price = ok and type(info) == "table" and tonumber(info.PriceInRobux) or nil
    priceCache[id] = { at = os.clock(), price = price }
    if price and fallback and price ~= fallback then
        warn(("[Monetization] %s %d costs %d R$ on Roblox but the config says %d")
            :format(isPass and "pass" or "product", id, price, fallback))
    end
    return price or fallback
end

function M.validate()
    local products, passes, problems, unset = {}, {}, {}, {}
    local function check(seen, label, id)
        id = tonumber(id) or 0
        if id <= 0 then
            table.insert(unset, label)
        elseif seen[id] then
            table.insert(problems, ("%s and %s use the same id %d"):format(seen[id], label, id))
        else
            seen[id] = label
        end
    end
    for key, e in pairs(M.GAME_PASSES) do check(passes, key, e.passId) end
    for _, t in ipairs(M.SPEED_PASS_TIERS) do check(passes, "SpeedPass x" .. t.mult, t.passId) end
    for _, t in ipairs(M.SPEED_PASS_TIERS) do check(products, "Gift_SpeedPass x" .. t.mult, t.giftProductId) end
    for _, e in ipairs(M.SPEED_PACKS) do check(products, e.key, e.productId) end
    for _, e in ipairs(M.CASH_PACKS) do check(products, e.key, e.productId) end
    for id, e in pairs(M.TRAILS) do check(products, "Trail_" .. id, e.productId) end
    for kind, u in pairs(M.UPGRADES) do
        for level, id in ipairs(u.productIds) do
            check(products, ("Upgrade_%s_%d"):format(kind, level), id)
        end
    end
    for key, e in pairs(M.GIFT_PASS_PRODUCTS) do check(products, "Gift_" .. key, e.productId) end
    check(products, "RebirthSkip", M.REBIRTH_SKIP and M.REBIRTH_SKIP.productId)
    for _, e in ipairs(M.SERVER_BOOST.upgrades) do check(products, e.key, e.productId) end
    check(products, M.SERVER_BOOST.extend.key, M.SERVER_BOOST.extend.productId)
    for _, p in ipairs(problems) do warn("[Monetization] " .. p) end
    if #unset > 0 then
        warn(("[Monetization] %d items have no id yet: %s"):format(#unset, table.concat(unset, ", ")))
    end
    return #problems == 0, #unset
end


return M
