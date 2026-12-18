local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local WindowSkin = require(RS:WaitForChild("Shared"):WaitForChild("WindowSkin"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Photos = require(RS:WaitForChild("PetIndexPhotos"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("PetIndex")

local K = UIKit.Palette
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local INK = Color3.fromRGB(14, 14, 18)

local ZONES = Cfg.ZONES
local PER_ZONE = 8

local GREY = { Color3.fromRGB(160, 166, 178), Color3.fromRGB(98, 103, 116) }
local GREEN = { Color3.fromRGB(110, 240, 60), Color3.fromRGB(22, 170, 30) }
local RARITY_COLOURS = {
	Common = { Color3.fromRGB(60, 230, 220), Color3.fromRGB(0, 160, 175) },
	Uncommon = { Color3.fromRGB(140, 236, 30), Color3.fromRGB(22, 178, 18) },
	Rare = { Color3.fromRGB(72, 188, 255), Color3.fromRGB(8, 104, 230) },
	Epic = { Color3.fromRGB(205, 120, 255), Color3.fromRGB(130, 45, 225) },
	Legendary = { Color3.fromRGB(255, 214, 30), Color3.fromRGB(255, 132, 0) },
}

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("PetIndexGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("Index")
local scale = shell:FindFirstChild("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local closeBtn = header:WaitForChild("Close")
local left = frame:WaitForChild("Left")
local zoneList = left:WaitForChild("ZoneList")
local template = zoneList:WaitForChild("ZoneTemplate")
local grid = frame:WaitForChild("Grid")
local preview = frame:WaitForChild("Preview")
local zoneBar = frame:WaitForChild("ZoneBar")
local mid = frame:WaitForChild("Middle")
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

-- Index bonus pill in the header: the bonus the player has now (best completed zone, not cumulative)
-- and the next one to aim for. Server attributes: IndexBonus (1 = none) and IndexBonusZone (0 = none).
local BONUS_FIRST = (Cfg.INDEX and Cfg.INDEX.BONUS_FIRST) or 1.2 -- same defaults as PetIndexService
local BONUS_STEP = (Cfg.INDEX and Cfg.INDEX.BONUS_STEP) or 0.1
local function bonusFor(zone) return BONUS_FIRST + BONUS_STEP * (zone - 1) end
local function multText(m)
	local s = string.format("%.2f", m):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. s
end
local bonusPill, bonusTop, bonusBottom
do
	bonusPill = Instance.new("Frame")
	bonusPill.Name = "IndexBonus"
	bonusPill.AnchorPoint = Vector2.new(1, 0.5)
	bonusPill.Position = UDim2.new(1, -100, 0.5, 0) -- left of the Close button
	bonusPill.Size = UDim2.fromOffset(400, 60)
	bonusPill.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
	bonusPill.BackgroundTransparency = 0.35
	bonusPill.ZIndex = 22
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bonusPill
	local st = Instance.new("UIStroke")
	st.Color = INK
	st.Thickness = 2.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = bonusPill
	local function line(name, y, h, maxSize)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0, 10, 0, y)
		t.Size = UDim2.new(1, -20, 0, h)
		t.Font = Enum.Font.FredokaOne
		t.RichText = true
		t.TextScaled = true
		t.TextColor3 = WHITE
		t.ZIndex = 23
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = maxSize
		cap.Parent = t
		local s = Instance.new("UIStroke")
		s.Color = INK
		s.Thickness = 2
		s.Parent = t
		t.Parent = bonusPill
		return t
	end
	bonusTop = line("Current", 4, 28, 26)
	bonusBottom = line("Next", 33, 22, 20)
	bonusPill.Parent = header
end
local function refreshBonus()
	local mult = math.max(1, tonumber(plr:GetAttribute("IndexBonus")) or 1)
	local best = tonumber(plr:GetAttribute("IndexBonusZone"))
	if not best then
		best = mult > 1.001 and math.floor((mult - BONUS_FIRST) / BONUS_STEP + 1.5) or 0
	end
	best = math.clamp(math.floor(best), 0, ZONES)
	if mult > 1.001 then
		bonusTop.Text = ('Index bonus: <font color="#78FF82">%s</font> money &amp; training'):format(multText(mult))
	else
		bonusTop.Text = 'Index bonus: <font color="#CDD2DE">none yet</font>'
	end
	local nextZone = best + 1
	if nextZone <= ZONES then
		local name = Cfg.NAMES[nextZone] or ("Zone " .. nextZone)
		local h, s = (Cfg.COLORS[nextZone] or WHITE):ToHSV()
		local colour = Color3.fromHSV(h, math.clamp(s, 0.45, 0.75), 1)
		bonusBottom.Text = ('Complete <font color="#%s">%s</font> for <font color="#78FF82">%s</font>')
			:format(colour:ToHex(), name, multText(bonusFor(nextZone)))
	else
		bonusBottom.Text = '<font color="#FFD83C">Best bonus unlocked!</font>'
	end
end
plr:GetAttributeChangedSignal("IndexBonus"):Connect(function() refreshBonus() end)
plr:GetAttributeChangedSignal("IndexBonusZone"):Connect(function() refreshBonus() end)
refreshBonus()

local toastColour = toast and toast.TextColor3 or K.bar.hi
local toastToken = 0
local function say(text, colour)
	if not toast then return end
	toastToken += 1
	local mine = toastToken
	toast.Text = text
	toast.TextColor3 = colour or toastColour
	toast.Visible = true
	task.delay(3, function()
		if toastToken == mine then toast.Visible = false end
	end)
end

local requestedPhotos = {}
local function warmPhotos(zone)
	local asset = Photos.Atlases[zone]
	if not asset or requestedPhotos[asset] then return end
	requestedPhotos[asset] = true
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { asset })
	end)
end

local function showPhoto(image, zone, slot, silhouette)
	local asset, offset, size = Photos.Get(zone, slot)
	if not asset then
		image.Image = ""
		return false
	end
	warmPhotos(zone)
	image.Image = asset
	image.ImageRectOffset = offset
	image.ImageRectSize = size
	image.ScaleType = Enum.ScaleType.Fit
	image.ImageColor3 = silhouette and BLACK or WHITE
	image.ImageTransparency = silhouette and 0.18 or 0
	return true
end

task.defer(function()
	for zone = 1, ZONES do
		warmPhotos(zone)
		task.wait()
	end
end)

local function paint(b, top, bottom)
	b.BackgroundColor3 = WHITE
	local g = b:FindFirstChild("Gradient")
	if g then g.Color = ColorSequence.new(top, bottom) end
end

local function tierName(tier, info)
	if info and type(info.rarity) == "string" and RARITY_COLOURS[info.rarity] then return info.rarity end
	local t = Cfg.TIERS and Cfg.TIERS[tier]
	return t and t.name or "Common"
end

local function rarityColours(tier, info)
	local c = RARITY_COLOURS[tierName(tier, info)]
	if c then return c[1], c[2] end
	local tile = Cfg.TIER_TILES[tier] or Cfg.TIER_TILES[1]
	return tile[1], tile[2]
end

local function zoneColours(zone)
	local h, s, v = (Cfg.COLORS[zone] or GREY[1]):ToHSV()
	local top = Color3.fromHSV(h, math.clamp(s, 0.55, 0.85), math.max(v, 0.92))
	return top, top:Lerp(BLACK, 0.34)
end

local function money(n)
	return Cfg.fmtMoney(math.floor(n or 0))
end

local function short(n)
	return Cfg.fmtShort(math.floor(n or 0))
end

local function setSelected(b, on)
	local border = b:FindFirstChild("BtnBorder")
	local rim = border and border:FindFirstChild("BtnRim")
	local back = rim and rim:FindFirstChild("BlackRim")
	local s = back and back:FindFirstChild("BlackStroke")
	if s then s.Color = on and WHITE or INK end
end

local state
local selZone = 1
local selPos = {}
local cardSlot = {}

local function displayOrder(zone)
	local order = {}
	for s = 1, PER_ZONE do order[s] = s end
	local slots = state and state.zones[zone] and state.zones[zone].slots
	if not slots then return order end
	table.sort(order, function(a, b)
		local ta, tb = slots[a] and slots[a].tier or 1, slots[b] and slots[b].tier or 1
		if ta ~= tb then return ta < tb end
		return a < b
	end)
	return order
end

local render

template.Visible = false
local rows = {}
for zone = 1, ZONES do
	local row = template:Clone()
	row.Name = "Zone" .. zone
	row.LayoutOrder = zone
	row.Visible = true
	row.Parent = zoneList
	WindowSkin.button(row)
	paint(row, zoneColours(zone))
	row:FindFirstChild("Name").Text = Cfg.NAMES[zone] or ("Zone " .. zone)
	UIKit.adoptButton(row, { onClick = function()
		selZone = zone
		render()
	end })
	rows[zone] = row
end

local INCOME_GREEN = Color3.fromRGB(120, 255, 130)
local HALO_RINGS = 16
local function makeHalo(parent, centreY, maxSize, minSize)
	local halo = Instance.new("Frame")
	halo.Name = "Halo"
	halo.BackgroundTransparency = 1
	halo.ClipsDescendants = true
	halo.Position = UDim2.fromOffset(8, 8)
	halo.Size = UDim2.new(1, -16, 1, -16)
	halo.ZIndex = 29
	halo.Visible = false
	for i = 0, HALO_RINGS - 1 do
		local s = maxSize - (maxSize - minSize) * i / (HALO_RINGS - 1)
		local ring = Instance.new("Frame")
		ring.Name = "Ring"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = centreY and UDim2.new(0.5, 0, 0, centreY) or UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromOffset(s, s)
		ring.BorderSizePixel = 0
		ring.BackgroundTransparency = 0.9
		ring.ZIndex = 29
		Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
		ring.Parent = halo
	end
	halo.Parent = parent
	return halo
end
local function paintHalo(halo, top, on)
	if not halo then return end
	halo.Visible = on
	local light = top:Lerp(WHITE, 0.5)
	local lum = 0.299 * top.R + 0.587 * top.G + 0.114 * top.B
	local alpha = 0.14 - 0.1 * lum
	for _, f in ipairs(halo:GetChildren()) do
		if f:IsA("Frame") then
			f.BackgroundColor3 = light
			f.BackgroundTransparency = 1 - alpha
		end
	end
end

local function cardExtras(card)
	makeHalo(card, 68, 124, 20)
	local income = Instance.new("TextLabel")
	income.Name = "Income"
	income.BackgroundTransparency = 1
	income.Position = UDim2.fromOffset(6, 188)
	income.Size = UDim2.fromOffset(110, 24)
	income.ZIndex = 31
	income.Font = Enum.Font.FredokaOne
	income.TextScaled = true
	income.TextColor3 = INCOME_GREEN
	income.Visible = false
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = INK
	st.Parent = income
	income.Parent = card
end

local cards = {}
for pos = 1, PER_ZONE do
	local card = grid:WaitForChild("Card" .. pos)
	WindowSkin.button(card)
	cardExtras(card)
	UIKit.adoptButton(card, { onClick = function()
		selPos[selZone] = pos
		render()
	end })
	cards[pos] = card
end

local photoCard = preview:WaitForChild("PhotoCard")
WindowSkin.button(photoCard)
photoCard:SetAttribute("Active", false)
local bigPhoto = photoCard:WaitForChild("Photo")
local bigHalo
local nameLabel = preview:WaitForChild("Name")
local incomeLabel = preview:WaitForChild("Income")
local rarityLabel = preview:WaitForChild("Rarity")
local rewards = preview:WaitForChild("Rewards")
local cashLabel = rewards:WaitForChild("Cash"):WaitForChild("Label")
local speedLabel = rewards:WaitForChild("Speed"):WaitForChild("Label")
local cashColour = cashLabel.TextColor3
local speedColour = speedLabel.TextColor3
local claimBtn = preview:WaitForChild("Claim")
WindowSkin.button(claimBtn)
local claimLabel = claimBtn:WaitForChild("Label")
local incomeColour = incomeLabel.TextColor3
local MUTED = Color3.fromRGB(205, 210, 222)

local function selected()
	local pos = selPos[selZone] or 1
	local slot = cardSlot[pos] or pos
	return slot, state and state.zones[selZone] and state.zones[selZone].slots[slot]
end

UIKit.adoptButton(claimBtn, { onClick = function()
	local slot, info = selected()
	if info and info.found and not info.claimed then
		remote:FireServer("claim", selZone, slot)
	end
end })

local zoneFill = zoneBar:WaitForChild("Track"):WaitForChild("Fill")
local zoneCount = zoneBar:WaitForChild("Count")
local reward = zoneBar:WaitForChild("Reward")
local rewardLabel = reward:WaitForChild("Label")
local rewardColour = rewardLabel.TextColor3

local total = mid:WaitForChild("Total")
local totalFill = total:FindFirstChild("Fill")
local totalText = total:FindFirstChild("Text")
local claimAll = total:FindFirstChild("ClaimAll")
local fillBase = totalFill and totalFill.BackgroundColor3
if claimAll then
	claimAll.MouseEnter:Connect(function()
		if totalFill and fillBase then totalFill.BackgroundColor3 = fillBase:Lerp(WHITE, 0.22) end
	end)
	claimAll.MouseLeave:Connect(function()
		if totalFill and fillBase then totalFill.BackgroundColor3 = fillBase end
	end)
	claimAll.Activated:Connect(function()
		remote:FireServer("claimAll")
	end)
end

local function renderZones()
	for zone = 1, ZONES do
		local row, z = rows[zone], state.zones[zone]
		if row and z then
			if z.count > 0 then
				paint(row, zoneColours(zone))
			else
				paint(row, GREY[1], GREY[2])
			end
			local label = row:FindFirstChild("Name")
			label.Text = z.name or label.Text
			label.TextColor3 = z.count > 0 and WHITE or Color3.fromRGB(172, 177, 188)
			setSelected(row, zone == selZone)
		end
	end
end

local function renderCards()
	local z = state.zones[selZone]
	local order = displayOrder(selZone)
	if not selPos[selZone] then
		selPos[selZone] = 1
		for pos = 1, PER_ZONE do
			local info = z.slots[order[pos]]
			if info and info.found and not info.claimed then
				selPos[selZone] = pos
				break
			end
		end
	end
	for pos = 1, PER_ZONE do
		local card = cards[pos]
		local slot = order[pos]
		cardSlot[pos] = slot
		local info = z.slots[slot]
		local photo = card:FindFirstChild("Photo")
		local top = rarityColours(info.tier, info)
		if info.found then
			paint(card, rarityColours(info.tier, info))
		else
			paint(card, GREY[1], GREY[2])
		end
		photo.Visible = showPhoto(photo, selZone, slot, not info.found)
		card:FindFirstChild("Name").Text = info.found and info.name or "???"
		local inc = card:FindFirstChild("Income")
		paintHalo(card:FindFirstChild("Halo"), top, info.found)
		if inc then
			inc.Visible = info.found
			inc.Text = money(info.income) .. "/s"
		end
		card:FindFirstChild("Name").Size = UDim2.fromOffset(110, info.found and 30 or 46)
		card:FindFirstChild("Dot").Visible = info.found and not info.claimed
		setSelected(card, pos == selPos[selZone])
	end
end

local function renderPreview()
	local slot, info = selected()
	if not info then return end
	local top, bottom = rarityColours(info.tier, info)
	if info.found then
		paint(photoCard, top, bottom)
		nameLabel.Text = info.name
		incomeLabel.Text = money((info.income or 0) * 60) .. " / min"
		incomeLabel.TextColor3 = incomeColour
	else
		paint(photoCard, GREY[1], GREY[2])
		nameLabel.Text = "???"
		incomeLabel.Text = "Not found yet"
		incomeLabel.TextColor3 = MUTED
	end
	bigPhoto.Visible = showPhoto(bigPhoto, selZone, slot, not info.found)
	bigHalo = bigHalo or makeHalo(photoCard, nil, 150, 24)
	paintHalo(bigHalo, top, info.found)

	rarityLabel.Text = tierName(info.tier, info)
	rarityLabel.TextColor3 = top
	cashLabel.Text = "+" .. money(info.money)
	speedLabel.Text = "+" .. short(info.speed) .. " XP"
	cashLabel.TextColor3 = info.claimed and MUTED or cashColour
	speedLabel.TextColor3 = info.claimed and MUTED or speedColour

	local ready = info.found and not info.claimed
	claimBtn:SetAttribute("Active", ready)
	if ready then
		paint(claimBtn, GREEN[1], GREEN[2])
		claimLabel.Text = "CLAIM!"
	elseif info.claimed then
		paint(claimBtn, GREY[1], GREY[2])
		claimLabel.Text = "CLAIMED"
	else
		paint(claimBtn, GREY[1], GREY[2])
		claimLabel.Text = "LOCKED"
	end
end

local function renderZoneBar()
	local z = state.zones[selZone]
	zoneFill.Size = UDim2.fromScale(math.clamp(z.count / PER_ZONE, 0, 1), 1)
	zoneFill.Visible = z.count > 0
	zoneCount.Text = z.count .. " / " .. PER_ZONE
	local sum, allClaimed = 0, true
	for slot = 1, PER_ZONE do
		local info = z.slots[slot]
		if info then
			sum += info.money or 0
			if not info.claimed then allClaimed = false end
		end
	end
	rewardLabel.Text = allClaimed and "CLAIMED" or ("+" .. money(sum))
	rewardLabel.TextColor3 = allClaimed and MUTED or rewardColour
end

local function renderTotal()
	local readyAll = state.ready or 0
	local ratio = (readyAll > 0) and 1 or (state.total / math.max(state.max, 1))
	if totalFill then
		fillBase = (readyAll > 0) and Color3.fromRGB(58, 168, 255) or K.ready.base
		totalFill.BackgroundColor3 = fillBase
		totalFill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
		totalFill.Visible = ratio > 0
	end
	if totalText then
		totalText.Text = (readyAll > 0) and ("CLAIM ALL (%d)!"):format(readyAll)
			or ("UNLOCKED: %d / %d"):format(state.total, state.max)
	end
	if claimAll then claimAll.Visible = readyAll > 0 end
end

render = function()
	if not state then return end
	renderZones()
	renderCards()
	renderPreview()
	renderZoneBar()
	renderTotal()
end

local blurHeld = false
local function hudGlow(on)
	if _G.PetHudGlow then pcall(_G.PetHudGlow, on) end
end

local function open()
	remote:FireServer("state")
	hudGlow(false)
	dim.Visible = true
	shell.Visible = true
	if not blurHeld then
		blurHeld = true
		UIKit.blurHold(true)
	end
	UIKit.popOpen(scale, fit())
	if state then
		render()
	end
end

local function shut()
	hudGlow(true)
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

local indexTile
task.spawn(function()
	local tiles = plr:WaitForChild("PlayerGui"):WaitForChild("MenuTiles", math.huge)
	indexTile = tiles:WaitForChild("LeftStack"):WaitForChild("IndexGroup"):WaitForChild("Index")
	if state then indexTile:SetAttribute("Notify", (state.ready or 0) > 0) end
end)

remote.OnClientEvent:Connect(function(action, data)
	if action == "state" and type(data) == "table" then
		state = data
		if indexTile then indexTile:SetAttribute("Notify", (data.ready or 0) > 0) end
		if shell.Visible then render() end
	elseif (action == "claimed" or action == "claimedAll") and type(data) == "table" then
		pcall(function() require(game:GetService("ReplicatedStorage").Shared.Sfx).play("success") end)
		say(("+%s   +%s XP"):format(money(data.money or 0), short(data.speed)), INCOME_GREEN)
	elseif action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
		say(tostring(data), K.close.hi)
	end
end)

local bus = RS.Remotes:FindFirstChild("OpenPanel")
if bus then
	bus.Event:Connect(function(id)
		if id == "Index" then open()
		elseif shell.Visible then shut() end
	end)
end

remote:FireServer("state")
task.spawn(function()
	for _ = 1, 10 do
		task.wait(3)
		if state then return end
		remote:FireServer("state")
	end
end)
