return function(log)
	game:GetService("StarterPlayer").CharacterWalkSpeed = 24
	workspace.Terrain.Decoration = false
	local off, kept = 0, 0
	for _, d in ipairs(workspace.GameWorld:GetDescendants()) do
		if d:IsA("BasePart") and d.CastShadow then
			local s = d.Size
			if math.max(s.X, s.Y, s.Z) < 14 or d.Transparency > 0.3 or d.Material == Enum.Material.Neon then
				d.CastShadow = false
				off += 1
			else
				kept += 1
			end
		end
	end
	log("walk", game:GetService("StarterPlayer").CharacterWalkSpeed, "shadows off", off, "kept", kept)
end
