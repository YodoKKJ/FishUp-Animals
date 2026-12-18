-- Right column: x2 Money, x2..x5 Training (new, a copy of the money tile), My Pets. Safe to run again.
return function(log)
	local right = game.StarterGui.MenuTiles.RightTiles
	local money = right.MoneyGroup
	local old = right:FindFirstChild("TrainGroup")
	if old then old:Destroy() end
	local t = money:Clone()
	t.Name = "TrainGroup"
	t:FindFirstChild("Money").Name = "Training"
	local icon = t:FindFirstChild("MoneyIcon")
	if icon then
		icon.Name = "TrainIcon"
		icon.Image = "rbxassetid://97097517771949" -- GameConfig.STRENGTH_ICON
	end
	local cap = t:FindFirstChild("Caption")
	if cap then cap.Text = "x2 Training" end
	t.Parent = right
	right.Size = UDim2.fromOffset(120, 531)
	money.Position = UDim2.fromOffset(60, 72)
	t.Position = UDim2.fromOffset(60, 72 + 137 + 18)
	right.MyPetsGroup.Position = UDim2.fromOffset(60, 72 + 2 * (137 + 18))
	return "ok"
end
