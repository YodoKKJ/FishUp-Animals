local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("WalkerConfig"))
local Path = require(RS:WaitForChild("Shared"):WaitForChild("WalkerPath"))
local Rarity = require(RS:WaitForChild("AnimalRarity"))

local Walkers = {}
local active = {}
local nextId = 0
local rng = Random.new()
local remote

local function getRemote()
	if remote then return remote end
	local folder = RS:WaitForChild("Remotes")
	remote = folder:FindFirstChild("Walkers")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "Walkers"
		remote.Parent = folder
	end
	return remote
end

local function packed(w)
	return { w.id, w.zone, w.species, w.rarity, w.z, w.y, w.dir, w.seed, w.start, w.zTo }
end

local function crossingsOf(zoneFolder)
	local list = {}
	local c = zoneFolder:FindFirstChild("Crossings")
	for _, m in ipairs(c and c:GetChildren() or {}) do
		local z, y = m:GetAttribute("Z"), m:GetAttribute("GroundY")
		if z and y then list[#list + 1] = { z = z, y = y } end
	end
	return list
end

local function pickSpecies(libFolder)
	local pool, total = {}, 0
	for _, m in ipairs(libFolder:GetChildren()) do
		if m:IsA("Model") then
			local tier = Rarity[m.Name] or 1
			local wgt = Cfg.RarityWeight[tier] or 1
			pool[#pool + 1] = { m.Name, tier, wgt }
			total += wgt
		end
	end
	if total <= 0 then return nil end
	local r = rng:NextNumber() * total
	for _, e in ipairs(pool) do
		r -= e[3]
		if r <= 0 then return e[1], e[2] end
	end
	local e = pool[#pool]
	return e[1], e[2]
end

function Walkers.positionAt(id, now)
	local w = active[id]
	if not w then return nil end
	local d, y, side = Path.sample(w.plan, (now or workspace:GetServerTimeNow()) - w.start)
	local x, z = Path.at(w.route, d)
	return Vector3.new(x, w.y + y, z + side), w
end

function Walkers.remove(id, reason, hold)
	if not active[id] then return end
	active[id] = nil
	getRemote():FireAllClients("remove", id, reason, hold)
end

local function spawnFrom(n, c, crossings, libFolder, now)
	local species, tier = pickSpecies(libFolder)
	if not species then return false end
	local target = c
	if #crossings > 1 and rng:NextNumber() < Cfg.CrossChance then
		repeat target = crossings[rng:NextInteger(1, #crossings)] until target ~= c
	end
	nextId += 1
	local w = {
		id = nextId, zone = n, species = species, rarity = tier,
		z = c.z, zTo = target.z, y = c.y, dir = rng:NextNumber() < 0.5 and 1 or -1,
		seed = rng:NextInteger(1, 2 ^ 30), start = now + Cfg.StartDelay,
	}
	w.route = Path.route(w.dir, w.z, w.zTo, Cfg)
	w.plan = Path.build(w.seed, w.rarity, w.route.length, Cfg)
	active[w.id] = w
	getRemote():FireAllClients("spawn", packed(w))
	return true
end

local function zoneLoop(n, zoneFolder, libFolder)
	local crossings = crossingsOf(zoneFolder)
	if #crossings == 0 then return end
	for _, c in ipairs(crossings) do
		c.nextAt = os.clock() + rng:NextNumber(0, Cfg.SpawnEvery[2])
	end
	while true do
		task.wait(0.3)
		if Cfg.Enabled and #Players:GetPlayers() > 0 then
			local now = workspace:GetServerTimeNow()
			local perRow = {}
			for id, w in pairs(active) do
				if w.zone == n then
					if now > w.start + w.plan.duration + 1 then
						active[id] = nil
					else
						perRow[w.z] = (perRow[w.z] or 0) + 1
					end
				end
			end
			for _, c in ipairs(crossings) do
				if (perRow[c.z] or 0) < Cfg.PerCrossing and os.clock() >= c.nextAt then
					c.nextAt = os.clock() + rng:NextNumber(Cfg.SpawnEvery[1], Cfg.SpawnEvery[2])
					if spawnFrom(n, c, crossings, libFolder, now) then
						perRow[c.z] = (perRow[c.z] or 0) + 1
					end
				end
			end
		end
	end
end

local started = false
function Walkers.start()
	if started then return end
	started = true
	local ev = getRemote()
	local lastSync = {}
	game:GetService("Players").PlayerRemoving:Connect(function(plr) lastSync[plr] = nil end)
	ev.OnServerEvent:Connect(function(plr, kind)
		if kind ~= "sync" then return end
		local nowClock = os.clock()
		if nowClock - (lastSync[plr] or -10) < 2 then return end
		lastSync[plr] = nowClock
		local list = {}
		local now = workspace:GetServerTimeNow()
		for _, w in pairs(active) do
			if now < w.start + w.plan.duration then list[#list + 1] = packed(w) end
		end
		ev:FireClient(plr, "list", list)
	end)

	local lib = workspace:WaitForChild("AnimalLibrary", 60)
	local zones = workspace:WaitForChild("GameWorld"):WaitForChild("Zones")
	if not lib then warn("[Walkers] no AnimalLibrary") return end
	for _, zf in ipairs(zones:GetChildren()) do
		local n = tonumber(zf.Name:match("^Zone(%d+)_"))
		if n then
			task.spawn(function()
				local libFolder = lib:WaitForChild("Zone" .. n, 60)
				if libFolder then zoneLoop(n, zf, libFolder) end
			end)
		end
	end
end

return Walkers
