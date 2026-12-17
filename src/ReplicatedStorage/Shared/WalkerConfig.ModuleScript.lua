local C = {}

C.Enabled = false -- fishing: no walking animals in the seas

C.RarityWeight = { 60, 27, 10, 3 }

C.SpawnEvery = { 1.0, 1.8 }
C.PerCrossing = 5
C.LaneSpread = 5
C.StartDelay = 0.4

C.CrossChance = 0

C.X_LEFT = 1410
C.X_RIGHT = 1590
C.Lane = 46

C.Scale = { 3.1, 3.5, 3.85, 4.3 }
C.MaxWidth = 13
C.MaxHeight = 13

C.Behaviour = {
	[1] = { speed = 9,    hop = 0.14, hopH = 1.8, pause = 0.05, sprint = 0.03, zig = 0, spin = 0.03 },
	[2] = { speed = 10.5, hop = 0.20, hopH = 2.6, pause = 0.07, sprint = 0.05, zig = 0, spin = 0.08 },
	[3] = { speed = 12,   hop = 0.28, hopH = 3.6, pause = 0.08, sprint = 0.09, zig = 0, spin = 0.18 },
	[4] = { speed = 13.5, hop = 0.40, hopH = 5.0, pause = 0.10, sprint = 0.13, zig = 0, spin = 0.35 },
}

C.Glow = {
	[3] = Color3.fromRGB(90, 170, 255),
	[4] = Color3.fromRGB(255, 205, 60),
}

C.RenderDistance = 1300

return C
