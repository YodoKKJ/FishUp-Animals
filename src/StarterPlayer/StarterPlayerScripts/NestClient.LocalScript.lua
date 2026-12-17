local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local remote = RS:WaitForChild("Remotes"):WaitForChild("Nest")

local plr = Players.LocalPlayer
local map = workspace:WaitForChild("GameWorld")
local pens = map:WaitForChild("SpawnPens", 120)

local FENCE_INSET = 5

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("NestNotice", math.huge)
local note = gui:WaitForChild("Note")
note.Visible = false
local NOTE_INK = note.TextColor3

local noteToken = 0
local function say(text, colour)
    note.Text = text
    note.TextColor3 = colour or NOTE_INK
    note.Visible = true
    noteToken += 1
    local mine = noteToken
    task.delay(2.2, function()
        if noteToken == mine then note.Visible = false end
    end)
end

local rects = {}
local function measure(pen)
    local sign = pen:FindFirstChild("Sign")
    local lo = Vector3.new(1e9, 1e9, 1e9)
    local hi = Vector3.new(-1e9, -1e9, -1e9)
    for _, p in ipairs(pen:GetDescendants()) do
        if p:IsA("BasePart") and not (sign and p:IsDescendantOf(sign)) then
            lo = lo:Min(p.Position - p.Size / 2)
            hi = hi:Max(p.Position + p.Size / 2)
        end
    end
    rects[pen] = {
        minX = lo.X + FENCE_INSET, maxX = hi.X - FENCE_INSET,
        minZ = lo.Z + FENCE_INSET, maxZ = hi.Z - FENCE_INSET,
        floorY = lo.Y,
    }
end
for _, pen in ipairs(pens:GetChildren()) do measure(pen) end
pens.ChildAdded:Connect(function(pen) task.wait(0.5) measure(pen) end)

local measuredAt = 0
local function penAt(pos)
    if os.clock() - measuredAt > 1 then
        measuredAt = os.clock()
        for _, pen in ipairs(pens:GetChildren()) do measure(pen) end
    end
    for pen, r in pairs(rects) do
        if pos.X >= r.minX and pos.X <= r.maxX and pos.Z >= r.minZ and pos.Z <= r.maxZ then
            return pen
        end
    end
    return nil
end

local function heldKind()
    local ch = plr.Character
    if not ch then return nil end
    for _, t in ipairs(ch:GetChildren()) do
        if t:IsA("Tool") then
            if t:GetAttribute("AnimalZone") then return "placeAnimal" end
        end
    end
    return nil
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function worldInputBlocked()
    local pg = plr:FindFirstChild("PlayerGui")
    local bag = pg and pg:FindFirstChild("PetBag")
    local panel = bag and bag:FindFirstChild("Panel")
    return GuiService.MenuIsOpen or UIS:GetFocusedTextBox() ~= nil
        or GuiService.SelectedObject ~= nil
        or (pg and (pg:GetAttribute("HotbarMenuOpen") == true
            or pg:GetAttribute("ControllerMenuOpen") == true))
        or (bag and bag.Enabled and panel and panel.Visible)
end

local function placementAllowed()
    local ch = plr.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0 and not worldInputBlocked()
        and plr:GetAttribute("OnTreadmill") ~= true
        and plr:GetAttribute("ProfileCommitBusy") ~= true
        and plr:GetAttribute("TradeSaving") ~= true
        and plr:GetAttribute("Throwing") ~= true
        and not (plr.PlayerGui:FindFirstChild("ThrowResult") and plr.PlayerGui.ThrowResult.Enabled)
end

local function submitPlacement(action, pos)
    if not placementAllowed() or not action then return false end
    local pen = penAt(pos)
    if not pen then
        say("You can only place pets on your own plot")
        return false
    end
    if pen:GetAttribute("OwnerUserId") ~= plr.UserId then
        say("This isn't your plot")
        return false
    end
    remote:FireServer(action, pos)
    return true
end

local function padTarget()
    local ch = plr.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local facing = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    if facing.Magnitude < 0.01 then return nil end
    local pos = root.Position + facing.Unit * 6
    local pen = penAt(pos)
    local floor = pen and rects[pen] and rects[pen].floorY
    if floor == nil then
        params.FilterDescendantsInstances = { ch, map:FindFirstChild("PlacedAnimals") }
        local hit = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), params)
        if not hit then return nil end
        floor = hit.Position.Y
    end
    return Vector3.new(pos.X, floor, pos.Z), pen and pen:GetAttribute("OwnerUserId") == plr.UserId
end

local RING_RADIUS = 2.2
local RING_SEGMENTS = 0
local placementMarker
local ringParts = {}
local ringDisc
local markerGui
local function hidePlacement()
    if placementMarker then placementMarker.Parent = nil end
end

