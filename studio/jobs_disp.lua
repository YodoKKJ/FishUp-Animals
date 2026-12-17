return function(log)
	local shops = workspace.GameWorld.Shops
	local d = shops:FindFirstChild("ShopRod", true)
	local rods = d and (d:FindFirstChild("Rods") or d:FindFirstChild("Guns"))
	for _, c in ipairs(rods and rods:GetChildren() or {}) do log(c.Name, c.ClassName) end
end
