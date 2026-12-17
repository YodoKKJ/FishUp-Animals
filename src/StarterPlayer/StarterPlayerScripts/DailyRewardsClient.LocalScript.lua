local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local D = require(RS:WaitForChild("DailyConfig"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Settings = require(RS:WaitForChild("Shared"):WaitForChild("Config"))

local plr = Players.LocalPlayer
local K = UIKit.Palette
local remotes = RS:WaitForChild("Remotes")
local remote = remotes:WaitForChild("DailyRewards")

local screen = plr:WaitForChild("PlayerGui"):WaitForChild("DailyRewardsPanel", math.huge)
local root = screen:WaitForChild("Daily")
local _, panel = UIKit.adoptWindow(root)
local note = root:FindFirstChild("Note")

local ORANGE = { hi = Color3.fromRGB(255, 186, 77), base = Color3.fromRGB(255, 138, 0), sh = Color3.fromRGB(184, 90, 0) }

local noteToken = 0
local function say(text, colour)
    if not note then return end
    noteToken += 1
    local mine = noteToken
    note.Text = text
    note.TextColor3 = colour or Color3.new(1, 1, 1)
    note.Visible = true
    task.delay(3, function()
        if noteToken == mine then note.Visible = false end
    end)
end

local function clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    local h, m, s = seconds // 3600, seconds % 3600 // 60, seconds % 60
    if h > 0 then return h .. "h " .. m .. "m" end
    if m > 0 then return m .. "m " .. s .. "s" end
    return s .. "s"
end

local function amountText(i)
    local def = D.Days[i]
    if def.Kind == "Speed" then return "+" .. Cfg.fmtShort(D.Amount(i, plr)) .. " XP" end
    if def.Kind == "Coins" then return "+" .. Cfg.fmtMoney(D.Amount(i, plr)) end
    if def.Kind == "Pet" then
        if def.Species then return D.PetName(def) end
        local tier = Cfg.TIERS[def.Tier or #Cfg.TIERS]
        return (tier and tier.name or "Legendary") .. " Pet"
    end
    return ""
end

local function state()
    local day = plr:GetAttribute("DailyDay") or 1
    local nextAt = plr:GetAttribute("DailyNext") or 0
    local left = nextAt - workspace:GetServerTimeNow()
    return day, left <= 0, left
end

local cards = {}
local function click(i)
    local day, ready, left = state()
    if i < day then return end
    if i > day then say("Unlocks on day " .. i .. "!", Color3.fromRGB(255, 120, 120)) return end
    if not ready then say("Next reward in " .. clock(left), Color3.fromRGB(255, 186, 77)) return end
    remote:FireServer("Claim")
end

for i in ipairs(D.Days) do
    local card = root:WaitForChild("Day" .. i)
    local button = card:WaitForChild("Button")
    local _, _, setText, setTone = UIKit.adoptButton(button, { tone = K.ready, onClick = function() click(i) end })
    local border = button:FindFirstChild("BtnBorder")
    cards[i] = {
        Amount = card:WaitForChild("Amount"),
        Claimed = card:WaitForChild("Claimed"),
        Rim = border and border:FindFirstChild("BtnRim"),
        SetText = setText,
        SetTone = setTone,
    }
end

local Mutations = require(RS:WaitForChild("MutationConfig"))
local MutationText = require(RS:WaitForChild("MutationText"))
local Paint = require(RS:WaitForChild("AnimalPaint"))

local function animalLibrary(timeout)
    local t0 = os.clock()
    repeat
        local lib = workspace:FindFirstChild("AnimalLibrary") or RS:FindFirstChild("AnimalLibrary")
        if lib then return lib end
        task.wait(0.5)
    until os.clock() - t0 > timeout
    return nil
end
local function petPreview(card, def)
    local icon = card:FindFirstChild("Icon")
    if not (icon and def.Species and def.Zone) then return end
    local amount = card:FindFirstChild("Amount")
    if amount then
        amount.TextScaled = true
        local c = amount:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
        c.MaxTextSize = 28
        c.Parent = amount
        if def.Mutation and not card:FindFirstChild("Mutation") then
            local mut = amount:Clone()
            mut.Name = "Mutation"
            mut.Text = def.Mutation:upper()
            mut.Size = UDim2.new(amount.Size.X.Scale, amount.Size.X.Offset, 0, 24)
            mut.Position = amount.Position - UDim2.fromOffset(0, 22)
            mut.Parent = card
            MutationText.style(mut, def.Mutation)
        end
    end
    task.spawn(function()
        local lib = animalLibrary(60)
        local zone = lib and lib:WaitForChild("Zone" .. def.Zone, 60)
        local src = zone and zone:WaitForChild(def.Species, 60)
        if not (src and icon.Parent) then return end
        local base = icon:FindFirstChild("Face")
        local z = base and base.ZIndex or icon.ZIndex + 1
        for _, c in ipairs(icon:GetChildren()) do
            if c:IsA("ImageLabel") then c.Visible = false end
        end
        local proto = src:Clone()
        for _, d in ipairs(proto:GetDescendants()) do
            if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") then d:Destroy() end
        end
        pcall(Paint.paint, proto, def.Tier or 1)
        if def.Mutation then pcall(Mutations.apply, proto, def.Mutation) end
        proto:PivotTo(CFrame.new())
        local cf = proto:GetBoundingBox()
        local look = cf.Position
        local iconW = math.max(icon.Size.X.Offset, 1)
        local aspect = math.max(1.15 * iconW, card.Size.X.Offset - 6) / (1.4 * math.max(icon.Size.Y.Offset, 1))
        local tanV = math.tan(math.rad(15))
        local tanH = tanV * aspect
        local back = Vector3.new(0.5, 0.3, -0.81).Unit
        local frame = CFrame.lookAt(look + back, look)
        local need = 0
        for _, part in ipairs(proto:GetDescendants()) do
            if part:IsA("BasePart") and part.Transparency < 1 then
                local h = part.Size / 2
                for _, sx in ipairs({ -1, 1 }) do
                    for _, sy in ipairs({ -1, 1 }) do
                        for _, sz in ipairs({ -1, 1 }) do
                            local p = part.CFrame * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z) - look
                            local x, y, z = p:Dot(frame.RightVector), p:Dot(frame.UpVector), p:Dot(back)
                            need = math.max(need, z + math.abs(x) / tanH, z + math.abs(y) / tanV)
                        end
                    end
                end
            end
        end
        local dist = need * 1.03 * (def.Zoom or 1)
        local camCF = CFrame.lookAt(look + back * dist, look)
        local function view(name, dx, dy, black)
            local vp = Instance.new("ViewportFrame")
            vp.Name = name
            vp.BackgroundTransparency = 1
            vp.Size = UDim2.fromScale(math.max(1.15, (card.Size.X.Offset - 6) / iconW), 1.4)
            vp.AnchorPoint = Vector2.new(0.5, 0.5)
            vp.Position = UDim2.new(0.5, dx, 0.5, dy)
            vp.ZIndex = black and z - 1 or z
            vp.Ambient = Color3.fromRGB(200, 200, 200)
            vp.LightColor = Color3.new(1, 1, 1)
            if black then vp.ImageColor3 = Color3.new(0, 0, 0) end
            local m = proto:Clone()
            m.Parent = vp
            local cam = Instance.new("Camera")
            cam.FieldOfView = 30
            cam.CFrame = camCF
            cam.Parent = vp
            vp.CurrentCamera = cam
            vp.Parent = icon
        end
        view("PetModel", 0, 0, false)
        proto:Destroy()
    end)
end

local rgb = Color3.fromRGB
local function toneOf(i, def)
    if typeof(def.CardColor) == "Color3" then return def.CardColor end
    if i == #D.Days then return rgb(255, 176, 20) end
    if def.Kind == "Coins" then return rgb(46, 214, 70) end
    if def.Kind == "Speed" then return rgb(30, 140, 255) end
    return rgb(255, 60, 60)
end
local function paintCard(card, tone)
    local h, s = tone:ToHSV()
    tone = Color3.fromHSV(h, math.max(s, 0.8), 1)
    local g = card:FindFirstChild("Gradient")
    if g then
        g.Enabled = true
        g.Rotation = 90
        g.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, tone:Lerp(Color3.new(1, 1, 1), 0.16)),
            ColorSequenceKeypoint.new(0.28, tone),
            ColorSequenceKeypoint.new(1, tone:Lerp(Color3.new(0, 0, 0), 0.1)),
        })
    end
    local studs = card:FindFirstChild("Studs")
    if studs then studs.ImageTransparency = 0.3 end
    local rim = card:FindFirstChild("LightRimFrame")
    local rs = rim and rim:FindFirstChildOfClass("UIStroke")
    if rs and g then
        rs.Color = Color3.new(1, 1, 1)
        local sg = rs:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
        local pts = {}
        for _, k in ipairs(g.Color.Keypoints) do
            table.insert(pts, ColorSequenceKeypoint.new(k.Time, k.Value:Lerp(Color3.new(1, 1, 1), 0.3)))
        end
        sg.Color = ColorSequence.new(pts)
        sg.Rotation = g.Rotation
        sg.Parent = rs
    end
