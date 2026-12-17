local Players = game:GetService("Players")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local EXTRA = {
	PetBag = "Panel",
}

local SKIP = {
	ShopGui = true,
}

local tracked = {}

local function shown(o)
	while o and o ~= playerGui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return o == playerGui
end

local function toTop(window)
	for _, d in ipairs(window:GetDescendants()) do
		if d:IsA("ScrollingFrame") then
			d.CanvasPosition = Vector2.zero
		end
	end
end

local function track(window)
	if tracked[window] then return end
	tracked[window] = true
	local open = shown(window)
	local queued = false
	local function check()
		queued = false
		local now = shown(window)
		if now and not open then
			toTop(window)
		end
		open = now
	end
	local function queue()
		if queued then return end
		queued = true
		task.defer(check)
	end
	local o = window
	while o and o ~= playerGui do
		if o:IsA("GuiObject") then
			o:GetPropertyChangedSignal("Visible"):Connect(queue)
		elseif o:IsA("LayerCollector") then
			o:GetPropertyChangedSignal("Enabled"):Connect(queue)
		end
		o = o.Parent
	end
end

local function scan(sg)
	if not sg:IsA("ScreenGui") or SKIP[sg.Name] then return end
	local extra = EXTRA[sg.Name] and sg:FindFirstChild(EXTRA[sg.Name])
	if extra then track(extra) end
	for _, d in ipairs(sg:GetDescendants()) do
		if d:IsA("GuiObject") and d:GetAttribute("SkinWindow") then track(d) end
	end
	sg.DescendantAdded:Connect(function(d)
		if d:IsA("GuiObject") and d:GetAttribute("SkinWindow") then
			task.defer(track, d)
		end
	end)
end

for _, sg in ipairs(playerGui:GetChildren()) do
	scan(sg)
end
playerGui.ChildAdded:Connect(scan)
