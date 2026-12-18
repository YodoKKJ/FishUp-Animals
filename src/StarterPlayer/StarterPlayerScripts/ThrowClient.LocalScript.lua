local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local plr = Players.LocalPlayer
local Cfg = require(RS:WaitForChild("GameConfig"))
local FISH_CFG = require(RS:WaitForChild("FishingConfig"))
local T = require(RS:WaitForChild("ThrowConfig"))
local Paint = require(RS:WaitForChild("AnimalPaint"))
local Mutations = require(RS:WaitForChild("MutationConfig"))
local PoseTrack = require(RS:WaitForChild("Shared"):WaitForChild("PoseTrack"))
local Sfx = require(RS:WaitForChild("Shared"):WaitForChild("Sfx"))
local FishRig = require(RS:WaitForChild("Shared"):WaitForChild("FishRig"))
local remote = RS:WaitForChild("Remotes"):WaitForChild("Throw")
local baitModels = RS:WaitForChild("BaitModels")
local Baits = require(RS:WaitForChild("FoodConfig"))

local aiming = false
local barReady = false
local busy = false
local doneFlag = false

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local playerGui = plr:WaitForChild("PlayerGui")

local chanceGui = playerGui:WaitForChild("ThrowChance")
local pill = chanceGui:WaitForChild("Pill")
local chanceText = pill:WaitForChild("ChanceText")
local chanceScale = pill:WaitForChild("UIScale")

local function chanceString(n)
	return "1 in " .. Cfg.fmtShort(n)
end

local CHANCE_COLOURS = {
	{ 100000, Color3.fromRGB(255, 80, 120) },
	{ 10000, Color3.fromRGB(255, 210, 60) },
	{ 1000, Color3.fromRGB(205, 125, 255) },
	{ 100, Color3.fromRGB(90, 195, 255) },
}
local function chanceColour(n)
	for _, c in ipairs(CHANCE_COLOURS) do
		if n >= c[1] then return c[2] end
	end
	return Color3.fromRGB(255, 255, 255)
end

local PILL_SHOWN = UDim2.new(0.5, 0, T.CINE_BAR, 8)
local PILL_HIDDEN = UDim2.new(0.5, 0, 0, -170)
local countConn

local function showChance(n)
	n = math.max(2, n)
	chanceText.Text = chanceString(2)
	chanceText.TextColor3 = chanceColour(2)
	pill.Position = PILL_HIDDEN
	chanceScale.Scale = 0.6
	chanceGui.Enabled = true
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(pill, info, { Position = PILL_SHOWN }):Play()
	TweenService:Create(chanceScale, info, { Scale = 1 }):Play()
	if countConn then countConn:Disconnect() end
	local t0 = os.clock() + 0.35
	local lo, hi = math.log(2), math.log(n)
	countConn = RunService.RenderStepped:Connect(function()
		local x = math.clamp((os.clock() - t0) / T.CHANCE_COUNT_TIME, 0, 1)
		local e = 1 - (1 - x) ^ 3
		local shown = math.floor(math.exp(lo + (hi - lo) * e) + 0.5)
		chanceText.Text = chanceString(shown)
		chanceText.TextColor3 = chanceColour(shown)
		if x >= 1 then
			countConn:Disconnect()
			countConn = nil
			chanceText.Text = chanceString(n)
			chanceText.TextColor3 = chanceColour(n)
			chanceScale.Scale = 1.25
			TweenService:Create(chanceScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
end

local function hideChance()
	if countConn then
		countConn:Disconnect()
		countConn = nil
	end
	if not chanceGui.Enabled then return end
	local tween = TweenService:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = PILL_HIDDEN })
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then chanceGui.Enabled = false end
	end)
	tween:Play()
end





local cineGui = playerGui:WaitForChild("ThrowCinematic")
local BAR = T.CINE_BAR
local topBar, bottomBar = cineGui:WaitForChild("TopBar"), cineGui:WaitForChild("BottomBar")

local OUR_GUIS = { ThrowChance = true, ThrowCinematic = true, ThrowFade = true, ThrowResult = true, TouchGui = true, ScopeBlink = true, SniperScope = true, FishingHud = true, TutorialUI = true }
local touchHidden = false
local touchKept = {}
local function hideTouch(on, keepJump)
	local tg = playerGui:FindFirstChild("TouchGui")
	if on then
		if keepJump then
			local frame = tg and tg.Enabled and tg:FindFirstChild("TouchControlFrame")
			for _, c in ipairs(frame and frame:GetChildren() or {}) do
				if c:IsA("GuiObject") and c.Visible and c.Name ~= "JumpButton" then
					c.Visible = false
					table.insert(touchKept, c)
				end
			end
		elseif tg and tg.Enabled then
			tg.Enabled = false
			touchHidden = true
		end
	else
		for _, c in ipairs(touchKept) do
			if c.Parent then c.Visible = true end
		end
		table.clear(touchKept)
		if touchHidden then
			touchHidden = false
			if tg then tg.Enabled = true end
		end
	end
end
local hiddenGuis, hiddenCore

local function hideHud(on)
	if on and not hiddenGuis then
		hiddenGuis, hiddenCore = {}, {}
		for _, g in ipairs(playerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and not OUR_GUIS[g.Name] then
				g.Enabled = false
				table.insert(hiddenGuis, g)
			end
		end
		for _, t in ipairs({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health }) do
			local ok, enabled = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, t)
			if ok and enabled then
				table.insert(hiddenCore, t)
				pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, false)
			end
		end
	elseif not on and hiddenGuis then
		for _, g in ipairs(hiddenGuis) do
			if g.Parent then g.Enabled = true end
		end
		for _, t in ipairs(hiddenCore) do pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, true) end
		hiddenGuis, hiddenCore = nil, nil
	end
end

local fadeGui = playerGui:WaitForChild("ThrowFade")
local fadeFrame = fadeGui:WaitForChild("Fade")

