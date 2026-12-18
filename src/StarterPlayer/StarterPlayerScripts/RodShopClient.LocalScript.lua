local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local WindowSkin = require(RS:WaitForChild("Shared"):WaitForChild("WindowSkin"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Baits = require(RS:WaitForChild("RodConfig"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Rods")
local models = RS:WaitForChild("RodModels")

local SPIN = math.rad(75)
local ACCEL = 2.2
local IDLE = math.rad(-22)
local LUCK_GREEN = "#60FF54"
local LOCK_ICON = "rbxassetid://81406655190015"
local CLOVER_ICON = "rbxassetid://127366082699138"
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK = Color3.fromRGB(14, 14, 18)
local LOAD_GAP = 0.06
local FOV = 30

local K = UIKit.Palette
local money = Cfg.fmtMoney

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("RodShopGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("RodShop")
local scale = shell:FindFirstChild("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local closeBtn = header:WaitForChild("Close")
local body = frame:WaitForChild("Cards")
local template = body:WaitForChild("CardTemplate")
local toast = gui:FindFirstChild("Toast")

local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return 0.8 end
	local s = require(RS.Shared.MenuScale).compute(frame.Size.X.Offset + 20, frame.Size.Y.Offset + 39, cam.ViewportSize, GuiService:GetGuiInset().Y, gui.IgnoreGuiInset)
	scale.Scale = s
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.fromScale(0.5, 0.5)
	return s
end
fit()
do
	local function track(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
	end
	track(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		track(workspace.CurrentCamera)
		fit()
	end)
end

UIKit.adoptBlock(frame)
UIKit.tintOnHover(closeBtn, K.close)

local toastColour = toast and toast.TextColor3 or K.bar.hi
local toastToken = 0
local function anchorWindow()
	if shell.Visible then return frame, gui end
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	local shopGui = pg and pg:FindFirstChild("ShopGui")
	local shop = shopGui and shopGui:FindFirstChild("Shop")
	if shop and shop.Visible then return shop:FindFirstChild("Frame") or shop, shopGui end
	return frame, gui
end
local function placeToast()
	local root = gui.AbsolutePosition
	local win, winGui = anchorWindow()
	local p, s = win.AbsolutePosition, win.AbsoluteSize
	if winGui ~= gui then
		local inset = GuiService:GetGuiInset().Y
		local function top(g) return g.IgnoreGuiInset and 0 or inset end
		p = p + Vector2.new(0, top(winGui) - top(gui))
	end
	local screen = gui.AbsoluteSize
	local h = toast.AbsoluteSize.Y
	local y = math.min(p.Y - root.Y + s.Y + 12, screen.Y - h - 6)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.fromOffset(p.X - root.X + s.X / 2, y)
end
local function say(text, colour)
	if not toast then return end
	placeToast()
	toastToken += 1
	local mine = toastToken
	toast.Text = text
	toast.TextColor3 = colour or toastColour
	toast.Visible = true
	task.delay(2.6, function()
		if toastToken == mine then toast.Visible = false end
	end)
end

local state = { owned = {}, equipped = "" }
local ROBUX_GLYPH = "rbxassetid://102382554203100"
local cards = {}

local RAYS_IMAGE = "rbxassetid://75235337881072"
local function raysAlpha(tone)
	return 0.5
end
local function raysTint(tone)
	return tone and tone:Lerp(Color3.new(1, 1, 1), 0.3) or Color3.new(1, 1, 1)
end
local rays = {}
local function makeGlow(card, tone)
	local holder = Instance.new("Frame")
	holder.Name = "DarkGlow"
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Position = UDim2.fromOffset(8, 8)
	holder.Size = UDim2.new(1, -16, 1, -16)
	holder.ZIndex = 17
	local img = Instance.new("ImageLabel")
	img.Name = "Glow"
	img.BackgroundTransparency = 1
	img.Image = RAYS_IMAGE
	img.ImageColor3 = raysTint(tone)
	img.ImageTransparency = raysAlpha(tone)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.new(0.5, 0, 0, 134)
	img.Size = UDim2.fromOffset(400, 400)
	img.ZIndex = 17
	img.Parent = holder
	holder.Parent = card
	table.insert(rays, img)
end
RunService.Heartbeat:Connect(function(dt)
	if not shell.Visible then return end
	for _, r in ipairs(rays) do
		if r.Parent then r.Rotation = (r.Rotation + dt * 8) % 360 end
	end
end)


local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local RARITY_NAME = {
	Common = { rgb(255, 255, 255), rgb(190, 225, 255) },
	Uncommon = { rgb(170, 255, 150), rgb(40, 200, 70) },
	Rare = { rgb(140, 210, 255), rgb(30, 110, 240) },
	Epic = { rgb(235, 170, 255), rgb(160, 60, 240) },
	Legendary = { rgb(255, 245, 120), rgb(255, 160, 0) },
	Mythic = { rgb(255, 170, 200), rgb(240, 40, 110) },
}
local function nameColors(rarity)
	if rarity == "Divine" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 90, 90)),
			ColorSequenceKeypoint.new(0.25, rgb(255, 220, 70)),
			ColorSequenceKeypoint.new(0.5, rgb(90, 230, 110)),
			ColorSequenceKeypoint.new(0.75, rgb(80, 170, 255)),
			ColorSequenceKeypoint.new(1, rgb(200, 100, 255)),
		})
	end
	local pair = RARITY_NAME[rarity] or RARITY_NAME.Common
	return ColorSequence.new(pair[1], pair[2])
end

local subtitle = frame:FindFirstChild("Subtitle")
if subtitle then
	subtitle.RichText = true
	subtitle.Text = 'More <font color="' .. LUCK_GREEN .. '">dice</font>, bigger animals'
end

local ShotLuck = require(RS:WaitForChild("ShotLuck"))
local DICE_ICON = ShotLuck.DICE_ICON
local DICE_TIER = ShotLuck.TIER_COLOUR
local diceSet = ShotLuck.diceSet
local diceRank = ShotLuck.rank
local DICE_SHINE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.38, 1),
	NumberSequenceKeypoint.new(0.5, 0.2),
	NumberSequenceKeypoint.new(0.62, 1),
	NumberSequenceKeypoint.new(1, 1),
})
local animDice = {}
local function fillDice(row, def)
	for _, n in ipairs({ "Clover", "Word", "Amount" }) do
		local o = row:FindFirstChild(n)
		if o then o.Visible = false end
	end
	local set = diceSet(diceRank[def.id] or 1)
	local count = #set
	local tierBox = row.Parent and row.Parent:FindFirstChild("Tier")
	local width = tierBox and tierBox.Size.X.Offset or 260
	local left = tierBox and tierBox.Position.X.Offset or 20
	local gap = count > 8 and 3 or 4
	local size = math.min(30, math.floor((width - 16 - (count - 1) * gap) / count))
	local list = row:FindFirstChildOfClass("UIListLayout")
	if list then list.Padding = UDim.new(0, gap) end
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.new(0, left + width / 2, 0, 246) -- a bit higher: the chance line goes under it
	row.Size = UDim2.new(0, width, 0, 38)
	row.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	row.BackgroundTransparency = 0.55
	local corner = row:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = row
	local stroke = row:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 2.5
	stroke.Transparency = 0.15
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = row
	for k, tier in ipairs(set) do
		local die = Instance.new("ImageLabel")
		die.Name = "Dice" .. k
		die.BackgroundTransparency = 1
		die.Image = DICE_ICON
		die.ScaleType = Enum.ScaleType.Fit
		die.Size = UDim2.fromOffset(size, size)
		die.LayoutOrder = 10 + k
		die.ZIndex = 22
		local g = Instance.new("UIGradient")
		g.Color = DICE_TIER[tier]
		g.Rotation = tier == "Rainbow" and 45 or 90
		g.Parent = die
		if tier ~= "White" then
			local shine = Instance.new("ImageLabel")
			shine.Name = "Shine"
			shine.BackgroundTransparency = 1
			shine.Image = DICE_ICON
			shine.ScaleType = Enum.ScaleType.Fit
			shine.Size = UDim2.fromScale(1, 1)
			shine.ZIndex = 23
			local sg = Instance.new("UIGradient")
			sg.Transparency = DICE_SHINE
			sg.Rotation = 25
			sg.Offset = Vector2.new(-1, 0)
			sg.Parent = shine
			shine.Parent = die
			table.insert(animDice, { grad = g, shine = sg, k = k, rainbow = tier == "Rainbow" })
		end
		die.Parent = row
	end
