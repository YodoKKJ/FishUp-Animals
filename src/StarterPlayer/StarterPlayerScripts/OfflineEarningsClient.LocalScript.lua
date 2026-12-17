local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Config = require(RS:WaitForChild("OfflineEarningsConfig"))
local shared = RS:WaitForChild("Shared")
local Notice = require(shared:WaitForChild("PlotEarningsNotice"))
local fmtMoney = require(RS:WaitForChild("GameConfig")).fmtMoney
local ui = Config.UI or {}

local gui = pg:WaitForChild(ui.GuiName or "OfflineEarningsGui")
gui.ScreenInsets = Enum.ScreenInsets[ui.ScreenInsets or "CoreUISafeInsets"]
local canvas, row, label, scale = Notice.GetParts(gui)
assert(canvas and row and label and scale, "Offline earnings GUI is incomplete")
row.Visible = false
gui.Enabled = true

local pens = workspace:WaitForChild("GameWorld"):WaitForChild("SpawnPens", 120)
if not pens then return end

local connections = {}
local penConnections = {}
local ownPen, bounds
local geometryDirty = true

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function hide()
    row.Visible = false
end

local function findOwnPen()
    local chosen
    for _, pen in ipairs(pens:GetChildren()) do
        if pen:IsA("Model") and pen:GetAttribute("OwnerUserId") == player.UserId then
            chosen = pen
            break
        end
    end
    if chosen ~= ownPen then
        ownPen = chosen
        bounds = nil
        geometryDirty = true
        hide()
    end
end

local function watchPen(pen)
    if penConnections[pen] or not pen:IsA("Model") then return end
    local list = {}
    penConnections[pen] = list
    table.insert(list, pen:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
        findOwnPen()
        if pen == ownPen then geometryDirty = true end
    end))
    table.insert(list, pen:GetAttributeChangedSignal("PlotLevel"):Connect(function()
        if pen == ownPen then geometryDirty = true end
    end))
    for _, signal in ipairs({ pen.ChildAdded, pen.ChildRemoved }) do
        table.insert(list, signal:Connect(function()
            if pen == ownPen then geometryDirty = true end
        end))
    end
end

for _, pen in ipairs(pens:GetChildren()) do watchPen(pen) end
connect(pens.ChildAdded, function(pen)
    watchPen(pen)
    findOwnPen()
end)
connect(pens.ChildRemoved, function(pen)
    local list = penConnections[pen]
    if list then for _, c in ipairs(list) do c:Disconnect() end end
    penConnections[pen] = nil
    findOwnPen()
end)
findOwnPen()

local amountValid = false
local function updateAmount()
    local amount = player:GetAttribute("OfflineEarningsPerDay")
    amountValid = type(amount) == "number" and amount == amount and amount >= 0 and amount < math.huge
    if amountValid then
        Notice.SetAmount(gui, fmtMoney(amount), Config)
    else
        hide()
    end
end
connect(player:GetAttributeChangedSignal("OfflineEarningsPerDay"), updateAmount)
connect(player:GetAttributeChangedSignal("OfflineEarningsReady"), hide)
connect(player.CharacterRemoving, hide)
updateAmount()

local function menuOpen()
    local blur = Lighting:FindFirstChild("PanelBlur")
    local bag = pg:FindFirstChild("PetBag")
    local panel = bag and bag:FindFirstChild("Panel")
    return GuiService.MenuIsOpen
        or pg:GetAttribute("HotbarMenuOpen") == true
        or pg:GetAttribute("ControllerMenuOpen") == true
        or (blur and blur.Enabled and blur.Size > 0)
        or (bag and bag.Enabled and panel and panel.Visible)
end

local function fit()
    local camera = workspace.CurrentCamera
    if not camera then return false end
    local area = canvas.AbsoluteSize
    if area.X <= 0 or area.Y <= 0 then return false end
    local naturalWidth = math.max(1, row.Size.X.Offset)
    local k = math.min(1, (area.X - (ui.HorizontalMargin or 18) * 2) / naturalWidth,
        (ui.MaxWidth or 840) / naturalWidth)
    k = math.max(0.1, k)
    scale.Scale = k
    local top = ui.TopMargin or 6
    if ui.ScreenInsets == "DeviceSafeInsets" then
        local inset = GuiService:GetGuiInset()
        local origin = canvas.AbsolutePosition + inset
        local halfWidth = naturalWidth * k * 0.5
        local left = origin.X + area.X * 0.5 - halfWidth
        local right = left + halfWidth * 2
        local height = row.Size.Y.Offset * k
        local gap = 6
        local free = GuiService.TopbarInset
        if free.Width > 0 and free.Height > 0
            and origin.Y + top < free.Max.Y and origin.Y + top + height > free.Min.Y
            and (left < free.Min.X + gap or right > free.Max.X - gap) then
            top = math.max(top, free.Max.Y - origin.Y + gap)
        end
        local topbarGui = pg:FindFirstChild("GameTopbar")
        local bar = topbarGui and topbarGui.Enabled and topbarGui:FindFirstChild("Topbar")
        if bar and bar.Visible then
            for _, groupName in ipairs({ "Left", "Right" }) do
                local group = bar:FindFirstChild(groupName)
                if group and group.Visible then
                    for _, button in ipairs(group:GetChildren()) do
                        if button:IsA("GuiButton") and button.Visible then
                            local p, size = button.AbsolutePosition + inset, button.AbsoluteSize
                            if left < p.X + size.X + gap and right > p.X - gap
                                and origin.Y + top < p.Y + size.Y + gap
                                and origin.Y + top + height > p.Y - gap then
                                top = math.max(top, p.Y + size.Y - origin.Y + gap)
                            end
                        end
                    end
                end
            end
        end
    end
    row.AnchorPoint = Vector2.new(0.5, 0)
    row.Position = UDim2.fromOffset(area.X * 0.5, top)
    return true
end

local geometryElapsed = 0
local tickElapsed = 0
connect(RunService.Heartbeat, function(dt)
    tickElapsed += dt
    if tickElapsed < 0.1 then return end
    dt, tickElapsed = tickElapsed, 0
    geometryElapsed += dt
    if geometryElapsed >= 0.5 then
        geometryElapsed = 0
        geometryDirty = true
        findOwnPen()
    end
    if ownPen and geometryDirty then
        bounds = Notice.Measure(ownPen, Config)
        geometryDirty = false
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local show = amountValid and player:GetAttribute("OfflineEarningsReady") == true
        and ownPen and ownPen.Parent == pens and ownPen:GetAttribute("OwnerUserId") == player.UserId
        and humanoid and humanoid.Health > 0 and root and Notice.Contains(bounds, root.Position)
        and not menuOpen()
    if show then show = fit() end
    row.Visible = show and true or false
end)

connect(script.Destroying, function()
    hide()
    for _, c in ipairs(connections) do c:Disconnect() end
    for _, list in pairs(penConnections) do
        for _, c in ipairs(list) do c:Disconnect() end
    end
end)
