-- Loading screen: ocean backdrop, the "Fish Up Animals" logo, rising bubbles, waves and a progress bar.
-- Same API as before (Gui, Panel, Skip, Progress, Status, Button, Close), Bootstrap drives it.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")

local LOGO = "rbxassetid://130596441849834"
local LOGO_RATIO = 2000 / 667
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(10, 22, 48)
local TIPS = {
	"Rarer animals fight harder: be quick on the keys!",
	"Train at your pond to get stronger 💪",
	"More power opens new zones full of animals.",
	"Upgrade your rod to reach bigger catches.",
}

local M = {}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(parent, r)
	return new("UICorner", { CornerRadius = r or UDim.new(1, 0) }, parent)
end

local function stroke(parent, thick, colour)
	return new("UIStroke", { Thickness = thick, Color = colour or INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, parent)
end

local function label(parent, props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}, parent)
	for k, v in pairs(props) do t[k] = v end
	return t
end

function M.Create(parent, _Theme, config)
	local gui = new("ScreenGui", {
		Name = "LoadingScreen",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})

	-- ocean: deep blue at the top, bright water at the bottom
	local canvas = new("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Active = true,
	}, gui)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 74, 168)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 140, 230)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 210, 255)),
		}),
	}, canvas)

	-- soft light rays from the top
	local rays = {}
	for i = 1, 5 do
		local ray = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.1 + i * 0.16, -0.1),
			Size = UDim2.new(0.07, 0, 1.2, 0),
			Rotation = -14 + i * 5,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
		}, canvas)
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		}, ray)
		rays[i] = ray
	end

	-- bubbles rising behind everything
	local bubbleLayer = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, canvas)
	local bubbles = {}
	for i = 1, 26 do
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.75,
			BorderSizePixel = 0,
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
		}, bubbleLayer)
		corner(b)
		new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.35, Thickness = 1.5 }, b)
		bubbles[i] = { gui = b, x = math.random(), y = math.random() * 1.2, speed = 0.05 + math.random() * 0.09, size = 0.008 + math.random() * 0.03, wob = math.random() * 6 }
	end

	-- waves at the bottom (two layers sliding opposite ways)
	local waves = {}
	for i, w in ipairs({
		{ colour = Color3.fromRGB(120, 225, 255), alpha = 0.45, y = 0.86, h = 0.2 },
		{ colour = Color3.fromRGB(255, 255, 255), alpha = 0.7, y = 0.91, h = 0.2 },
		}) do
		local strip = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(-0.1, w.y), Size = UDim2.fromScale(1.2, w.h), ClipsDescendants = false }, canvas)
		local humps = {}
		for k = 0, 9 do
			local hump = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(k / 9, 0),
				Size = UDim2.fromScale(0.16, 1.4),
				BackgroundColor3 = w.colour,
				BackgroundTransparency = w.alpha,
				BorderSizePixel = 0,
			}, strip)
			corner(hump, UDim.new(0.5, 0))
			humps[#humps + 1] = hump
		end
		waves[i] = { strip = strip, dir = i == 1 and 1 or -1, base = w.y }
	end

	-- content: logo + bar + status, scaled to the screen
	local panel = new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(900, 560),
		BackgroundTransparency = 1,
	}, canvas)
	local scale = new("UIScale", {}, panel)

	-- soft light behind the logo (an oval that fades to the sides)
	local glow = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(450, 175),
		Size = UDim2.fromOffset(820, 250),
		BackgroundColor3 = Color3.fromRGB(200, 245, 255),
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
	}, panel)
	corner(glow)
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glow)

	local logo = new("ImageLabel", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(450, 175),
		Size = UDim2.fromOffset(860, 860 / LOGO_RATIO),
		BackgroundTransparency = 1,
		Image = LOGO,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
	}, panel)
	local logoScale = new("UIScale", { Scale = 0.6 }, logo)
	task.spawn(function()
		-- pop the logo in as soon as its picture arrives (don't wait in the game's preload queue)
		local t0 = os.clock()
		while not logo.IsLoaded and os.clock() - t0 < 2.5 and logo.Parent do task.wait() end
		if not logo.Parent then return end
		local pop = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(logo, TweenInfo.new(0.3), { ImageTransparency = 0 }):Play()
		TweenService:Create(logoScale, pop, { Scale = 1 }):Play()
	end)

	-- progress bar
	local track = new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(450, 400),
		Size = UDim2.fromOffset(620, 50),
		BackgroundColor3 = Color3.fromRGB(14, 40, 92),
		BorderSizePixel = 0,
	}, panel)
	corner(track)
	stroke(track, 4)
	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, track)
	corner(fill)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 232, 80)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 20)),
		}),
	}, fill)
	local shine = new("Frame", {
		Position = UDim2.new(0, 8, 0.14, 0),
		Size = UDim2.new(1, -16, 0.24, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
	}, fill)
	corner(shine)
	local percent = label(track, {
		Name = "Percent",
		Size = UDim2.fromScale(1, 0.78),
		Position = UDim2.fromScale(0, 0.11),
		Text = "0%",
		ZIndex = 3,
	})
	stroke(percent, 3)

	local heading = label(panel, {
		Name = "Heading",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(450, 335),
		Size = UDim2.fromOffset(620, 50),
		Text = "LOADING",
	})
	stroke(heading, 4)
	local dots = label(heading, {
		Name = "Dots",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.5, 102, 0, 0),
		Size = UDim2.fromOffset(60, 50),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	stroke(dots, 4)

	local status = label(panel, {
		Name = "RecoveryStatus",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(450, 462),
		Size = UDim2.fromOffset(620, 30),
		Text = "",
		TextColor3 = Color3.fromRGB(225, 245, 255),
	})
	stroke(status, 2.5)

	local retry = new("TextButton", {
		Name = "Retry",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(450, 500),
		Size = UDim2.fromOffset(170, 52),
		BackgroundColor3 = Color3.fromRGB(255, 196, 40),
		Font = FONT,
		Text = "RETRY",
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Visible = false,
		Active = false,
		Selectable = false,
		AutoButtonColor = true,
	}, panel)
	corner(retry, UDim.new(0.3, 0))
	stroke(retry, 4)
	new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0) }, retry)

	local tip = label(canvas, {
		Name = "Tip",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.new(0.8, 0, 0, 26),
		Text = TIPS[math.random(#TIPS)],
		TextColor3 = Color3.fromRGB(255, 255, 255),
		ZIndex = 4,
	})
	stroke(tip, 2.5)
	new("UITextSizeConstraint", { MaxTextSize = 26 }, tip)

	local function resize()
		local area = canvas.AbsoluteSize
		scale.Scale = math.clamp(math.min((area.X - 30) / 900, (area.Y - 70) / 560), 0.3, 1.4)
		panel.Position = UDim2.new(0.5, 0, 0.47, 0)
	end
	local resizeConnection = canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

	local target, shown = 0, 0
	local running = true
	local started = os.clock()
	local renderConnection
	local function cleanup()
		running = false
		if renderConnection then renderConnection:Disconnect() end
		resizeConnection:Disconnect()
	end

	local nextTip = 4
	renderConnection = RunService.RenderStepped:Connect(function(dt)
		shown += (target - shown) * (1 - math.exp(-dt * 7))
		percent.Text = string.format("%d%%", math.floor(shown * 100 + 0.0001))
		fill.Size = UDim2.fromScale(math.max(shown, 0.08), 1)
		fill.Visible = shown > 0.005
		local elapsed = os.clock() - started
		dots.Text = string.rep(".", math.floor(elapsed / 0.42) % 4)

		-- logo bobs on the water
		logo.Position = UDim2.fromOffset(450, 175 + math.sin(elapsed * 2.2) * 7)
		logo.Rotation = math.sin(elapsed * 1.6) * 1.6
		glow.BackgroundTransparency = 0.78 + math.sin(elapsed * 2) * 0.06

		for i, ray in ipairs(rays) do
			ray.BackgroundTransparency = 0.88 + math.sin(elapsed * 0.8 + i) * 0.05
		end
		for _, b in ipairs(bubbles) do
			b.y -= b.speed * dt
			if b.y < -0.08 then
				b.y = 1.1
				b.x = math.random()
			end
			b.gui.Position = UDim2.fromScale(b.x + math.sin(elapsed * 1.4 + b.wob) * 0.012, b.y)
			b.gui.Size = UDim2.fromScale(b.size, b.size)
		end
		for _, w in ipairs(waves) do
			local slide = (elapsed * 0.025 * w.dir) % (1 / 9)
			w.strip.Position = UDim2.fromScale(-0.1 + slide * 1.2 - 0.06, w.base + math.sin(elapsed * 1.3 + w.dir) * 0.008)
		end

		if elapsed > nextTip then
			nextTip = elapsed + 4
			tip.Text = TIPS[math.random(#TIPS)]
		end
	end)

	gui.Destroying:Connect(cleanup)
	gui.Parent = parent
	resize()

	local api = { Gui = gui, Panel = panel, Skip = retry }
	function api.Progress(fraction)
		if not running then return end
		target = math.max(target, math.clamp(fraction, 0, 1))
	end
	function api.Status(value)
		if not running then return end
		status.Text = value
	end
	function api.Button(text, enabled)
		if not running then return end
		local recovery = text == "RETRY" and enabled
		retry.Visible = recovery
		retry.Active = recovery
		retry.Selectable = recovery
		if recovery and game:GetService("UserInputService").GamepadEnabled then GuiService.SelectedObject = retry end
	end
	function api.Close()
		if not running then return end
		target = 1
		local deadline = os.clock() + 0.7
		repeat RunService.RenderStepped:Wait() until shown >= 0.998 or os.clock() >= deadline or not running
		if not running then return end
		percent.Text = "100%"
		fill.Size = UDim2.fromScale(1, 1)
		task.wait(0.15)
		if not running then return end
		cleanup()
		local info = TweenInfo.new(0.35)
		TweenService:Create(logoScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 1.15 }):Play()
		local last = TweenService:Create(canvas, info, { BackgroundTransparency = 1 })
		for _, d in ipairs(canvas:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				TweenService:Create(d, info, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
				TweenService:Create(d, info, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
			elseif d:IsA("Frame") then
				TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, info, { Transparency = 1 }):Play()
			end
		end
		last:Play()
		last.Completed:Wait()
		gui:Destroy()
	end
	return api
end

return M
