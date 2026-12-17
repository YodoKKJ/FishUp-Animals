local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local plr = game:GetService("Players").LocalPlayer

local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("WalkerConfig"))
local Path = require(RS:WaitForChild("Shared"):WaitForChild("WalkerPath"))
local remote = RS:WaitForChild("Remotes"):WaitForChild("Walkers")

local BUILD_PER_FRAME = 3
local FLY_BUILD_PER_FRAME = 1
local FLY_RADIUS = 350
local KEEP_EXTRA = 150
local FAR_UPDATE = 500

local holder = Instance.new("Folder")
holder.Name = "Walkers"
holder.Parent = workspace

local walkers = {}
local templates = {}
local budget, frameNo, flying, zooming = 0, 0, false, false

local function freeze(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
end

local function addGlow(m, tier)
	local colour = Cfg.Glow[tier]
	if not colour then return end
	local root = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if not root then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = "RarityGlow"
	e.Color = ColorSequence.new(colour)
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Rate = tier >= 4 and 14 or 7
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = root
end

local function templateFor(w)
	local key = w.zone .. "|" .. w.species .. "|" .. w.rarity
	local tp = templates[key]
	if tp then return tp end
	local lib = RS:FindFirstChild("AnimalLibrary") or workspace:FindFirstChild("AnimalLibrary")
	local folder = lib and lib:FindFirstChild("Zone" .. w.zone)
	local src = folder and folder:FindFirstChild(w.species)
	if not src then return nil end
	local m = src:Clone()
	local _, size = m:GetBoundingBox()
	local scale = Cfg.Scale[w.rarity] or Cfg.Scale[1]
	scale = math.min(scale, Cfg.MaxWidth / math.max(size.X, 0.1), Cfg.MaxHeight / math.max(size.Y, 0.1))
	m:ScaleTo(m:GetScale() * scale)
	freeze(m)
	local cf, s = m:GetBoundingBox()
	addGlow(m, w.rarity)
	m:SetAttribute("Rarity", w.rarity)
	tp = { model = m, lift = m:GetPivot().Position.Y - (cf.Position.Y - s.Y / 2) }
	templates[key] = tp
	return tp
end

local function buildModel(w)
	local tp = templateFor(w)
	if not tp then return nil end
	local m = tp.model:Clone()
	w.lift = tp.lift
	m.Name = "Walker_" .. w.id
	m.Parent = holder
	return m
end

local function drop(id)
	local w = walkers[id]
	if not w then return end
	if w.model then w.model:Destroy() end
	walkers[id] = nil
end

local function add(data)
	local w = {
		id = data[1], zone = data[2], species = data[3], rarity = data[4],
		z = data[5], y = data[6], dir = data[7], seed = data[8], start = data[9], zTo = data[10] or data[5],
	}
	if walkers[w.id] then return end
	w.route = Path.route(w.dir, w.z, w.zTo, Cfg)
	w.plan = Path.build(w.seed, w.rarity, w.route.length, Cfg)
	walkers[w.id] = w
end

remote.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "spawn" then
		add(a)
	elseif kind == "list" then
		for _, data in ipairs(a or {}) do add(data) end
	elseif kind == "remove" then
		local w = walkers[a]
		if b == "shot" and w and w.model then
			w.shotAt = os.clock()
			w.shotUntil = os.clock() + math.clamp(tonumber(c) or 2, 0.5, 15)
			w.shotCF = w.model:GetPivot()
		else
			drop(a)
		end
	end
end)
remote:FireServer("sync")

local warned = false
local shotTarget = nil
local function step(id, w, now, camPos, dt)
	if shotTarget and id ~= shotTarget then
		if w.model then
			w.model:Destroy()
			w.model = nil
		end
		return
	end
	local t = now - w.start
	if w.shotUntil then
		if os.clock() > w.shotUntil or not (w.model and w.model.Parent) then
			drop(id)
		else
			local k = math.clamp((os.clock() - w.shotAt) / 0.35, 0, 1)
			local f = math.sin(k * math.pi)
			w.model:PivotTo(w.shotCF * CFrame.new(0, 0.6 * f, 0) * CFrame.Angles(math.rad(-10) * f, 0, 0))
		end
		return
	end
	if t > w.plan.duration + 0.3 then
		drop(id)
		return
	end
	local mz = (w.z + w.zTo) / 2
	local dist = (Vector3.new(1500, w.y, mz) - camPos).Magnitude
	if not w.model then
		local limit = flying and FLY_RADIUS or Cfg.RenderDistance
		if dist < limit and budget > 0 and os.clock() >= (w.retryAt or 0) then
			budget -= 1
			w.model = buildModel(w)
			if not w.model then w.retryAt = os.clock() + 1 end
		end
	elseif not zooming and dist > Cfg.RenderDistance + KEEP_EXTRA then
		w.model:Destroy()
		w.model = nil
	end
	if not w.model then return end
	if dist > FAR_UPDATE then
		if (frameNo + w.id) % 3 ~= 0 then return end
		dt *= 3
	end
	local d, hy, side, yaw, kind = Path.sample(w.plan, math.max(t, 0))
	local x, z, head = Path.at(w.route, d)
	local pos = Vector3.new(x, w.y + w.lift + hy, z + side)
	local d2 = math.min(d + 1.5, w.route.length)
	local _, _, side2 = Path.sample(w.plan, math.max(t, 0) + 0.15)
	local x2, z2 = Path.at(w.route, d2)
	local ahead = Vector3.new(x2, 0, z2 + side2) - Vector3.new(pos.X, 0, pos.Z)
	if ahead.Magnitude < 0.05 then ahead = head end
	local want = CFrame.lookAt(Vector3.zero, ahead.Unit)
	w.rot = w.rot and w.rot:Lerp(want, math.min(1, dt * 8)) or want
	local tilt = 0
	if kind == "hop" or kind == "spin" then tilt = math.rad(12) * (hy > 0 and 1 or 0) end
	local roll = (kind == "walk" or kind == "sprint") and math.rad(4) * math.sin(t * 9) or 0
	if kind == "pause" then
		yaw = math.rad(25) * math.sin(t * 3)
	end
	w.model:PivotTo(CFrame.new(pos) * w.rot * CFrame.Angles(tilt, yaw, roll))
end

RunService.RenderStepped:Connect(function(dt)
	local stopAt = plr:GetAttribute("TimeStop")
	local now = type(stopAt) == "number" and stopAt or workspace:GetServerTimeNow()
	local camPos = workspace.CurrentCamera.CFrame.Position
	shotTarget = plr:GetAttribute("ShotTarget")
	flying = plr:GetAttribute("ScopeFlying") == true
	budget = flying and FLY_BUILD_PER_FRAME or BUILD_PER_FRAME
	local flyZ = flying and plr:GetAttribute("ScopeFlyZ")
	zooming = type(flyZ) == "number"
	if zooming then camPos = Vector3.new(1500, camPos.Y, flyZ) end
	frameNo += 1
	for id, w in pairs(walkers) do
		local ok, err = pcall(step, id, w, now, camPos, dt)
		if not ok then
			if not warned then
				warned = true
				warn("[WalkerClient] " .. tostring(err))
			end
			drop(id)
		end
	end
end)
