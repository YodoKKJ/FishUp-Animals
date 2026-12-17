local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local WindowSkin = require(RS:WaitForChild("Shared"):WaitForChild("WindowSkin"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local TrailConfig = require(RS:WaitForChild("TrailConfig"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Trails")

local LUCK_GREEN = "#60FF54"
local LOCK_ICON = "rbxassetid://81406655190015"
local STRENGTH_ICON = "rbxassetid://127366082699138"
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK = Color3.fromRGB(14, 14, 18)
local CARD_COLOURS = {
	White = Color3.fromRGB(33, 200, 238),
	Green = Color3.fromRGB(73, 237, 96),
	Blue = Color3.fromRGB(57, 138, 255),
	Purple = Color3.fromRGB(162, 101, 255),
	Golden = Color3.fromRGB(255, 223, 55),
	Orange = Color3.fromRGB(255, 161, 45),
	Red = Color3.fromRGB(255, 71, 71),
}
local Trails = { LIST = {} }
for _, def in ipairs(TrailConfig.LIST) do
	local copy = table.clone(def)
	copy.luck = def.train
	copy.robuxPrice = def.robux
	copy.robux = nil
	copy.color = CARD_COLOURS[def.id] or def.colors[2]
	table.insert(Trails.LIST, copy)
end

local K = UIKit.Palette
local money = Cfg.fmtMoney

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("TrailShopGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("TrailShop")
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
local function say(text, colour)
	if not toast then return end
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

local function luckText(n)
	local s = string.format("%.2f", n)
	s = s:gsub("0$", "")
	s = s:gsub("%.0$", "")
	s = s:gsub("%.$", "")
	return s
end



local subtitle = frame:FindFirstChild("Subtitle")
if subtitle then
	subtitle.RichText = true
	subtitle.Text = 'Better trails give <font color="' .. LUCK_GREEN .. '">faster Training</font>'
end

for i, def in ipairs(Trails.LIST) do
	local holder = template:Clone()
	holder.Name = def.id
	holder:SetAttribute("IsTemplate", nil)
	holder.LayoutOrder = i
	holder.Visible = true
	local c = holder:FindFirstChild("Card")
	local nameLabel = c:FindFirstChild("Name")
	nameLabel.Text = def.name
	local picture = c:FindFirstChild("Picture")
	if picture then picture.Image = def.image end
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	local nameGrad = nameLabel:FindFirstChild("NameGradient") or Instance.new("UIGradient")
	nameGrad.Name = "NameGradient"
	nameGrad.Color = ColorSequence.new(def.colors[2]:Lerp(Color3.new(1, 1, 1), 0.88), def.colors[2]:Lerp(Color3.new(1, 1, 1), 0.6))
	nameGrad.Rotation = 90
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
		if amount then amount.Text = "x" .. luckText(def.luck or 1) end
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
		clover.Image = STRENGTH_ICON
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
		part("Word", "Training", Color3.fromRGB(96, 255, 84), 2)
		part("Amount", "x" .. luckText(def.luck or 1), Color3.new(1, 1, 1), 3)
		row.Parent = c
	end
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
	local rbx = c:FindFirstChild("Robux")
	if type(WindowSkin.button) == "function" then pcall(WindowSkin.button, rbx) end
	local _, buyEnabled, buyText = UIKit.adoptButton(buy, { tone = K.ready, onClick = function()
		remote:FireServer("buy", def.id)
	end })
	local _, robuxEnabled, robuxText = UIKit.adoptButton(rbx, { tone = K.prize, onClick = function()
		remote:FireServer("robux", def.id)
	end })
	local glyph = Instance.new("ImageLabel")
	glyph.Name = "RobuxGlyph"
	glyph.BackgroundTransparency = 1
	glyph.Image = ROBUX_GLYPH
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.AnchorPoint = Vector2.new(0, 0.5)
	glyph.Size = UDim2.fromOffset(26, 26)
	glyph.ZIndex = 40
	glyph.Parent = rbx
	local _, eqEnabled, eqText = UIKit.adoptButton(eq, { tone = K.claimed, onClick = function()
		remote:FireServer(state.equipped == def.id and "unequip" or "equip", def.id)
	end })
	cards[i] = {
		holder = holder, card = c, def = def, view = c:FindFirstChild("View"), rays = rays, vel = 0,
		buy = buy, rbx = rbx, robuxText = robuxText, robuxEnabled = robuxEnabled, eq = eq, buyEnabled = buyEnabled, buyText = buyText, eqEnabled = eqEnabled, eqText = eqText,
		glyph = glyph, luckAmount = c:FindFirstChild("Amount", true) and c.LuckRow.Amount,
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
		info.rbx.Visible = not owned
		info.eq.Visible = owned
		info.buyText(money(info.def.price))
		local onSale = (tonumber(info.def.productId) or 0) > 0
		info.robuxText(onSale and tostring(info.def.robuxPrice or 0) or "Soon")
		info.robuxEnabled(onSale)
		local label = info.rbx:FindFirstChild("Label", true)
		if label and info.glyph then
			if label:GetAttribute("BaseX") == nil then label:SetAttribute("BaseX", label.Position.X.Offset) end
			local textW, iconW, gap = label.TextBounds.X, 26, 4
			local shift = onSale and (iconW + gap) / 2 or 0
			label.Position = UDim2.new(label.Position.X.Scale, label:GetAttribute("BaseX") + shift, label.Position.Y.Scale, label.Position.Y.Offset)
			info.glyph.Position = UDim2.new(0.5, -(iconW + gap + textW) / 2, 0.5, 0)
			info.glyph.Visible = onSale
		end
		info.eqText(on and "Unequip" or "Equip")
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
	elseif action == "noProduct" then
		say(tostring(data) .. " - not available right now", Color3.fromRGB(255, 255, 255))
	elseif action == "bought" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("buy")
		say(tostring(data) .. " bought!", K.ready.hi)
	elseif action == "equipped" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("equip")
		say(tostring(data) .. " equipped!", K.claimed.hi)
	end
end)

local isOpen = false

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
end

local function shut()
	isOpen = false
	openedByRing = false
	UIKit.popClose(shell, function()
		dim.Visible = false
		shell.Visible = false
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
		if id == "TrailShop" then
			open()
		elseif isOpen then
			shut()
		end
	end)
end

task.spawn(function()
	local map = workspace:WaitForChild("GameWorld")
	local shops = map:WaitForChild("Shops", 60)
	local ring = shops and shops:WaitForChild("ShopRightRing", 60)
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
					if bus then bus:Fire("TrailShop") else open() end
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
