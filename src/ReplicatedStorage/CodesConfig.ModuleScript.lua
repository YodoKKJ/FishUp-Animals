-- Promo codes (redeemed by ServerScriptService.CodesService, once per player per code).
-- reward.money    = SECONDS of the player's current income ($/s), so it scales with the economy
--                   (at least MIN_MONEY coins, so new players with no animals still get something).
-- reward.strength = fraction of the strength needed to go from the player's current world to the next
--                   (GameConfig.POWER_N[level + 1] - POWER_N[level]); in the last world, a fraction of POWER_N[last].
-- expires         = optional os.time() (UTC); after it the code says "Code expired". nil = never expires.
-- Codes are case-insensitive (stored here in any case, compared in UPPERCASE).
local M = {}

M.MIN_MONEY = 100 -- minimum coins of a money reward
M.MIN_STRENGTH = 2 -- minimum strength of a strength reward

M.CODES = {
	{ code = "RELEASE", reward = { money = 600, strength = 0.25 } },
	{ code = "FISHY", reward = { money = 300 } },
	{ code = "LUCKY", reward = { money = 900, strength = 0.10 },
		expires = os.time({ year = 2027, month = 3, day = 1, hour = 0 }) },
}

local byCode = {}
for _, entry in ipairs(M.CODES) do
	byCode[string.upper(entry.code)] = entry
end

-- trims spaces and uppercases what the player typed
function M.normalize(text)
	if type(text) ~= "string" then return "" end
	text = string.gsub(text, "%s+", "")
	return string.upper(text)
end

function M.find(text)
	return byCode[M.normalize(text)]
end

return M
