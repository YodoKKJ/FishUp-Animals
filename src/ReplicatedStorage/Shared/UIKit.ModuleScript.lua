local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Sfx = require(script.Parent.Sfx)

local UIKit = {}

local WHITE = Color3.fromRGB(255, 255, 255)

UIKit.WHITE = WHITE

local K = {
	outline      = Color3.fromHex("081020"),
	innerOutline = Color3.fromHex("4C7BE0"),
	darkLabel    = Color3.fromHex("081020"),
	bg           = { hi = Color3.fromRGB(58, 102, 204),  base = Color3.fromRGB(30, 63, 158),   sh = Color3.fromRGB(20, 44, 110) },
	bar          = { hi = Color3.fromRGB(255, 229, 54),  base = Color3.fromRGB(255, 205, 0),   sh = Color3.fromRGB(221, 157, 0) },
	ready        = { hi = Color3.fromRGB(71, 255, 72),   base = Color3.fromRGB(25, 220, 45),   sh = Color3.fromRGB(0, 151, 23) },
	claimed      = { hi = Color3.fromRGB(56, 196, 255),  base = Color3.fromRGB(31, 137, 235),  sh = Color3.fromRGB(12, 80, 181) },
	close        = { hi = Color3.fromRGB(255, 93, 93),   base = Color3.fromRGB(226, 41, 41),   sh = Color3.fromRGB(145, 12, 12) },
	row          = { hi = Color3.fromRGB(247, 249, 252), base = Color3.fromRGB(232, 237, 245), sh = Color3.fromRGB(200, 208, 221) },
	thumb        = { hi = Color3.fromRGB(50, 80, 143),   base = Color3.fromRGB(27, 46, 99),    sh = Color3.fromRGB(18, 32, 69) },
	lock         = { hi = Color3.fromRGB(150, 166, 200), base = Color3.fromRGB(110, 128, 168), sh = Color3.fromRGB(78, 94, 128) },
	prize        = { hi = Color3.fromRGB(196, 137, 255), base = Color3.fromRGB(162, 75, 255),  sh = Color3.fromRGB(110, 31, 204) },
	inProgress   = { hi = Color3.fromRGB(255, 186, 77),  base = Color3.fromRGB(255, 138, 0),   sh = Color3.fromRGB(184, 90, 0) },
	slab         = { hi = Color3.fromRGB(94, 147, 240),  base = Color3.fromRGB(62, 111, 214),  sh = Color3.fromRGB(42, 76, 158) },
}

K.panel = { hi = Color3.fromRGB(64, 70, 88), base = Color3.fromRGB(38, 42, 56), sh = Color3.fromRGB(22, 24, 34) }

UIKit.Palette = K

UIKit.Tween = {
	fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	pop  = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

function UIKit.tint(colour, amount)
	return colour:Lerp(WHITE, amount)
end
local tint = UIKit.tint

function UIKit.repaint(face, tone)
	face.BackgroundColor3 = tone.hi
	local grad = face:FindFirstChild("Gradient")
	if grad then
		local function share(c)
			return Color3.new(
				tone.hi.R > 0 and math.clamp(c.R / tone.hi.R, 0, 1) or 0,
				tone.hi.G > 0 and math.clamp(c.G / tone.hi.G, 0, 1) or 0,
				tone.hi.B > 0 and math.clamp(c.B / tone.hi.B, 0, 1) or 0)
		end
		local height = face:GetAttribute("BlockHeight") or math.max(face.AbsoluteSize.Y, 1)
		local breakAt = math.clamp(28 / height, 0.12, 0.50)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(breakAt, share(tone.base)),
			ColorSequenceKeypoint.new(1, share(tone.sh)),
		})
	end
	local bevel = face:FindFirstChild("Bevel")
	if bevel then bevel.BackgroundColor3 = tint(tone.hi, 0.30) end
end

local GROW_ACTIVE, GROW_IDLE = 0.06, 0.025
local PRESS = (function()
	local ok, cfg = pcall(function() return require(script.Parent:WaitForChild("Config")) end)
	local hud = ok and type(cfg) == "table" and cfg.HudMotion
	if type(hud) ~= "table" or hud.Enabled == false then return 1 - GROW_ACTIVE * 0.6 end
	return tonumber(hud.Press) or 0.92
end)()

