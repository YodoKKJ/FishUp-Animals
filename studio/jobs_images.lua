return function(log)
	local seen, order = {}, {}
	local function add(id, where)
		if type(id) ~= "string" or not id:match("%d") then return end
		local n = id:match("(%d+)")
		if not seen[n] then seen[n] = {} table.insert(order, n) end
		if #seen[n] < 4 then table.insert(seen[n], where) end
	end
	for _, root in ipairs({ game.StarterGui, game.ReplicatedStorage, game.StarterPack, game.ReplicatedFirst, workspace, game.ServerStorage, game.StarterPlayer }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then add(d.Image, d:GetFullName())
			elseif d:IsA("Tool") then add(d.TextureId, d:GetFullName() .. " [Tool]")
			elseif d:IsA("Decal") or d:IsA("Texture") then
				if not d:FindFirstAncestor("AnimalLibrary") and not d:FindFirstAncestor("Zones") then add(d.Texture, d:GetFullName()) end
			elseif d:IsA("LuaSourceContainer") then
				for id in d.Source:gmatch("rbxassetid://(%d+)") do add("rbxassetid://" .. id, d:GetFullName() .. " [src]") end
			end
		end
	end
	for i, n in ipairs(order) do log(i, n, table.concat(seen[n], " | ")) end
	return #order
end