local function fade(dark)
	local info = TweenInfo.new(T.FADE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(fadeFrame, info, { BackgroundTransparency = dark and 0 or 1 }):Play()
end


local resultGui = playerGui:WaitForChild("ThrowResult")
local resultName = resultGui:WaitForChild("Name")
local resultIncome = resultGui:WaitForChild("Income")
local resultHint = resultGui:WaitForChild("Hint")
local resultMutation = resultGui:WaitForChild("Mutation")
local MutationText = require(RS:WaitForChild("MutationText"))
local RESULT = require(RS:WaitForChild("Shared"):WaitForChild("Config")).ThrowResult or {}

local revealToken = 0

local function showResult(data, colour, onFrame)
	local mut = data.mutation and Mutations.byId(data.mutation)
	local fullName = tostring(data.species or "Animal"):upper()
	local letters = {}
	local hidden = {}
	for _, code in utf8.codes(fullName) do
		local ch = utf8.char(code)
		table.insert(letters, ch)
		if ch ~= " " then table.insert(hidden, #letters) end
	end
	local open = {}
	local function maskedName()
		local out = table.create(#letters)
		for i, ch in ipairs(letters) do
			out[i] = (ch == " " or open[i]) and ch or "_"
		end
		return table.concat(out)
	end
	resultName.Text = maskedName()
	resultName.TextColor3 = colour
	resultMutation.Text = mut and (mut.name or data.mutation):upper() or ""
	MutationText.style(resultMutation, mut and data.mutation or nil)
	local income = Cfg.petIncome(data.zone, data.size, data.tier, Mutations.luckOf(data.mutation))
	resultIncome.Text = Cfg.fmtMoney(income) .. "/s"
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local pad = string.find(UserInputService:GetLastInputType().Name, "Gamepad") ~= nil
	if pad then
		resultHint.Text = RESULT.Pad or "Continue"
	else
		resultHint.Text = touch and (RESULT.Tap or "Tap to continue") or (RESULT.Click or "Click to continue")
	end
	for _, l in ipairs({ resultMutation, resultName, resultIncome, resultHint }) do
		l.TextTransparency = 1
		l.UIStroke.Transparency = 1
		l.Pop.Scale = 0.6
	end
	resultGui.Enabled = true
	local function popIn(l, delay)
		task.delay(delay, function()
			TweenService:Create(l.Pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
			TweenService:Create(l.UIStroke, TweenInfo.new(0.2), { Transparency = 0 }):Play()
		end)
	end
	popIn(resultMutation, 0)
	popIn(resultName, 0.05)
	revealToken += 1
	local myReveal = revealToken
	task.spawn(function()
		task.wait(RESULT.RevealDelay or 0.3)
		for i = #hidden, 2, -1 do
			local j = math.random(1, i)
			hidden[i], hidden[j] = hidden[j], hidden[i]
		end
		local step = math.clamp((RESULT.RevealTime or 2.5) / math.max(#hidden, 1), 0.03, 0.8)
		for _, index in ipairs(hidden) do
			if revealToken ~= myReveal then return end
			open[index] = true
			resultName.Text = maskedName()
			resultName.Pop.Scale = 1.08
			TweenService:Create(resultName.Pop, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			task.wait(step)
		end
		if revealToken ~= myReveal then return end
		resultName.Text = fullName
		popIn(resultIncome, 0)
		popIn(resultHint, 0.3)
	end)
	local clicked = false
	local t0 = os.clock()
	local ContextActionService = game:GetService("ContextActionService")
	ContextActionService:BindActionAtPriority("ThrowResultHold", function()
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 50,
	Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward,
	Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
	local conn = UserInputService.InputBegan:Connect(function(input)
		if os.clock() - t0 < (RESULT.MinWait or 0.6) then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return then
			clicked = true
		end
	end)
	while not clicked and os.clock() - t0 < (RESULT.MaxWait or 30) do
		local dt = RunService.RenderStepped:Wait()
		local el = os.clock() - t0
		if el > 0.85 then
			resultHint.TextTransparency = 0.3 * (0.5 + 0.5 * math.sin(el * 4))
		end
		if onFrame then onFrame(dt) end
	end
	conn:Disconnect()
	ContextActionService:UnbindAction("ThrowResultHold")
	resultGui.Enabled = false
end


local GLOW_COLOURS = {
	Golden = Color3.fromRGB(255, 200, 40), Diamond = Color3.fromRGB(80, 230, 255),
	Frozen = Color3.fromRGB(170, 225, 255), Lava = Color3.fromRGB(255, 100, 25),
	Neon = Color3.fromRGB(70, 255, 225), Shadow = Color3.fromRGB(150, 70, 235),
	Galaxy = Color3.fromRGB(130, 90, 255), Rainbow = Color3.fromRGB(255, 120, 220),
}

local function mutationColour(mutation, fallback)
	local def = mutation and Mutations.byId(mutation)
	if not def then return fallback end
	return GLOW_COLOURS[mutation] or def.glow or def.light or fallback
end

local glowGui = playerGui:WaitForChild("ThrowGlow")
local glowImage = glowGui:WaitForChild("Vignette")
local dimFrame = glowGui:WaitForChild("Dim")

local glowConn
local function stopGlow()
	if glowConn then
		glowConn:Disconnect()
		glowConn = nil
	end
	glowGui.Enabled = false
	dimFrame.BackgroundTransparency = 1
end

local function mutationGlow(mutation)
	stopGlow()
	local def = mutation and Mutations.byId(mutation)
	if not def then return end
	local colour = mutationColour(mutation, Color3.new(1, 1, 1))
	local t0 = os.clock()
	glowGui.Enabled = true
	glowConn = RunService.RenderStepped:Connect(function()
		local el = os.clock() - t0
		local fadeIn = math.min(1, el / 0.4)
		local pulse = 0.5 + 0.5 * math.sin(el * 4)
		glowImage.ImageTransparency = 1 - fadeIn * (0.5 + 0.25 * pulse)
		glowImage.ImageColor3 = def.rainbow and Color3.fromHSV((el * 0.35) % 1, 0.7, 1) or colour
		local topK, botK = topBar.Size.Y.Scale, bottomBar.Size.Y.Scale
		glowImage.Position = UDim2.fromScale(0, topK)
		glowImage.Size = UDim2.fromScale(1, math.max(0, 1 - topK - botK))
	end)
end

local flash = fadeGui:WaitForChild("Flash")

local function flashScreen(colour)
	flash.BackgroundColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.55)
	flash.BackgroundTransparency = 0.05
	TweenService:Create(flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

local cineOn = false
local function cinematic(on, barsOnly, t)
	if barsOnly then
		local ti = TweenInfo.new(t or 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, f in ipairs({ topBar, bottomBar }) do
			TweenService:Create(f, ti, { Size = UDim2.fromScale(1, on and BAR or 0) }):Play()
		end
		return
	end
	if cineOn == on then return end
	cineOn = on
	if on then
		if _G.ClosePanels then pcall(_G.ClosePanels) end
		local bus = RS.Remotes:FindFirstChild("OpenPanel")
		if bus then bus:Fire("ThrowScene") end
	end
	hideHud(on)
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, f in ipairs({ topBar, bottomBar }) do
		TweenService:Create(f, info, { Size = UDim2.fromScale(1, on and BAR or 0) }):Play()
	end
end


local function pose(name, cf, kids)
	local p = Instance.new("Pose")
	p.Name = name
	p.CFrame = cf
	p.EasingStyle = Enum.PoseEasingStyle.Cubic
	p.EasingDirection = Enum.PoseEasingDirection.InOut
	for _, kid in ipairs(kids or {}) do p:AddSubPose(kid) end
	return p
end

local function frame(time, arm, twist, lean, elbow, left)
	local k = Instance.new("Keyframe")
	k.Time = time
	k:AddPose(pose("HumanoidRootPart", CFrame.identity, {
		pose("LowerTorso", CFrame.identity, {
			pose("UpperTorso", CFrame.Angles(math.rad(lean), math.rad(twist), 0), {
				pose("RightUpperArm", CFrame.Angles(math.rad(arm), 0, 0), {
					pose("RightLowerArm", CFrame.Angles(math.rad(elbow), 0, 0)),
				}),
				pose("LeftUpperArm", CFrame.Angles(math.rad(left), 0, 0)),
			}),
		}),
	}))
	return k
end

local Rods = require(RS:WaitForChild("RodConfig"))
local rodModels = RS:WaitForChild("RodModels")
local heldRod, rodGripRel, rodTip, rodTrack, drawTrack
local rodBendParts, rodBendRel, rodAxisLen, lastRodPitch
local rodBendCFs = {} -- reused every frame (no per-frame table)
local rodLeftLocal -- set once the rod frame below is known (gate for the two-handed pose)
local rodGripLocal, rodAlong, rodUpLocal, rodFrameLocalInv
local designRod -- the rod as the two-handed pose holds it this frame (world); nil = follow the hand
local puff
local drawStart = 0
local standing = false
-- draw from the back: the hand grabs the SAME rod that sits on the back (no pop-in), lifts it
-- over the head and whips it forward into the fishing grip
local DRAW_TIME = 1.3
local GRAB_AT = 0.36 -- the hand reaches the rod on the back
local WHIP_AT = 0.82 -- the rod snaps forward (rod kick + camera shake)
local BLEND_END = 0.9 -- from the grab until here the rod turns from "as grabbed" into the grip
-- must match BackGunClient so the drawn rod starts exactly where the back rod was
local BACK_TILT, BACK_GAP, BACK_DOWN = math.rad(38), 0.05, -0.15
local backRel, backAngle, backDepth = CFrame.identity, BACK_TILT, 0.5
local grabOffset -- rod pivot relative to the grip frame at the moment of the grab
local whipped = false
local MAX_SWING_RATE = 180 -- deg/s fed into the bend spring (keeps the rod from folding)

-- ===== fisherman poses =====
-- each pose: torso {lean, twist, roll}, right upper/lower arm, left upper/lower arm (degrees, X = raise forward)
local function fishFrame(time, P, ease)
	local function r(v) v = v or {} return CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0)) end
	local function ps(name, cf, kids)
		local p = pose(name, cf, kids)
		if ease then p.EasingStyle = ease end
		return p
	end
	local k = Instance.new("Keyframe")
	k.Time = time
	local lower = {
		ps("UpperTorso", r(P.t), {
			ps("Head", r(P.h)),
			ps("RightUpperArm", r(P.ru), { ps("RightLowerArm", r(P.rl), { ps("RightHand", r(P.rh)) }) }),
			ps("LeftUpperArm", r(P.lu), { ps("LeftLowerArm", r(P.ll)) }),
		}),
	}
	if P.rul then
		-- planted stance: the legs are part of the pose (no idle/walk leg swing underneath)
		table.insert(lower, ps("RightUpperLeg", r(P.rul), { ps("RightLowerLeg", r(P.rll), { ps("RightFoot", r(P.rf)) }) }))
		table.insert(lower, ps("LeftUpperLeg", r(P.lul), { ps("LeftLowerLeg", r(P.lll), { ps("LeftFoot", r(P.lf)) }) }))
	end
	k:AddPose(ps("HumanoidRootPart", CFrame.identity, { ps("LowerTorso", CFrame.identity, lower) }))
	return k
end
local FP = {
	rest = { t = { 0, 0, 0 }, ru = { 0 }, rl = { 0 }, lu = { 0 }, ll = { 0 } },
	hold = { t = { 2, -4, 0 }, h = { -4, 0, 0 }, ru = { 22, 0, 8 }, rl = { 78, 0, 0 }, rh = { -10, 0, 0 }, lu = { 30, 0, -12 }, ll = { 62, 0, 0 } },
	hold2 = { t = { 3, -5, 0 }, h = { -5, 0, 0 }, ru = { 24, 0, 8 }, rl = { 82, 0, 0 }, rh = { -12, 0, 0 }, lu = { 32, 0, -12 }, ll = { 66, 0, 0 } },
	wind = { t = { -10, 28, 0 }, h = { 6, -18, 0 }, ru = { 165, 0, -10 }, rl = { 25, 0, 0 }, rh = { 10, 0, 0 }, lu = { 80, 0, -20 }, ll = { 40, 0, 0 } },
	wind2 = { t = { -12, 30, 0 }, h = { 6, -18, 0 }, ru = { 170, 0, -10 }, rl = { 28, 0, 0 }, rh = { 12, 0, 0 }, lu = { 82, 0, -20 }, ll = { 42, 0, 0 } },
	cast = { t = { -10, 12, 0 }, h = { -8, 10, 0 }, ru = { 72, 0, 4 }, rl = { 12, 0, 0 }, rh = { -15, 0, 0 }, lu = { 45, 0, -8 }, ll = { 30, 0, 0 } },
	reach = { t = { 4, -22, 0 }, h = { 4, -25, 0 }, ru = { 195, 0, -28 }, rl = { 95, 0, 0 }, rh = { 0, 0, 0 }, lu = { 10, 0, -6 }, ll = { 20, 0, 0 } },
	grab = { t = { 6, -26, 0 }, h = { 6, -30, 0 }, ru = { 205, 0, -30 }, rl = { 100, 0, 0 }, rh = { 10, 0, 0 }, lu = { 12, 0, -6 }, ll = { 22, 0, 0 } },
	over = { t = { -4, 8, 0 }, h = { -6, 6, 0 }, ru = { 160, 0, -6 }, rl = { 30, 0, 0 }, rh = { -10, 0, 0 }, lu = { 60, 0, -14 }, ll = { 40, 0, 0 } },
	settle = { t = { 4, -6, 0 }, h = { -6, 0, 0 }, ru = { 14, 0, 8 }, rl = { 70, 0, 0 }, rh = { -14, 0, 0 }, lu = { 34, 0, -12 }, ll = { 70, 0, 0 } },
	antic = { t = { 6, 10, 0 }, h = { 8, 8, 0 }, ru = { -16, 0, 10 }, rl = { 22, 0, 0 }, rh = { 0, 0, 0 }, lu = { -8, 0, -6 }, ll = { 12, 0, 0 } },
	pullUp = { t = { -8, -10, 0 }, h = { -14, -8, 0 }, ru = { 178, 0, -8 }, rl = { 14, 0, 0 }, rh = { -6, 0, 0 }, lu = { 42, 0, -14 }, ll = { 32, 0, 0 } },
	whip = { t = { 8, 12, 0 }, h = { -4, 8, 0 }, ru = { 96, 0, 6 }, rl = { 20, 0, 0 }, rh = { -20, 0, 0 }, lu = { 70, 0, -16 }, ll = { 56, 0, 0 } },
	pull = { t = { -16, 6, 0 }, h = { 8, 0, 0 }, ru = { 105, 0, 12 }, rl = { 68, 0, 0 }, rh = { 5, 0, 0 }, lu = { 95, 0, -25 }, ll = { 70, 0, 0 } },
	pull2 = { t = { -20, 10, 0 }, h = { 10, 0, 0 }, ru = { 118, 0, 14 }, rl = { 60, 0, 0 }, rh = { 8, 0, 0 }, lu = { 100, 0, -25 }, ll = { 66, 0, 0 } },
	-- fisherman stance: both hands on the rod (the left hand is placed on the rod by IK every frame),
	-- left foot a little forward, soft knees, the upper body breathing/swaying slowly
	stanceA = { t = { 3, -6, 1.6 }, h = { -5, 5, 0 }, ru = { 22, 0, 8 }, rl = { 78, 0, 0 }, rh = { -10, 0, 0 }, lu = { 34, 0, -12 }, ll = { 64, 0, 0 },
		rul = { 6, -6, 0 }, rll = { -10, 0, 0 }, rf = { 4, 0, 0 }, lul = { 16, 8, 0 }, lll = { -12, 0, 0 }, lf = { -4, 0, 0 } },
	stanceB = { t = { 5, -3, -1.6 }, h = { -7, 2, 0 }, ru = { 26, 0, 8 }, rl = { 83, 0, 0 }, rh = { -13, 0, 0 }, lu = { 36, 0, -12 }, ll = { 66, 0, 0 },
		rul = { 6, -6, 0 }, rll = { -10, 0, 0 }, rf = { 4, 0, 0 }, lul = { 16, 8, 0 }, lll = { -12, 0, 0 }, lf = { -4, 0, 0 } },
}
local function fishClip(loop, keys)
	local seq = Instance.new("KeyframeSequence")
	seq.Loop = loop
	seq.Priority = Enum.AnimationPriority.Action
	for _, k in ipairs(keys) do seq:AddKeyframe(fishFrame(k[1], FP[k[2]], k[3])) end
	return PoseTrack.compile(seq)
end
local FISH_CLIPS = {
	hold = fishClip(true, { { 0, "hold" }, { 1.2, "hold2" }, { 2.4, "hold" } }),
	wind = fishClip(true, { { 0, "wind" }, { 0.18, "wind2" }, { 0.36, "wind" } }),
	cast = fishClip(false, { { 0, "wind2" }, { 0.13, "cast" }, { 0.6, "cast" } }),
	pull = fishClip(true, { { 0, "pull" }, { 0.09, "pull2", Enum.PoseEasingStyle.Linear }, { 0.18, "pull" } }),
}
local aimSwing = FISH_CLIPS.hold

-- smooth clip: a Hermite spline runs through every pose (no stop and no kink at the keys),
-- baked once at load into dense keyframes, so per frame it costs the same as any clip
local POSE_KEYS = { "t", "h", "ru", "rl", "rh", "lu", "ll", "rul", "rll", "rf", "lul", "lll", "lf" }
local LEG_KEY = { rul = true, rll = true, rf = true, lul = true, lll = true, lf = true }
local function smoothClip(keys, fps, opts)
	opts = opts or {}
	local n = #keys
	local T, V, Tg = {}, {}, {}
	for i, k in ipairs(keys) do
		T[i] = k[1]
		local P, flat = FP[k[2]], {}
		for j, name in ipairs(POSE_KEYS) do
			local v = P[name] or {}
			for c = 1, 3 do flat[(j - 1) * 3 + c] = v[c] or 0 end
		end
		V[i] = flat
	end
	for i = 1, n do
		local m = {}
		for c = 1, #V[i] do
			m[c] = (i == 1 or i == n) and 0 or (V[i + 1][c] - V[i - 1][c]) / (T[i + 1] - T[i - 1])
		end
		Tg[i] = m
	end
	local seq = Instance.new("KeyframeSequence")
	seq.Loop = opts.loop == true
	seq.Priority = Enum.AnimationPriority.Action
	local step, total = 1 / (fps or 40), T[n]
	local t, seg = 0, 1
	while true do
		while seg < n - 1 and t > T[seg + 1] do seg += 1 end
		local h = T[seg + 1] - T[seg]
		local s = math.clamp((t - T[seg]) / h, 0, 1)
		local s2, s3 = s * s, s * s * s
		local h00, h10, h01, h11 = 2 * s3 - 3 * s2 + 1, s3 - 2 * s2 + s, -2 * s3 + 3 * s2, s3 - s2
		local a, b, ma, mb = V[seg], V[seg + 1], Tg[seg], Tg[seg + 1]
		local P = {}
		for j, name in ipairs(POSE_KEYS) do
			if opts.legs or not LEG_KEY[name] then
				local o = (j - 1) * 3
				local v = {}
				for c = 1, 3 do
					local i = o + c
					v[c] = h00 * a[i] + h10 * h * ma[i] + h01 * b[i] + h11 * h * mb[i]
				end
				P[name] = v
			end
		end
		-- Linear between the baked samples: the curve itself is smooth, so no ease (an eased key
		-- would stop the joint at every sample = micro stutter)
		seq:AddKeyframe(fishFrame(t, P, Enum.PoseEasingStyle.Linear))
		if t >= total then break end
		t = math.min(t + step, total)
	end
	local clip = PoseTrack.compile(seq)
	seq:Destroy()
	return clip
end

-- idle at the rail: slow breathing sway between two stances (3 s loop, seamless)
FISH_CLIPS.hold = smoothClip({ { 0, "stanceA" }, { 1.5, "stanceB" }, { 3.0, "stanceA" } }, 30, { loop = true, legs = true })
aimSwing = FISH_CLIPS.hold

local drawRod = smoothClip({
	{ 0, "rest" }, { 0.14, "antic" }, { GRAB_AT - 0.05, "reach" }, { GRAB_AT + 0.06, "grab" },
	{ 0.62, "pullUp" }, { WHIP_AT, "whip" }, { 1.0, "settle" },
	{ DRAW_TIME, "hold" }, { DRAW_TIME + 0.4, "hold" },
})
-- put away: lift the rod over the shoulder, slide it into the back slot, let go, arm swings down
local SHEATH_TIME = 0.8
local SHEATH_LIFT = 0.1 -- the rod stays in the grip this long before it starts heading for the back
local SHEATH_RELEASE = 0.46 -- the rod sits exactly on the back slot (hand lets go)
local sheathRod = smoothClip({
	{ 0, "hold" }, { 0.2, "over" }, { 0.36, "reach" }, { SHEATH_RELEASE, "grab" },
	{ 0.64, "antic" }, { SHEATH_TIME, "rest" },
})
local sheathing, sheathStart, sheathTrack, sheathed = false, 0, nil, false
local sheathBend0 = 0 -- the rod's bend (deg) when the put-away starts; faded out, never re-driven
local BEND_IN = 0.4 -- after the draw the fishing bend fades in over this long (no pop)

local function dropRod()
	if rodTrack then rodTrack:Stop(0.15) rodTrack = nil end
	fishPoseNow = nil
	plr:SetAttribute("RodInHand", nil)
	rodBendParts, rodBendRel = nil, nil
	if drawTrack then drawTrack:Stop(0.1) drawTrack = nil end
	if sheathTrack then sheathTrack:Stop(0.12) sheathTrack = nil end
	sheathing = false
	if heldRod then heldRod:Destroy() heldRod = nil end
	rodTip = nil
end

local function holdRod()
	if heldRod and heldRod.Parent then return heldRod end
	local def = Rods.byId(plr:GetAttribute("Rod") or "") or Rods.byId(Rods.DEFAULT)
	local src = def and rodModels:FindFirstChild(def.model)
	local h = src and src:FindFirstChild("Handle")
	if not h then return nil end
	local m = src:Clone()
	m:ScaleTo(m:GetScale() * (src:GetAttribute("HoldScale") or 0.6))
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
	end
	h = m.Handle
	local grip = CFrame.fromMatrix(h.Position + h.CFrame.UpVector * 0.2, h.CFrame.RightVector, h.CFrame.UpVector)
	rodGripRel = grip:Inverse() * m:GetPivot()
	do
		-- same placement math as BackGunClient, so frame 1 of the draw = the rod on the back
		local box, size = m:GetBoundingBox()
		backRel = box:Inverse() * m:GetPivot()
		backDepth = size.Z / 2
		local tipPart = m:FindFirstChild("Tip")
		local flip = tipPart and box:PointToObjectSpace(tipPart.Position).X < 0
		-- handle up at the right shoulder (same as BackGunClient): the hand draws it by the handle
		backAngle = (flip and (BACK_TILT + math.pi) or BACK_TILT) + math.pi
	end
	local tip = m:FindFirstChild("Tip")
	if tip then
		local a = Instance.new("Attachment")
		a.Name = "TipAtt"
		a.Position = Vector3.new(0, tip.Size.Y / 2, 0)
		a.Parent = tip
		rodTip = a
	end
	do
		local piv = m:GetPivot()
		local tipPart = m:FindFirstChild("Tip")
		local tipRel = tipPart and piv:PointToObjectSpace(tipPart.Position) or Vector3.new(4, 2, 0)
		rodAxisLen = math.max(tipRel.Magnitude, 0.5)
		local axisDir = tipRel.Unit
		do
			-- rod frame for the two-handed pose (pivot space): grip point, axis toward the tip, and an
			-- "up" that keeps the reel hanging under the rod
			local gp = rodGripRel:Inverse().Position
			local along = (tipRel - gp).Unit
			-- the model's own "up" (the bend below tips the rod down around the model Z axis)
			local ref = math.abs(along.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis
			local up = (ref - along * ref:Dot(along)).Unit
			rodGripLocal, rodAlong, rodUpLocal = gp, along, up
			rodLeftLocal = gp
			rodFrameLocalInv = CFrame.lookAt(gp, gp + along, up):Inverse()
		end
		rodBendParts, rodBendRel = {}, {}
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(rodBendParts, p)
				local rel = piv:ToObjectSpace(p.CFrame)
				local along = math.clamp(rel.Position:Dot(axisDir) / rodAxisLen, 0, 1.05)
				table.insert(rodBendRel, { rel = rel, w = along ^ (1.4) })
			end
		end
		rodBendCFs = table.create(#rodBendParts)
		lastRodPitch = nil
		FishRig.resetRod()
		-- the drawn rod starts straight and still (the spring is not driven during the draw)
		if FishRig.rod then FishRig.rod.bend, FishRig.rod.vel, FishRig.rod.kick = 0, 0, 0 end
	end
	m.Name = "HeldRod"
	m.Parent = workspace
	heldRod = m
	grabOffset = nil
	whipped = false
	drawStart = os.clock()
	-- hide the back rod right away: this held rod takes its exact place until the hand grabs it
	plr:SetAttribute("RodInHand", true)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.RigType == Enum.HumanoidRigType.R15 then
		drawTrack = PoseTrack.play(ch, drawRod, { fadeIn = 0.08 })
	end
	return m
end

local fishPoseNow
local function startAimSwing()
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
	local want = plr:GetAttribute("FishPose")
	if not FISH_CLIPS[want] then want = "hold" end
	if rodTrack and not rodTrack.IsPlaying then rodTrack = nil end
	if rodTrack and want == fishPoseNow then return end
	if rodTrack then rodTrack:Stop(0.12) end
	fishPoseNow = want
	local clip = FISH_CLIPS[want]
	rodTrack = PoseTrack.play(ch, clip, { fadeIn = want == "cast" and 0.03 or 0.15, looped = clip.looped })
end

local function startSheath()
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local ok = hum and hum.Health > 0 and hum.RigType == Enum.HumanoidRigType.R15
		and heldRod and heldRod.Parent and not heldRod:GetAttribute("Tossing")
		and os.clock() - drawStart >= GRAB_AT + 0.05 -- still on the back: nothing to put away
	if not ok then
		dropRod()
		return
	end
	sheathing, sheathStart, sheathed = true, os.clock(), false
	whipped = true
	-- keep only the bend it already has and fade it out: the swing never bends (breaks) the rod
	sheathBend0 = (FishRig.rod and FishRig.rod.bend or 0) * math.clamp((os.clock() - drawStart - DRAW_TIME) / BEND_IN, 0, 1)
	if rodTrack then rodTrack:Stop(0.1) rodTrack = nil end
	fishPoseNow = nil
	if drawTrack then drawTrack:Stop(0.1) drawTrack = nil end
	sheathTrack = PoseTrack.play(ch, sheathRod, { fadeIn = 0.1 })
end

local function backSlot(torso)
	return torso.CFrame * CFrame.new(0, BACK_DOWN, torso.Size.Z / 2 + backDepth + BACK_GAP) * CFrame.Angles(0, 0, backAngle) * backRel
end

-- ===== two-handed grip: the left hand is put ON the rod every frame (two-bone IK) =====
-- runs right after the clips and the effort layers have written this frame's joints, so the left
-- hand follows the rod through the idle sway, the charge, the cast swing and the fight.
-- Pure CFrame math on cached joints; nothing is created per frame.
local ikW = 0
local ikRig
local function fromTo(a, b)
	local c = a:Cross(b)
	local s = c.Magnitude
	if s < 1e-6 then return CFrame.identity end
	return CFrame.fromAxisAngle(c / s, math.atan2(s, a:Dot(b)))
end
-- a joint is a Motor6D (C0/C1) or, on the newer avatar rigs, an AnimationConstraint (Attachment0/1):
-- in both, child = parent * J0 * Transform * J1:Inverse()
local isMotor = setmetatable({}, { __mode = "k" })
local function J0(m) if isMotor[m] then return m.C0 end return m.Attachment0.CFrame end
local function J1(m) if isMotor[m] then return m.C1 end return m.Attachment1.CFrame end
local function jointCF(m) return J0(m) * m.Transform * J1(m):Inverse() end
local function rigOf(ch)
	if ikRig and ikRig.ch == ch then return ikRig end
	-- joints found by the part they move, exactly like PoseTrack does (Motor6D or AnimationConstraint)
	local byPart1 = {}
	for _, m in ipairs(ch:GetDescendants()) do
		if m:IsA("Motor6D") and m.Part1 and m.Part0 then
			isMotor[m] = true
			byPart1[m.Part1.Name] = byPart1[m.Part1.Name] or m
		elseif m:IsA("AnimationConstraint") and m.Attachment0 and m.Attachment1 and m.Attachment1.Parent then
			byPart1[m.Attachment1.Parent.Name] = m
		end
	end
	local function mo(part)
		return byPart1[part]
	end
	local rh, lh = ch:FindFirstChild("RightHand"), ch:FindFirstChild("LeftHand")
	local R = {
		ch = ch, hrp = ch:FindFirstChild("HumanoidRootPart"),
		root = mo("LowerTorso", "Root"), waist = mo("UpperTorso", "Waist"),
		rs = mo("RightUpperArm", "RightShoulder"), re = mo("RightLowerArm", "RightElbow"), rw = mo("RightHand", "RightWrist"),
		ls = mo("LeftUpperArm", "LeftShoulder"), le = mo("LeftLowerArm", "LeftElbow"), lw = mo("LeftHand", "LeftWrist"),
		rAtt = rh and rh:FindFirstChild("RightGripAttachment"), lAtt = lh and lh:FindFirstChild("LeftGripAttachment"),
		-- optional: the rest of the body for the wind-up / throw
		neck = mo("Head"), hipR = mo("RightUpperLeg"), kneeR = mo("RightLowerLeg"),
		hipL = mo("LeftUpperLeg"), kneeL = mo("LeftLowerLeg"),
	}
	-- the root and waist joints are optional (some rigs drive them differently): the torso part itself is used then
	R.lt, R.utp = ch:FindFirstChild("LowerTorso"), ch:FindFirstChild("UpperTorso")
	for _, k in ipairs({ "hrp", "utp", "rs", "re", "rw", "ls", "le", "lw" }) do
		if not R[k] then R.bad = k break end
	end
	R.at = os.clock()
	ikRig = R
	return R
end
local function smooth01(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function dirLerp(a, b, t)
	local v = a:Lerp(b, t)
	return v.Magnitude > 1e-4 and v.Unit or b
end
-- rod poses in upper-torso space (X right, Y up, -Z forward): g = right-hand grip point,
-- d = rod direction (toward the tip), l = how far up the rod the left hand holds
local ROD_POSE = {
	hold = { g = Vector3.new(0.6, -0.45, -0.95), d = Vector3.new(0.3, 0.72, -0.62).Unit, l = 0.5 },
	-- wound back: hands over the RIGHT shoulder, rod pointing back-up and out to the right, so with the
	-- body turned it goes behind the right shoulder instead of across the body
	-- (wind is in HumanoidRootPart space: hands just above/behind the right shoulder, rod up ~55 deg and
	-- back, a little out to the right; the left hand slides down to the butt below the right hand)
	wind = { g = Vector3.new(1.05, 1.85, 0.35), d = Vector3.new(0.35, 0.82, 0.45).Unit, l = -0.45 },
	cast = { g = Vector3.new(0.2, -0.1, -1.3), d = Vector3.new(0.04, 0.33, -0.94).Unit, l = 0.62,
		over = Vector3.new(0.03, 0.08, -1).Unit },
}
local CAST_TOTAL = 1.55 -- seconds from release until the rod is back in the calm hold
local windS, wind0, castPow, lastCastT0 = 0, 0, 0, nil
local function armReach(sM, eM, wM, att)
	local eff = jointCF(wM) * (att and att.CFrame or CFrame.new(0, -0.5, 0))
	return (J0(eM).Position - J1(sM).Position).Magnitude + (eff.Position - J1(eM).Position).Magnitude
end
-- two-bone IK: put the arm's grip attachment on `target`; returns where the hand really got to
local function solveArm(J, sM, eM, wM, att, target, pole, w)
	local S = J.Position
	local sC1, eC0, eC1 = J1(sM), J0(eM), J1(eM)
	local eff = jointCF(wM) * (att and att.CFrame or CFrame.new(0, -0.5, 0)) -- lower-arm space
	local L1 = (eC0.Position - sC1.Position).Magnitude
	local L2 = (eff.Position - eC1.Position).Magnitude
	local toT = target - S
	local dist = toT.Magnitude
	if dist < 1e-3 or L1 < 1e-3 or L2 < 1e-3 then return nil end
	local dir = toT / dist
	local d = math.clamp(dist, math.abs(L1 - L2) + 0.05, L1 + L2 - 0.02)
	local pd = pole - dir * pole:Dot(dir)
	pd = pd.Magnitude > 1e-3 and pd.Unit or Vector3.yAxis:Cross(dir).Unit
	local a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
	local E = S + dir * a + pd * math.sqrt(math.max(L1 * L1 - a * a, 0))
	local Tu = fromTo((sC1:Inverse() * eC0).Position.Unit, J:VectorToObjectSpace(E - S).Unit)
	local JE = J * Tu * sC1:Inverse() * eC0
	local reached = S + dir * d
	local Te = fromTo((eC1:Inverse() * eff).Position.Unit, JE:VectorToObjectSpace(reached - JE.Position).Unit)
	sM.Transform = sM.Transform:Lerp(Tu, w)
	eM.Transform = eM.Transform:Lerp(Te, w)
	return reached
end
-- body layer for the cast: deltas multiplied onto this frame's joints. A joint that no clip writes
-- would keep our last value, so remember what we wrote and start from the clean base again.
local bodyWrote, bodyBase = {}, {}
local function addDelta(m, delta)
	if not (m and m.Parent) then return end
	local cur = m.Transform
	if bodyWrote[m] and cur == bodyWrote[m] then cur = bodyBase[m] end
	bodyBase[m] = cur
	local out = cur * delta
	m.Transform = out
	bodyWrote[m] = out
end
local function clearBody()
	for m, w in pairs(bodyWrote) do
		if m.Parent and m.Transform == w then m.Transform = bodyBase[m] end
		bodyWrote[m], bodyBase[m] = nil, nil
	end
end
local rad = math.rad
local function A(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
table.insert(PoseTrack.post, function(dt)
	local want = 0
	if heldRod and heldRod.Parent and rodLeftLocal and rodGripRel and not sheathing and not busy
		and os.clock() - drawStart >= DRAW_TIME - 0.2 and not heldRod:GetAttribute("Tossing") then
		want = 1
	end
	ikW += (want - ikW) * (1 - math.exp(-7 * dt))
	if ikW < 0.002 then designRod = nil clearBody() return end
	local ch = plr.Character
	if not ch then designRod = nil clearBody() return end
	local R = rigOf(ch)
	if R.bad or not R.ls.Parent then
		-- not a rig we can pose (or it changed): look again in a moment, not every frame
		if os.clock() - R.at > 2 then ikRig = nil end
		designRod = nil
		clearBody()
		return
	end
	local now = os.clock()

	-- ---- the rod pose (upper-torso space): held -> wound back (by the charge) -> thrown forward ----
	local castT0 = FishRig.castT0
	if castT0 ~= lastCastT0 then
		lastCastT0, wind0 = castT0, windS
		castPow = math.clamp(tonumber(FishRig.castPower) or windS, 0, 1)
	end
	local ts = castT0 and (now - castT0) or math.huge
	local s = 0
	if ts < CAST_TOTAL then
		-- the throw: a stronger charge snaps forward faster and reaches further
		local up = 0.5 - 0.2 * castPow
		windS = wind0 * (1 - smooth01(ts / (up * 0.9)))
		local hold = up + 0.22
		s = ts < hold and smooth01(ts / up) * (0.75 + 0.3 * castPow) or (0.75 + 0.3 * castPow) * (1 - smooth01((ts - hold) / (CAST_TOTAL - hold)))
	else
		windS += ((tonumber(FishRig.castWind) or 0) - windS) * (1 - math.exp(-9 * dt))
	end
	local H, W, C = ROD_POSE.hold, ROD_POSE.wind, ROD_POSE.cast
	local lOff = H.l + (W.l - H.l) * windS

	-- ---- the whole body: weight rocks back onto the right leg while charging (hips back and down,
	-- chest leaning back and turned toward the rod), then drives forward onto the left leg on the
	-- throw (hips forward, chest over the front knee), with a deeper follow-through on strong casts.
	-- Applied before the arms are solved, so the hands follow the body.
	do
		local w = windS * ikW
		local f = math.min(s, 1) * ikW
		local o = math.max(s - 1, 0) * ikW
		local rock = math.sin(now * 2.2) * 0.6 * w -- the body never freezes while holding the charge
		-- the step: the right foot goes back as the charge starts and stays back through the throw
		-- (the weight then rolls over the front leg), and comes back in as the body settles
		local st = math.max(w, math.min(f, 1))
		addDelta(R.root, CFrame.new(0, -0.17 * st, 0.3 * w - 0.42 * f) * A(4 * w - 7 * f - 5 * o + rock, -16 * w + 12 * f, 0))
		addDelta(R.waist, A(12 * w - 15 * f - 8 * o + rock, -14 * w + 16 * f, -4 * w + 3 * f))
		addDelta(R.neck, A(-8 * w + 9 * f, 22 * w - 14 * f, 0))
		-- back (right) leg: stepped back, almost straight, pushing
		addDelta(R.hipR, A(-26 * st, 0, 4 * st))
		addDelta(R.kneeR, A(-6 * st, 0, 0))
		-- front (left) leg: knee bent, takes the weight on the wind-up and drives the throw
		addDelta(R.hipL, A(22 * w + 26 * f + 6 * o, 0, 0))
		addDelta(R.kneeL, A(-40 * w - 36 * f - 8 * o, 0, 0))
	end

	-- this frame's body (forward kinematics over the joints just written: clips + effort layers)
	local ut
	if R.waist and R.waist.Parent then
		local lower = (R.root and R.root.Parent) and R.hrp.CFrame * jointCF(R.root) or (R.lt and R.lt.CFrame)
		ut = lower and lower * jointCF(R.waist) or R.utp.CFrame
	else
		ut = R.utp.CFrame
	end
	-- rod pose: hold and cast live in chest space (they follow the body), the wind-up lives in the
	-- body-base (HumanoidRootPart) space so leaning back and turning can't flatten it or pull it across
	local hc = R.hrp.CFrame
	local Wg = ut:PointToObjectSpace(hc * W.g)
	local Wd = ut:VectorToObjectSpace(hc:VectorToWorldSpace(W.d))
	local g = H.g:Lerp(Wg, windS):Lerp(C.g, math.min(s, 1))
	local d = dirLerp(dirLerp(H.d, Wd, windS), C.d, math.min(s, 1))
	if s > 1 then d = dirLerp(C.d, C.over, s - 1) end -- a strong cast follows through lower
	-- calm breathing on top
	g += Vector3.new(0, math.sin(now * 1.9) * 0.035, math.sin(now * 1.3) * 0.03)
	d = CFrame.fromAxisAngle(Vector3.xAxis, math.rad(FishRig.tilt() * (1 - windS))) * d
	local gw, dw = ut * g, ut:VectorToWorldSpace(d)
	if math.abs(dw:Dot(ut.UpVector)) > 0.995 then dw = (dw + ut.LookVector * -0.1).Unit end
	local rodCF = CFrame.lookAt(gw, gw + dw, ut.UpVector) * rodFrameLocalInv

	-- if the left hand can't reach its spot, bring the whole rod a little toward the left shoulder
	do
		local lS = (ut * J0(R.ls)).Position
		local lt = rodCF * (rodGripLocal + rodAlong * lOff)
		local over = (lt - lS).Magnitude - (armReach(R.ls, R.le, R.lw, R.lAtt) - 0.06)
		if over > 0 then
			local shift = (lS - lt).Unit * over
			rodCF += shift
			gw += shift
		end
	end
	-- right hand on the grip (if it can't reach, the rod comes to the hand instead)
	local reached = solveArm(ut * J0(R.rs), R.rs, R.re, R.rw, R.rAtt, gw, -ut.UpVector + ut.RightVector * 0.7, ikW)
	if reached then rodCF = rodCF + (reached - gw) end
	-- left hand further up the rod
	solveArm(ut * J0(R.ls), R.ls, R.le, R.lw, R.lAtt, rodCF * (rodGripLocal + rodAlong * lOff), -ut.UpVector - ut.RightVector * 0.7, ikW)
	designRod = rodCF
end)

local rodFrameDt = 1 / 60
RunService.RenderStepped:Connect(function(frameDt)
	rodFrameDt = frameDt
	if aiming and not busy and standing then
		if sheathing then dropRod() end -- came back mid put-away: draw again from the back
		if holdRod() and os.clock() - drawStart >= DRAW_TIME then
			startAimSwing()
			if drawTrack then drawTrack:Stop(0) drawTrack = nil end
		end
	elseif not aiming and not busy and heldRod and not sheathing then
		startSheath()
	end
	if not heldRod then return end
	local ch = plr.Character
	local hand = ch and ch:FindFirstChild("RightHand")
	if not hand then return end
	local att = hand:FindFirstChild("RightGripAttachment")
	local gripPos = att and att.WorldPosition or (hand.CFrame * CFrame.new(0, -0.6, 0)).Position
	local axis = hand.CFrame.LookVector
	local side = -hand.CFrame.UpVector
	if heldRod:GetAttribute("Tossing") then return end
	local gripFrame = CFrame.fromMatrix(gripPos, side.Unit, axis)
	local inHand = rodGripRel * CFrame.Angles(0, 0, math.rad(FishRig.tilt()))
	local base
	local bendMul = 1
	local drawT = os.clock() - drawStart
	if sheathing then
		local s = os.clock() - sheathStart
		if s >= SHEATH_TIME then
			-- the back rod is rebuilt on this same frame at this same spot (BackGunClient)
			dropRod()
			return
		end
		local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
		local onBack = torso and backSlot(torso)
		if not onBack then
			base = gripFrame * inHand
		elseif s < SHEATH_RELEASE then
			-- lift first, then glide from the grip into the back slot (mirror of the draw)
			local a = math.clamp((s - SHEATH_LIFT) / (SHEATH_RELEASE - SHEATH_LIFT), 0, 1)
			a = a * a * a * (a * (a * 6 - 15) + 10) -- smootherstep
			base = gripFrame * inHand:Lerp(gripFrame:Inverse() * onBack, a)
		else
			-- in the slot: rides the torso, rigid, until the swap
			base = onBack
			if not sheathed then
				sheathed = true
				Sfx.play("equip")
				if puff then puff(hand.Position, Color3.fromRGB(255, 244, 200), 6, 0.35, SPARKLE) end
			end
		end
	elseif drawT < GRAB_AT then
		-- still on the back: ride the torso exactly like BackGunClient did
		local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
		if torso then
			base = torso.CFrame * CFrame.new(0, BACK_DOWN, torso.Size.Z / 2 + backDepth + BACK_GAP) * CFrame.Angles(0, 0, backAngle) * backRel
		else
			base = gripFrame * inHand
		end
	elseif drawT < BLEND_END then
		if not grabOffset then
			-- the grab: from now on the rod is glued to the hand, starting exactly where it lay
			local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
			local onBack = torso and torso.CFrame * CFrame.new(0, BACK_DOWN, torso.Size.Z / 2 + backDepth + BACK_GAP) * CFrame.Angles(0, 0, backAngle) * backRel
			grabOffset = onBack and gripFrame:Inverse() * onBack or inHand
			Sfx.play("equip")
			if puff then puff(hand.Position, Color3.fromRGB(255, 244, 200), 8, 0.4, SPARKLE) end
		end
		-- turn from "as grabbed" into the fishing grip while it swings over the head
		local a = math.clamp((drawT - GRAB_AT) / (BLEND_END - GRAB_AT), 0, 1)
		a = a * a * a * (a * (a * 6 - 15) + 10) -- smootherstep
		base = gripFrame * grabOffset:Lerp(inHand, a)
	else
		base = gripFrame * inHand
	end
	-- two-handed pose: the rod sits where both hands hold it (blended in/out with the pose weight)
	if designRod and not sheathing and ikW > 0.002 then
		base = base:Lerp(designRod, math.min(ikW, 1))
	end
	if not whipped and drawT >= WHIP_AT and drawT < DRAW_TIME + 0.2 then
		whipped = true
		local at = rodTip and rodTip.Parent and rodTip.WorldPosition
		if at and puff then puff(at, Color3.fromRGB(230, 245, 255), 6, 0.35, SPARKLE) end
	end
	if rodBendParts then
		-- rod bend: spring driven, stiff base and soft tip (tip down = rotate about the model Z axis)
		local dtf = math.max(1 / 240, rodFrameDt or 1 / 60)
		local look = base.RightVector
		local pitch = math.deg(math.asin(math.clamp(look.Y, -1, 1)))
		local rate = lastRodPitch and (pitch - lastRodPitch) / dtf or 0
		lastRodPitch = pitch
		-- the rod stays perfectly straight while it is drawn or put away (a fast swing fed into the
		-- spring is what made it look broken); the fishing bend fades in only once it is in the grip
		local bend = 0
		if sheathing then
			local f = math.clamp((os.clock() - sheathStart) / 0.2, 0, 1)
			bend = math.rad(sheathBend0) * (1 - f * f * (3 - 2 * f))
		elseif drawT >= DRAW_TIME then
			local f = math.clamp((drawT - DRAW_TIME) / BEND_IN, 0, 1)
			bendMul = f * f * (3 - 2 * f)
			-- no swing input: whipping the rod by its own motion (draw blend, cast swing) is what pulled
			-- its pieces apart; only the line load (fish pulling) bends it now
			-- the resting load is taken out: standing, waiting and casting the rod is perfectly straight;
			-- only the fish pulling (fight, bite, nibbles) bends it
			local deg = FishRig.stepBend(dtf, 0) - FISH_CFG.ROD_REST_LOAD
			-- the cast flex: loaded a touch while winding back, then on the throw the tip lags behind
			-- the swing and springs through, a small smooth flex scaled by the power (no spring, no wobble)
			deg -= 5 * windS
			local ct = FishRig.castT0
			if ct then
				local ts = os.clock() - ct
				if ts >= 0 and ts < 1.1 then
					local amp = 9 + 9 * castPow
					deg -= amp * math.sin(ts * 9) * math.exp(-4.5 * ts) * math.min(1, ts / 0.06)
				end
			end
			bend = math.rad(deg) * bendMul
		end
		local cfs = rodBendCFs
		for i, info in ipairs(rodBendRel) do
			cfs[i] = base * CFrame.Angles(0, 0, -bend * info.w) * info.rel
		end
		workspace:BulkMoveTo(rodBendParts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		heldRod:PivotTo(base)
	end
end)

local BULLET_PARTS = {
	{ "Casing", Vector3.new(1.1, 1.1, 1.6), 0.35, Color3.fromRGB(245, 195, 50) },
	{ "Rim", Vector3.new(1.25, 1.25, 0.25), 1.2, Color3.fromRGB(190, 140, 30) },
	{ "Tip", Vector3.new(0.8, 0.8, 0.6), -0.75, Color3.fromRGB(205, 110, 55) },
	{ "Point", Vector3.new(0.45, 0.45, 0.35), -1.2, Color3.fromRGB(225, 135, 70) },
}
local function makeBullet(foodId)
	local BULLET_LEN = 5
	local function ammoBody(m, foodId)
		local def = foodId and foodId ~= "" and Baits.byId(foodId) or nil
		local src = (def and baitModels:FindFirstChild(def.model or def.name or foodId)) or baitModels:FindFirstChild("NoBait")
		if not (src and src:GetAttribute("Ammo")) then return nil end
		local am = src:Clone()
		local _, size = am:GetBoundingBox()
		if size.Y > 0 then am:ScaleTo(am:GetScale() * (BULLET_LEN / size.Y)) end
		local centre = am:GetBoundingBox()
		local turn = CFrame.Angles(-math.pi / 2, 0, 0)
		local first, glow
		for _, p in ipairs(am:GetDescendants()) do
			if p:IsA("BasePart") and p.Transparency < 1 then
				if not glow and p.Material == Enum.Material.Neon then glow = p.Color end
				local rel = centre:ToObjectSpace(p.CFrame)
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.CFrame = turn * rel
				p.Parent = m
				first = first or p
			end
		end
		am:Destroy()
		if not first then return nil end
		local tail = Instance.new("Part")
		tail.Name = "Tail"
		tail.Size = Vector3.new(0.2, 0.2, 0.2)
		tail.Transparency = 1
		tail.Anchored, tail.CanCollide, tail.CanQuery, tail.CanTouch = true, false, false, false
		tail.CFrame = CFrame.new(0, 0, BULLET_LEN / 2 - 0.4)
		tail.Parent = m
		local tint = glow or Color3.fromRGB(255, 170, 50)
		return tail, ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.55), tint)
	end
	local m = Instance.new("Model")
	m.Name = "GunBullet"
	for _, d in ipairs({
		{ "Top", Vector3.new(1.4, 0.9, 1.4), 0.45 },
		{ "Bottom", Vector3.new(1.4, 0.9, 1.4), -0.45 },
		{ "Stem", Vector3.new(0.36, 0.7, 0.36), 1.25 },
		}) do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Size = d[2]
		p.Transparency = 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CFrame = CFrame.new(0, d[3], 0)
		p.Parent = m
	end
	local casing, trailColour = ammoBody(m, foodId)
	for _, d in ipairs(casing and {} or BULLET_PARTS) do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Size = d[2]
		p.Color = d[4]
		p.Material = Enum.Material.Plastic
		for _, s in ipairs({ "Top", "Bottom", "Front", "Back", "Left", "Right" }) do
			p[s .. "Surface"] = Enum.SurfaceType.Studs
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = CFrame.new(0, 0, d[3])
		p.Parent = m
		if d[1] == "Casing" then casing = p end
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.4, trailColour and 0 or 0.8)
	a0.Parent = casing
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.4, trailColour and 0 or 0.8)
	a1.Parent = casing
	local tr = Instance.new("Trail")
	tr.Name = "Tracer"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.3
	tr.FaceCamera = true
	tr.LightEmission = 1
	tr.Color = trailColour or ColorSequence.new(Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 150, 40))
	tr.Transparency = NumberSequence.new(0.1, 1)
	tr.Parent = casing
	-- fishing line from the rod tip to the bobber
	local bob = m:FindFirstChild("Root") or casing
	if rodTip and rodTip.Parent and bob then
		local lineAt = Instance.new("Attachment")
		lineAt.Name = "LineAtt"
		lineAt.Parent = bob
		local line = Instance.new("Beam")
		line.Name = "FishingLine"
		line.Attachment0 = rodTip
		line.Attachment1 = lineAt
		line.Width0, line.Width1 = 0.05, 0.05
		line.FaceCamera = true
		line.Segments = 1
		line.Color = ColorSequence.new(Color3.fromRGB(250, 250, 250))
		line.Transparency = NumberSequence.new(0.1)
		line.LightInfluence = 0
		line.Parent = bob
	end
	m.WorldPivot = CFrame.new()
	return m
end

local function freeze(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
end

puff = function(pos, color, count, size, texture)
	if count <= 0 then return end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture or SMOKE
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(size * 2, size * 4)
	e.SpreadAngle = Vector2.new(180, 25)
	e.Acceleration = Vector3.new(0, size, 0)
	e.Drag = 3
	e.Rate = 0
	e.LightInfluence = 0
	e.Parent = p
	p.Parent = workspace
	e:Emit(count)
	Debris:AddItem(p, 1.5)
end

local function impact(pos)
	puff(pos, Color3.fromRGB(240, 226, 200), 22, 1.4)
	puff(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 244, 200), 14, 0.5, SPARKLE)
	local ring = Instance.new("Part")
	ring.Name = "FoodImpactRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.SmoothPlastic
	ring.Color = Color3.fromRGB(255, 246, 222)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.15, 2, 2)
	ring.CFrame = CFrame.new(pos.X, pos.Y + 0.12, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, 24, 24), Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.6)
end

local function animalModel(zone, tier, size, species, mutation)
	local lib = workspace:FindFirstChild("AnimalLibrary") or RS:FindFirstChild("AnimalLibrary")
	local folder = lib and lib:FindFirstChild("Zone" .. zone)
	local src = folder and species and folder:FindFirstChild(species)
	if not src and species then
		-- secret / special animals live outside the zone folders
		local ok, Special = pcall(require, RS:WaitForChild("SpecialEggConfig"))
		src = ok and Special.model(species) or nil
	end
	if not src then return nil end
	local m = src:Clone()
	pcall(Paint.paint, m, tier)
	pcall(Mutations.apply, m, mutation)
	local scale = (Cfg.ANIMAL_SCALE and Cfg.ANIMAL_SCALE[size]) or 1
	m:ScaleTo(m:GetScale() * scale)
	freeze(m)
	return m
end


local function ease(a)
	return a < 0.5 and 4 * a * a * a or 1 - (-2 * a + 2) ^ 3 / 2
end


local function cutscene(data)
	local cam = workspace.CurrentCamera
	local ch = plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum and data) then return end
	cam.CameraType = Enum.CameraType.Scriptable

	local track
	local animator = hum:FindFirstChildOfClass("Animator")
	local animate = ch:FindFirstChild("Animate")
	local walkValue = animate and animate:FindFirstChild("walk")
	local walkAnim = walkValue and walkValue:FindFirstChildOfClass("Animation")
	if animator and walkAnim then
		track = animator:LoadAnimation(walkAnim)
		track.Priority = Enum.AnimationPriority.Movement
		track:Play(0.3)
		track:AdjustSpeed(T.WALK_SPEED / 16)
	end

	local fromP, toP = data.from.Position, data.to.Position
	local flat = (toP - fromP) * Vector3.new(1, 0, 1)
	local startRot = data.from.Rotation
	local endRot = data.to.Rotation
	local moveRot = flat.Magnitude > 0.2 and CFrame.lookAt(Vector3.zero, flat).Rotation or endRot
	local camPos, look = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 10
	local backPos = toP + Vector3.new(3, 4, 11)
	local backLook = toP + Vector3.new(0, 0, -40)
	local side = fromP.X > toP.X + 1 and -1 or 1
	local orbit = Vector3.new(14 * side, 6, -9)

	local t0 = os.clock()
	local walk = data.walk
	local total = walk + T.CUTSCENE_TIME
	while aiming do
		local dt = RunService.RenderStepped:Wait()
		local el = os.clock() - t0
		local a = math.min(el / walk, 1)
		local pos = fromP:Lerp(toP, ease(a))
		local rot
		if a < 0.2 then
			rot = startRot:Lerp(moveRot, a / 0.2)
		elseif a > 0.7 then
			rot = moveRot:Lerp(endRot, ease((a - 0.7) / 0.3))
		else
			rot = moveRot
		end
		if not root.Anchored then break end
		root.CFrame = CFrame.new(pos) * rot
		if track and a >= 1 and track.IsPlaying then track:Stop(0.25) end
		if a >= 1 then standing = true end

		local wantPos, wantLook
		if el < walk then
			wantPos = pos + orbit
			wantLook = pos + Vector3.new(0, 1, 0)
		else
			local b = ease(math.min((el - walk) / T.CUTSCENE_TIME, 1))
			wantPos = (toP + orbit):Lerp(backPos, b)
			wantLook = (toP + Vector3.new(0, 1, 0)):Lerp(backLook, b)
		end
		local k = math.min(1, dt * T.CAMERA_FOLLOW)
		camPos = camPos:Lerp(wantPos, k)
		look = look:Lerp(wantLook, k)
		cam.CFrame = CFrame.lookAt(camPos, look)
		if el >= total and (camPos - backPos).Magnitude < 1.5 then break end
		if el >= total + 0.8 then break end
		if a >= 1 and heldRod then break end -- the draw has started: its own camera takes over
	end
	if track then
		if track.IsPlaying then track:Stop(0.2) end
		task.delay(0.5, function() track:Destroy() end)
	end
	do
		-- draw the rod from the back, with its own camera move:
		--   over the shoulder (the hand reaches back) -> low side angle (the rod rises over the head)
		--   -> 3/4 front (the rod whips forward: shake + FOV kick), with a soft handheld sway and a roll
		--   that follows the swing. Only CFrame math per frame, nothing is created.
		local t1 = os.clock()
		while aiming and not heldRod and os.clock() - t1 < 1 do RunService.RenderStepped:Wait() end
		if aiming and heldRod then
			local stand = data.to
			local fwd, right, up = stand.LookVector, stand.RightVector, Vector3.yAxis
			local chest = toP + up * 1.9
			-- three shots, blended along one smooth curve (quadratic Bezier through the middle one)
			local shotA = toP - fwd * 6.4 + right * 3.8 + up * 2.4
			local lookA = chest + fwd * 1.5
			local shotB = toP + right * 6.2 + up * 1.1 + fwd * 2.2
			local lookB = toP + up * 2.8
			local shotC = toP + right * 4.4 + up * 2.3 + fwd * 5.4
			local lookC = chest + fwd * 0.6
			local fromP2, fromL2 = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 10
			local fov0 = cam.FieldOfView
			local endAt = DRAW_TIME + 0.12
			local function bez(a, b, c, u)
				local v = 1 - u
				return a * (v * v) + b * (2 * u * v) + c * (u * u)
			end
			while aiming do
				local d = os.clock() - drawStart
				local u = math.clamp(d / endAt, 0, 1)
				u = u * u * (3 - 2 * u)
				local p = bez(shotA, shotB, shotC, u)
				local l = bez(lookA, lookB, lookC, u)
				-- ease in from wherever the walk camera was
				local enter = math.clamp(d / 0.35, 0, 1)
				enter = enter * enter * (3 - 2 * enter)
				p, l = fromP2:Lerp(p, enter), fromL2:Lerp(l, enter)
				-- handheld sway
				p += Vector3.new(math.sin(d * 2.3) * 0.08, math.sin(d * 3.1 + 1) * 0.06, math.cos(d * 1.7) * 0.05)
				-- whip: short, decaying shake
				local sh = d - WHIP_AT
				if sh > 0 and sh < 0.45 then
					-- soft (low frequency, small) so it reads as weight, not as stutter
					local k = math.exp(-8 * sh) * 0.1 * math.min(1, sh / 0.04)
					p += right * (math.sin(sh * 26) * k) + up * (math.cos(sh * 21) * k * 0.7)
				end
				-- roll follows the rod going over the head (up to ~5 deg), back to level at the end
				local swing = math.clamp((d - GRAB_AT) / (WHIP_AT + 0.15 - GRAB_AT), 0, 1)
				local roll = math.rad(5) * math.sin(swing * math.pi)
				cam.CFrame = CFrame.lookAt(p, l) * CFrame.Angles(0, 0, roll)
				-- FOV: tighten while pulling, kick on the whip, then back to normal
				local tight = math.sin(math.clamp((d - 0.15) / (WHIP_AT - 0.15), 0, 1) * math.pi * 0.5) * 9
				local relax = math.clamp((d - WHIP_AT) / (endAt - WHIP_AT), 0, 1)
				relax = relax * relax * (3 - 2 * relax)
				local kick = (sh > 0 and sh < 0.5) and math.sin(sh / 0.5 * math.pi) * 2.5 or 0
				cam.FieldOfView = fov0 - tight * (1 - relax) + kick
				if d >= endAt then break end
				RunService.RenderStepped:Wait()
			end
			cam.FieldOfView = fov0
		end
	end
	if aiming then
		cinematic(false, true, 0.25)
		barReady = true
		standing = true
	end
end

local function gunFlash()
	-- cast "whoosh": a soft white ring and a puff of sparkles at the rod tip
	if not (rodTip and rodTip.Parent) then return end
	local at = rodTip.WorldPosition
	local dir = rodTip.WorldCFrame.UpVector
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(230, 245, 255)
	ring.Transparency = 0.35
	ring.Size = Vector3.new(0.08, 0.6, 0.6)
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.CFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), 0)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.04, 3.2, 3.2), Transparency = 1,
	}):Play()
	game:GetService("Debris"):AddItem(ring, 0.4)
	puff(at, Color3.fromRGB(210, 240, 255), 10, 0.5, SPARKLE)