function UIKit.reactToCursor(face, adopted)
	local baseSize, basePos = face.Size, face.Position
	local shadow = face.Parent and face.Parent:FindFirstChild(face.Name .. "_Shadow")
	local shadowPos = shadow and shadow.Position
	if adopted then
		local moved = face:GetAttribute("MovedBy") or UDim2.new()
		basePos -= moved
		if shadowPos then shadowPos -= moved end
	end
	local tweens = {}
	local function animate(k)
		for _, t in ipairs(tweens) do t:Cancel() end
		tweens = {}
		local cap = face:GetAttribute("HoverMaxGrow")
		if cap then
			local width = baseSize.X.Offset > 0 and baseSize.X.Scale == 0 and baseSize.X.Offset or face.AbsoluteSize.X
			if width > 0 then
				local limit = cap / width
				k = 1 + math.clamp(k - 1, -limit, limit)
			end
		end
		local dw = math.floor(baseSize.X.Offset * (k - 1) + 0.5)
		local dh = math.floor(baseSize.Y.Offset * (k - 1) + 0.5)
		local dws, dhs = baseSize.X.Scale * (k - 1), baseSize.Y.Scale * (k - 1)
		local size = UDim2.new(baseSize.X.Scale + dws, baseSize.X.Offset + dw,
			baseSize.Y.Scale + dhs, baseSize.Y.Offset + dh)
		local shiftBy = UDim2.new(-dws / 2, -math.floor(dw / 2), -dhs / 2, -math.floor(dh / 2))
		local moved = face:GetAttribute("MovedBy") or UDim2.new()
		table.insert(tweens, TweenService:Create(face, UIKit.Tween.fast,
			{ Size = size, Position = basePos + moved + shiftBy }))
		if shadow then
			table.insert(tweens, TweenService:Create(shadow, UIKit.Tween.fast,
				{ Size = size, Position = shadowPos + moved + shiftBy }))
		end
		for _, t in ipairs(tweens) do t:Play() end
	end
	local function force()
		return face:GetAttribute("Active") ~= false and GROW_ACTIVE or GROW_IDLE
	end
	local hovered = false
	face.MouseEnter:Connect(function() hovered = true animate(1 + force()) end)
	face.MouseLeave:Connect(function() hovered = false animate(1) end)
	face.MouseButton1Down:Connect(function()
		if face:GetAttribute("Active") ~= false then animate(PRESS) end
	end)
	face.MouseButton1Up:Connect(function() animate(game:GetService("UserInputService").TouchEnabled and 1 or (1 + force())) end)
	face.Activated:Connect(function(input)
		if face:GetAttribute("Active") == false or PRESS >= 1 then return end
		local kind = input and input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 then return end
		animate(PRESS)
		task.delay(0.09, function()
			animate(hovered and not game:GetService("UserInputService").TouchEnabled and (1 + force()) or 1)
		end)
	end)
	return function()
		for _, t in ipairs(tweens) do t:Cancel() end
		tweens = {}
		local moved = face:GetAttribute("MovedBy") or UDim2.new()
		baseSize, basePos = face.Size, face.Position - moved
		if shadow then shadowPos = shadow.Position - moved end
	end
end

function UIKit.tintOnHover(face, tone)
	local lit = UIKit.tint(tone.hi, 0.26)
	local function to(colour)
		TweenService:Create(face, UIKit.Tween.fast, { BackgroundColor3 = colour }):Play()
	end
	face.MouseEnter:Connect(function() to(lit) end)
	face.MouseLeave:Connect(function() to(tone.hi) end)
	face.MouseButton1Down:Connect(function() to(tone.base) end)
	face.MouseButton1Up:Connect(function() to(game:GetService("UserInputService").TouchEnabled and tone.hi or lit) end)
end

function UIKit.adoptBlock(face)
	local shadow = face.Parent and face.Parent:FindFirstChild(face.Name .. "_Shadow")
	if shadow then
		face:GetPropertyChangedSignal("Visible"):Connect(function()
			shadow.Visible = face.Visible
		end)
	end
	return face
end

function UIKit.adoptButton(b, props)
	props = props or {}
	local tone = props.tone or K.claimed
	UIKit.adoptBlock(b)
	local label = b:FindFirstChild("Label")
	if props.react ~= false then
		UIKit.reactToCursor(b, true)
	end
	b:SetAttribute("Active", true)

	if props.onClick then
		b.Activated:Connect(function()
			if b:GetAttribute("Active") ~= false then
				if props.silent ~= true then
					Sfx.play("click")
				end
				props.onClick()
			end
		end)
	end
	local function setEnabled(v)
		b:SetAttribute("Active", v)
		UIKit.repaint(b, v and tone or K.lock)
	end
	local function setText(t) if label then label.Text = t end end
	local function setTone(t) tone = t UIKit.repaint(b, t) end
	return b, setEnabled, setText, setTone
end

local FALLBACK_TOP = 44
local HUD_GAP = 12
local BOTTOM_MARGIN = 76
local SIDE_MARGIN = 16
local SHADOW_FADE = 5

local function playerGui()
	local player = Players.LocalPlayer
	return player and player:FindFirstChildOfClass("PlayerGui")
end

local function visibleBar(guiName, barName)
	local pg = playerGui()
	local sg = pg and pg:FindFirstChild(guiName)
	local bar = sg and sg:FindFirstChild(barName)
	if bar and bar:IsA("GuiObject") and bar.Visible and sg.Enabled then
		return bar
	end
	return nil
end

local function topReserve()
	local bar = visibleBar("GameTopbar", "Topbar")
	if bar then
		local home = bar:GetAttribute("HomeAnchor")
		local lift = typeof(home) == "Vector2" and (bar.AnchorPoint.Y - home.Y) * bar.AbsoluteSize.Y or 0
		return bar.AbsolutePosition.Y + bar.AbsoluteSize.Y + lift
	end
	return FALLBACK_TOP
