local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Sfx = require(ReplicatedStorage.Shared.Sfx)
local Config = require(ReplicatedStorage.Shared.Config)

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local K = UIKit.Palette

local screen = PlayerGui:WaitForChild("GamePanels", math.huge)

local repaintBlock = UIKit.repaint

local panels = {}
local bodies = {}
local scales = {}
local fits = {}
local sizes = {}

local function adoptPanel(shell)
	local id = shell.Name
	local scale = shell:FindFirstChildOfClass("UIScale")
	scales[id] = scale
	fits[id] = UIKit.fitWindow(shell, scale)
	sizes[id] = shell.Size

	local frame = shell:WaitForChild("Frame")
	UIKit.adoptBlock(frame)
	local header = frame:FindFirstChild("Header")
	local close = header and header:FindFirstChild("Close")
	if close then
		UIKit.tintOnHover(close, K.close)
		close.Activated:Connect(function()
			UIKit.popClose(shell, function() shell.Visible = false end)
		end)
	end

	ControllerNavigation.RegisterBack(shell, function() UIKit.popClose(shell, function() shell.Visible = false end) end)

	local holdsBlur = false
	shell:GetPropertyChangedSignal("Visible"):Connect(function()
		if shell.Visible ~= holdsBlur then
			holdsBlur = shell.Visible
			UIKit.blurHold(holdsBlur)
		end
	end)

	panels[id] = shell
	bodies[id] = frame:FindFirstChild("Body")
	return shell, bodies[id]
end

for _, child in ipairs(screen:GetChildren()) do
	if child:IsA("Frame") and child:FindFirstChild("Frame") then
		adoptPanel(child)
	end
end

local freeShell = panels.FreeRewards
local freeBody = bodies.FreeRewards

