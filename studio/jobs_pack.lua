return function(log)
	local IS = game:GetService("InsertService")
	local ok, obj = pcall(function() return IS:LoadLocalAsset("C:/Users/bedus/Downloads/free staffs + vfx.rbxm") end)
	if not ok then return "LoadLocalAsset failed: " .. tostring(obj) end
	local f = game.ServerStorage:FindFirstChild("VfxPack")
	if f then f:Destroy() end
	obj.Name = "VfxPack"
	obj.Parent = game.ServerStorage
	local function dump(inst, ind)
		for _, c in ipairs(inst:GetChildren()) do
			local s = ind .. c.Name .. " [" .. c.ClassName .. "]"
			if c:IsA("ParticleEmitter") then
				s ..= (" tex=%s rate=%s life=%s-%s speed=%s-%s lightEm=%s"):format(c.Texture, c.Rate, c.Lifetime.Min, c.Lifetime.Max, c.Speed.Min, c.Speed.Max, c.LightEmission)
			elseif c:IsA("BasePart") then
				s ..= " size=" .. tostring(c.Size)
			end
			log(s)
			dump(c, ind .. "  ")
		end
	end
	dump(obj, "")
	return "loaded"
end
