return function(log)
	local f = game.ReplicatedStorage.RodModels
	for _, n in ipairs({ "VIP Rod", "Diamond Rod", "Phoenix Rod", "Void Rod", "Magma Rod", "Kelp Rod" }) do
		local m = f:FindFirstChild(n)
		local e, l = 0, 0
		for _, d in ipairs(m and m:GetDescendants() or {}) do
			if d:IsA("ParticleEmitter") then e += 1 elseif d:IsA("PointLight") then l += 1 end
		end
		log(n, m and "ok" or "MISSING", "emitters", e, "lights", l, "aura", m and tostring(m:GetAttribute("Aura")))
	end
	local left = 0
	for _, c in ipairs(workspace:GetChildren()) do if c:IsA("Model") and c.Name:match("Rod$") then left += 1 end end
	log("left in workspace", left)
end
