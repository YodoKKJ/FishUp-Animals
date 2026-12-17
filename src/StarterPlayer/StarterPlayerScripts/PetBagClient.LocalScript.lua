local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local RunSvc  = game:GetService("RunService")
local TextSvc = game:GetService("TextService")

local plr    = Players.LocalPlayer
local Remote = RS.Remotes:WaitForChild("PetBag")
local Cfg    = require(RS:WaitForChild("GameConfig"))
local MutationText = require(RS:WaitForChild("MutationText"))

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("PetHud", math.huge)

local function lerp(a, b, t) return a + (b - a) * t end

local function solid(o, prop)
    if not o then return nil end
    local d = { o = o, prop = prop, full = o[prop] }
    o[prop] = 1
    return d
end

local function fade(d, alpha)
    if d then d.o[d.prop] = 1 - alpha * (1 - d.full) end
end

local plate = gui:WaitForChild("BiomeBanner")
local studs = plate:FindFirstChild("Studs")
local pStroke = plate:FindFirstChildOfClass("UIStroke")
local bLabel = plate:FindFirstChild("Label")
local FONT_SIZE = bLabel and bLabel.TextSize or 36
local PAD_X, PAD_Y = 24, math.max(0, math.floor((plate.Size.Y.Offset - FONT_SIZE) / 2))
local plateY = plate.Position.Y.Scale
local plateFade = {
    solid(plate, "BackgroundTransparency"),
    solid(studs, "ImageTransparency"),
    solid(pStroke, "Transparency"),
    solid(bLabel, "TextTransparency"),
    solid(bLabel, "TextStrokeTransparency"),
}
plate.Visible = false

local bAlpha, bTarget, bHoldUntil = 0, 0, 0

local function shade(c, k)
    return Color3.new(math.clamp(c.R*k,0,1), math.clamp(c.G*k,0,1), math.clamp(c.B*k,0,1))
end

local function showBiome(zone)
    local txt = Cfg.NAMES[zone] .. " " .. (Cfg.EMOJI[zone] or "")
    local col = Cfg.COLORS[zone]
    if bLabel then bLabel.Text = txt end

    plate.BackgroundColor3 = shade(col, 0.42)
    if pStroke then pStroke.Color = col end
    local sz = TextSvc:GetTextSize(txt, FONT_SIZE, Enum.Font.FredokaOne, Vector2.new(1600, 400))
    plate.Size = UDim2.new(0, math.max(170, sz.X + PAD_X * 2), 0, FONT_SIZE + PAD_Y * 2)
    bAlpha = 0
    bTarget = 1
    bHoldUntil = os.clock() + 2.6
end

local T = require(RS:WaitForChild("ThrowConfig"))
local STRIP_END = T.STRIP.zMin
local lastZone = nil
task.spawn(function()
    while true do
        local ch = plr.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if root then
            local rz = root.Position.Z
            local z = rz > STRIP_END and 0 or Cfg.zoneAt(rz)
            if z and z ~= lastZone then

                if z >= 1 and lastZone ~= nil and z > lastZone then showBiome(z) end
                lastZone = z
            end
        end
        task.wait(0.15)
    end
end)


local StarterGui = game:GetService("StarterGui")
local UIS        = game:GetService("UserInputService")
local Navigation = require(RS:WaitForChild("Shared"):WaitForChild("ControllerNavigation"))

task.spawn(function()
    for _ = 1, 20 do
        local ok = pcall(function()
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
        end)
        if ok then break end
        task.wait(0.25)
    end
end)

local COLS = 8
local PANEL_W_SCALE, PANEL_RATIO = 0.343, 0.447
local CARD_GAP = 6

local PICKED   = Color3.fromRGB(248, 250, 244)

local bagGui = plr:WaitForChild("PlayerGui"):WaitForChild("PetBag", math.huge)

local function sizeCap(label)
    return label and label:FindFirstChildOfClass("UITextSizeConstraint")
end

local PetPaint = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalPaint"))
local AssetQueue = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AssetQueue"))

local IconContent = game:GetService("ContentProvider")
local iconToken = setmetatable({}, { __mode = "k" })
local iconLoaded = setmetatable({}, { __mode = "k" })
local ICON_REFRESH = { 1.5, 4 }

local function iconAssetsOf(tool)
    local ids, seen = {}, {}
    for _, p in ipairs(tool:GetDescendants()) do
        if p:IsA("MeshPart") then
            if p.MeshId ~= "" and not seen[p.MeshId] then
                seen[p.MeshId] = true
                local m = Instance.new("SpecialMesh")
                m.MeshType = Enum.MeshType.FileMesh
                m.MeshId = p.MeshId
                table.insert(ids, m)
            end
            if p.TextureID ~= "" and not seen[p.TextureID] then
                seen[p.TextureID] = true
                table.insert(ids, p.TextureID)
            end
        end
    end
    return ids
end

