local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local Cfg = require(RS:WaitForChild("GameConfig"))
local Sell = require(RS:WaitForChild("SellConfig"))

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Sell")

local K = UIKit.Palette
local ICON = Sell.ICON

local money = Cfg.fmtMoney

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("SellShopGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("SellShop")
local scale = shell:FindFirstChild("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local headIcon = header:FindFirstChild("Icon")
local headIconShadow = header:FindFirstChild("IconShadow")
local titleLabel = header:FindFirstChild("Title")
local closeBtn = header:WaitForChild("Close")
local grid = frame:WaitForChild("Grid")
local template = grid:WaitForChild("CardTemplate")
local empty = frame:FindFirstChild("Empty")
local bottom = frame:WaitForChild("Bottom")
local totalLabel = bottom:FindFirstChild("Total")
local toast = gui:FindFirstChild("Toast")

template.Visible = false

local function fit()
    local cam = workspace.CurrentCamera
    if not cam then return 0.8 end
    local s = require(RS.Shared.MenuScale).compute(frame.Size.X.Offset + 20, frame.Size.Y.Offset + 39, cam.ViewportSize, GuiService:GetGuiInset().Y, gui.IgnoreGuiInset)
    scale.Scale = s
    shell.AnchorPoint = Vector2.new(0.5, 0.5)
    shell.Position = UDim2.fromScale(0.5, 0.5)
    return s
end
fit()
do
    local function track(cam)
        if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
    end
    track(workspace.CurrentCamera)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        track(workspace.CurrentCamera)
        fit()
    end)
end

UIKit.adoptBlock(frame)
UIKit.tintOnHover(closeBtn, K.close)

local state = { tab = "Pets", selected = {}, items = {} }
local render

local _, _, setSellText, setSellTone = UIKit.adoptButton(bottom:WaitForChild("Sell"), {
    tone = K.lock,
    onClick = function()
        local tools = {}
        for _, it in ipairs(state.items) do
            if state.selected[it.tool] then table.insert(tools, it.tool) end
        end
        if #tools == 0 then
            for _, it in ipairs(state.items) do table.insert(tools, it.tool) end
        end
        if #tools == 0 then return end
        remote:FireServer("sell", "Pets", tools)
    end,
})

local function gather(tab)
    local list = {}
    for _, holder in ipairs({ plr:FindFirstChildOfClass("Backpack"), plr.Character }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") then
                    local zone, tier, size, kind
                    if (tab == nil or tab == "Pets") and t:GetAttribute("AnimalZone") then
                        zone, tier, size = t:GetAttribute("AnimalZone"), t:GetAttribute("AnimalTier"), t:GetAttribute("AnimalSize")
                        kind = "Pets"
                    end
					if zone then
                        table.insert(list, {
                            tool = t, kind = kind, zone = zone, tier = tier or 1, size = size or 1,
							income = Cfg.petIncome(zone, size or 1, tier or 1, t:GetAttribute("Luck")),
							price = Sell.price(zone, tier, size, t:GetAttribute("Luck")),
                        })
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.price == b.price then return a.tool.Name < b.tool.Name end
        return a.price > b.price
    end)
    return list
end

local PetPaint = require(RS:WaitForChild("AnimalPaint"))
local PetQueue = require(RS:WaitForChild("Shared"):WaitForChild("AssetQueue"))

local function preview(view, tool)
    local holder = Instance.new("Model")

    local handle = tool:FindFirstChild("Handle")
    for _, p in ipairs(tool:GetDescendants()) do
        if p:IsA("BasePart") then
            local c = p:Clone()
            for _,child in ipairs(c:GetChildren()) do
                if not (child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then child:Destroy() end
            end
            c.Anchored = true
            local rest = p:GetAttribute("RestOffset")
            if handle and typeof(rest) == "CFrame" then
                c.CFrame = handle.CFrame * rest
            end
            c.Parent = holder
        end
    end
    if #holder:GetChildren() == 0 then holder:Destroy() return end
    PetQueue.want(holder)
    holder.Parent = view

    local cf = holder:GetBoundingBox()
    local cam = Instance.new("Camera")
    cam.FieldOfView = 30
    local eye = Vector3.new(0.6, 0.35, 1).Unit
    local up = Vector3.yAxis

    local viewEye, viewUp = PetPaint.viewDir(holder:GetChildren(), tool)
    if viewEye then eye, up = viewEye, viewUp end
    local probe = CFrame.lookAt(cf.Position + eye * 10, cf.Position, up)
    local reach = 0
    for _, p in ipairs(holder:GetChildren()) do
        for dx = -1, 1, 2 do
            for dy = -1, 1, 2 do
                for dz = -1, 1, 2 do
                    local corner = (p.CFrame * CFrame.new(p.Size * Vector3.new(dx, dy, dz) / 2)).Position
                    local inCam = probe:PointToObjectSpace(corner)
                    reach = math.max(reach, math.abs(inCam.X), math.abs(inCam.Y))
                end
            end
        end
    end
    if reach <= 0 then reach = 1 end
    local dist = reach / math.tan(math.rad(cam.FieldOfView / 2)) * 1.1
    cam.CFrame = CFrame.lookAt(cf.Position + eye * dist, cf.Position, up)
    cam.Parent = view
    view.CurrentCamera = cam
end

local SIZE_KG = { 0.15, 0.6, 1.5, 4, 12, 40 }
local function weightOf(it)
    local saved = tonumber(it.tool:GetAttribute("WeightKg"))
    if saved then
        return (saved < 10) and ("%.2f kg"):format(saved) or ("%.1f kg"):format(saved)
    end
    local base = SIZE_KG[it.size] or 1
    local key = tostring(it.tool:GetAttribute("SaveKey") or it.tool.Name)
    local h = 0
    for i = 1, #key do h = (h * 31 + key:byte(i)) % 1000003 end
    local kg = base * (0.85 + (h % 31) / 100)
    return (kg < 10) and ("%.2f kg"):format(kg) or ("%.1f kg"):format(kg)
end

local CARD_BASE = template.BackgroundColor3
local templateStroke = template:FindFirstChildOfClass("UIStroke")
local STROKE_W = templateStroke and templateStroke.Thickness or 3
local INCOME_COLOUR = (template:FindFirstChild("Line") and template.Line.TextColor3) or Color3.fromRGB(96, 255, 84)

local function pickedColour()
    local c = template:GetAttribute("PickedColor")
    return typeof(c) == "Color3" and c or Color3.fromRGB(38, 92, 40)
end

local function pickedStroke()
    local c = template:GetAttribute("PickedStroke")
    return typeof(c) == "Color3" and c or K.ready.hi
end

local refreshSummary

local function buildCard(it, order)
    local tierDef = Cfg.TIERS[it.tier] or Cfg.TIERS[1]
    local rarity = tierDef.color or Color3.new(1, 1, 1)

    local card = template:Clone()
    card.Name = "Card"
    card:SetAttribute("IsTemplate", nil)
    card.LayoutOrder = order
    card.Visible = true
    local st = card:FindFirstChildOfClass("UIStroke")
    local check = card:FindFirstChild("Check")

    local function paint()
        local now = state.selected[it.tool] == true
        card.BackgroundColor3 = now and pickedColour() or CARD_BASE:Lerp(rarity, 0.16)
        if st then
            st.Thickness = now and STROKE_W + 1 or STROKE_W
            st.Color = now and pickedStroke() or rarity
        end
        if check then check.Visible = now end
    end
    paint()

    local weight = card:FindFirstChild("Weight")
    if weight then
        weight.TextColor3 = rarity
        weight.Text = weightOf(it)
    end
    local rarityLabel = card:FindFirstChild("Rarity")
    if rarityLabel then
        rarityLabel.TextColor3 = rarity
        rarityLabel.Text = (tierDef.name or ""):upper()
    end
    local view = card:FindFirstChild("Preview")
    if view then
        pcall(preview, view, it.tool)
    end
    local line = card:FindFirstChild("Line")
    if line then
        line.Text = (it.kind == "Pets") and (money(it.income) .. "/s") or ""
        line.TextColor3 = (it.kind == "Pets") and INCOME_COLOUR or tierDef.color
    end
    local value = card:FindFirstChild("Value", true)
    if value then
        value.Text = money(it.price)
    end

    card.Parent = grid

    card.Activated:Connect(function()
        if state.selected[it.tool] then
            state.selected[it.tool] = nil
        else
            state.selected[it.tool] = true
        end
        paint()
        refreshSummary()
    end)
end

local function summary(picked, total)
    if picked == 0 then
        total = 0
        for _, it in ipairs(state.items) do total += it.price end
    end
    if totalLabel then totalLabel.Text = money(total) end
    setSellTone(#state.items > 0 and K.ready or K.lock)
    setSellText(picked > 0 and "SELL" or "SELL ALL")
end

function refreshSummary()
    local total, picked = 0, 0
    for _, it in ipairs(state.items) do
        if state.selected[it.tool] then
            total += it.price
            picked += 1
        end
    end
    summary(picked, total)
end

function render()
    local keep = grid.CanvasPosition
    state.items = gather(state.tab)

    local alive = {}
    for _, it in ipairs(state.items) do alive[it.tool] = true end
    for tool in pairs(state.selected) do
        if not alive[tool] then state.selected[tool] = nil end
    end

    for _, c in ipairs(grid:GetChildren()) do
        if c:IsA("GuiObject") and c ~= template then c:Destroy() end
    end
    local total, picked = 0, 0
    for i, it in ipairs(state.items) do
        buildCard(it, i)
        if state.selected[it.tool] then
            total += it.price
            picked += 1
        end
    end
    task.defer(function() grid.CanvasPosition = keep end)

    if titleLabel then titleLabel.Text = "Sell" end
    if headIcon then
        headIcon.Image = ICON.cash or ICON.paw
        if headIconShadow then headIconShadow.Image = headIcon.Image end
    end
    if empty then
        empty.Text = (#state.items == 0) and "No pets to sell" or ""
    end

    summary(picked, total)
end

local isOpen = false
local dirty = false
local function markDirty()
    if not isOpen or dirty then return end
    dirty = true
    task.delay(0.3, function()
        dirty = false
        if isOpen then render() end
    end)
end
local function watch(parent)
    if not parent then return end
    parent.ChildAdded:Connect(markDirty)
    parent.ChildRemoved:Connect(markDirty)
end
watch(plr:FindFirstChildOfClass("Backpack"))
plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then watch(c) end end)
if plr.Character then watch(plr.Character) end
plr.CharacterAdded:Connect(watch)

local toastColour = toast and toast.TextColor3 or K.ready.hi
local toastToken = 0
local function say(text, colour)
    if not toast then return end
    toastToken += 1
    local mine = toastToken
    toast.Text = text
    toast.TextColor3 = colour or toastColour
    toast.Visible = true
    task.delay(2.6, function()
        if toastToken == mine then toast.Visible = false end
    end)
end

local soldAcc = { count = 0, total = 0, pending = false }
remote.OnClientEvent:Connect(function(action, data)
    if action == "sold" and type(data) == "table" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("sell")
        soldAcc.count += tonumber(data.count) or 0
        soldAcc.total += tonumber(data.total) or 0
        if not soldAcc.pending then
            soldAcc.pending = true
            task.delay(0.25, function()
                local n = soldAcc.count
				local what = "pet"
                say(("Sold %d %s%s for %s!"):format(n, what, n == 1 and "" or "s", money(soldAcc.total)))
                soldAcc.count, soldAcc.total, soldAcc.pending = 0, 0, false
            end)
        end
        state.selected = {}
        markDirty()
    elseif action == "deny" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
        say(tostring(data), K.close.hi)
    end
end)

local blurHeld = false
local openedByRing = false

local function open()
    if isOpen then return end
    isOpen = true
    state.selected = {}
    render()
    dim.Visible = true
    shell.Visible = true
    if not blurHeld then
        blurHeld = true
        UIKit.blurHold(true)
    end
    UIKit.popOpen(scale, fit())
end

local function shut()
    isOpen = false
    openedByRing = false
    UIKit.popClose(shell, function()
        dim.Visible = false
        shell.Visible = false
        if blurHeld then
            blurHeld = false
            UIKit.blurHold(false)
        end
    end)
end

ControllerNavigation.RegisterBack(shell, shut)
closeBtn.Activated:Connect(shut)
dim.Activated:Connect(function(input)
    local pos = input and input.Position
    if pos then
        local playerGui = plr:FindFirstChildOfClass("PlayerGui")
        for _, hit in ipairs(playerGui and playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) or {}) do
            if hit ~= dim and hit.Visible and hit:IsDescendantOf(dim.Parent) then return end
        end
    end
    shut()
end)

local bus = RS.Remotes:FindFirstChild("OpenPanel")
if bus then
    bus.Event:Connect(function(id)
        if id == "SellShop" then
            open()
        elseif isOpen then
            shut()
        end
    end)
end

task.spawn(function()
    local map = workspace:WaitForChild("GameWorld")
    local shops = map:WaitForChild("Shops", 60)
    local ring = shops and shops:WaitForChild("ShopLeftRing", 60)
    if not ring then
        warn("[SELL] no ShopLeftRing - the sell window only opens from code")
        return
    end
    local cf, size = ring:GetBoundingBox()
    local centre = cf.Position
    local halfX, halfZ = size.X / 2, size.Z / 2
    local inside = false
    while true do
        task.wait(0.15)
        local ch = plr.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if root then
            local flat = math.max(math.abs(root.Position.X - centre.X) - halfX, math.abs(root.Position.Z - centre.Z) - halfZ)
            local level = math.abs(root.Position.Y - centre.Y) < 12
            if not inside and level and flat <= 0 and not plr:GetAttribute("Trading") then
                inside = true
                if not isOpen then
                    if bus then bus:Fire("SellShop") else open() end
                    openedByRing = true
                end
            elseif inside and (flat > 3 or not level) then
                inside = false
                if isOpen and openedByRing then shut() end
            end
        end
    end
end)
