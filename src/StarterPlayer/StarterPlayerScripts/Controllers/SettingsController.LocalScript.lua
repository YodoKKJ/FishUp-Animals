local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Config = require(ReplicatedStorage.Shared.Config)

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local remote = ReplicatedStorage.Remotes:WaitForChild("Settings")

local K = UIKit.Palette
local S = table.clone(Config.DefaultSettings)

local baseVolume = setmetatable({}, { __mode = "k" })

local function scaleFor(sound)
	local on = S.SFX
	if sound:HasTag("Music") or sound:GetAttribute("Music") == true then on = S.Music end
	if not on then return 0 end
	return math.clamp(S.Volume, 0, 1)
end

local function applyToSound(sound)
	if baseVolume[sound] == nil then baseVolume[sound] = sound.Volume end
	sound.Volume = baseVolume[sound] * scaleFor(sound)
end

local function applyAll()
	for sound in pairs(baseVolume) do
		if sound.Parent then applyToSound(sound) end
	end
end

local function hook(inst)
	if inst:IsA("Sound") then
		applyToSound(inst)
	end
end

local SoundService = game:GetService("SoundService")
for _, root in ipairs({ workspace, PlayerGui, SoundService }) do
	root.DescendantAdded:Connect(hook)
	for _, d in ipairs(root:GetDescendants()) do hook(d) end
end

local function startMusic()
	local music = Config.Sounds and Config.Sounds.Music
	local tracks = music and music.Tracks or {}
	if #tracks == 0 then return end
	local order = table.clone(tracks)
	local rng = Random.new()
	local function shuffle()
		if not music.Shuffle then return end
		for i = #order, 2, -1 do
			local j = rng:NextInteger(1, i)
			order[i], order[j] = order[j], order[i]
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Music"
	local sound = Instance.new("Sound")
	sound.Name = "Track"
	sound:SetAttribute("Music", true)
	sound.Volume = music.Volume or 0.5
	sound.Parent = folder
	folder.Parent = PlayerGui
	local index = 0
	local function nextTrack()
		index += 1
		if index > #order then
			index = 1
			shuffle()
		end
		local id = order[index]
		sound.SoundId = type(id) == "number" and ("rbxassetid://" .. id) or tostring(id)
		sound:Play()
	end
	sound.Ended:Connect(nextTrack)
	shuffle()
	nextTrack()
end

local screen = PlayerGui:WaitForChild("SettingsPanel", math.huge)
local root = screen:WaitForChild("Settings")
local _, panel = UIKit.adoptWindow(root)

local controls = {}

local function toggle(key)
	local row = root:FindFirstChild("Row_" .. key)
	local b = row and row:FindFirstChild("Toggle")
	if not b then return end
	local label = b:FindFirstChild("Label")
	local onWord = b:GetAttribute("OnText") or "ON"
	local offWord = b:GetAttribute("OffText") or "OFF"
	UIKit.adoptBlock(b)
	UIKit.reactToCursor(b, true)
	b.Activated:Connect(function()
		remote:FireServer("set", key, not S[key])
	end)
	controls[key] = function(v)
		if label then label.Text = v and onWord or offWord end
		UIKit.repaint(b, v and K.ready or K.close)
	end
end

local function volume()
	local row = root:FindFirstChild("Row_Volume")
	if not row then return end
	local function step(name, delta)
		local b = row:FindFirstChild(name)
		if not b then return end
		UIKit.adoptBlock(b)
		UIKit.reactToCursor(b, true)
		b.Activated:Connect(function()
			remote:FireServer("set", "Volume", math.clamp(S.Volume + delta, 0, 1))
		end)
	end
	step("Minus", -0.1)
	step("Plus", 0.1)
	local value = row:FindFirstChild("Value")
	controls.Volume = function(v)
		if value then value.Text = ("%d%%"):format(math.floor(v * 100 + 0.5)) end
	end
end

toggle("Music")
toggle("SFX")
volume()
toggle("HideOwnPets")
toggle("HideOtherPets")

local HIDEABLE = { "BillboardGui", "SurfaceGui", "ParticleEmitter", "Beam", "Trail", "Highlight", "Light" }
local petFolder

local function petHidden(model)
	local owner = tonumber(model:GetAttribute("OwnerUserId"))
	if owner == LocalPlayer.UserId then return S.HideOwnPets == true end
	return S.HideOtherPets == true
end

local function hidePart(d, hide)
	if d:IsA("BasePart") or d:IsA("Decal") then
		d.LocalTransparencyModifier = hide and 1 or 0
		return
	end
	for _, class in ipairs(HIDEABLE) do
		if d:IsA(class) then
			local was = d:GetAttribute("PetHideWas")
			if hide then
				if was == nil then d:SetAttribute("PetHideWas", d.Enabled) end
				d.Enabled = false
			elseif was ~= nil then
				d.Enabled = was
				d:SetAttribute("PetHideWas", nil)
			end
			return
		end
	end
end

local function applyPet(model, force)
	if not model:IsA("Model") then return end
	local hide = petHidden(model)
	if not force and (model:GetAttribute("PetHidden") == true) == hide then return end
	model:SetAttribute("PetHidden", hide)
	for _, d in ipairs(model:GetDescendants()) do hidePart(d, hide) end
end

local function applyPets()
	if not petFolder then return end
	for _, m in ipairs(petFolder:GetChildren()) do applyPet(m) end
end

local function watchPet(model)
	if not model:IsA("Model") then return end
	model:GetAttributeChangedSignal("OwnerUserId"):Connect(function() applyPet(model) end)
	model.DescendantAdded:Connect(function(d)
		if model:GetAttribute("PetHidden") == true then hidePart(d, true) end
	end)
	applyPet(model, true)
end

task.spawn(function()
	local map = workspace:WaitForChild("GameWorld", 60)
	petFolder = map and map:WaitForChild("PlacedAnimals", 60)
	if not petFolder then return end
	petFolder.ChildAdded:Connect(watchPet)
	for _, m in ipairs(petFolder:GetChildren()) do watchPet(m) end
end)

local function render()
	for key, fn in pairs(controls) do fn(S[key]) end
end

remote.OnClientEvent:Connect(function(kind, data)
	if kind ~= "state" or type(data) ~= "table" then return end
	for k, v in pairs(data) do S[k] = v end
	render()
	applyAll()
	applyPets()
end)

local bus = ReplicatedStorage.Remotes:WaitForChild("OpenPanel")
bus.Event:Connect(function(id)
	if id == "Settings" then
		if panel.isOpen() then panel.close() else panel.open() end
	elseif panel.isOpen() then
		panel.close()
	end
end)

render()
remote:FireServer("get")
startMusic()
