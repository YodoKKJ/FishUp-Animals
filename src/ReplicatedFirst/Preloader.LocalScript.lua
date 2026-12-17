local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BATCH = 12

local MAX_WAIT = 180

local seen = {}

local function dedupe(list, id)
	if type(id) ~= "string" or id == "" or seen[id] then return end
	seen[id] = true
	list[#list + 1] = id
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

do
	local me = game:GetService("Players").LocalPlayer
	local waitUntil = os.clock() + 90
	while me:GetAttribute("LoadingComplete") ~= true and os.clock() < waitUntil do
		task.wait(0.25)
	end
end

local startedAt = os.clock()

local queue
do
	local shared = ReplicatedStorage:WaitForChild("Shared", 30)
	local module = shared and shared:WaitForChild("AssetQueue", 30)
	if module then
		local ok, q = pcall(require, module)
		if ok and type(q) == "table" then queue = q end
	end
end

local function proxy(entry)
	local kind, id = entry:match("^(%a)|(.+)$")
	if not kind then return entry end
	if kind == "m" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.FileMesh
		m.MeshId = id
		return m
	elseif kind == "a" then
		local a = Instance.new("Animation")
		a.AnimationId = id
		return a
	elseif kind == "s" then
		local snd = Instance.new("Sound")
		snd.SoundId = id
		return snd
	end
	return id
end

local function pull(list, uncapped)
	local done = 0
	for index = 1, #list, BATCH do
		if not uncapped and os.clock() - startedAt > MAX_WAIT then return done, true end

		local batch = table.create(BATCH)
		for offset = index, math.min(index + BATCH - 1, #list) do
			batch[#batch + 1] = proxy(list[offset])
		end

		pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
		for _, item in ipairs(batch) do
			if typeof(item) == "Instance" then item:Destroy() end
		end
		done = done + #batch
		task.wait()
		if queue then
			while queue.busy() do task.wait(0.05) end
		end
	end
	return done, false
end

local manifest = ReplicatedStorage:WaitForChild("AssetManifest", 30)

if not (manifest and manifest:IsA("Folder")) then
	local list = {}
	for _, root in ipairs({ Workspace, ReplicatedStorage }) do
		for _, o in ipairs(root:GetDescendants()) do
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then dedupe(list, o.Image)
			elseif o:IsA("Decal") or o:IsA("Texture") then dedupe(list, o.Texture)
			elseif o:IsA("MeshPart") then dedupe(list, o.MeshId ~= "" and ("m|" .. o.MeshId) or nil)
			elseif o:IsA("SpecialMesh") then dedupe(list, o.MeshId ~= "" and ("m|" .. o.MeshId) or nil)
			elseif o:IsA("Sound") then dedupe(list, o.SoundId ~= "" and ("s|" .. o.SoundId) or nil)
			end
		end
	end
	local done = pull(list)
	warn(("[Load] no manifest - loaded %d assets as fallback"):format(done))
	return
end

local layers = manifest:GetChildren()
table.sort(layers, function(a, b) return a.Name < b.Name end)

local animalLayers = {}
for _, value in ipairs(layers) do
	local zone = tonumber(value.Name:match("_animals_z(%d+)$"))
	if zone then
		animalLayers[zone] = value
	else
		local list = {}
		for id in value.Value:gmatch("[^\n]+") do dedupe(list, id) end

		local _, ranOut = pull(list)
		if ranOut then
			warn(("[Load] stopped after %ds at layer %s"):format(MAX_WAIT, value.Name))
			break
		end
	end
end


if next(animalLayers) == nil then return end

local zoneAt
do
	local ok, cfg = pcall(require, ReplicatedStorage:WaitForChild("GameConfig", 30))
	if ok and type(cfg) == "table" then zoneAt = cfg.zoneAt end
end

local function loadAnimals(zone)
	local value = animalLayers[zone]
	if not value then return end
	animalLayers[zone] = nil
	local list = {}
	for id in value.Value:gmatch("[^\n]+") do dedupe(list, id) end
	pull(list, true)
end

loadAnimals(1)

local player = game:GetService("Players").LocalPlayer
while zoneAt and next(animalLayers) ~= nil do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local ok, zone = pcall(zoneAt, root.Position.Z)
		if ok and zone then loadAnimals(zone) end
	end
	task.wait(2)
end
