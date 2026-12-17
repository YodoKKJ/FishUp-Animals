local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local AssetQueue = require(RS:WaitForChild("Shared"):WaitForChild("AssetQueue"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Fuse = require(RS:WaitForChild("FuseConfig"))
local TEXT = Fuse.TEXT
local PetPaint = require(RS:WaitForChild("AnimalPaint"))
local Mutations = require(RS:WaitForChild("MutationConfig"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Fuse")

local K = UIKit.Palette
local WHITE = UIKit.WHITE

local money = Cfg.fmtMoney

local BLUE = Color3.fromRGB(40, 150, 255)
local GOLD = Color3.fromRGB(255, 176, 20)
local YELLOW = Color3.fromRGB(255, 230, 60)
local LOCKED = Color3.fromRGB(120, 140, 175)
local PCT_GREEN = Color3.fromRGB(60, 255, 40)
local PCT_RED = Color3.fromRGB(255, 40, 40)
local TIER_TONE = {
	Color3.fromRGB(20, 200, 200),
	Color3.fromRGB(60, 200, 40),
	Color3.fromRGB(40, 140, 255),
	Color3.fromRGB(255, 190, 20),
	Color3.fromRGB(255, 80, 150),
	Color3.fromRGB(255, 120, 20),
}
local function toneOf(tier)
	return TIER_TONE[tonumber(tier) or 1] or BLUE
end

local function coins()
	local w = plr:FindFirstChild("wallet")
	local c = w and w:FindFirstChild("Coins")
	return c and c.Value or 0
end

local function sizeName(size)
	local s = Cfg.SIZES[tonumber(size) or 1]
	return s and s.name or "Normal"
end

local function incomeOf(t)
	return Cfg.petIncome(t:GetAttribute("AnimalZone") or 1, t:GetAttribute("AnimalSize") or 1,
		t:GetAttribute("AnimalTier") or 1, t:GetAttribute("Luck"))
end

local function kindName(t)
	local species = tostring(t:GetAttribute("Species") or t.Name)
	local def = Mutations.byId(t:GetAttribute("Mutation"))
	if def and def.name then return ("%s %s"):format(def.name, species) end
	return species
end

local GLOW_IMAGE = "rbxassetid://75235337881072"
local glowImages = {}
local function paintCard(card, tone, raw)
	if not raw then
		local h, s = tone:ToHSV()
		tone = Color3.fromHSV(h, math.max(s, 0.8), 1)
	end
	local g = card:FindFirstChild("Gradient")
	if g then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tone:Lerp(WHITE, 0.16)),
			ColorSequenceKeypoint.new(0.28, tone),
			ColorSequenceKeypoint.new(1, tone:Lerp(Color3.new(0, 0, 0), 0.1)),
		})
		local rim = card:FindFirstChild("LightRimFrame")
		local rs = rim and rim:FindFirstChildOfClass("UIStroke")
		if rs then
			rs.Color = WHITE
			local sg = rs:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
			local pts = {}
			for _, k in ipairs(g.Color.Keypoints) do
				table.insert(pts, ColorSequenceKeypoint.new(k.Time, k.Value:Lerp(WHITE, 0.3)))
			end
			sg.Color = ColorSequence.new(pts)
			sg.Rotation = g.Rotation
			sg.Parent = rs
		end
	end
	local glow = card:FindFirstChild("DarkGlow")
	if glow then glow.Glow.ImageColor3 = tone:Lerp(WHITE, 0.5) end
end

local function glowBehind(card, vp, W, H)
	W = W or card.Size.X.Offset
	H = H or card.Size.Y.Offset
	local holder = card:FindFirstChild("DarkGlow")
	if not holder then
		holder = Instance.new("Frame")
		holder.Name = "DarkGlow"
		holder.BackgroundTransparency = 1
		holder.ClipsDescendants = true
		holder.Position = UDim2.fromOffset(4, 4)
		holder.Size = UDim2.new(1, -8, 1, -8)
		local img = Instance.new("ImageLabel")
		img.Name = "Glow"
		img.BackgroundTransparency = 1
		img.Image = GLOW_IMAGE
		img.ImageTransparency = 0.25
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Parent = holder
		table.insert(glowImages, img)
		holder.Parent = card
	end
	holder.ZIndex = vp.ZIndex - 1
	holder.Glow.ZIndex = vp.ZIndex - 1
	local w = vp.Size.X.Offset + vp.Size.X.Scale * W
	local h = vp.Size.Y.Offset + vp.Size.Y.Scale * H
	local x = vp.Position.X.Offset + vp.Position.X.Scale * W + w * (0.5 - vp.AnchorPoint.X)
	local y = vp.Position.Y.Offset + vp.Position.Y.Scale * H + h * (0.5 - vp.AnchorPoint.Y)
	local side = math.max(w, h, 60) * 1.35
	holder.Glow.Size = UDim2.fromOffset(side, side)
	holder.Glow.Position = UDim2.fromOffset(x - 4, y - 4)
	return holder
end

local function clearView(vp)
	for _, c in ipairs(vp:GetChildren()) do
		if c:IsA("Model") or c:IsA("Camera") then c:Destroy() end
	end
end

local function petPreview(vp, tool)
	clearView(vp)
	local holder = Instance.new("Model")
	local handle = tool:FindFirstChild("Handle")
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p:Clone()
			for _, child in ipairs(c:GetChildren()) do
				if not (child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceGui") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then child:Destroy() end
			end
			c.Anchored = true
			local rest = p:GetAttribute("RestOffset")
			if handle and typeof(rest) == "CFrame" then c.CFrame = handle.CFrame * rest end
			c.Parent = holder
		end
	end
	if #holder:GetChildren() == 0 then holder:Destroy() return end
	holder.Parent = vp
	AssetQueue.want(holder)
	local cf, size = holder:GetBoundingBox()
	local eye, up = PetPaint.viewDir(holder:GetChildren(), tool)
	eye = eye or Vector3.new(0.6, 0.35, 1).Unit
	up = up or Vector3.yAxis
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	local radius = size.Magnitude * 0.5
	cam.CFrame = CFrame.lookAt(cf.Position + eye * (radius / math.tan(math.rad(16)) * 1.05), cf.Position, up)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("FuseMachineGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("FuseMachine")
local scale = shell:FindFirstChild("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local closeBtn = header:WaitForChild("Close")
local box = frame:WaitForChild("Result")
local resultIcon = box:FindFirstChild("ResultIcon")
local resultScale = resultIcon and resultIcon:FindFirstChildOfClass("UIScale")
local resultText = box:FindFirstChild("ResultText")
local pctText = box:FindFirstChild("Pct")
local question = box:FindFirstChild("Question")
local resultView = box:FindFirstChild("Preview")
local info = frame:FindFirstChild("Info")
local picker = frame:WaitForChild("Picker")
local grid = picker:WaitForChild("Grid")
local template = grid:WaitForChild("PetTemplate")
local emptyNote = picker:FindFirstChild("Empty")
local note = gui:FindFirstChild("Note")

template.Visible = false
do
	local title = picker:FindFirstChild("Title")
	if title then title.Text = TEXT.Choose end
	local l1, l2 = frame:FindFirstChild("Line1"), frame:FindFirstChild("Line2")
	if l1 then l1.Text = ('Put <font color="#FF2E2E">%d</font> of the same pet in the machine'):format(Fuse.SLOTS) end
	if l2 then l2.Text = 'Get that pet back with a <font color="#3CFF1E">new random size</font>' end
end

local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return 0.8 end
	local s = require(RS.Shared.MenuScale).compute(frame.Size.X.Offset + 20, frame.Size.Y.Offset + 39, cam.ViewportSize, GuiService:GetGuiInset().Y)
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

local chosen = {}
local state = { cost = 0, inSize = 0 }
local showingResult = false
local slots = {}
local openPicker
local refresh

local noteColour = note and note.TextColor3 or K.close.hi
local noteToken = 0
local function say(text, colour)
	if not note then return end
	noteToken += 1
	local mine = noteToken
	note.Text = text
	note.TextColor3 = colour or noteColour
	note.Visible = true
	task.delay(2.6, function()
		if noteToken == mine then note.Visible = false end
	end)
end

for i = 1, Fuse.SLOTS do
	local s = frame:FindFirstChild("Slot" .. i)
	if s then
		local add = s:FindFirstChild("Add")
		local remove = s:FindFirstChild("Remove")
		if add then add.Visible = false end
		if remove then remove.Visible = false end
		local title = s:FindFirstChild("Title")
		if title then
			title.Position = UDim2.fromOffset(8, 6)
			title.Size = UDim2.new(1, -16, 0, 28)
		end
		local q = s:WaitForChild("Question")
		local pick = s:WaitForChild("Pick")
		pick.Activated:Connect(function() openPicker() end)
		slots[i] = {
			block = s, title = title, view = s:FindFirstChild("Pet"), question = q, shown = nil,
		}
		if slots[i].view then
			slots[i].glow = glowBehind(s, slots[i].view)
			slots[i].glow.Visible = false
		end
		paintCard(s, BLUE)
	end
end

local doFuse
local _, _, setFuseText, setFuseTone = UIKit.adoptButton(frame:WaitForChild("Fuse"), {
	tone = K.ready,
	onClick = function() doFuse() end,
})

local cardsPanel = frame:FindFirstChild("CardsPanel")
local function closePicker()
	picker.Visible = false
	if cardsPanel then cardsPanel.Visible = true end
end
picker:SetAttribute("HidesHotbar", true)
ControllerNavigation.RegisterBack(picker, closePicker)
local back = picker:FindFirstChild("Back")
if back then UIKit.adoptButton(back, { tone = K.close, onClick = closePicker }) end

local function petTools()
	local out = {}
	for _, holder in ipairs({ plr:FindFirstChildOfClass("Backpack"), plr.Character }) do
		for _, t in ipairs(holder and holder:GetChildren() or {}) do
			if t:IsA("Tool") and t:GetAttribute("AnimalZone") then table.insert(out, t) end
		end
	end
	local income = {}
	for _, t in ipairs(out) do income[t] = incomeOf(t) end
	table.sort(out, function(a, b)
		local ta, tb = a:GetAttribute("AnimalTier") or 1, b:GetAttribute("AnimalTier") or 1
		if ta ~= tb then return ta > tb end
		if income[a] ~= income[b] then return income[a] > income[b] end
		return a.Name < b.Name
	end)
	return out, income
end

local function owned(t)
	return t and (t.Parent == plr:FindFirstChildOfClass("Backpack") or (plr.Character ~= nil and t.Parent == plr.Character))
end

local function kindKey(t)
	return table.concat({
		tostring(t:GetAttribute("AnimalZone")),
		tostring(t:GetAttribute("Species")),
		tostring(t:GetAttribute("AnimalTier") or 1),
		tostring(t:GetAttribute("Mutation")),
	}, "|")
end

local resultEmpty = resultIcon and resultIcon.ImageColor3 or Color3.new(0, 0, 0)
local resultGlow = resultView and glowBehind(box, resultView)
if resultGlow then resultGlow.Visible = false end
local function resetResult()
	paintCard(box, GOLD)
	if resultGlow then resultGlow.Visible = false end
	if showingResult then
		showingResult = false
		if resultIcon then resultIcon.ImageColor3 = resultEmpty end
		if resultView then
			resultView.Visible = false
			clearView(resultView)
		end
	end
	if resultIcon then resultIcon.Visible = false end
	if question then question.Visible = true end
	if resultText then
		resultText.Text = ""
		resultText.TextColor3 = WHITE
		resultText.Visible = false
	end
	if pctText then
		pctText.Text = TEXT.Waiting
		pctText.TextColor3 = WHITE
		pctText.Visible = true
	end
end

openPicker = function()
	for _, c in ipairs(grid:GetChildren()) do
		if c:IsA("GuiObject") and c ~= template then c:Destroy() end
	end
	local tools, income = petTools()
	local kinds, order = {}, {}
	for _, t in ipairs(tools) do
		local k = kindKey(t)
		if not kinds[k] then
			kinds[k] = {}
			table.insert(order, k)
		end
		table.insert(kinds[k], t)
	end
	local place = {}
	for i, k in ipairs(order) do place[k] = i end
	table.sort(order, function(a, b)
		local fa, fb = #kinds[a] >= Fuse.SLOTS, #kinds[b] >= Fuse.SLOTS
		if fa ~= fb then return fa end
		return place[a] < place[b]
	end)
	local cell = grid:FindFirstChildOfClass("UIGridLayout")
	local n = 0
	for _, k in ipairs(order) do
		local list = kinds[k]
		local t = list[1]
		local ready = #list >= Fuse.SLOTS
		n += 1
		local tier = t:GetAttribute("AnimalTier")
		local card = template:Clone()
		card.Name = "Pet" .. n
		card:SetAttribute("IsTemplate", nil)
		card.LayoutOrder = n
		card.Visible = true
		card.Parent = grid
		local vp = card:FindFirstChild("Preview")
		if vp then
			petPreview(vp, t)
			glowBehind(card, vp, cell and cell.CellSize.X.Offset or 148, cell and cell.CellSize.Y.Offset or 170)
		end
		paintCard(card, ready and toneOf(tier) or LOCKED, not ready)
		local name = card:FindFirstChild("Name")
		if name then
			name.Text = kindName(t)
			name.TextColor3 = WHITE
		end
		local sub = card:FindFirstChild("Sub")
		if sub then
			sub.Text = ready and ("x%d"):format(#list) or ("%d/%d"):format(#list, Fuse.SLOTS)
			sub.TextColor3 = ready and YELLOW or WHITE
		end
		card.Activated:Connect(function()
			if not ready then
				say(TEXT.Need:format(Fuse.SLOTS))
				return
			end
			local pickList = table.clone(list)
			table.sort(pickList, function(a, b) return (income[a] or 0) < (income[b] or 0) end)
			table.clear(chosen)
			for i = 1, Fuse.SLOTS do chosen[i] = pickList[i] end
			resetResult()
			closePicker()
			refresh()
		end)
	end
	if emptyNote then
		emptyNote.Visible = n == 0
		emptyNote.Text = TEXT.NoPets
	end
	picker.Visible = true
	if cardsPanel then cardsPanel.Visible = false end
end

refresh = function()
	for i = 1, Fuse.SLOTS do
		if not (chosen[i] and owned(chosen[i])) then
			table.clear(chosen)
			break
		end
	end
	local count, ref = 0, nil
	for i = 1, Fuse.SLOTS do
		local s, t = slots[i], chosen[i]
		if s then
			if t then
				count += 1
				ref = ref or t
				if s.title then
					s.title.Text = ("%s %s"):format(sizeName(t:GetAttribute("AnimalSize")), tostring(t:GetAttribute("Species") or t.Name))
					s.title.TextColor3 = WHITE
				end
				paintCard(s.block, toneOf(t:GetAttribute("AnimalTier")))
				if s.glow then s.glow.Visible = true end
				if s.question then s.question.Visible = false end
				if s.view then
					s.view.Visible = true
					if s.shown ~= t then
						s.shown = t
						petPreview(s.view, t)
					end
				end
			else
				if s.title then s.title.Text = "" end
				paintCard(s.block, BLUE)
				if s.glow then s.glow.Visible = false end
				if s.question then s.question.Visible = true end
				if s.view then
					s.view.Visible = false
					if s.shown then
						s.shown = nil
						clearView(s.view)
					end
				end
			end
		end
	end

	local text
	if count < Fuse.SLOTS then
		table.clear(chosen)
		state.cost = 0
		setFuseText(TEXT.ChoosePet)
		setFuseTone(K.ready)
		text = TEXT.Info:format(Fuse.SLOTS)
	else
		local cost = 0
		for i = 1, Fuse.SLOTS do cost += Fuse.cost(chosen[i]) end
		cost = math.floor(cost / Fuse.SLOTS + 0.5)
		state.cost = cost
		setFuseText(TEXT.Fuse:format(money(cost)))
		setFuseTone(coins() >= cost and K.ready or K.close)
		text = TEXT.YouGet:format(kindName(ref))
	end
	if info then info.Text = text end
end

doFuse = function()
	local tools = {}
	local sizeSum = 0
	for i = 1, Fuse.SLOTS do
		if not chosen[i] then
			openPicker()
			return
		end
		tools[i] = chosen[i]
		sizeSum += tonumber(chosen[i]:GetAttribute("AnimalSize")) or 1
	end
	if coins() < (state.cost or 0) then
		say(TEXT.NoMoney)
		return
	end
	state.inSize = sizeSum / Fuse.SLOTS
	remote:FireServer("fuse", tools)
end

remote.OnClientEvent:Connect(function(action, data)
	if action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
		say(tostring(data))
	elseif action == "fused" and type(data) == "table" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("fuse")
		table.clear(chosen)
		showingResult = true
		local newSize = tonumber(data.size) or 1
		local colour = YELLOW
		if newSize > (state.inSize or 0) + 0.01 then
			colour = PCT_GREEN
		elseif newSize < (state.inSize or 0) - 0.01 then
			colour = PCT_RED
		end
		paintCard(box, GOLD)
		if resultIcon then resultIcon.ImageColor3 = WHITE end
		if resultText then
			resultText.Text = tostring(data.species or "")
			resultText.TextColor3 = WHITE
			resultText.Visible = true
		end
		if question then question.Visible = false end
		if pctText then
			pctText.Text = string.upper(sizeName(newSize))
			pctText.TextColor3 = colour
			local st = pctText:FindFirstChildOfClass("UIStroke")
			if st then st.Thickness = 3.5 end
			pctText.Visible = true
		end
		local newTool
		local bag = plr:FindFirstChildOfClass("Backpack")
		for _ = 1, 20 do
			for _, t in ipairs(bag and bag:GetChildren() or {}) do
				if t:IsA("Tool") and data.key and t:GetAttribute("SaveKey") == data.key then newTool = t break end
			end
			if newTool then break end
			task.wait(0.1)
		end
		if newTool and resultView then
			petPreview(resultView, newTool)
			resultView.Visible = true
			if resultGlow then resultGlow.Visible = true end
			if resultIcon then resultIcon.Visible = false end
		end
		if resultScale then
			resultScale.Scale = 0.4
			game:GetService("TweenService"):Create(resultScale,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		say(TEXT.Fused:format(sizeName(newSize), tostring(data.species or "pet")), K.ready.hi)
		refresh()
	end
end)

local isOpen, blurHeld, openedByRing = false, false, false

local function open()
	if isOpen then return end
	isOpen = true
	dim.Visible = true
	shell.Visible = true
	if not blurHeld then
		blurHeld = true
		UIKit.blurHold(true)
	end
	closePicker()
	resetResult()
	refresh()
	UIKit.popOpen(scale, fit())
end

local function shut()
	isOpen = false
	openedByRing = false
	table.clear(chosen)
	refresh()
	closePicker()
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

game:GetService("RunService").Heartbeat:Connect(function(dt)
	if not shell.Visible then return end
	for i = #glowImages, 1, -1 do
		local img = glowImages[i]
		if img.Parent then
			img.Rotation = (img.Rotation + dt * 8) % 360
		else
			table.remove(glowImages, i)
		end
	end
end)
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

local bus = RS:WaitForChild("Remotes"):FindFirstChild("OpenPanel")
if bus then
	bus.Event:Connect(function(id)
		if id == "FuseMachine" then
			open()
		elseif isOpen then
			shut()
		end
	end)
end

task.spawn(function()
	local function hook(bag)
		if not bag then return end
		bag.ChildAdded:Connect(function() if isOpen then refresh() end end)
		bag.ChildRemoved:Connect(function() if isOpen then refresh() end end)
	end
	hook(plr:WaitForChild("Backpack", 30))
	plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hook(c) end end)
	local wallet = plr:WaitForChild("wallet", 60)
	local c = wallet and wallet:WaitForChild("Coins", 30)
	if c then c.Changed:Connect(function() if isOpen then refresh() end end) end
end)

task.spawn(function()
	local world = workspace:WaitForChild("GameWorld", 60)
	local aux = world and world:WaitForChild("FuseMachine", 60)
	local ring = aux and aux:WaitForChild("FuseMachineRing", 60)
	if not ring then
		warn("[FUSE] no FuseMachineRing - the Fuse Machine only opens from code")
		return
	end
	local cf, size = ring:GetBoundingBox()
	local centre = cf.Position
	local halfX, halfZ = size.X / 2, size.Z / 2
	local inside = false
	while true do
		task.wait(0.15)
		local ch = plr.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then
			local rel = cf:PointToObjectSpace(root.Position)
			local flat = math.max(math.abs(rel.X) - halfX, math.abs(rel.Z) - halfZ)
			local level = math.abs(root.Position.Y - centre.Y) < 12
			if not inside and level and flat <= 0 and not plr:GetAttribute("Trading") then
				inside = true
				if not isOpen then
					if bus then bus:Fire("FuseMachine") else open() end
					openedByRing = true
				end
			elseif inside and (flat > 3 or not level) then
				inside = false
				if isOpen and openedByRing then shut() end
			end
		end
	end
end)
