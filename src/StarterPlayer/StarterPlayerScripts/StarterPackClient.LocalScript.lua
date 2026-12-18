-- Starter pack offer (StarterPackService): a glowing "STARTER PACK" pill at the top-right with the real time
-- left; tapping it opens a small card with the contents and the BUY button. Gone after buying or when the
-- time runs out. Also shows the weekend event badge (EventConfig) under it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Money = require(RS:WaitForChild("MonetizationConfig"))
local Foods = require(RS:WaitForChild("FoodConfig"))
local Rods = require(RS:WaitForChild("RodConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Events = require(RS:WaitForChild("EventConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("StarterPack")
local PACK = Money.STARTER_PACK or {}

local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(20, 14, 30)
local WHITE = Color3.new(1, 1, 1)
local ROBUX = "\u{E002}"

local gui = Instance.new("ScreenGui")
gui.Name = "StarterPackGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = pg

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function outline(o, th, contextual)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = INK
	s.ApplyStrokeMode = contextual and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function label(parent, text, size, pos, ts, anchor)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.AnchorPoint = anchor or Vector2.zero
	t.Font = FONT
	t.Text = text
	t.TextSize = ts
	t.TextColor3 = WHITE
	t.RichText = true
	t.TextWrapped = true
	outline(t, 2, true)
	t.Parent = parent
	return t
end
local function gradient(o, a, b)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(a, b)
	g.Parent = o
end

local function viewScale()
	local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(v.X / 1280, v.Y / 720), 0.6, 1)
end

-- column at the top-right, under the Roblox top bar
local column = Instance.new("Frame")
column.BackgroundTransparency = 1
column.AnchorPoint = Vector2.new(1, 0)
column.Position = UDim2.new(1, -14, 0, 58)
column.Size = UDim2.fromOffset(210, 130)
local colScale = Instance.new("UIScale")
colScale.Parent = column
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.HorizontalAlignment = Enum.HorizontalAlignment.Right
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = column
column.Parent = gui

-- ===== starter pack pill =====
local pill = Instance.new("TextButton")
pill.Name = "StarterPack"
pill.Text = ""
pill.AutoButtonColor = true
pill.Size = UDim2.fromOffset(200, 58)
pill.BackgroundColor3 = WHITE
pill.LayoutOrder = 1
pill.Visible = false
corner(pill, 16)
outline(pill, 4)
gradient(pill, Color3.fromRGB(255, 225, 80), Color3.fromRGB(255, 120, 30))
pill.Parent = column
local pillTitle = label(pill, "STARTER PACK", UDim2.new(1, -12, 0, 30), UDim2.fromOffset(6, 3), 24)
pillTitle.TextXAlignment = Enum.TextXAlignment.Center
local pillTime = label(pill, "", UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 33), 16)
pillTime.TextXAlignment = Enum.TextXAlignment.Center
pillTime.TextColor3 = Color3.fromRGB(255, 250, 210)

-- ===== weekend event badge =====
local badge = Instance.new("Frame")
badge.Size = UDim2.fromOffset(200, 50)
badge.BackgroundColor3 = WHITE
badge.LayoutOrder = 2
badge.Visible = false
corner(badge, 14)
outline(badge, 3)
local badgeGrad = Instance.new("UIGradient")
badgeGrad.Rotation = 90
badgeGrad.Parent = badge
badge.Parent = column
local badgeTitle = label(badge, "", UDim2.new(1, -10, 0, 26), UDim2.fromOffset(5, 2), 19)
badgeTitle.TextXAlignment = Enum.TextXAlignment.Center
local badgeTime = label(badge, "", UDim2.new(1, -10, 0, 18), UDim2.fromOffset(5, 28), 14)
badgeTime.TextXAlignment = Enum.TextXAlignment.Center

local function clock(left)
	left = math.max(0, math.floor(left))
	local h, m, s = math.floor(left / 3600), math.floor(left % 3600 / 60), left % 60
	if h >= 24 then return ("%dd %dh"):format(math.floor(h / 24), h % 24) end
	return ("%02d:%02d:%02d"):format(h, m, s)
end

