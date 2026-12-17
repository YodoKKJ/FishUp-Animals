return function(log)
	log("CreatorId", game.CreatorId, "CreatorType", game.CreatorType.Name, "GameId", game.GameId, "PlaceId", game.PlaceId)
	local MS = game:GetService("MarketplaceService")
	local Money = require(game.ReplicatedStorage.MonetizationConfig:Clone())
	local function check(kind, id)
		local ok, info = pcall(function() return MS:GetProductInfo(id, kind) end)
		if ok and info then
			log(kind.Name, id, info.Name, "creator", info.Creator and info.Creator.Name, info.Creator and info.Creator.CreatorTargetId)
		else
			log(kind.Name, id, "ERR", tostring(info))
		end
	end
	local t = Money.SPEED_PASS_TIERS[1]
	check(Enum.InfoType.GamePass, t.passId)
	check(Enum.InfoType.Product, t.giftProductId)
	local words = { "snipe", "sniper", "gun", "ammo", "bullet", "shoot", "shot", "scope", "aim", "dummy", "target" }
	local hits = {}
	for _, root in ipairs({ game.StarterGui, game.ReplicatedStorage, workspace }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local t = d.Text:lower()
				for _, w in ipairs(words) do
					if t:find("%f[%a]" .. w) then
						local k = d.Text
						if not hits[k] then hits[k] = d:GetFullName() end
					end
				end
			end
		end
	end
	local n = 0
	for k, v in pairs(hits) do n += 1 if n <= 40 then log("TEXT", k, "@", v) end end
	log("text hits", n)
	local gb = game.ServerStorage:FindFirstChild("GameWorld_Backup")
	log("backup present", gb ~= nil)
end
