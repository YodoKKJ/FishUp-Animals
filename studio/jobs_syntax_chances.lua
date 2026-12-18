return function(log)
	local list = {
		game.StarterPlayer.StarterPlayerScripts.BaitShopClient,
		game.StarterPlayer.StarterPlayerScripts.RodShopClient,
		game.StarterPlayer.StarterPlayerScripts.IndexClient,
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
	return bad == 0 and "all compile" or (bad .. " failed")
end