-- ===== the card =====
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(440, 330)
card.BackgroundColor3 = WHITE
card.Visible = false
corner(card, 24)
outline(card, 5)
gradient(card, Color3.fromRGB(60, 70, 140), Color3.fromRGB(30, 30, 70))
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
card.Parent = gui
local head = Instance.new("Frame")
head.Size = UDim2.new(1, 0, 0, 62)
head.BackgroundColor3 = WHITE
corner(head, 24)
gradient(head, Color3.fromRGB(255, 225, 80), Color3.fromRGB(255, 120, 30))
head.Parent = card
label(head, "STARTER PACK", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(22, 0), 34)
local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -54, 0, 9)
close.BackgroundColor3 = Color3.fromRGB(235, 60, 60)
close.Font = FONT
close.Text = "X"
close.TextSize = 24
close.TextColor3 = WHITE
corner(close, 12)
outline(close, 3)
close.Parent = head

local bait = Foods.byId(PACK.bait or "")
local rod = Rods.byId(PACK.rod or "")
local lines = label(card, "", UDim2.new(1, -44, 0, 150), UDim2.fromOffset(22, 74), 24)
lines.TextXAlignment = Enum.TextXAlignment.Left
lines.TextYAlignment = Enum.TextYAlignment.Top
local cardTime = label(card, "", UDim2.new(1, -44, 0, 24), UDim2.fromOffset(22, 214), 18)
cardTime.TextColor3 = Color3.fromRGB(255, 230, 120)

local buy = Instance.new("TextButton")
buy.AnchorPoint = Vector2.new(0.5, 1)
buy.Position = UDim2.new(0.5, 0, 1, -16)
buy.Size = UDim2.fromOffset(240, 60)
buy.BackgroundColor3 = WHITE
buy.Font = FONT
buy.TextSize = 32
buy.TextColor3 = WHITE
corner(buy, 18)
outline(buy, 4)
local bts = Instance.new("UIStroke")
bts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
bts.Thickness = 3
bts.Color = INK
bts.Parent = buy
gradient(buy, Color3.fromRGB(120, 255, 90), Color3.fromRGB(20, 170, 60))
buy.Parent = card

local function paintCard()
	local coins = tonumber(plr:GetAttribute("StarterPackCoins")) or PACK.minCoins or 0
	lines.Text = ("- %s bait (x%s Luck)\n- %s\n- %s money\n- Instantly, one time only!"):format(
		bait and bait.name or "Rare", tostring(bait and bait.luck or "?"), rod and rod.name or "Rod", Cfg.fmtMoney(coins))
	local ready = (tonumber(PACK.productId) or 0) > 0
	buy.Text = ready and ("BUY  " .. ROBUX .. " " .. tostring(PACK.price or "?")) or "SOON"
end

local function openCard(on)
	if on then
		paintCard()
		cardScale.Scale = viewScale() * 0.8
		card.Visible = true
		TweenService:Create(cardScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = viewScale() }):Play()
	else
		card.Visible = false
	end
end
pill.Activated:Connect(function() openCard(not card.Visible) end)
close.Activated:Connect(function() openCard(false) end)
buy.Activated:Connect(function() remote:FireServer("buy") end)
remote.OnClientEvent:Connect(function(action)
	if action == "bought" then
		openCard(false)
		pcall(function() require(RS.Shared.Sfx).play("reward") end)
	elseif action == "soon" then
		buy.Text = "SOON"
	end
end)

local MONEY_COLOURS = { Color3.fromRGB(130, 255, 90), Color3.fromRGB(20, 165, 60) }
local TRAIN_COLOURS = { Color3.fromRGB(110, 205, 255), Color3.fromRGB(25, 95, 235) }
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	if pill.Visible then pill.Rotation = math.sin(t * 3) * 2 end
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	colScale.Scale = viewScale()
	local now = workspace:GetServerTimeNow()
	local ends = tonumber(plr:GetAttribute("StarterPackEnds")) or 0
	local open = ends > now
	pill.Visible = open
	if open then
		pillTime.Text = "Ends in " .. clock(ends - now)
		cardTime.Text = "Offer ends in " .. clock(ends - now)
	elseif card.Visible then
		openCard(false)
	end
	local ev = Events.current(math.floor(now))
	badge.Visible = ev ~= nil
	if ev then
		local c = ev.kind == "money" and MONEY_COLOURS or TRAIN_COLOURS
		badgeGrad.Color = ColorSequence.new(c[1], c[2])
		badgeTitle.Text = ev.name
		badgeTime.Text = "ends in " .. clock(ev.ends - now)
	end
end)
