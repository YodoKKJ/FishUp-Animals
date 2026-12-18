return function(log)
	local old = workspace:FindFirstChild("AnimPreview")
	if old then old:Destroy() end
	local f = Instance.new("Model")
	f.Name = "AnimPreview"
	f.Parent = workspace
	local base = Vector3.new(0, 400, 0)
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(60, 1, 30)
	floor.Position = base + Vector3.new(12, -0.5, 0)
	floor.Color = Color3.fromRGB(110, 205, 80)
	floor.Parent = f
local CYCLE = 2.6
local WIND_END, CAST_END, SETTLE_END = 0.5, 0.68, 1.05
local RELEASE = 0.6 -- the bobber leaves the tip
local FLIGHT = 0.4 -- seconds in the air
local REEL_IN = 0.35 -- last seconds of the loop: bobber comes back to the tip

local POSES = {
	-- rod up in front, pointing at the water; left hand on the reel
	hold = {
		UpperTorso = { -4, -6, 0 }, Head = { -8, 0, 0 },
		RightUpperArm = { 34, 0, 10 }, RightLowerArm = { 52, 0, 0 }, RightHand = { -4, 0, 0 },
		LeftUpperArm = { 46, -34, 0 }, LeftLowerArm = { 58, 0, 0 }, LeftHand = { -10, 0, 0 },
	},
	-- rod tip behind the head, body turned back a little
	wind = {
		UpperTorso = { 6, -24, 0 }, Head = { -2, 10, 0 },
		RightUpperArm = { 152, 0, 4 }, RightLowerArm = { 24, 0, 0 }, RightHand = { 12, 0, 0 },
		LeftUpperArm = { 58, -18, 0 }, LeftLowerArm = { 44, 0, 0 }, LeftHand = { -6, 0, 0 },
	},
	-- follow-through: arm out long, body leaning into the cast
	cast = {
		UpperTorso = { -10, 14, 0 }, Head = { -10, -4, 0 },
		RightUpperArm = { 64, 0, 8 }, RightLowerArm = { 10, 0, 0 }, RightHand = { -12, 0, 0 },
		LeftUpperArm = { 26, -8, 0 }, LeftLowerArm = { 46, 0, 0 }, LeftHand = { -8, 0, 0 },
	},
}

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function rot(pitch, yaw, roll)
	return CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0))
end

-- t = seconds into the loop, ay = yaw toward the pond, tug = 0..1 recent point, now = clock
local function trainPose(t, ay, tug, now)
	local from, to, k
	if t < WIND_END then
		from, to, k = POSES.hold, POSES.wind, smooth(t / WIND_END)
	elseif t < CAST_END then
		local e = (t - WIND_END) / (CAST_END - WIND_END)
		from, to, k = POSES.wind, POSES.cast, 1 - (1 - e) * (1 - e) -- fast out of the wind-up
	elseif t < SETTLE_END then
		from, to, k = POSES.cast, POSES.hold, smooth((t - CAST_END) / (SETTLE_END - CAST_END))
	else
		from, to, k = POSES.hold, POSES.hold, 0
	end
	-- reeling: left hand turns the crank, only while the line is in the water
	local reel = (t > SETTLE_END and t < CYCLE - 0.15) and 1 or 0
	local spin = now * 9
	local out = {}
	for name, a in pairs(from) do
		local b = to[name]
		local p = a[1] + (b[1] - a[1]) * k
		local y = a[2] + (b[2] - a[2]) * k
		local r = a[3] + (b[3] - a[3]) * k
		if name == "RightUpperArm" then
			y += ay * 0.6
		elseif name == "Head" then
			y += ay * 0.4
		elseif name == "UpperTorso" then
			y += ay * 0.2
		elseif name == "RightHand" then
			p += -16 * tug + 1.5 * math.sin(now * 3)
		elseif name == "RightLowerArm" then
			p += -6 * tug
		elseif name == "LeftUpperArm" then
			p += reel * 6 * math.sin(spin)
		elseif name == "LeftLowerArm" then
			p += reel * 12 * math.cos(spin)
		end
		out[name] = rot(p, y, r)
	end
	return out
end


	local okRig, rigOrErr = pcall(function()
		return game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not okRig then return "rig fail: " .. tostring(rigOrErr) end
	local proto = rigOrErr
	local src = game.ReplicatedStorage.RodModels:FindFirstChild("Classic Rod") or game.ReplicatedStorage.RodModels:FindFirstChildWhichIsA("Model")
	local phases = { 0, 0.5, 0.62, 1.6 }
	for i, t in ipairs(phases) do
		local rig = proto:Clone()
		rig.Name = "Rig" .. i
		rig.Parent = f
		rig.HumanoidRootPart.Anchored = true
		rig:PivotTo(CFrame.new(base + Vector3.new((i - 1) * 8, 2.9, 0)) * CFrame.Angles(0, math.rad(90), 0))
		local motors = {}
		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("Motor6D") and d.Part1 then motors[d.Part1.Name] = d end
		end
		for name, cf in pairs(trainPose(t, 6, 0, 0.3)) do
			local m = motors[name]
			if m then m.C0 = m.C0 * cf end
		end
		task.wait()
		local hand = rig.RightHand
		local m = src:Clone()
		m:ScaleTo(m:GetScale() * (src:GetAttribute("HoldScale") or 0.6))
		local h = m.Handle
		local grip = CFrame.fromMatrix(h.Position + h.CFrame.UpVector * 0.2, h.CFrame.RightVector, h.CFrame.UpVector)
		local rel = grip:Inverse() * m:GetPivot()
		local att = hand:FindFirstChild("RightGripAttachment")
		local gripPos = att and att.WorldPosition or (hand.CFrame * CFrame.new(0, -0.6, 0)).Position
		m:PivotTo(CFrame.fromMatrix(gripPos, -hand.CFrame.UpVector, hand.CFrame.LookVector) * rel)
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true end end
		m.Parent = rig
	end
	proto:Destroy()
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(base + Vector3.new(12, 5, 22), base + Vector3.new(12, 3, 0))
	task.wait(0.3)
	cam.CameraType = Enum.CameraType.Fixed
	return "ok"
end
