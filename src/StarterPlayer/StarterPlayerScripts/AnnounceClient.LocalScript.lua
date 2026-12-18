-- Server-wide shout for big catches (ThrowService fires Remotes.CatchAnnounce for secrets, any Golden and
-- Giant legendaries): "Fulano caught a Golden Giant Dog!" slides in at the top for a few seconds.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("CatchAnnounce")

local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(20, 14, 30)
local SHOW = 5

local gui = Instance.new("ScreenGui")
gui.Name = "CatchAnnounce"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = pg

local queue = {}
local busy = false

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function show(d)
	busy = true
	local secret = d.secret == true
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, -120)
	bar.Size = UDim2.fromOffset(560, 60)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(bar, 16)
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Color = INK
	st.Parent = bar
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = secret and ColorSequence.new(Color3.fromRGB(190, 110, 255), Color3.fromRGB(90, 30, 200))
		or ColorSequence.new(Color3.fromRGB(255, 225, 80), Color3.fromRGB(255, 140, 20))
	g.Parent = bar
	local sc = Instance.new("UIScale")
	local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	sc.Scale = math.clamp(v.X / 640, 0.55, 1)
	sc.Parent = bar
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, -24, 1, 0)
	t.Position = UDim2.fromOffset(12, 0)
	t.Font = FONT
	t.TextScaled = true
	t.RichText = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = (secret and "SECRET! " or "") .. ('%s caught a <font color="#FFF6A0">%s</font>!'):format(
		tostring(d.player or "Someone"), tostring(d.text or "rare animal"))
	local ts = Instance.new("UIStroke")
	ts.Thickness = 3
	ts.Color = INK
	ts.Parent = t
	t.Parent = bar
	bar.Parent = gui
	-- below the offer banner area so the two never sit on top of each other
	TweenService:Create(bar, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, 128) }):Play()
	pcall(function() require(RS.Shared.Sfx).play(secret and "rare" or "success") end)
	local born = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		bar.Rotation = math.sin((os.clock() - born) * 6) * 1.2
	end)
	task.delay(SHOW, function()
		conn:Disconnect()
		TweenService:Create(bar, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(0.5, 0, 0, -120) }):Play()
		task.delay(0.35, function()
			bar:Destroy()
			busy = false
			local nxt = table.remove(queue, 1)
			if nxt then show(nxt) end
		end)
	end)
end

remote.OnClientEvent:Connect(function(d)
	if type(d) ~= "table" then return end
	if busy then
		if #queue < 4 then table.insert(queue, d) end
		return
	end
	show(d)
end)
