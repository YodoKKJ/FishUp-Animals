return function(log)
	for _, f in ipairs(workspace.GameWorld.Zones:GetChildren()) do
		if f.Name:match("^Zone16_") then
			local t = f.Sea.SeaTint
			t.CFrame = CFrame.new(t.Position.X, f:GetAttribute("WaterY") + 0.7, t.Position.Z)
			t.Transparency = 0.05
			t.Color = Color3.fromRGB(255, 100, 20)
			t.Material = Enum.Material.Neon
			return "lava ok"
		end
	end
end
