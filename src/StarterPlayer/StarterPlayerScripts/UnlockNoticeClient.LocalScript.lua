local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Cfg = require(RS:WaitForChild("GameConfig"))
local Rods = require(RS:WaitForChild("RodConfig"))
local U = require(RS:WaitForChild("UpgradeConfig"))
local Dummies = require(RS:WaitForChild("DummyConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")

local WHITE = Color3.new(1, 1, 1)
local NC = (function()
	local ok, cfg = pcall(require, RS:WaitForChild("Shared"):WaitForChild("Config"))
	return ok and type(cfg) == "table" and type(cfg.UnlockNotice) == "table" and cfg.UnlockNotice or {}
end)()
local SHOW_TIME = tonumber(NC.ShowTime) or 6
local REHIDE = tonumber(NC.Rehide) or 300
local LEAVE_GRACE = tonumber(NC.LeaveGrace) or 1.5
local TX = type(NC.Texts) == "table" and NC.Texts or {}
local NEAR = 26
local DUMMY_TONE = Color3.fromRGB(255, 140, 30)
local GUN_TONE = Color3.fromRGB(255, 140, 30)
local CROSSHAIR = U.MILL and U.MILL.icon or "rbxassetid://127366082699138"

local gui = pg:WaitForChild("UnlockNoticeGui", math.huge)
local fade = gui:WaitForChild("Fade")
local holder = gui:WaitForChild("Holder")
local fit = holder:WaitForChild("Fit")
local card = holder:WaitForChild("Card")
local pop = card:WaitForChild("Pop")
local head = card:WaitForChild("TitleBar")
local headGrad = head:WaitForChild("Gradient")
local title = head:WaitForChild("Title")
local close = head:WaitForChild("Close")
local box = card:WaitForChild("IconBox")
local glow = box:WaitForChild("Glow")
local preview = box:WaitForChild("Preview")
local icon = box:WaitForChild("Icon")
local sub = card:WaitForChild("Sub")
local name = card:WaitForChild("ItemName")
local nameGrad = name:WaitForChild("Shine")
local costRow = card:WaitForChild("Cost")
local cost = costRow:WaitForChild("Value")
local act = card:WaitForChild("Action")
local actLabel = act:WaitForChild("Label")
local gscale = act:WaitForChild("Pulse")
holder.Visible = false
fade.Visible = false
local Motion = require(RS:WaitForChild("Shared"):WaitForChild("MenuMotion"))
local closing = false
pcall(function()
	require(RS:WaitForChild("Shared"):WaitForChild("WindowSkin")).button(act)
end)

local rodRemote = RS:WaitForChild("Remotes"):WaitForChild("Rods")
local plotRemote = RS:WaitForChild("Remotes"):WaitForChild("PlotUpgrade")
local okFx, Fx = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("FishFx")) end)
local okSfx, Sfx = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("Sfx")) end)

-- BUY! buys right here; a smaller SHOP button under it still takes you to the shop.
act.Position = UDim2.new(1, -82, 0, 82)
act.Size = UDim2.fromOffset(128, 56)
local shopBtn = act:Clone()
shopBtn.Name = "ShopLink"
shopBtn.Position = UDim2.new(1, -82, 0, 131)
shopBtn.Size = UDim2.fromOffset(104, 30)
shopBtn.Parent = card
local shopLabel = shopBtn:FindFirstChild("Label")
if shopLabel then shopLabel.Text = "SHOP" end
local shopScale = shopBtn:FindFirstChild("Pulse")
-- recolour the copy blue so the two buttons read differently
for _, g in ipairs(shopBtn:GetDescendants()) do
	if g:IsA("UIGradient") then
		local keys = {}
		for _, k in ipairs(g.Color.Keypoints) do
			local _, sat, val = k.Value:ToHSV()
			table.insert(keys, ColorSequenceKeypoint.new(k.Time, Color3.fromHSV(0.58, sat, val)))
		end
		g.Color = ColorSequence.new(keys)
	elseif g:IsA("Frame") and g.BackgroundTransparency < 1 then
		local _, sat, val = g.BackgroundColor3:ToHSV()
		if sat > 0.25 then g.BackgroundColor3 = Color3.fromHSV(0.58, sat, val) end
	end
end
local rodModels = RS:WaitForChild("RodModels")
local wallet = plr:WaitForChild("wallet", math.huge)

local owned

local function coins()
	local c = wallet:FindFirstChild("Coins")
	return c and c.Value or 0
end

