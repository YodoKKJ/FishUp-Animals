-- Auto Sell window (opened by the "Auto Sell" tile in the left menu). Per rarity: sell it or not, and
-- which mutations / sizes to keep anyway. The server (AutoSellService) applies it to every catch.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cfg = require(RS:WaitForChild("GameConfig"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local okFx, Fx = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("FishFx")) end)

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remotes = RS:WaitForChild("Remotes")
local remote = remotes:WaitForChild("AutoSell")
local bus = remotes:WaitForChild("OpenPanel")

local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(20, 14, 30)
local WHITE = Color3.new(1, 1, 1)
local ON = Color3.fromRGB(70, 220, 90)
local OFF = Color3.fromRGB(110, 115, 135)
local KEEP = Color3.fromRGB(255, 200, 50)

local settings = { on = false, rules = {} }
local tab = 1

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function outline(o, th)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = INK
	s.ApplyStrokeMode = (o:IsA("TextLabel") or o:IsA("TextButton")) and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = o
end

local function label(parent, text, size, pos, textSize, align)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Font = FONT
	t.Text = text
	t.RichText = true
	t.TextSize = textSize
	t.TextColor3 = WHITE
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	t.TextWrapped = true
	outline(t, 2)
	t.Parent = parent
	return t
end

local function button(parent, text, size, pos, colour, textSize)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = colour
	b.Font = FONT
	b.Text = text
	b.TextSize = textSize or 20
	b.TextColor3 = WHITE
	corner(b, 12)
	local border = Instance.new("UIStroke")
	border.Thickness = 3
	border.Color = INK
	border.Parent = b
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Thickness = 2
	ts.Color = INK
	ts.Parent = b
	b.Parent = parent
	return b
end

-- ===== window =====
local gui = Instance.new("ScreenGui")
gui.Name = "AutoSellGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.Enabled = false
gui.Parent = pg

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(620, 470)
panel.BackgroundColor3 = Color3.fromRGB(34, 40, 66)
corner(panel, 24)
outline(panel, 5)
local scale = Instance.new("UIScale")
scale.Parent = panel
panel.Parent = gui

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 64)
header.BackgroundColor3 = WHITE
corner(header, 24)
local hg = Instance.new("UIGradient")
hg.Rotation = 90
hg.Color = ColorSequence.new(Color3.fromRGB(255, 190, 60), Color3.fromRGB(240, 110, 30))
hg.Parent = header
header.Parent = panel
label(header, "AUTO SELL", UDim2.new(1, -140, 1, 0), UDim2.fromOffset(24, 0), 36)
local close = button(header, "X", UDim2.fromOffset(46, 46), UDim2.new(1, -58, 0, 9), Color3.fromRGB(235, 60, 60), 26)

local master = button(panel, "", UDim2.fromOffset(250, 46), UDim2.fromOffset(24, 78), OFF, 22)
local hint = label(panel, "Animals that match are sold the moment you catch them. The Index still counts them.",
	UDim2.fromOffset(320, 46), UDim2.fromOffset(286, 78), 15)
hint.TextColor3 = Color3.fromRGB(210, 215, 235)

local tabs = {}
for t = 1, #Cfg.TIERS do
	local def = Cfg.TIERS[t]
	local b = button(panel, def.name, UDim2.fromOffset(136, 40), UDim2.fromOffset(24 + (t - 1) * 146, 138), def.color, 20)
	b.TextColor3 = WHITE
	tabs[t] = b
end

local sellBtn = button(panel, "", UDim2.new(1, -48, 0, 48), UDim2.fromOffset(24, 190), OFF, 22)

label(panel, "...but KEEP if it has this mutation:", UDim2.new(1, -48, 0, 24), UDim2.fromOffset(24, 248), 18)
local mutChips = {}
for i, m in ipairs(Mutations.LIST) do
	local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
	mutChips[m.id] = button(panel, m.name, UDim2.fromOffset(136, 34), UDim2.fromOffset(24 + col * 146, 276 + row * 40), OFF, 18)
end

label(panel, "...or KEEP if it is this size:", UDim2.new(1, -48, 0, 24), UDim2.fromOffset(24, 360), 18)
local sizeChips = {}
for s = 1, #Cfg.SIZES do
	sizeChips[s] = button(panel, Cfg.SIZES[s].name, UDim2.fromOffset(90, 34), UDim2.fromOffset(24 + (s - 1) * 96, 388), OFF, 18)
end
local summary = label(panel, "", UDim2.new(1, -48, 0, 30), UDim2.fromOffset(24, 430), 16)
summary.TextColor3 = Color3.fromRGB(255, 230, 120)