local function fillIcon(view, tool, pass)
    view:ClearAllChildren()
    local token = (iconToken[view] or 0) + 1
    iconToken[view] = token
    pass = pass or 0

    if not iconLoaded[tool] then
        task.spawn(function()
            local ids = iconAssetsOf(tool)
            if #ids > 0 then
                pcall(IconContent.PreloadAsync, IconContent, ids)
            end
            task.wait()
            iconLoaded[tool] = true
            if iconToken[view] == token and tool.Parent and view.Parent then
                fillIcon(view, tool, pass)
            end
        end)
        return
    end
    local nextWait = ICON_REFRESH[pass + 1]
    if nextWait then
        task.delay(nextWait, function()
            if iconToken[view] == token and tool.Parent and view.Parent then
                fillIcon(view, tool, pass + 1)
            end
        end)
    end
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
    AssetQueue.want(holder)
    holder.Parent = view
    local cf = holder:GetBoundingBox()
    local cam = Instance.new("Camera")
    cam.FieldOfView = 30

    local eye  = Vector3.new(0.86, 0.62, 1).Unit
    local roll = math.rad(30)
    local up   = Vector3.yAxis

    local viewEye, viewUp = PetPaint.viewDir(holder:GetChildren(), tool)
    if viewEye then
        eye, up = viewEye, viewUp
        roll = 0
    end
    local function aim(dist)
        return CFrame.lookAt(cf.Position + eye * dist, cf.Position, up) * CFrame.Angles(0, 0, roll)
    end

    local probe = aim(10)
    local reach = 0
    for _, p in ipairs(holder:GetChildren()) do
        if p:IsA("BasePart") then
            for dx = -1, 1, 2 do
                for dy = -1, 1, 2 do
                    for dz = -1, 1, 2 do
                        local corner = (p.CFrame
                            * CFrame.new(p.Size * Vector3.new(dx, dy, dz) / 2)).Position
                        local inCam = probe:PointToObjectSpace(corner)
                        reach = math.max(reach, math.abs(inCam.X), math.abs(inCam.Y))
                    end
                end
            end
        end
    end
    if reach <= 0 then reach = 1 end

    cam.CFrame = aim(reach / math.tan(math.rad(cam.FieldOfView / 2)) * 1.08)
    cam.Parent = view
    view.CurrentCamera = cam
    view.LightDirection = Vector3.new(-0.4, -1, -0.4)
    view.Ambient = Color3.fromRGB(180, 180, 190)
end


local stored = setmetatable({}, { __mode = "k" })
local storedKeys = {}
local markDirty

local function keyOf(tool)
    local k = tool:GetAttribute("SaveKey")
    return (type(k) == "string" and k ~= "") and k or nil
end

local function isStored(tool)
    if stored[tool] then return true end
    local k = keyOf(tool)
    return k ~= nil and storedKeys[k] == true
end

local function setStored(tool, on)
    if not tool then return end
    stored[tool] = on or nil
    local k = keyOf(tool)
    if k then storedKeys[k] = on or nil end
    if on and tool.Parent == plr.Character then
        local hum = plr.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:UnequipTools() end
    end

    if k then
        Remote:FireServer("BagSet", { key = k, on = on == true })
    end
    if markDirty then markDirty() end
end

local function toolsOfPlayer()
    local list = {}
    local function scan(parent)
        for _, t in ipairs(parent and parent:GetChildren() or {}) do
            if t:IsA("Tool") then

                local pet = t:GetAttribute("AnimalZone")
                if pet then
                    table.insert(list, {
                        tool = t,
                        zone = pet,
                        tier = t:GetAttribute("AnimalTier") or 1,
                        size = t:GetAttribute("AnimalSize") or 1,
                        equipped = (t.Parent == plr.Character),
                        stored = isStored(t),
                    })
                end
            end
        end
    end
    scan(plr:FindFirstChildOfClass("Backpack"))
    scan(plr.Character)
    table.sort(list, function(p, q)
        if p.tier ~= q.tier then return p.tier > q.tier end
        if p.size ~= q.size then return p.size > q.size end
        if p.zone ~= q.zone then return p.zone < q.zone end
        return p.tool.Name < q.tool.Name
    end)
    return list
end

local function visibleUI(object)
    local current = object
    local pg = plr:FindFirstChild("PlayerGui")
    while current and current ~= pg do
        if current:IsA("GuiObject") and not current.Visible then return false end
        if current:IsA("LayerCollector") and not current.Enabled then return false end
        current = current.Parent
    end
    return pg ~= nil and current == pg
end

local function useTool(tool)
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if not (hum and tool and tool.Parent) then return end
    if plr:GetAttribute("OnTreadmill") == true then return end
    if tool.Parent == plr.Character then hum:UnequipTools() else hum:EquipTool(tool) end
end

local barRow = bagGui:WaitForChild("Hotbar")

local barLayout = barRow:FindFirstChildOfClass("UIListLayout")
local SLOT_GAP = barLayout and barLayout.Padding.Offset or 10

local suppressClick = setmetatable({}, { __mode = "k" })
local pinned = setmetatable({}, { __mode = "k" })
local drag = nil
local GuiService = game:GetService("GuiService")
local slotByInstance = {}
local cardByInstance = setmetatable({}, { __mode = "k" })