end

local RAYS_IMAGE = "rbxassetid://75235337881072"
local RAY_SPEED = 8
local rays = {}
local function glowUnder(card, tone)
    local icon = card:FindFirstChild("Icon")
    if not icon or card:FindFirstChild("RaysClip") then return end
    local holder = Instance.new("Frame")
    holder.Name = "RaysClip"
    holder.BackgroundTransparency = 1
    holder.ClipsDescendants = true
    holder.Position = UDim2.fromOffset(4, 4)
    holder.Size = UDim2.new(1, -8, 1, -8)
    holder.ZIndex = 17
    local img = Instance.new("ImageLabel")
    img.Name = "Rays"
    img.BackgroundTransparency = 1
    img.Image = RAYS_IMAGE
    img.ImageColor3 = tone and tone:Lerp(Color3.new(1, 1, 1), 0.3) or Color3.new(1, 1, 1)
    img.ImageTransparency = tone and 0.5 or 0.78
    img.AnchorPoint = Vector2.new(0.5, 0.5)
    local side = icon.Size.Y.Offset * 2.4
    img.Position = UDim2.new(0.5, 0, 0, icon.Position.Y.Offset + icon.Size.Y.Offset / 2 - 4)
    img.Size = UDim2.fromOffset(side, side)
    img.ZIndex = 17
    img.Parent = holder
    holder.Parent = card
    table.insert(rays, img)
    icon.ZIndex = 18
    local button = card:FindFirstChild("Button")
    if button and button.ZIndex < 19 then button.ZIndex = 19 end