if freeShell and freeBody then
	local freeRemote = ReplicatedStorage.Remotes:WaitForChild("FreeReward")

	local joined, verifiable, claimed = false, false, false

	local GROUP_ID = tonumber(Config.FreeReward and Config.FreeReward.GroupId) or 0

	local function openGroupPage()
		if GROUP_ID <= 0 then
			warn("[FreeReward] Config.FreeReward.GroupId = 0, set the group id in ReplicatedStorage.Shared.Config, otherwise there is nothing to open and nothing to verify")
			return
		end
		pcall(function() game:GetService("GroupService"):PromptJoinAsync(GROUP_ID) end)

		task.delay(3, function()
			freeRemote:FireServer("get")
		end)
	end

	local function taskTile(name, onClick)
		local tile = freeBody:FindFirstChild(name)
		if not tile then return nil, nil end
		UIKit.adoptBlock(tile)
		if onClick and tile:IsA("GuiButton") then
			UIKit.reactToCursor(tile, true)
			tile.Activated:Connect(onClick)
		end
		return tile, tile:FindFirstChild("Label")
	end

	local likeTile, likeLabel = taskTile("TaskLike")
	local groupTile, groupLabel = taskTile("TaskGroup", openGroupPage)
	local likeText = likeLabel and likeLabel.Text or "Like the Game!"
	local groupText = groupLabel and groupLabel.Text or "Join Our Group!"

	local function speedText(v)
		v = tonumber(v) or 0
		if v >= 1e6 then return ("%gM"):format(math.floor(v / 1e5) / 10) end
		if v >= 1e3 then return ("%gK"):format(math.floor(v / 1e2) / 10) end
		return tostring(math.floor(v))
	end

	local prizeRow = freeBody:FindFirstChild("Prize")
	local prizeLabel = prizeRow and prizeRow:FindFirstChild("Amount")
	local prizeHint = freeBody:FindFirstChild("Hint")
	local function showPrize(speed)
		local text = speedText(speed)
		if prizeLabel then prizeLabel.Text = "+" .. text .. " XP" end
		if prizeHint then
			prizeHint.RichText = true
			prizeHint.TextColor3 = Color3.new(1, 1, 1)
			prizeHint.Text = ('Join our group to get <font color="#7CFF4F">%s XP</font> for free!'):format(text)
		end
	end
	showPrize(Config.FreeReward and Config.FreeReward.Speed or 300)

	local claim = freeBody:WaitForChild("Claim")
	UIKit.adoptBlock(claim)
	UIKit.reactToCursor(claim, true)
	local claimLabel = claim:FindFirstChild("Label")

	local function setClaim(text, tone)
		if claimLabel then claimLabel.Text = text end
		repaintBlock(claim, tone)
	end

	local function refreshClaim()
		if claimed then
			setClaim("CLAIMED", K.lock)
		elseif verifiable and joined then
			setClaim("CLAIM", K.ready)
		else
			setClaim("LOCKED", K.lock)
		end

		if likeLabel then likeLabel.Text = likeText end
		if likeTile then repaintBlock(likeTile, K.claimed) end

		if groupLabel then groupLabel.Text = groupText end
		if groupTile then
			repaintBlock(groupTile, {
				hi = Color3.fromRGB(255, 130, 205),
				base = Color3.fromRGB(255, 79, 180),
				sh = Color3.fromRGB(205, 40, 140),
			})
		end
	end

	claim.Activated:Connect(function()
		if claimed or not (verifiable and joined) then return end
		freeRemote:FireServer("claim")
	end)

	freeRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "state" and type(data) == "table" then
			claimed = data.claimed == true
			verifiable = data.verifiable == true
			joined = data.joined == true
			if data.speed then showPrize(data.speed) end
			refreshClaim()
		elseif kind == "granted" then
			claimed = true
			setClaim("Thank You!", K.bar)
			task.delay(1.8, function()
				UIKit.popClose(freeShell, function() freeShell.Visible = false end)
				refreshClaim()
			end)
		elseif kind == "denied" then
			local short = { ["already claimed"] = "Claimed", ["join the group first"] = "Join First" }
			if claimLabel then claimLabel.Text = short[tostring(data)] or "Try Later" end
			task.delay(1.6, refreshClaim)
		end
	end)

	refreshClaim()
	freeRemote:FireServer("get")

	freeShell:GetPropertyChangedSignal("Visible"):Connect(function()
		if freeShell.Visible then
			freeRemote:FireServer("get")
		end
	end)
end

local PANELS_ORDER, PANELS_ORDER_OPEN = screen.DisplayOrder, screen.DisplayOrder + 2
do
	local function syncOrder()
		for _, panel in pairs(panels) do
			if panel.Visible then
				screen.DisplayOrder = PANELS_ORDER_OPEN
				return
			end
		end
		screen.DisplayOrder = PANELS_ORDER
	end
	for _, panel in pairs(panels) do
		panel:GetPropertyChangedSignal("Visible"):Connect(syncOrder)
	end
	syncOrder()
end

_G.ClosePanels = function()
	for _, panel in pairs(panels) do
		panel.Visible = false
	end
end

local function open(id)
	local current = panels[id]
	if not current then
		for _, panel in pairs(panels) do panel.Visible = false end
		return
	end
	if current.Visible then
		current.Visible = false
		Sfx.play("close")
		return
	end
	Sfx.play("open")

	for panelId, panel in pairs(panels) do
		panel.Visible = (panelId == id)
	end

	local body = bodies[id]
	if body and body:IsA("ScrollingFrame") then
		body.CanvasPosition = Vector2.new(0, 0)
	end

	local grid = body and body:FindFirstChild("Grid")
	if grid and grid:IsA("ScrollingFrame") then
		grid.CanvasPosition = Vector2.new(0, 0)
	end
	if sizes[id] then
		current.Size = sizes[id]
		local fitted = fits[id] and fits[id]() or 1
		if scales[id] then
			UIKit.popOpen(scales[id], fitted)
		end
	end
end

local bus = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("OpenPanel")
bus.Event:Connect(open)
