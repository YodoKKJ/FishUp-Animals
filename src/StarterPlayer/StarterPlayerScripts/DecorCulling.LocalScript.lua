local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(RS:WaitForChild("GameConfig"))

local ST = require(RS:WaitForChild("Shared"):WaitForChild("Config")).Streaming or {}
local BEHIND = ST.Behind or 4
local AHEAD = ST.Ahead or 4
local EVERY = ST.DecorEvery or 0.2

local plr = Players.LocalPlayer
local map = workspace:WaitForChild("GameWorld")
local zonesFolder = map:WaitForChild("Zones", math.huge)

local park = Instance.new("Folder")
park.Name = "ParkedDecor"
park.Parent = RS

local homes = {}
for _, z in ipairs(zonesFolder:GetChildren()) do
	local n = tonumber(z.Name:match("^Zone(%d+)_"))
	if n then homes[n] = z end
end

local parked = {}
local lastCentre = 0

local function zoneOf(z)
	local ok, n = pcall(Cfg.zoneAt, z)
	if ok and type(n) == "number" then return n end
	return nil
end

-- phones / low graphics (PerfClient sets LowFx): keep decor for fewer zones around each centre
local function window()
	if plr:GetAttribute("LowFx") == true then
		return math.min(BEHIND, 2), math.min(AHEAD, 3)
	end
	return BEHIND, AHEAD
end

local function wanted(n, centres)
	local behind, ahead = window()
	for _, c in ipairs(centres) do
		if n >= c - behind and n <= c + ahead then return true end
	end
	return false
end

local function apply(centres)
	local queue = {}
	for n, zone in pairs(homes) do
		local want = wanted(n, centres)
		if want and parked[n] then
			table.insert(queue, { n = n, show = true })
		elseif not want and not parked[n] and zone:FindFirstChild("Decor") then
			table.insert(queue, { n = n, show = false })
		end
	end
	table.sort(queue, function(a, b)
		if a.show ~= b.show then return a.show end
		return math.abs(a.n - centres[1]) < math.abs(b.n - centres[1])
	end)
	for i, t in ipairs(queue) do
		local zone = homes[t.n]
		if t.show then
			local m = parked[t.n]
			if m then
				if m.Parent == park then m.Parent = zone end
				parked[t.n] = nil
			end
		else
			local m = zone:FindFirstChild("Decor")
			if m then
				parked[t.n] = m
				m.Parent = park
			end
		end
		if i < #queue then RunService.Heartbeat:Wait() end
	end
end

local function centresOf(root)
	local list = {}
	local speed = tonumber(plr:GetAttribute("Speed")) or 1
	local reach = 1
	for i = 1, Cfg.ZONES or 20 do
		if speed >= ((Cfg.POWER_N or {})[i] or math.huge) then reach = i end
	end
	reach = math.max(reach, tonumber(plr:GetAttribute("ShotReach")) or 0)
	local pre0 = plr:GetAttribute("PreloadZ")
	table.insert(list, (pre0 and zoneOf(pre0)) or zoneOf(root.Position.Z) or 1)
	for n = 1, reach do table.insert(list, n) end
	local path = plr:GetAttribute("ShotPathZ")
	local far = path and zoneOf(path)
	if far then
		for n = math.max(1, zoneOf(root.Position.Z) or 1), far do table.insert(list, n) end
	end
	local pre = plr:GetAttribute("PreloadZ")
	local preN = pre and zoneOf(pre)
	if preN then table.insert(list, preN) end
	local n = zoneOf(plr:GetAttribute("FocusZ") or root.Position.Z)
	if n then lastCentre = n end
	table.insert(list, lastCentre)
	if preN then table.insert(list, zoneOf(root.Position.Z) or lastCentre) end
	return list
end

local function parkLibrary()
	local lib = workspace:FindFirstChild("AnimalLibrary")
	if lib then lib.Parent = RS end
end
workspace.ChildAdded:Connect(function(child)
	if child.Name == "AnimalLibrary" then task.defer(parkLibrary) end
end)
parkLibrary()

while true do
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root then
		apply(centresOf(root))
	end
	task.wait(EVERY)
end
