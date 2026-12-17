return function(log)
	for _, d in ipairs(workspace.GameWorld.Zones.Dividers:GetChildren()) do
		if d:IsA("BasePart") then d.Transparency = 1 d.CastShadow = false end
	end
	return "ok"
end
