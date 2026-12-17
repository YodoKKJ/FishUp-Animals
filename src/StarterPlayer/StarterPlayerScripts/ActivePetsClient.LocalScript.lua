local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Nest")

local K = UIKit.Palette
local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromRGB(255, 236, 30)

local money = Cfg.fmtMoney

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("ActivePetsGui", math.huge)
local shell = gui:WaitForChild("ActivePets")
local scale = shell:FindFirstChildOfClass("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local footer = frame:WaitForChild("Footer")
local body = frame:WaitForChild("List")
local template = body:WaitForChild("PetTemplate")
local empty = frame:FindFirstChild("Empty")
local title = header:FindFirstChild("Title")

template.Visible = false
if empty then empty.Text = "No pets on your plot\nPress EQUIP BEST or place pets" end
UIKit.adoptBlock(frame)

local _, _, upgradeText, upgradeTone = UIKit.adoptButton(footer:WaitForChild("Upgrade"), {
    tone = K.ready,
    onClick = function() remote:FireServer("upgradePlot") end,
})

local shut
local hide = header:FindFirstChild("Close")
if hide then
    UIKit.adoptButton(hide, { tone = K.close, onClick = function() if shut then shut() end end })
end

local best = shell:FindFirstChild("EquipBest", true)
if best then
    UIKit.adoptButton(best, { tone = K.inProgress, onClick = function() remote:FireServer("equipBest") end })
end

local state = { count = 0, cap = 3, level = 1, maxLevel = 12, price = 0 }

local function paintHeader()
    if title then
        title.RichText = true
        title.Text = ('My Pets <font color="#FFE33C">%d/%d</font>'):format(state.count, state.cap)
    end
    if state.level >= state.maxLevel then
        upgradeText("MAX LEVEL")
        upgradeTone(K.lock)
    else
        upgradeText(("+1 EQUIP [%s]"):format(money(state.price)))
        upgradeTone(K.ready)
    end
end
paintHeader()

local function tilesFrame()
    for _, g in ipairs(plr.PlayerGui:GetChildren()) do
        if g:IsA("ScreenGui") and g ~= gui then
            local t = g:FindFirstChild("RightTiles")
            if t then return t, g end
        end
    end
end

local function place()
    local tiles, tilesGui = tilesFrame()
    if tiles then
        gui.IgnoreGuiInset = tilesGui.IgnoreGuiInset
        local cam = workspace.CurrentCamera
        frame.Size = UDim2.fromOffset(frame.Size.X.Offset, cam.ViewportSize.Y < 560 and 391 or 601)
        shell.Size = frame.Size
        scale.Scale = require(RS.Shared.MenuScale).compute(frame.Size.X.Offset + 20, frame.Size.Y.Offset + 39, cam.ViewportSize, game:GetService("GuiService"):GetGuiInset().Y)

        local homeAnchor = tiles:GetAttribute("HomeAnchor")
        local homeOffset = tiles:GetAttribute("HomeOffsetX")
        local ax = typeof(homeAnchor) == "Vector2" and homeAnchor.X or tiles.AnchorPoint.X
        local ox = type(homeOffset) == "number" and homeOffset or tiles.Position.X.Offset
        local w = tiles.AbsoluteSize.X
        local right = tilesGui.AbsoluteSize.X * tiles.Position.X.Scale + ox + (1 - ax) * w
        right += tilesGui.AbsolutePosition.X - gui.AbsolutePosition.X
        shell.Position = UDim2.new(0, math.floor(right), 0.5, 20 * scale.Scale)
        local touch = plr.PlayerGui:FindFirstChild("TouchGui")
        local jump = touch and touch.Enabled and touch:FindFirstChild("JumpButton", true)
        if jump and jump.Visible and jump.AbsoluteSize.Y > 0 then
            local s = scale.Scale
            local fh = frame.Size.Y.Offset
            local absRight = gui.AbsolutePosition.X + right
            local jx, jw = jump.AbsolutePosition.X, jump.AbsoluteSize.X
            local overlapsX = jx < absRight and jx + jw > absRight - frame.Size.X.Offset * s
            local jumpTop = jump.AbsolutePosition.Y - 8
            local centre = gui.AbsolutePosition.Y + gui.AbsoluteSize.Y / 2 + 20 * s
            if overlapsX and centre + fh * s / 2 > jumpTop then
                local room = jumpTop - (gui.AbsolutePosition.Y + 6)
                s = math.min(s, math.max(room, 1) / (fh + 39))
                scale.Scale = s
                centre = jumpTop - fh * s / 2
                shell.Position = UDim2.new(0, math.floor(right), 0, math.floor(centre - gui.AbsolutePosition.Y))
            end
        end
    end
end

local function sidePanelOpen()
	for _, pair in ipairs({ { "ActivePetsGui", "ActivePets" } }) do
        local g = plr.PlayerGui:FindFirstChild(pair[1])
        local s = g and g:FindFirstChild(pair[2])
        if s and s.Visible then return true end
    end
    return false
end

local function setTiles(on)
    local tiles = tilesFrame()
    if tiles then tiles.Visible = on end
end

local function restoreTiles()
    if not sidePanelOpen() then setTiles(true) end
end

local ids = setmetatable({}, { __mode = "k" })
local nextId = 0
local function idOf(model)
    if not ids[model] then
        nextId += 1
        ids[model] = nextId
    end
    return ids[model]
end

local function myPets()
    local out = {}
    local map = workspace:FindFirstChild("GameWorld")
    local folder = map and map:FindFirstChild("PlacedAnimals")
    if not folder then return out end
    for _, m in ipairs(folder:GetChildren()) do
        if m:GetAttribute("OwnerUserId") == plr.UserId then table.insert(out, m) end
    end
    table.sort(out, function(a, b)
        local ia, ib = tonumber(a:GetAttribute("Income")) or 0, tonumber(b:GetAttribute("Income")) or 0
        if ia ~= ib then return ia > ib end
        return idOf(a) < idOf(b)
    end)
    return out
end

local function preview(vp, model)
    pcall(function()
        local pivot = model:GetPivot()
        local root = model:FindFirstChild(model:GetAttribute("RootPart") or "", true)
        local tip
        for _, name in ipairs({ "nose", "snout", "muzzle", "beak", "head" }) do
            for _, p in ipairs(model:GetDescendants()) do
                if p:IsA("BasePart") and p ~= root and p.Name:lower() == name then tip = p break end
            end
            if tip then break end
        end
        if root and root:IsA("BasePart") then
            local front = root.CFrame.LookVector
            if tip then front = tip.Position - root.Position end
            front = Vector3.new(front.X, 0, front.Z)
            if front.Magnitude > 1e-3 then
                pivot = CFrame.lookAt(root.Position, root.Position + front.Unit)
            end
        end
        local copy = Instance.new("Model")
        for _, p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") then
                local c = p:Clone()
                for _,child in ipairs(c:GetChildren()) do
                if not (child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then child:Destroy() end
            end
                c.Anchored = true
                c.CFrame = pivot:ToObjectSpace(p.CFrame)
                c.Parent = copy
            end
        end
        if #copy:GetChildren() == 0 then error("no parts streamed in") end

        require(RS.Shared.AssetQueue).want(copy)
        copy.Parent = vp
        local cf, size = copy:GetBoundingBox()
        local dist = math.max(size.X, size.Y, size.Z) * 1.45 + 0.4
        local cam = Instance.new("Camera")
        cam.FieldOfView = 40

        local eye = Vector3.new(0.55, 0.3, -1).Unit
        cam.CFrame = CFrame.lookAt(cf.Position + eye * dist, cf.Position)
        cam.Parent = vp
        vp.CurrentCamera = cam
    end)
end

local rowIncome = setmetatable({}, { __mode = "k" })

local TIER_TONE = {
    Color3.fromRGB(20, 200, 200), Color3.fromRGB(60, 200, 40),
    Color3.fromRGB(40, 140, 255), Color3.fromRGB(255, 190, 20),
}

local RAYS_IMAGE = "rbxassetid://75235337881072"
local function paintRow(row, tier)
    local base = TIER_TONE[tonumber(tier) or 1] or TIER_TONE[1]
    local bh, bs = base:ToHSV()
    local tone = Color3.fromHSV(bh, math.max(bs, 0.92), 1)
    row.BackgroundTransparency = 0
    local studs = row:FindFirstChild("Studs")
    if studs and studs:IsA("ImageLabel") then
        studs.TileSize = UDim2.fromOffset(20, 20)
        studs.ImageTransparency = 0.45
    end
    local glow = row:FindFirstChild("Glow")
    if glow then glow.Visible = false end
    local pic = row:FindFirstChild("Pet")
    if pic and not row:FindFirstChild("RaysClip") then
        local clip = Instance.new("Frame")
        clip.Name = "RaysClip"
        clip.BackgroundTransparency = 1
        clip.ClipsDescendants = true
        clip.Position = UDim2.fromOffset(4, 4)
        clip.Size = UDim2.new(0, 104, 1, -8)
        clip.ZIndex = 17
        local rays = Instance.new("ImageLabel")
        rays.Name = "Rays"
        rays.BackgroundTransparency = 1
        rays.Image = RAYS_IMAGE
        rays.ImageColor3 = tone:Lerp(WHITE, 0.3)
        rays.ImageTransparency = 0.5
        rays.AnchorPoint = Vector2.new(0.5, 0.5)
        rays.Position = UDim2.fromScale(0.5, 0.5)
        rays.Size = UDim2.fromOffset(150, 150)
        rays.ZIndex = 17
        rays.Parent = clip
        clip.Parent = row
    end
    local g = row:FindFirstChild("Gradient") or row:FindFirstChildOfClass("UIGradient")
    if g then
        g.Enabled = true
        g.Rotation = 90
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, tone:Lerp(WHITE, 0.14)),
            ColorSequenceKeypoint.new(0.4, tone),
            ColorSequenceKeypoint.new(1, tone:Lerp(Color3.new(0, 0, 0), 0.1)),
        })
        local rim = row:FindFirstChild("LightRimFrame")
        local rs = rim and rim:FindFirstChildOfClass("UIStroke")
        if rs then
            rs.Color = WHITE
            local sg = rs:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
            local pts = {}
            for _, k in ipairs(g.Color.Keypoints) do
                table.insert(pts, ColorSequenceKeypoint.new(k.Time, k.Value:Lerp(WHITE, 0.3)))
            end
            sg.Color = ColorSequence.new(pts)
            sg.Rotation = 90
            sg.Parent = rs
        end
    end
