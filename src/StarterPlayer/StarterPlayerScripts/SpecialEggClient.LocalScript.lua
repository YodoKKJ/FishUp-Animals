local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local MenuScale = require(RS:WaitForChild("Shared"):WaitForChild("MenuScale"))
local ControllerNavigation = require(RS:WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local SE = require(RS:WaitForChild("SpecialEggConfig"))
local remote = RS:WaitForChild("Remotes"):WaitForChild("SpecialEgg")

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local K = UIKit.Palette

local EGG_ID = "StarPirate"
local egg = SE.EGGS[EGG_ID]

local hooked = {}
local function hookShop(gui)
	if hooked[gui] then return end
	local body = gui:WaitForChild("Shop"):WaitForChild("Frame"):WaitForChild("Body")
	local row = body:WaitForChild("SpecialFeatured", 10)
	if not row then return end
	hooked[gui] = true
	local onSale = false
	for _, o in ipairs(egg.offers) do
		if (o.productId or 0) > 0 then onSale = true end
	end
	if not onSale then
		row.Visible = false
		local section = body:FindFirstChild("SpecialSection")
		if section then section.Visible = false end
	end
	local newTag = row:FindFirstChild("New")
	if newTag then
		task.spawn(function()
			local gr = newTag:FindFirstChildOfClass("UIGradient")
			local t0 = os.clock()
			while newTag.Parent do
				local t = os.clock() - t0
				if gr then gr.Rotation = (t * 120) % 360 end
				game:GetService("RunService").Heartbeat:Wait()
			end
		end)
	end
	for i, o in ipairs(egg.offers) do
		local b = row:FindFirstChild("Buy" .. i)
		if b then
			local price = b:FindFirstChild("Value", true)
			if price and price:IsA("TextLabel") and o.price then price.Text = tostring(o.price) end
			UIKit.reactToCursor(b, true)
			b.Activated:Connect(function()
				if (o.productId or 0) > 0 then MarketplaceService:PromptProductPurchase(plr, o.productId) end
			end)
		end
	end
	gui.AncestryChanged:Connect(function()
		if not gui.Parent then hooked[gui] = nil end
	end)
end

task.spawn(function()
	hookShop(pg:WaitForChild("ShopGui", math.huge))
end)
pg.ChildAdded:Connect(function(c)
	if c.Name == "ShopGui" then task.spawn(hookShop, c) end
end)

local hatchGui = pg:WaitForChild("SpecialEggGui", math.huge)
local dim = hatchGui:WaitForChild("Dim")
local flash = hatchGui:WaitForChild("Flash")
local holder = hatchGui:WaitForChild("Holder")
local scale = holder:WaitForChild("UIScale")
local stage = holder:WaitForChild("Stage")
local stageGlow = holder:WaitForChild("StageGlow")
local win = holder:WaitForChild("Window")
local grid = win:WaitForChild("Grid")
local template = win:WaitForChild("CardTemplate")
local ok = win:WaitForChild("Ok")
local close = win:WaitForChild("Header"):WaitForChild("Close")
template.Visible = false
UIKit.adoptBlock(win)
UIKit.tintOnHover(close, K.close)
UIKit.reactToCursor(ok, true)
SE.icon(stage, egg, egg.eggCell)

local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local inset = GuiService:GetGuiInset().Y
	scale.Scale = MenuScale.compute(win.Size.X.Offset + 20, win.Size.Y.Offset + 39, cam.ViewportSize, inset, hatchGui.IgnoreGuiInset)
end

local queue = {}
local busy = false
local blurHeld = false
local token = 0

local function hideAll()
	token += 1
	dim.Visible = false
	holder.Visible = false
	stage.Visible = false
	stageGlow.Visible = false
	win.Visible = false
	flash.BackgroundTransparency = 1
	for _, c in ipairs(grid:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	if blurHeld then
		blurHeld = false
		UIKit.blurHold(false)
	end
	busy = false
end

local showNext

local function shut()
	hideAll()
	if #queue > 0 then task.defer(showNext) end
end

ok.Activated:Connect(shut)
close.Activated:Connect(shut)
dim.Activated:Connect(function()
	if win.Visible then shut() end
end)
ControllerNavigation.RegisterBack(win, shut)

local function fillCard(card, h)
	local a = select(2, SE.find(h.species)) or {}
	local base = a.color or Color3.new(1, 1, 1)
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	local grad = card:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, base:Lerp(Color3.new(1, 1, 1), 0.14)),
			ColorSequenceKeypoint.new(0.5, base),
			ColorSequenceKeypoint.new(1, base:Lerp(Color3.new(0, 0, 0), 0.1)),
		})
	end
	local photo = card:FindFirstChild("Photo")
	if photo and a.cell then SE.icon(photo, egg, a.cell) end
	local name = card:FindFirstChild("PetName")
	if name then name.Text = h.species end
	local info = card:FindFirstChild("Info")
	if info then
		local size = Cfg.SIZES[h.size] and Cfg.SIZES[h.size].name or ""
		local mut = Mutations.byId(h.mutation)
		if h.sold then
			info.Text = "Sold (bag full)"
		elseif mut then
			local c = mut.glow or mut.light or Color3.new(1, 1, 1)
			info.RichText = true
			info.Text = ("%s <font color=\"#%s\">%s</font>"):format(size, c:ToHex(), mut.name)
		else
			info.Text = size
		end
	end
end

showNext = function()
	if busy or #queue == 0 then return end
	busy = true
	local data = table.remove(queue, 1)
	token += 1
	local mine = token
	fit()
	if not blurHeld then
		blurHeld = true
		UIKit.blurHold(true)
	end
	dim.Visible = true
	holder.Visible = true
	win.Visible = false
	stage.Visible = true
	stageGlow.Visible = true
	stage.Rotation = 0
	stage.Size = UDim2.fromOffset(320, 320)
	local t0 = os.clock()
	while not data.skipShake and os.clock() - t0 < 1.2 do
		RunService.RenderStepped:Wait()
		if token ~= mine then return end
		local k = (os.clock() - t0) / 1.2
		stage.Rotation = math.sin(os.clock() * (18 + 20 * k)) * (4 + 14 * k)
		local s = 320 * (1 + 0.08 * k)
		stage.Size = UDim2.fromOffset(s, s)
	end
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	stage.Visible = false
	stageGlow.Visible = false
	win.Visible = true
	for i, h in ipairs(data.list or {}) do
		if token ~= mine then return end
		local card = template:Clone()
		card.Name = "Pet" .. i
		card.LayoutOrder = i
		card.Visible = true
		fillCard(card, h)
		local pop = Instance.new("UIScale")
		pop.Scale = 0.2
		pop.Parent = card
		card.Parent = grid
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(#data.list > 10 and 0.04 or 0.12)
	end
end

local function playHatch(data)
	if #data.list == 0 then return end
	table.insert(queue, data)
	showNext()
end

remote.OnClientEvent:Connect(function(action, data)
	if action == "hatched" and type(data) == "table" and type(data.list) == "table" then
		task.spawn(playHatch, data)
	end
end)

local cam = workspace.CurrentCamera
if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