local function myPlot()
	local map = workspace:FindFirstChild("GameWorld")
	local pens = map and map:FindFirstChild("SpawnPens")
	local mills = map and map:FindFirstChild("Treadmills")
	if not (pens and mills) then return nil end
	for _, pen in ipairs(pens:GetChildren()) do
		if pen:GetAttribute("OwnerUserId") == plr.UserId then
			return mills:FindFirstChild("Mill_" .. pen.Name)
		end
	end
	return nil
end

local function myDummyLevel()
	local mill = myPlot()
	return mill and math.floor(tonumber(mill:GetAttribute("MillLevel")) or 1) or nil
end

local function nextGun()
	if not owned then return nil end
	local shop, best = {}, 0
	for _, f in ipairs(Rods.LIST) do
		if not f.robux then
			table.insert(shop, f)
			if owned[f.id] then best = #shop end
		end
	end
	return shop[best + 1]
end

local function dummyInfo(level)
	local entry = Dummies.get(level)
	return { level = level, name = entry.name, color = entry.color, icon = entry.icon, model = Dummies.model(level) }
end

local function candidates()
	local list = {}
	local money = coins()
	local f = nextGun()
	if f and money >= (f.price or math.huge) then
		list[#list + 1] = { key = "Gun:" .. f.id, kind = "gun", def = f, price = f.price }
	end
	local level = myDummyLevel()
	if level and level < U.maxLevel("MILL") then
		local price = U.price("MILL", level)
		if price and money >= price then
			list[#list + 1] = { key = "Dummy:" .. level, kind = "dummy", level = level, price = price }
		end
	end
	return list
end

local function gunShopPos()
	local shops = workspace:FindFirstChild("GameWorld") and workspace.GameWorld:FindFirstChild("Shops")
	local ring = shops and shops:FindFirstChild("ShopRodRing")
	return ring and ring:GetPivot().Position or nil
end

local function dummySign()
	local mill = myPlot()
	local sign = mill and mill:FindFirstChild("Sign")
	return sign and sign:FindFirstChild("Board") or nil
end

local function targetOf(c)
	if c.kind == "gun" then
		local p = gunShopPos()
		return p and { spot = p + Vector3.new(0, 0, 9), look = p }
	end
	local board = dummySign()
	if not board then return nil end
	local sg = pg:FindFirstChild("UpgradeSign_MILL")
	local normal = board.CFrame:VectorToWorldSpace(Vector3.FromNormalId(sg and sg.Face or Enum.NormalId.Front))
	normal = Vector3.new(normal.X, 0, normal.Z)
	if normal.Magnitude < 0.1 then normal = Vector3.new(0, 0, 1) end
	return { spot = board.Position + normal.Unit * 8, look = board.Position }
end

local function nearTarget(c)
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local t = targetOf(c)
	if not (hrp and t) then return false end
	local d = hrp.Position - t.look
	return Vector3.new(d.X, 0, d.Z).Magnitude < NEAR
end

local function moveTo(spot, lookAt)
	local char = plr.Character
	if not (char and char:FindFirstChild("HumanoidRootPart")) then return end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(spot + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), params)
	local pos = Vector3.new(spot.X, (hit and hit.Position.Y or spot.Y) + 3.5, spot.Z)
	char:PivotTo(CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z)))
end

local function busy()
	if plr:GetAttribute("Throwing") == true or plr:GetAttribute("Trading") == true then return true end
	if plr:GetAttribute("OnTreadmill") == true then return true end
	if plr:GetAttribute("ScopeReady") == true or plr:GetAttribute("ScopeFlying") == true then return true end
	if plr:GetAttribute("ShotTarget") ~= nil then return true end
	if pg:GetAttribute("HotbarMenuOpen") == true then return true end
	local blur = game:GetService("Lighting"):FindFirstChild("PanelBlur")
	if blur and blur.Enabled then return true end
	local cine = pg:FindFirstChild("ThrowCinematic")
	local top = cine and cine:FindFirstChild("TopBar")
	return top ~= nil and top.Size.Y.Scale > 0.001
end

local spin
local function stopSpin()
	if spin then spin:Disconnect() spin = nil end
	for _, c in ipairs(preview:GetChildren()) do c:Destroy() end
	preview.CurrentCamera = nil
end

