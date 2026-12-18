local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Money = require(ReplicatedStorage:WaitForChild("MonetizationConfig"))

local TOPIC = "GlobalBoost"
local KEY = "current"

local KINDS = { "money", "speed" }
local IS_KIND = {}
for _, kind in ipairs(KINDS) do IS_KIND[kind] = true end

local MAX_MULT = 1000

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStores.Boost)
	end)
	store = ok and result or nil
end

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local remote = remotes and remotes:WaitForChild("GlobalBoost", 10)

local GlobalBoost = {}

_G.GlobalBoost = GlobalBoost

local function blank()
	local out = {}
	for _, kind in ipairs(KINDS) do
		out[kind] = { mult = 1, endsAt = 0, setBy = "", setAt = 0 }
	end
	return out
end

local shared = blank()
local here = blank()

local function liveIn(where, kind)
	local entry = where[kind]
	if not entry or entry.mult <= 1 then return false end
	if entry.endsAt > 0 and os.time() >= entry.endsAt then return false end
	return true
end

local function multIn(where, kind)
	return liveIn(where, kind) and where[kind].mult or 1
end

local function bought(kind)
	if kind ~= "speed" then return 1, 0 end
	local mult = tonumber(workspace:GetAttribute("ServerBoostMult")) or 1
	local ends = tonumber(workspace:GetAttribute("ServerBoostEnds")) or 0
	if mult <= 1 or ends <= os.time() then return 1, 0 end
	return mult, ends
end

-- weekend event (ReplicatedStorage.EventConfig): x2 money or x2 training on Saturdays and Sundays
local okEvent, Events = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("EventConfig", 10)) end)

function GlobalBoost.value(kind)
	if not IS_KIND[kind] then return 1 end
	local event = (okEvent and Events) and Events.mult(kind) or 1
 return multIn(shared, kind) * multIn(here, kind) * (bought(kind)) * event
end

function GlobalBoost.state()
	local out = {}
	for _, kind in ipairs(KINDS) do
		local mult = GlobalBoost.value(kind)
		if mult > 1 then

			local ends, began = 0, 0
			for _, where in ipairs({ shared, here }) do
				local entry = where[kind]
				if liveIn(where, kind) and entry.endsAt > 0 then
					if ends == 0 or entry.endsAt < ends then
						ends = entry.endsAt

						began = math.floor((tonumber(entry.setAt) or 0) / 1000)
					end
				end
			end
			local bm, be = bought(kind)
			if bm > 1 and (ends == 0 or be < ends) then ends = be end
 out[kind] = { mult = mult, endsAt = ends, startedAt = began }
		end
	end
	return out
end

function GlobalBoost.kinds()
	return KINDS
end

