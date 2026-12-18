-- FishingController (kept the old script name "ScopeClient").
-- Idle -> Charging -> Casting -> Waiting -> Bite -> Fight -> (catch | snapped | escaped | reeled) -> Idle
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Throw")
local T = require(RS:WaitForChild("ThrowConfig"))
local Cfg = require(RS:WaitForChild("FishingConfig"))
local Baits = require(RS:WaitForChild("FoodConfig"))
local Shared = RS:WaitForChild("Shared")
local Sfx = require(Shared:WaitForChild("Sfx"))
local FishRig = require(Shared:WaitForChild("FishRig"))
local Fx = require(Shared:WaitForChild("FishFx"))
local Minigame = require(Shared:WaitForChild("FishMinigame"))
local baitModels = RS:WaitForChild("BaitModels")

local FONT = Cfg.FONT
local WHITE = Color3.new(1, 1, 1)
local pg = plr:WaitForChild("PlayerGui")
do
	local old = pg:FindFirstChild("SniperScope")
	if old then old.Enabled = false end
end

-- ===== small HUD (status + hint); the tutorial looks for "FishingHud" =====
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local gui = make("ScreenGui", { Name = "FishingHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false }, pg)
local status = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.5, 0.055),
	BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = WHITE, Text = "",
}, gui)
make("UIStroke", { Thickness = 4, Color = Cfg.OUTLINE }, status)
local zoneLabel = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.4, 0.036),
	BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = Color3.fromRGB(255, 230, 90), Text = "",
}, gui)
make("UIStroke", { Thickness = 3, Color = Cfg.OUTLINE }, zoneLabel)
local hint = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.fromScale(0.6, 0.032),
	BackgroundTransparency = 1, Font = FONT, TextScaled = true, TextColor3 = Color3.fromRGB(225, 240, 255), Text = "",
}, gui)
make("UIStroke", { Thickness = 3, Color = Cfg.OUTLINE }, hint)

-- ===== Auto Fish (game pass; free to try in Studio) =====
local autoOn = false
local function autoOwned()
	return plr:GetAttribute("Pass_AutoFish") == true or RunService:IsStudio()
end
local function autoActive()
	return autoOn and autoOwned()
end
local autoBtn = make("TextButton", {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 0.95, 0), Size = UDim2.fromOffset(190, 52),
	BackgroundColor3 = Color3.fromRGB(110, 115, 135), Font = FONT, TextSize = 22, TextColor3 = WHITE, Text = "AUTO FISH: OFF",
	AutoButtonColor = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, autoBtn)
