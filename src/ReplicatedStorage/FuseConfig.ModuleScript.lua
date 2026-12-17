local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("GameConfig"))

local F = {}

F.SLOTS = 3
F.COST_SECONDS = 600
F.SIZE_LUCK = 1

F.TEXT = {
	PutPets = "Put %d of the same pet in the machine",
	NotSame = "All %d pets must be the same",
	NoMoney = "Not enough money",
	NotReady = "The Fuse Machine is not ready yet",
	Failed = "Fusing failed, nothing was taken",
	Fused = "Fused! You got a %s %s",
	Info = "%d of the same pet give 1 with a new random size",
	YouGet = "You get 1 %s with a new random size",
	Fuse = "FUSE %s",
	NoPets = "No pets in your backpack",
	Choose = "Choose a pet to fuse",
	ChoosePet = "Choose Pet",
	Need = "You need %d of the same pet",
	Waiting = "New Size",
}

function F.cost(tool)
	local income = Cfg.petIncome(tool:GetAttribute("AnimalZone") or 1, tool:GetAttribute("AnimalSize") or 1,
		tool:GetAttribute("AnimalTier") or 1, tool:GetAttribute("Luck"))
	return math.floor(income * F.COST_SECONDS + 0.5)
end

return F
