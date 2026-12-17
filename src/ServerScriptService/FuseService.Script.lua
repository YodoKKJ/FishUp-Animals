local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Cfg = require(RS:WaitForChild("GameConfig"))
local T = require(RS:WaitForChild("ThrowConfig"))
local Fuse = require(RS:WaitForChild("FuseConfig"))
local TEXT = Fuse.TEXT

local Remotes = RS:WaitForChild("Remotes")
local remote = Remotes:FindFirstChild("Fuse")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Fuse"
	remote.Parent = Remotes
end

local rng = Random.new()
local last = {}

local function ownsTool(plr, tool)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return false end
	local bag = plr:FindFirstChildOfClass("Backpack")
	return (bag ~= nil and tool.Parent == bag) or (plr.Character ~= nil and tool.Parent == plr.Character)
end

local function takeEntry(prof, tool)
	local key = tool:GetAttribute("SaveKey")
	local list = prof.PetInventory
	if type(list) ~= "table" or type(key) ~= "string" or key == "" then return nil end
	for i = #list, 1, -1 do
		if list[i].key == key then
			return table.remove(list, i)
		end
	end
	return nil
end

local function putBack(prof, entries)
	if type(prof.PetInventory) ~= "table" then prof.PetInventory = {} end
	for _, e in ipairs(entries) do
		table.insert(prof.PetInventory, e)
	end
end

local function atMachine(plr)
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	local model = workspace.GameWorld:FindFirstChild("FuseMachine")
	local ring = model and model:FindFirstChild("FuseMachineRing")
	if not (root and hum and hum.Health > 0 and ring) then return false end
	local cf, size = ring:GetBoundingBox()
	local pos = cf:PointToObjectSpace(root.Position)
	return math.abs(pos.Y) < 12 and math.abs(pos.X) <= size.X / 2 + 3 and math.abs(pos.Z) <= size.Z / 2 + 3
end

remote.OnServerEvent:Connect(function(plr, action, tools)
	if plr:GetAttribute("TradeSaving") or plr:GetAttribute("ProfileCommitBusy") then return end
	if action ~= "fuse" or type(tools) ~= "table" then return end
	if not atMachine(plr) then return end
	local now = os.clock()
	if (last[plr] or 0) + 1 > now then return end
	last[plr] = now

	local P = _G.Profile
	local prof = P and P.get(plr)
	if not prof then return end

	local picked, seen = {}, {}
	for i = 1, Fuse.SLOTS do
		local t = tools[i]
		if not (ownsTool(plr, t) and t:GetAttribute("AnimalZone")) or seen[t] then
			remote:FireClient(plr, "deny", TEXT.PutPets:format(Fuse.SLOTS))
			return
		end
		seen[t] = true
		if t:GetAttribute("SpecialEgg") then
			remote:FireClient(plr, "deny", "Special pets can't be fused")
			return
		end
		picked[i] = t
	end

	local first = picked[1]
	local zone = first:GetAttribute("AnimalZone")
	local tier = first:GetAttribute("AnimalTier") or 1
	local species = first:GetAttribute("Species")
	local mutation = first:GetAttribute("Mutation")
	local cost = 0
	for _, t in ipairs(picked) do
		if t:GetAttribute("AnimalZone") ~= zone or t:GetAttribute("Species") ~= species
			or t:GetAttribute("Mutation") ~= mutation or (t:GetAttribute("AnimalTier") or 1) ~= tier then
			remote:FireClient(plr, "deny", TEXT.NotSame:format(Fuse.SLOTS))
			return
		end
		cost += Fuse.cost(t)
	end
	cost = math.floor(cost / #picked + 0.5)

	local have = P.value(plr, "wallet", "Coins") or 0
	if have < cost then
		remote:FireClient(plr, "deny", TEXT.NoMoney)
		return
	end
	if not (_G.Animals and _G.Animals.grant) then
		remote:FireClient(plr, "deny", TEXT.NotReady)
		return
	end

	local taken = {}
	for _, t in ipairs(picked) do
		local entry = takeEntry(prof, t)
		if not entry then
			putBack(prof, taken)
			remote:FireClient(plr, "deny", TEXT.Failed)
			return
		end
		table.insert(taken, entry)
	end

	local _, size = Cfg.pickWeighted(T.sizeWeights(Fuse.SIZE_LUCK, Cfg.SIZES), rng)
	local ok, tool = pcall(_G.Animals.grant, plr, zone, tier, size, { species = species, mutation = mutation })
	if not (ok and tool) then
		putBack(prof, taken)
		remote:FireClient(plr, "deny", TEXT.Failed)
		return
	end
	P.set(plr, "Coins", math.max(0, (P.value(plr, "wallet", "Coins") or 0) - cost))
	for _, t in ipairs(picked) do
		t:Destroy()
	end

	remote:FireClient(plr, "fused", { species = species, size = size, tier = tier, mutation = mutation, cost = cost, key = tool:GetAttribute("SaveKey") })
end)

Players.PlayerRemoving:Connect(function(plr) last[plr] = nil end)