end

local function incomeText(model)
    return ('%s<font color="#FFFFFF">/s</font>'):format(money(tonumber(model:GetAttribute("EffectiveIncome")) or tonumber(model:GetAttribute("Income")) or 0))
end

local function buildRow(model, order)
    local holder = template:Clone()
    holder.Name = "Pet_" .. idOf(model)
    holder:SetAttribute("IsTemplate", nil)
    holder.LayoutOrder = order
    holder.Visible = true
    holder.Parent = body

    local row = holder:FindFirstChild("Row")
    if not row then return end
    local vp = row:FindFirstChild("Pet")
    if vp then preview(vp, model) end

    local tier = tonumber(model:GetAttribute("AnimalTier")) or 1
    paintRow(row, tier)
    local tierInfo = Cfg.TIERS[tier]
    local rarity = row:FindFirstChild("Rarity")
    if rarity then
        rarity.Text = tostring(model:GetAttribute("Rarity") or (tierInfo and tierInfo.name) or ""):upper()
        rarity.TextColor3 = WHITE
    end
    local sizeText = row:FindFirstChild("Size")
    if sizeText then
        local sizeInfo = Cfg.SIZES[tonumber(model:GetAttribute("AnimalSize")) or 0]
        sizeText.Text = sizeInfo and sizeInfo.name:upper() or ""
        sizeText.TextColor3 = Color3.fromRGB(255, 246, 170)
    end
    local petName = row:FindFirstChild("PetName")
    if petName then
        petName.Text = tostring(model:GetAttribute("Species") or model.Name)
    end
    local income = row:FindFirstChild("Income")
    if income then
        income.RichText = true
        income.Text = incomeText(model)
        income.TextColor3 = YELLOW
        rowIncome[model] = income
    end
    local unequip = row:FindFirstChild("Unequip")
    if unequip then
        UIKit.adoptButton(unequip, {
            tone = K.close,
            onClick = function() remote:FireServer("unequipPet", model) end,
        })
    end
