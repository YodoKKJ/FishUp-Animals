local M = {}
function M.start()
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local Run = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local UIS = game:GetService("UserInputService")
	local p = Players.LocalPlayer
	local pg = p:WaitForChild("PlayerGui")
	local F = RS:WaitForChild("Tutorial")
	local C = require(F:WaitForChild("Config"))
	local Remote = F:WaitForChild("Remote")
	local Adapter = require(F:WaitForChild("Adapter"))

	local gui = pg:WaitForChild("TutorialUI", math.huge)
	if gui:GetAttribute("Started") then return end
	gui:SetAttribute("Started", true)
	gui.Enabled = true
	local tip = gui:WaitForChild("Tip")
	local skip = gui:WaitForChild("Skip")
	local skipShadow = gui:FindFirstChild("Skip_Shadow")
	local skipCaption = skip:FindFirstChild("Caption")
	local focus = gui:WaitForChild("Focus")
	local rim = focus:FindFirstChildOfClass("UIStroke")
	local pointer = gui:WaitForChild("Pointer")
	local blockers = {}
	for i = 1, 4 do blockers[i] = gui:WaitForChild("SpotlightBlocker" .. i) end

	local FAST = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local hs = skip:FindFirstChild("HoverScale") or Instance.new("UIScale")
	hs.Name = "HoverScale"
	hs.Parent = skip
	local function to(k) TweenService:Create(hs, FAST, { Scale = k }):Play() end
	skip.MouseEnter:Connect(function() to(1.06) end)
	skip.MouseLeave:Connect(function() to(1) end)
	skip.MouseButton1Down:Connect(function() to(0.95) end)
	skip.MouseButton1Up:Connect(function() to(UIS.TouchEnabled and 1 or 1.06) end)

	local STRIPS = 24
	local function softCopy(name)
		local b = blockers[1]
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundColor3 = b.BackgroundColor3
		f.BackgroundTransparency = b.BackgroundTransparency
		f.BorderSizePixel = 0
		f.ZIndex = b.ZIndex
		f.Active = false
		f.Visible = false
		f.Parent = gui
		return f
	end
	local softBlockers = {}
	for i = 1, 4 do softBlockers[i] = softCopy("SoftBlocker" .. i) end
	local cornerStrips = {}
	for i = 1, STRIPS * 4 do cornerStrips[i] = softCopy("CornerMask") end
	local function corners(on, x, y, w, h, r)
		if not on then
			for _, f in ipairs(cornerStrips) do f.Visible = false end
			return
		end
		r = math.min(r or 0, w / 2, h / 2)
		local n = 0
		for c = 1, 4 do
			for i = 1, STRIPS do
				n += 1
				local f = cornerStrips[n]
				local u0, u1 = (i - 1) * r / STRIPS, i * r / STRIPS
				local gap = r - math.sqrt(math.max(0, r * r - (r - u0) ^ 2))
				local sw, sh = math.ceil(u1) - math.floor(u0), math.ceil(gap)
				if on and r > 1 and sh >= 1 then
					local left = (c == 1 or c == 3)
					local top = (c == 1 or c == 2)
					local px = left and (x + math.floor(u0)) or (x + w - math.ceil(u1))
					local py = top and y or (y + h - sh)
					f.Position = UDim2.fromOffset(px, py)
					f.Size = UDim2.fromOffset(sw, sh)
					f.Visible = true
				else
					f.Visible = false
				end
			end
		end
	end

	local function spotlight(on, x, y, w, h, soft)
		local size = gui.AbsoluteSize
		x, y = math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5)
		w, h = math.floor((w or 0) + 0.5), math.floor((h or 0) + 0.5)
		x = math.clamp(x or 0, 0, size.X)
		y = math.clamp(y or 0, 0, size.Y)
		w = math.clamp(w or 0, 0, size.X - x)
		h = math.clamp(h or 0, 0, size.Y - y)
		local r = { { 0, 0, size.X, y }, { 0, y, x, h }, { x + w, y, size.X - x - w, h }, { 0, y + h, size.X, size.Y - y - h } }
		for i = 1, 4 do
			for _, set in ipairs({ blockers, softBlockers }) do
				local b = set[i]
				b.Position = UDim2.fromOffset(r[i][1], r[i][2])
				b.Size = UDim2.fromOffset(r[i][3], r[i][4])
				b.Visible = on and ((set == softBlockers) == (soft == true))
			end
		end
	end

	local markers = Instance.new("Folder")
	markers.Name = "TutorialGuidance"
	markers.Parent = workspace
	local chevrons = {}
	for i = 1, 100 do
		local pair = {}
		for j = 1, 2 do
			local v = Instance.new("Part")
			v.Name = "GuideArrow"
			v.Size = Vector3.new(0.24, 0.14, 1.15)
			v.Anchored = true
			v.CanCollide = false
			v.CanQuery = false
			v.CanTouch = false
			v.Material = Enum.Material.Neon
			v.Color = Color3.fromRGB(255, 239, 159)
			v.Transparency = 1
			v.Parent = markers
			pair[j] = v
		end
		chevrons[i] = pair
	end

	local data, requestAt, pendingUntil, sentAt = nil, 0, 0, 0
	local showing = false
	local doneAt = nil
	local target = nil
	local function request(action)
		if os.clock() < pendingUntil or os.clock() - sentAt < 1 then return end
		sentAt = os.clock()
		pendingUntil = os.clock() + 1.2
		Remote:FireServer(action, data and data.State.Step)
	end
	skip.Activated:Connect(function()
		if data then Remote:FireServer("Skip", data.State.Step) end
	end)

	local function visible(o)
		if not o or not o:IsA("GuiObject") then return false end
		local a = o
		while a and a ~= pg do
			if a:IsA("GuiObject") and not a.Visible then return false end
			if a:IsA("ScreenGui") and not a.Enabled then return false end
			a = a.Parent
		end
		return o.AbsoluteSize.X > 0
	end
	local function hideAll()
		spotlight(false)
		corners(false)
		focus.Visible = false
		pointer.Visible = false
		tip.Visible = false
		skip.Visible = false
		if skipShadow then skipShadow.Visible = false end
		for _, pair in ipairs(chevrons) do
			for _, v in ipairs(pair) do v.Transparency = 1 end
		end
	end

	local focusCorner = focus:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", focus)
	local function radiusOf(o)
		local c = o:FindFirstChildOfClass("UICorner") or o:FindFirstChildWhichIsA("UICorner", true)
		if not c then return 0 end
		local owner = c.Parent
		local k = 1
		if owner:IsA("GuiObject") and owner.Size.X.Offset > 0 and owner.Size.X.Scale == 0 then
			k = owner.AbsoluteSize.X / owner.Size.X.Offset
		else
			local a = owner
			while a and a ~= pg do
				local s = a:FindFirstChildOfClass("UIScale")
				if s then k *= s.Scale end
				a = a.Parent
			end
		end
		return c.CornerRadius.Offset * k + c.CornerRadius.Scale * math.min(owner.AbsoluteSize.X, owner.AbsoluteSize.Y)
	end

	local function strokeOf(o)
		local s = o:FindFirstChildOfClass("UIStroke")
		if not (s and s.Enabled and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border) then return 0 end
		if s.BorderStrokePosition == Enum.BorderStrokePosition.Inner then return 0 end
		local th = s.Thickness
		if s.BorderStrokePosition == Enum.BorderStrokePosition.Center then th = th / 2 end
		return math.ceil(th)
	end

	local movingWidth = {}
	local textFit = setmetatable({}, { __mode = "k" })
	local function boundsOf(o, moving)
		local p0, s0 = o.AbsolutePosition, o.AbsoluteSize
		local x0, y0, x1, y1 = p0.X, p0.Y, p0.X + s0.X, p0.Y + s0.Y
		if moving then
			local lane = moving.Parent
			local mx0, mx1, half = math.huge, -math.huge, 0
			for _, d in ipairs(moving:GetDescendants()) do
				if d:IsA("GuiObject") and d.Visible then
					local dx, w = d.AbsolutePosition.X, d.AbsoluteSize.X
					if d:IsA("TextLabel") or d:IsA("TextButton") then
						w += 2 * ((d:FindFirstChildOfClass("UIStroke") or {}).Thickness or 0)
					end
					mx0, mx1 = math.min(mx0, dx), math.max(mx1, dx + w)
					half = math.max(half, d.AbsoluteSize.Y / 2)
				end
			end
			mx0 = math.min(mx0, moving.AbsolutePosition.X)
			mx1 = math.max(mx1, moving.AbsolutePosition.X + moving.AbsoluteSize.X)
			half = math.max(half, moving.AbsoluteSize.Y / 2)
			local right = math.max(movingWidth[moving] or 0, mx1 - p0.X)
			movingWidth[moving] = right
			x0, x1 = math.min(x0, mx0), math.max(x1, p0.X + right)
			y0, y1 = math.min(y0, lane.AbsolutePosition.Y - half), math.max(y1, lane.AbsolutePosition.Y + lane.AbsoluteSize.Y + half)
		end
		for _, d in ipairs(o:GetDescendants()) do
			if d:IsA("GuiObject") and d.AbsoluteSize.X > 0 and d.AbsoluteSize.Y > 0
				and not (moving and (d == moving or d:IsDescendantOf(moving))) then
				local ok, a = true, d
				while a and a ~= o do
					if a:IsA("GuiObject") and not a.Visible then ok = false break end
					a = a.Parent
				end
				if ok then
					local dp, ds = d.AbsolutePosition, d.AbsoluteSize
					if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.BackgroundTransparency >= 1 then
						local tb = d.TextBounds
						local fit = textFit[d] or Vector2.zero
						if ds.X > 0 and ds.Y > 0 then
							fit = Vector2.new(math.max(fit.X, tb.X / ds.X), math.max(fit.Y, tb.Y / ds.Y))
							textFit[d] = fit
						end
						local stroke = d:FindFirstChildOfClass("UIStroke")
						local pad = stroke and stroke.Thickness or 0
						local tw, th = math.min(ds.X, ds.X * fit.X + pad * 2), math.min(ds.Y, ds.Y * fit.Y + pad * 2)
						dp = dp + Vector2.new((ds.X - tw) / 2, (ds.Y - th) / 2)
						ds = Vector2.new(tw, th)
					end
					x0, y0 = math.min(x0, dp.X), math.min(y0, dp.Y)
					x1, y1 = math.max(x1, dp.X + ds.X), math.max(y1, dp.Y + ds.Y)
				end
			end
		end
		return Vector2.new(x0, y0), Vector2.new(x1 - x0, y1 - y0)
	end

	local tileStep, tileConn, tileClicked, tileOpened = nil, nil, false, false
	local function watchTile(step, index)
		if tileStep == index then return end
		tileStep, tileClicked, tileOpened = index, false, false
		if tileConn then tileConn:Disconnect() tileConn = nil end
		local button = step and step.Tile and Adapter.TileButton(p, step)
		if button then
			tileConn = button.Activated:Connect(function() tileClicked = true end)
		end
	end
	local function checkTile(step, index)
		watchTile(step, index)
		if not (step and step.Tile and tileClicked) then return end
		if Adapter.WindowOpen(p) then
			tileOpened = true
		elseif tileOpened then
			tileClicked, tileOpened = false, false
			Remote:FireServer(index >= #C.Steps and "Skip" or "Advance", index)
		end
	end

	local function refresh()
		local active = data and data.Ready and not data.State.Done
		local step = active and C.Steps[data.State.Step]
		checkTile(step, active and data.State.Step or nil)
		if active and Adapter.Paused(p, step) then active = false end
		target = nil
		showing = active and true or false
		if not active then hideAll() return end
		if not gui.Enabled then gui.Enabled = true end
		local guide = Adapter.Guide(p, step, request) or {}
		target = guide.Target
		local targetUI = guide.TargetUI
		local v = gui.AbsoluteSize
		local k = math.clamp(math.min(v.X / 1300, v.Y / 720), 0.6, 1)
		tip.Text = data.Message or guide.Tip or step.Title
		tip.Size = UDim2.fromOffset(math.min(640, v.X - 40), 46 * k)
		tip.Visible = true
		skip.Visible = false
		if skipShadow then skipShadow.Visible = false end
		if step.Info and not step.Tile and doneAt ~= data.State.Step then
			doneAt = data.State.Step
			local mine = data.State.Step
			task.delay(step.Auto or 6, function()
				if data and data.State.Step == mine and not data.State.Done then
					Remote:FireServer(mine >= #C.Steps and "Skip" or "Advance", mine)
				end
			end)
		end
		if skipCaption then skipCaption.Text = step.Info and "OK  ›" or "Skip  ›" end
		local bob = math.sin(os.clock() * 5) * 4
		if visible(targetUI) then
			local apos, size = boundsOf(targetUI, guide.Moving and targetUI:FindFirstChild(guide.Moving, true))
			local pos = apos - gui.AbsolutePosition
			local x, y, w, h = math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5), math.floor(size.X + 0.5), math.floor(size.Y + 0.5)
			local th = strokeOf(targetUI)
			x, y, w, h = x - th, y - th, w + th * 2, h + th * 2
			local radius = radiusOf(targetUI) + th
			spotlight(true, x, y, w, h, guide.NoDim)
			corners(true, x, y, w, h, radius)
			local GAP = 3
			focus.Visible = true
			focus.Position = UDim2.fromOffset(math.floor(x - GAP + 0.5), math.floor(y - GAP + 0.5))
			focus.Size = UDim2.fromOffset(math.floor(w + GAP * 2 + 0.5), math.floor(h + GAP * 2 + 0.5))
			focusCorner.CornerRadius = UDim.new(0, radius + GAP)
			if rim then rim.Transparency = 0.1 + 0.3 * (0.5 + 0.5 * math.sin(os.clock() * 5)) end
			local below = guide.Below == true or y < v.Y * 0.4
			local cx = math.clamp(x + w / 2, 30, v.X - 30)
			local ps = math.floor(78 * k + 0.5)
			pointer.Size = UDim2.fromOffset(ps, ps)
			pointer.Visible = true
			local cy = y + h / 2
			if guide.Side == "left" or guide.Side == "right" then
				local left = guide.Side == "left"
				pointer.Rotation = left and 0 or 180
				pointer.Position = UDim2.fromOffset(left and (x - ps - 8 + bob) or (x + w + 8 - bob), cy - ps / 2)
				tip.AnchorPoint = Vector2.new(left and 1 or 0, 0.5)
				tip.TextXAlignment = left and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
				tip.Position = UDim2.fromOffset(left and (x - ps - 16) or (x + w + ps + 16), cy)
			else
				tip.TextXAlignment = Enum.TextXAlignment.Center
				pointer.Rotation = below and 270 or 90
				pointer.Position = UDim2.fromOffset(cx - ps / 2, below and (y + h + 4 + bob) or (y - ps - 4 + bob))
				tip.AnchorPoint = Vector2.new(0.5, below and 0 or 1)
				local tx = math.clamp(cx, tip.Size.X.Offset / 2 + 10, v.X - tip.Size.X.Offset / 2 - 10)
				tip.Position = UDim2.fromOffset(tx, below and (y + h + ps + 10) or (y - ps - 10))
			end
		else
			spotlight(false)
			corners(false)
			focus.Visible = false
			pointer.Visible = false
			if target then tip.Visible = false end
			tip.TextXAlignment = Enum.TextXAlignment.Center
			tip.AnchorPoint = Vector2.new(0.5, 1)
			tip.Position = UDim2.fromOffset(v.X / 2, guide.TipY and (v.Y * guide.TipY) or (v.Y - 120 * k))
		end
	end

	local FLOW, SPACING, START = 3.4, 2.1, 1.4
	local used = 0
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local function path()
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local active = target and root and showing
		local n = 0
		if active then
			local a = root.Position
			local delta = Vector3.new(target.X - a.X, 0, target.Z - a.Z)
			local L = delta.Magnitude
			local map = workspace:FindFirstChild(C.MapName)
			if L >= 3 and map then
				local dir = delta.Unit
				local right = Vector3.new(-dir.Z, 0, dir.X)
				rp.FilterDescendantsInstances = { map }
				local t = os.clock()
				local offset = (t * FLOW) % SPACING
				for i, pair in ipairs(chevrons) do
					local dist = START + (i - 1) * SPACING + offset
					if dist >= L - 0.6 then break end
					local point = a + dir * dist
					local hit = workspace:Raycast(Vector3.new(point.X, a.Y + 6, point.Z), Vector3.new(0, -40, 0), rp)
					if hit then
						n = i
						local center = hit.Position + Vector3.new(0, 0.16, 0)
						local edge = math.clamp(math.min((dist - START) / 1.6, (L - dist) / 2.2), 0, 1)
						local wave = 0.5 + 0.5 * math.sin(dist * 0.8 - t * 7)
						local alpha = 1 - edge * (0.5 + 0.45 * wave)
						for j, part in ipairs(pair) do
							local sign = j == 1 and -1 or 1
							local mid = center + right * sign * 0.3 - dir * 0.3
							part.CFrame = CFrame.lookAt(mid, mid + dir - right * sign)
							part.Transparency = alpha
						end
					else
						for _, part in ipairs(pair) do part.Transparency = 1 end
					end
				end
			end
		end
		for i = n + 1, used do
			local pair = chevrons[i]
			if pair then
				for _, part in ipairs(pair) do part.Transparency = 1 end
			end
		end
		used = n
	end

	local beat, spawned
	local function finish()
		hideAll()
		gui.Enabled = false
		if beat then beat:Disconnect() end
		if spawned then spawned:Disconnect() end
		markers:Destroy()
	end
	Remote.OnClientEvent:Connect(function(s)
		if type(s) ~= "table" or not s.State then return end
		data = s
		pendingUntil = 0
		if s.Ready and s.State.Done then finish() return end
		refresh()
	end)
	spawned = p.CharacterAdded:Connect(function()
		target = nil
		task.delay(1, function() Remote:FireServer("Snapshot") end)
	end)
	beat = Run.Heartbeat:Connect(function()
		refresh()
		path()
		if not data or not data.Ready then
			if os.clock() - requestAt > 3 then
				requestAt = os.clock()
				Remote:FireServer("Snapshot")
			end
		end
	end)
	Remote:FireServer("Snapshot")
end
return M