end

-- What the rod's dice do: chance of a Giant, of any mutation and of Golden, with the rod's own luck
-- multiplier (VIP x5, Phoenix x50). Same math as the server (ThrowService): luck = product of the faces
-- x rod luck (no pass, no cast bonus here). Monte Carlo over the dice, exact odds per roll, cached per rod.
local CatchRolls = require(RS:WaitForChild("CatchRolls"))
local DOT = utf8.char(183) -- middle dot (kept out of the source text)
local Mutations = require(RS:WaitForChild("MutationConfig"))
local STAT_SAMPLES = 4000
local statCache = {}
local function rodStats(id)
	if statCache[id] then return statCache[id] end
	local set = ShotLuck.diceFor(id)
	local mult = ShotLuck.rodLuck(id)
	local rng = Random.new(7919 + (diceRank[id] or 1))
	local golden = Mutations.byId("Golden")
	local giant, anyMut, gold = 0, 0, 0
	for _ = 1, STAT_SAMPLES do
		local _, dice = ShotLuck.roll(rng, set)
		local luck = ShotLuck.zoneLuck(dice * mult, 1)
		local w = CatchRolls.sizeWeights(luck)
		local total = 0
		for _, x in ipairs(w) do total += x end
		giant += w[#w] / total
		local none = 1
		for _, m in ipairs(Mutations.LIST) do
			none *= 1 - math.min(1, Mutations.chanceOf(m, luck))
		end
		anyMut += 1 - none
		if golden then gold += math.min(1, Mutations.chanceOf(golden, luck)) end
	end
	local s = { giant = giant / STAT_SAMPLES, mutation = anyMut / STAT_SAMPLES, golden = gold / STAT_SAMPLES }
	statCache[id] = s
	return s
end
local function pct(p)
	local v = (tonumber(p) or 0) * 100
	local s
	if v >= 10 then s = string.format("%.0f", v)
	elseif v >= 1 then s = string.format("%.1f", v)
	elseif v >= 0.1 then s = string.format("%.2f", v)
	else s = string.format("%.3f", v) end
	if s:find("%.") then s = s:gsub("0+$", ""):gsub("%.$", "") end
	return s .. "%"
end
local function addStatLine(card)
	local line = Instance.new("TextLabel")
	line.Name = "Chances"
	line.BackgroundTransparency = 1
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.new(0.5, 0, 0, 267)
	line.Size = UDim2.new(1, -16, 0, 26)
	line.FontFace = FONT
	line.RichText = true
	line.TextScaled = true
	line.TextColor3 = Color3.new(1, 1, 1)
	line.Text = ""
	line.ZIndex = 22
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 22
	cap.Parent = line
	local st = Instance.new("UIStroke")
	st.Color = INK
	st.Thickness = 2.5
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = line
	line.Parent = card
	return line
end
local function fillStats(info)
	if info.statsDone or not info.statLine then return end
	info.statsDone = true
	local s = rodStats(info.def.id)
	info.statLine.Text = ('<font color="#FFB347">Giant %s</font>  ' .. DOT .. '  <font color="#6FE8FF">Mutation %s</font>  ' .. DOT .. '  <font color="#FFD83C">Golden %s</font>')
		:format(pct(s.giant), pct(s.mutation), pct(s.golden))
end
local function addLuckChip(card, mult)
	local chip = Instance.new("Frame")
	chip.Name = "RodLuckChip"
	chip.AnchorPoint = Vector2.new(1, 0)
	chip.Position = UDim2.new(1, -14, 0, 52)
	chip.Size = UDim2.fromOffset(104, 32)
	chip.BackgroundColor3 = Color3.fromRGB(70, 210, 60)
	chip.ZIndex = 30
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = chip
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(150, 255, 110), Color3.fromRGB(30, 170, 40))
	g.Rotation = 90
	g.Parent = chip
	local st = Instance.new("UIStroke")
	st.Color = INK
	st.Thickness = 2.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = chip
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(6, 2)
	t.Size = UDim2.new(1, -12, 1, -4)
	t.FontFace = FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = "LUCK x" .. tostring(mult)
	t.ZIndex = 31
	local ts = Instance.new("UIStroke")
	ts.Color = INK
	ts.Thickness = 2
	ts.Parent = t
	t.Parent = chip
	chip.Parent = card