end

local function bottomReserve(screen)
	return math.min(BOTTOM_MARGIN, screen * 0.1)
end

function UIKit.fitWindow(root, scale, opts)
	opts = opts or {}
	local function recompute()
		local cam = workspace.CurrentCamera
		if not cam then return scale.Scale end
		local inset = GuiService:GetGuiInset().Y
		local screen = cam.ViewportSize.Y - inset
		local headroom = root:GetAttribute("FitHeadRoom") or 0
		local small = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 500
		local foot = small and (root:GetAttribute("FitFootRoom") or 0) or 0
		local height = math.max(root.Size.Y.Offset, 1) + headroom + foot
		local top = opts.topReserve or (small and 4 or (topReserve() + HUD_GAP))
		local bottom = opts.bottomReserve or (small and 4 or bottomReserve(screen))

		local width = math.max(root.Size.X.Offset, 1)
		local byHeight = (screen - top - bottom) / height
		local byWidth = (cam.ViewportSize.X - SIDE_MARGIN * 2) / width

		local full = small and (opts.fullScreen or root:GetAttribute("FitFullScreen") == true)
		local s = require(script.Parent.MenuScale).compute(width + 20, height, cam.ViewportSize, inset, full)

		local factor = root:GetAttribute("SkinSizeFactor") or 1
		if factor ~= 1 then
			if full then
				local roomX, roomY = require(script.Parent.MenuScale).room(cam.ViewportSize, inset, true)
				byWidth, byHeight = roomX / (width + 20), roomY / height
			end
			s = math.min(s * factor, byWidth, byHeight)
		end
		scale.Scale = s

		local half = height * s / 2
		local highest, lowest = top + half, screen - bottom - half

		local centre = (lowest < highest) and (screen / 2)
			or math.clamp(screen / 2, highest, lowest)
		if full then
			centre = cam.ViewportSize.Y / 2 - inset
		end

		local sg = root:FindFirstAncestorWhichIsA("ScreenGui")
		local shift = (sg and sg.IgnoreGuiInset) and inset or 0
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.new(0.5, 0, 0, math.floor(centre + shift + (headroom - foot) * s / 2))

		local shadow = root.Parent and root.Parent:FindFirstChild(root.Name .. "_Shadow")
		if shadow then
			shadow.AnchorPoint = root.AnchorPoint
			shadow.Position = root.Position + UDim2.fromOffset(0, SHADOW_FADE)
			local sc = shadow:FindFirstChildWhichIsA("UIScale")
			if not sc then
				sc = Instance.new("UIScale")
				sc.Parent = shadow
			end
			sc.Scale = s
		end
		return s
	end
	recompute()

	local function track(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(recompute) end
	end
	track(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		track(workspace.CurrentCamera)
		recompute()
	end)

	return recompute
end

local blurHolders = 0
local menuMotion
local function motion()
	if menuMotion == nil then
		local ok, m = pcall(function() return require(script.Parent:FindFirstChild("MenuMotion") or script.Parent:WaitForChild("MenuMotion", 5)) end)
		menuMotion = ok and m or false
	end
	return menuMotion
end

function UIKit.popOpen(scale, target)
	local m = motion()
	if m then
		m.open(scale, target, blurHolders <= 1)
	else
		scale.Scale = target * 0.82
		TweenService:Create(scale, UIKit.Tween.pop, { Scale = target }):Play()
	end
end
function UIKit.blurHold(on)
	local Lighting = game:GetService("Lighting")
	local b = Lighting:FindFirstChild("PanelBlur")
	if not b then
		b = Instance.new("BlurEffect")
		b.Name = "PanelBlur"
		b.Parent = Lighting
	end
	b.Size = 28
	blurHolders = math.max(0, blurHolders + (on and 1 or -1))
	b.Enabled = blurHolders > 0
end

function UIKit.popClose(shell, finish)
	local m = motion()
	if m then
		m.close(shell, finish, blurHolders <= 1)
	else
		finish()
	end
end

function UIKit.adoptWindow(root)
	UIKit.adoptBlock(root)
	local scale = root:FindFirstChild("UIScale") or root:FindFirstChildOfClass("UIScale")
	local fit = UIKit.fitWindow(root, scale)
	local bar = root:FindFirstChild("Header")
	local close = bar and bar:FindFirstChild("Close")
	if close then
		UIKit.tintOnHover(close, K.close)
	end

	local panel = {}
	local holdsBlur = false
	function panel.isOpen() return root.Visible end
	function panel.open()
		root.Visible = true
		if not holdsBlur then
			holdsBlur = true
			UIKit.blurHold(true)
		end
		UIKit.popOpen(scale, fit())
	end
	function panel.close()
		UIKit.popClose(root, function()
			root.Visible = false
			if holdsBlur then
				holdsBlur = false
				UIKit.blurHold(false)
			end
		end)
	end
	if close then
		close.Activated:Connect(function() panel.close() end)
	end

	ControllerNavigation.RegisterBack(root, function() panel.close() end)
	return root, panel
end
return UIKit