function GlobalBoost.serverNext()
	local steps = (Money.SERVER_BOOST and Money.SERVER_BOOST.steps) or { 2, 4, 8 }
	local mult = bought("speed")
	for i, step in ipairs(steps) do
		if step == mult then return steps[math.min(i + 1, #steps)] end
	end
	return steps[1]
end

local function tellClients()
	if not remote then return end
	remote:FireAllClients(GlobalBoost.state())
end

local function adoptKind(kind, data)
	if not IS_KIND[kind] or type(data) ~= "table" then return false end

	local setAt = tonumber(data.setAt) or 0
	if setAt < (shared[kind].setAt or 0) then return false end

	shared[kind] = {
		mult = math.clamp(tonumber(data.mult) or 1, 1, MAX_MULT),
		endsAt = tonumber(data.endsAt) or 0,
		setBy = tostring(data.setBy or ""),
		setAt = setAt,
	}
	return true
end

local function adopt(data)
	if type(data) ~= "table" then return false end
	local changed = false
	for _, kind in ipairs(KINDS) do
		if adoptKind(kind, data[kind]) then changed = true end
	end
	if changed then tellClients() end
	return changed
end

function GlobalBoost.set(kind, mult, minutes, everywhere, byName)
	if not IS_KIND[kind] then return nil, "unknown kind" end

	local raw = tonumber(mult)
 if not raw or raw ~= raw or math.abs(raw)==math.huge then return nil, "invalid multiplier" end
 local value = math.clamp(raw, 1, MAX_MULT)
	local mins = math.max(tonumber(minutes) or 0, 0)
	local endsAt = (value > 1 and mins > 0) and (os.time() + math.floor(mins * 60)) or 0

	local entry = {
		mult = value,
		endsAt = endsAt,
		setBy = tostring(byName or ""),
		setAt = DateTime.now().UnixTimestampMillis,
	}

	if not everywhere then
		here[kind] = entry
		tellClients()
		return GlobalBoost.value(kind)
	end

	adoptKind(kind, entry)
	tellClients()

	if store then

		local ok, err = pcall(function() store:SetAsync(KEY, shared) end)
		if not ok then
			warn("[Boost] boost not saved: " .. tostring(err))
		end
	end

	local ok, err = pcall(function()
		MessagingService:PublishAsync(TOPIC, { [kind] = entry })
	end)
	if not ok then
		warn("[Boost] boost not published to other servers: " .. tostring(err))
	end

	return GlobalBoost.value(kind)
end

function GlobalBoost.serverMult()
	return (bought("speed"))
end

local function setServer(mult, ends)
	workspace:SetAttribute("ServerBoostMult", mult)
	workspace:SetAttribute("ServerBoostEnds", ends)
	tellClients()
	return mult, ends
end

function GlobalBoost.extendServer(minutes)
	local cfg = Money.SERVER_BOOST or {}
	local now = os.time()
	local mult, ends = bought("speed")
	if mult <= 1 then
		mult, ends = (cfg.steps and cfg.steps[1]) or 2, now
	end
	local add = math.floor((tonumber(minutes) or cfg.minutes or 15) * 60)
	local limit = now + math.floor((cfg.maxMinutes or 180) * 60)
	return setServer(mult, math.min(ends + add, limit))
end

function GlobalBoost.upgradeServer(target)
	local cfg = Money.SERVER_BOOST or {}
	local now = os.time()
	local mult, ends = bought("speed")
	local want = tonumber(target) or 0
	if want <= 0 then want = GlobalBoost.serverNext() end
	if want <= mult then return GlobalBoost.extendServer(cfg.minutes) end
	ends = math.max(mult <= 1 and now or (ends or now), now + math.floor((cfg.minutes or 15) * 60))
	return setServer(want, ends)
end

function GlobalBoost.clear(byName)
	local stamp = DateTime.now().UnixTimestampMillis
	local payload = {}
	for _, kind in ipairs(KINDS) do
		here[kind] = { mult = 1, endsAt = 0, setBy = "", setAt = 0 }
		local entry = { mult = 1, endsAt = 0, setBy = tostring(byName or ""), setAt = stamp }
		adoptKind(kind, entry)
		payload[kind] = entry
	end
	tellClients()
	if store then
		local ok, err = pcall(function() store:SetAsync(KEY, shared) end)
		if not ok then warn("[Boost] boost not saved: " .. tostring(err)) end
	end
	local ok, err = pcall(function() MessagingService:PublishAsync(TOPIC, payload) end)
	if not ok then warn("[Boost] boost not published to other servers: " .. tostring(err)) end
	return true
end

function GlobalBoost.Init()
	if GlobalBoost._started then return end
	GlobalBoost._started = true
	if not remote then
		warn("[Boost] no Remotes.GlobalBoost; the boost will pay but stay invisible")
	end

	if store then
		local ok, data = pcall(function() return store:GetAsync(KEY) end)
		if ok then adopt(data) end
	else
		warn("[Boost] no DataStore; the boost will not survive a restart")
	end

	task.spawn(function()
		local ok, err = pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message)
				adopt(message and message.Data)
			end)
		end)
		if not ok then
			warn("[Boost] global boost: no live updates from other servers (" .. tostring(err) .. ")")
		end
	end)

	local function greet(player)
		if remote then remote:FireClient(player, GlobalBoost.state()) end
	end

	if remote then
		local asked = {}
		remote.OnServerEvent:Connect(function(player)
			local t = os.clock()
			if (asked[player] or 0) + 1 > t then return end
			asked[player] = t
			greet(player)
		end)
		Players.PlayerRemoving:Connect(function(player) asked[player] = nil end)
	end
	Players.PlayerAdded:Connect(greet)
	for _, player in ipairs(Players:GetPlayers()) do greet(player) end

	local function signature()
		local parts = {}
		for _, kind in ipairs(KINDS) do
			parts[#parts + 1] = ("%s=%.2f"):format(kind, GlobalBoost.value(kind))
		end
		return table.concat(parts, ",")
	end

	task.spawn(function()
		local was = signature()
		while true do
			task.wait(5)
			local now = signature()
			if now ~= was then
				was = now
				tellClients()
			end
		end
	end)

end

return GlobalBoost