end

RunService.Heartbeat:Connect(function()
	if not shell.Visible then return end
	local t = os.clock()
	for _, a in ipairs(animDice) do
		local u = ((t - a.k * 0.08) % 2.4) / 1.1
		a.shine.Offset = Vector2.new(u <= 1 and (u * 2.4 - 1.2) or 1.5, 0)
		if a.rainbow then a.grad.Rotation = (t * 120 + a.k * 25) % 360 end
	end
end)

for i, def in ipairs(Baits.LIST) do
	local holder = template:Clone()
	holder.Name = def.id
	holder:SetAttribute("IsTemplate", nil)
	holder.LayoutOrder = i
	holder.Visible = true
	local c = holder:FindFirstChild("Card")
	local nameLabel = c:FindFirstChild("Name")
	nameLabel.Text = def.name
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	local nameGrad = nameLabel:FindFirstChild("NameGradient") or Instance.new("UIGradient")
	nameGrad.Name = "NameGradient"
	nameGrad.Color = nameColors(def.rarity)
	nameGrad.Rotation = 0
	nameGrad.Parent = nameLabel
	local nameStroke = nameLabel:FindFirstChildOfClass("UIStroke")
	if nameStroke then
		nameStroke.Thickness = 3.5
		nameStroke.Color = Color3.fromRGB(14, 14, 24)
	end
	local descLabel = c:FindFirstChild("Desc")
	local shownRow = c:FindFirstChild("LuckRow")
	if shownRow then
		if descLabel then descLabel.Text = "" end
		local amount = shownRow:FindFirstChild("Amount")
		if amount then amount.Text = Cfg.fmtShort(def.strength or 0) end
	elseif descLabel then
		descLabel.Text = ""
		local row = Instance.new("Frame")
		row.Name = "LuckRow"
		row.BackgroundTransparency = 1
		row.AnchorPoint = Vector2.new(0.5, 0.5)
		row.Position = UDim2.new(0.5, 0, 0, 250)
		row.Size = UDim2.new(1, -16, 0, 46)
		row.ZIndex = 22
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, 8)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = row
		local clover = Instance.new("ImageLabel")
		clover.Name = "Clover"
		clover.BackgroundTransparency = 1
		clover.Image = CLOVER_ICON
		clover.ScaleType = Enum.ScaleType.Fit
		clover.Size = UDim2.fromOffset(44, 44)
		clover.LayoutOrder = 1
		clover.ZIndex = 22
		clover.Parent = row
		local function part(name, text, colour, order)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.BackgroundTransparency = 1
			t.AutomaticSize = Enum.AutomaticSize.X
			t.Size = UDim2.fromOffset(0, 44)
			t.FontFace = FONT
			t.TextSize = 36
			t.TextColor3 = colour
			t.Text = text
			t.LayoutOrder = order
			t.ZIndex = 22
			local st = Instance.new("UIStroke")
			st.Color = INK
			st.Thickness = 3
			st.LineJoinMode = Enum.LineJoinMode.Round
			st.Parent = t
			t.Parent = row
		end
		part("Word", "Strength", Color3.fromRGB(96, 255, 84), 2)
		part("Amount", Cfg.fmtShort(def.strength or 0), Color3.new(1, 1, 1), 3)
		row.Parent = c
	end
	local diceRow = c:FindFirstChild("LuckRow")
	if diceRow then fillDice(diceRow, def) end
	if descLabel then descLabel.Visible = false end
	local statLine = addStatLine(c)
	local rodMult = ShotLuck.rodLuck(def.id)
	if rodMult > 1 then addLuckChip(c, rodMult) end
	local pill = c:FindFirstChild("RarityPill")
	if pill then pill.Visible = false end
	local hue, saturation, value = def.color:ToHSV()
	local tone = Color3.fromHSV(hue, math.max(0.92, saturation), 1)
	local glow = c:FindFirstChild("Glow")
	if glow then glow.Visible = false end
	makeGlow(c, tone)
	local rays = nil
	local corner = c:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = c
	local outline = c:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = 3
		outline.Color = INK
		outline.LineJoinMode = Enum.LineJoinMode.Round
	end
	local rim = Instance.new("Frame")
	rim.Name = "LightRimFrame"
	rim.BackgroundTransparency = 1
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.new(1, -6, 1, -6)
	rim.ZIndex = 46
	local rimStroke = Instance.new("UIStroke")
	rimStroke.Thickness = 3
	rimStroke.Color = tone:Lerp(Color3.new(1, 1, 1), 0.45)
	rimStroke.LineJoinMode = Enum.LineJoinMode.Round
	rimStroke.Parent = rim
	local rimCorner = Instance.new("UICorner")
	rimCorner.CornerRadius = UDim.new(0, 7)
	rimCorner.Parent = rim
	rim.Parent = c
	local studs = c:FindFirstChild("Studs")
	if studs then
		studs.ImageTransparency = 0.3
		local studCorner = studs:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
		studCorner.CornerRadius = UDim.new(0, 10)
		studCorner.Parent = studs
	end
	local box = c:FindFirstChild("Tier")
	local boxText = box and box:FindFirstChild("Text")
	if boxText then
		local lockIcon = Instance.new("ImageLabel")
		lockIcon.Name = "LockIcon"
		lockIcon.BackgroundTransparency = 1
		lockIcon.Image = LOCK_ICON
		lockIcon.ScaleType = Enum.ScaleType.Fit
		lockIcon.AnchorPoint = Vector2.new(0, 0.5)
		lockIcon.Position = UDim2.new(0.5, -62, 0.5, 0)
		lockIcon.Size = UDim2.fromOffset(30, 30)
		lockIcon.ZIndex = boxText.ZIndex + 1
		lockIcon.Visible = false
		lockIcon.Parent = box
	end
	c.BackgroundColor3 = Color3.new(1, 1, 1)
	c.BackgroundTransparency = 0
	local grad = c:FindFirstChild("Gradient")
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tone:Lerp(Color3.new(1, 1, 1), 0.1)),
			ColorSequenceKeypoint.new(0.28, tone),
			ColorSequenceKeypoint.new(1, tone:Lerp(Color3.new(0, 0, 0), 0.1)),
		})
		grad.Rotation = 90
		grad.Enabled = true
	end
	holder.Parent = body
	local buy = c:FindFirstChild("Price")
	local eq = c:FindFirstChild("Equip")
	if type(WindowSkin.button) == "function" then
		pcall(WindowSkin.button, buy)
		pcall(WindowSkin.button, eq)
	end
	local _, buyEnabled, buyText = UIKit.adoptButton(buy, { tone = def.robux and K.claimed or K.ready, onClick = function()
		remote:FireServer(def.robux and "robux" or "buy", def.id)
	end })
	local glyph
	if def.robux then
		glyph = Instance.new("ImageLabel")
		glyph.Name = "RobuxGlyph"
		glyph.BackgroundTransparency = 1
		glyph.Image = ROBUX_GLYPH
		glyph.ScaleType = Enum.ScaleType.Fit
		glyph.AnchorPoint = Vector2.new(0, 0.5)
		glyph.Size = UDim2.fromOffset(30, 30)
		glyph.ZIndex = 40
		glyph.Parent = buy
	end
	local _, eqEnabled, eqText = UIKit.adoptButton(eq, { tone = K.claimed, onClick = function() remote:FireServer("equip", def.id) end })
	cards[i] = {
		holder = holder, card = c, def = def, view = c:FindFirstChild("View"), rays = rays, vel = 0,
		buy = buy, eq = eq, buyEnabled = buyEnabled, buyText = buyText, eqEnabled = eqEnabled, eqText = eqText,
		glyph = glyph, luckAmount = c:FindFirstChild("Amount", true) and c.LuckRow.Amount,
		statLine = statLine,
	}
