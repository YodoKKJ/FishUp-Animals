return function(log)
	local list = {
		game.ServerScriptService.TrainingBonusService,
		game.StarterPlayer.StarterPlayerScripts.TrainingBonusClient,
		game.StarterPlayer.StarterPlayerScripts.AutoSellClient,
		game.ServerScriptService.AutoSellService,
		game.ServerScriptService.Services.SpeedShopService,
		game.ServerScriptService.Services.ShopService,
		game.ReplicatedStorage.SpeedPassConfig,
		game.ReplicatedStorage.MonetizationConfig,
		game.StarterPlayer.StarterPlayerScripts.OfferPopupClient,
		game.StarterPlayer.StarterPlayerScripts.TrainingHUDClient,
		game.ServerScriptService.Services.OfflineEarningsService,
		game.ServerScriptService.Training,
		game.ServerScriptService.PlayerListStats,
		game.ServerScriptService.PlotService,
		game.ServerScriptService.NestService,
		game.ServerScriptService.PetIndexService,
		game.ReplicatedStorage.SpecialEggConfig,
		game.ReplicatedStorage.UpgradeConfig,
		game.ReplicatedStorage.FoodConfig,
		game.ReplicatedStorage.ShotLuck,
		game.ReplicatedStorage.MutationConfig,
		game.ReplicatedStorage.CatchRolls,
		game.StarterPlayer.StarterPlayerScripts.Controllers.AdminController,
		game.ServerScriptService.Services.AdminService,
		game.ReplicatedStorage.Tutorial.Config,
		game.StarterPlayer.StarterPlayerScripts.SignUpgradeClient,
		game.StarterPlayer.StarterPlayerScripts.MenuHotbarVisibilityClient,
		game.StarterPlayer.StarterPlayerScripts.MenuTilesClient,
		game.ServerScriptService.ThrowService,
		game.StarterPlayer.StarterPlayerScripts.ScopeClient,
		game.StarterPlayer.StarterPlayerScripts.ThrowClient,
		game.StarterPlayer.StarterPlayerScripts.ThrowClient.ShotScene,
		game.ReplicatedStorage.Tutorial.Adapter,
		game.ReplicatedStorage.Shared.WalkerConfig,
		game.ReplicatedStorage.FishingConfig,
		game.ReplicatedStorage.Shared.FishRig,
		game.ReplicatedStorage.Shared.FishFx,
		game.ReplicatedStorage.Shared.FishMinigame,
		game.ReplicatedStorage.Shared.PoseTrack,
		game.StarterPlayer.StarterPlayerScripts.BackGunClient,
		game.StarterPlayer.StarterPlayerScripts.FishIconClient,
		game.StarterPlayer.StarterPlayerScripts.TargetRangeClient,
		game.StarterPlayer.StarterPlayerScripts.UnlockNoticeClient,
		game.ReplicatedFirst.Loading.LoadingView,
		game.ReplicatedStorage.DummyConfig,
		game.ReplicatedStorage.Shared.Config,
		game.ServerScriptService.RodService,
		game.StarterPlayer.StarterPlayerScripts.RodShopClient,
		game.ReplicatedStorage.RodConfig,
		game.StarterPlayer.StarterPlayerScripts.ZoneWallsClient,
		game.StarterPlayer.StarterPlayerScripts.RodAuraClient,
		game.ReplicatedStorage.GameConfig,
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