make("UIStroke", { Thickness = 3, Color = Cfg.OUTLINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, autoBtn)
make("UIStroke", { Thickness = 2, Color = Cfg.OUTLINE, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, autoBtn)
local function paintAuto()
	if not autoOwned() then
		autoBtn.Text = "AUTO FISH"
		autoBtn.BackgroundColor3 = Color3.fromRGB(255, 170, 30)
	else
		autoBtn.Text = autoOn and "AUTO FISH: ON" or "AUTO FISH: OFF"
		autoBtn.BackgroundColor3 = autoOn and Color3.fromRGB(70, 220, 90) or Color3.fromRGB(110, 115, 135)
	end
end
paintAuto()
plr:GetAttributeChangedSignal("Pass_AutoFish"):Connect(paintAuto)
-- layout: bottom-right on wide desktop screens; on phones / narrow screens it goes to the top-right corner,
-- away from the hint line (bottom centre) and the minigame's A/D touch buttons (bottom corners)
local autoScale = make("UIScale", { Scale = 1 }, autoBtn)
local function placeHud()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local k = math.clamp(vp.Y / 720, touch and 0.8 or 0.7, 1)
	autoScale.Scale = k
	local hintRight = vp.X * 0.8 -- the hint is 60% wide, centred
	if touch or hintRight + 12 > vp.X - 18 - 190 * k then
		local GuiService = game:GetService("GuiService")
		local inset = math.max(GuiService:GetGuiInset().Y, GuiService.TopbarInset.Max.Y)
		autoBtn.AnchorPoint = Vector2.new(1, 0)
		autoBtn.Position = UDim2.new(1, -14, 0, inset + 10)
	else
		autoBtn.AnchorPoint = Vector2.new(1, 1)
		autoBtn.Position = UDim2.new(1, -18, 0.95, 0)
	end
	-- the hint is 3.2% of the screen tall: too small to read on a phone
	hint.Size = UDim2.new(0.6, 0, 0, math.max(math.floor(vp.Y * 0.032), 18))
end
placeHud()
do
	local function watch(cam)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(placeHud) end
	end
	watch(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watch(workspace.CurrentCamera)
		placeHud()
	end)
end
autoBtn.Activated:Connect(function()
	if not autoOwned() then
		local shop = RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("Shop")
		if shop then shop:FireServer("buy", "AutoFish") end
		return
	end
	autoOn = not autoOn
	paintAuto()
end)

local function device()
	local last = UIS:GetLastInputType()
	if last.Name:find("Gamepad") then return "pad" end
	if last == Enum.UserInputType.Touch or (UIS.TouchEnabled and not UIS.MouseEnabled) then return "touch" end
	return "keys"
end
local HINTS = {
	idle = { keys = "Hold CLICK to charge, release to cast  |  SPACE to leave", touch = "Hold the screen to charge, release to cast", pad = "Hold RT to charge, release to cast  |  B to leave" },
	waiting = { keys = "Wait for the  !  then CLICK fast  |  click now to reel in", touch = "Wait for the  !  then TAP fast", pad = "Wait for the  !  then press RT" },
}
local function paintHint(kind)
	local h = HINTS[kind]
	hint.Text = h and h[device()] or ""
end

-- ===== state =====
local info -- "aim" payload: to, zones, maxZ ...
local st = "off"
local chargeT0, power = 0, 0
local bobber, bobRoot, bobOff
local land, predicted, castT0, castFlight, castFrom
local landedAt, nibbles, nibbleNext, lastNibble = 0, {}, 1, -10
local biteT0 = 0
local fightT0 = 0
local fovPunch = 0
local camPos, camLook

-- line: two attachments in Terrain so the line's belly always hangs down
local terrain = workspace.Terrain
local aTip = make("Attachment", { Name = "FishLineTip" }, terrain)
local aBob = make("Attachment", { Name = "FishLineBob" }, terrain)
local line = make("Beam", {
	Name = "FishingLine", Attachment0 = aTip, Attachment1 = aBob, Width0 = 0.06, Width1 = 0.06, FaceCamera = true,
	Segments = 14, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(250, 250, 250)),
	Transparency = NumberSequence.new(0.05), Enabled = false,
}, terrain)
local lineCurve = 0

local function rodTipPos()
	local rod = workspace:FindFirstChild("HeldRod")
	local tip = rod and rod:FindFirstChild("Tip")
	local att = tip and tip:FindFirstChild("TipAtt")
	if att then return att.WorldPosition end
	if tip then return tip.Position end
	local ch = plr.Character
	local hand = ch and ch:FindFirstChild("RightHand")
	return hand and hand.Position + Vector3.new(0, 3, -3) or nil
end

local function zoneAt(z)
	local zones = info and info.zones
	if not zones then return nil end
	local last
	for n, zi in pairs(zones) do
		if z <= zi.top and z > zi.bottom then return zi, n end
		if not last or n > last then last = n end
	end
	if last and z <= zones[last].bottom then return zones[last], last end
	return zones[1], 1
end
local function castZ(p)
	local nearZ = T.LINE_Z - Cfg.CAST_MIN_DIST
	local maxZ = math.min(tonumber(info and info.maxZ) or nearZ, nearZ)
	return nearZ + (maxZ - nearZ) * p
end
local function standCF()
	if info and typeof(info.to) == "CFrame" then
		local toP = info.to.Position
		-- 3/4 view from behind-right: the angler's two hands on the rod and the water both in frame
		return CFrame.lookAt(toP + Vector3.new(7.5, 6, 8.5), toP + Vector3.new(-4, -5, -40))
	end
	return workspace.CurrentCamera.CFrame
end

-- ===== bobber =====
local function clearBobber()
	if bobber then bobber:Destroy() end
	bobber, bobRoot = nil, nil
	line.Enabled = false
end
local function makeBobber()
	clearBobber()
	local def = Baits.byId(plr:GetAttribute("Food") or "")
	local src = (def and baitModels:FindFirstChild(def.model or def.name)) or baitModels:FindFirstChild("NoBait")
	if not src then return end
	local m = src:Clone()
	m.Name = "CastBobber"
	local _, size = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * (3 / math.max(size.Y, 0.1)))
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false end
	end
	bobRoot = m:FindFirstChild("Root") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	bobOff = bobRoot and m:GetPivot():PointToObjectSpace(bobRoot.Position) or Vector3.zero
	m.Parent = workspace
	bobber = m
	line.Enabled = true
