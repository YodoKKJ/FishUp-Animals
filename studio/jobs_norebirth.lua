-- Takes rebirth out of the game. Nothing is deleted: it all goes to ServerStorage.RemovedRebirth.
return function(log)
	local bin = game.ServerStorage:FindFirstChild("RemovedRebirth") or Instance.new("Folder")
	bin.Name = "RemovedRebirth"
	bin.Parent = game.ServerStorage
	local function stash(o)
		if o then log("stash " .. o:GetFullName()) o.Parent = bin end
	end
	local stack = game.StarterGui.MenuTiles.LeftStack
	stash(stack:FindFirstChild("RebirthGroup"))
	stash(game.StarterGui:FindFirstChild("RebirthPanel"))
	stash(game.ServerScriptService:FindFirstChild("RebirthService", true))
	stash(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("RebirthClient"))
	-- left column moves up one slot where Rebirth was
	local slots = { ShopGroup = 60, IndexGroup = 197, PlaytimeGroup = 334 }
	for name, y in pairs(slots) do
		local g = stack:FindFirstChild(name)
		if g then g.Position = UDim2.new(g.Position.X, UDim.new(0, y)) end
	end
	return "ok"
end