end

for i, def in ipairs(D.Days) do
    local card = root:FindFirstChild("Day" .. i)
    if card then
        paintCard(card, toneOf(i, def))
        glowUnder(card, toneOf(i, def))
        if def.Kind == "Pet" then petPreview(card, def) end
    end
end

local BIG = Settings.DailyBigReward or {}
local bigCard = BIG.Enabled ~= false and root:FindFirstChild("Day" .. #D.Days) or nil
local bigFx

local function centred(g)
    local a = g.AnchorPoint
    local size = g.Size
    g.Position = g.Position + UDim2.new(size.X.Scale * (0.5 - a.X), size.X.Offset * (0.5 - a.X), size.Y.Scale * (0.5 - a.Y), size.Y.Offset * (0.5 - a.Y))
    g.AnchorPoint = Vector2.new(0.5, 0.5)
end

if bigCard then
    local grad = bigCard:FindFirstChild("Gradient")
    local rim = bigCard:FindFirstChild("LightRimFrame")
    local rimStroke = rim and rim:FindFirstChildOfClass("UIStroke")
    local rimGrad = rimStroke and rimStroke:FindFirstChildOfClass("UIGradient")
    if grad then grad.Rotation = 35 end
    if rimGrad then rimGrad.Rotation = 35 end
    for _, r in ipairs(rays) do
        if r:IsDescendantOf(bigCard) then r.ImageColor3 = Color3.new(1, 1, 1) end
    end

    local pulses = {}
    for _, name in ipairs({ "Icon", "Amount" }) do
        local g = bigCard:FindFirstChild(name)
        if g and g:IsA("GuiObject") then
            centred(g)
            local sc = Instance.new("UIScale")
            sc.Name = "Pulse"
            sc.Parent = g
            table.insert(pulses, sc)
        end
    end

    local clip = Instance.new("Frame")
    clip.Name = "ShineClip"
    clip.BackgroundTransparency = 1
    clip.ClipsDescendants = true
    clip.Position = UDim2.fromOffset(4, 4)
    clip.Size = UDim2.new(1, -8, 1, -8)
    clip.ZIndex = 17
    local band = Instance.new("Frame")
    band.Name = "Shine"
    band.BorderSizePixel = 0
    band.BackgroundColor3 = Color3.new(1, 1, 1)
    band.Size = UDim2.fromScale(1, 1)
    band.ZIndex = 17
    band.Visible = false
    local bandGrad = Instance.new("UIGradient")
    bandGrad.Rotation = 20
    bandGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.38, 1),
        NumberSequenceKeypoint.new(0.5, 0.35),
        NumberSequenceKeypoint.new(0.62, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    bandGrad.Parent = band
    band.Parent = clip
    clip.Parent = bigCard

    local function rainbow(shift, lighten)
        local pts = {}
        for k = 0, 6 do
            local c = Color3.fromHSV((shift + k / 6) % 1, 0.72, 1)
            table.insert(pts, ColorSequenceKeypoint.new(k / 6, c:Lerp(Color3.new(1, 1, 1), lighten)))
        end
        return ColorSequence.new(pts)
    end

    local speed = BIG.Speed or 0.12
    local pulse = BIG.Pulse or 0.06
    local pulseTime = BIG.PulseTime or 1.4
    local every = BIG.ShineEvery or 2.6
    local sweep = math.min(BIG.ShineTime or 0.9, every)
    local claimed = bigCard:FindFirstChild("Claimed")
    local clockT, paintAcc = 0, 1

    bigFx = function(dt)
        clockT += dt
        paintAcc += dt
        if paintAcc >= 1 / 30 then
            paintAcc = 0
            local shift = (clockT * speed) % 1
            if grad then grad.Color = rainbow(shift, 0) end
            if rimGrad then rimGrad.Color = rainbow(shift, 0.35) end
        end
        local still = claimed and claimed.Visible
        local k = still and 1 or 1 + pulse * (0.5 - 0.5 * math.cos(clockT * 2 * math.pi / pulseTime))
        for _, sc in ipairs(pulses) do sc.Scale = k end
        local phase = clockT % every
        if still or phase > sweep then
            band.Visible = false
        else
            band.Visible = true
            local x = -1 + 2 * (phase / sweep)
            bandGrad.Offset = Vector2.new(x, 0)
        end
    end
    bigFx(0)
end

local function paint(c, text, tone)
    c.SetText(text)
    if c.Rim then c.Rim.BackgroundColor3 = tone.sh:Lerp(Color3.new(0, 0, 0), 0.35) end
    if c.Tone == tone then return end
    c.Tone = tone
    c.SetTone(tone)
    if c.Rim then c.Rim.BackgroundColor3 = tone.sh:Lerp(Color3.new(0, 0, 0), 0.35) end
end

local function render()
    local day, ready, left = state()
    for i, c in ipairs(cards) do
        c.Amount.Text = amountText(i)
        c.Claimed.Visible = i < day
        if i < day then paint(c, "Claimed", K.claimed)
        elseif i > day then paint(c, "Locked", K.lock)
        elseif ready then paint(c, "Claim!", K.ready)
        else paint(c, clock(left), ORANGE) end
    end
end

remote.OnClientEvent:Connect(function(kind, data)
    if kind ~= "Claimed" or type(data) ~= "table" then return end
    if data.Ok then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("reward")
        say("Day " .. tostring(data.Day) .. ": " .. tostring(data.Text), Color3.fromRGB(90, 240, 110))
    else
        local why = tostring(data.Text or "") require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
        say(why ~= "" and why or "Something went wrong. Please try again.", Color3.fromRGB(255, 80, 90))
    end
    render()
end)

for _, name in ipairs({ "DailyDay", "DailyNext", "DailyStreak" }) do
    plr:GetAttributeChangedSignal(name):Connect(function()
        if panel.isOpen() then render() end
    end)
end

local bus = remotes:WaitForChild("OpenPanel")
bus.Event:Connect(function(id)
    if id == "Daily" then
        if panel.isOpen() then
            panel.close()
        else
            render()
            panel.open()
        end
    elseif panel.isOpen() then
        panel.close()
    end
end)

local dailyTile
task.spawn(function()
    local tiles = plr:WaitForChild("PlayerGui"):WaitForChild("MenuTiles", math.huge)
    dailyTile = tiles:WaitForChild("LeftStack"):WaitForChild("DailyGroup"):WaitForChild("Daily")
end)
local notifyAcc = 1
local function notify(dt)
    notifyAcc += dt
    if notifyAcc < 1 or not dailyTile then return end
    notifyAcc = 0
    local _, ready = state()
    dailyTile:SetAttribute("Notify", plr:GetAttribute("DailyNext") ~= nil and ready)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
    notify(dt)
    if panel.isOpen() then
        for _, r in ipairs(rays) do r.Rotation = (r.Rotation + dt * RAY_SPEED) % 360 end
        if bigFx then bigFx(dt) end
    end
    acc += dt
    if acc < 0.5 or not panel.isOpen() then return end
    acc = 0
    render()
end)

render()
