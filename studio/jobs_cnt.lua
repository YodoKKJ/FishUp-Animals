return function(log)
	local gw = workspace.GameWorld
	for _, c in ipairs(gw:GetChildren()) do log(c.Name, #c:GetDescendants()) end
	log("cam", workspace.CurrentCamera.CFrame)
end