end
local function placeBobber(ballPos, rot)
	if not bobber then return end
	bobber:PivotTo(CFrame.new(ballPos) * (rot or CFrame.identity) * CFrame.new(-bobOff))
end
local function bobLinePoint()
	if bobRoot then return bobRoot.Position + Vector3.new(0, bobRoot.Size.Y * 0.45, 0) end
	return land or Vector3.zero
end

-- ===== flow helpers =====
local function setStatus(text, kind)
	status.Text = text or ""
	paintHint(kind)
end
local function setState(s)
	st = s
	gui.Enabled = s ~= "off" and s ~= "catch"
	zoneLabel.Visible = s == "idle" or s == "charging"
	if s ~= "charging" then Fx.bar.hide() end
	if s ~= "bite" then Fx.alarm.hide() end
	if s == "idle" then setStatus("HOLD TO CAST!", "idle")
	elseif s == "charging" then setStatus("", "idle")
	elseif s == "casting" then setStatus("", nil)
	elseif s == "waiting" then setStatus("WAITING FOR A BITE...", "waiting")
	elseif s == "bite" or s == "fight" then setStatus("", nil)
	end
end

local function resetPose()
	FishRig.clearPose()
	FishRig.setLoad(Cfg.ROD_REST_LOAD, 0)
	FishRig.castWind = 0
end

-- cast camera: swings around the angler and then chases the bobber until it hits the water
local castCam -- { t0, pos, look, power }
local fovBias, camRoll = 0, 0

local function goIdle()
	clearBobber()
	resetPose()
	setState("idle")
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	camPos, camLook = cam.CFrame.Position, cam.CFrame.Position + cam.CFrame.LookVector * 20
end

local function reelBack(text, colour, flick)
	if text then Fx.message(text, colour) end
	FishRig.tiltFlick(flick or 18, 0.12, 0.4)
	FishRig.yank(0.5)
	resetPose()
	Fx.alarm.hide()
	local b = bobber
	if b and bobRoot then
		local from = bobRoot.Position
		local t0 = os.clock()
		st = "reeling"
		Sfx.play("click")
		task.spawn(function()
			while b.Parent and st == "reeling" do
				local k = math.min(1, (os.clock() - t0) / 0.55)
				local to = rodTipPos() or from
				local e = k * k -- ease-in, like a reel winding faster
				local p = from:Lerp(to, e) + Vector3.new(0, math.min(18, (to - from).Magnitude * 0.12) * 4 * e * (1 - e), 0)
				placeBobber(p, CFrame.Angles(k * 9, 0, k * 4))
				lineCurve = 0.4
				if k >= 1 then break end
				RunService.RenderStepped:Wait()
			end
			if bobber == b then clearBobber() end
			if st == "reeling" then goIdle() end
		end)
	else
		clearBobber()
		goIdle()
	end
end

