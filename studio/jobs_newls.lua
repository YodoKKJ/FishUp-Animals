return function(log)
	local sps = game:GetService("StarterPlayer").StarterPlayerScripts
	if not sps:FindFirstChild("RodAuraClient") then
		local s = Instance.new("LocalScript")
		s.Name = "RodAuraClient"
		s.Parent = sps
	end
	return "ok"
end
