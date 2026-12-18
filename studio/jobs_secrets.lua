-- Placeholder models for the secret animals (one per band of zones, see CatchRolls.SECRET_BANDS).
-- A glowing cube with "?" on every face. Swap each model for a real one later (keep the name).
return function(log)
	local Rolls = require(game.ReplicatedStorage.CatchRolls)
	local root = game.ReplicatedStorage:FindFirstChild("SpecialEggs")
	local folder = root:FindFirstChild("Secrets") or Instance.new("Folder")
	folder.Name = "Secrets"
	folder.Parent = root
	local animals = folder:FindFirstChild("Animals") or Instance.new("Folder")
	animals.Name = "Animals"
	animals.Parent = folder
	for _, b in ipairs(Rolls.SECRET_BANDS) do
		local old = animals:FindFirstChild(b.species)
		if old and not old:GetAttribute("Placeholder") then
			log("kept real model " .. b.species)
			continue
		end
		if old then old:Destroy() end
		local m = Instance.new("Model")
		m.Name = b.species
		local rootPart = Instance.new("Part")
		rootPart.Name = "RootPart"
		rootPart.Size = Vector3.new(0.1, 0.1, 0.1)
		rootPart.Transparency = 1
		rootPart.Anchored = true
		rootPart.CanCollide = false
		rootPart.CFrame = CFrame.new(0, 0.8, 0)
		rootPart.Parent = m
		local front = Instance.new("Attachment")
		front.Name = "DisplayFront"
		front.Position = Vector3.new(0, 0, -0.8)
		front.Parent = rootPart
		local cube = Instance.new("Part")
		cube.Name = "body_cube"
		cube.Size = Vector3.new(1.6, 1.6, 1.6)
		cube.CFrame = CFrame.new(0, 0.8, 0)
		cube.Color = b.color
		cube.Material = Enum.Material.SmoothPlastic
		cube.Anchored = true
		cube.CanCollide = false
		cube.Parent = m
		for _, face in ipairs(Enum.NormalId:GetEnumItems()) do
			local g = Instance.new("SurfaceGui")
			g.Name = "Mark_" .. face.Name
			g.Face = face
			g.LightInfluence = 0
			g.CanvasSize = Vector2.new(200, 200)
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Text = "?"
			t.TextScaled = true
			t.Font = Enum.Font.FredokaOne
			t.TextColor3 = Color3.new(1, 1, 1)
			local st = Instance.new("UIStroke")
			st.Thickness = 6
			st.Color = Color3.fromRGB(20, 10, 30)
			st.Parent = t
			t.Parent = g
			g.Parent = cube
		end
		local light = Instance.new("PointLight")
		light.Color = b.color
		light.Brightness = 2
		light.Range = 8
		light.Parent = cube
		m.PrimaryPart = rootPart
		m:SetAttribute("Design", "StudsBlock")
		m:SetAttribute("Zone", b.from)
		m:SetAttribute("Rarity", "Legendary")
		m:SetAttribute("Species", b.species)
		m:SetAttribute("RootPart", "RootPart")
		m:SetAttribute("SpecialEgg", "Secrets")
		m:SetAttribute("Placeholder", true)
		m.Parent = animals
		log("made " .. b.species)
	end
	return "ok"
end
