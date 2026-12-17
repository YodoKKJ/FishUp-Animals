return function(log)
	for _, d in ipairs(workspace.GameWorld.LandSteps:GetDescendants()) do
		if d:IsA("BasePart") then log(d.Name, d.Position, d.Size) d.Transparency = 1 d.CastShadow = false end
	end
	return "ok"
end