local function rule(t)
	local key = tostring(t)
	settings.rules[key] = settings.rules[key] or { sell = false, keepMut = {}, keepSize = {} }
	local r = settings.rules[key]
	r.keepMut = r.keepMut or {}
	r.keepSize = r.keepSize or {}
	return r
end

local function describe()
	local parts = {}
	for t = 1, #Cfg.TIERS do
		local r = rule(t)
		if r.sell then
			local keep = {}
			for _, m in ipairs(Mutations.LIST) do if r.keepMut[m.id] then table.insert(keep, m.name) end end
			for s = 1, #Cfg.SIZES do if r.keepSize[tostring(s)] then table.insert(keep, Cfg.SIZES[s].name) end end
			table.insert(parts, Cfg.TIERS[t].name .. (#keep > 0 and (" (keep " .. table.concat(keep, ", ") .. ")") or ""))
		end
	end
	if not settings.on then return "Auto Sell is OFF" end
	if #parts == 0 then return "Nothing is being sold yet: pick a rarity and turn SELL on" end
	return "Selling: " .. table.concat(parts, "; ")
end

local function paint()
	master.Text = settings.on and "AUTO SELL: ON" or "AUTO SELL: OFF"
	master.BackgroundColor3 = settings.on and ON or Color3.fromRGB(220, 70, 70)
	for t, b in pairs(tabs) do
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then st.Thickness = t == tab and 5 or 3 end
		if st then st.Color = t == tab and WHITE or INK end
	end
	local r = rule(tab)
	local name = Cfg.TIERS[tab].name
	sellBtn.Text = r.sell and ("SELL ALL " .. name:upper() .. ": YES") or ("SELL ALL " .. name:upper() .. ": NO")
	sellBtn.BackgroundColor3 = r.sell and ON or OFF
	for id, b in pairs(mutChips) do
		b.BackgroundColor3 = r.keepMut[id] and KEEP or OFF
		b.Active = r.sell
		b.TextTransparency = r.sell and 0 or 0.5
	end
	for s, b in pairs(sizeChips) do
		b.BackgroundColor3 = r.keepSize[tostring(s)] and KEEP or OFF
		b.TextTransparency = r.sell and 0 or 0.5
	end
	summary.Text = describe()
end

local function save()
	paint()
	remote:FireServer("set", settings)
end

master.Activated:Connect(function()
	settings.on = not settings.on
	save()
end)
for t, b in pairs(tabs) do
	b.Activated:Connect(function()
		tab = t
		paint()
	end)
end
sellBtn.Activated:Connect(function()
	local r = rule(tab)
	r.sell = not r.sell
	if r.sell and not settings.on then settings.on = true end
	save()
end)
for id, b in pairs(mutChips) do
	b.Activated:Connect(function()
		local r = rule(tab)
		if not r.sell then return end
		r.keepMut[id] = (not r.keepMut[id]) or nil
		save()
	end)
end
for s, b in pairs(sizeChips) do
	b.Activated:Connect(function()
		local r = rule(tab)
		if not r.sell then return end
		local k = tostring(s)
		r.keepSize[k] = (not r.keepSize[k]) or nil
		save()
	end)
end

-- fit the 620x470 panel in the screen area below the top bar (the gui does not ignore the inset)
local function fitScale()
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local roomX, roomY = view.X - 24, view.Y - inset - 16
	return math.clamp(math.min(roomX / 620, roomY / 470), 0.45, 1)
end

local function setOpen(on)
	if on == gui.Enabled then return end
	if on then
		local k = fitScale()
		scale.Scale = k * 0.8
		gui.Enabled = true
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = k }):Play()
		remote:FireServer("get")
		paint()
	else
		gui.Enabled = false
	end
end

close.Activated:Connect(function() setOpen(false) end)
do -- screen rotated / resized while the window is open
	local function onResize()
		if gui.Enabled then scale.Scale = fitScale() end
	end
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(onResize) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() watch(workspace.CurrentCamera) end)
end
bus.Event:Connect(function(id)
	if id == "AutoSell" then setOpen(not gui.Enabled) else setOpen(false) end
end)

remote.OnClientEvent:Connect(function(action, data)
	if action == "state" and type(data) == "table" then
		settings = data
		settings.rules = settings.rules or {}
		paint()
	elseif action == "sold" and okFx then
		pcall(Fx.message, tostring(data), Color3.fromRGB(120, 255, 120), 2)
	end
end)

remote:FireServer("get")
paint()
