return function(log)
	local n = 0
	for _, c in ipairs(workspace:GetChildren()) do if c.Name:match("Rod$") and c:IsA("Model") then n += 1 log(c.Name) end end
	log("imported rod models in workspace:", n)
	local pack = nil
	for _, d in ipairs(game:GetDescendants()) do
		local ok, nm = pcall(function() return d.Name end)
		if ok and nm == "Staff Purple" then pack = d break end
	end
	log("vfx pack:", pack and pack:GetFullName() or "not found")
end
