-- Client-side "rig" for fishing: the effort pose layered on top of whatever the
-- character plays (windup / lunge / strain / yank) and the held rod's tilt + bend spring.
-- FishClient writes the targets, ThrowClient reads the rod values when it places the rod.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local PoseTrack = require(script.Parent:WaitForChild("PoseTrack"))
local Cfg = require(RS:WaitForChild("FishingConfig"))

local M = {}
local plr = Players.LocalPlayer

-- ===== rod =====
-- tilt: degrees added to the rod angle in the hand (tweened through a NumberValue)
local tiltValue = Instance.new("NumberValue")
tiltValue.Value = Cfg.ROD_TILT_DEG
M.rod = {
	load = Cfg.ROD_REST_LOAD, -- target bend while nothing happens
	tremble = 0, -- 0..1 shaking while fighting
	kick = 0, -- decaying extra bend (bite, yanks)
	bend = 0, -- current bend in degrees (spring output)
	vel = 0,
}

local tiltTween
function M.tiltTo(deg: number, time: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	if tiltTween then tiltTween:Cancel() end
	tiltTween = TweenService:Create(tiltValue, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), { Value = deg })
	tiltTween:Play()
	return tiltTween
end
-- quick "go there, then come back with overshoot"
function M.tiltFlick(deg: number, outTime: number, backTime: number)
	local tw = M.tiltTo(Cfg.ROD_TILT_DEG + deg, outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local mine = tw
	tw.Completed:Once(function()
		if tiltTween == mine then M.tiltTo(Cfg.ROD_TILT_DEG, backTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end
	end)
end
function M.setTilt(deg: number)
	if tiltTween then tiltTween:Cancel() tiltTween = nil end
	tiltValue.Value = deg
end
function M.tilt(): number
	return tiltValue.Value
end
function M.kick(amount: number)
	M.rod.kick += amount
end
function M.setLoad(load: number, tremble: number?)
	M.rod.load = load
	M.rod.tremble = tremble or 0
end

-- spring step, called by ThrowClient every frame with the rod's swing speed (deg/s)
local SUB = 1 / 120
local acc = 0
function M.stepBend(dt: number, swingSpeed: number)
	local r = M.rod
	r.kick *= math.exp(-6 * dt)
	local now = os.clock()
	local target = r.load + r.kick - swingSpeed * Cfg.ROD_BEND_INERTIA
	if r.tremble > 0 then target += math.sin(now * 32) * 5 * r.tremble end
	acc += math.min(dt, 0.1)
	while acc >= SUB do
		acc -= SUB
		local a = Cfg.ROD_BEND_STIFFNESS * (target - r.bend) - Cfg.ROD_BEND_DAMPING * r.vel
		r.vel += a * SUB
		r.bend += r.vel * SUB
	end
	r.bend = math.clamp(r.bend, -Cfg.ROD_BEND_MAX * 0.4, Cfg.ROD_BEND_MAX)
	return r.bend
end
function M.resetRod()
	M.rod.load, M.rod.tremble, M.rod.kick = Cfg.ROD_REST_LOAD, 0, 0
	if tiltTween then tiltTween:Cancel() tiltTween = nil end
	tiltValue.Value = Cfg.ROD_TILT_DEG
end

-- ===== effort pose =====
-- three layers 0..1 (smoothed toward their targets) + a decaying yank impulse
local layer = { windup = 0, lunge = 0, strain = 0 }
local want = { windup = 0, lunge = 0, strain = 0 }
local SPEED = { windup = 10, lunge = 22, strain = 7 }
local yankV = 0
function M.set(name: string, value: number)
	want[name] = value
end
function M.lunge()
	layer.lunge = 0
	want.lunge = 1
	task.delay(0.16, function() want.lunge = 0 end)
end
function M.yank(force: number)
	yankV = math.max(yankV, force)
end
function M.clearPose()
	for k in pairs(want) do want[k] = 0 end
end

local function r(x, y, z) return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
-- signs (R15): +X on an arm = raise forward, +X on the waist = lean BACK, +Y on the waist = turn left
local function deltas(t: number)
	local w, l, s, y = layer.windup, layer.lunge, layer.strain, yankV
	local shake = s > 0.01 and math.sin(t * 31) * 2.2 * s or 0
	local d = {}
	d.Root = CFrame.new(0, -0.32 * w - 0.28 * s, 0)
	d.UpperTorso = r(8 * w - 16 * l + 16 * s + 14 * y + shake, -24 * w + 14 * l + 6 * s, 0)
	d.Head = r(-6 * w + 8 * l - 8 * s, 10 * w - 6 * l, 0)
	d.RightUpperArm = r(110 * w - 18 * l + 55 * s + 40 * y + shake, 0, -8 * w)
	d.RightLowerArm = r(-45 * w - 30 * l + 5 * s, 0, 0)
	d.LeftUpperArm = r(55 * w + 10 * l + 48 * s + 20 * y, 0, 12 * w)
	d.LeftLowerArm = r(-10 * w + 10 * s, 0, 0)
	d.RightUpperLeg = r(22 * w + 6 * l + 24 * s, 0, 0)
	d.LeftUpperLeg = r(22 * w - 14 * l + 24 * s, 0, 0)
	d.RightLowerLeg = r(-40 * w - 8 * l - 40 * s, 0, 0)
	d.LeftLowerLeg = r(-40 * w - 40 * s, 0, 0)
	d.RightFoot = r(18 * w + 16 * s, 0, 0)
	d.LeftFoot = r(18 * w + 16 * s, 0, 0)
	return d
end

local wrote, baseOf = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local joints, jointsOf
local function getJoints(ch)
	if jointsOf ~= ch then
		joints, jointsOf = {}, ch
		for _, m in ipairs(ch:GetDescendants()) do
			if m:IsA("Motor6D") and m.Part1 then joints[m.Part1.Name == "LowerTorso" and "Root" or m.Part1.Name] = m end
		end
	end
	return joints
end

local function active()
	if yankV > 0.01 then return true end
	for k, v in pairs(layer) do
		if v > 0.005 or want[k] > 0 then return true end
	end
	return false
end

table.insert(PoseTrack.post, function(dt)
	for k, v in pairs(layer) do
		layer[k] = v + (want[k] - v) * (1 - math.exp(-SPEED[k] * dt))
	end
	yankV *= math.exp(-7 * dt)
	if not active() then
		for m, w in pairs(wrote) do
			if m.Parent and m.Transform == w then m.Transform = baseOf[m] end
			wrote[m] = nil
		end
		return
	end
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local js = getJoints(ch)
	for name, cf in pairs(deltas(os.clock())) do
		local m = js[name]
		if m and m.Parent then
			-- if nothing reset the joint since last frame, start from the clean base again
			local base = m.Transform
			if wrote[m] and base == wrote[m] then base = baseOf[m] end
			baseOf[m] = base
			local out = base * cf
			m.Transform = out
			wrote[m] = out
		end
	end
end)

return M