local function showModel(src, isRod)
	stopSpin()
	if not src then return false end
	local m = src:Clone()
	if m:IsA("BasePart") then
		local h = Instance.new("Model")
		m.Parent = h
		m = h
	end
	if not m:IsA("Model") then m:Destroy() return false end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored = true end
		if p:IsA("Script") or p:IsA("LocalScript") then p:Destroy() end
	end
	m:PivotTo(CFrame.new())
	m.Parent = preview
	if isRod then
		-- long thin rod: put it on the diagonal and fill the box with it
		m:PivotTo(CFrame.Angles(0, 0, math.rad(20)))
		local rcf, rsize = m:GetBoundingBox()
		local rc = rcf.Position
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local extent = math.max(rsize.X, rsize.Y) * 0.5
		cam.CFrame = CFrame.lookAt(rc + Vector3.new(0, 0, extent / math.tan(math.rad(15)) * 0.98), rc)
		cam.Parent = preview
		preview.CurrentCamera = cam
		local base = m:GetPivot()
		spin = RunService.RenderStepped:Connect(function()
			local t = os.clock()
			m:PivotTo(CFrame.new(rc) * CFrame.Angles(0, math.sin(t * 1.6) * 0.35, math.sin(t * 2.2) * 0.06) * CFrame.new(-rc) * base)
		end)
		return true
	end
	local cf, size = m:GetBoundingBox()
	local centre = cf.Position
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local dist = math.max(size.X, size.Y, size.Z) / math.tan(math.rad(15)) * 0.62
	cam.CFrame = CFrame.lookAt(centre + Vector3.new(0, dist * 0.35, dist), centre)
	cam.Parent = preview
	preview.CurrentCamera = cam
	local angle = 0
	spin = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.9
		m:PivotTo(CFrame.new(centre) * CFrame.Angles(0, angle, 0) * CFrame.new(-centre))
	end)
	return true
end

local current
local dismissed = {}
local going = false
local shownAt = 0
local hovering = false

local function paint(c)
	local col, label, heading, subText, img, model
	if c.kind == "gun" then
		col = c.def.color or GUN_TONE
		heading, subText, label = TX.GunTitle or "NEW ROD READY!", TX.GunSub or "YOU CAN NOW BUY", TX.GunButton or "BUY!"
		name.Text = string.upper(c.def.name or TX.GunFallback or "New Rod")
		model = rodModels:FindFirstChild(c.def.model or "")
	else
		local nextLevel = c.level + 1
		local info = dummyInfo(nextLevel)
		col = info.color or DUMMY_TONE
		heading, subText, label = TX.DummyTitle or "READY TO UPGRADE!", TX.DummySub or "YOUR POND CAN BECOME", TX.DummyButton or "UPGRADE!"
		local base = (type(info.name) == "string" and info.name ~= "") and info.name or TX.DummyFallback or "Fishing Pond"
		name.Text = string.upper((TX.DummyLevel or "%s Lv. %d"):format(base, nextLevel))
		img = info.icon
		model = info.model
	end
	title.Text = heading
	sub.Text = subText
	actLabel.Text = label
	local light = col:Lerp(WHITE, 0.45)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.35)
	headGrad.Color = ColorSequence.new(dark, col)
	nameGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.45, light),
		ColorSequenceKeypoint.new(1, col),
	})
	glow.ImageColor3 = col
	cost.Text = Cfg.fmtMoney(c.price)
	local has3D = showModel(model, c.kind == "gun")
	preview.Visible = has3D
	icon.Visible = not has3D
	if not has3D then icon.Image = img or CROSSHAIR end
end

local function show(c)
	paint(c)
	current = c
	shownAt = os.clock()
	if holder.Visible and not closing then return end
	closing = false
	holder.Visible = true
	card.Rotation = 0
	card.Position = UDim2.new()
	Motion.open(pop, 1, false)
	gscale.Scale = 1
end

local function hide()
	current = nil
	hovering = false
	if not holder.Visible or closing then return end
	closing = true
	Motion.close(card, function()
		closing = false
		if current == nil then
			holder.Visible = false
			stopSpin()
		end
	end, false)
end

local function wanted()
	if going or busy() then return nil end
	for _, c in ipairs(candidates()) do
		local at = dismissed[c.key]
		if not (at and os.clock() - at < REHIDE) and not nearTarget(c) then
			return c
		end
	end
	return nil
end

local function refit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	fit.Scale = math.clamp(math.min(vp.Y / 820, vp.X / 900), 0.55, 1)
end

local function dismiss()
	if current then dismissed[current.key] = os.clock() end
	hide()
end
close.Activated:Connect(dismiss)
local closeHover = close:FindFirstChild("Hover")
if closeHover then
	close.MouseEnter:Connect(function() TweenService:Create(closeHover, TweenInfo.new(0.1), { BackgroundTransparency = 0.78 }):Play() end)
	close.MouseLeave:Connect(function() TweenService:Create(closeHover, TweenInfo.new(0.1), { BackgroundTransparency = 1 }):Play() end)
