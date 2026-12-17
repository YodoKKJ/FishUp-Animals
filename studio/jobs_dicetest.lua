return function(log)
	local RS = game:GetService("ReplicatedStorage")
	local m = RS.ShotLuck:Clone()
	m.Parent = RS
	local ok, L = pcall(require, m)
	m:Destroy()
	if not ok then error(L) end
	local rng = Random.new(1)
	for _, tier in ipairs({ "White", "Gold", "Rainbow" }) do
		local c = { 0, 0, 0, 0, 0, 0 }
		for _ = 1, 60000 do local f = L.rollFace(rng, tier); c[f] += 1 end
		for i = 1, 6 do c[i] = math.floor(c[i] / 600 + 0.5) end
		log(tier, table.concat(c, "% "))
	end
	for r = 1, L.RANKS, 3 do log("rank", r, table.concat(L.diceSet(r), ",")) end
	log("rank", L.RANKS, table.concat(L.diceSet(L.RANKS), ","))
	local faces, luck = L.roll(rng, { "White", "Gold" })
	log("roll", table.concat(faces, "x"), "=", luck)
end
