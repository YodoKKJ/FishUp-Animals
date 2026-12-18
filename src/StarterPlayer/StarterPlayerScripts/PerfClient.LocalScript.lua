-- PerfClient: lighter effects on phones and low graphics settings.
-- Decides "LowFx" (touch-only device, or graphics quality set to 1-3) and publishes it as the
-- LocalPlayer attribute "LowFx" (and _G.LowFx) so other client scripts can read it.
-- While LowFx is on:
--   * continuous ParticleEmitters in the workspace emit at RATE_K of their rate (bursts made with :Emit() are untouched)
--   * PointLights / SpotLights / SurfaceLights on animals, rods and rod auras are turned off
-- The fishing reveal (ShotScene: "Shot*" emitters, "MutationShot" folder) keeps its full effects.
-- Testing on PC: set the workspace attribute ForceLowFx = true / false during Play (nil = automatic).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local plr = Players.LocalPlayer

local RATE_K = 0.4
local LOW_QUALITY = 3 -- SavedQualityLevel 1..3 counts as low

local lowFx = false
local tracked = {} -- [emitter] = { base = number, set = number, conn = RBXScriptConnection }
local darkLights = setmetatable({}, { __mode = "k" }) -- [light] = true (lights we turned off)
local addedConn

-- ===== deciding =====
local function qualityLevel()
	local n
	pcall(function()
		local q = UserSettings().GameSettings.SavedQualityLevel
		n = q and q.Value or nil
	end)
	if n and n > 0 then return n end -- 0 = Automatic
	pcall(function()
		local q = settings().Rendering.QualityLevel
		local v = q and q.Value or 0
		-- Enum.QualityLevel: Automatic = 0, Level01..Level21
		if v > 0 then n = math.ceil(v / 2.1) end
	end)
	return n
end

local function wantLow()
	local forced = workspace:GetAttribute("ForceLowFx")
	if forced ~= nil then return forced == true end
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then return true end
	local q = qualityLevel()
	return q ~= nil and q <= LOW_QUALITY
end

-- ===== which things to touch =====
local function isReveal(e)
	if e.Name:sub(1, 4) == "Shot" or e.Name:sub(1, 3) == "Mut" then return true end
	local p = e.Parent
	for _ = 1, 6 do
		if not p or p == workspace then break end
		if p.Name == "MutationShot" or p.Name == "RevealLabel" then return true end
		p = p.Parent
	end
	return false
end

-- lights on animals (AnimalZone/AnimalTier), rods (Rod/Gun attribute) and the rod auras
local function isDecorLight(l)
	if l.Name == "RodAuraLight" then return true end
	local p = l.Parent
	for _ = 1, 8 do
		if not p or p == workspace then return false end
		if p.Name == "RodAuras" or p.Name == "RodAura" then return true end
		if p.Name == "MutationShot" then return false end
		if p:GetAttribute("AnimalZone") ~= nil or p:GetAttribute("AnimalTier") ~= nil
			or p:GetAttribute("Rod") ~= nil or p:GetAttribute("Gun") ~= nil or p:GetAttribute("Aura") ~= nil then
			return true
		end
		p = p.Parent
	end
	return false
end

-- ===== applying =====
local function slowEmitter(e)
	if tracked[e] or not e:IsDescendantOf(workspace) then return end
	if e.Rate <= 0 or isReveal(e) then return end
	local t = { base = e.Rate }
	t.set = t.base * RATE_K
	tracked[e] = t
	e.Rate = t.set
	-- another script changed the rate: take it as the new base and scale it again
	t.conn = e:GetPropertyChangedSignal("Rate"):Connect(function()
		if math.abs(e.Rate - t.set) < 1e-3 then return end
		t.base = e.Rate
		t.set = t.base * RATE_K
		e.Rate = t.set
	end)
	-- left the workspace (destroyed or parked): give the rate back and forget it; it is scaled again if it returns
	t.anc = e.AncestryChanged:Connect(function()
		if e:IsDescendantOf(workspace) or tracked[e] ~= t then return end
		t.conn:Disconnect()
		t.anc:Disconnect()
		tracked[e] = nil
		if math.abs(e.Rate - t.set) < 1e-3 then e.Rate = t.base end
	end)
end

local function darken(l)
	if darkLights[l] or not l.Enabled or not isDecorLight(l) then return end
	darkLights[l] = true
	l.Enabled = false
end

local function consider(d)
	if d:IsA("ParticleEmitter") then
		-- deferred: the creator usually sets Rate and the other properties right after parenting
		task.defer(function() if lowFx and d.Parent then slowEmitter(d) end end)
	elseif d:IsA("Light") then
		task.defer(function() if lowFx and d.Parent then darken(d) end end)
	end
end

local function scanAll()
	local list = workspace:GetDescendants()
	for i, d in ipairs(list) do
		if not lowFx then return end
		if d:IsA("ParticleEmitter") then slowEmitter(d)
		elseif d:IsA("Light") then darken(d) end
		if i % 4000 == 0 then task.wait() end
	end
end

local function restore()
	for e, t in pairs(tracked) do
		t.conn:Disconnect()
		t.anc:Disconnect()
		if e.Parent and math.abs(e.Rate - t.set) < 1e-3 then e.Rate = t.base end
	end
	table.clear(tracked)
	for l in pairs(darkLights) do
		if l.Parent then l.Enabled = true end
	end
	table.clear(darkLights)
end

local function setLow(on)
	if on == lowFx then return end
	lowFx = on
	plr:SetAttribute("LowFx", on)
	_G.LowFx = on
	if on then
		addedConn = workspace.DescendantAdded:Connect(consider)
		task.spawn(scanAll)
	else
		if addedConn then addedConn:Disconnect() addedConn = nil end
		restore()
	end
end

plr:SetAttribute("LowFx", false)
_G.LowFx = false

local function refresh() setLow(wantLow()) end
refresh()
workspace:GetAttributeChangedSignal("ForceLowFx"):Connect(refresh)
pcall(function() UIS:GetPropertyChangedSignal("KeyboardEnabled"):Connect(refresh) end)
pcall(function()
	UserSettings().GameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refresh)
end)
