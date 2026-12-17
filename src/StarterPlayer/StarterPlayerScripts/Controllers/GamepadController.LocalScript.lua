local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Gui = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Navigation = require(RS:WaitForChild("Shared"):WaitForChild("ControllerNavigation"))

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local SKIP = { Backdrop = true, Shade = true, Dim = true, GiftVeil = true }
local ENTRY = { "Next", "Accept", "Action", "PetBag", "MyPets", "Shop", "Settings", "Daily", "FriendBoost" }
local PREFERRED = { "Open", "CashPrice", "Equip", "Claim", "Card", "Hide" }
local DPAD = {
    [Enum.KeyCode.DPadUp] = true, [Enum.KeyCode.DPadDown] = true,
    [Enum.KeyCode.DPadLeft] = true, [Enum.KeyCode.DPadRight] = true,
}
local group, padUI = nil, false
local padMode = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
local savedGroup = nil

local function coreBusy()
    return Gui.MenuIsOpen or UIS:GetFocusedTextBox() ~= nil
end

local function signNearby(screen)
    if not screen:IsA("SurfaceGui") or not screen.Enabled
        or (screen.Name ~= "UpgradeSign_PEN" and screen.Name ~= "UpgradeSign_MILL") then return false end
    local adornee = screen.Adornee
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return adornee and adornee:IsA("BasePart") and root
        and (adornee.Position - root.Position).Magnitude <= 14
end

local function shown(o)
    local a = o
    while a and a ~= pg do
        if a:IsA("GuiObject") and not a.Visible then return false end
        if a:IsA("LayerCollector") and not a.Enabled then return false end
        if a:IsA("SurfaceGui") and not signNearby(a) then return false end
        if a:GetAttribute("IsTemplate") == true or a:GetAttribute("PreviewOnly") == true then return false end
        a = a.Parent
    end
    return a == pg
end

local function usable(o)
    return o and (o:IsA("GuiButton") or (o:IsA("TextBox") and o.TextEditable))
        and o.Active and o.Selectable and o.Interactable
        and o:GetAttribute("Active") ~= false and not SKIP[o.Name]
        and not o.Name:find("Template") and o.AbsoluteSize.X > 4 and o.AbsoluteSize.Y > 4 and shown(o)
end

local function hasButton(root)
    if usable(root) then return true end
    for _, d in ipairs(root:GetDescendants()) do if usable(d) then return true end end
    return false
end

local function inventoryRoot()
    local bag = pg:FindFirstChild("PetBag")
    return bag and bag:FindFirstChild("Panel")
end

local function candidate(o, screen)
    if not o:IsA("GuiObject") or SKIP[o.Name] then return false end
    local inventory = o == inventoryRoot()
    local explicit = o:GetAttribute("HidesHotbar")
    if not inventory and explicit == nil and not o:FindFirstChild("Header") then return false end
    if not shown(o) then return false end
    if inventory then return true end
    if explicit ~= nil then return explicit == true end
    local a = o.Parent
    while a and a ~= screen do
        if a:GetAttribute("HidesHotbar") == true then return false end
        a = a.Parent
    end
    return true
end

local function panel()
    local pick, bestOrder, bestDepth, bestZ = nil, -math.huge, -1, -math.huge
    local function consider(o, screen)
        if not hasButton(o) then return end
        local depth, a = 0, o
        while a and a ~= screen do depth += 1 a = a.Parent end
        local order = screen.DisplayOrder
        local z = o.ZIndex
        if not pick or order > bestOrder or (order == bestOrder and
            (depth > bestDepth or (depth == bestDepth and z > bestZ))) then
            pick, bestOrder, bestDepth, bestZ = o, order, depth, z
        end
    end
    for _, screen in ipairs(pg:GetChildren()) do
        if screen:IsA("ScreenGui") and screen.Enabled then
            local found = false
            for _, d in ipairs(screen:GetDescendants()) do
                if candidate(d, screen) then consider(d, screen) found = true end
            end
            if not found and screen:GetAttribute("Open") == true then
                for _, d in ipairs(screen:GetChildren()) do
                    if d:IsA("GuiObject") and not SKIP[d.Name] and shown(d) then consider(d, screen) end
                end
            end
        end
    end
    return pick
end

local function choose(root)
    for _, name in ipairs(PREFERRED) do
        for _, d in ipairs(root:GetDescendants()) do
            if d.Name == name and usable(d) then return d end
        end
    end
    local pick, score = nil, math.huge
    for _, d in ipairs(root:GetDescendants()) do
        if usable(d) then
            local paid = d.Name == "Buy" or d.Name == "Gift" or d.Name == "Robux" or d.Name == "Confirm" or d.Name == "Accept"
            local v = d.AbsolutePosition.Y * 4 + d.AbsolutePosition.X + (paid and 1000000 or 0)
            if v < score then pick, score = d, v end
        end
    end
    return pick
end

