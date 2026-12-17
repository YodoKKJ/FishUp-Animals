return function(log)
	local mill = workspace.GameWorld.Treadmills.Mill_Pen_C
	local c = Vector3.new(1480.8, 16, -68)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { mill }
	local seen = {}
	for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(c), Vector3.new(30, 8, 30), params)) do
		local m = p:FindFirstAncestorOfClass("Model")
		local k = (m and m:GetFullName() or p:GetFullName())
		if not seen[k] then seen[k] = true log(k, p.Name, p.Position, p.Size) end
	end
	-- ground height under the dummy
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { mill }
	local r = workspace:Raycast(c + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), rp)
	log("ground", r and r.Instance:GetFullName(), r and r.Position)
	for _, ch in ipairs(mill:GetDescendants()) do
		if ch:IsA("BasePart") and (ch.Position - c).Magnitude < 14 and not ch:IsDescendantOf(mill.TargetDummy) then log("mill part", ch.Name, ch.Position, ch.Size) end
	end
end
