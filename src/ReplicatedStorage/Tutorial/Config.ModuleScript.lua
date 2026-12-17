local G = '<font color="#7CFF4F">%s</font>'
local Y = '<font color="#FFE33C">%s</font>'
return {
	Enabled = true,
	StoreName = "SnipeAnimals_Tutorial_v1",
	ForNewPlayers = true,
	StudioAlwaysNew = false,
	MapName = "GameWorld",
	Steps = {
		{ Id = "shore", Title = ("Walk to the %s to start fishing"):format(Y:format("fishing dock")) },
		{ Id = "cast", Title = ("Aim at an animal and %s your line"):format(G:format("cast")) },
		{ Id = "catch", Title = ("Catch your first %s!"):format(G:format("animal")) },
		{ Id = "place", Title = ("Put your animal in your %s to earn money"):format(Y:format("plot")) },
		{ Id = "train", Title = ("Fish at your %s to get stronger and cast farther"):format(Y:format("fishing pond")) },
		{ Id = "bait", Title = ("Buy better %s for more Luck"):format(G:format("bait")) },
		{ Id = "info_rods", Info = true, Auto = 7,
			Title = ("%s with more dice make big animals easier to reel in"):format(Y:format("Rods")) },
		{ Id = "info_index", Info = true, Tile = { "LeftStack", "IndexGroup" },
			Title = ("Catch every animal in the %s for rewards"):format(Y:format("Index")) },
		{ Id = "info_rebirth", Info = true, Tile = { "LeftStack", "RebirthGroup" },
			Title = ("%s to earn more money"):format(Y:format("Rebirth")) },
		{ Id = "info_daily", Info = true, Tile = { "LeftStack", "DailyGroup" },
			Title = ("Claim free %s and %s rewards"):format(Y:format("Daily"), Y:format("Playtime")) },
		{ Id = "done", Title = ("%s Cast farther to catch rarer animals!"):format(G:format("You're ready!")), Info = true, Auto = 6 },
	},
}
