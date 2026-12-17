local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local plr = Players.LocalPlayer
local Cfg = require(RS:WaitForChild("GameConfig"))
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
local puff
local drawStart = 0
local standing = false
local DRAW_TIME = 1.05
local GRAB_AT = 0.3 -- the hand reaches the rod on the back
local rodShown = false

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
	k:AddPose(ps("HumanoidRootPart", CFrame.identity, {
		ps("LowerTorso", CFrame.identity, {
			ps("UpperTorso", r(P.t), {
				ps("Head", r(P.h)),
				ps("RightUpperArm", r(P.ru), { ps("RightLowerArm", r(P.rl), { ps("RightHand", r(P.rh)) }) }),
				ps("LeftUpperArm", r(P.lu), { ps("LeftLowerArm", r(P.ll)) }),
			}),
		}),
	}))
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
	pull = { t = { -16, 6, 0 }, h = { 8, 0, 0 }, ru = { 105, 0, 12 }, rl = { 68, 0, 0 }, rh = { 5, 0, 0 }, lu = { 95, 0, -25 }, ll = { 70, 0, 0 } },
	pull2 = { t = { -20, 10, 0 }, h = { 10, 0, 0 }, ru = { 118, 0, 14 }, rl = { 60, 0, 0 }, rh = { 8, 0, 0 }, lu = { 100, 0, -25 }, ll = { 66, 0, 0 } },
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
local drawRod = fishClip(false, {
	{ 0, "rest" }, { GRAB_AT - 0.04, "reach" }, { GRAB_AT + 0.08, "grab" },
	{ 0.62, "over" }, { 0.86, "settle", Enum.PoseEasingStyle.Elastic }, { DRAW_TIME, "hold" }, { DRAW_TIME + 0.4, "hold" },
})

local function dropRod()
	if rodTrack then rodTrack:Stop(0.15) rodTrack = nil end
	fishPoseNow = nil
	plr:SetAttribute("RodInHand", nil)
	rodBendParts, rodBendRel = nil, nil
	if drawTrack then drawTrack:Stop(0.1) drawTrack = nil end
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
		rodBendParts, rodBendRel = {}, {}
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(rodBendParts, p)
				local rel = piv:ToObjectSpace(p.CFrame)
				local along = math.clamp(rel.Position:Dot(axisDir) / rodAxisLen, 0, 1.05)
				table.insert(rodBendRel, { rel = rel, w = along ^ (1.4) })
			end
		end
		lastRodPitch = nil
		FishRig.resetRod()
	end
	m.Name = "HeldRod"
	m.Parent = workspace
	heldRod = m
	rodShown = false
	drawStart = os.clock()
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

local rodFrameDt = 1 / 60
RunService.RenderStepped:Connect(function(frameDt)
	rodFrameDt = frameDt
	if aiming and not busy and standing then
		if holdRod() and os.clock() - drawStart >= DRAW_TIME then
			startAimSwing()
			if drawTrack then drawTrack:Stop(0) drawTrack = nil end
		end
	elseif not aiming and not busy and heldRod then
		dropRod()
	end
	if not heldRod then return end
	local ch = plr.Character
	local hand = ch and ch:FindFirstChild("RightHand")
	if not hand then return end
	local att = hand:FindFirstChild("RightGripAttachment")
	local gripPos = att and att.WorldPosition or (hand.CFrame * CFrame.new(0, -0.6, 0)).Position
	local axis = hand.CFrame.LookVector
	local side = -hand.CFrame.UpVector
	local grabbed = os.clock() - drawStart >= GRAB_AT
	if grabbed ~= rodShown then
		rodShown = grabbed
		for _, p in ipairs(heldRod:GetDescendants()) do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = grabbed and 0 or 1 end
		end
		plr:SetAttribute("RodInHand", grabbed or nil)
		if grabbed then
			Sfx.play("equip")
			local at = rodTip and rodTip.Parent and rodTip.WorldPosition
			if at and puff then puff(hand.Position, Color3.fromRGB(255, 244, 200), 8, 0.4, SPARKLE) end
		end
	end
	if heldRod:GetAttribute("Tossing") then return end
	local base = CFrame.fromMatrix(gripPos, side.Unit, axis) * rodGripRel
	base *= CFrame.Angles(0, 0, math.rad(FishRig.tilt()))
	if rodBendParts then
		-- rod bend: spring driven, stiff base and soft tip (tip down = rotate about the model Z axis)
		local dtf = math.max(1 / 240, rodFrameDt or 1 / 60)
		local look = base.RightVector
		local pitch = math.deg(math.asin(math.clamp(look.Y, -1, 1)))
		local rate = lastRodPitch and (pitch - lastRodPitch) / dtf or 0
		lastRodPitch = pitch
		local bend = math.rad(FishRig.stepBend(dtf, -rate))
		local cfs = table.create(#rodBendParts)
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
		if a >= 1 and heldRod and os.clock() - drawStart >= DRAW_TIME * 0.55 then break end
	end
	if track then
		if track.IsPlaying then track:Stop(0.2) end
		task.delay(0.5, function() track:Destroy() end)
	end
	do
		-- draw the rod from the back: reach over the shoulder, pull, swing it over the head into the hands
		local t1 = os.clock()
		while aiming and not heldRod and os.clock() - t1 < 1 do RunService.RenderStepped:Wait() end
		if aiming and heldRod then
			local sideP = toP + Vector3.new(6.5, 2.2, -6.5)
			local sideL = toP + Vector3.new(-0.3, 1.6, 0)
			local fromP2, fromL2 = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 10
			local tc = os.clock()
			local doneAt = drawStart + DRAW_TIME + 0.15
			while aiming do
				local e = os.clock() - tc
				local c = math.min(1, e / 0.45)
				c = c * c * (3 - 2 * c)
				local p, l = fromP2:Lerp(sideP, c), fromL2:Lerp(sideL, c)
				-- tiny push-in while the rod swings over the head
				p += (sideL - sideP).Unit * math.clamp(e - 0.45, 0, 0.6) * 1.2
				cam.CFrame = CFrame.lookAt(p, l)
				if os.clock() >= doneAt then break end
				RunService.RenderStepped:Wait()
			end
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
