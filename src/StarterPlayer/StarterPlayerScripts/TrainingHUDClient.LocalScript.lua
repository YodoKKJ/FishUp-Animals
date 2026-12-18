local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Cfg = require(RS:WaitForChild("GameConfig"))
local short = Cfg.fmtShort

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local gui = pg:WaitForChild("TrainingHUD", math.huge)
local bar = gui:WaitForChild("XPBar")
local stop = gui:WaitForChild("Stop")
local track = bar:WaitForChild("Track")
local fill = track:WaitForChild("Fill")
local levelText = bar:WaitForChild("Level")
local xpText = bar:WaitForChild("XP")
local barScale = bar:FindFirstChildOfClass("UIScale")
local stopScale = stop:FindFirstChildOfClass("UIScale")
local exitRemote = RS:WaitForChild("Remotes"):WaitForChild("PullBarExit", 30)

local FILL = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GAP = 12
local BOTTOM = 16
local STOP_GAP = 20

local shownLevel = nil
local stopK = 1
local stopMul = 1
local stopFill = stop:FindFirstChild("TileFill", true)
local stopGrad = stopFill and stopFill:FindFirstChildOfClass("UIGradient")
local stopTop, stopBottom
if stopGrad then
	local kp = stopGrad.Color.Keypoints
	stopTop, stopBottom = kp[1].Value, kp[#kp].Value
end
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function stopLook(mul, lift)
	stopMul = mul
	if stopScale then TweenService:Create(stopScale, QUICK, { Scale = stopK * mul }):Play() end
	if stopGrad and stopTop then
		stopGrad.Color = ColorSequence.new(stopTop:Lerp(Color3.new(1, 1, 1), lift), stopBottom:Lerp(Color3.new(1, 1, 1), lift * 0.55))
	end
end
local stopOver = false
local pulse = track:FindFirstChild("Pulse")

local function refresh()
	local xp = tonumber(plr:GetAttribute("XP")) or 0
	local level, have, need = Cfg.levelProgress(xp) -- level = zone, bar = strength to the next zone
	levelText.Text = "Level " .. level
	if need > 0 then
		xpText.Text = short(have) .. "/" .. short(need)
	else
		xpText.Text = "MAX"
	end
	local f = need > 0 and math.clamp(have / need, 0, 1) or 1
	TweenService:Create(fill, FILL, { Size = UDim2.fromScale(f, 1) }):Play()
	if pulse and shownLevel and level > shownLevel then
		pulse.Scale = 1.06
		TweenService:Create(pulse, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	shownLevel = level
end

local function place()
	local cam = workspace.CurrentCamera
	local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
	-- the 700 px bar must also fit the width (narrow / portrait phones)
	local k = math.min(math.clamp(view.Y / 900, 0.6, 1), math.max(0.35, (view.X - 40) / 700))
	if barScale then barScale.Scale = k end
	stopK = k
	if stopScale then stopScale.Scale = k * stopMul end
	local bottom = gui.AbsoluteSize.Y - BOTTOM
	local bag = pg:FindFirstChild("PetBag")
	local hot = bag and bag:FindFirstChild("Hotbar")
	if hot and hot:IsA("GuiObject") and hot.Visible and hot.AbsoluteSize.Y > 0 then
		bottom = math.min(bottom, hot.AbsolutePosition.Y - gui.AbsolutePosition.Y - GAP)
	end
	bar.Position = UDim2.new(0.5, 0, 0, math.floor(bottom))
	stop.Position = UDim2.new(0.5, 0, 0, math.floor(bottom - bar.Size.Y.Offset * k - STOP_GAP))
end

local function show()
	local training = plr:GetAttribute("OnTreadmill") == true
	local bag = pg:FindFirstChild("PetBag")
	local hot = bag and bag:FindFirstChild("Hotbar")
	if hot and hot:GetAttribute("GameplayHidden") ~= training then hot:SetAttribute("GameplayHidden", training) end
	local on = training and pg:GetAttribute("HotbarMenuOpen") ~= true
	if on and not bar.Visible then
		shownLevel = nil
		refresh()
		place()
	end
	if not on and stopMul ~= 1 then
		stopOver = false
		stopLook(1, 0)
	end
	bar.Visible = on
	stop.Visible = on
end

stop.MouseEnter:Connect(function()
	stopOver = true
	stopLook(1.07, 0.18)
end)
stop.MouseLeave:Connect(function()
	stopOver = false
	stopLook(1, 0)
end)
stop.MouseButton1Down:Connect(function()
	stopLook(0.95, 0.05)
end)
stop.MouseButton1Up:Connect(function()
	if stopOver then stopLook(1.07, 0.18) else stopLook(1, 0) end
end)

stop.Activated:Connect(function()
	if exitRemote and plr:GetAttribute("OnTreadmill") == true then exitRemote:FireServer() end
end)

plr:GetAttributeChangedSignal("XP"):Connect(function()
	if bar.Visible then refresh() end
end)
plr:GetAttributeChangedSignal("OnTreadmill"):Connect(show)
pg:GetAttributeChangedSignal("HotbarMenuOpen"):Connect(show)
pg.ChildAdded:Connect(function(c) if c.Name == "PetBag" then task.defer(show) end end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if not bar.Visible then return end
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	place()
end)

show()
