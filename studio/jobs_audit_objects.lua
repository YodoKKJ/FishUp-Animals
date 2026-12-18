return function(log)
	local sg, rs, ss = game.StarterGui, game.ReplicatedStorage, game.ServerStorage
	local function has(path, root)
		local o = root
		for part in path:gmatch("[^%.]+") do o = o and o:FindFirstChild(part) end
		return o
	end
	local checks = {
		{ "RebirthGroup fora do menu", has("MenuTiles.LeftStack.RebirthGroup", sg) == nil },
		{ "RebirthPanel fora", sg:FindFirstChild("RebirthPanel") == nil },
		{ "RebirthService fora do SSS", game.ServerScriptService:FindFirstChild("RebirthService", true) == nil },
		{ "RebirthClient fora", game.StarterPlayer.StarterPlayerScripts:FindFirstChild("RebirthClient") == nil },
		{ "RemovedRebirth guardado", ss:FindFirstChild("RemovedRebirth") ~= nil },
		{ "Shop na 1a posição", has("MenuTiles.LeftStack.ShopGroup", sg) and has("MenuTiles.LeftStack.ShopGroup", sg).Position.Y.Offset == 60 },
		{ "AutoSellGroup", has("MenuTiles.LeftStack.AutoSellGroup", sg) ~= nil },
		{ "TrainGroup", has("MenuTiles.RightTiles.TrainGroup", sg) ~= nil },
		{ "UpgradeSign_PEN estilizada", has("UpgradeSign_PEN.SignBg", sg) ~= nil },
		{ "UpgradeSign_MILL estilizada", has("UpgradeSign_MILL.SignBg", sg) ~= nil },
		{ "Secretos (4 modelos)", has("SpecialEggs.Secrets.Animals", rs) and #has("SpecialEggs.Secrets.Animals", rs):GetChildren() == 4 },
		{ "CatchRolls", rs:FindFirstChild("CatchRolls") ~= nil },
		{ "AutoSellService", game.ServerScriptService:FindFirstChild("AutoSellService") ~= nil },
		{ "AutoSellClient", game.StarterPlayer.StarterPlayerScripts:FindFirstChild("AutoSellClient") ~= nil },
		{ "OfferPopupClient", game.StarterPlayer.StarterPlayerScripts:FindFirstChild("OfferPopupClient") ~= nil },
	}
	local deco, total = 0, 0
	for _, f in ipairs({ workspace.GameWorld.SpawnPens, workspace.GameWorld.Treadmills }) do
		for _, h in ipairs(f:GetChildren()) do
			if h:FindFirstChild("Sign") then
				total += 1
				if h.Sign:FindFirstChild("SignDeco") then deco += 1 end
			end
		end
	end
	table.insert(checks, { ("Placas com moldura dourada %d/%d"):format(deco, total), deco == total })
	local bad = 0
	for _, c in ipairs(checks) do
		log((c[2] and "OK   " or "FALTA ") .. c[1])
		if not c[2] then bad += 1 end
	end
	return bad
end