end
template.Visible = false

local function render()
	for _, info in ipairs(cards) do
		local id = info.def.id
		local owned = state.owned[id] == true
		local on = state.equipped == id
		local box = info.card:FindFirstChild("Tier")
		local statusText = box and box:FindFirstChild("Text")
		if box then box.Visible = true end
		local lockIcon = box and box:FindFirstChild("LockIcon")
		if statusText then
			statusText.RichText = true
			if on then
				statusText.Text = '<font color="#47FF48">Equipped</font>'
			elseif owned then
				statusText.Text = '<font color="#7CD4FF">Owned</font>'
			else
				statusText.Text = '<font color="#C8CEDA">Locked</font>'
			end
			statusText.Position = UDim2.fromOffset(owned and 0 or 18, 0)
		end
		if lockIcon then lockIcon.Visible = not owned end
		info.buy.Visible = not owned
		info.eq.Visible = owned
		local onSale = true
		if info.def.vip then
			local okM, Money = pcall(require, RS:WaitForChild("MonetizationConfig"))
			onSale = okM and (tonumber(Money.VIP_PASS_ID) or 0) > 0
			info.buyText(onSale and "GET VIP" or "VIP Soon")
		elseif info.def.robux then
			onSale = (tonumber(info.def.productId) or 0) > 0
			info.buyText(onSale and tostring(info.def.robuxPrice) or "Soon")
			local label = info.buy:FindFirstChild("Label", true)
			if label and info.glyph then
				if label:GetAttribute("BaseX") == nil then label:SetAttribute("BaseX", label.Position.X.Offset) end
				local textW, iconW, gap = label.TextBounds.X, 30, 6
				local shift = onSale and (iconW + gap) / 2 or 0
				label.Position = UDim2.new(label.Position.X.Scale, label:GetAttribute("BaseX") + shift, label.Position.Y.Scale, label.Position.Y.Offset)
				info.glyph.Position = UDim2.new(0.5, -(iconW + gap + textW) / 2, 0.5, 0)
				info.glyph.Visible = onSale and not owned
			end
		else
			info.buyText(info.def.price > 0 and money(info.def.price) or "Free")
		end
		info.buyEnabled(onSale)
		info.eqText(on and "Equipped" or "Equip")
		info.eqEnabled(not on)
	end
