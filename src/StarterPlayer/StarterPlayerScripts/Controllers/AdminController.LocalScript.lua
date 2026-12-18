local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local GameCfg = require(ReplicatedStorage:WaitForChild("GameConfig"))
local UpgradeCfg = require(ReplicatedStorage:WaitForChild("UpgradeConfig"))
local Rarity = require(ReplicatedStorage:WaitForChild("AnimalRarity"))
local Mutations = require(ReplicatedStorage:WaitForChild("MutationConfig"))
local Foods = require(ReplicatedStorage:WaitForChild("FoodConfig"))
local Trails = require(ReplicatedStorage:WaitForChild("TrailConfig"))
local Photos = require(ReplicatedStorage:WaitForChild("PetIndexPhotos"))
local Rods = require(ReplicatedStorage:WaitForChild("RodConfig"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local remote = ReplicatedStorage.Remotes:WaitForChild("Admin")

local K = UIKit.Palette
local PREFIX = "/admin"
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(14, 14, 18)
local NAVY = Color3.fromRGB(16, 20, 38)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local Y = '<font color="#FFE33C">%s</font>'
local G = '<font color="#7CFF4F">%s</font>'

local screen = PlayerGui:WaitForChild("AdminPanel", math.huge)
local root, panel = UIKit.adoptWindow(screen:WaitForChild("Admin"))
local confirmRoot, confirmPanel = UIKit.adoptWindow(screen:WaitForChild("Confirm"))
local templates = root:WaitForChild("Templates")
local BUTTON, BOX = templates:WaitForChild("Button"), templates:WaitForChild("Box")

local authorized = false
local refreshAll
local roster = {}
local selected = nil

local OFF = K.lock
local PICK = K.inProgress

local counters = {}
local function slot(parent, base, make)
	local c = counters[parent]
	if not c then
		c = {}
		counters[parent] = c
	end
	c[base] = (c[base] or 0) + 1
	local name = c[base] == 1 and base or (base .. c[base])
	local found = parent:FindFirstChild(name)
	if found then return found, true end
	local o = make()
	o.Name = name
	return o, false
end
local function new(class)
	return function() return Instance.new(class) end
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o, th, colour)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = colour or INK
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function text(parent, t, size, h, align, base)
	local l, old = slot(parent, base or "Text", new("TextLabel"))
	if old then return l end
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.RichText = true
	l.Text = t
	l.TextColor3 = WHITE
	l.TextSize = size
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Size = UDim2.new(1, 0, 0, h)
	l.ZIndex = 20
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = math.max(2, math.floor(size * 0.1 + 0.5))
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = l
	l.Parent = parent
	return l
end

local function navyPanel(parent, x, y, w, h, base)
	local f, old = slot(parent, base, new("Frame"))
	if old then return f end
	f.BackgroundColor3 = NAVY
	f.BackgroundTransparency = 0.45
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = 2
	corner(f, 14)
	stroke(f, 3)
	f.Parent = parent
	return f
end

local function button(parent, label, tone, w, h, onClick)
	local b, old = slot(parent, "B_" .. label:gsub("%W", ""), function() return BUTTON:Clone() end)
	if old then
		local _, _, setText, setTone = UIKit.adoptButton(b, { tone = tone, onClick = onClick })
		UIKit.repaint(b, tone)
		return b, setText, setTone
	end
	b.Visible = true
	b.Position = UDim2.new()
	b.Size = UDim2.fromOffset(w or 150, h or 48)
	local l = b:FindFirstChild("Label")
	if l then
		l.Text = label
		l.RichText = true
		l.TextScaled = true
		l.TextWrapped = true
		local c = l:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
		c.MaxTextSize = 22
		c.Parent = l
		local pad = l:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = l
	end
	b.Parent = parent
	local _, _, setText, setTone = UIKit.adoptButton(b, { tone = tone, onClick = onClick })
	UIKit.repaint(b, tone)
	return b, setText, setTone
end

local function box(parent, placeholder, w)
	local t, old = slot(parent, "Box", function() return BOX:Clone() end)
	if old then return t end
	t.Visible = true
	t.Text = ""
	t.PlaceholderText = placeholder
	t.ClearTextOnFocus = false
	t.Size = UDim2.fromOffset(w or 180, 48)
	t.ZIndex = 20
	t.Parent = parent
	return t
end

local function row(parent, h)
	local f, old = slot(parent, "Row", new("Frame"))
	if old then return f end
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, h or 48)
	f.ZIndex = 10
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 10)
	l.Parent = f
	local order = 0
	f.ChildAdded:Connect(function(c)
		if c:IsA("GuiObject") and c.LayoutOrder == 0 then
			order += 1
			c.LayoutOrder = order
		end
	end)
	f.Parent = parent
	return f