local function showPlacement(pos, valid)
    if not placementMarker then
        placementMarker = Instance.new("Model")
        placementMarker.Name = "PlacementRing"
        local seg = 2 * math.pi * RING_RADIUS / RING_SEGMENTS
        for i = 1, RING_SEGMENTS do
            local p = Instance.new("Part")
            p.Name = "Ring" .. i
            p.Anchored = true
            p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
            p.CastShadow = false
            p.Material = Enum.Material.Neon
            p.Size = Vector3.new(seg * 1.05, 0.08, 0.22)
            p.Parent = placementMarker
            ringParts[i] = p
        end
        ringDisc = Instance.new("Part")
        ringDisc.Name = "Disc"
        ringDisc.Shape = Enum.PartType.Cylinder
        ringDisc.Anchored = true
        ringDisc.CanCollide, ringDisc.CanTouch, ringDisc.CanQuery = false, false, false
        ringDisc.CastShadow = false
        ringDisc.Material = Enum.Material.SmoothPlastic
        ringDisc.Transparency = 0.35
        ringDisc.Size = Vector3.new(0.05, RING_RADIUS * 2, RING_RADIUS * 2)
        ringDisc.Parent = placementMarker
        markerGui = Instance.new("BillboardGui")
        markerGui.Name = "PlacementHint"
        markerGui.Size = UDim2.fromOffset(240, 36)
        markerGui.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)
        markerGui.AlwaysOnTop = true
        markerGui.MaxDistance = 80
        markerGui.Adornee = ringDisc
        markerGui.Parent = ringDisc
        local text = Instance.new("TextLabel")
        text.Name = "Text"
        text.BackgroundTransparency = 1
        text.Size = UDim2.fromScale(1, 1)
        text.Font = Enum.Font.FredokaOne
        text.TextSize = 20
        text.TextColor3 = Color3.new(1, 1, 1)
        text.Parent = markerGui
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(40, 30, 40)
        stroke.Thickness = 2
        stroke.Parent = text
    end
    local colour = valid and Color3.fromRGB(70, 230, 100) or Color3.fromRGB(255, 80, 80)
    local y = pos.Y + 0.08
    for i, p in ipairs(ringParts) do
        local ang = (i - 0.5) / RING_SEGMENTS * math.pi * 2
        local at = Vector3.new(pos.X + math.cos(ang) * RING_RADIUS, y, pos.Z + math.sin(ang) * RING_RADIUS)
        p.CFrame = CFrame.lookAt(at, Vector3.new(pos.X, y, pos.Z)) * CFrame.Angles(0, math.pi / 2, 0)
        p.Color = colour
    end
    ringDisc.CFrame = CFrame.new(pos.X, y - 0.02, pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
    ringDisc.Color = colour
    markerGui.Text.Text = valid and "Place Pet" or "Place on your own plot"
    markerGui.Text.TextColor3 = valid and Color3.fromRGB(190, 255, 200) or Color3.fromRGB(255, 200, 200)
    placementMarker.Parent = workspace
end

local function mouseTarget()
    local camera = workspace.CurrentCamera
    if not camera then return nil end
    local m = UIS:GetMouseLocation()
    local ray = camera:ViewportPointToRay(m.X, m.Y)
    params.FilterDescendantsInstances = { plr.Character, map:FindFirstChild("PlacedAnimals"), placementMarker }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
    if not hit then return nil end
    local pen = penAt(hit.Position)
    local r = pen and rects[pen]
    local pos = r and Vector3.new(hit.Position.X, r.floorY, hit.Position.Z) or hit.Position
    return pos, pen ~= nil and pen:GetAttribute("OwnerUserId") == plr.UserId
end

local lastPadPlace = 0
local function placeWithPad(_, state)
    if plr:GetAttribute("Throwing") == true then return Enum.ContextActionResult.Pass end
    if not heldKind() or not placementAllowed() then return Enum.ContextActionResult.Pass end
    if state == Enum.UserInputState.Begin and os.clock() - lastPadPlace >= 0.2 then
        lastPadPlace = os.clock()
        local pos = padTarget()
        if pos then submitPlacement(heldKind(), pos) end
    end
    return Enum.ContextActionResult.Sink
end
CAS:BindActionAtPriority("NestPlaceHeldItem", placeWithPad, false,
    Enum.ContextActionPriority.Default.Value + 1, Enum.KeyCode.ButtonR2)

local previewElapsed = 0
RunService.Heartbeat:Connect(function(dt)
    previewElapsed += dt
    if previewElapsed < 0.03 then return end
    previewElapsed = 0
    local onPad = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
    local action = heldKind()
    if not action or not placementAllowed() then hidePlacement() return end
    local pos, valid
    if onPad then
        pos, valid = padTarget()
    elseif UIS.MouseEnabled then
        pos, valid = mouseTarget()
    end
    if pos then showPlacement(pos, valid) else hidePlacement() end
end)
UIS.LastInputTypeChanged:Connect(hidePlacement)
plr.CharacterRemoving:Connect(hidePlacement)
script.Destroying:Connect(function()
    CAS:UnbindAction("NestPlaceHeldItem")
    if placementMarker then placementMarker:Destroy() end
end)

local function tryPlace(screenPos)
    local action = heldKind()
    if not action then return end
    local ch = plr.Character
    params.FilterDescendantsInstances = {
        ch,
        map:FindFirstChild("PlacedAnimals"),
    }
    local camera = workspace.CurrentCamera
    if not camera or not placementAllowed() then return end
    local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
    if not hit then return end

    submitPlacement(action, hit.Position)
end

UIS.InputBegan:Connect(function(input, busy)
    if busy then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        tryPlace(input.Position)
    end
end)
UIS.TouchTapInWorld:Connect(function(position, busy)
    if busy then return end
    tryPlace(position)
end)

remote.OnClientEvent:Connect(function(action, arg)
    if action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
        say(tostring(arg))
    end
end)
