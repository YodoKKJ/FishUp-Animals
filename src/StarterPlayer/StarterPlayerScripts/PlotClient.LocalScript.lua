local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local map = workspace:WaitForChild("GameWorld")
local pens = map:WaitForChild("SpawnPens", 120)
local mills = map:WaitForChild("Treadmills", math.huge)

local BADGE_LIFT = 47

local BADGE_W, BADGE_H = 240, 190
local BADGE_REF = 70
local BADGE_MIN, BADGE_MAX = 0.35, 1.25


local function buildBadge(pen)
    local anchor = Instance.new("Part")
    anchor.Name = "OwnerBadgeAnchor"
    anchor.Size = Vector3.new(0.3, 0.3, 0.3)
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.CastShadow = false
    local cf = pen:GetBoundingBox()
    anchor.CFrame = CFrame.new(cf.Position.X, BADGE_LIFT, cf.Position.Z)
    anchor.Parent = pen

    local bb = Instance.new("BillboardGui")
    bb.Name = "OwnerBadge"
    bb.Adornee = anchor
    bb.AlwaysOnTop = false
    bb.Size = UDim2.fromOffset(BADGE_W, BADGE_H)
    bb.MaxDistance = 520
    bb.Parent = anchor

    local ring = Instance.new("Frame")
    ring.Name = "Ring"
    ring.BackgroundColor3 = Color3.fromRGB(28, 26, 34)
    ring.BorderSizePixel = 0
    ring.AnchorPoint = Vector2.new(0.5, 0)
    ring.Position = UDim2.fromScale(0.5, 0)
    ring.Size = UDim2.fromScale(0.568, 0.568)
    ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
    ring.ZIndex = 4
    ring.Parent = bb
    local rc = Instance.new("UICorner")
    rc.CornerRadius = UDim.new(1, 0)
    rc.Parent = ring
    local rs = Instance.new("UIStroke")
    rs.Color = Color3.fromRGB(14, 12, 18)
    rs.Thickness = 5
    rs.Parent = ring

    local face = Instance.new("ImageLabel")
    face.Name = "Face"
    face.BackgroundColor3 = Color3.fromRGB(196, 214, 232)
    face.BackgroundTransparency = 0
    face.AnchorPoint = Vector2.new(0.5, 0.5)
    face.Position = UDim2.fromScale(0.5, 0.5)
    face.Size = UDim2.fromScale(1, 1)
    face.ScaleType = Enum.ScaleType.Crop
    face.ZIndex = 5
    face.Parent = ring
    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(1, 0)
    fc.Parent = face

    local name = Instance.new("TextLabel")
    name.Name = "Nick"
    name.BackgroundTransparency = 1
    name.AnchorPoint = Vector2.new(0.5, 1)
    name.Position = UDim2.fromScale(0.5, 0.795)
    name.Size = UDim2.fromScale(1, 0.205)
    name.Font = Enum.Font.FredokaOne
    name.TextScaled = true
    name.TextColor3 = Color3.fromRGB(255, 255, 255)
    name.ZIndex = 6
    name.Parent = bb
    local ns = Instance.new("UIStroke")
    ns.Color = Color3.fromRGB(12, 10, 16)
    ns.Thickness = 4
    ns.Parent = name

    local income = Instance.new("TextLabel")
    income.Name = "Income"
    income.BackgroundTransparency = 1
    income.AnchorPoint = Vector2.new(0.5, 1)
    income.Position = UDim2.fromScale(0.5, 1)
    income.Size = UDim2.fromScale(1, 0.205)
    income.Font = Enum.Font.FredokaOne
    income.TextScaled = true
    income.TextColor3 = Color3.fromRGB(71, 255, 72)
    income.ZIndex = 6
    income.Parent = bb
    local is = Instance.new("UIStroke")
    is.Color = Color3.fromRGB(12, 10, 16)
    is.Thickness = 4
    is.Parent = income

    return { gui = bb, face = face, nick = name, income = income, anchor = anchor }
end

local function setVisible(model, visible)
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") then
            p.LocalTransparencyModifier = visible and 0 or 1
        elseif p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
            p.Enabled = visible
        end
    end
end

local short = require(game:GetService("ReplicatedStorage"):WaitForChild("GameConfig")).fmtShort

local function popup(amount)
    local ch = plr.Character
    local head = ch and ch:FindFirstChild("Head")
    if not head then return end

    local anchor = Instance.new("Part")
    anchor.Size = Vector3.new(0.2, 0.2, 0.2)
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.CFrame = head.CFrame * CFrame.new(math.random(-25, 25) / 10, 0.5, 0)
    anchor.Parent = workspace

    local bb = Instance.new("BillboardGui")
    bb.Adornee = anchor
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(150, 46)
    bb.Parent = anchor

    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.fromScale(1, 1)
    row.Parent = bb
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 4)
    layout.Parent = row

    local text = Instance.new("TextLabel")
    text.BackgroundTransparency = 1
    text.Size = UDim2.fromOffset(0, 42)
    text.AutomaticSize = Enum.AutomaticSize.X
    text.Font = Enum.Font.FredokaOne
    text.Text = "+" .. short(amount) .. "XP"
    text.TextSize = 34
    text.TextColor3 = Color3.fromRGB(255, 255, 255)
    text.LayoutOrder = 2
    text.Parent = row
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(12, 10, 16)
    st.Thickness = 3
    st.Parent = text

    task.spawn(function()
        local t0 = os.clock()
        local base = anchor.CFrame
        while os.clock() - t0 < 1.1 do
            local k = (os.clock() - t0) / 1.1
            anchor.CFrame = base + Vector3.new(0, k * 4.5, 0)
            text.TextTransparency = k * k
            st.Transparency = k * k
            RunService.Heartbeat:Wait()
        end
        anchor:Destroy()
    end)
