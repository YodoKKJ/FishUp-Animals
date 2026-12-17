return function(log)
	local SP = game:GetService("StarterPlayer")
	log("WalkSpeed", SP.CharacterWalkSpeed, "Jump", SP.CharacterJumpPower, SP.CharacterJumpHeight, "UseJumpPower", SP.CharacterUseJumpPower)
	log("Streaming", workspace.StreamingEnabled, workspace.StreamingTargetRadius, workspace.StreamingMinRadius)
	local L = game:GetService("Lighting")
	log("Lighting shadows", L.GlobalShadows)
	for _, c in ipairs(L:GetChildren()) do log("  L.", c.ClassName, c.Name) end
	local counts, parts, tris = {}, 0, 0
	local bigFolders = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		counts[d.ClassName] = (counts[d.ClassName] or 0) + 1
	end
	local arr = {}
	for k, v in pairs(counts) do table.insert(arr, {k, v}) end
	table.sort(arr, function(a, b) return a[2] > b[2] end)
	for i = 1, 25 do if arr[i] then log(arr[i][1], arr[i][2]) end end
	for _, c in ipairs(workspace:GetChildren()) do
		local n = #c:GetDescendants()
		if n > 500 then log("WS child", c.Name, c.ClassName, n) end
	end
	local gw = workspace:FindFirstChild("GameWorld")
	if gw then for _, c in ipairs(gw:GetChildren()) do local n = #c:GetDescendants(); if n > 300 then log("GW child", c.Name, n) end end end
	local lights, emit, shadowParts = 0, 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Light") and d.Enabled then lights += 1 if d.Shadows then shadowParts += 1 end end
		if d:IsA("ParticleEmitter") and d.Enabled then emit += d.Rate end
	end
	log("lights", lights, "shadowLights", shadowParts, "emitRateTotal", emit)
	local t = workspace.Terrain
	log("terrain water waves", t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.Decoration)
end