local hotSlots = {}
local SLOTS = 0
while barRow:FindFirstChild("Slot" .. (SLOTS + 1)) do SLOTS += 1 end
for i = 1, SLOTS do
    local slot = barRow:FindFirstChild("Slot" .. i)
    slot.Visible = false
    local st = slot:FindFirstChildOfClass("UIStroke")
    local view = slot:FindFirstChild("Icon")
    local num = slot:FindFirstChild("Key")
    local cnt = slot:FindFirstChild("Count")

    local rec = { slot = slot, view = view, count = cnt, stroke = st, tool = nil, shown = nil,
                  num = num, key = tostring(i == 10 and 0 or i), numC = sizeCap(num), cntC = sizeCap(cnt),
                  rest = slot.BackgroundTransparency }
    slot.Activated:Connect(function()
        if suppressClick[slot] then suppressClick[slot] = nil return end
        if rec.tool then useTool(rec.tool) end
    end)

    slot.MouseButton2Click:Connect(function()
        if rec.tool then setStored(rec.tool, true) end
    end)
    hotSlots[i] = rec
    slotByInstance[slot] = i
end

local panel = bagGui:WaitForChild("Panel")
panel.Visible = false

local title = panel:FindFirstChild("Title")
local titleC = sizeCap(title)
local search = panel:WaitForChild("Search")
local closeBtn = panel:WaitForChild("Close")
local searchC = sizeCap(search)
local grid = panel:WaitForChild("Grid")
local gridLayout = grid:FindFirstChildOfClass("UIGridLayout")
if gridLayout then CARD_GAP = gridLayout.CellPadding.X.Offset end
local cardTemplate = grid:WaitForChild("CardTemplate")
cardTemplate.Visible = false
local empty = panel:FindFirstChild("Empty")
local emptyC = sizeCap(empty)
local renderPanel

local DRAG_START = 8
local ghost = bagGui:WaitForChild("DragGhost")
ghost.Visible = false
local ghostView = ghost:WaitForChild("Icon")

local function inside(obj, pos)
    if not obj.Visible then return false end
    local p, s = obj.AbsolutePosition, obj.AbsoluteSize
    return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end

local function slotAt(pos)
    if not barRow.Visible or not bagGui.Enabled then return nil end
    for i, e in ipairs(hotSlots) do
        if inside(e.slot, pos) then return i end
    end
end

local function paintTargets(hover)
    for i, e in ipairs(hotSlots) do
        local equipped = e.tool ~= nil and e.tool.Parent == plr.Character
        if e.stroke then e.stroke.Transparency = (i == hover or equipped) and 0 or 1 end
    end
end