end
render()

remote.OnClientEvent:Connect(function(action, data)
	if action == "state" and type(data) == "table" then
		state.owned = {}
		for k, v in pairs(type(data.owned) == "table" and data.owned or {}) do
			if v == true then state.owned[k] = true end
		end
		state.equipped = type(data.equipped) == "string" and data.equipped or ""
		render()
	elseif action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
		say(tostring(data), Color3.fromRGB(255, 255, 255))
	elseif action == "bought" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("buy")
		say(tostring(data) .. " bought!", K.ready.hi)
	elseif action == "equipped" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("equip")
		say(tostring(data) .. " equipped!", K.claimed.hi)
	end
end)

local function setYaw(info)
	info.model:PivotTo(CFrame.Angles(0, info.angle, 0) * info.base)
end

local function fill(info)
	local tpl = models:FindFirstChild(info.def.model)
	local view = info.view
	if not (tpl and view) then return end
	local model = tpl:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
	end
	local EXTRA = { Feather = true, FeatherTip = true, WingEdge = true, WingRoot = true, Halo = true }
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and not EXTRA[p.Name] and p.Transparency < 1 then
			lo = lo:Min(p.Position - p.Size / 2)
			hi = hi:Max(p.Position + p.Size / 2)
		end
	end
	local size = hi - lo
	model:PivotTo(CFrame.Angles(0, math.pi, 0) * CFrame.new(-(lo + hi) / 2) * model:GetPivot())
	model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = view
	view.CurrentCamera = camera
	local tilt = math.tan(math.rad(FOV / 2))
	local reach = Vector2.new(size.X, size.Z).Magnitude / 2
	local aspect = view.AbsoluteSize.X / math.max(view.AbsoluteSize.Y, 1)
	local dist = math.max(size.Y / 2 / tilt, reach / (tilt * aspect)) * 1.12 + reach
	camera.CFrame = CFrame.new(0, 0, dist)
	info.model = model
	info.base = model:GetPivot()
	info.angle = IDLE
	setYaw(info)
	view.ImageTransparency = 1
	TweenService:Create(view, TweenInfo.new(0.2), { ImageTransparency = 0 }):Play()
