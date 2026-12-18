-- Promo codes UI: a "CODES" pill in the game top bar (next to Settings and Bag, right of the
-- Roblox buttons) that opens a small window with a TextBox and a REDEEM button.
-- Server side: ServerScriptService.CodesService (Remotes.RedeemCode).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("RedeemCode")

local Sfx
pcall(function() Sfx = require(RS:WaitForChild("Shared"):WaitForChild("Sfx")) end)
local function sound(name)
	if Sfx then pcall(Sfx.play, name) end
end

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(20, 16, 28)
local WHITE = Color3.new(1, 1, 1)
local WIN_W, WIN_H = 460, 300

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(0, 12)
	c.Parent = parent
	return c
end

local function stroke(parent, thick, color, border)
	local s = Instance.new("UIStroke")
	s.Thickness = thick
	s.Color = color or DARK
	if border then s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
	s.Parent = parent
	return s
end

local function gradient(parent, top, bottom)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

local function label(parent, text, size, pos, textSize)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.Text = text
	t.TextColor3 = WHITE
	t.TextSize = textSize
	t.Size = size
	t.Position = pos
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Parent = parent
	stroke(t, 2.5)
	return t
end

-- squash on press, like the other buttons of the game
local function bounce(button, scale)
	local s = Instance.new("UIScale")
	s.Parent = button
	local quick = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	button.MouseEnter:Connect(function() TweenService:Create(s, quick, { Scale = scale or 1.06 }):Play() end)
	button.MouseLeave:Connect(function() TweenService:Create(s, quick, { Scale = 1 }):Play() end)
	button.MouseButton1Down:Connect(function() TweenService:Create(s, quick, { Scale = 0.92 }):Play() end)
	button.MouseButton1Up:Connect(function() TweenService:Create(s, quick, { Scale = 1 }):Play() end)
end

---------------------------------------------------------------- window
local gui = Instance.new("ScreenGui")
gui.Name = "CodesGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 61
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui

local dim = Instance.new("TextButton")
dim.Name = "Dim"
dim.Text = ""
dim.AutoButtonColor = false
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.Size = UDim2.fromScale(1, 1)
dim.Parent = gui

local win = Instance.new("Frame")
win.Name = "Window"
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(WIN_W, WIN_H)
win.BackgroundColor3 = DARK
win.Parent = gui
corner(win, UDim.new(0, 22))
local winScale = Instance.new("UIScale")
winScale.Parent = win

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.AnchorPoint = Vector2.new(0.5, 0.5)
fill.Position = UDim2.fromScale(0.5, 0.5)
fill.Size = UDim2.new(1, -10, 1, -10)
fill.BackgroundColor3 = WHITE
fill.Parent = win
corner(fill, UDim.new(0, 18))
gradient(fill, Color3.fromRGB(110, 200, 255), Color3.fromRGB(45, 110, 235))

local title = label(fill, "CODES", UDim2.new(1, -120, 0, 52), UDim2.new(0.5, 0, 0, 10), 44)
title:FindFirstChildOfClass("UIStroke").Thickness = 4

label(fill, "Type a code for free rewards!", UDim2.new(1, -40, 0, 26), UDim2.new(0.5, 0, 0, 64), 22)

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(0.5, 0.5)
close.Position = UDim2.new(1, -16, 0, 16)
close.Size = UDim2.fromOffset(52, 52)
close.BackgroundColor3 = WHITE
close.AutoButtonColor = false
close.Font = FONT
close.Text = "X"
close.TextSize = 30
close.TextColor3 = WHITE
close.Parent = win
close.ZIndex = 3
corner(close, UDim.new(0, 14))
stroke(close, 3, DARK, true)
gradient(close, Color3.fromRGB(255, 95, 95), Color3.fromRGB(210, 35, 50))
stroke(close, 2.5)
bounce(close)

local boxHolder = Instance.new("Frame")
boxHolder.Name = "BoxHolder"
boxHolder.AnchorPoint = Vector2.new(0.5, 0)
boxHolder.Position = UDim2.new(0.5, 0, 0, 104)
boxHolder.Size = UDim2.new(1, -60, 0, 58)
boxHolder.BackgroundColor3 = WHITE
boxHolder.Parent = fill
corner(boxHolder, UDim.new(0, 14))
stroke(boxHolder, 3, DARK, true)

local box = Instance.new("TextBox")
box.Name = "Input"
box.BackgroundTransparency = 1
box.Size = UDim2.new(1, -24, 1, 0)
box.Position = UDim2.fromOffset(12, 0)
box.Font = FONT
box.Text = ""
box.PlaceholderText = "Enter code..."
box.PlaceholderColor3 = Color3.fromRGB(150, 150, 165)
box.TextColor3 = Color3.fromRGB(40, 40, 55)
box.TextSize = 28
box.ClearTextOnFocus = false
box.TextScaled = false
box.Parent = boxHolder

local redeemBtn = Instance.new("TextButton")
redeemBtn.Name = "Redeem"
redeemBtn.AnchorPoint = Vector2.new(0.5, 0)
redeemBtn.Position = UDim2.new(0.5, 0, 0, 176)
redeemBtn.Size = UDim2.fromOffset(220, 60)
redeemBtn.BackgroundColor3 = WHITE
redeemBtn.AutoButtonColor = false
redeemBtn.Font = FONT
redeemBtn.Text = "REDEEM"
redeemBtn.TextSize = 32
redeemBtn.TextColor3 = WHITE
redeemBtn.Parent = fill
corner(redeemBtn, UDim.new(0, 16))
stroke(redeemBtn, 3, DARK, true)
local redeemGrad = gradient(redeemBtn, Color3.fromRGB(120, 245, 110), Color3.fromRGB(35, 175, 70))
stroke(redeemBtn, 3)
bounce(redeemBtn)

