return function(log)
	local f = game.ReplicatedStorage:FindFirstChild("DummyLevels")
	log("DummyLevels", f and #f:GetChildren())
	local m = f and f:FindFirstChild("Level01")
	local function dump(o, ind)
		for _, c in ipairs(o:GetChildren()) do
			local extra = ""
			if c:IsA("BasePart") then extra = ("%s %s %s"):format(c.ClassName, tostring(c.Size), tostring(c.Position)) end
			log(ind .. c.Name, c.ClassName, extra)
			if ind:len() < 6 and not c:IsA("BasePart") then dump(c, ind .. "  ") end
		end
	end
	if m then log("pivot", tostring(m:GetPivot().Position), "primary", m.PrimaryPart and m.PrimaryPart.Name) dump(m, "") end
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == "TargetDummy" then n += 1 if n == 1 then log("in world:", d:GetFullName(), tostring(d:GetPivot().Position)) end end
	end
	log("TargetDummy count", n)
	for _, s in ipairs(game.ServerScriptService:GetDescendants()) do
		if s:IsA("LuaSourceContainer") and s.Source:find("DummyLevels") then log("uses DummyLevels:", s:GetFullName()) end
	end
	return "ok"
end
