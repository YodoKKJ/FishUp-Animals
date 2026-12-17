local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)

local Sfx = {}

local function entryOf(name)
	local sounds = Config.Sounds or {}
	return (sounds.Ui or {})[name] or (sounds.Game or {})[name]
end

local function idOf(entry)
	local id = entry and entry.id
	if type(id) == "number" then
		return id > 0 and "rbxassetid://" .. math.floor(id) or nil
	end
	if type(id) ~= "string" or id == "" or id == "0" then return nil end
	if string.match(id, "^%d+$") then return "rbxassetid://" .. id end
	return id
end

local function build(name, parent)
	local entry = entryOf(name)
	local id = idOf(entry)
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "Sfx_" .. name
	sound.SoundId = id
	sound.PlaybackSpeed = entry.pitch or 1
	sound.Looped = entry.looped == true

	sound.Volume = entry.volume or 0.5
	sound.Parent = parent
	return sound
end

local uiFolder = nil
local pool = {}

local function uiHome()
	if uiFolder and uiFolder.Parent then
		return uiFolder
	end
	local player = Players.LocalPlayer
	local gui = player and player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return nil
	end
	uiFolder = Instance.new("Folder")
	uiFolder.Name = "Sfx"
	uiFolder.Parent = gui
	return uiFolder
end

function Sfx.play(name)
	if not RunService:IsClient() then
		return
	end
	local home = uiHome()
	if not home then
		return
	end
	local sound = pool[name]
	if not sound or not sound.Parent then
		sound = build(name, home)
		pool[name] = sound
	end
	if sound then
		sound.TimePosition = 0
		sound:Play()
	end
end

return Sfx
