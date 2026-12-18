return function(log)
	local list = {
		game.ReplicatedStorage.Tutorial.Config,
		game.ReplicatedStorage.Tutorial.Adapter,
		game.ReplicatedStorage.Tutorial.Client,
		game.ServerScriptService.Services.TutorialService,
		game.StarterPlayer.StarterPlayerScripts.TutorialClient,
	}
	local bad = 0
	for _, s in ipairs(list) do
		local m = Instance.new("ModuleScript")
		m.Source = "return function(...)\n" .. s.Source .. "\nend"
		m.Parent = workspace
		local ok, err = pcall(require, m)
		m:Destroy()
		if not ok then bad += 1 log("ERR", s:GetFullName(), tostring(err)) else log("ok", s.Name) end
	end
	-- runtime: evaluate a copy of the config and list the steps
	local c = game.ReplicatedStorage.Tutorial.Config:Clone()
	c.Parent = workspace
	local ok, C = pcall(require, c)
	c:Destroy()
	if not ok then bad += 1 log("ERR config runtime", tostring(C)) else
		log("StoreName", C.StoreName, "steps", #C.Steps)
		for i, s in ipairs(C.Steps) do
			log(i, s.Id, s.Info and "info" or "action", s.Tile and table.concat(s.Tile, "/") or "", s.Auto or "", (s.Title:gsub("<[^>]+>", "")))
		end
	end
	return bad == 0 and "all compile" or (bad .. " failed")
end
