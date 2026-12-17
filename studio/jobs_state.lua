return function(log)
	local cam = workspace.CurrentCamera
	log("cam", tostring(cam.CFrame.Position), cam.CameraType.Name, "players", #game.Players:GetPlayers())
	log("water at zone1?", workspace.Terrain:ReadVoxels(Region3.new(Vector3.new(1496,-4,-212), Vector3.new(1504,0,-204)):ExpandToGrid(4), 4)[1][1][1].Name)
	return "ok"
end
