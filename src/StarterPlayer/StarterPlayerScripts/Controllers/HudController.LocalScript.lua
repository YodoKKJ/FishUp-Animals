local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)

local refreshBoost
local refreshCorner
local topbarScreen

local screen = PlayerGui:WaitForChild("GameHUD", math.huge)

local boostState = {}

local boostRow = screen:WaitForChild("Boosts")
local boostScale = boostRow:FindFirstChildOfClass("UIScale")
local boostLayout = boostRow:FindFirstChildOfClass("UIListLayout")

local function slotGap()
	return boostLayout and boostLayout.Padding.Offset or 0
end

local function endingColour()
	local c = boostRow:GetAttribute("EndingColor")
	return typeof(c) == "Color3" and c or UIKit.Palette.close.hi
end

local function boostLeft(s)
	s = math.max(0, math.floor(s))
	if s >= 3600 then return ("%dh %02dm"):format(s // 3600, (s % 3600) // 60) end
	if s >= 60 then return ("%dm %02ds"):format(s // 60, s % 60) end
	return s .. "s"
end

local boostCards = {}

for _, holder in ipairs(boostRow:GetChildren()) do
	if holder:IsA("GuiObject") then
		local clock = holder:FindFirstChild("Clock")
		table.insert(boostCards, {
			kind = holder.Name,
			holder = holder,
			scale = holder:FindFirstChildOfClass("UIScale"),
			mult = holder:FindFirstChild("Mult"),
			clock = clock,
			clockColour = clock and clock.TextColor3,
		})
	end
end
table.sort(boostCards, function(a, b) return a.holder.LayoutOrder < b.holder.LayoutOrder end)

local BOOST_MARGIN = 8
local function placeBoosts()
	local lift = BOOST_MARGIN
	local touch = PlayerGui:FindFirstChild("TouchGui")
	local jump = touch and touch.Enabled and touch:FindFirstChild("JumpButton", true)
	local holder = boostRow.Parent
	if jump and jump.Visible and jump.AbsoluteSize.Y > 0 and holder:IsA("GuiBase2d") then
		local bottom = holder.AbsolutePosition.Y + holder.AbsoluteSize.Y
		lift = math.max(lift, math.ceil(bottom - jump.AbsolutePosition.Y) + BOOST_MARGIN)
	end
	boostRow.Position = UDim2.new(boostRow.Position.X.Scale, boostRow.Position.X.Offset, 1, -lift)
end

function refreshBoost()
	placeBoosts()
	local now = workspace:GetServerTimeNow()
	local shown = 0
	local width = 0

	for _, card in ipairs(boostCards) do
		local entry = boostState[card.kind]

		local live = entry ~= nil and entry.mult > 1
			and (entry.endsAt == 0 or entry.endsAt > now)

		if live then
			shown += 1
			width += card.holder.Size.X.Offset
			if card.mult then
				card.mult.Text = ("x%g"):format(entry.mult)
			end
			if card.clock then
				if entry.endsAt > 0 then
					local left = entry.endsAt - now
					card.clock.Text = boostLeft(left)
					card.clock.TextColor3 = (left <= 30) and endingColour() or card.clockColour
				else
					card.clock.Text = ""
				end
			end

			if not card.holder.Visible then
				card.holder.Visible = true
				if card.scale then
					card.scale.Scale = 0.6
					TweenService:Create(card.scale,
						TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Scale = 1 }):Play()
				end
			end
		else
			card.holder.Visible = false
		end
	end

	boostRow.Visible = shown > 0
	if shown == 0 or not boostScale then return end

	local natural = width + (shown - 1) * slotGap()
	local cam = workspace.CurrentCamera
	local fit = 1
	if cam then
		fit = cam.ViewportSize.X * 0.86 / natural
	end
	boostScale.Scale = math.clamp(fit, 0.5, 1)
end

do
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(refreshBoost) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watch(workspace.CurrentCamera)
		refreshBoost()
	end)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refreshBoost)
end

PlayerGui.ChildAdded:Connect(function(child)
	if child.Name == "TouchGui" then
		task.defer(refreshBoost)
	end
end)

task.spawn(function()
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local remote = remotes and remotes:WaitForChild("GlobalBoost", 10)
	if not remote then return end

	remote.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then return end
		boostState = {}
		for kind, entry in pairs(state) do
			if type(entry) == "table" then
				boostState[kind] = {
					mult = tonumber(entry.mult) or 1,
					endsAt = tonumber(entry.endsAt) or 0,
				}
			end
		end
		refreshBoost()
	end)

	while true do
		task.wait(1)
		if next(boostState) then refreshBoost() end
	end
end)

local function openPanel(id)
	local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
	local bus = remotes and remotes:FindFirstChild("OpenPanel")
	if bus then
		bus:Fire(id)
	end
end

topbarScreen = PlayerGui:WaitForChild("GameTopbar", math.huge)
local topbar = topbarScreen:WaitForChild("Topbar")

local adminHolder = topbar:FindFirstChild("Admin", true)

local adminAuthorized = false
function refreshCorner()
	if adminHolder then
		adminHolder.Visible = adminAuthorized
	end
end
refreshCorner()

task.spawn(function()
	local adminGui = PlayerGui:WaitForChild("AdminPanel", 30)
	if not adminGui then return end
	local function refresh()
		adminAuthorized = (adminGui:GetAttribute("Authorized") == true)
		refreshCorner()
	end
	adminGui:GetAttributeChangedSignal("Authorized"):Connect(refresh)
	refresh()
end)

