local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("PlotUpgrade")
local rng = Random.new()

local CC = require(RS:WaitForChild("Shared"):WaitForChild("Config")).UpgradeConfetti or {}
local COUNT = CC.Count or 70
local LIFETIME = CC.Lifetime or 2.4
local GRAVITY = CC.Gravity or 38
local COLOURS = {
	Color3.fromRGB(255, 70, 90),
	Color3.fromRGB(255, 170, 40),
	Color3.fromRGB(255, 230, 60),
	Color3.fromRGB(80, 220, 100),
	Color3.fromRGB(50, 200, 240),
	Color3.fromRGB(90, 120, 255),
	Color3.fromRGB(190, 90, 255),
	Color3.fromRGB(255, 110, 210),
}

local function burst()
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local folder = Instance.new("Folder")
	folder.Name = "UpgradeConfetti"
	local bits = {}
	for _ = 1, COUNT do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.35, 0.6), 0.06, rng:NextNumber(0.2, 0.35))
		p.Color = COLOURS[rng:NextInteger(1, #COLOURS)]
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		local angle = rng:NextNumber(0, math.pi * 2)
		local spread = rng:NextNumber(6, 16)
		table.insert(bits, {
			part = p,
			pos = origin,
			vel = Vector3.new(math.cos(angle) * spread, rng:NextNumber(22, 36), math.sin(angle) * spread),
			rot = CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)),
			spin = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
		})
		p.CFrame = CFrame.new(origin)
		p.Parent = folder
	end
	folder.Parent = workspace
	local age = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		age += dt
		local fade = math.clamp((age - LIFETIME * 0.6) / (LIFETIME * 0.4), 0, 1)
		for _, b in ipairs(bits) do
			b.vel = Vector3.new(b.vel.X * (1 - 1.6 * dt), math.max(b.vel.Y - GRAVITY * dt, -9), b.vel.Z * (1 - 1.6 * dt))
			b.pos += b.vel * dt
			b.rot *= CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
			b.part.CFrame = CFrame.new(b.pos) * b.rot
			b.part.Transparency = fade
		end
		if age >= LIFETIME then
			conn:Disconnect()
			folder:Destroy()
		end
	end)
end

remote.OnClientEvent:Connect(function(action)
	if action == "upgraded" then burst() end
end)