end

local function grid(parent, cols, h)
	local f, old = slot(parent, "Grid", new("Frame"))
	if old then return f end
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.ZIndex = 10
	local g = Instance.new("UIGridLayout")
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.CellSize = UDim2.new(1 / cols, -10 * (cols - 1) / cols - 1, 0, h or 46)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	f.Parent = parent
	return f
end

local function picker(parent, cols, entries, onPick)
	local g = grid(parent, cols)
	local state = { i = 1, buttons = {} }
	function state.paint()
		for i, b in ipairs(state.buttons) do
			local e = entries[i]
			UIKit.repaint(b, i == state.i and (e and e.tone or PICK) or OFF)
		end
	end
	local function pick(i)
		state.i = i
		state.paint()
		if onPick then onPick(i) end
	end
	local saved = true
	function state.set(list)
		if saved then
			saved = false
			local have = {}
			for _, c in ipairs(g:GetChildren()) do
				if c:IsA("GuiButton") then table.insert(have, c) end
			end
			table.sort(have, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
			if #have == #list and #list > 0 then
				entries = list
				for i, b in ipairs(have) do
					local l = b:FindFirstChild("Label")
					if l then l.Text = list[i].text end
					UIKit.adoptButton(b, { tone = OFF, onClick = function() pick(i) end })
				end
				state.buttons = have
				state.i = math.clamp(state.i, 1, math.max(1, #list))
				state.paint()
				return
			end
			for _, c in ipairs(have) do c:Destroy() end
		end
		for _, b in ipairs(state.buttons) do b:Destroy() end
		state.buttons = {}
		entries = list
		state.i = math.clamp(state.i, 1, math.max(1, #list))
		for i, e in ipairs(list) do
			local b = button(g, e.text, OFF, nil, nil, function() pick(i) end)
			b.LayoutOrder = i
			state.buttons[i] = b
		end
		state.paint()
	end
	state.set(entries)
	function state.value() return entries[state.i] end
	function state.count() return #entries end
	return state
end

local TOP, SIDE_X, SIDE_W = 56, 20, 200
local BOTTOM = root.Size.Y.Offset - 18
local PAGE_X, PAGE_W = 234, 706
local PAGE_H = BOTTOM - TOP - 56

local tabsFrame, tabsSaved = slot(root, "Tabs", new("Frame"))
if not tabsSaved then
	tabsFrame.BackgroundTransparency = 1
	tabsFrame.Position = UDim2.fromOffset(SIDE_X, TOP)
	tabsFrame.Size = UDim2.fromOffset(SIDE_W, 4 * 62 + 3 * 12)
	tabsFrame.ZIndex = 10
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 12)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = tabsFrame
	tabsFrame.Parent = root
end

local targetCard = navyPanel(root, SIDE_X, BOTTOM - 186, SIDE_W, 186, "Target")
if not targetCard:FindFirstChildOfClass("UIListLayout") then
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight, p.PaddingTop = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 10)
	p.Parent = targetCard
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = targetCard
end
local targetTitle = text(targetCard, "Target", 22, 26, Enum.TextXAlignment.Center)
targetTitle.TextColor3 = Color3.fromRGB(255, 227, 60)
targetTitle.LayoutOrder = 1
local targetNameLabel = text(targetCard, "", 26, 34, Enum.TextXAlignment.Center)
targetNameLabel.TextScaled = true
targetNameLabel.LayoutOrder = 2
local targetInfo = text(targetCard, "", 18, 44, Enum.TextXAlignment.Center)
targetInfo.TextWrapped = true
targetInfo.LayoutOrder = 3
local meButton = button(targetCard, "TARGET ME", K.claimed, SIDE_W - 24, 44, function()
	selected = nil
	refreshAll()
end)
meButton.LayoutOrder = 4

local pagePanel = navyPanel(root, PAGE_X, TOP, PAGE_W, PAGE_H, "Page")
local statusPanel = navyPanel(root, PAGE_X, TOP + PAGE_H + 10, PAGE_W, 46, "Status")
local statusLabel = text(statusPanel, "", 20, 46)
statusLabel.Position = UDim2.fromOffset(14, 0)
statusLabel.Size = UDim2.new(1, -28, 1, 0)
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd

local function status(t, colour)
	statusLabel.Text = t
	statusLabel.TextColor3 = colour or WHITE
end

local function send(cmd)
	status("> " .. cmd, Color3.fromRGB(200, 205, 215))
	remote:FireServer("cmd", cmd)
end

local function targetId()
	return selected and selected.userId or LocalPlayer.UserId
end
local function target()
	return "#" .. tostring(targetId())
end
local function targetName()
	return selected and selected.name or LocalPlayer.Name
end
local function targetEntry()
	local id = targetId()
	for _, e in ipairs(roster) do
		if e.userId == id then return e end
	end
	return nil
end
local function needOther()
	if selected then return true end
	status("pick another player on the PLAYERS tab first", K.close.hi)
	return false
end
local function levelOf(name)
	local p = Players:FindFirstChild(name)
	return p and tonumber(p:GetAttribute("Level")) or 1
end

local confirmText = confirmRoot:FindFirstChild("Text")
local pendingAction
UIKit.adoptButton(confirmRoot:WaitForChild("Yes"), { tone = K.close, onClick = function()
	if pendingAction then pendingAction() end
	pendingAction = nil
	confirmPanel.close()
end })
UIKit.adoptButton(confirmRoot:WaitForChild("No"), { tone = K.lock, onClick = function()
	pendingAction = nil
	confirmPanel.close()
end })
local function confirm(t, fn)
	if confirmText then confirmText.Text = t end
	pendingAction = fn
	confirmPanel.open()
end

local function shortNum(n)
	n = tonumber(n) or 0
	local units = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in ipairs(units) do
		if math.abs(n) >= u[1] then
			local s = ("%.2f"):format(n / u[1]):gsub("0+$", ""):gsub("%.$", "")
			return s .. u[2]
		end
	end
	return tostring(math.floor(n))
end

local AMOUNT_SUFFIX = { K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15 }
local function parseAmount(t)
	local s = tostring(t or ""):gsub("[%s,%$]", ""):upper()
	local digits, suffix = s:match("^([%d%.]+)(%a*)$")
	local n = tonumber(digits)
	if not n then return nil end
	if suffix ~= "" then
		local k = AMOUNT_SUFFIX[suffix]
		if not k then return nil end
		n *= k
	end
	return math.floor(n)
end

local pages, tabs = {}, {}
local TAB_LIST = {
	{ id = "PLAYERS", tone = K.claimed },
	{ id = "STATS", tone = K.ready },
	{ id = "GIVE", tone = K.inProgress },
	{ id = "SERVER", tone = K.close },
}

local function newPage(id)
	local s, old = slot(pagePanel, "Page_" .. id, new("ScrollingFrame"))
	pages[id] = s
	if old then return s end
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = UDim2.fromOffset(14, 12)
	s.Size = UDim2.new(1, -20, 1, -24)
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = Color3.fromRGB(200, 210, 230)
	s.ZIndex = 10
	s.Visible = false
	local p = Instance.new("UIPadding")
	p.PaddingRight = UDim.new(0, 14)
	p.PaddingTop = UDim.new(0, 2)
	p.PaddingBottom = UDim.new(0, 8)
	p.PaddingLeft = UDim.new(0, 2)
	p.Parent = s
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 18)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = s
	s.Parent = pagePanel
	return s
end

local sectionOrder = 0
local function section(page, title)
	sectionOrder += 1
	local f, old = slot(page, "Section", new("Frame"))
	if old then
		local head = f:FindFirstChild("Title")
		local order = 0
		for _, c in ipairs(f:GetChildren()) do
			if c:IsA("GuiObject") and c ~= head then order = math.max(order, c.LayoutOrder) end
		end
		f.ChildAdded:Connect(function(c)
			if c:IsA("GuiObject") and c ~= head and c.LayoutOrder == 0 then
				order += 1
				c.LayoutOrder = order
			end
		end)
		return f, head
	end
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = sectionOrder
	f.ZIndex = 10
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = f
	local head = text(f, title, 26, 32, nil, "Title")
	local order = 0
	f.ChildAdded:Connect(function(c)
		if c:IsA("GuiObject") and c ~= head then
			order += 1
			c.LayoutOrder = order
		end
	end)
	f.Parent = page
	return f, head
end

local function showTab(id)
	for pid, s in pairs(pages) do s.Visible = pid == id end
	for _, t in ipairs(TAB_LIST) do
		if tabs[t.id] then UIKit.repaint(tabs[t.id], t.id == id and t.tone or OFF) end
	end
end

for i, t in ipairs(TAB_LIST) do
	local b = button(tabsFrame, t.id, OFF, SIDE_W, 62, function() showTab(t.id) end)
	b.LayoutOrder = i
	local l = b:FindFirstChild("Label")
	local c = l and l:FindFirstChildOfClass("UITextSizeConstraint")
	if c then c.MaxTextSize = 28 end
	tabs[t.id] = b
end

local refreshers = {}
refreshAll = function()
	for _, f in ipairs(refreshers) do f() end
end

local function ownedLevel(folderName, attr, userId)
	local world = workspace:FindFirstChild("GameWorld")
	local f = world and world:FindFirstChild(folderName)
	for _, m in ipairs(f and f:GetChildren() or {}) do
		if m:GetAttribute("OwnerUserId") == userId and m:GetAttribute(attr) then return m:GetAttribute(attr) end
	end
	return nil
end

do
	local page = newPage("PLAYERS")
	local list = section(page, "Players on this server")
	local rows, rowsSaved = slot(list, "Rows", new("Frame"))
	if not rowsSaved then
		rows.BackgroundTransparency = 1
		rows.Size = UDim2.new(1, 0, 0, 0)
		rows.AutomaticSize = Enum.AutomaticSize.Y
		rows.ZIndex = 10
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 8)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = rows
		rows.Parent = list
	end

	local drawn = ""
	table.insert(refreshers, function()
		local key = {}
		for _, e in ipairs(roster) do
			table.insert(key, ("%d|%s|%d|%s"):format(e.userId, shortNum(e.coins), levelOf(e.name), tostring(selected and selected.userId == e.userId)))
		end
		key = table.concat(key, ";") .. tostring(selected == nil)
		if key == drawn then return end
		drawn = key
		for _, c in ipairs(rows:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		for i, e in ipairs(roster) do
			local r = Instance.new("Frame")
			r.Name = "Row"
			r.BackgroundColor3 = Color3.fromRGB(34, 40, 66)
			r.BackgroundTransparency = 0.15
			r.Size = UDim2.new(1, 0, 0, 60)
			r.LayoutOrder = i
			r.ZIndex = 11
			corner(r, 10)
			stroke(r, 2)
			local you = e.userId == LocalPlayer.UserId and " (you)" or ""
			local info = text(r, ("%s%s    %s    Level %s"):format(e.name, you,
				G:format("$" .. shortNum(e.coins)), Y:format(tostring(levelOf(e.name)))), 22, 60)
			info.Position = UDim2.fromOffset(14, 0)
			info.Size = UDim2.new(1, -190, 1, 0)
			info.TextTruncate = Enum.TextTruncate.AtEnd
			local picked = (selected and selected.userId == e.userId) or (not selected and e.userId == LocalPlayer.UserId)
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.AnchorPoint = Vector2.new(1, 0.5)
			holder.Position = UDim2.new(1, -10, 0.5, 0)
			holder.Size = UDim2.fromOffset(150, 44)
			holder.ZIndex = 12
			holder.Parent = r
			button(holder, picked and "TARGET" or "SELECT", picked and PICK or K.ready, 150, 44, function()
				if e.userId == LocalPlayer.UserId then
					selected = nil
				else
					selected = { userId = e.userId, name = e.name }
				end
				refreshAll()
			end)
			r.Parent = rows
		end
	end)

	local mod = section(page, "Moderation")
	local r = row(mod, 52)
	button(r, "KICK", K.inProgress, 200, 52, function()
		if not needOther() then return end
		local name = selected.name
		confirm(("Kick %s from the server?"):format(name), function()
			send(("%s kick %s Kicked by admin"):format(PREFIX, name))
		end)
	end)
	button(r, "BAN", K.close, 200, 52, function()
		if not needOther() then return end
		local name = selected.name
		confirm(("BAN %s? This is permanent - they will not be able to rejoin."):format(name), function()
			send(("%s ban %s Banned by admin"):format(PREFIX, name))
		end)
	end)
	button(r, "TELEPORT TO", K.claimed, 200, 52, function()
		if not needOther() then return end
		send(("%s teleport %s"):format(PREFIX, selected.name))
	end)

	local unban = section(page, "Unban a player")
	local ur = row(unban, 52)
	local idBox = box(ur, "UserId", 260)
	button(ur, "UNBAN", K.ready, 160, 52, function()
		local id = tonumber(idBox.Text)
		if not id then status("type the player's UserId", K.close.hi) return end
		send(("%s unban %d"):format(PREFIX, math.floor(id)))
	end)
end

local levelNow, upgradeNow

do
	local page = newPage("STATS")

	local coins = section(page, "Coins")
	local g = grid(coins, 4, 50)
	local ECO = {
		{ "+10K COINS", "coins", 1e4, K.ready },
		{ "+1M COINS", "coins", 1e6, K.ready },
		{ "+1B COINS", "coins", 1e9, K.ready },
		{ "-1M COINS", "removecoins", 1e6, K.close },
	}
	for i, d in ipairs(ECO) do
		local b = button(g, d[1], d[4], nil, nil, function()
			send(("%s %s %s %d"):format(PREFIX, d[2], targetName(), d[3]))
		end)
		b.LayoutOrder = i
	end
	local cr = row(coins, 52)
	local coinBox = box(cr, "e.g. 5M", 260)
	button(cr, "SET COINS", K.claimed, 200, 52, function()
		local n = parseAmount(coinBox.Text)
		if not n then status("type an amount, e.g. 5M", K.close.hi) return end
		send(("%s setcoins %s %d"):format(PREFIX, targetName(), n))
	end)

	local lvl = section(page, "Level")
	levelNow = text(lvl, "", 20, 26, nil, "Now")
	local lr = row(lvl, 52)
	local lvlBox = box(lr, "zone, e.g. 5", 260)
	local function applySpeed(value)
		local v = tostring(value):gsub("%s", "")
		if v == "" then status("type a level (= zone), e.g. 5", K.close.hi) return end
		send(("%s speed %s %s"):format(PREFIX, targetName(), v))
	end
	button(lr, "SET LEVEL", K.claimed, 200, 52, function() applySpeed(lvlBox.Text) end)
	lvlBox.FocusLost:Connect(function(enter)
		if enter then applySpeed(lvlBox.Text) end
	end)
	text(lvl, "Level = zone (sets the strength that zone needs)", 18, 22, nil, "Hint")
	local lg = grid(lvl, 4, 46)
	local PRESETS = { { "START", 1 }, { "2", 2 }, { "5", 5 }, { "8", 8 }, { "11", 11 }, { "14", 14 }, { "17", 17 }, { "20", 20 } }
	for i, d in ipairs(PRESETS) do
		local b = button(lg, d[1], K.ready, nil, nil, function() applySpeed(d[2]) end)
		b.LayoutOrder = i
	end

	local ups = section(page, "Upgrade levels")
	upgradeNow = text(ups, "", 20, 26, nil, "Now")
	for _, kind in ipairs({ { id = "mill", key = "MILL" }, { id = "plot", key = "PEN" } }) do
		local max = UpgradeCfg.maxLevel(kind.key)
		local title = UpgradeCfg[kind.key] and UpgradeCfg[kind.key].name or kind.id
		local ur = row(ups, 52)
		local name = text(ur, ("%s  %s"):format(title, Y:format("1-" .. max)), 22, 52)
		name.Size = UDim2.fromOffset(200, 52)
		local b = box(ur, ("1-%d"):format(max), 110)
		local function apply(n)
			n = tonumber(n)
			if not n then status(("type a level 1-%d"):format(max), K.close.hi) return end
			send(("%s level %s %s %d"):format(PREFIX, targetName(), kind.id, math.floor(n)))
		end
		button(ur, "SET", K.claimed, 100, 52, function() apply(b.Text) end)
		button(ur, "MAX", K.ready, 100, 52, function() apply(max) end)
		button(ur, "RESET", K.close, 100, 52, function() apply(1) end)
		b.FocusLost:Connect(function(enter)
			if enter then apply(b.Text) end
		end)
	end

	local rods = section(page, "Rods")
	local rodList = {}
	for _, r in ipairs(Rods.LIST) do table.insert(rodList, { text = r.name, id = r.id }) end
	local rodPick = picker(rods, 4, rodList)
	local rr = row(rods, 52)
	button(rr, "GIVE + EQUIP", K.ready, 220, 52, function()
		local v = rodPick.value()
		if v then send(("%s rod %s %s"):format(PREFIX, target(), v.id)) end
	end)
	button(rr, "GIVE ALL RODS", K.claimed, 240, 52, function()
		send(("%s rod %s all"):format(PREFIX, target()))
	end)

	local idx = section(page, "Index")
	local ir = row(idx, 52)
	button(ir, "UNLOCK WHOLE INDEX", K.bar, 280, 52, function()
		local who, whoName = target(), targetName()
		confirm(("Unlock the whole Index for %s?"):format(whoName), function()
			send(("%s index %s"):format(PREFIX, who))
		end)
	end)
end

local refreshAnimals

do
	local page = newPage("GIVE")

	local function speciesOf(zone)
		local lib = workspace:FindFirstChild("AnimalLibrary") or ReplicatedStorage:FindFirstChild("AnimalLibrary")
		local folder = lib and lib:FindFirstChild("Zone" .. zone)
		local list = {}
		for _, m in ipairs(folder and folder:GetChildren() or {}) do table.insert(list, m.Name) end
		if #list == 0 then
			for _, e in ipairs(Photos.Zones[zone] or {}) do table.insert(list, e.Name) end
		end
		table.sort(list, function(a, b)
			local ta, tb = tonumber(Rarity[a]) or 1, tonumber(Rarity[b]) or 1
			if ta ~= tb then return ta < tb end
			return a < b
		end)
		return list
	end
	local function animalEntries(zone)
		local list = {}
		for _, n in ipairs(speciesOf(zone)) do table.insert(list, { text = n, name = n }) end
		return list
	end

	local pet = section(page, "Pet")
	local zoneLabel = text(pet, "", 22, 28, nil, "Zone")
	local function showZone(i)
		zoneLabel.Text = ("Zone %d: %s"):format(i, Y:format(tostring(GameCfg.NAMES[i] or "")))
	end
	local zoneEntries = {}
	for i = 1, GameCfg.ZONES do table.insert(zoneEntries, { text = tostring(i) }) end
	local animalPick
	local zonePick = picker(pet, 10, zoneEntries, function(i)
		showZone(i)
		animalPick.i = 1
		animalPick.set(animalEntries(i))
	end)
	showZone(zonePick.i)
	text(pet, "Animal", 22, 28, nil, "Sub")
	animalPick = picker(pet, 4, animalEntries(zonePick.i))
	text(pet, "Size", 22, 28, nil, "Sub")
	local sizes = {}
	for _, s in ipairs(GameCfg.SIZES) do table.insert(sizes, { text = s.name }) end
	local sizePick = picker(pet, #sizes, sizes)
	sizePick.i = math.min(3, #sizes)
	sizePick.paint()
	text(pet, "Mutation", 22, 28, nil, "Sub")
	local muts = { { text = "None", id = "none" } }
	for _, m in ipairs(Mutations.LIST) do table.insert(muts, { text = m.name, id = m.id }) end
	local mutPick = picker(pet, 5, muts)

	local function givePet(times)
		local e = animalPick.value()
		if not e then
			status("animals are still loading, try again", K.close.hi)
			animalPick.set(animalEntries(zonePick.i))
			return
		end
		local m = mutPick.value()
		for _ = 1, times do
			send(("%s pet %s %d %s %d %s"):format(PREFIX, target(), zonePick.i, (e.name:gsub(" ", "_")), sizePick.i, m and m.id or "none"))
		end
	end
	local pr = row(pet, 52)
	button(pr, "GIVE", K.ready, 160, 52, function() givePet(1) end)
	button(pr, "GIVE x5", K.claimed, 160, 52, function() givePet(5) end)

	refreshAnimals = function()
		local n = #speciesOf(zonePick.i)
		if n ~= animalPick.count() then animalPick.set(animalEntries(zonePick.i)) end
	end

	local bait = section(page, "Bait")
	local baits = {}
	for _, f in ipairs(Foods.LIST) do table.insert(baits, { text = f.name, id = f.id }) end
	local baitPick = picker(bait, 4, baits)
	local br = row(bait, 52)
	button(br, "GIVE", K.ready, 160, 52, function()
		local v = baitPick.value()
		if v then send(("%s food %s %s"):format(PREFIX, target(), v.id)) end
	end)
	button(br, "GIVE ALL BAIT", K.claimed, 240, 52, function()
		send(("%s food %s all"):format(PREFIX, target()))
	end)

	local trail = section(page, "Trails")
	local trails = {}
	for _, t in ipairs(Trails.LIST) do table.insert(trails, { text = t.name, id = t.id }) end
	local trailPick = picker(trail, 4, trails)
	local tr = row(trail, 52)
	button(tr, "GIVE", K.ready, 160, 52, function()
		local v = trailPick.value()
		if v then send(("%s trail %s %s"):format(PREFIX, target(), v.id)) end
	end)
	button(tr, "GIVE ALL TRAILS", K.claimed, 240, 52, function()
		send(("%s trail %s all"):format(PREFIX, target()))
	end)
end

local boostRows = {}
local boostLive = {}

do
	local page = newPage("SERVER")

	local ann = section(page, "Announcement")
	local ar = row(ann, 52)
	local annBox = box(ar, "Message for everyone", 470)
	button(ar, "SEND", K.claimed, 160, 52, function()
		if annBox.Text == "" then status("nothing to announce", K.close.hi) return end
		send(("%s announce %s"):format(PREFIX, annBox.Text))
		annBox.Text = ""
	end)

	local all = section(page, "Coins for everyone")
	local cr = row(all, 52)
	local allBox = box(cr, "e.g. 1M", 260)
	button(cr, "GIVE EVERYONE", K.ready, 220, 52, function()
		local n = parseAmount(allBox.Text)
		if not n then status("type an amount, e.g. 1M", K.close.hi) return end
		confirm(("Give %s coins to EVERY player on this server?"):format(shortNum(n)), function()
			send(("%s give %d"):format(PREFIX, n))
		end)
	end)

	local boost = section(page, "Global boosts")
	local sr = row(boost, 52)
	local minBox = box(sr, "minutes", 130)
	minBox.Text = "30"
	local hint = text(sr, "minutes (0: no limit)", 20, 52)
	hint.Size = UDim2.fromOffset(220, 52)
	local everywhere = true
	local _, setScopeText, setScopeTone
	_, setScopeText, setScopeTone = button(sr, "ALL SERVERS", K.claimed, 190, 52, function()
		everywhere = not everywhere
		setScopeText(everywhere and "ALL SERVERS" or "THIS SERVER")
		setScopeTone(everywhere and K.claimed or K.inProgress)
	end)

	local boostMinutes = 30
	local function minutesFromBox()
		local n = tonumber(minBox.Text)
		if n and n >= 0 then boostMinutes = math.floor(n) end
		minBox.Text = tostring(boostMinutes)
		return boostMinutes
	end

	local BOOST_MAX = 1000
	local BOOST_KINDS = {
		{ kind = "money", title = "MONEY" },
		{ kind = "speed", title = "TRAINING XP" },
	}
	for _, def in ipairs(BOOST_KINDS) do
		local kr = row(boost, 52)
		local nm = text(kr, def.title, 22, 52)
		nm.Size = UDim2.fromOffset(190, 52)
		local multBox = box(kr, "x2", 110)
		local function start()
			local n = tonumber((tostring(multBox.Text or ""):gsub("[%sxX]", "")))
			if not n or n ~= n or n <= 1 or n > BOOST_MAX then
				status(("type a multiplier above 1, up to %d (e.g. 2.5)"):format(BOOST_MAX), K.close.hi)
				return
			end
			local mins = minutesFromBox()
			send(("%s boost %s %g %d %s"):format(PREFIX, def.kind, n, mins, everywhere and "all" or "here"))
		end
		multBox.FocusLost:Connect(function(enter)
			if enter then start() end
		end)
		local startButton, setStartText, setStartTone = button(kr, "START", K.ready, 150, 52, start)
		button(kr, "OFF", K.close, 120, 52, function()
			send(("%s boost %s 1 0 all"):format(PREFIX, def.kind))
			send(("%s boost %s 1 0 here"):format(PREFIX, def.kind))
		end)
		local state = text(boost, ("%s: off"):format(def.title), 20, 26, nil, "State")
		boostRows[def.kind] = { status = state, button = startButton, setText = setStartText, setTone = setStartTone, painted = nil, def = def }
	end
	local offRow = row(boost, 52)
	button(offRow, "ALL BOOSTS OFF", K.close, 240, 52, function()
		send(("%s boost off"):format(PREFIX))
	end)

	local list = section(page, "Player list")
	local lr = row(list, 52)
	button(lr, "REFRESH", K.claimed, 200, 52, function()
		status("refreshing the player list", Color3.fromRGB(200, 205, 215))
		remote:FireServer("state")
	end)
end

local function refreshBoostRows()
	local now = os.time()
	for kind, r in pairs(boostRows) do
		local e = boostLive[kind]
		local active = false
		if type(e) == "table" and (e.active or (tonumber(e.mult) or 1) > 1) then
			local ends = tonumber(e.endsAt) or 0
			if ends == 0 or ends > now then
				active = true
				local mult = G:format(("x%g"):format(tonumber(e.mult) or 1))
				if ends > 0 then
					local left = math.ceil(ends - now)
					r.status.Text = ("%s: ACTIVE %s - %d:%02d left"):format(r.def.title, mult, left // 60, left % 60)
				else
					r.status.Text = ("%s: ACTIVE %s - no time limit"):format(r.def.title, mult)
				end
			end
		end
		if not active then r.status.Text = ("%s: off"):format(r.def.title) end
		if r.painted ~= active then
			r.painted = active
			r.setTone(active and K.inProgress or K.ready)
			r.setText(active and "UPDATE" or "START")
		end
	end
end

task.spawn(function()
	local boostRemote = ReplicatedStorage.Remotes:WaitForChild("GlobalBoost", 20)
	if boostRemote then
		boostRemote.OnClientEvent:Connect(function(state)
			if type(state) == "table" then
				boostLive = state
				refreshBoostRows()
			end
		end)
	end
	local wasOpen = false
	while true do
		task.wait(1)
		local open = panel.isOpen() and authorized
		if open and not wasOpen and boostRemote then boostRemote:FireServer() end
		wasOpen = open
		if open then refreshBoostRows() end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if panel.isOpen() then
			local name = targetName()
			local p = Players:FindFirstChild(name)
			local lv = p and tonumber(p:GetAttribute("Level")) or 1
			local sp = p and tonumber(p:GetAttribute("Speed")) or 0
			levelNow.Text = ("%s   Level %s   Strength %s"):format(name, Y:format(tostring(lv)), Y:format(tostring(sp)))
			local mill = p and ownedLevel("Treadmills", "MillLevel", p.UserId)
			local plot = p and ownedLevel("SpawnPens", "PlotLevel", p.UserId)
			upgradeNow.Text = ("%s   %s %s/%d   %s %s/%d"):format(name,
				UpgradeCfg.MILL and UpgradeCfg.MILL.name or "mill", Y:format(tostring(mill or "?")), UpgradeCfg.maxLevel("MILL"),
				UpgradeCfg.PEN and UpgradeCfg.PEN.name or "plot", Y:format(tostring(plot or "?")), UpgradeCfg.maxLevel("PEN"))
			if refreshAnimals then refreshAnimals() end
		end
	end
end)

table.insert(refreshers, function()
	local e = targetEntry()
	local you = not selected
	targetNameLabel.Text = e and e.name or targetName()
	targetInfo.Text = e and ("%s   Level %s"):format(G:format("$" .. shortNum(e.coins)), Y:format(tostring(levelOf(e.name)))) or ""
	targetTitle.Text = you and "Target: you" or "Target"
	meButton.Visible = not you
end)

local devGui = Instance.new("ScreenGui")
devGui.Name = "DevButton"
devGui.ResetOnSpawn = false
devGui.DisplayOrder = 50
devGui.Enabled = false
do
	local b = Instance.new("TextButton")
	b.Name = "Dev"
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, -12, 0, 8)
	b.Size = UDim2.fromOffset(96, 40)
	b.BackgroundColor3 = Color3.fromRGB(235, 40, 40)
	b.AutoButtonColor = true
	b.FontFace = FONT
	b.Text = "DEV"
	b.TextSize = 26
	b.TextColor3 = WHITE
	corner(b, 12)
	stroke(b, 3, INK)
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Thickness = 2
	ts.Color = INK
	ts.Parent = b
	b.Activated:Connect(function()
		ReplicatedStorage.Remotes.OpenPanel:Fire("Admin")
	end)
	b.Parent = devGui
end
devGui.Parent = PlayerGui

local function setPermission(v)
	authorized = v
	screen:SetAttribute("Authorized", v)
	devGui.Enabled = v == true
end
setPermission(false)

remote.OnClientEvent:Connect(function(kind, data)
	if kind == "auth" then
		setPermission(data == true)
	elseif kind == "denied" then
		setPermission(false)
		panel.close()
	elseif kind == "state" then
		roster = data or {}
		if selected then
			local still = false
			for _, e in ipairs(roster) do
				if e.userId == selected.userId then still = true break end
			end
			if not still then selected = nil end
		end
		refreshAll()
	elseif kind == "reply" then
		status(tostring(data), WHITE)
	elseif kind == "announce" then
		local t = type(data) == "table" and tostring(data.text or "") or tostring(data)
		local from = type(data) == "table" and tostring(data.fromName or "ADMIN") or "ADMIN"
		status(("[announcement] %s: %s"):format(from, t), Color3.fromRGB(255, 227, 60))
	end
end)

local function toggle()
	if panel.isOpen() then
		panel.close()
		confirmPanel.close()
		return
	end
	if authorized then
		panel.open()
		remote:FireServer("state")
	else
		remote:FireServer("auth")
		task.delay(0.25, function()
			if authorized then
				panel.open()
				remote:FireServer("state")
			end
		end)
	end
end

local bus = ReplicatedStorage.Remotes:WaitForChild("OpenPanel")
bus.Event:Connect(function(id)
	if id == "Admin" then
		toggle()
	elseif panel.isOpen() then
		panel.close()
		confirmPanel.close()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.F2 then bus:Fire("Admin") end
end)

task.spawn(function()
	while true do
		task.wait(4)
		if panel.isOpen() and authorized then remote:FireServer("state") end
	end
end)

showTab("PLAYERS")
refreshAll()
panel.close()
confirmPanel.close()
remote:FireServer("auth")
