-- A force wall at the start of every sea zone the player cannot reach yet.
-- It says how much power is still missing and dissolves once the player is strong enough.
-- The walls are local: every player only sees their own locked zones.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Cfg = require(RS:WaitForChild("GameConfig"))
local Shared = RS:WaitForChild("Shared")
local okSfx, Sfx = pcall(require, Shared:WaitForChild("Sfx"))
local okFx, Fx = pcall(require, Shared:WaitForChild("FishFx"))

local plr = Players.LocalPlayer
local X0, X1 = 1420, 1580
local HEIGHT = 46
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(58, 38, 28)
local RED = Color3.fromRGB(255, 70, 80)
local GOLD = Color3.fromRGB(255, 214, 60)

local holder = Instance.new("Folder")
holder.Name = "ZoneWalls"
holder.Parent = workspace

local function zoneFolder(n)
	local world = workspace:WaitForChild("GameWorld")
	local zones = world:WaitForChild("Zones")
	for _, z in ipairs(zones:GetChildren()) do
		if tonumber(z.Name:match("^Zone(%d+)_")) == n then return z end
	end
	return nil
end

local function waterY(n)
	local f = zoneFolder(n)
	return f and tonumber(f:GetAttribute("WaterY")) or 0
end

local function power()
	return tonumber(plr:GetAttribute("Speed")) or 0
end

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function label(parent, text, size, pos, height, colour)
	local t = make("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, Text = text, TextScaled = true,
		TextColor3 = colour or Color3.new(1, 1, 1), Size = UDim2.new(size, 0, height, 0),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, pos, 0),
	}, parent)
	make("UIStroke", { Color = INK, Thickness = 6, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return t
end

local walls = {}

local function build(n)
	local top = Cfg.bounds(n)
	local need = Cfg.POWER_N[n] or math.huge
	local y0 = math.min(waterY(n - 1), waterY(n)) - 1
	local yTop = math.max(waterY(n - 1), waterY(n)) + HEIGHT
	local h = yTop - y0
	local cz = top + 0.5
	local m = make("Model", { Name = "Wall" .. n }, holder)

	local function part(name, size, cf, colour, mat, props)
		local p = make("Part", {
			Name = name, Size = size, CFrame = cf, Color = colour, Material = mat or Enum.Material.Plastic,
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			TopSurface = Enum.SurfaceType.Studs, BottomSurface = Enum.SurfaceType.Smooth,
		}, m)
		if props then for k, v in pairs(props) do p[k] = v end end
		return p
	end

	-- the glowing barrier
	local field = part("Field", Vector3.new(X1 - X0, h, 0.6), CFrame.new((X0 + X1) / 2, y0 + h / 2, cz), RED, Enum.Material.ForceField)
	field.Transparency = 0.1
	-- posts on both sides + a beam across the top
	for _, x in ipairs({ X0 + 2, X1 - 2 }) do
		part("Post", Vector3.new(5, h + 4, 5), CFrame.new(x, y0 + (h + 4) / 2, cz), Color3.fromRGB(70, 60, 80))
		part("Cap", Vector3.new(6.5, 2.5, 6.5), CFrame.new(x, y0 + h + 5, cz), RED, Enum.Material.Neon)
	end
	part("Beam", Vector3.new(X1 - X0, 2.5, 3), CFrame.new((X0 + X1) / 2, yTop + 1, cz), Color3.fromRGB(70, 60, 80))

	-- the sign facing the player (players look toward -Z, so the sign shows its Back face)
	local signH, signW = 18, 50
	local sign = part("Sign", Vector3.new(signW, signH, 1), CFrame.new(1500, waterY(n - 1) + 16 + signH / 2, cz + 1.5), Color3.fromRGB(40, 30, 50))
	sign.Material = Enum.Material.SmoothPlastic
	local gui = make("SurfaceGui", {
		Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 18,
		LightInfluence = 0, Brightness = 1.4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, sign)
	local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(35, 24, 48) }, gui)
	make("UIStroke", { Color = RED, Thickness = 14 }, bg)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(90, 40, 110), Color3.fromRGB(35, 20, 50)), Rotation = 90,
	}, bg)
	local name = (Cfg.NAMES and Cfg.NAMES[n]) or ("Zone " .. n)
	label(bg, ("🔒 ZONE %d: %s"):format(n, string.upper(name)), 0.92, 0.05, 0.2)
	label(bg, "NEED " .. Cfg.fmtShort(need) .. " POWER", 0.92, 0.27, 0.27, GOLD)
	local barBack = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.86, 0.15),
		BackgroundColor3 = Color3.fromRGB(20, 14, 26),
	}, bg)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, barBack)
	make("UIStroke", { Color = INK, Thickness = 6 }, barBack)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 235, 90) }, barBack)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(150, 255, 110), Color3.fromRGB(60, 200, 70)), Rotation = 90 }, fill)
	local pct = label(barBack, "0%", 0.5, 0.05, 0.9)
	pct.TextStrokeTransparency = 1
	local more = label(bg, "", 0.92, 0.79, 0.17, Color3.fromRGB(255, 150, 150))

	local w = { n = n, need = need, model = m, field = field, sign = sign, gui = gui, fill = fill, pct = pct, more = more }
	walls[n] = w
	return w
end

local function refresh(w, p)
	-- linear: the bar shows exactly how much of the requirement you already have (46 / 270 = 17%)
	local k = math.clamp(p / math.max(w.need, 1), 0, 1)
	if p >= w.need then k = 1 end
	w.fill.Size = UDim2.fromScale(math.max(0.04, k), 1)
	w.pct.Text = ("%s / %s"):format(Cfg.fmtShort(p), Cfg.fmtShort(w.need))
	w.more.Text = ("%s MORE POWER!"):format(Cfg.fmtShort(math.max(0, w.need - p)))
end

local function dissolve(w)
	walls[w.n] = nil
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, p in ipairs(w.model:GetDescendants()) do
		if p:IsA("BasePart") then TweenService:Create(p, info, { Transparency = 1 }):Play() end
	end
	local sg = w.sign:FindFirstChildOfClass("SurfaceGui")
	if sg then sg.Enabled = false end
	if okFx then pcall(Fx.message, ("ZONE %d UNLOCKED!"):format(w.n), Color3.fromRGB(120, 255, 120), 2.2) end
	if okSfx then pcall(Sfx.play, "rare") end
	task.delay(1, function() w.model:Destroy() end)
end

local function update(animate)
	local p = power()
	for n = 2, Cfg.ZONES do
		local need = Cfg.POWER_N[n] or math.huge
		local w = walls[n]
		if p >= need then
			if w then
				if animate then dissolve(w) else w.model:Destroy() walls[n] = nil end
			end
		else
			w = w or build(n)
			refresh(w, p)
		end
	end
end

-- wait for the world and the saved power to arrive before drawing anything
workspace:WaitForChild("GameWorld"):WaitForChild("Zones")
local t0 = os.clock()
while plr:GetAttribute("Speed") == nil and os.clock() - t0 < 30 do task.wait(0.2) end
update(false)
plr:GetAttributeChangedSignal("Speed"):Connect(function() update(true) end)

-- gentle shimmer on the nearest locked wall
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local camP = cam and cam.CFrame.Position or Vector3.zero
	for _, w in pairs(walls) do
		w.field.Transparency = 0.15 + 0.1 * math.sin(t * 2 + w.n)
		-- the sign is for reading from afar; up close (while fishing next to it) it would cover the screen
		local near = (w.sign.Position - camP).Magnitude < 80
		w.gui.Enabled = not near
		w.sign.Transparency = near and 1 or 0
	end
end)
