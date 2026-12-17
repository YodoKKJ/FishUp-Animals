return function(log)
	local MS = game:GetService("MaterialService")
	for _, v in ipairs(MS:GetDescendants()) do
		if v:IsA("MaterialVariant") then log("variant", v.Name, v.BaseMaterial.Name, v.StudsPerTile, v.ColorMap) end
	end
	for _, prop in ipairs({ "PlasticName", "SmoothPlasticName", "MudName", "GrassName", "SlateName", "SandName" }) do
		local ok, v = pcall(function() return MS[prop] end)
		if ok then log(prop, v) end
	end
	log("Use2022", pcall(function() return MS.Use2022Materials end))
	-- what variant names are used by parts
	local used = {}
	for _, p in ipairs(workspace.GameWorld:GetDescendants()) do
		if p:IsA("BasePart") and p.MaterialVariant ~= "" then used[p.MaterialVariant .. "/" .. p.Material.Name] = (used[p.MaterialVariant .. "/" .. p.Material.Name] or 0) + 1 end
	end
	for k, v in pairs(used) do log("used", k, v) end
	local surf = {}
	for _, p in ipairs(workspace.GameWorld.Terrace:GetDescendants()) do
		if p:IsA("BasePart") then surf[p.TopSurface.Name .. "/" .. p.Material.Name] = (surf[p.TopSurface.Name .. "/" .. p.Material.Name] or 0) + 1 end
	end
	for k, v in pairs(surf) do log("terrace top", k, v) end
end
