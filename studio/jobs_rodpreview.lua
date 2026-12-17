return function(log)
	local old = workspace:FindFirstChild("RodPreview")
	if old then old:Destroy() end
	local f = Instance.new("Model")
	f.Name = "RodPreview"
	f.Parent = workspace
	local base = CFrame.new(1500, 300, 0)
	for i, n in ipairs({ "Toy Rod", "Wooden Rod", "Classic Rod", "Trident Rod" }) do
		local m = game.ReplicatedStorage.RodModels[n]:Clone()
		m:PivotTo(base * CFrame.new(-4, -i * 4.2, 0) * CFrame.Angles(0, 0, math.rad(-25)))
		m.Parent = f
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(base.Position + Vector3.new(1.5, -9, 17), base.Position + Vector3.new(1.5, -10.5, 0))
	task.wait(0.2)
	cam.CameraType = Enum.CameraType.Fixed
	return "ok"
end
