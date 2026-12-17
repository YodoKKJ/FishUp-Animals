-- Swaps the old gun / crosshair icons for a 3D fishing-rod icon (a ViewportFrame with a real rod model).
-- Works on any ImageLabel/ImageButton that shows one of the old images, now or later, in the HUD or in the world.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local plr = Players.LocalPlayer
-- old image id -> which 3D icon replaces it
local OLD = { ["127366082699138"] = "rod", ["132571502435226"] = "rod", ["110796950457022"] = "bait" }
local KINDS = {
	rod = { folder = "RodModels", model = "Classic Rod", turn = CFrame.Angles(0, 0, math.rad(20)) },
	bait = { folder = "BaitModels", model = "Worm", turn = CFrame.Angles(0, math.rad(-25), math.rad(-12)) },
}

local templates = {}
local function buildTemplate(kind)
	local k = KINDS[kind]
	local folder = k and RS:WaitForChild(k.folder, 30)
	local src = folder and (folder:FindFirstChild(k.model) or folder:FindFirstChildWhichIsA("Model"))
	if not src then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "FishIcon"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Sparkles") or d:IsA("Light") or d:IsA("Script") then d:Destroy() end
	end
	-- lay the rod on a diagonal, handle bottom-left, tip top-right
	m:PivotTo(k.turn)
	m.Parent = vp
	local cf, size = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local extent = math.max(size.X, size.Y) * 0.5
	local dist = extent / math.tan(math.rad(15)) * 1.12
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0, -dist), cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

local function apply(img)
	if not (img:IsA("ImageLabel") or img:IsA("ImageButton")) then return end
	-- the strength counter shows a 💪 (MenuTilesClient), no rod under it
	if img.Name == "SpeedValueIcon" or img:FindFirstChild("Muscle") then
		img.Image = ""
		local old = img:FindFirstChild("FishIcon")
		if old then old:Destroy() end
		return
	end
	local id = tostring(img.Image):match("(%d+)")
	if not (id and OLD[id]) then return end
	local kind = OLD[id]
	templates[kind] = templates[kind] or buildTemplate(kind)
	local template = templates[kind]
	if not template then return end
	img.Image = ""
	if img:FindFirstChild("FishIcon") then return end
	local vp = template:Clone()
	vp.ZIndex = img.ZIndex
	vp.ImageTransparency = img.ImageTransparency
	vp.Parent = img
	vp.CurrentCamera = vp:FindFirstChildOfClass("Camera")
	img:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
		vp.ImageTransparency = img.ImageTransparency
	end)
	img:GetPropertyChangedSignal("ImageColor3"):Connect(function()
		vp.ImageColor3 = img.ImageColor3
	end)
end

local function watch(img)
	if not (img:IsA("ImageLabel") or img:IsA("ImageButton")) then return end
	apply(img)
	img:GetPropertyChangedSignal("Image"):Connect(function()
		if img.Image == "" then return end
		local id = tostring(img.Image):match("(%d+)")
		if id and OLD[id] then
			apply(img)
		else
			-- the label now shows something else: drop our rod icon
			local old = img:FindFirstChild("FishIcon")
			if old then old:Destroy() end
		end
	end)
end

local function hook(root)
	for _, d in ipairs(root:GetDescendants()) do watch(d) end
	root.DescendantAdded:Connect(watch)
end

hook(plr:WaitForChild("PlayerGui"))
hook(workspace)