end

card.MouseEnter:Connect(function() hovering = true end)
card.MouseLeave:Connect(function()
	hovering = false
	shownAt = math.max(shownAt, os.clock() - SHOW_TIME + LEAVE_GRACE)
end)

act.MouseButton1Down:Connect(function()
	TweenService:Create(gscale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
end)
local function release()
	TweenService:Create(gscale, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
act.MouseButton1Up:Connect(release)
act.MouseLeave:Connect(release)

local function fadeTo(a, t)
	fade.Visible = true
	local tw = TweenService:Create(fade, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { BackgroundTransparency = a })
	tw:Play()
	tw.Completed:Wait()
	if a >= 1 then fade.Visible = false end
end

-- SHOP: teleport to the shop / pond sign (the old behaviour)
local function go()
	local c = current
	if going or not c then return end
	going = true
	hide()
	local t = targetOf(c)
	if t then
		fadeTo(0, 0.25)
		moveTo(t.spot, t.look)
		task.wait(0.15)
		fadeTo(1, 0.35)
	end
	task.delay(2, function() going = false end)
end

-- BUY!: buy it right now through the same server checks as the shop (rods are equipped at once)
local buying -- { key, kind, at }
local function buyNow()
	local c = current
	if going or not c then return end
	if coins() < (c.price or math.huge) then
		if okSfx then pcall(Sfx.play, "deny") end
		return
	end
	going = true
	buying = { key = c.key, kind = c.kind, at = os.clock() }
	dismissed[c.key] = os.clock()
	hide()
	if c.kind == "gun" then
		rodRemote:FireServer("buy", c.def.id)
	else
		plotRemote:FireServer("buy", "MILL")
	end
	task.delay(1, function() going = false end)
end
local function fresh() return buying ~= nil and os.clock() - buying.at < 4 end
act.Activated:Connect(buyNow)
shopBtn.Activated:Connect(go)
if shopScale then
	shopBtn.MouseButton1Down:Connect(function() TweenService:Create(shopScale, TweenInfo.new(0.06), { Scale = 0.94 }):Play() end)
	shopBtn.MouseButton1Up:Connect(function() TweenService:Create(shopScale, TweenInfo.new(0.1), { Scale = 1 }):Play() end)
end
plotRemote.OnClientEvent:Connect(function(action, data)
	if not fresh() or buying.kind ~= "dummy" then return end
	if action == "upgraded" then
		local lvl = type(data) == "table" and tonumber(data.level) or nil
		if okFx then pcall(Fx.message, lvl and ("POND LEVEL %d!"):format(lvl) or "POND UPGRADED!", Color3.fromRGB(120, 255, 140), 1.8) end
		buying = nil
	elseif action == "deny" then
		dismissed[buying.key] = nil
		buying = nil
	end
end)

UIS.InputBegan:Connect(function(input, processed)
	if processed or not holder.Visible or not current then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.G or k == Enum.KeyCode.ButtonY then
		buyNow()
	elseif k == Enum.KeyCode.ButtonX then
		dismiss()
	end
end)

rodRemote.OnClientEvent:Connect(function(action, data)
	if action == "state" and type(data) == "table" and type(data.owned) == "table" then
		owned = data.owned
	elseif fresh() and buying.kind == "gun" then
		if action == "bought" then
			if okFx then pcall(Fx.message, string.upper(tostring(data)) .. " EQUIPPED!", Color3.fromRGB(120, 255, 140), 1.8) end
			if okSfx then pcall(Sfx.play, "success") end
			buying = nil
			rodRemote:FireServer("state")
		elseif action == "deny" then
			dismissed[buying.key] = nil
			buying = nil
		end
	end
end)
task.delay(2, function() rodRemote:FireServer("state") end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	refit()
	local ok, c = pcall(wanted)
	if not ok then
		warn("[UnlockNotice] " .. tostring(c))
		c = nil
	end
	if c then
		if not current or current.key ~= c.key then
			show(c)
		elseif (not hovering and os.clock() - shownAt >= SHOW_TIME) or os.clock() - shownAt >= SHOW_TIME * 3 then
			dismiss()
		end
	elseif current then
		hide()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if not holder.Visible then return end
	glow.Rotation = (glow.Rotation + dt * 40) % 360
	nameGrad.Offset = Vector2.new(0, math.sin(os.clock() * 2.2) * 0.12)
end)
