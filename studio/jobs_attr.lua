return function(log)
	local d = workspace.GameWorld.Treadmills.Mill_Pen_C.TargetDummy
	for _, p in ipairs(d:GetDescendants()) do
		local a = p:GetAttributes()
		local s = ""
		for k, v in pairs(a) do s ..= k .. "=" .. tostring(v) .. " " end
		if s ~= "" or p:IsA("Attachment") then log(p:GetFullName(), p.ClassName, s, p:IsA("Attachment") and tostring(p.Position) or "") end
	end
	for k, v in pairs(d:GetAttributes()) do log("model attr", k, v) end
	local lv = game.ReplicatedStorage.DummyLevels.Level01
	log("L01 pivot", lv:GetPivot(), "hinge", lv.Body.Hinge.CFrame)
end
