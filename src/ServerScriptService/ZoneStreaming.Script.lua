local Players = game:GetService("Players")

local GameCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("GameConfig"))

local SharedConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local ST = SharedConfig.Streaming or {}
local AHEAD = ST.Ahead or 3
local BEHIND = ST.Behind or 2
local EVERY = ST.Every or 0.25
local ADD_GAP = 0.1

local map = workspace:WaitForChild("GameWorld")
local zonesFolder = map:WaitForChild("Zones")

local ALWAYS = {}
for _, n in ipairs(ST.AlwaysLoaded or { 1, 2 }) do ALWAYS[n] = true end

local decor = {}
local bounds = {}
local folders = {}

for n = 1, GameCfg.ZONES do
	for _, z in ipairs(zonesFolder:GetChildren()) do
		if z.Name:match("^Zone" .. n .. "_") then folders[n] = z break end
	end
	local top, bot = GameCfg.bounds(n)
	bounds[n] = { top = top, bot = bot }
end

local function zoneOfZ(z)
	if z > bounds[1].top then return nil end
	for n = 1, GameCfg.ZONES do
		if z >= bounds[n].bot then return n end
	end
	return GameCfg.ZONES
end

local function splitTerrace()
	local t = map:FindFirstChild("Terrace")
	if not (t and t:IsA("Model")) or t:GetAttribute("SplitByZone") then return end
	local made = {}
	local function holder(n, orig)
		made[n] = made[n] or {}
		local c = made[n][orig]
		if c then return c end
		if orig == t then
			c = Instance.new("Model")
			c.Name = "Terrace"
			c.ModelStreamingMode = ALWAYS[n] and Enum.ModelStreamingMode.Persistent or Enum.ModelStreamingMode.PersistentPerPlayer
			c.Parent = folders[n]
		else
			c = Instance.new(orig:IsA("Model") and "Model" or "Folder")
			c.Name = orig.Name
			c.Parent = holder(n, orig.Parent)
		end
		made[n][orig] = c
		return c
	end
	local leaves = {}
	for _, d in ipairs(t:GetDescendants()) do
		if d:IsA("BasePart") then
			local p, top = d.Parent, true
			while p ~= t do
				if p:IsA("BasePart") then top = false break end
				p = p.Parent
			end
			if top then table.insert(leaves, d) end
		end
	end
	for _, part in ipairs(leaves) do
		local n = zoneOfZ(part.Position.Z)
		if n and folders[n] then
			part.Parent = holder(n, part.Parent)
		end
	end
	t:SetAttribute("SplitByZone", true)
	t.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
end
splitTerrace()

for n = 1, GameCfg.ZONES do
	local fl = folders[n] and folders[n]:FindFirstChild("Floor")
	if fl and fl:IsA("Model") then fl.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
end
for _, name in ipairs({ "SpawnRim", "ThrowZone" }) do
	local m = map:FindFirstChild(name)
	if m and m:IsA("Model") then m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
end

local function reachOf(plr)
	local speed = tonumber(plr:GetAttribute("Speed")) or 1
	local n = 1
	for i = 1, GameCfg.ZONES do
		if speed >= ((GameCfg.POWER_N or {})[i] or math.huge) then n = i end
	end
	return math.max(n, tonumber(plr:GetAttribute("ShotReach")) or 0)
end

for n = 1, GameCfg.ZONES do
	local f = folders[n]
	for _, name in ipairs({ "Decor", "Crossings", "Terrace" }) do
		local m = f and f:FindFirstChild(name)
		if m and m:IsA("Model") then
			if ALWAYS[n] then
				m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			else
				m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
				decor[n] = decor[n] or {}
				table.insert(decor[n], m)
			end
		end
	end
end

local function zoneAt(z)
	for n = 1, GameCfg.ZONES do
		local b = bounds[n]
		if b and z <= b.top and z >= b.bot then return n end
	end
	if z > bounds[1].top then return 0 end
	return GameCfg.ZONES
end

local held = {}
local busy = {}

local function apply(plr, centres)
	local mine = held[plr]
	if not mine then mine = {} held[plr] = mine end
	local list = {}
	for n, models in pairs(decor) do
		local want = false
		for _, c in ipairs(centres) do
			if n >= c - BEHIND and n <= c + AHEAD then want = true break end
		end
		if want ~= (mine[n] == true) then
			table.insert(list, { n = n, models = models, want = want })
		end
	end
	table.sort(list, function(a, b)
		if a.want ~= b.want then return a.want end
		return math.abs(a.n - centres[1]) < math.abs(b.n - centres[1])
	end)
	for i, it in ipairs(list) do
		if not plr.Parent then return end
		local ok = true
		for _, m in ipairs(it.models) do
			ok = pcall(function()
				if it.want then
					m:AddPersistentPlayer(plr)
				else
					m:RemovePersistentPlayer(plr)
				end
			end) and ok
		end
		if ok then mine[it.n] = it.want or nil end
		if it.want and i < #list then task.wait(ADD_GAP) end
	end
end

local function rootOf(plr)
	local ch = plr.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function centresOf(plr, root)
	local list = {}
	local reach = math.min(GameCfg.ZONES, reachOf(plr))
	local pre0 = plr:GetAttribute("PreloadZ")
	table.insert(list, pre0 and zoneAt(pre0) or math.max(1, zoneAt(root.Position.Z)))
	for n = 1, reach do table.insert(list, n) end
	local path = plr:GetAttribute("ShotPathZ")
	if path then
		for n = math.max(1, zoneAt(root.Position.Z)), math.max(1, zoneAt(path)) do table.insert(list, n) end
	end
	local pre = plr:GetAttribute("PreloadZ")
	if pre then table.insert(list, zoneAt(pre)) end
	table.insert(list, zoneAt(plr:GetAttribute("FocusZ") or root.Position.Z))
	if pre then table.insert(list, zoneAt(root.Position.Z)) end
	return list
end

Players.PlayerRemoving:Connect(function(plr) held[plr] = nil busy[plr] = nil end)

local LIBRARY_DELAY = ST.LibraryDelay or 3
local library = workspace:FindFirstChild("AnimalLibrary")

local function onJoin(plr)
	task.spawn(function()
		local placed = false
		for _ = 1, 60 do
			local root = rootOf(plr)
			if root then apply(plr, { zoneAt(root.Position.Z) }) placed = true break end
			task.wait(0.25)
		end
		if not placed and plr.Parent then apply(plr, { 0 }) end

		task.wait(LIBRARY_DELAY)
		if library and plr.Parent then
			pcall(function() library:AddPersistentPlayer(plr) end)
		end
	end)
end
Players.PlayerAdded:Connect(onJoin)
for _, plr in ipairs(Players:GetPlayers()) do onJoin(plr) end

local last = {}
Players.PlayerRemoving:Connect(function(plr) last[plr] = nil end)
task.spawn(function()
	while true do
		task.wait(EVERY)
		for _, plr in ipairs(Players:GetPlayers()) do
			local root = rootOf(plr)
			if root and not busy[plr] then
				local centres = centresOf(plr, root)
				local key = table.concat(centres, ",")
				if last[plr] ~= key then
					last[plr] = key
					busy[plr] = true
					task.spawn(function()
						pcall(apply, plr, centres)
						busy[plr] = nil
					end)
				end
			end
		end
	end
end)