local function fitTopbar()
	local rect = GuiService.TopbarInset
	if rect and rect.Height > 0 then
		topbar.Position = UDim2.fromOffset(rect.Min.X - topbarScreen.AbsolutePosition.X, rect.Min.Y)
		topbar.Size = UDim2.fromOffset(rect.Width, rect.Height + 40)
	else
		local inset = GuiService:GetGuiInset().Y
		topbar.Position = UDim2.fromOffset(0, 0)
		topbar.Size = UDim2.new(1, 0, 0, inset > 0 and inset or 36)
	end
end
fitTopbar()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitTopbar)

do
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fitTopbar) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watch(workspace.CurrentCamera)
		fitTopbar()
	end)
end

local function shade(c, k)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * k, 0, 1))
end

local QUICK = TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function wirePill(face)
	local grad = face:FindFirstChildOfClass("UIGradient")
	local body = face.BackgroundColor3
	local clarity = face.BackgroundTransparency
	local colours = grad and grad.Color
	local top = colours and colours.Keypoints[1].Value or body
	local bottom = colours and colours.Keypoints[#colours.Keypoints].Value or body

	local function tint(b, t, bt, alpha)
		TweenService:Create(face, QUICK, { BackgroundColor3 = b, BackgroundTransparency = alpha }):Play()
		if grad then
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, t),
				ColorSequenceKeypoint.new(1, bt),
			})
		end
	end
	local function rest() tint(body, top, bottom, clarity) end
	local function hover() tint(shade(body, 1.8), shade(top, 1.8), shade(bottom, 1.8), math.min(clarity, 0.04)) end
	local function press() tint(shade(body, 0.7), shade(body, 0.7), shade(bottom, 0.6), math.min(clarity, 0.04)) end

	local tip = face:FindFirstChild("Tooltip")
	face.MouseEnter:Connect(function()
		hover()
		if tip then tip.Visible = true end
	end)
	face.MouseLeave:Connect(function()
		rest()
		if tip then tip.Visible = false end
	end)
	face.MouseButton1Down:Connect(press)
	face.MouseButton1Up:Connect(hover)
	face.Activated:Connect(function()
		openPanel(face.Name)
	end)
end

for _, d in ipairs(topbar:GetDescendants()) do
	if d:IsA("GuiButton") then
		wirePill(d)
	end
end

local annGui = PlayerGui:WaitForChild("AnnouncementLine", math.huge)
local annRow = annGui:WaitForChild("Announcement")
local annScale = annRow:FindFirstChildOfClass("UIScale")
local annAvatar = annRow:WaitForChild("Avatar")
local annRing = annAvatar:FindFirstChildOfClass("UIStroke")
local annText = annRow:WaitForChild("Text")
local annEdge = annText:FindFirstChildOfClass("UIStroke")

local ANN_MAX_W = 980

local function annEscape(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function nickHex()
	local c = annRow:GetAttribute("NickColor")
	if typeof(c) == "Color3" then
		return "#" .. c:ToHex()
	end
	return "#56B2FF"
end

local function annFade(alpha)
	annText.TextTransparency = alpha
	if annEdge then annEdge.Transparency = alpha end
	annAvatar.ImageTransparency = alpha
	annAvatar.BackgroundTransparency = alpha
	if annRing then annRing.Transparency = alpha end
end

local annCounter = 0
local function showAnnouncement(data)
	local body = type(data) == "table" and tostring(data.text or "") or tostring(data or "")
	if body == "" then return end
	local nick = tostring((type(data) == "table" and data.fromName) or "ADMIN")

	annText.Text = ('<font color="%s">%s</font>: %s'):format(nickHex(), annEscape(nick), annEscape(body))

	local head = annAvatar.Size.Y.Offset
	local gap = math.max(annText.Position.X.Offset - head, 0)
	local bounds = TextService:GetTextSize(nick .. ": " .. body, annText.TextSize, annText.Font, Vector2.new(ANN_MAX_W, 4000))
	local w = math.ceil(bounds.X) + 10
	local h = math.ceil(bounds.Y) + 6
	annText.Size = UDim2.fromOffset(w, h)
	local rowW = head + gap + w
	annRow.Size = UDim2.fromOffset(rowW, math.max(h, head))

	local fit = 1
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.X > 0 then
		fit = math.min(1, cam.ViewportSize.X * 0.92 / rowW)
	end

	local userId = type(data) == "table" and tonumber(data.fromUserId) or nil
	annAvatar.Image = ""
	if userId and userId > 0 then
		task.spawn(function()
			local ok, url = pcall(function()
				return Players:GetUserThumbnailAsync(userId,
					Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			end)
			if ok then annAvatar.Image = url end
		end)
	end

	annFade(0)
	annRow.Visible = true
	if annScale then
		annScale.Scale = fit * 0.8
		TweenService:Create(annScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = fit }):Play()
	end

	annCounter += 1
	local mine = annCounter
	task.delay(7, function()
		if annCounter ~= mine then return end
		local t0 = os.clock()
		while os.clock() - t0 < 0.45 do
			if annCounter ~= mine then return end
			annFade((os.clock() - t0) / 0.45)
			RunService.Heartbeat:Wait()
		end
		if annCounter == mine then annRow.Visible = false end
	end)
end

task.spawn(function()
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20)
	local adminRemote = remotes and remotes:WaitForChild("Admin", 20)
	if not adminRemote then return end
	adminRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "announce" then showAnnouncement(data) end
	end)
end)