local function release()
	if st ~= "charging" then return end
	local zone = Cfg.zoneFor(power)
	local ch = plr.Character
	local head = ch and ch:FindFirstChild("Head")
	if head then Fx.grade.show(head, zone) end
	Sfx.play(zone.luck > 1 and "success" or "shot")
	remote:FireServer("cast", power)
	-- swing: both hands throw the rod forward (ThrowClient reads castT0/castPower), body lunges;
	-- the stronger the charge, the harder and faster the throw
	FishRig.castWind = 0
	FishRig.castPower = power
	FishRig.castT0 = os.clock()
	FishRig.set("windup", 0)
	FishRig.lunge()
	FishRig.tiltFlick(-Cfg.SWING_FORWARD_DEG * (0.5 + 0.6 * power), Cfg.SWING_TIME, 0.5)
	fovPunch = 1.5 + 2.5 * power
	castCam = { t0 = os.clock(), pos = camPos, look = camLook, power = power }
	-- the bobber leaves halfway through the swing toward where we expect it to land
	local standX = (info and typeof(info.to) == "CFrame") and math.clamp(info.to.Position.X, 1462, 1538) or 1500
	predicted = Vector3.new(standX, tonumber((zoneAt(castZ(power)) or {}).y) or -1, castZ(power))
	land = nil
	castFlight = nil
	setState("casting")
	-- the line leaves while the rod is coming forward (a hard throw gets there sooner)
	task.delay(Cfg.SWING_RELEASE_DELAY * (1.15 - 0.3 * power), function()
		if st ~= "casting" then return end
		castFrom = rodTipPos() or predicted
		castT0 = os.clock()
		castFlight = castFlight or math.clamp(Cfg.CAST_FLIGHT_MIN + (castFrom - predicted).Magnitude * Cfg.CAST_FLIGHT_PER_STUD, Cfg.CAST_FLIGHT_MIN, Cfg.CAST_FLIGHT_MAX)
		makeBobber()
		placeBobber(castFrom)
	end)
end

local function press()
	if st == "idle" then
		chargeT0 = os.clock()
		power = 0
		setState("charging")
		local ch = plr.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then Fx.bar.show(hrp) end
	elseif st == "waiting" then
		if os.clock() - lastNibble > 0.6 then
			remote:FireServer("reelin")
			st = "reeling"
		end
	elseif st == "bite" then
		st = "hooking"
		remote:FireServer("hook")
		FishRig.yank(1)
		FishRig.kick(10)
		fovPunch = 3
		Fx.alarm.hide()
		Sfx.play("hit")
	end
end

UIS.InputBegan:Connect(function(input, processed)
	if st == "off" or st == "fight" then return end
	local t, k = input.UserInputType, input.KeyCode
	if ((t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) and not processed) or k == Enum.KeyCode.ButtonR2 then
		press()
	end
end)
UIS.InputEnded:Connect(function(input)
	local t, k = input.UserInputType, input.KeyCode
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or k == Enum.KeyCode.ButtonR2 then release() end
end)

local ACCENT = { Color3.fromRGB(120, 230, 120), Color3.fromRGB(90, 200, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 205, 60) }

local function fight(data)
	setState("fight")
	fightT0 = os.clock()
	FishRig.set("strain", 1)
	FishRig.setLoad(Cfg.ROD_STRAIN_LOAD, 1)
	FishRig.tiltTo(-6, 0.2)
	local zone = tonumber(data.zone) or 1
	if autoActive() then
		for _ = 1, math.max(1, tonumber(data.keys) or 3) do
			task.wait(0.45)
			if st ~= "fight" then return end
			if land then Fx.splash(land, 1.3) end
			FishRig.yank(0.6)
			FishRig.kick(-6)
			Sfx.play("success")
		end
		remote:FireServer("landed", true)
		st = "landing"
		return
	end
	local ok = Minigame.run({
		keys = data.keys, window = data.window,
		accent = ACCENT[math.clamp(math.ceil(zone / 5), 1, 4)],
	}, {
		hit = function(perfect)
			if land then Fx.splash(land, perfect and 1.3 or 0.8) end
			if perfect then fovPunch = 2.5 end
			FishRig.yank(perfect and 0.6 or 0.35)
			FishRig.kick(-6)
			Sfx.play(perfect and "success" or "tick")
		end,
		miss = function()
			FishRig.kick(16)
			if land then Fx.ring(land, 9) end
			Sfx.play("deny")
		end,
	})
	if st ~= "fight" then return end
	remote:FireServer("landed", ok)
	st = ok and "landing" or "snapping"
end

