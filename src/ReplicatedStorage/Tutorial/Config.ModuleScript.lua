local G = '<font color="#7CFF4F">%s</font>'
local Y = '<font color="#FFE33C">%s</font>'
return {
	Enabled = true,
	StoreName = "FishAnimals_Tutorial_v1",
	ForNewPlayers = true,
	StudioAlwaysNew = false,
	MapName = "GameWorld",
	Steps = {
		-- Action steps (Id checked by Adapter.Guide and TutorialService.allowed)
		{ Id = "shore", Title = ("Walk to the %s to start fishing"):format(Y:format("fishing dock")) },
		{ Id = "cast", Title = ("Charge the power bar and %s your line"):format(G:format("cast")) },
		{ Id = "catch", Title = ("Catch your first %s!"):format(G:format("animal")) },
		{ Id = "place", Title = ("Put your animal in your %s to earn money"):format(Y:format("plot")) },
		{ Id = "train", Title = ("Fish at your %s to get stronger and reach new worlds"):format(Y:format("fishing pond")) },
		-- Shown right after "train" (player is still at the pond); points at a bubble when one is up
		{ Id = "info_bubbles", Info = true, Auto = 10, WhileTraining = true,
			Title = ("Tap the %s bubbles to train faster for 5s!"):format(G:format("x2 / x3")) },
		{ Id = "bait", Title = ("Buy %s: better bait catches rarer animals"):format(G:format("bait")) },
		{ Id = "info_rods", Info = true, Auto = 7,
			Title = ("Better %s roll luckier dice: %s animals and %s mutations"):format(Y:format("rods"), G:format("bigger"), Y:format("Golden")) },
		{ Id = "info_autosell", Info = true, Tile = { "LeftStack", "AutoSellGroup" },
			Title = ("Use %s to sell the catches you don't want"):format(Y:format("Auto Sell")) },
		{ Id = "info_index", Info = true, Tile = { "LeftStack", "IndexGroup" },
			Title = ("Complete a world's %s for a permanent %s bonus"):format(Y:format("Index"), G:format("money & training")) },
		{ Id = "info_daily", Info = true, Tile = { "LeftStack", "DailyGroup" },
			Title = ("Claim free %s and %s rewards"):format(Y:format("Daily"), Y:format("Playtime")) },
		{ Id = "done", Info = true, Auto = 7,
			Title = ("%s Cast farther for rarer animals and hidden %s!"):format(G:format("You're ready!"), Y:format("Secrets")) },
	},
}
