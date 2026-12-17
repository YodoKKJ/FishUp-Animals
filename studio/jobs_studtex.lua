return function(log)
	local cow = game.ServerStorage.Zones.Ranch.Animals.Cow
	for _, t in ipairs(cow.Torso:GetChildren()) do
		if t:IsA("Texture") then log(t.Name, t.Texture, t.Face.Name, t.StudsPerTileU, t.StudsPerTileV, t.Transparency, tostring(t.Color3), t.ZIndex) end
	end
	log("torso", cow.Torso.Material.Name, cow.Torso.TopSurface.Name)
end
