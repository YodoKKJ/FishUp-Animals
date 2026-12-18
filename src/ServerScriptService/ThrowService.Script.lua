local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Cfg = require(RS:WaitForChild("GameConfig"))
local T = require(RS:WaitForChild("ThrowConfig"))
local Foods = require(RS:WaitForChild("FoodConfig"))
local Rarity = require(RS:WaitForChild("AnimalRarity"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local ShotLuck = require(RS:WaitForChild("ShotLuck"))
local CatchRolls = require(RS:WaitForChild("CatchRolls"))
local Walkers = require(script.Parent:WaitForChild("Walkers"))
local SCOPE = { HitRange = 16, ShotAge = 1, OutX = { 1426, 1574 } }
local FishCfg = require(RS:WaitForChild("FishingConfig"))
local Rods = require(RS:WaitForChild("RodConfig"))
local FISH = { TIER_LUCK = 1.15, CATCH_FLIGHT = 0.7 }

local remotes = RS:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("Throw")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Throw"
	remote.Parent = remotes
end

local RESULT_HOLD = ((require(RS:WaitForChild("Shared"):WaitForChild("Config")).ThrowResult or {}).MaxWait or 30) + 10

local rng = Random.new()
-- dock: where you can stand along the rail, and where a cast may land (open water only)
local DOCK = { STAND_X = { 1426, 1574 }, LAND_X = { 1462, 1538 }, MIN_WALK = 0.55 }
local spotX = {}
local rollCatch
local endCast
local state = {}
local held = {}
local seenEarly = {}
local pending = {}

local function zoneProgress(strength)
	local n = 1
	for i = 1, Cfg.ZONES do
		if strength >= (Cfg.POWER_N[i] or math.huge) then n = i end
	end
	local here = math.max(Cfg.POWER_N[n] or 1, 1e-9)
	local nextNeed = Cfg.POWER_N[n + 1]
	local f
	if nextNeed then
		f = math.log(math.max(strength, here) / here) / math.log(nextNeed / here)
	else
		f = math.log(math.max(strength, here) / here) / math.log(T.LAST_ZONE_SPREAD)
	end
	return n, math.clamp(f, 0, 1)
end

local function rollHit(zone, tier, luck, minSize)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	local folder = lib and lib:FindFirstChild("Zone" .. zone)
	local byTier = {}
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local t = Rarity[m.Name] or 1
		byTier[t] = (byTier[t] or 0) + 1
	end
	local wc = require(RS:WaitForChild("Shared"):WaitForChild("WalkerConfig"))
	local total, w = 0, 0
	for t, n in pairs(byTier) do
		local tw = wc.RarityWeight[t] or 1
		total += tw * n
		if t == tier then w = tw end
	end
	local c = total > 0 and w / total or 1
	local lo = math.clamp(tonumber(minSize) or 1, 1, #Cfg.SIZES)
	local sizes = {}
	for i = lo, #Cfg.SIZES do table.insert(sizes, Cfg.SIZES[i]) end
	local _, k = Cfg.pickWeighted(T.sizeWeights(luck, sizes), rng)
	local size = lo + k - 1
	local sizeTotal = 0
	for _, s in ipairs(sizes) do sizeTotal += s.weight end
	c *= Cfg.SIZES[size].weight / sizeTotal
	return size, math.max(1, math.floor(1 / math.max(c, 1e-9) + 0.5))
end

-- luck passes (MonetizationConfig.GAME_PASSES): they multiply together
local MoneyCfg = require(RS:WaitForChild("MonetizationConfig"))
local function passLuck(plr)
	local m = 1
	for _, key in ipairs({ "Lucky", "SuperLucky" }) do
		local p = MoneyCfg.GAME_PASSES[key]
		if p and plr:GetAttribute("Pass_" .. key) == true then m *= tonumber(p.luck) or 1 end
	end
	return m
end

-- big catches are announced to the whole server (AnnounceClient shows the banner)
local announceRemote = remotes:FindFirstChild("CatchAnnounce")
if not announceRemote then
	announceRemote = Instance.new("RemoteEvent")
	announceRemote.Name = "CatchAnnounce"
	announceRemote.Parent = remotes
end

local function speciesByTier(zone)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	local folder = lib and lib:FindFirstChild("Zone" .. zone)
	local byTier = {}
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local t = Rarity[m.Name] or 1
		byTier[t] = byTier[t] or {}
		table.insert(byTier[t], m.Name)
	end
	for _, list in pairs(byTier) do table.sort(list) end
	return byTier
end

local function surfaceAt(x, z)
	local world = workspace:FindFirstChild("GameWorld")
	local zones = world and world:FindFirstChild("Zones")
	if not zones then return 10 end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { zones, world:FindFirstChild("LandSteps") }
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return (hit and hit.Position.Y or 0) + 10
end

local function plotEntrance(plr)
	local plot = _G.Plots and _G.Plots.of and _G.Plots.of(plr)
	local pen = plot and plot.pen
	if not pen then return nil end
	local cf, size = pen:GetBoundingBox()
	local spot = Vector3.new(cf.X, 0, cf.Z - size.Z / 2 - 6)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { plr.Character }
	local hit = workspace:Raycast(spot + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
	local y = (hit and hit.Position.Y or 14) + 3
	return CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(spot.X, y, cf.Z))
end

local function parts(plr)
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return root, hum end
	return nil
end

local LEAD = 0.9
local focusParts = {}

local function startFocus(plr, from, land, flight, release)
	if focusParts[plr] then focusParts[plr]:Destroy() end
	local focus = Instance.new("Part")
	focus.Name = "ThrowFocus"
	focus.Anchored = true
	focus.CanCollide = false
	focus.CanQuery = false
	focus.CanTouch = false
	focus.Transparency = 1
	focus.Size = Vector3.new(1, 1, 1)
	focus.Position = from
	focus.Parent = workspace
	focusParts[plr] = focus
	plr.ReplicationFocus = focus
	task.spawn(function()
		pcall(function() plr:RequestStreamAroundAsync(land, 5) end)
	end)
	task.spawn(function()
		local t0 = os.clock() + release
		while focusParts[plr] == focus and focus.Parent do
			local a = math.clamp((os.clock() - t0 + LEAD) / flight, 0, 1)
			a = 1 - (1 - a) ^ 2.5
			local pos = from:Lerp(land, a)
			focus.Position = pos
			plr:SetAttribute("FocusZ", pos.Z)
			task.wait(0.2)
		end
	end)
end

local function stopFocus(plr)
	local focus = focusParts[plr]
	focusParts[plr] = nil
	if focus then focus:Destroy() end
	local root = held[plr]
	held[plr] = nil
	if root and root.Parent then root.Anchored = false end
	if plr.Parent then
		plr.ReplicationFocus = nil
		plr:SetAttribute("FocusZ", nil)
	end
end

local function finish(plr, root, cf, keepFocus)
	state[plr] = nil
	plr:SetAttribute("PreloadZ", nil)
	plr:SetAttribute("ShotPathZ", nil)
	plr:SetAttribute("ShotReach", nil)
	plr:SetAttribute("Throwing", nil)
	if root and root.Parent and cf then root.CFrame = cf end
	local focus = focusParts[plr]
	local early = seenEarly[plr]
	seenEarly[plr] = nil
	if keepFocus and not early and focus and root and root.Parent then
		held[plr] = root
		task.delay(RESULT_HOLD, function()
			if focusParts[plr] == focus then stopFocus(plr) end
		end)
		return
	end
	stopFocus(plr)
	if root and root.Parent then root.Anchored = false end
end

local readyAt = {}
-- anti-cheat: when the player could start charging the next cast (every switch back to "aim")
local aimSince = setmetatable({}, { __mode = "k" })
local function charged(power)
	-- the bar fills as (1 - cos(pi * t / CHARGE_PERIOD)) / 2: least time a real charge needs to reach this power
	power = math.clamp(power, 0, 1)
	return math.acos(1 - 2 * power) / math.pi * FishCfg.CHARGE_PERIOD
end
local scoped = {}
local lastScope, scopeQueued = {}, {}

local function strengthOf(plr)
	return plr:GetAttribute("Speed") or 1
end

local zoneCache = {}
local function zoneInfo(n)
	if zoneCache[n] then return zoneCache[n] end
	local world = workspace:FindFirstChild("GameWorld")
	local zones = world and world:FindFirstChild("Zones")
	local top, bottom = Cfg.bounds(n)
	local info = { n = n, top = top, bottom = bottom, y = 0, cross = {}, name = (Cfg.ZONE_LIST and Cfg.ZONE_LIST[n] and Cfg.ZONE_LIST[n].name) or ("Zone " .. n) }
	for _, zf in ipairs(zones and zones:GetChildren() or {}) do
		if tonumber(zf.Name:match("^Zone(%d+)_")) == n then
			local c = zf:FindFirstChild("Crossings")
			for _, m in ipairs(c and c:GetChildren() or {}) do
				local z, y = m:GetAttribute("Z"), m:GetAttribute("GroundY")
				if z then table.insert(info.cross, z) end
				if y then info.y = y end
			end
		end
	end
	table.sort(info.cross, function(a, b) return a > b end)
	zoneCache[n] = info
	return info
end

local function maxRangeZ(plr)
	local n, f = zoneProgress(strengthOf(plr))
	local top, bottom = Cfg.bounds(n)
	return top - (0.35 + 0.65 * f) * (top - bottom), n
end

local function scopeFocus(plr, camZ)
	if state[plr] ~= "aim" then return end
	camZ = tonumber(camZ)
	if not camZ or camZ ~= camZ or math.abs(camZ) == math.huge then return end
	local left = (lastScope[plr] or 0) + 0.1 - os.clock()
	if left > 0 then
		if scopeQueued[plr] == nil then
			task.delay(left, function()
				local queued = scopeQueued[plr]
				scopeQueued[plr] = nil
				if queued and plr.Parent then scopeFocus(plr, queued) end
			end)
		end
		scopeQueued[plr] = camZ
		return
	end
	lastScope[plr] = os.clock()
	local maxZ, reach = maxRangeZ(plr)
	scoped[plr] = maxZ
	local z = math.clamp(camZ - 150, maxZ - 60, T.LINE_Z)
	local info = zoneInfo(1)
	for n = 1, reach do
		local top, bottom = Cfg.bounds(n)
		if z <= top and z > bottom then info = zoneInfo(n) end
	end
	if z < select(2, Cfg.bounds(reach)) then info = zoneInfo(reach) end
	local pos = Vector3.new(1500, info.y + 10, z)
	local focus = focusParts[plr]
	if not focus then
		focus = Instance.new("Part")
		focus.Name = "ScopeFocus"
		focus.Anchored, focus.CanCollide, focus.CanQuery, focus.CanTouch = true, false, false, false
		focus.Transparency = 1
		focus.Size = Vector3.new(1, 1, 1)
		focus.Parent = workspace
		focusParts[plr] = focus
	end
	focus.Position = pos
	plr.ReplicationFocus = focus
	plr:SetAttribute("FocusZ", pos.Z)
	task.spawn(function()
		pcall(function() plr:RequestStreamAroundAsync(pos, 5) end)
	end)
end

local function startAim(plr, root, hum)
	state[plr] = "aim"; aimSince[plr] = os.clock()
	plr:SetAttribute("Throwing", true)
	local y = T.CENTER.Y + hum.HipHeight + root.Size.Y / 2
	-- fish from wherever you stepped onto the dock: keep your X, only step up to the rail
	local standX = math.clamp(root.Position.X, DOCK.STAND_X[1], DOCK.STAND_X[2])
	spotX[plr] = standX
	local spot = Vector3.new(standX, y, T.CENTER.Z)
	local from = Vector3.new(root.Position.X, y, root.Position.Z)
	local walk = math.clamp((from - spot).Magnitude / T.WALK_SPEED, DOCK.MIN_WALK, T.WALK_MAX)
	local fromCF = CFrame.new(from) * root.CFrame.Rotation
	local toCF = CFrame.lookAt(spot, spot + Vector3.new(0, 0, -1))
	pcall(function() hum:UnequipTools() end)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	root.CFrame = fromCF
	readyAt[plr] = os.clock() + walk
	local reach = zoneProgress(strengthOf(plr))
	local zoneList = {}
	for n = 1, reach do
		local i = zoneInfo(n)
		zoneList[n] = { top = i.top, bottom = i.bottom, y = i.y, cross = i.cross, name = i.name }
	end
	local maxZ = maxRangeZ(plr)
	scoped[plr] = maxZ
	remote:FireClient(plr, "aim", { from = fromCF, to = toCF, walk = walk, reach = reach, zones = zoneList, maxZ = maxZ })
	plr:SetAttribute("PreloadZ", maxZ + 60)
	plr:SetAttribute("ShotReach", reach)
	task.spawn(function()
		local zy = zoneInfo(reach).y + 10
		for _, z in ipairs({ maxZ + 60, maxZ + 420 }) do
			if state[plr] ~= "aim" then break end
			pcall(function() plr:RequestStreamAroundAsync(Vector3.new(1500, zy, z), 8) end)
		end
	end)
	task.delay(walk, function()
		if state[plr] == "aim" and root.Parent then root.CFrame = toCF end
	end)
end

local function leave(plr)
	if state[plr] == "fish" or state[plr] == "bite" or state[plr] == "fight" then endCast(plr) end
	if state[plr] ~= "aim" then return end
	local root = parts(plr)
	local cf
	if root then
		local p = root.Position
		cf = CFrame.lookAt(Vector3.new(p.X, p.Y, T.LEAVE_Z), Vector3.new(p.X, p.Y, T.LEAVE_Z + 1))
	end
	finish(plr, root, cf)
	remote:FireClient(plr, "done")
end

local function throw(plr, hit)
	if state[plr] ~= "aim" or os.clock() < (readyAt[plr] or 0) then return end
	seenEarly[plr] = nil
	local root = parts(plr)
	if not root then return end
	state[plr] = "throw"
	plr:SetAttribute("Casts", (tonumber(plr:GetAttribute("Casts")) or 0) + 1)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))

	local food = Foods.byId(plr:GetAttribute("Food") or "")
	local z = hit.z
	if z ~= z then
		state[plr] = "aim"; aimSince[plr] = os.clock()
		return
	end
	local zone = hit.zone
	local landX = hit.x
	local land = hit.y and Vector3.new(landX, hit.y, z) or Vector3.new(landX, surfaceAt(landX, z) - 9.4, z)
	local from = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 2.5, 0)
	local dist = (land - from).Magnitude
	local bonus = food and tonumber(food.luck) or 1
	local set = ShotLuck.diceFor(plr:GetAttribute("Rod"))
	local faces, diceLuck
	if hit.pre then
		faces, diceLuck = hit.pre.faces, hit.pre.diceLuck -- rolled when the animal was hooked
	else
		faces, diceLuck = ShotLuck.roll(rng, set)
	end
	local pass = passLuck(plr)
	local lucky = hit.castLuck or 1
	-- dice luck decides size and mutation; the bait already decided which animal it is (see hook)
	local rodId = plr:GetAttribute("Rod")
	local rodMult = ShotLuck.rodLuck(rodId) -- paid rods (VIP, Phoenix) multiply the dice
	local raw = diceLuck * pass * lucky * rodMult
	local luck = ShotLuck.zoneLuck(raw, zone)
	local rodDef = Rods and Rods.byId(rodId)
	local shot = { dice = set, faces = faces, diceLuck = diceLuck, ammo = 1, pass = pass, lucky = lucky, castGrade = hit.castGrade, raw = raw, eff = luck,
		rod = rodMult, rodName = rodDef and rodDef.name or nil }
	local nMults = (pass > 1.001 and 1 or 0) + (lucky > 1.001 and 1 or 0) + (rodMult > 1.001 and 1 or 0)
	local release = ShotLuck.releaseFor(#set, nMults)
	plr:SetAttribute("ShotPathZ", land.Z)
	local flight = math.clamp(T.SHOT_FLIGHT_BASE + dist * T.SHOT_FLIGHT_PER_STUD, T.SHOT_FLIGHT_MIN, T.SHOT_FLIGHT_MAX)
	local tier, species = hit.tier, hit.species
	local pre = hit.pre
	local secret, speciesChance = false, nil
	if hit.fishing then
		flight = FISH.CATCH_FLIGHT
		if pre and pre.species then
			tier, species = pre.tier, pre.species -- the one that was fought
			secret, speciesChance = pre.secret == true, pre.chance
		else
			tier, species, secret, speciesChance = CatchRolls.rollSpecies(rng, zone, speciesByTier(zone), bonus * pass)
		end
		if not species then
			state[plr] = "aim"; aimSince[plr] = os.clock()
			remote:FireClient(plr, "escaped")
			return
		end
	end
	if not speciesChance or speciesChance <= 0 then
		local byTier = speciesByTier(zone)
		local n = byTier[tier] and #byTier[tier] or 1
		speciesChance = (CatchRolls.tierChances(byTier, bonus * pass)[tier] or 1) / math.max(1, n)
	end
	local size, sizeChance, mutation, mutChance
	if pre and pre.first then
		-- a new player's very first catch: picked to impress (see CatchRolls.firstCatch)
		size, mutation = pre.first.size, pre.first.mutation
		sizeChance = CatchRolls.sizeWeights(1)[size - CatchRolls.SIZE_FROM + 1] / 100
		local m = Mutations.byId(mutation)
		mutChance = m and 1 / m.chance or 1
	else
		size, sizeChance = CatchRolls.rollSize(rng, luck)
		mutation, mutChance = CatchRolls.rollMutation(rng, luck)
	end
	local chance = math.max(1, math.floor(1 / math.max(speciesChance * sizeChance * mutChance, 1e-12) + 0.5))

	local epic = secret or (pre and pre.first ~= nil) or T.isEpic(tier, mutation, chance)
	local rank = 0
	for i, m in ipairs(Mutations.LIST) do
		if m.id == mutation then rank = i end
	end

	startFocus(plr, hit.fishing and land or from, land, flight, release)
	if hit.id then Walkers.remove(hit.id, "shot", release + flight + 3) end
	remote:FireClient(plr, "throw", {
		fishing = hit.fishing == true,
		walker = hit.id,
		food = food and food.id or "", trail = plr:GetAttribute("Trail") or "",
		from = from, land = land, flight = flight,
		zone = zone, tier = tier, size = size, species = species,
		chance = chance, release = release,
		mutation = mutation, shot = shot,
	})

	local token = {}
	local function complete()
		local p = pending[plr]
		if not p or p.token ~= token then return end
		pending[plr] = nil
		local function tryGrant()
			if not (plr.Parent and _G.Animals and _G.Animals.grant) or plr:GetAttribute("ProfileCommitBusy") then return false end
			local opts = { species = species, mutation = mutation }
			if secret then
				-- secrets pay a lot more than a legendary (kept as income luck, like the special eggs)
				local mutLuck = Mutations.luckOf(mutation) or 0
				opts.luck = ((1 + CatchRolls.SECRET_BONUS / 100) * (1 + mutLuck / 100) - 1) * 100
			end
			local ok, tool = pcall(_G.Animals.grant, plr, zone, tier, size, opts)
			return ok and tool ~= nil
		end
		local function markSeen()
			local P = _G.Profile
			if P then P.set(plr, "Caught", (P.value(plr, "stats", "Caught") or 0) + 1) end
			local prof = P and P.get(plr)
			if prof and not prof.FirstCatchDone then prof.FirstCatchDone = true end
			-- badges (BadgeService) and the server-wide shout for the big ones
			local B = _G.Badges
			if B and B.award then
				pcall(B.award, plr, "FirstCatch")
				if size >= #Cfg.SIZES then pcall(B.award, plr, "Giant") end
				if mutation == "Golden" then pcall(B.award, plr, "Golden") end
				if secret then pcall(B.award, plr, "Secret") end
			end
			local loud = secret or mutation == "Golden" or (size >= #Cfg.SIZES and tier >= 4)
			if loud then
				local mut = Mutations.byId(mutation)
				announceRemote:FireAllClients({
					player = plr.DisplayName, secret = secret == true,
					text = ("%s%s %s"):format(mut and (mut.name .. " ") or "", Cfg.SIZES[size].name, tostring(species)),
					zone = Cfg.NAMES[zone] or ("Zone " .. zone),
				})
			end
		end
		-- Auto Sell: sold on the spot if the player's rules say so (never secrets or the first catch)
		local function autoSell()
			if secret or (pre and pre.first) or not (_G.AutoSell and _G.AutoSell.shouldSell(plr, tier, size, mutation)) then
				return false
			end
			local P = _G.Profile
			if not P then return false end
			local Sell = require(RS:WaitForChild("SellConfig"))
			local price = Sell.price(zone, tier, size, Mutations.luckOf(mutation))
			P.set(plr, "Coins", (P.value(plr, "wallet", "Coins") or 0) + price)
			-- the index still counts it
			local list = {}
			for _, names in pairs(speciesByTier(zone)) do
				for _, n in ipairs(names) do table.insert(list, n) end
			end
			table.sort(list)
			local slot = table.find(list, species)
			if slot and _G.PetIndex and _G.PetIndex.discover then pcall(_G.PetIndex.discover, plr, zone, slot) end
			local mut = Mutations.byId(mutation)
			_G.AutoSell.notify(plr, ("Auto sold %s%s %s for %s"):format(mut and (mut.name .. " ") or "", Cfg.SIZES[size].name,
				tostring(species), Cfg.fmtMoney(price)))
			return true
		end
		if autoSell() then
			markSeen()
		elseif tryGrant() then
			markSeen()
		else
			task.spawn(function()
				while plr.Parent do
					task.wait(1)
					if tryGrant() then
						markSeen()
						return
					end
				end
				warn("[Throw] grant failed for " .. plr.Name)
			end)
		end
		local best = plr:GetAttribute("BestThrowZone") or 0
		if zone > best then plr:SetAttribute("BestThrowZone", zone) end
		finish(plr, root, root.Parent and plotEntrance(plr) or nil, true)
		if plr.Parent then remote:FireClient(plr, "done") end
	end
	pending[plr] = { token = token, complete = complete, landAt = os.clock() + release + flight }
	task.delay(release + flight + T.afterLanding(size, epic, rank) + 120, complete)
end

local function shoot(plr, id, hitPos, t)
	local function fail(why)
		remote:FireClient(plr, "shootFail", why)
	end
	if state[plr] ~= "aim" or os.clock() < (readyAt[plr] or 0) then return fail("gone") end
	id = tonumber(id)
	if not id or typeof(hitPos) ~= "Vector3" or hitPos.Magnitude ~= hitPos.Magnitude or hitPos.Magnitude > 1e6 then return fail("miss") end
	local now = workspace:GetServerTimeNow()
	t = tonumber(t) or now
	if t ~= t then t = now end
	t = math.clamp(t, now - SCOPE.ShotAge, now)
	local pos, w = Walkers.positionAt(id, t)
	if not pos then return fail("gone") end
	if w.zone > zoneProgress(strengthOf(plr)) then return fail("zone") end
	if pos.Z < (scoped[plr] or T.LINE_Z) - 6 then return fail("range") end
	if pos.X < SCOPE.OutX[1] or pos.X > SCOPE.OutX[2] then return fail("tunnel") end
	local flat = Vector3.new(pos.X - hitPos.X, 0, pos.Z - hitPos.Z)
	if flat.Magnitude > SCOPE.HitRange then return fail("miss") end
	throw(plr, { id = id, zone = w.zone, species = w.species, tier = w.rarity, x = pos.X, z = pos.Z })
end

-- ===== fishing =====
local casting = {}

local function zoneFolder(n)
	local world = workspace:FindFirstChild("GameWorld")
	local zones = world and world:FindFirstChild("Zones")
	for _, zf in ipairs(zones and zones:GetChildren() or {}) do
		if tonumber(zf.Name:match("^Zone(%d+)_")) == n then return zf end
	end
	return nil
end

local function waterY(n)
	local f = zoneFolder(n)
	local y = f and (f:GetAttribute("SurfaceY") or f:GetAttribute("WaterY"))
	return tonumber(y) or (zoneInfo(n).y - 1)
end

rollCatch = function(zone, luck)
	local lib = workspace:FindFirstChild("AnimalLibrary")
	local folder = lib and lib:FindFirstChild("Zone" .. zone)
	local byTier = {}
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local t = Rarity[m.Name] or 1
		byTier[t] = byTier[t] or {}
		table.insert(byTier[t], m.Name)
	end
	local wc = require(RS:WaitForChild("Shared"):WaitForChild("WalkerConfig"))
	local list = {}
	local maxT = 1
	for t in pairs(byTier) do maxT = math.max(maxT, t) end
	luck = math.max(1, tonumber(luck) or 1)
	for t, names in pairs(byTier) do
		local w = (wc.RarityWeight[t] or 1) * luck ^ (FISH.TIER_LUCK * (t - 1) / math.max(1, maxT - 1))
		table.insert(list, { weight = w, tier = t })
	end
	if #list == 0 then return nil, nil end
	table.sort(list, function(a, b) return a.tier < b.tier end)
	local pick = Cfg.pickWeighted(list, rng)
	local names = byTier[pick.tier]
	return pick.tier, names[rng:NextInteger(1, #names)]
end

local function holdFocus(plr, pos)
	if focusParts[plr] then focusParts[plr]:Destroy() end
	local focus = Instance.new("Part")
	focus.Name = "CastFocus"
	focus.Anchored, focus.CanCollide, focus.CanQuery, focus.CanTouch = true, false, false, false
	focus.Transparency = 1
	focus.Size = Vector3.new(1, 1, 1)
	focus.Parent = workspace
	focusParts[plr] = focus
	focus.Position = pos
	plr.ReplicationFocus = focus
	plr:SetAttribute("FocusZ", pos.Z)
	task.spawn(function()
		pcall(function() plr:RequestStreamAroundAsync(pos, 5) end)
	end)
end

endCast = function(plr, why)
	casting[plr] = nil
	if state[plr] == "fish" or state[plr] == "bite" or state[plr] == "fight" then state[plr] = "aim"; aimSince[plr] = os.clock() end
	local f = focusParts[plr]
	if f and f.Name == "CastFocus" then
		focusParts[plr] = nil
		f:Destroy()
		if plr.Parent then
			plr.ReplicationFocus = nil
			plr:SetAttribute("FocusZ", nil)
		end
	end
	if why and plr.Parent then remote:FireClient(plr, why) end
end

local function rodIndex(plr)
	local id = plr:GetAttribute("Rod")
	for i, r in ipairs(Rods.LIST) do
		if r.id == id then return i end
	end
	return 1
end

local function cast(plr, power)
	if state[plr] ~= "aim" or os.clock() < (readyAt[plr] or 0) then return end
	power = tonumber(power)
	if not power or power ~= power then return end
	power = math.clamp(power, 0, 1)
	-- anti-cheat: you can't release a charge before the bar could physically get there
	local waited = os.clock() - math.max(aimSince[plr] or 0, readyAt[plr] or 0)
	if waited < charged(power) * 0.8 then
		local k = math.clamp(waited / math.max(0.01, FishCfg.CHARGE_PERIOD), 0, 1)
		power = math.min(power, (1 - math.cos(k * math.pi)) / 2)
	end
	local root = parts(plr)
	if not root then return end
	local maxZ, reach = maxRangeZ(plr)
	local nearZ = T.LINE_Z - FishCfg.CAST_MIN_DIST
	local z = nearZ + (math.min(maxZ, nearZ) - nearZ) * power
	local zone = math.clamp(Cfg.zoneAt(z) or 1, 1, reach)
	-- the bobber lands in front of where you stand (kept inside the open water)
	local baseX = spotX[plr] or T.CENTER.X
	local landX = math.clamp(baseX + rng:NextNumber(-FishCfg.CAST_X_SPREAD, FishCfg.CAST_X_SPREAD) * 0.5, DOCK.LAND_X[1], DOCK.LAND_X[2])
	local land = Vector3.new(landX, waterY(zone), z)
	local grade = FishCfg.zoneFor(power)
	local token = {}
	-- timing: flight, quiet wait, 1-5 nibbles, then the bite
	local flight = math.clamp(FishCfg.CAST_FLIGHT_MIN + (root.Position - land).Magnitude * FishCfg.CAST_FLIGHT_PER_STUD, FishCfg.CAST_FLIGHT_MIN, FishCfg.CAST_FLIGHT_MAX)
	local bait = Foods.byId(plr:GetAttribute("Food") or "")
	local quick = math.sqrt(math.max(1, bait and tonumber(bait.luck) or 1))
	local waitFor = rng:NextNumber(FishCfg.BITE_DELAY[1], FishCfg.BITE_DELAY[2]) / quick
	local nibbles = {}
	local tNib = waitFor
	for i = 1, rng:NextInteger(FishCfg.NIBBLE_COUNT[1], FishCfg.NIBBLE_COUNT[2]) do
		table.insert(nibbles, tNib)
		tNib += rng:NextNumber(FishCfg.NIBBLE_GAP[1], FishCfg.NIBBLE_GAP[2])
	end
	local biteAfter = tNib -- seconds after landing
	state[plr] = "fish"
	casting[plr] = { land = land, zone = zone, token = token, grade = grade, power = power }
	holdFocus(plr, land)
	remote:FireClient(plr, "cast", {
		land = land, zone = zone, flight = flight, power = power,
		grade = grade.name, nibbles = nibbles, bite = biteAfter,
	})
	task.delay(FishCfg.SWING_RELEASE_DELAY + flight + biteAfter, function()
		local c = casting[plr]
		if not c or c.token ~= token or state[plr] ~= "fish" then return end
		state[plr] = "bite"
		c.biteAt = os.clock()
		remote:FireClient(plr, "bite", { window = FishCfg.BITE_REACT_WINDOW })
		task.delay(FishCfg.BITE_REACT_WINDOW + FishCfg.LATENCY, function()
			local c2 = casting[plr]
			if c2 and c2.token == token and state[plr] == "bite" then
				casting[plr] = nil
				state[plr] = "aim"; aimSince[plr] = os.clock()
				remote:FireClient(plr, "escaped")
			end
		end)
	end)
end

-- click while the bobber floats = reel the line back in
local function reelIn(plr)
	local c = casting[plr]
	if c and state[plr] == "fish" then
		casting[plr] = nil
		state[plr] = "aim"; aimSince[plr] = os.clock()
		remote:FireClient(plr, "reeled")
	end
end

-- click on the "!" = hook it, the A/D fight starts
local function hook(plr)
	local c = casting[plr]
	if not c or state[plr] ~= "bite" then return end
	if os.clock() - (c.biteAt or 0) < 0.1 then return end -- anti-cheat: faster than a human can react
	state[plr] = "fight"
	-- the animal on the hook is decided now (same dice and luck the catch used to roll after the fight),
	-- so the fight can be as long as its rarity: rarer animal = more hits
	local set = ShotLuck.diceFor(plr:GetAttribute("Rod"))
	local faces, diceLuck = ShotLuck.roll(rng, set)
	local food = Foods.byId(plr:GetAttribute("Food") or "")
	local bonus = food and tonumber(food.luck) or 1
	local pass = passLuck(plr)
	local lucky = c.grade and c.grade.luck or 1
	-- WHICH animal comes is the bait's job (and the secret's tiny chance); the dice only make it bigger/shinier
	local byTier = speciesByTier(c.zone)
	local tier, species, secret, chance = CatchRolls.rollSpecies(rng, c.zone, byTier, bonus * pass)
	local first
	local P = _G.Profile
	local prof = P and P.get(plr)
	if prof and not prof.FirstCatchDone and (P.value(plr, "stats", "Caught") or 0) == 0 then
		local ft, fs, fm = CatchRolls.firstCatch(rng)
		while ft > 1 and not (byTier[ft] and #byTier[ft] > 0) do ft -= 1 end
		if byTier[ft] and #byTier[ft] > 0 then
			tier, species, secret = ft, byTier[ft][rng:NextInteger(1, #byTier[ft])], false
			chance = CatchRolls.tierChances(byTier, 1)[ft] / #byTier[ft]
			first = { size = fs, mutation = fm }
		end
	end
	c.pre = { faces = faces, diceLuck = diceLuck, tier = tier, species = species, secret = secret, chance = chance, first = first }
	-- the first catch is a short, easy fight so a new player doesn't lose it
	local fightTier = species and (first and 1 or tier) or nil
	local mg = FishCfg.minigameFor(c.zone, Cfg.ZONES, rodIndex(plr), fightTier)
	c.fightAt = os.clock()
	c.keys = mg.keys
	c.window = mg.window
	local token = c.token
	remote:FireClient(plr, "hooked", { keys = mg.keys, window = mg.window, zone = c.zone })
	-- safety: a fight can't last forever
	task.delay(mg.keys * (mg.window + 1) * 3 + 10, function()
		local c2 = casting[plr]
		if c2 and c2.token == token and state[plr] == "fight" then
			casting[plr] = nil
			state[plr] = "aim"; aimSince[plr] = os.clock()
			remote:FireClient(plr, "snapped")
		end
	end)
end

local function landed(plr, ok)
	local c = casting[plr]
	if not c or state[plr] ~= "fight" then return end
	casting[plr] = nil
	state[plr] = "aim"; aimSince[plr] = os.clock()
	local took = os.clock() - (c.fightAt or os.clock())
	local minTime = math.max((c.keys or 5) / FishCfg.MINIGAME_PERFECT_MULT * FishCfg.MINIGAME_MIN_KEY_TIME,
		(c.keys or 5) * (FishCfg.MINIGAME_KEY_GAP or 0.3) * 0.9) -- anti-cheat: a real fight can't be quicker
	if ok ~= true or took < minTime then
		remote:FireClient(plr, "snapped")
		return
	end
	readyAt[plr] = 0
	throw(plr, {
		zone = c.zone, x = c.land.X, z = c.land.Z, y = c.land.Y, fishing = true,
		castLuck = c.grade and c.grade.luck or 1, castGrade = c.grade and c.grade.name or nil, pre = c.pre,
	})
end

-- anti-cheat: at most ~15 fishing messages per second per player, the rest is dropped
local budget = setmetatable({}, { __mode = "k" })
local function allowed(plr)
	local now = os.clock()
	local b = budget[plr]
	if not b or now - b.t0 >= 1 then
		b = { t0 = now, n = 0 }
		budget[plr] = b
	end
	b.n += 1
	if b.n == 40 then warn(("[Throw] %s is flooding the fishing remote"):format(plr.Name)) end
	return b.n <= 15
end

remote.OnServerEvent:Connect(function(plr, action, power, a2, a3)
	if not allowed(plr) then return end
	if action == "shoot" then
		shoot(plr, power, a2, a3)
	elseif action == "cast" then
		cast(plr, power)
	elseif action == "reelin" then
		reelIn(plr)
	elseif action == "hook" then
		hook(plr)
	elseif action == "landed" then
		landed(plr, power)
	elseif action == "scope" then
		scopeFocus(plr, power)
	elseif action == "leave" then
		leave(plr)
	elseif action == "abort" then
		local p = pending[plr]
		if p and not p.aborting then
			p.aborting = true
			task.delay(math.max(0, (p.landAt or 0) - os.clock()), p.complete)
		end
	elseif action == "shown" then
		local p = pending[plr]
		if p and os.clock() >= (p.landAt or 0) + 2 then task.spawn(p.complete) end
	elseif action == "seen" then
		if state[plr] or pending[plr] then
			seenEarly[plr] = true
		else
			stopFocus(plr)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.15)
		for _, plr in ipairs(Players:GetPlayers()) do
			if not state[plr] and not pending[plr] and plr:GetAttribute("OnTreadmill") ~= true and _G.Profile and _G.Profile.get(plr) then
				local root, hum = parts(plr)
				if root and T.inStrip(root.Position) then startAim(plr, root, hum) end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	casting[plr] = nil
	seenEarly[plr] = nil
	local p = pending[plr]
	if p and p.complete then pcall(p.complete) end
	state[plr] = nil
	pending[plr] = nil
	readyAt[plr] = nil
	scoped[plr] = nil
	lastScope[plr] = nil
	scopeQueued[plr] = nil
	spotX[plr] = nil
	stopFocus(plr)
end)
local function hookCharacter(plr)
	plr.CharacterAdded:Connect(function()
		casting[plr] = nil
		if state[plr] and not pending[plr] then
			finish(plr, nil, nil)
			readyAt[plr], scoped[plr] = nil, nil
			if plr.Parent then remote:FireClient(plr, "done") end
		end
	end)
end
Players.PlayerAdded:Connect(hookCharacter)
for _, plr in ipairs(Players:GetPlayers()) do hookCharacter(plr) end