remote.OnClientEvent:Connect(function(action, data)
	if action == "aim" and type(data) == "table" then
		info = data
	elseif action == "cast" and type(data) == "table" then
		land = data.land
		castFlight = math.max(0.3, tonumber(data.flight) or 1)
		nibbles = type(data.nibbles) == "table" and data.nibbles or {}
		nibbleNext = 1
		biteT0 = 0
	elseif action == "bite" then
		if st ~= "waiting" and st ~= "casting" then return end
		setState("bite")
		biteT0 = os.clock()
		if bobRoot then Fx.alarm.show(bobRoot) end
		FishRig.kick(14)
		FishRig.yank(0.3)
		if land then
			Fx.splash(land, 1.2)
			Fx.ring(land, 12)
		end
		Sfx.play("rare")
	elseif action == "hooked" and type(data) == "table" then
		task.spawn(fight, data)
	elseif action == "reeled" then
		reelBack(nil, nil, 18)
	elseif action == "escaped" then
		Minigame.cancel()
		if land then Fx.ring(land, 8) end
		reelBack("IT GOT AWAY!", Color3.fromRGB(255, 140, 90), 12)
	elseif action == "snapped" then
		Minigame.cancel()
		-- the line snaps: white flash, rod whips back, camera jerks, the bobber floats home
		line.Width0, line.Width1 = 0.35, 0.35
		line.Color = ColorSequence.new(WHITE)
		task.delay(0.08, function() line.Width0, line.Width1 = 0.06, 0.06 line.Enabled = false end)
		FishRig.tiltFlick(22, 0.1, 0.5)
		FishRig.yank(1)
		fovPunch = -4
		Sfx.play("deny")
		reelBack("THE LINE SNAPPED!", Color3.fromRGB(255, 90, 90), 22)
	elseif action == "throw" then
		-- caught! the catch scene (ShotScene) takes over from here
		if land then
			Fx.splash(land, 1.6)
			Fx.ring(land, 16)
		end
		FishRig.tiltFlick(30, 0.12, 0.5)
		FishRig.yank(1)
		resetPose()
		clearBobber()
		setState("off")
	elseif action == "done" then
		Minigame.cancel()
		clearBobber()
		resetPose()
		setState("off")
	end
end)