end

local isOpen = false
local queue = {}
local pumping = false

local function pump()
	if pumping then return end
	pumping = true
	while #queue > 0 do
		local info = table.remove(queue, 1)
		fill(info)
		fillStats(info) -- odds are worked out the first time the card comes into view
		task.wait(LOAD_GAP)
	end
	pumping = false
end

local function queueVisible()
	if not isOpen then return end
	local left = body.AbsolutePosition.X
	local right = left + body.AbsoluteSize.X
	for _, info in ipairs(cards) do
		if not info.queued then
			local x = info.holder.AbsolutePosition.X
			local w = info.holder.AbsoluteSize.X
			if x + w > left - w * 0.5 and x < right + w * 0.5 then
				info.queued = true
				table.insert(queue, info)
			end
		end
	end
	task.spawn(pump)
end
body:GetPropertyChangedSignal("CanvasPosition"):Connect(queueVisible)

local touchAt = nil
UserInputService.TouchStarted:Connect(function(touch) touchAt = touch.Position end)
UserInputService.TouchMoved:Connect(function(touch) touchAt = touch.Position end)
UserInputService.TouchEnded:Connect(function() touchAt = nil end)

local function inside(g, x, y)
	local p, s = g.AbsolutePosition, g.AbsoluteSize
	return x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y
