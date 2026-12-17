return function(log)
	local mills = workspace.GameWorld.Treadmills
	for _, m in ipairs(mills:GetChildren()) do
		local d = m:FindFirstChild("TargetDummy")
		local pad = m:FindFirstChild("PullPad", true)
		local bar = m:FindFirstChild("Bar", true)
		local cf, size = d:GetBoundingBox()
		log(m.Name, "dummy at", cf.Position, "size", size, "pad", pad and pad.Position, "bar", bar and bar.Position)
	end
	local d = mills:GetChildren()[1].TargetDummy
	local function dump(inst, ind)
		for _, c in ipairs(inst:GetChildren()) do
			local s = ind .. c.Name .. " " .. c.ClassName
			if c:IsA("BasePart") then s ..= " " .. tostring(c.Size) .. " @" .. tostring(c.Position) end
			if #ind < 4 then log(s) end
			if (c:IsA("Model") or c:IsA("Folder")) and #ind < 4 then dump(c, ind .. "  ") end
		end
	end
	dump(d, "")
	log("pivot", d:GetPivot(), "hinge", d.Body.PrimaryPart.CFrame)
	local lv = game.ReplicatedStorage:FindFirstChild("DummyLevels")
	log("levels", lv and #lv:GetChildren())
	for _, c in ipairs(mills:GetChildren()[1]:GetChildren()) do log("mill child", c.Name, c.ClassName) end
end
