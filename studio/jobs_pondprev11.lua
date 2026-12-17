return function(log)
	local old = workspace:FindFirstChild("PondPreview")
	if old then old:Destroy() end
	local f = Instance.new("Model")
	f.Name = "PondPreview"
	f.Parent = workspace
	local base = Vector3.new(0, 400, 0)
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(110, 1, 60)
	floor.Position = base + Vector3.new(40, -1.75, 12)
	floor.Color = Color3.fromRGB(110, 205, 80)
	floor.TopSurface = Enum.SurfaceType.Studs
	floor.Parent = f
	for i = 11, 20 do
		local m = game.ReplicatedStorage.DummyLevels[("Level%02d"):format(i)]:Clone()
		local col, row = (i - 11) % 5, (i - 11) // 5
		m:PivotTo(CFrame.new(base + Vector3.new(col * 20, 0, row * 24)) * CFrame.Angles(0, math.pi, 0))
		m.Parent = f
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(base + Vector3.new(40, 40, -36), base + Vector3.new(40, 0, 16))
	task.wait(0.3)
	cam.CameraType = Enum.CameraType.Fixed
	return "ok"
end