end

local function pointer()
	if touchAt then return touchAt.X, touchAt.Y end
	if UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
		return m.X, m.Y
	end
	return nil
end

local function hovered(info, x, y)
	local picked = GuiService.SelectedObject
	if picked and picked:IsDescendantOf(info.holder) then return true end
	return x ~= nil and inside(body, x, y) and inside(info.card, x, y)
end

local spinning = nil
local TAU = math.pi * 2
local function stepSpin(dt)
	dt = math.min(dt, 0.05)
	local x, y = pointer()
	for _, info in ipairs(cards) do
		if info.model then
			info.vel = info.vel or 0
			if hovered(info, x, y) then
				info.ret = nil
				info.vel += (SPIN - info.vel) * (1 - math.exp(-ACCEL * dt))
				info.angle = (info.angle + info.vel * dt) % TAU
				setYaw(info)
			elseif info.ret ~= false then
				if not info.ret then
					local v = info.vel
					local d
					if math.abs(v) < 0.3 then
						local ahead = (IDLE - info.angle) % TAU
						d = ahead <= math.pi and ahead or ahead - TAU
					else
						local dir = v > 0 and 1 or -1
						d = ((IDLE - info.angle) * dir % TAU) * dir
						if math.abs(d) < 0.25 * math.abs(v) then d += dir * TAU end
					end
					local dur = math.clamp(2 * math.abs(d) / math.max(math.abs(v), 0.01), 0.5, 2.8)
					info.ret = { p0 = info.angle, v0 = v, d = d, dur = dur, t = 0 }
				end
				local r = info.ret
				r.t += dt
				local s = math.min(r.t / r.dur, 1)
				local s2, s3 = s * s, s * s * s
				local m0 = r.v0 * r.dur
				local p = r.p0 + (s3 - 2 * s2 + s) * m0 + (3 * s2 - 2 * s3) * r.d
				info.vel = ((3 * s2 - 4 * s + 1) * m0 + (6 * s - 6 * s2) * r.d) / r.dur
				info.angle = p % TAU
				if s >= 1 then
					info.angle = IDLE % TAU
					info.vel = 0
					info.ret = false
				end
				setYaw(info)
			end
		end
	end
