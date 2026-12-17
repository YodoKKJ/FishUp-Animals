return function(log)
	local old = workspace:FindFirstChild("RodPreview")
	if old then old:Destroy() end
	local f = Instance.new("Model")
	f.Name = "RodPreview"
	f.Parent = workspace
	local base = CFrame.new(0, 600, 0)
	local sky = Instance.new("Part")
	sky.Anchored = true
	sky.Size = Vector3.new(80, 60, 1)
	sky.Position = base.Position + Vector3.new(4, -6, -12)
	sky.Color = Color3.fromRGB(20, 22, 40)
	sky.Parent = f
	for i, n in ipairs({ "VIP Rod", "Diamond Rod", "Phoenix Rod" }) do
		local m = game.ReplicatedStorage.RodModels[n]:Clone()
		m:PivotTo(base * CFrame.new(-2, -i * 5.5 + 3, 0) * CFrame.Angles(0, 0, math.rad(-25)))
		m.Parent = f
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(base.Position + Vector3.new(4, -8, 22), base.Position + Vector3.new(4, -8, 0))
	task.wait(0.2)
	cam.CameraType = Enum.CameraType.Fixed
	return "ok"
end
