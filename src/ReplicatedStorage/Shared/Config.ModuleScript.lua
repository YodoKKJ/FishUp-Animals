local Config = {}

Config.DataStores = {
	Profile = "FishAnimalsProfile_v1",
	Bans    = "FishAnimalsBans_v1",
	Board   = "FishAnimalsBoard_",
	Boost   = "FishAnimalsBoost_v1",
	Trades  = "FishAnimalsTrades_v1",
}

Config.DefaultSettings = {
	Music = true, SFX = true, Volume = 0.7, HideOwnPets = false, HideOtherPets = false,
}

Config.FreeReward = {
	GroupId = 0, -- TODO (owner): our own group id (was the template's RG Labs group); 0 = reward off
	Speed = 300,
}

Config.Admin = {
	UserIds = { 704428836 }, -- Trixinho_Dr (dev). The game creator is admin through OwnerIsAdmin.
	GroupId = 0,
	MinRank = 250,
	StudioAlwaysAdmin = true,
	OwnerIsAdmin = true,
}

Config.Sounds = {
	Music = {
		Tracks = {},
		Volume = 0.5,
		Shuffle = true,
	},
	Ui = {
		click = { id = "", volume = 0.35 },
		open = { id = "", volume = 0.4 },
		close = { id = "", volume = 0.35 },
	},
	Game = {
		shot = { id = "", volume = 0.6 },
		tick = { id = "", volume = 0.5 },
		hit = { id = "", volume = 0.7 },
		success = { id = "", volume = 0.7 },
		rare = { id = "", volume = 0.7 },
		buy = { id = "", volume = 0.6 },
		equip = { id = "", volume = 0.5 },
		sell = { id = "", volume = 0.6 },
		upgrade = { id = "", volume = 0.6 },
		fuse = { id = "", volume = 0.6 },
		rebirth = { id = "", volume = 0.7 },
		reward = { id = "", volume = 0.6 },
		deny = { id = "", volume = 0.5 },
	},
}

Config.UnlockNotice = { ShowTime = 6, Size = 0.94 }

Config.UpgradeConfetti = { Count = 70, Lifetime = 2.4, Gravity = 38 }

Config.ThrowResult = { Click = "Click to continue", Tap = "Tap to continue", Pad = "Continue", MinWait = 0.6, MaxWait = 30, RevealDelay = 0.3, RevealTime = 2.5 }

Config.Leaderboard = { Refresh = 60, SaveEvery = 60, Shown = 100 }

Config.Streaming = { Ahead = 4, Behind = 4, Every = 0.25, DecorEvery = 0.2, AlwaysLoaded = { 1, 2 }, LibraryDelay = 3 }

Config.Scope = {
	Title = "CAST AT AN ANIMAL!",
	MaxRange = "MAX RANGE",
	ZoneLabel = "ZONE %d: %s",
	Hints = {
		Pad = "Left stick move  |  RT cast  |  B leave",
		Touch = "Hold W / S to move  |  Drag to aim  |  Tap CAST  |  Jump to leave",
		Keys = "W / S move  |  Click to cast  |  Space to leave",
	},
	Messages = {
		miss = "MISSED!",
		gone = "Too late!",
		tunnel = "Wait until it leaves the tunnel!",
		zone = "Out of range!",
		range = "Out of range!",
	},
}
Config.UnlockNotice.Rehide = 300
Config.UnlockNotice.LeaveGrace = 1.5
Config.UnlockNotice.Texts = {
	GunTitle = "NEW ROD READY!",
	GunSub = "YOU CAN NOW BUY",
	GunButton = "BUY!",
	GunFallback = "New Rod",
	DummyTitle = "READY TO UPGRADE!",
	DummySub = "YOUR POND CAN BECOME",
	DummyButton = "UPGRADE!",
	DummyFallback = "Fishing Pond",
	DummyLevel = "%s Lv. %d",
}

Config.HudMotion = { Enabled = true, CountTime = 0.35, BumpScale = 1.25, BigGain = 4, Press = 0.92 }

Config.MenuMotion = { Enabled = true, OpenFrom = 0.6, OpenTime = 0.32, CloseTime = 0.12 }

Config.DailyBigReward = { Enabled = true, Speed = 0.12, Pulse = 0.06, PulseTime = 1.4, ShineEvery = 2.6, ShineTime = 0.9 }

return Config