end

local function stopAiming()
	aiming = false
	standing = false
	barReady = false
end

remote.OnClientEvent:Connect(function(action, data)
	if action == "aim" then
		if busy then
			local waitFrom = os.clock()
			while busy and os.clock() - waitFrom < 60 do task.wait(0.1) end
			if plr:GetAttribute("Throwing") ~= true then return end
		end
		cinematic(true)
		standing = false
		aiming = true
		barReady = false
		task.spawn(cutscene, data)
	elseif action == "throw" and type(data) == "table" then
		stopAiming()
		local function scene(d)
			assert(type(d.shot) == "table", "throw without shot data")
			busy = true
			doneFlag = false
			hideTouch(true)
			return require(script:WaitForChild("ShotScene")).play(d, {
				muzzle = function() return rodTip and rodTip.Parent and rodTip.WorldPosition or nil end,
				pose = function(speed) if rodTrack then rodTrack:AdjustSpeed(speed) end end,
				makeBullet = makeBullet, gunFlash = gunFlash, animalModel = animalModel, puff = puff, impact = impact,
				flashScreen = flashScreen, showChance = showChance, hideChance = hideChance, showResult = showResult,
				mutationColour = mutationColour, mutationGlow = mutationGlow, fade = fade,
				isDone = function() return doneFlag end,
				finish = function(fov0)
					stopGlow()
					local c = workspace.CurrentCamera
					c.FieldOfView = fov0
					c.CameraType = Enum.CameraType.Custom
					cinematic(false)
					RunService.RenderStepped:Wait()
					fade(false)
					busy = false
					hideTouch(false)
				end,
			})
		end
		task.spawn(function()
			local ok, err = pcall(scene, data)
			if not ok then remote:FireServer("abort") end
			remote:FireServer("seen")
			if ok then return end
			warn("[Throw] scene error: " .. tostring(err))
			pcall(function() game:GetService("ContextActionService"):UnbindAction("ThrowResultHold") end)
			resultGui.Enabled = false
			chanceGui.Enabled = false
			stopGlow()
			local c = workspace.CurrentCamera
			c.FieldOfView = 70
			c.CameraType = Enum.CameraType.Custom
			cinematic(false)
			fade(false)
			busy = false
			hideTouch(false)
		end)
	elseif action == "done" then
		doneFlag = true
		stopAiming()
		if not busy then cinematic(false) end
		if not busy then workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end
	end
end)

