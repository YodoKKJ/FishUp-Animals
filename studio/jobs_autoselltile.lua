-- "Auto Sell" tile in the left menu (free slot under Playtime), a copy of the Playtime tile. Safe to run again.
return function(log)
	local stack = game.StarterGui.MenuTiles.LeftStack
	local old = stack:FindFirstChild("AutoSellGroup")
	if old then old:Destroy() end
	local t = stack.PlaytimeGroup:Clone()
	t.Name = "AutoSellGroup"
	t.Playtime.Name = "AutoSell"
	local icon = t:FindFirstChild("PlaytimeIcon")
	icon.Name = "AutoSellIcon"
	icon.Image = "rbxassetid://79883874158545" -- the sell shop icon
	local alert = t:FindFirstChild("Alert")
	if alert then alert:Destroy() end
	local cap = t:FindFirstChild("Caption")
	if cap then cap.Text = "Auto Sell" end
	t.Position = UDim2.fromOffset(60, 471)
	t.Parent = stack
	return "ok"
end
