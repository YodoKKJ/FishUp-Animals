local RunService = game:GetService("RunService")
local Mutations = require(script.Parent:WaitForChild("MutationConfig"))

local M = {}

local rainbows = {}
local loop

local function onScreen(label)
	local o = label
	while o do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") then return o.Enabled end
		o = o.Parent
	end
	return false
end

local function rainbowSeq(shift)
	local keys = {}
	for i = 0, 6 do
		local u = i / 6
		keys[#keys + 1] = ColorSequenceKeypoint.new(u, Color3.fromHSV((u * 0.85 + shift) % 1, 0.75, 1))
	end
	return ColorSequence.new(keys)
end

local function startLoop()
	if loop then return end
	loop = RunService.RenderStepped:Connect(function()
		local shift = (os.clock() * 0.35) % 1
		local seq = rainbowSeq(shift)
		local any = false
		for g in pairs(rainbows) do
			if g.Parent then
				any = true
				local label = g.Parent
				if label:IsA("GuiObject") and onScreen(label) then g.Color = seq end
			else
				rainbows[g] = nil
			end
		end
		if not any then
			loop:Disconnect()
			loop = nil
		end
	end)
end

function M.style(label, id)
	local old = label:FindFirstChild("MutationGradient")
	if old then
		rainbows[old] = nil
		old:Destroy()
	end
	local def = id and Mutations.byId(id)
	if not def then return end
	label.TextColor3 = Color3.new(1, 1, 1)
	local g = Instance.new("UIGradient")
	g.Name = "MutationGradient"
	if id == "Rainbow" then
		g.Color = rainbowSeq(0)
		g.Parent = label
		rainbows[g] = true
		startLoop()
		return
	end
	local light = def.light or Color3.new(1, 1, 1)
	local deep = (def.glow or def.dark or light)
	local bottom = light:Lerp(deep, 0.6)
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, light:Lerp(Color3.new(1, 1, 1), 0.25)),
		ColorSequenceKeypoint.new(0.5, light),
		ColorSequenceKeypoint.new(1, bottom),
	})
	g.Rotation = 90
	g.Parent = label
end

return M