local function release()
    if group then
        if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(group) then Gui.SelectedObject = nil end
        if savedGroup then
            group.SelectionGroup = savedGroup.Group
            group.SelectionBehaviorUp = savedGroup.Up
            group.SelectionBehaviorDown = savedGroup.Down
            group.SelectionBehaviorLeft = savedGroup.Left
            group.SelectionBehaviorRight = savedGroup.Right
        end
    end
    group, savedGroup = nil, nil
end

local function inRegion(o, root)
    if not usable(o) then return false end
    if o:IsDescendantOf(root) then return true end
    if root == inventoryRoot() then
        local bag = root.Parent
        local bar = bag:FindFirstChild("Hotbar")
        return bar and o:IsDescendantOf(bar) and shown(bar)
    end
    return false
end

local function hudEntry()
    local nearest, distance = nil, math.huge
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    for _, screen in ipairs(pg:GetChildren()) do
        if signNearby(screen) then
            local button = screen:FindFirstChild("CashPrice")
            local d = (screen.Adornee.Position - root.Position).Magnitude
            if usable(button) and d < distance then nearest, distance = button, d end
        end
    end
    if nearest then return nearest end
    for _, name in ipairs(ENTRY) do
        for _, screen in ipairs(pg:GetChildren()) do
            if screen:IsA("ScreenGui") and screen.Enabled then
                for _, d in ipairs(screen:GetDescendants()) do
                    if d.Name == name and usable(d) then return d end
                end
            end
        end
    end
    return nil
end

local function drop()
    padUI = false
    if Gui.SelectedObject then Gui.SelectedObject = nil end
end

local function back(root)
    local bag = pg:FindFirstChild("PetBag")
    if bag and bag:GetAttribute("GamepadHolding") == true then return end
    if Navigation.Back(root) then
        release()
        Gui.SelectedObject = nil
        return
    end
    for _, name in ipairs({ "Back", "Hide", "Close", "Cancel", "Decline", "No" }) do
        local button = root:FindFirstChild(name, true)
        if usable(button) then Gui.SelectedObject = button return end
    end
end

UIS.InputBegan:Connect(function(input)
    if not input.UserInputType.Name:find("Gamepad") or coreBusy() then return end
    if DPAD[input.KeyCode] then
        if player:GetAttribute("Throwing") == true then return end
        padUI = true
        if not Gui.SelectedObject then
            local root = panel()
            Gui.SelectedObject = root and choose(root) or hudEntry()
        end
    elseif input.KeyCode == Enum.KeyCode.ButtonB then
        local root = panel()
        task.defer(function()
            local handledAt = tonumber(pg:GetAttribute("ControllerBackHandledAt")) or -math.huge
            if os.clock() - handledAt < 0.15 then return end
            if root and shown(root) then back(root) else release() drop() end
        end)
    end
end)

local lastRoot
UIS.InputChanged:Connect(function(input)
    if input.KeyCode ~= Enum.KeyCode.Thumbstick1 or input.Position.Magnitude < 0.2 then return end
    if not lastRoot then drop() end
end)

UIS.LastInputTypeChanged:Connect(function(inputType)
    padMode = inputType.Name:find("Gamepad") ~= nil
    if not padMode then release() drop() end
end)

local elapsed = 0
Run.Heartbeat:Connect(function(dt)
    elapsed += dt
    if elapsed < 0.15 then return end
    elapsed = 0
    local root = padMode and panel() or nil
    lastRoot = root
    local blur = Lighting:FindFirstChild("PanelBlur")
    pg:SetAttribute("ControllerMenuOpen", root ~= nil or pg:GetAttribute("HotbarMenuOpen") == true or (blur and blur.Enabled) == true)
    if not padMode or coreBusy() then release() drop() return end
    if not root then
        release()
        local current = Gui.SelectedObject
        if padUI and not usable(current) then Gui.SelectedObject = hudEntry() end
        return
    end
    if group ~= root then
        release()
        group = root
        savedGroup = { Group = root.SelectionGroup, Up = root.SelectionBehaviorUp,
            Down = root.SelectionBehaviorDown, Left = root.SelectionBehaviorLeft, Right = root.SelectionBehaviorRight }
        local inventory = root == inventoryRoot()
        root.SelectionGroup = not inventory
        root.SelectionBehaviorUp = inventory and Enum.SelectionBehavior.Escape or Enum.SelectionBehavior.Stop
        root.SelectionBehaviorDown = inventory and Enum.SelectionBehavior.Escape or Enum.SelectionBehavior.Stop
        root.SelectionBehaviorLeft = inventory and Enum.SelectionBehavior.Escape or Enum.SelectionBehavior.Stop
        root.SelectionBehaviorRight = inventory and Enum.SelectionBehavior.Escape or Enum.SelectionBehavior.Stop
    end
    if not inRegion(Gui.SelectedObject, root) then Gui.SelectedObject = choose(root) end
end)