end

local lastSig = ""

local function refresh(force)
    local list = myPets()
    local parts = {}
    for _, m in ipairs(list) do table.insert(parts, idOf(m)) end
    local sig = table.concat(parts, ",")
    if force or sig ~= lastSig then
        local changed = sig ~= lastSig
        lastSig = sig
        for _, c in ipairs(body:GetChildren()) do
            if c:IsA("GuiObject") and c ~= template then c:Destroy() end
        end
        for i, m in ipairs(list) do buildRow(m, i) end
        if empty then empty.Visible = #list == 0 end

        state.count = #list
        paintHeader()
        if changed then remote:FireServer("petsState") end
    end
end

local synced = false

remote.OnClientEvent:Connect(function(action, data)
    if action == "pets" and type(data) == "table" then
        synced = true
        state.count = tonumber(data.count) or state.count
        state.cap = tonumber(data.cap) or state.cap
        state.level = tonumber(data.level) or state.level
        state.maxLevel = tonumber(data.maxLevel) or state.maxLevel
        state.price = tonumber(data.price) or 0
        paintHeader()
    end
end)

local isOpen = false
gui:SetAttribute("Open", false)

local function open()
    isOpen = true
    gui:SetAttribute("Open", true)
    place()
    refresh(true)
    remote:FireServer("petsState")
    shell.Visible = true
    setTiles(false)
    local target = scale.Scale
    scale.Scale = target * 0.85
    TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Scale = target }):Play()
end

function shut()
    isOpen = false
    gui:SetAttribute("Open", false)
    shell.Visible = false
    task.defer(restoreTiles)
end

ControllerNavigation.RegisterBack(shell, shut)

local bus = RS.Remotes:WaitForChild("OpenPanel", 20)
if bus then
    bus.Event:Connect(function(id)
        if id == "ActivePets" then
            if isOpen then shut() else open() end
        elseif isOpen then
            shut()
        end
    end)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
    if not isOpen then return end
    acc += dt
    if acc < 0.3 then return end
    acc = 0
    place()
    refresh(false)
    if not synced then remote:FireServer("petsState") end
    for model, label in pairs(rowIncome) do
        if model.Parent and label.Parent then
            label.Text = incomeText(model)
        else
            rowIncome[model] = nil
        end
    end
end)
