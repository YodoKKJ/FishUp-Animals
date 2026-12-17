return function(log)
	local params = OverlapParams.new()
	local parts = workspace:GetPartBoundsInBox(CFrame.new(1500, -12, -1032), Vector3.new(4, 4, 8), params)
	for _, p in ipairs(parts) do
		log(p:GetFullName(), p.Size, p.Position, p.Transparency, tostring(p.Color))
	end
	return #parts
end
