local M = { Version = "1.1.0", SchemaVersion = 1 }

local function finite(value, fallback)
    value = tonumber(value)
    if not value or value ~= value or value == math.huge or value == -math.huge then return fallback end
    return value
end

function M.Rate(records, incomeOf, multiplier, config)
    if not config.Enabled then return 0 end
    local total = 0
    local maxRate = config.MaxBalance / config.SecondsPerDay
    for _, record in pairs(type(records) == "table" and records or {}) do
        if type(record) == "table" then
            local ok, value = pcall(incomeOf, record)
            if ok then total = math.min(maxRate, total + math.max(0, finite(value, 0))) end
        end
    end
    multiplier = math.clamp(finite(multiplier, 1), 1, config.MaxMoneyMultiplier)
    return math.min(maxRate, total * multiplier * math.max(0, finite(config.IncomeFactor, 1)))
end

function M.Checkpoint(records, incomeOf, multiplier, now, config, claimToken)
    return {
        Version = M.SchemaVersion,
        At = math.max(0, math.floor(finite(now, 0))),
        Rate = M.Rate(records, incomeOf, multiplier, config),
        MoneyMultiplier = math.clamp(finite(multiplier, 1), 1, config.MaxMoneyMultiplier),
        ClaimToken = claimToken,
    }
end

function M.Accrue(saved, now, config, claimToken)
    assert(type(claimToken) == "string" and #claimToken > 0, "Missing unique load token")
    now = math.max(0, math.floor(finite(now, 0)))
    local checkpoint = saved.OfflineEarnings
    if type(checkpoint) == "table" and checkpoint.ClaimToken == claimToken then
        return { Amount = 0, Seconds = 0, Rate = 0, Repeated = true }
    end
    local elapsed, amount, rate = 0, 0, 0
    if config.Enabled and type(checkpoint) == "table" and checkpoint.Version == M.SchemaVersion then
        local at = finite(checkpoint.At, nil)
        if at and at > 0 then
            at = math.max(at, finite(saved.SessionAt, at))
            elapsed = math.clamp(now - at, 0, config.MaxOfflineSeconds)
            rate = math.clamp(finite(checkpoint.Rate, 0), 0, config.MaxBalance / config.SecondsPerDay)
            local coins = math.clamp(finite(saved.Coins, 0), 0, config.MaxBalance)
            amount = math.min(math.floor(rate * elapsed), math.max(0, config.MaxBalance - coins))
            if amount > 0 then saved.Coins = coins + amount end
        end
    end
    saved.OfflineEarnings = {
        Version = M.SchemaVersion, At = now, Rate = rate, ClaimToken = claimToken,
        MoneyMultiplier = math.clamp(finite(type(checkpoint) == "table" and checkpoint.MoneyMultiplier, 1), 1, config.MaxMoneyMultiplier),
    }
    return { Amount = amount, Seconds = elapsed, Rate = rate }
end

function M.GetReward(saved, config)
    local reward = type(saved) == "table" and saved.OfflineReward
    if type(reward) ~= "table" or type(reward.Id) ~= "string" or #reward.Id == 0 or #reward.Id > 128 then return nil end
    local amount = math.floor(math.clamp(finite(reward.Amount, 0), 0, config.MaxBalance))
    if amount <= 0 then return nil end
    return { Id = reward.Id, Amount = amount,
        Seconds = math.max(0, math.floor(finite(reward.Seconds, 0))),
        CreatedAt = math.max(0, math.floor(finite(reward.CreatedAt, 0))) }
end

function M.Reserve(saved, now, config, loadToken)
    local checkpoint = saved.OfflineEarnings
    if type(checkpoint) == "table" and checkpoint.ClaimToken == loadToken then
        return M.GetReward(saved, config), true
    end
    local carried = M.GetReward(saved, config)
    local scratch = { Coins = saved.Coins, SessionAt = saved.SessionAt, OfflineEarnings = checkpoint }
    local earned = M.Accrue(scratch, now, config, loadToken)
    saved.OfflineEarnings = scratch.OfflineEarnings
    local coins = math.floor(math.clamp(finite(saved.Coins, 0), 0, config.MaxBalance))
    local amount = math.min((carried and carried.Amount or 0) + earned.Amount, config.MaxBalance - coins)
    if amount > 0 then
        saved.OfflineReward = { Id = loadToken, Amount = amount,
            Seconds = (carried and carried.Seconds or 0) + earned.Seconds,
            CreatedAt = carried and carried.CreatedAt or math.max(0, math.floor(finite(now, 0))) }
    else
        saved.OfflineReward = nil
    end
    return M.GetReward(saved, config), false
end

function M.ApplyClaim(saved, rewardId, now, config)
    local last = saved.OfflineClaim
    if type(last) == "table" and last.Id == rewardId then
        return { Id = rewardId, Amount = math.floor(math.clamp(finite(last.Amount, 0), 0, config.MaxBalance)), Repeated = true }
    end
    local reward = M.GetReward(saved, config)
    if not reward or reward.Id ~= rewardId then return nil end
    local coins = math.floor(math.clamp(finite(saved.Coins, 0), 0, config.MaxBalance))
    local amount = math.min(reward.Amount, config.MaxBalance - coins)
    saved.Coins = coins + amount
    saved.OfflineReward = nil
    saved.OfflineClaim = { Id = reward.Id, Amount = amount, At = math.max(0, math.floor(finite(now, 0))) }
    return { Id = reward.Id, Amount = amount, Repeated = false }
end

return M
