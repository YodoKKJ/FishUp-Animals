return function(log)
	local old = workspace:FindFirstChild("_RodPreview") if old then old:Destroy() end
	local f = Instance.new("Folder") f.Name = "_RodPreview" f.Parent = workspace
	local base = Vector3.new(1500, 300, 400)
	local i = 0
	for _, src in ipairs(game.ReplicatedStorage.BaitModels:GetChildren()) do
		local m = src:Clone()
		local col, row = i % 9, math.floor(i / 9)
		m:PivotTo(CFrame.new(base + Vector3.new(col * 2.6 - 10.4, -row * 4.5, 0)))
		m.Parent = f
		i += 1
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(base + Vector3.new(0, -2, 17), base + Vector3.new(0, -2.5, 0))
	return i
end
