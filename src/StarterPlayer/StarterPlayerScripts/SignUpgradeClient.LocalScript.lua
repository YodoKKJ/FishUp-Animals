local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local U = require(RS:WaitForChild("UpgradeConfig"))

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("PlotUpgrade")

local K = UIKit.Palette

local map = workspace:WaitForChild("GameWorld")
local pens = map:WaitForChild("SpawnPens", 120)
local mills = map:WaitForChild("Treadmills", 120)

local money = Cfg.fmtMoney

local function robuxText(n)
    n = tonumber(n) or 0
    if n >= 1000 then
        return (("%.1fK"):format(n / 1000):gsub("%.0K", "K"))
    end
    return tostring(n)
end

local noteGui = pg:WaitForChild("UpgradeNotice", math.huge)
local note = noteGui:WaitForChild("Note")
note.Visible = false
local NOTE_INK = note.TextColor3
local noteToken = 0
local function say(text, colour)
    noteToken += 1
    local mine = noteToken
    note.RichText = true
    note.Text = text
    note.TextColor3 = colour or NOTE_INK
    note.Visible = true
    task.delay(2.4, function()
        if noteToken == mine then note.Visible = false end
    end)
end

remote.OnClientEvent:Connect(function(action, data)
    if action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
        say(tostring(data))
    elseif action == "noProduct" then
        say(tostring(data) .. " - not available right now")
    elseif action == "upgraded" and type(data) == "table" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("upgrade")
        local def = U[data.kind]
        say(('%s upgraded to <font color="#47FF29">Level %d</font>!'):format(def and def.name or "Plot", tonumber(data.level) or 0), Color3.new(1, 1, 1))
    end
end)

local signs = {}
local faces = {}

local function destroySign(kind)
    local s = signs[kind]
    if not s then return end
    for _, f in ipairs(s.faces) do
        f.gui.Enabled = false
        f.gui.Adornee = nil
    end
    s.alert.Enabled = false
    s.alert.Adornee = nil
    signs[kind] = nil
end

local function faceOf(kind)
    if faces[kind] then return faces[kind] end
    local def = U[kind]
    local gui = pg:WaitForChild("UpgradeSign_" .. kind)
    gui.Enabled = false
    gui.Title.Text = def.title
    local cash = gui:WaitForChild("CashPrice")
    local _, _, _, setCashTone = UIKit.adoptButton(cash, {
        tone = K.ready,
        onClick = function() remote:FireServer("buy", kind) end,
    })
    cash.Icon.Image = def.icon
    local robux = gui:WaitForChild("Robux")
    UIKit.adoptButton(robux, {
        tone = K.prize,
        onClick = function() remote:FireServer("robux", kind) end,
    })
    faces[kind] = {
        gui = gui, levels = gui.Levels,
        cash = cash, cashText = cash.Value, setCashTone = setCashTone,
        robux = robux, robuxLabel = robux:FindFirstChild("Value", true),
    }
    return faces[kind]
end

local SIGN_FACE = {
    MILL = Enum.NormalId.Front,
    PEN = Enum.NormalId.Back,
}

local function buildSign(kind, board)
    local face = faceOf(kind)
    face.gui.Face = SIGN_FACE[kind] or Enum.NormalId.Front
    face.gui.Adornee = board
    face.gui.Enabled = true

    local alert = pg:WaitForChild("UpgradeAlert_" .. kind)
    alert.Adornee = board
    alert.StudsOffsetWorldSpace = Vector3.new(0, board.Size.Y / 2 + 2.2, 0)
    alert.Enabled = false
    local img = alert:WaitForChild("Icon")

    signs[kind] = { board = board, faces = { face }, alert = alert, img = img, affordable = nil }
    return signs[kind]
end

local function coins()
    local ls = plr:FindFirstChild("wallet")
    local c = ls and ls:FindFirstChild("Coins")
    return c and c.Value or 0
end

local function update(kind, holder, attr)
    local sign = holder and holder:FindFirstChild("Sign")
    local board = sign and sign:FindFirstChild("Board")
    local s = signs[kind]
    if not board then
        destroySign(kind)
        return
    end
    if s and s.board ~= board then
        destroySign(kind)
        s = nil
    end
    s = s or buildSign(kind, board)

    local maxLevel = U.maxLevel(kind)
    local level = math.clamp(math.floor(tonumber(holder:GetAttribute(attr)) or 1), 1, maxLevel)
    if level >= maxLevel then
        for _, f in ipairs(s.faces) do
            f.levels.Text = ("Level %d - Max"):format(level)
            f.cash.Visible = false
            f.robux.Visible = false
        end
        s.alert.Enabled = false
        return
    end
    local price = U.price(kind, level)
    local canPay = coins() >= price
    local toneChanged = s.affordable ~= canPay
    s.affordable = canPay
    for _, f in ipairs(s.faces) do
        f.cash.Visible = true
        f.robux.Visible = U.productId(kind, level) > 0
        f.levels.Text = ("Level %d > Level %d"):format(level, level + 1)
        f.cashText.Text = money(price)
        f.robuxLabel.Text = robuxText(U.robux(kind, level))
        if toneChanged then f.setCashTone(canPay and K.ready or K.close) end
    end
    s.alert.Enabled = canPay
end

local function myPlot()
    for _, pen in ipairs(pens:GetChildren()) do
        if pen:GetAttribute("OwnerUserId") == plr.UserId then
            return pen, mills:FindFirstChild("Mill_" .. pen.Name)
        end
    end
    return nil, nil
end

task.spawn(function()
    while true do
        local pen, mill = myPlot()
        update("PEN", pen, "PlotLevel")
        update("MILL", mill, "MillLevel")
        task.wait(0.25)
    end
end)

-- a light band sweeps across the sign every few seconds (SignShine frame made by jobs_signs.lua)
local SWEEP, EVERY = 1.1, 3.2
RunService.Heartbeat:Connect(function()
    local t = os.clock()
    local k = (t % EVERY) / SWEEP
    for _, f in pairs(faces) do
        local shine = f.gui.Enabled and f.gui:FindFirstChild("SignShine")
        local sweep = shine and shine:FindFirstChild("Sweep")
        if sweep then sweep.Offset = Vector2.new(k <= 1 and (-1 + 2 * k) or 1, 0) end
    end
    for _, s in pairs(signs) do
        if s.alert.Enabled then
            s.img.Position = UDim2.fromScale(0, -math.abs(math.sin(t * 4)) * 0.25)
        end
    end
end)