local result = label(fill, "", UDim2.new(1, -30, 0, 30), UDim2.new(0.5, 0, 1, -48), 24)
result.TextWrapped = true

---------------------------------------------------------------- open / close
local function fitScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local inset = GuiService:GetGuiInset().Y
	-- desktop keeps the natural size; small screens shrink the window to fit
	return math.min(1, (vp.X - 24) / WIN_W, (vp.Y - inset - 24) / WIN_H)
end

local open = false
local function show()
	if open then return end
	open = true
	gui.Enabled = true
	result.Text = ""
	local s = fitScale()
	winScale.Scale = s * 0.75
	TweenService:Create(winScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = s }):Play()
	sound("open")
end

local function hide()
	if not open then return end
	open = false
	box:ReleaseFocus()
	local t = TweenService:Create(winScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = winScale.Scale * 0.8 })
	t:Play()
	t.Completed:Connect(function()
		if not open then gui.Enabled = false end
	end)
	sound("close")
end

close.MouseButton1Click:Connect(hide)
dim.MouseButton1Click:Connect(hide)

do
	local function refit()
		if open then winScale.Scale = fitScale() end
	end
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() watch(workspace.CurrentCamera) end)
end

---------------------------------------------------------------- redeem
local GREEN = Color3.fromRGB(120, 255, 120)
local RED = Color3.fromRGB(255, 110, 110)
local waiting = false

local function setResult(ok, msg)
	result.Text = msg or ""
	result.TextColor3 = ok and GREEN or RED
	result.Position = UDim2.new(0.5, 0, 1, -40)
	TweenService:Create(result, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -48) }):Play()
end

local function redeem()
	if waiting then return end
	local text = box.Text
	if string.gsub(text, "%s+", "") == "" then
		setResult(false, "Type a code first!")
		sound("deny")
		return
	end
	waiting = true
	redeemBtn.Text = "..."
	redeemGrad.Color = ColorSequence.new(Color3.fromRGB(170, 170, 180), Color3.fromRGB(110, 110, 125))
	local ok, res = pcall(function() return remote:InvokeServer(text) end)
	waiting = false
	redeemBtn.Text = "REDEEM"
	redeemGrad.Color = ColorSequence.new(Color3.fromRGB(120, 245, 110), Color3.fromRGB(35, 175, 70))
	if not ok or type(res) ~= "table" then
		setResult(false, "Something went wrong, try again.")
		sound("deny")
		return
	end
	setResult(res.ok == true, tostring(res.msg or ""))
	if res.ok then
		box.Text = ""
		sound("reward")
	else
		sound("deny")
	end
end

redeemBtn.MouseButton1Click:Connect(redeem)
box.FocusLost:Connect(function(enter)
	if enter and open then redeem() end
end)

---------------------------------------------------------------- top bar button
local function makeButton()
	local b = Instance.new("TextButton")
	b.Name = "Codes"
	b.LayoutOrder = 3 -- after Settings (1) and Bag (2)
	b.Size = UDim2.fromOffset(96, 44)
	b.BackgroundColor3 = WHITE
	b.AutoButtonColor = false
	b.Font = FONT
	b.Text = "CODES"
	b.TextSize = 22
	b.TextColor3 = WHITE
	corner(b, UDim.new(0, 12))
	stroke(b, 2.5, DARK, true)
	gradient(b, Color3.fromRGB(255, 215, 80), Color3.fromRGB(255, 140, 30))
	stroke(b, 2.2)
	bounce(b, 1.08)
	b.MouseButton1Click:Connect(function()
		if open then hide() else show() end
	end)
	return b
end

local button
local fallbackGui

-- preferred home: the game's top bar row (GameTopbar.Topbar.Left, a horizontal UIListLayout)
-- fallback: a small pill of our own under the Roblox buttons, top-left
local function attach()
	local top = playerGui:FindFirstChild("GameTopbar")
	local row = top and top:FindFirstChild("Topbar") and top.Topbar:FindFirstChild("Left")
	if row then
		if button and button.Parent == row then return end
		if button then button:Destroy() end
		button = makeButton()
		button.Parent = row
		if fallbackGui then fallbackGui.Enabled = false end
		return
	end
	if button and button.Parent then return end
	if not fallbackGui then
		fallbackGui = Instance.new("ScreenGui")
		fallbackGui.Name = "CodesButtonGui"
		fallbackGui.ResetOnSpawn = false
		fallbackGui.DisplayOrder = 6
		fallbackGui.Parent = playerGui
	end
	fallbackGui.Enabled = true
	button = makeButton()
	button.AnchorPoint = Vector2.new(0, 0)
	button.Position = UDim2.fromOffset(12, 12)
	button.Parent = fallbackGui
end

task.spawn(function()
	local top = playerGui:WaitForChild("GameTopbar", 15)
	if top then top:WaitForChild("Topbar", 5) end
	attach()
end)
-- GameTopbar may be rebuilt (respawn): put the button back
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "GameTopbar" then
		task.defer(function()
			child:WaitForChild("Topbar", 5)
			attach()
		end)
	end
end)
