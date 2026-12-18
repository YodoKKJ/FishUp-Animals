-- Badges: _G.Badges.award(plr, key) with keys from ReplicatedStorage.BadgeConfig.
-- Ids equal to 0 are skipped (badge not created yet). Every Roblox call is in pcall and the
-- result is cached per player, so calling award many times never spams the badge API.
-- Automatic awards: Level (world reached) >= 5/10/15/20 and IndexBonusZone > 0.
local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local RS = game:GetService("ReplicatedStorage")

local BadgeConfig = require(RS:WaitForChild("BadgeConfig"))

local RETRY_AFTER = 60 -- seconds before trying again after a failed Roblox call
local WORLD_BADGES = { { 5, "World5" }, { 10, "World10" }, { 15, "World15" }, { 20, "World20" } }

local owned = {}   -- [plr][key] = true (has it / just got it)
local busy = {}    -- [plr][key] = true while a request is running
local failed = {}  -- [plr][key] = os.clock() of the last failure

local function bucket(map, plr)
	local t = map[plr]
	if not t then
		t = {}
		map[plr] = t
	end
	return t
end

local function idOf(key)
	local entry = BadgeConfig[key]
	local id = type(entry) == "table" and tonumber(entry.id) or tonumber(entry)
	return (id and id > 0) and id or nil
end

local function award(plr, key)
	if typeof(plr) ~= "Instance" or not plr:IsA("Player") or not plr.Parent then return false end
	local id = idOf(key)
	if not id then return false end
	local have, run, fail = bucket(owned, plr), bucket(busy, plr), bucket(failed, plr)
	if have[key] then return true end
	if run[key] then return false end
	if fail[key] and os.clock() - fail[key] < RETRY_AFTER then return false end
	run[key] = true
	task.spawn(function()
		local okHas, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, plr.UserId, id)
		if okHas and has then
			have[key] = true
		elseif plr.Parent then
			local okAward, res = pcall(BadgeService.AwardBadge, BadgeService, plr.UserId, id)
			if okAward and res then
				have[key] = true
			else
				fail[key] = os.clock()
				if not okAward then warn("[Badges] " .. tostring(key) .. ": " .. tostring(res)) end
			end
		end
		run[key] = nil
	end)
	return true
end

_G.Badges = { award = award }

local function checkWorld(plr)
	local level = tonumber(plr:GetAttribute("Level")) or 0
	for _, pair in ipairs(WORLD_BADGES) do
		if level >= pair[1] then award(plr, pair[2]) end
	end
end

local function checkIndex(plr)
	if (tonumber(plr:GetAttribute("IndexBonusZone")) or 0) > 0 then
		award(plr, "IndexComplete")
	end
end

local function watch(plr)
	plr:GetAttributeChangedSignal("Level"):Connect(function() checkWorld(plr) end)
	plr:GetAttributeChangedSignal("IndexBonusZone"):Connect(function() checkIndex(plr) end)
	-- the attributes appear once the profile loads; check now too in case they already exist
	checkWorld(plr)
	checkIndex(plr)
end

Players.PlayerAdded:Connect(watch)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(watch, plr) end

Players.PlayerRemoving:Connect(function(plr)
	owned[plr], busy[plr], failed[plr] = nil, nil, nil
end)
