return function(log)
	local list = {
		game.ServerScriptService.Services.TutorialService,
		game.ReplicatedStorage.Tutorial.Config,
		game.StarterPlayer.StarterPlayerScripts.PlaytimeRewardsClient,
		game.ServerScriptService.Services.PlaytimeRewardsService,
		game.ReplicatedStorage.PlaytimeRewardsConfig,
		game.ReplicatedStorage.ShotLuck,
		game.StarterPlayer.StarterPlayerScripts.StarterPackClient,
		game.ServerScriptService.StarterPackService,
		game.ServerScriptService.Services.StatsService,
		game.ServerScriptService.Services.GlobalBoostService,
		game.ReplicatedStorage.MonetizationConfig,
		game.ReplicatedStorage.EventConfig,
		game.ServerScriptService.ThrowService,
		game.StarterPlayer.StarterPlayerScripts.AnnounceClient,
		game.ReplicatedStorage.Shared.Config,
		game.ServerScriptService.TradeTransactions,
	}
	local bad = 0
	for _, s in ipairs(list) do
		local f, err = loadstring(s.Source)
		if not f then bad += 1 log("ERR " .. s:GetFullName() .. ": " .. tostring(err)) else log("ok " .. s.Name) end
	end
	return bad == 0 and "all compile" or (bad .. " broken")
end