local function beginDrag(tool, from, fromSlot, button, input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
    suppressClick[button] = nil
    drag = { tool = tool, from = from, fromSlot = fromSlot, button = button,
             start = Vector2.new(input.Position.X, input.Position.Y), active = false,
             touch = input.UserInputType == Enum.UserInputType.Touch }
end

local function moveDrag(pos)
    if not drag then return end
    if not drag.active then
        if (pos - drag.start).Magnitude < DRAG_START or not drag.tool.Parent then return end
        if drag.touch and drag.from == "card" and math.abs(pos.Y - drag.start.Y) > math.abs(pos.X - drag.start.X) then
            drag = nil
            return
        end
        drag.active = true
        suppressClick[drag.button] = true
        grid.ScrollingEnabled = false
        local side = hotSlots[1].slot.AbsoluteSize.X
        if side <= 0 then side = 60 end
        ghost.Size = UDim2.fromOffset(side, side)
        fillIcon(ghostView, drag.tool)
        ghost.Visible = true
        markDirty()
    end
    ghost.Position = UDim2.fromOffset(pos.X - ghost.AbsoluteSize.X / 2, pos.Y - ghost.AbsoluteSize.Y / 2)
    paintTargets(slotAt(pos))
end

local function placeInSlot(tool, from, fromSlot, target)
    local other = hotSlots[target].tool
    if other and other ~= tool then
        if from == "bar" then
            pinned[other] = fromSlot
        else
            pinned[other] = nil
            setStored(other, true)
        end
    end
    pinned[tool] = target
    if from == "card" and isStored(tool) then setStored(tool, false) end
end
local function placeInBag(tool, from)
    if from == "bar" then
        pinned[tool] = nil
        setStored(tool, true)
    end
end
local function endDrag(pos)
    local d = drag
    drag = nil
    if not (d and d.active) then return end
    ghost.Visible = false
    iconToken[ghostView] = (iconToken[ghostView] or 0) + 1
    ghostView:ClearAllChildren()
    grid.ScrollingEnabled = true
    local tool = d.tool
    if tool.Parent then
        local target = slotAt(pos)
        if target then
            placeInSlot(tool, d.from, d.fromSlot, target)
        elseif d.from == "bar" and panel.Visible and inside(panel, pos) then
            placeInBag(tool, d.from)
        end
    end
    markDirty()
end

local gamepadHeld, gamepadFrom, gamepadFromSlot = nil, nil, nil
local gamepadHoldConnections = {}
local holdHint = bagGui:WaitForChild("HoldHint")
holdHint.Visible = false
bagGui:SetAttribute("GamepadHolding", false)
local function ownedTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local backpack = plr:FindFirstChildOfClass("Backpack")
    return (backpack and tool:IsDescendantOf(backpack))
        or (plr.Character and tool:IsDescendantOf(plr.Character)) or false
end
local function clearGamepadHold()
    for _, connection in ipairs(gamepadHoldConnections) do connection:Disconnect() end
    table.clear(gamepadHoldConnections)
    gamepadHeld, gamepadFrom, gamepadFromSlot = nil, nil, nil
    holdHint.Visible = false
    bagGui:SetAttribute("GamepadHolding", false)
    ghost.Visible = false
    iconToken[ghostView] = (iconToken[ghostView] or 0) + 1
    ghostView:ClearAllChildren()
end
local function watchGamepadHold(tool)
    table.insert(gamepadHoldConnections, tool.AncestryChanged:Connect(function()
        if gamepadHeld == tool and not ownedTool(tool) then clearGamepadHold() end
    end))
    table.insert(gamepadHoldConnections, tool.Destroying:Connect(function()
        if gamepadHeld == tool then clearGamepadHold() end
    end))
end
plr.CharacterRemoving:Connect(clearGamepadHold)
bagGui.Parent:GetAttributeChangedSignal("HotbarMenuOpen"):Connect(function()
    if bagGui.Parent:GetAttribute("HotbarMenuOpen") == true then clearGamepadHold() end
end)
local function pickUpFromSelection()
    local selected = GuiService.SelectedObject
    if not selected or not visibleUI(selected) then return end
    local i = slotByInstance[selected]
    if i and (not barRow.Visible or not bagGui.Enabled) then return end
    if i and ownedTool(hotSlots[i].tool) then
        clearGamepadHold()
        gamepadHeld, gamepadFrom, gamepadFromSlot = hotSlots[i].tool, "bar", i
    else
        local rec = cardByInstance[selected]
        if rec and ownedTool(rec.tool) then
            clearGamepadHold()
            gamepadHeld, gamepadFrom, gamepadFromSlot = rec.tool, "card", nil
        end
    end
    if gamepadHeld then
        if #gamepadHoldConnections == 0 then watchGamepadHold(gamepadHeld) end
        local side = hotSlots[1].slot.AbsoluteSize.X
        if side <= 0 then side = 60 end
        side = math.floor(side * 0.8)
        ghost.Size = UDim2.fromOffset(side, side)
        fillIcon(ghostView, gamepadHeld)
        ghost.Visible = true
        bagGui:SetAttribute("GamepadHolding", true)
    end
end
local function placeAtSelection()
    local tool, from, fromSlot = gamepadHeld, gamepadFrom, gamepadFromSlot
    if not ownedTool(tool) then clearGamepadHold() return end
    local selected = GuiService.SelectedObject
    if not selected or not visibleUI(selected) then return end
    local target = slotByInstance[selected]
    if target and (not visibleUI(barRow) or not bagGui.Enabled) then return end
    if target then
        placeInSlot(tool, from, fromSlot, target)
    elseif cardByInstance[selected] and from == "bar" and visibleUI(panel) then
        placeInBag(tool, from)
    else
        return
    end
    clearGamepadHold()
    markDirty()
end
local function cycleSlot(step)
    if not barRow.Visible or not bagGui.Enabled then return end
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local filled = {}
    for i, e in ipairs(hotSlots) do
        if e.tool and e.tool.Parent then table.insert(filled, i) end
    end
    if #filled == 0 then return end
    local current = 0
    for k, i in ipairs(filled) do
        if hotSlots[i].tool.Parent == plr.Character then current = k break end
    end
    local nextK = current == 0 and (step > 0 and 1 or #filled) or (current - 1 + step) % #filled + 1
    local tool = hotSlots[filled[nextK]].tool
    if tool.Parent ~= plr.Character then useTool(tool) end
end

local function selectedBagContext()
    local selected = GuiService.SelectedObject
    if not selected or not visibleUI(selected) then return false end
    return (slotByInstance[selected] ~= nil and visibleUI(barRow))
        or (cardByInstance[selected] ~= nil and visibleUI(panel))
end

UIS.InputBegan:Connect(function(input, processed)
    if not input.UserInputType.Name:find("Gamepad") then return end
    if GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then return end
    local pg = plr:FindFirstChild("PlayerGui")
    if not pg or pg:GetAttribute("HotbarMenuOpen") == true then
        if gamepadHeld then clearGamepadHold() end
        return
    end
    if input.KeyCode == Enum.KeyCode.ButtonB and gamepadHeld then
        pg:SetAttribute("ControllerBackHandledAt", os.clock())
        clearGamepadHold()
        return
    end
    if input.KeyCode == Enum.KeyCode.ButtonY then
        if not selectedBagContext() then return end
        if gamepadHeld then placeAtSelection() else pickUpFromSelection() end
    elseif input.KeyCode == Enum.KeyCode.ButtonR1 or input.KeyCode == Enum.KeyCode.ButtonL1 then
        if processed or gamepadHeld or pg:GetAttribute("ControllerMenuOpen") == true then return end
        cycleSlot(input.KeyCode == Enum.KeyCode.ButtonR1 and 1 or -1)
    end
end)
RunSvc.RenderStepped:Connect(function()
    if not gamepadHeld then return end
    local obj = GuiService.SelectedObject
    local pg = plr:FindFirstChild("PlayerGui")
    if not (gamepadHeld.Parent and obj and visibleUI(obj))
        or GuiService.MenuIsOpen or (pg and pg:GetAttribute("HotbarMenuOpen") == true) then
        clearGamepadHold()
        return
    end
    local x = obj.AbsolutePosition.X + obj.AbsoluteSize.X / 2
    ghost.Position = UDim2.fromOffset(x - ghost.AbsoluteSize.X / 2, obj.AbsolutePosition.Y - ghost.AbsoluteSize.Y * 0.8)
end)
local function slotKeys()
    local onPad = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
    for _, e in ipairs(hotSlots) do
        if e.num then e.num.Text = onPad and "" or e.key end
    end
end
UIS.LastInputTypeChanged:Connect(function(inputType)
    if not inputType.Name:find("Gamepad") and gamepadHeld then clearGamepadHold() end
    slotKeys()
end)
slotKeys()

for i, e in ipairs(hotSlots) do
    e.slot.InputBegan:Connect(function(input)
        if e.tool then beginDrag(e.tool, "bar", i, e.slot, input) end
    end)
end
UIS.InputChanged:Connect(function(input)
    if drag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        moveDrag(Vector2.new(input.Position.X, input.Position.Y))
    end
end)
UIS.InputEnded:Connect(function(input)
    if drag and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        endDrag(Vector2.new(input.Position.X, input.Position.Y))
    end
end)

local cards = {}
local onBar = setmetatable({}, { __mode = "k" })

local function makeCard(order)
    local card = cardTemplate:Clone()
    card.Name = "Card"
    card:SetAttribute("IsTemplate", nil)
    card.LayoutOrder = order
    card.Visible = true
    card.Parent = grid

    local star = card:FindFirstChild("Star")
    if star then star.Visible = false end
    local name = card:FindFirstChild("PetName")
    local sub = card:FindFirstChild("Sub")
    local cnt = card:FindFirstChild("Count")

    local rec = { card = card, view = card:FindFirstChild("Icon"), name = name, sub = sub, count = cnt, star = star,
                  stroke = card:FindFirstChildOfClass("UIStroke"), tool = nil, shown = nil,
                  nameC = sizeCap(name), subC = sizeCap(sub), cntC = sizeCap(cnt), starC = sizeCap(star),
                  baseBg = card.BackgroundColor3, baseBt = card.BackgroundTransparency }

    card.Activated:Connect(function()
        if suppressClick[card] then suppressClick[card] = nil return end
        if rec.tool then setStored(rec.tool, not isStored(rec.tool)) end
    end)
    card.InputBegan:Connect(function(input)
        if rec.tool then beginDrag(rec.tool, "card", nil, card, input) end
    end)
    cardByInstance[card] = rec
    return rec
end

local layout = { slot = 60, card = 98 }

local function relayout()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local small = math.min(vp.X, vp.Y) < 500
    local slot = math.floor(((math.floor(vp.X * PANEL_W_SCALE) - (SLOTS - 1) * SLOT_GAP) / SLOTS) * 1.56)
    if small then slot = math.max(slot, math.floor(math.min(vp.X, vp.Y) * 0.15)) end
    local touchGui = plr.PlayerGui:FindFirstChild("TouchGui")
    local jump = touchGui and touchGui.Enabled and touchGui:FindFirstChild("JumpButton", true)
    if jump and jump.Visible and jump.AbsoluteSize.X > 0 then
        local room = (jump.AbsolutePosition.X - 8) * 2 - vp.X
        local fit = math.floor((room - (SLOTS - 1) * SLOT_GAP) / SLOTS)
        if fit >= 36 then slot = math.min(slot, fit) end
    end
    slot = math.max(24, math.min(slot, math.floor((vp.X - 24 - (SLOTS - 1) * SLOT_GAP) / SLOTS)))
    layout.slot = slot
    for _, e in ipairs(hotSlots) do
        e.slot.Size = UDim2.fromOffset(slot, slot)
        if e.numC then e.numC.MaxTextSize = math.max(10, math.floor(slot * 0.32)) end
        if e.cntC then e.cntC.MaxTextSize = math.max(12, math.floor(slot * 0.38)) end
    end

    local lift = 8 + math.floor(slot * 0.2)
    local pw = math.min(slot * SLOTS + (SLOTS - 1) * SLOT_GAP + math.floor(slot * 0.33), math.floor(vp.X * 0.8))
    local ph = small and math.floor(vp.Y * 0.52) or math.floor(pw * PANEL_RATIO)
    ph = math.min(ph, math.floor(vp.Y - slot - lift - 60))
    panel.Size = UDim2.fromOffset(pw, ph)
    panel.Position = UDim2.new(0.5, 0, 1, -(slot + lift))
    if titleC then titleC.MaxTextSize = math.max(14, math.floor(ph * 0.13)) end
    if emptyC then emptyC.MaxTextSize = math.max(14, math.floor(ph * 0.1)) end
    if searchC then searchC.MaxTextSize = math.max(12, math.floor(ph * 0.08)) end

    local inset = math.floor(ph * 0.04)
    local closeSide = math.max(32, math.floor(ph * 0.12))
    closeBtn.Size = UDim2.fromOffset(closeSide, closeSide)
    closeBtn.Position = UDim2.new(1, -inset, 0, inset)
    local titleH = math.floor(ph * 0.15)
    if title then
        title.Size = UDim2.new(0.38, 0, 0, titleH)
        title.Position = UDim2.new(0.033, 0, 0, inset + math.floor((closeSide - titleH) / 2) - 1)
    end
    search.Size = UDim2.fromOffset(math.floor(pw * 0.42), closeSide)
    search.Position = UDim2.new(1, -(inset * 2 + closeSide), 0, inset)

    local top = math.max(math.floor(ph * 0.2), inset + closeSide + 4)
    local gx = 16
    local gw = pw - gx * 2 - 8
    grid.Position = UDim2.fromOffset(gx, top)

    local cols = math.clamp(math.floor(gw / 64), 3, COLS)
    local card = math.max(1, math.floor((gw - (cols - 1) * CARD_GAP) / cols))
    layout.card = card

    local avail = math.max(1, ph - top - 14)
    local rowTarget = math.floor(card * 0.98) + CARD_GAP
    local rows = math.max(1, math.floor((avail + CARD_GAP) / rowTarget + 0.5))
    local cellH = math.floor((avail + CARD_GAP) / rows) - CARD_GAP

    cellH = math.clamp(cellH, math.floor(card * 0.7), math.floor(card * 1.15))
    if gridLayout then gridLayout.CellSize = UDim2.fromOffset(card, cellH) end
    grid.Size = UDim2.fromOffset(gw + 8, rows * (cellH + CARD_GAP) - CARD_GAP)
    for _, c in ipairs(cards) do
        if c.nameC then c.nameC.MaxTextSize = math.max(9, math.floor(card * 0.165)) end
        if c.subC then c.subC.MaxTextSize  = math.max(8, math.floor(card * 0.14)) end
        if c.cntC then c.cntC.MaxTextSize  = math.max(7, math.floor(card * 0.15)) end
        if c.starC then c.starC.MaxTextSize = math.max(8, math.floor(card * 0.19)) end
    end

end

local function fillVisible()
    local top = grid.AbsolutePosition.Y - 200
    local bottom = grid.AbsolutePosition.Y + grid.AbsoluteSize.Y + 200
    for _, c in ipairs(cards) do
        if c.card.Visible and c.want and c.shown ~= c.want then
            local y = c.card.AbsolutePosition.Y
            if y + c.card.AbsoluteSize.Y >= top and y <= bottom then
                c.shown = c.want
                fillIcon(c.view, c.want)
            end
        end
    end
end
grid:GetPropertyChangedSignal("CanvasPosition"):Connect(fillVisible)

local TIER_TONE = {
    Color3.fromRGB(20, 200, 200), Color3.fromRGB(60, 200, 40),
    Color3.fromRGB(40, 140, 255), Color3.fromRGB(255, 190, 20),
}
local WHITE3, BLACK3 = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local HELD = Color3.fromRGB(255, 230, 60)

local function vivid(col)
    local h, s = col:ToHSV()
    return Color3.fromHSV(h, math.max(s, 0.8), 1)
end

local function textInk(label, col, thick)
    if not label then return end
    local st = label:FindFirstChild("Ink")
    if not st then
        st = Instance.new("UIStroke")
        st.Name = "Ink"
        st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
        st.LineJoinMode = Enum.LineJoinMode.Round
        st.Parent = label
    end
    st.Color = col
    st.Thickness = thick
end

local function skinCard(c, row)
    local card = c.card
    local cw = layout.card
    local tone = vivid(TIER_TONE[tonumber(row.tier) or 1] or TIER_TONE[1])
    card.BackgroundColor3 = c.baseBg
    card.BackgroundTransparency = c.baseBt
    if c.view then c.view.ZIndex = 11 end
    if c.stroke then
        c.stroke.Thickness = row.equipped and 3 or 2
        c.stroke.Color = row.equipped and HELD or tone
        c.stroke.Transparency = row.equipped and 0 or 0.25
    end
    if c.name then c.name.TextColor3 = WHITE3 end
    local nameSize = math.max(9, math.floor(cw * 0.165))
    local subSize = math.max(8, math.floor(cw * 0.14))
    if c.nameC then c.nameC.MaxTextSize = nameSize end
    if c.subC then c.subC.MaxTextSize = subSize end
    textInk(c.name, BLACK3, math.max(1, math.floor(nameSize * 0.1 + 0.5)))
    textInk(c.sub, BLACK3, math.max(1, math.floor(subSize * 0.1 + 0.5)))
end

renderPanel = function()
    local all = toolsOfPlayer()

    local needle = search.Text:lower():gsub("[^%w%s]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local rows = {}

    for _, row in ipairs(all) do
        if not onBar[row.tool] and (needle == ""
           or row.tool.Name:lower():find(needle, 1, true)
           or tostring(row.tool:GetAttribute("Species") or ""):lower():find(needle, 1, true)) then
            table.insert(rows, row)
        end
    end

    local grew = false
    for index = 1, math.max(#rows, #cards) do
        local row = rows[index]
        local c = cards[index]
        if row and not c then
            c = makeCard(index)
            cards[index] = c
            grew = true
        end
        if c then
            if row then
                c.card.Visible = true
                c.tool = row.tool
                c.want = row.tool
                local ink = WHITE3

                if c.name then
                    c.name.Text = row.tool:GetAttribute("Species")
                        or Cfg.NAMES[row.zone] or ("Zone " .. tostring(row.zone))
                    c.name.TextColor3 = ink
                end
                if c.sub then
                    local mut = row.tool:GetAttribute("Mutation")
                    c.sub.Text = mut and ("(" .. tostring(mut) .. ")") or ""
                    if c.subMut ~= (mut or false) then
                        c.subMut = mut or false
                        c.sub.TextColor3 = ink
                        MutationText.style(c.sub, mut)
                    end
                end
                if c.star then c.star.Visible = row.equipped == true end

                skinCard(c, row)
            else
                c.card.Visible = false
                c.tool = nil
                c.want = nil
                c.shown = nil
            end
        end
    end
    if grew then relayout() end
    task.defer(fillVisible)

    if not empty then return end
    if #rows == 0 then
        if needle ~= "" then
            empty.Text = "No results"
        else
            empty.Text = "No other items"
        end
    else
        empty.Text = ""
    end
end

local COUNT_INK  = Color3.fromRGB(236, 242, 228)
local COUNT_NONE = Color3.fromRGB(238, 58, 48)

local function paintCount(entry)
    if not entry.count then return end
    local tool = entry.tool
    local n = tool and tool:GetAttribute("Count")
    if type(n) ~= "number" then
        entry.count.Text = ""
        return
    end
    entry.count.Text = "x" .. n
    entry.count.TextColor3 = (n <= 0) and COUNT_NONE or COUNT_INK
end

local function renderBar()

    local list = {}
    for _, row in ipairs(toolsOfPlayer()) do
        if not row.stored or row.equipped then table.insert(list, row) end
    end
    local bySlot, loose = {}, {}
    for _, row in ipairs(list) do
        local want = pinned[row.tool]
        if want and not bySlot[want] then bySlot[want] = row else table.insert(loose, row) end
    end
    local nextLoose, lastUsed = 1, 0
    table.clear(onBar)
    for i = 1, SLOTS do
        if not bySlot[i] and loose[nextLoose] then
            bySlot[i] = loose[nextLoose]
            nextLoose += 1
        end
        if bySlot[i] then
            lastUsed = i
            onBar[bySlot[i].tool] = true
        end
    end
    for i = 1, SLOTS do
        local row = bySlot[i]
        local e = hotSlots[i]
        if row then
            e.tool = row.tool
            e.slot.Visible = true
            paintCount(e)
            if e.shown ~= row.tool then
                e.shown = row.tool
                fillIcon(e.view, row.tool)
            end
            if e.stroke then
                e.stroke.Color = PICKED
                e.stroke.Transparency = row.equipped and 0 or 1
            end
            e.slot.BackgroundTransparency = row.equipped and math.max(e.rest - 0.2, 0) or e.rest
        else

            e.tool = nil
            e.shown = nil
            if e.count then e.count.Text = "" end
            iconToken[e.view] = (iconToken[e.view] or 0) + 1
            e.view:ClearAllChildren()
            if e.stroke then e.stroke.Transparency = 1 end
            e.slot.BackgroundTransparency = e.rest
            e.slot.Visible = i <= lastUsed or panel.Visible or (drag ~= nil and drag.active)
        end
    end
end

local dirty = false
function markDirty()
    if dirty then return end
    dirty = true
    task.defer(function()
        dirty = false
        renderBar()
        if panel.Visible then renderPanel() end
    end)
end

Remote.OnClientEvent:Connect(function(action, data)
    if action ~= "BagState" or type(data) ~= "table" then return end
    table.clear(storedKeys)
    for k, v in pairs(type(data.pets) == "table" and data.pets or {}) do
        if v == true then storedKeys[k] = true end
    end

    markDirty()
end)
for _, delaySec in ipairs({ 1, 5, 12 }) do
    task.delay(delaySec, function() Remote:FireServer("BagState") end)
end

task.spawn(function()
    while true do
        task.wait(0.2)
        for _, e in ipairs(hotSlots) do
            if e.tool then paintCount(e) end
        end
    end
end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
    if not panel.Visible and gamepadHeld then clearGamepadHold() end
    if panel.Visible and search.Text ~= "" then search.Text = "" end
    markDirty()
end)
Navigation.RegisterBack(panel, function()
    if gamepadHeld then clearGamepadHold() return end
    panel.Visible = false
end)

local TweenService = game:GetService("TweenService")
local closeGlow = closeBtn:FindFirstChild("BtnHover", true)
local function closeLit(on)
    if closeGlow then
        TweenService:Create(closeGlow, TweenInfo.new(0.12), { BackgroundTransparency = on and 0.8 or 1 }):Play()
    end
end
closeBtn.MouseEnter:Connect(function() closeLit(true) end)
closeBtn.MouseLeave:Connect(function() closeLit(false) end)
closeBtn.Activated:Connect(function() closeLit(false) panel.Visible = false end)

search:GetPropertyChangedSignal("Text"):Connect(function()
    if panel.Visible then renderPanel() end
end)

local function watch(parent)
    if not parent then return end
    parent.ChildAdded:Connect(markDirty)
    parent.ChildRemoved:Connect(markDirty)
end
watch(plr:FindFirstChildOfClass("Backpack"))
plr.ChildAdded:Connect(function(c)
    if c:IsA("Backpack") then watch(c) markDirty() end
end)
if plr.Character then watch(plr.Character) end
plr.CharacterAdded:Connect(function(ch)
    watch(ch)
    task.delay(0.5, markDirty)
end)

do
    local function hook(cam)
        if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(relayout) end
    end
    hook(workspace.CurrentCamera)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        hook(workspace.CurrentCamera)
        relayout()
    end)
end
relayout()
task.spawn(function()
    local touchGui = plr:WaitForChild("PlayerGui"):WaitForChild("TouchGui", 30)
    local frame = touchGui and touchGui:WaitForChild("TouchControlFrame", 10)
    local jump = frame and frame:WaitForChild("JumpButton", 10)
    if jump then
        jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(relayout)
        jump:GetPropertyChangedSignal("Visible"):Connect(relayout)
        relayout()
    end
end)

local SLOT_KEYS = {}
do
    local top = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three,
                  Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six,
                  Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
                  Enum.KeyCode.Zero }
    local pad = { Enum.KeyCode.KeypadOne, Enum.KeyCode.KeypadTwo, Enum.KeyCode.KeypadThree,
                  Enum.KeyCode.KeypadFour, Enum.KeyCode.KeypadFive, Enum.KeyCode.KeypadSix,
                  Enum.KeyCode.KeypadSeven, Enum.KeyCode.KeypadEight, Enum.KeyCode.KeypadNine,
                  Enum.KeyCode.KeypadZero }
    for i = 1, SLOTS do
        local kt, kp = top[i], pad[i]
        SLOT_KEYS[kt] = i
        SLOT_KEYS[kp] = i
    end
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if input.KeyCode == Enum.KeyCode.B or input.KeyCode == Enum.KeyCode.Backquote then
        if game:GetService("Players").LocalPlayer:GetAttribute("Throwing") == true then return end
        local openBus = RS.Remotes:FindFirstChild("OpenPanel")
        if openBus then
            openBus:Fire("PetBag")
        else
            panel.Visible = not panel.Visible
            if panel.Visible then renderPanel() end
        end
        return
    end
    local n = SLOT_KEYS[input.KeyCode]
    if n and barRow.Visible and bagGui.Enabled and hotSlots[n] and hotSlots[n].tool then
        useTool(hotSlots[n].tool)
    end
end)

do
    local bus = RS:WaitForChild("Remotes"):WaitForChild("OpenPanel", 20)
    if bus then
        bus.Event:Connect(function(id)
            if id ~= "PetBag" then
                panel.Visible = false
                return
            end
            panel.Visible = not panel.Visible
            if panel.Visible then
                renderPanel()
            end
        end)
    end
end

task.delay(1, markDirty)

RunSvc.Heartbeat:Connect(function(dt)
    local now = os.clock()
    if bAlpha == 0 and bTarget == 0 then return end
    local k = math.min(dt * 9, 1)
    local vh = math.max(gui.AbsoluteSize.Y, 1)

    if bTarget == 1 and now > bHoldUntil then bTarget = 0 end
    bAlpha = lerp(bAlpha, bTarget, k)
    if bAlpha < 0.004 and bTarget == 0 then bAlpha = 0 end
    plate.Visible = bAlpha > 0.004
    for _, d in ipairs(plateFade) do fade(d, bAlpha) end
    plate.Position = UDim2.new(0.5, 0, 0, vh * plateY + (1 - bAlpha) * 16)
end)
