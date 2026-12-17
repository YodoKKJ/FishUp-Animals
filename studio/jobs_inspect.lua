return function(log)
	local RS = game.ReplicatedStorage
	for _, name in ipairs({"Wooden Pistol","Hunter Rifle","Desert Sniper"}) do
		local m = RS.RodModels[name]
		local h, t = m:FindFirstChild("Handle"), m:FindFirstChild("Tip")
		local attrs = {}
		for k,v in pairs(m:GetAttributes()) do table.insert(attrs, k.."="..tostring(v)) end
		local cf, size = m:GetBoundingBox()
		log(name, "attrs:", table.concat(attrs, ","), "parts:", #m:GetChildren(), "bbox:", tostring(size), "scale:", m:GetScale(), "primary:", m.PrimaryPart and m.PrimaryPart.Name)
		if h then
			local rel = h.CFrame:ToObjectSpace(t.CFrame)
			log("  Handle size", tostring(h.Size), "R", tostring(h.CFrame.RightVector), "U", tostring(h.CFrame.UpVector), "L", tostring(h.CFrame.LookVector))
			log("  Tip size", tostring(t.Size), "relPos", tostring(rel.Position), "tipUp(world)", tostring(t.CFrame.UpVector))
		end
		for _, d in ipairs(m:GetDescendants()) do
			if not d:IsA("BasePart") then log("  nonpart:", d.ClassName, d.Name) end
		end
	end
	local b = RS.BaitModels["Basic Bullet"]
	local at = {} for k,v in pairs(b:GetAttributes()) do table.insert(at, k.."="..tostring(v)) end
	log("bait attrs", table.concat(at, ","))
	-- where are displays / gun shop
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and (d.Name:find("^Display_") or d.Name == "Guns") then log("ws model:", d:GetFullName()) end
	end
	return "done"
end
