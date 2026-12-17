local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("TrainingBonus")
local gui = plr:WaitForChild("PlayerGui"):WaitForChild("TrainingBonusUI", math.huge)
local floating = gui:WaitForChild("FloatingBonus")
local button = floating:WaitForChild("Bonus")
local title = button:WaitForChild("Multiplier")
local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", button)
local rng = Random.new()
local COLOURS = {
	Color3.fromRGB(70, 210, 90),
	Color3.fromRGB(40, 200, 220),
	Color3.fromRGB(60, 130, 255),
	Color3.fromRGB(150, 90, 255),
	Color3.fromRGB(255, 90, 200),
	Color3.fromRGB(255, 150, 30),
	Color3.fromRGB(255, 60, 60),
}

local id
local waiting = false
local started, duration = 0, 1
local startPosition = UDim2.new()
local opacity = 0
local endingAt, endingOpacity = nil, 0

local layers = {}
for _, o in ipairs({ button, table.unpack(button:GetDescendants()) }) do
	if o:IsA("GuiObject") then
		table.insert(layers, { o, "BackgroundTransparency", o.BackgroundTransparency })
		if o:IsA("TextLabel") or o:IsA("TextButton") then table.insert(layers, { o, "TextTransparency", o.TextTransparency }) end
		if o:IsA("ImageLabel") then table.insert(layers, { o, "ImageTransparency", o.ImageTransparency }) end
	elseif o:IsA("UIStroke") then
		table.insert(layers, { o, "Transparency", o.Transparency })
	end
end

local function paint(alpha)
	opacity = math.clamp(alpha, 0, 1)
	for _, layer in ipairs(layers) do
		layer[1][layer[2]] = layer[3] + (1 - layer[3]) * opacity
	end
end

local function finish()
	id = nil
	waiting = false
	button.Active = false
	if button.Visible and not endingAt then
		endingAt = workspace:GetServerTimeNow()
		endingOpacity = opacity
	end
end

remote.OnClientEvent:Connect(function(d)
	if type(d) ~= "table" then return end
	if d.Action == "Show" then
		id = d.Id
		waiting = false
		title.Text = (string.format("%.1f", d.Multiplier):gsub("%.0$", "")) .. "x"
		local step = math.clamp((d.Multiplier - 2) / 2, 0, 1) * (#COLOURS - 1)
		button.BackgroundColor3 = COLOURS[math.floor(step + 0.5) + 1]
		floating.Position = UDim2.fromScale(rng:NextNumber(0.3, 0.7), rng:NextNumber(0.42, 0.7))
		started = workspace:GetServerTimeNow()
		duration = math.max(0.1, d.Expires - started)
		startPosition = floating.Position
		endingAt = nil
		paint(0)
		button.Visible = true
		button.Active = true
		local v = workspace.CurrentCamera.ViewportSize
		local size = math.clamp(math.min(v.X / 1400, v.Y / 850), 0.65, 1)
		scale.Scale = size * 0.6
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = size }):Play()
	elseif d.Action == "Claimed" then
		local s = scale.Scale
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = s * 1.25 }):Play()
		finish()
	else
		finish()
	end
end)

local function claim()
	if id and not waiting and button.Visible then
		waiting = true
		remote:FireServer(id)
	end
end
button.Activated:Connect(claim)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.ButtonX then claim() end
end)

RunService.Heartbeat:Connect(function()
	if not button.Visible then return end
	local now = workspace:GetServerTimeNow()
	if plr:GetAttribute("OnTreadmill") ~= true then finish() end
	local progress = math.clamp((now - started) / duration, 0, 1)
	floating.Position = startPosition - UDim2.fromScale(0, 0.17 * progress)
	local alpha = math.clamp((progress - 0.64) / 0.36, 0, 1)
	if endingAt then
		alpha = math.max(alpha, endingOpacity + (1 - endingOpacity) * math.clamp((now - endingAt) / 0.2, 0, 1))
	end
	paint(alpha)
	if opacity >= 1 then
		button.Visible = false
		button.Active = false
		id = nil
		waiting = false
	end
end)