-- ===== per-frame: charge, bobber, line, camera =====
RunService:BindToRenderStep("FishingCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local ready = plr:GetAttribute("ScopeReady") == true
	if st == "off" then
		if ready and info and plr:GetAttribute("ShotScene") ~= true then
			goIdle()
			-- glide from wherever the draw camera ended (no cut): the follow lerp below takes it to the stand shot
			local c = workspace.CurrentCamera.CFrame
			camPos, camLook = c.Position, c.Position + c.LookVector * 20
		end
		return
	end
	if not ready and st ~= "catch" then
		Minigame.cancel()
		clearBobber()
		resetPose()
		FishRig.resetRod()
		setState("off")
		return
	end
	local now = os.clock()
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local wantPos, wantLook = camPos, camLook
	local follow = 5

	if st == "idle" or st == "charging" then
		local s = standCF()
		wantPos, wantLook = s.Position, s.Position + s.LookVector * 20
		if st == "charging" then
			local cycles = (now - chargeT0) / Cfg.CHARGE_PERIOD
			power = (1 - math.cos(cycles * math.pi)) / 2
			Fx.bar.set(power)
			FishRig.set("windup", 0.25 + 0.75 * power)
			FishRig.setTilt(Cfg.ROD_TILT_DEG + Cfg.CHARGE_TILT_DEG * power)
			-- the rod goes back over the shoulder as far as the charge
			FishRig.castWind = power
			wantPos += s.LookVector * -1.5 * power + Vector3.new(0, 0.8 * power, 0)
		end
		local zi, zn = zoneAt(castZ(st == "charging" and power or 1))
		zoneLabel.Text = zi and ((st == "charging" and "LANDS IN: " or "REACH: ") .. ("ZONE %d  %s"):format(zn, string.upper(zi.name or ""))) or ""
	end

	-- cast camera: from over the shoulder it swings around the angler (rising), then glides after the
	-- bobber and frames the splash; handheld sway, a little roll, FOV breathing, a kick scaled by power
	local casting = st == "casting" and castCam and info and typeof(info.to) == "CFrame"
	if casting then
		local e = now - castCam.t0
		local pw = castCam.power or 0.5
		local flight = castFlight or 1.6
		local total = Cfg.SWING_RELEASE_DELAY + flight
		local u = math.clamp(e / total, 0, 1)
		local su = u * u * (3 - 2 * u)
		local toP = info.to.Position
		local C = toP + Vector3.new(0, 2.4, 0)
		local bob = (bobber and bobRoot and bobRoot.Position) or rodTipPos() or C
		-- orbit: behind-right -> right side, a bit wider and higher as it goes
		local ang = math.rad(20 + 75 * su)
		local r = 8.5 + 5 * su
		local orbit = C + Vector3.new(math.sin(ang) * r, 2.2 + 4.5 * su, math.cos(ang) * r)
		-- chase: behind and to the side of the bobber, so the landing is framed
		local flatD = Vector3.new(bob.X - C.X, 0, bob.Z - C.Z)
		local fwd = flatD.Magnitude > 0.5 and flatD.Unit or Vector3.new(0, 0, -1)
		local chase = bob - fwd * 15 + Vector3.new(6, 6.5, 0)
		local k = math.clamp((e - Cfg.SWING_RELEASE_DELAY - 0.35) / math.max(0.5, flight * 0.85), 0, 1)
		k = k * k * (3 - 2 * k)
		local P = orbit:Lerp(chase, k)
		local L = C:Lerp(bob, math.clamp(k * 1.2, 0, 1))
		-- handheld sway, plus a short shake on the throw (stronger with more power)
		P += Vector3.new(math.sin(e * 2.1) * 0.15, math.sin(e * 2.9 + 1) * 0.1, math.cos(e * 1.6) * 0.12)
		local sh = e - 0.25
		if sh > 0 and sh < 0.5 then
			local amp = math.exp(-7 * sh) * (0.05 + 0.15 * pw) * math.min(1, sh / 0.05)
			P += Vector3.new(math.sin(sh * 24) * amp, math.cos(sh * 19) * amp * 0.7, 0)
		end
		-- ease in from wherever the camera was when the button was let go
		local ein = math.clamp(e / 0.45, 0, 1)
		ein = ein * ein * (3 - 2 * ein)
		wantPos = (castCam.pos or P):Lerp(P, ein)
		wantLook = (castCam.look or L):Lerp(L, ein)
		follow = 40
		local wantRoll = math.rad(4 + 3 * pw) * math.sin(math.pi * math.clamp(e / (total * 0.8), 0, 1))
		camRoll += (wantRoll - camRoll) * (1 - math.exp(-10 * dt))
		fovBias += (5 * math.sin(math.pi * u) - fovBias) * (1 - math.exp(-10 * dt))
	else
		camRoll *= math.exp(-6 * dt)
		fovBias *= math.exp(-6 * dt)
	end

	local target = land or predicted
	if st == "casting" and bobber and castT0 and target then
		local t = math.min(1, (now - castT0) / (castFlight or 1))
		local d = (target - castFrom)
		local arcH = math.min(4 + 0.35 * Vector3.new(d.X, 0, d.Z).Magnitude, 120)
		local ctrl = (castFrom + target) / 2 + Vector3.new(0, arcH * 2, 0)
		local p = castFrom:Lerp(ctrl, t):Lerp(ctrl:Lerp(target, t), t)
		placeBobber(p, CFrame.Angles(now * 8, 0, now * 3))
		local flat = Vector3.new(d.X, 0, d.Z)
		flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
		if not casting then
			wantPos, wantLook = p - flat * 18 + Vector3.new(0, 8, 0), p + flat * 10
			follow = 8
		end
		lineCurve += (3 + d.Magnitude * 0.05 - lineCurve) * (1 - math.exp(-8 * dt))
		if t >= 1 and land then
			Fx.splash(land, 0.9)
			Fx.ring(land, 9)
			Sfx.play("hit")
			landedAt = now
			nibbleNext = 1
			setState("waiting")
		end
	elseif (st == "waiting" or st == "bite" or st == "hooking" or st == "fight" or st == "landing" or st == "snapping") and land then
		local e = now - landedAt
		local y = -0.3 * math.exp(-5 * e) * math.cos(9 * e) + math.sin(now * 2.2) * 0.07
		local tilt = CFrame.Angles(math.sin(now * 1.7) * 0.08, 0, math.sin(now * 1.3) * 0.08)
		local side = Vector3.zero
		if st == "waiting" then
			local nb = nibbles[nibbleNext]
			if nb and e >= nb then
				nibbleNext += 1
				lastNibble = now
				Fx.ring(land, 4, 0.5)
				Sfx.play("tick")
				FishRig.kick(5)
			end
			local n = now - lastNibble
			if n < 0.4 then
				local k = n / 0.4
				y -= 0.16 * math.sin(k * math.pi) * (1 + 0.4 * math.sin(k * 9))
			end
			lineCurve += (0.7 - lineCurve) * (1 - math.exp(-4 * dt))
		elseif st == "bite" or st == "hooking" then
			y = -0.5 + math.sin(now * 26) * 0.15
			tilt = CFrame.Angles(math.sin(now * 29) * 0.4, 0, math.cos(now * 23) * 0.4)
			lineCurve += (0 - lineCurve) * (1 - math.exp(-12 * dt))
		else -- fighting
			local f = now - fightT0
			side = Vector3.new(math.sin(f * 2.3) * 2.2 + math.sin(f * 5.1) * 0.8, 0, math.cos(f * 1.7) * 1.2)
			y = -0.35 + math.sin(now * 18) * 0.12
			tilt = CFrame.Angles(math.sin(now * 13) * 0.35, 0, math.cos(now * 11) * 0.35)
			lineCurve += (0 - lineCurve) * (1 - math.exp(-12 * dt))
			if math.random() < dt * 3 then Fx.splash(land + side, 0.35) end
		end
		placeBobber(land + side + Vector3.new(0, 0.35 + y, 0), tilt)
		local towards = Vector3.new(0, 0, 1)
		wantPos = land + towards * 22 + Vector3.new(7, 9, 0)
		wantLook = land + side * 0.5 + Vector3.new(0, 0.5, 0)
		follow = 3
	end

	-- line from the rod tip to the bobber, its belly always hanging down
	if line.Enabled then
		local tp = rodTipPos()
		if tp and bobber then
			aTip.WorldCFrame = CFrame.fromMatrix(tp, Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
			aBob.WorldCFrame = CFrame.fromMatrix(bobLinePoint(), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0))
			line.CurveSize0, line.CurveSize1 = lineCurve, lineCurve
		end
	end

	fovPunch *= math.exp(-14 * dt)
	camPos = camPos and camPos:Lerp(wantPos, math.min(1, dt * follow)) or wantPos
	camLook = camLook and camLook:Lerp(wantLook, math.min(1, dt * follow)) or wantLook
	if camPos and camLook then cam.CFrame = CFrame.lookAt(camPos, camLook) * CFrame.Angles(0, 0, camRoll) end
	cam.FieldOfView += (70 + fovPunch + fovBias - cam.FieldOfView) * math.min(1, dt * 12)
end)

plr.CharacterAdded:Connect(function()
	Minigame.cancel()
	clearBobber()
	resetPose()
	setState("off")
end)

-- Auto Fish: charge to PERFECT and cast, hook on the bite (the fight is handled in fight())
task.spawn(function()
	local idleSince = 0
	while true do
		task.wait(0.15)
		if autoActive() then
			if st == "idle" then
				idleSince = idleSince > 0 and idleSince or os.clock()
				if os.clock() - idleSince > 0.6 then
					idleSince = 0
					press()
					-- start the bar half way so it tops out ~0.6 s later
					chargeT0 = os.clock() - Cfg.CHARGE_PERIOD * 0.5
				end
			else
				idleSince = 0
			end
			if st == "charging" and power >= 0.97 then
				release()
			elseif st == "bite" then
				task.wait(0.25)
				if st == "bite" then press() end
			end
		end
	end
end)
