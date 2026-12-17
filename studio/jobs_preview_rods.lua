return function(log)
	local old = workspace:FindFirstChild("_RodPreview") if old then old:Destroy() end
	local f = Instance.new("Folder") f.Name = "_RodPreview" f.Parent = workspace
	local Rods = require(game.ReplicatedStorage.RodConfig:Clone())
	local base = Vector3.new(1500, 300, 400)
	for i, def in ipairs(Rods.LIST) do
		local m = game.ReplicatedStorage.RodModels[def.model]:Clone()
		local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
		m:PivotTo(CFrame.new(base + Vector3.new(col * 6.5 - 24, -row * 6.5, 0)) * CFrame.Angles(0, 0, math.rad(40)))
		m.Parent = f
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(base + Vector3.new(0, -6, 52), base + Vector3.new(0, -8, 0))
	return "ok"
end