end

local blurHeld = false
local openedByRing = false

local function open()
	if isOpen then return end
	isOpen = true
	remote:FireServer("state")
	dim.Visible = true
	shell.Visible = true
	if not blurHeld then
		blurHeld = true
		UIKit.blurHold(true)
	end
	UIKit.popOpen(scale, fit())
	if not spinning then spinning = RunService.RenderStepped:Connect(stepSpin) end
	task.delay(0.05, queueVisible)
end

local function shut()
	isOpen = false
	openedByRing = false
	UIKit.popClose(shell, function()
		dim.Visible = false
		shell.Visible = false
		if spinning then
			spinning:Disconnect()
			spinning = nil
		end
		if blurHeld then
			blurHeld = false
			UIKit.blurHold(false)
		end
	end)
end

ControllerNavigation.RegisterBack(shell, shut)
closeBtn.Activated:Connect(shut)
dim.Activated:Connect(function(input)
	local pos = input and input.Position
	if pos then
		local playerGui = plr:FindFirstChildOfClass("PlayerGui")
		for _, hit in ipairs(playerGui and playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) or {}) do
			if hit ~= dim and hit.Visible and hit:IsDescendantOf(dim.Parent) then return end
		end
	end
	shut()
end)

local bus = RS.Remotes:FindFirstChild("OpenPanel")
if bus then
	bus.Event:Connect(function(id)
		if id == "RodShop" then
			open()
		elseif isOpen then
			shut()
		end
	end)
end

task.spawn(function()
	local map = workspace:WaitForChild("GameWorld")
	local shops = map:WaitForChild("Shops", 60)
	local ring = shops and shops:WaitForChild("ShopRodRing", 60)
	if not ring then
		return
	end
	local cf, size = ring:GetBoundingBox()
	local centre = cf.Position
	local halfX, halfZ = size.X / 2, size.Z / 2
	local entered = false
	while true do
		task.wait(0.15)
		local ch = plr.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then
			local flat = math.max(math.abs(root.Position.X - centre.X) - halfX, math.abs(root.Position.Z - centre.Z) - halfZ)
			local level = math.abs(root.Position.Y - centre.Y) < 12
			if not entered and level and flat <= 0 and not plr:GetAttribute("Trading") then
				entered = true
				if not isOpen then
					if bus then bus:Fire("RodShop") else open() end
					openedByRing = true
				end
			elseif entered and (flat > 3 or not level) then
				entered = false
				if isOpen and openedByRing then shut() end
			end
		end
	end
end)

remote:FireServer("state")
