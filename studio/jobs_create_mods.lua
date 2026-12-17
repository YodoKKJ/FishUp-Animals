return function(log)
	local RS = game.ReplicatedStorage
	local function ensure(parent, name)
		local m = parent:FindFirstChild(name)
		if not m then m = Instance.new("ModuleScript") m.Name = name m.Parent = parent log("created", name) end
		return m
	end
	ensure(RS, "FishingConfig")
	ensure(RS.Shared, "FishRig")
	ensure(RS.Shared, "FishFx")
	ensure(RS.Shared, "FishMinigame")
	return "ok"
end
