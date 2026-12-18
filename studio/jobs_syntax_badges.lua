return function(log)
	local list = {
		game.ReplicatedStorage.BadgeConfig,
		game.ReplicatedStorage.CodesConfig,
		game.ServerScriptService.BadgeService,
		game.ServerScriptService.CodesService,
		game.StarterPlayer.StarterPlayerScripts.CodesClient,
	}
	local bad = 0
	for _, s in ipairs(list) do
		local m = Instance.new("ModuleScript")
		m.Source = "return function(...)\n" .. s.Source .. "\nend"
		m.Parent = workspace
		local ok, err = pcall(require, m)
		m:Destroy()
		if not ok then bad += 1 log("ERR", s:GetFullName(), tostring(err)) else log("ok", s.Name, #s.Source) end
	end
	-- the two config modules must also run and return tables
	for _, s in ipairs({ game.ReplicatedStorage.BadgeConfig, game.ReplicatedStorage.CodesConfig }) do
		local m = s:Clone()
		m.Parent = workspace
		local ok, res = pcall(require, m)
		m:Destroy()
		if not ok or type(res) ~= "table" then bad += 1 log("RUN ERR", s.Name, tostring(res)) else log("runs", s.Name) end
	end
	return bad == 0 and "all compile" or (bad .. " failed")
end
