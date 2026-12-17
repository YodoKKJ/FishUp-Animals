return function(log)
	local sps = game.StarterPlayer.StarterPlayerScripts
	if not sps:FindFirstChild("FishIconClient") then
		local s = Instance.new("LocalScript") s.Name = "FishIconClient" s.Parent = sps log("created FishIconClient")
	end
	-- static rod icon on the loading screen (it shows before any client script runs)
	local icon = game.ReplicatedFirst.Loading.LoadingScreen.Backdrop.Content.Icon
	icon.Image = ""
	local old = icon:FindFirstChild("FishIcon") if old then old:Destroy() end
	local src = game.ReplicatedStorage.RodModels["Classic Rod"]
	local vp = Instance.new("ViewportFrame")
	vp.Name = "FishIcon" vp.BackgroundTransparency = 1 vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(200, 200, 200) vp.LightColor = Color3.new(1, 1, 1) vp.LightDirection = Vector3.new(-1, -1.5, -1)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("ParticleEmitter") or d:IsA("Sparkles") then d:Destroy() end end
	m:PivotTo(CFrame.Angles(0, 0, math.rad(20)))
	m.Parent = vp
	local cf, size = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local dist = math.max(size.X, size.Y) * 0.5 / math.tan(math.rad(15)) * 1.12
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0, -dist), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = icon
	return "ok " .. icon:GetFullName()
end
