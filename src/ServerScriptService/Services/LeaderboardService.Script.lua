local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)

local LB = Config.Leaderboard or {}
local REFRESH = LB.Refresh or 60
local SAVE_EVERY = LB.SaveEvery or 60
local SHOWN = math.min(LB.Shown or 100, 100)

local CATEGORIES = {
	TopCash   = { folder = "wallet", key = "Coins" },
	TopRobux  = { folder = "stats", key = "RobuxSpent" },
	TopCaught = { folder = "stats", key = "Caught" },
	TopPlaytime = { folder = "stats", key = "Playtime", format = "clock" },
}

local stores = {}
for name in pairs(CATEGORIES) do
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.DataStores.Board .. name .. "_v" .. (CATEGORIES[name].version or 1))
	end)
	stores[name] = ok and store or nil
end

local mapFolder = workspace:FindFirstChild("GameWorld")
	or workspace:WaitForChild("GameWorld", 30)
local boardsFolder = mapFolder and mapFolder:WaitForChild("Leaderboards", 30)
if not boardsFolder then
	warn("[Leaderboard] Leaderboards folder not found - boards stay empty")
	return
end

local function valueOf(player, category)
	local rule = CATEGORIES[category]
	if not rule then
		return 0
	end
	local Profile = _G.Profile
	if not Profile then
		return 0
	end
	return math.floor(Profile.value(player, rule.folder, rule.key) or 0)
end

local UserService = game:GetService("UserService")

local nameCache = {}
local function fetchNames(userIds)
	local missing = {}
	for _, userId in ipairs(userIds) do
		if not nameCache[userId] then
			table.insert(missing, userId)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if ok and type(infos) == "table" then
		for _, info in ipairs(infos) do
			if info.Id and info.Username then
				nameCache[info.Id] = info.Username
			end
		end
	end
end

local function nameOf(userId)
	return nameCache[userId] or ("Player " .. userId)
end

local short = require(game:GetService("ReplicatedStorage"):WaitForChild("GameConfig")).fmtShort

local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	if h > 0 then
		return ("%dh %dm"):format(h, m)
	end
	if m > 0 then
		return ("%dm"):format(m)
	end
	return ("%ds"):format(seconds)
end

local function display(category, value)
	local rule = CATEGORIES[category]
	if rule and rule.format == "clock" then
		return clock(value)
	end
	return short(value)
end

local lastSent = {}
local function save(player)
	if not player:FindFirstChild("wallet") then return end
	local sent = lastSent[player.UserId] or {}
	lastSent[player.UserId] = sent
	for name, _ in pairs(CATEGORIES) do
		local store = stores[name]
		if store then
			local value = valueOf(player, name)
			if value > 0 and sent[name] ~= value then
				local ok = pcall(function()
					store:SetAsync(tostring(player.UserId), value)
				end)
				if ok then sent[name] = value end
			end
		end
	end
end

local function fromConnected(category)
	local rows = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local value = valueOf(player, category)
		if value > 0 then
			rows[#rows + 1] = { userId = player.UserId, name = player.Name, value = value }
		end
	end
	table.sort(rows, function(a, b) return a.value > b.value end)
	return rows
end

local function fromStore(category)
	local store = stores[category]
	if not store then
		return nil
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, SHOWN):GetCurrentPage()
	end)
	if not (ok and page) then
		return nil
	end
	local ids = {}
	for _, entry in ipairs(page) do
		local userId = tonumber(entry.key)
		if userId then
			table.insert(ids, userId)
		end
	end
	fetchNames(ids)
	local rows = {}
	for _, entry in ipairs(page) do
		local userId = tonumber(entry.key)
		if userId then
			rows[#rows + 1] = { userId = userId, name = nameOf(userId), value = entry.value }
		end
	end
	return rows
end

local HttpService = game:GetService("HttpService")

local function paint(board, rows, category)
	local top = {}
	for i = 1, math.min(#rows, SHOWN) do
		local row = rows[i]
		top[i] = { userId = row.userId, name = row.name, value = display(category, row.value) }
	end
	board:SetAttribute("Top", HttpService:JSONEncode(top))
	local rankOf = {}
	for i, row in ipairs(rows) do
		if i > SHOWN then break end
		rankOf[row.userId] = rankOf[row.userId] or i
	end
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("LeaderboardRank_" .. category, rankOf[player.UserId])
		player:SetAttribute("LeaderboardValue_" .. category, display(category, valueOf(player, category)))
	end
end

local lastGood = {}

local function refresh()
	for _, board in ipairs(boardsFolder:GetChildren()) do
		local category = board:GetAttribute("Category")
		if category and CATEGORIES[category] then
			local rows = fromStore(category)
			if rows and #rows > 0 then
				lastGood[category] = rows
			elseif rows == nil then
				rows = lastGood[category]
			end
			if not rows or #rows == 0 then
				rows = fromConnected(category)
			end
			paint(board, rows, category)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	lastSent[player.UserId] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		pcall(save, player)
	end
end)

task.spawn(function()
	while not _G.Profile do
		task.wait(0.25)
	end
	task.wait(2)
	for _, player in ipairs(Players:GetPlayers()) do
		save(player)
	end
	refresh()
	local nextSave, nextRefresh = os.clock() + SAVE_EVERY, os.clock() + REFRESH
	while true do
		task.wait(1)
		local now = os.clock()
		if now >= nextSave then
			nextSave = now + SAVE_EVERY
			for _, player in ipairs(Players:GetPlayers()) do
				save(player)
			end
		end
		if now >= nextRefresh then
			nextRefresh = now + REFRESH
			refresh()
		end
	end
end)
