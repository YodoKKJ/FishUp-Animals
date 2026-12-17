local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local M = {}
local playing = {}
-- functions run after every clip has written its joints this frame (used by EffortPose)
M.post = {}

local STYLE = {
	[Enum.PoseEasingStyle.Linear] = Enum.EasingStyle.Linear,
	[Enum.PoseEasingStyle.Cubic] = Enum.EasingStyle.Cubic,
	[Enum.PoseEasingStyle.Elastic] = Enum.EasingStyle.Elastic,
	[Enum.PoseEasingStyle.Bounce] = Enum.EasingStyle.Bounce,
}
local DIR = {
	[Enum.PoseEasingDirection.In] = Enum.EasingDirection.Out,
	[Enum.PoseEasingDirection.Out] = Enum.EasingDirection.In,
	[Enum.PoseEasingDirection.InOut] = Enum.EasingDirection.InOut,
}

function M.compile(sequence)
	local keyframes = sequence:GetKeyframes()
	table.sort(keyframes, function(a, b) return a.Time < b.Time end)
	local joints = {}
	local function walk(pose, time)
		for _, sub in ipairs(pose:GetSubPoses()) do
			local list = joints[sub.Name]
			if not list then
				list = {}
				joints[sub.Name] = list
			end
			table.insert(list, {
				t = time,
				cf = sub.CFrame,
				style = STYLE[sub.EasingStyle] or Enum.EasingStyle.Linear,
				dir = DIR[sub.EasingDirection] or Enum.EasingDirection.InOut,
				constant = sub.EasingStyle == Enum.PoseEasingStyle.Constant,
			})
			walk(sub, time)
		end
	end
	for _, k in ipairs(keyframes) do
		for _, root in ipairs(k:GetPoses()) do walk(root, k.Time) end
	end
	local last = keyframes[#keyframes]
	return { joints = joints, length = last and last.Time or 0, looped = sequence.Loop }
end

local function sample(list, t)
	local n = #list
	if t <= list[1].t then return list[1].cf end
	if t >= list[n].t then return list[n].cf end
	for i = 1, n - 1 do
		local a, b = list[i], list[i + 1]
		if t <= b.t then
			if a.constant then return a.cf end
			local alpha = (t - a.t) / math.max(b.t - a.t, 1e-6)
			return a.cf:Lerp(b.cf, TweenService:GetValue(alpha, a.style, a.dir))
		end
	end
	return list[n].cf
end

local function motors(character)
	local map = {}
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			map[d.Part1.Name] = map[d.Part1.Name] or d
		elseif d:IsA("AnimationConstraint") and d.Attachment1 and d.Attachment1.Parent then
			map[d.Attachment1.Parent.Name] = d
		end
	end
	return map
end

function M.play(character, clip, opts)
	opts = opts or {}
	local stopped = Instance.new("BindableEvent")
	local track = {
		Stopped = stopped.Event,
		IsPlaying = true,
		Looped = if opts.looped == nil then clip.looped else opts.looped,
	}
	local state = {
		clip = clip, character = character, motors = motors(character),
		time = 0, age = 0, speed = opts.speed or 1, fadeIn = opts.fadeIn or 0.1,
		fadeOut = nil, outLeft = 0, track = track,
	}
	local function finish(fire)
		if not playing[state] then return end
		playing[state] = nil
		track.IsPlaying = false
		if fire then stopped:Fire() end
	end
	state.finish = finish
	function track:AdjustSpeed(speed) state.speed = speed end
	function track:Stop(fade)
		if not playing[state] or state.fadeOut then return end
		fade = fade or 0.1
		if fade <= 0 then finish(true) return end
		state.fadeOut = fade
		state.outLeft = fade
	end
	function track:Destroy() finish(false) end
	playing[state] = true
	return track
end

RunService.PreSimulation:Connect(function(dt)
	for state in pairs(playing) do
		if not state.character.Parent then
			state.finish(true)
			continue
		end
		local clip = state.clip
		state.age += dt
		state.time += dt * state.speed
		local t = state.time
		if clip.length > 0 then
			if state.track.Looped then
				t = t % clip.length
			elseif t >= clip.length then
				t = clip.length
				if not state.fadeOut then state.track:Stop(0.1) end
			end
		end
		local weight = state.fadeIn > 0 and math.min(1, state.age / state.fadeIn) or 1
		if state.fadeOut then
			state.outLeft -= dt
			if state.outLeft <= 0 then
				state.finish(true)
				continue
			end
			weight *= state.outLeft / state.fadeOut
		end
		for name, list in pairs(clip.joints) do
			local motor = state.motors[name]
			if motor and motor.Parent then
				motor.Transform = motor.Transform:Lerp(sample(list, t), weight)
			end
		end
	end
	for _, fn in ipairs(M.post) do
		local ok, err = pcall(fn, dt)
		if not ok then warn("[PoseTrack] post: " .. tostring(err)) end
	end
end)

return M