end

task.spawn(function()
    local last = plr:GetAttribute("XP") or 0
    plr:GetAttributeChangedSignal("XP"):Connect(function()
        local now = plr:GetAttribute("XP") or 0
        local delta = now - last
        last = now
        if delta > 0 then popup(delta) end
    end)
end)

local badges = {}

local collideOf = setmetatable({}, { __mode = "k" })

local function showMillPart(p, shown)
    if p:IsA("BasePart") or p:IsA("Decal") then
        p.LocalTransparencyModifier = shown and 0 or 1
        if p:IsA("BasePart") then
            local orig = collideOf[p]
            if not orig then
                orig = { p.CanCollide, p.CanTouch }
                collideOf[p] = orig
            end
            local coll = shown and orig[1]
            local touch = shown and orig[2]
            if p.CanCollide ~= coll then p.CanCollide = coll end
            if p.CanTouch ~= touch then p.CanTouch = touch end
        end
    elseif p:IsA("Beam") then
        if p.Enabled ~= shown then p.Enabled = shown end
    elseif p:IsA("ParticleEmitter") then
        if p.Enabled ~= shown then
            p.Enabled = shown
            if not shown then p:Clear() end
        end
    end
end

local function showSignPart(p, mine)
    if p:IsA("BasePart") then
        p.LocalTransparencyModifier = mine and 0 or 1
    elseif p:IsA("SurfaceGui") or p:IsA("BillboardGui") then
        p.Enabled = mine
    end
end

local function ownedByMe(pen)
    return pen ~= nil and (pen:GetAttribute("OwnerUserId") or 0) == plr.UserId
end

local function updatePen(pen)
    local mill = mills:FindFirstChild("Mill_" .. pen.Name)
    local ownerId = pen:GetAttribute("OwnerUserId") or 0
    local mine = ownerId == plr.UserId
    local taken = ownerId ~= 0

    local badge = badges[pen]
    if taken then
        if not badge then
            badge = buildBadge(pen)
            badges[pen] = badge
        end
        badge.taken = true
        badge.gui.Enabled = plr:GetAttribute("Throwing") ~= true
        badge.nick.Text = pen:GetAttribute("OwnerName") or ""
        local owner = Players:GetPlayerByUserId(ownerId)
        local stats = owner and owner:FindFirstChild("leaderstats")
        local rate = stats and stats:FindFirstChild("$/s")
        badge.income.Text = rate and ("$%s/s"):format(short(rate.Value)) or ""
        local wanted = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(ownerId)
        if badge.face.Image ~= wanted then badge.face.Image = wanted end
    elseif badge then
        badge.taken = false
        badge.gui.Enabled = false
    end

    local penSign = pen:FindFirstChild("Sign")
    if penSign then
        setVisible(penSign, mine)
    end
    if mill then
        local millSign = mill:FindFirstChild("Sign")
        if millSign then
            setVisible(millSign, mine)
        end

        local shown = mine or mill:GetAttribute("Running") == true
        for _, p in ipairs(mill:GetDescendants()) do
            if not (millSign and p:IsDescendantOf(millSign)) then
                showMillPart(p, shown)
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local throwing = plr:GetAttribute("Throwing") == true
    for pen, badge in pairs(badges) do
        local want = badge.taken == true and not throwing
        if badge.gui.Enabled ~= want then badge.gui.Enabled = want end
        if not pen.Parent then
            badges[pen] = nil
        elseif badge.gui.Enabled and badge.anchor.Parent then
            local dist = (cam.CFrame.Position - badge.anchor.Position).Magnitude
            local k = math.clamp(BADGE_REF / math.max(dist, 1), BADGE_MIN, BADGE_MAX)
            badge.gui.Size = UDim2.fromOffset(math.floor(BADGE_W * k), math.floor(BADGE_H * k))
        end
    end
end)

mills.DescendantAdded:Connect(function(p)
    local mill = p
    while mill and mill.Parent ~= mills do mill = mill.Parent end
    if not mill then return end
    local pen = pens:FindFirstChild((mill.Name:gsub("^Mill_", "")))
    local mine = ownedByMe(pen)
    local sign = mill:FindFirstChild("Sign")
    if sign and p:IsDescendantOf(sign) then
        showSignPart(p, mine)
    else
        showMillPart(p, mine or mill:GetAttribute("Running") == true)
    end
end)
pens.DescendantAdded:Connect(function(p)
    local pen = p
    while pen and pen.Parent ~= pens do pen = pen.Parent end
    if not pen then return end
    local sign = pen:FindFirstChild("Sign")
    if sign and p:IsDescendantOf(sign) then
        showSignPart(p, ownedByMe(pen))
    end
end)

task.spawn(function()
    local lastKey, lastFull = {}, {}
    while true do
        local now = os.clock()
        for _, pen in ipairs(pens:GetChildren()) do
            local mill = mills:FindFirstChild("Mill_" .. pen.Name)
            local key = tostring(pen:GetAttribute("OwnerUserId")) .. "|" .. tostring(pen:GetAttribute("OwnerName"))
                .. "|" .. tostring(mill and mill:GetAttribute("Running"))
            if key ~= lastKey[pen] or now - (lastFull[pen] or 0) > 3 then
                lastKey[pen] = key
                lastFull[pen] = now
                local ok, err = pcall(updatePen, pen)
                if not ok then warn("[PlotClient] " .. pen.Name .. ": " .. tostring(err)) end
            end
        end
        task.wait(0.2)
    end
end)
