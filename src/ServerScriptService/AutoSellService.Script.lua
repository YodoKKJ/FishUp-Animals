-- Auto Sell: the player picks, per rarity, what gets sold the moment it is caught (money goes straight to
-- the wallet, the index still counts it). Per rarity: sell yes/no, plus exceptions to KEEP: mutations
-- (e.g. keep Golden) and sizes (e.g. keep Giant). Secrets and the first catch are never sold.
-- Saved in the profile as AutoSell = { on = bool, rules = { ["1"] = { sell = bool, keepMut = {id = true}, keepSize = {["6"] = true} } } }
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Mutations = require(RS:WaitForChild("MutationConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("AutoSell")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "AutoSell"
	remote.Parent = remotes
end

local TIERS = #Cfg.TIERS
local SIZES = #Cfg.SIZES

local function profileOf(plr)
	local P = _G.Profile
	return P and P.get(plr)
end

-- only keep known keys/values (the client can send anything)
local function clean(data)
	local out = { on = type(data) == "table" and data.on == true, rules = {} }
	local rules = type(data) == "table" and type(data.rules) == "table" and data.rules or {}
	for t = 1, TIERS do
		local r = rules[tostring(t)] or rules[t]
		local rule = { sell = false, keepMut = {}, keepSize = {} }
		if type(r) == "table" then
			rule.sell = r.sell == true
			if type(r.keepMut) == "table" then
				for _, m in ipairs(Mutations.LIST) do
					if r.keepMut[m.id] == true then rule.keepMut[m.id] = true end
				end
			end
			if type(r.keepSize) == "table" then
				for s = 1, SIZES do
					if r.keepSize[tostring(s)] == true or r.keepSize[s] == true then rule.keepSize[tostring(s)] = true end
				end
			end
		end
		out.rules[tostring(t)] = rule
	end
	return out
end

local function settingsOf(plr)
	local prof = profileOf(plr)
	if not prof then return nil end
	if type(prof.AutoSell) ~= "table" then prof.AutoSell = clean(nil) end
	return prof.AutoSell
end

local function shouldSell(plr, tier, size, mutation)
	local s = settingsOf(plr)
	if not (s and s.on) then return false end
	local rule = s.rules[tostring(tier)]
	if not (rule and rule.sell) then return false end
	if mutation and rule.keepMut[mutation] then return false end
	if rule.keepSize[tostring(size)] then return false end
	return true
end

remote.OnServerEvent:Connect(function(plr, action, data)
	if action == "get" then
		local s = settingsOf(plr)
		if s then remote:FireClient(plr, "state", s) end
	elseif action == "set" then
		local prof = profileOf(plr)
		if not prof then return end
		prof.AutoSell = clean(data)
		remote:FireClient(plr, "state", prof.AutoSell)
	end
end)

_G.AutoSell = {
	shouldSell = shouldSell,
	notify = function(plr, text) remote:FireClient(plr, "sold", text) end,
}
