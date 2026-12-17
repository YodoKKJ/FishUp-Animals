return function(log)
	local rods = workspace.GameWorld.Shops.ShopRod.Rods
	local cf = rods:GetBoundingBox()
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 1.5, 9), cf.Position)
	return "ok"
end