plr.CharacterAdded:Connect(function()
	stopAiming()
	if heldRod then dropRod() end -- new body: no put-away animation on a fresh spawn
	chanceGui.Enabled = false
	if not busy then cinematic(false) end
	if not busy then workspace.CurrentCamera.CameraType = Enum.CameraType.Custom end
end)



local barTouchHidden = false
RunService.RenderStepped:Connect(function()
	if UserInputService.TouchEnabled then
		if aiming and barReady and not busy and not barTouchHidden then
			barTouchHidden = true
			hideTouch(true, true)
		elseif barTouchHidden and not aiming and not busy then
			barTouchHidden = false
			hideTouch(false)
		end
	end
	local ready = aiming and barReady and not busy
	if plr:GetAttribute("ScopeReady") ~= ready then plr:SetAttribute("ScopeReady", ready) end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		if aiming and not busy then
			stopAiming()
			remote:FireServer("leave")
		end
	end
end)

UserInputService.JumpRequest:Connect(function()
	local pad = UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
	if pad and aiming then return end
	if aiming and not busy then
		stopAiming()
		remote:FireServer("leave")
	end
end)


local hidden = {}

local function setHidden(other, hide)
	local ch = other.Character
	if not ch then return end
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = hide and 1 or 0
		end
	end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = hide and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
	end
	hidden[other] = hide or nil
end

local scanIn = 0
RunService.Heartbeat:Connect(function(dt)
	scanIn -= dt
	if scanIn > 0 then return end
	scanIn = 0.2
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= plr then
			local want = other:GetAttribute("Throwing") == true
			if want then
				setHidden(other, true)
			elseif hidden[other] then
				setHidden(other, false)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(other) hidden[other] = nil end)
