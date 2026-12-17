local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Window = {}
local controllers = setmetatable({}, { __mode = "k" })

local function dependencies(custom)
    if custom then return custom end
    local shared = RS:WaitForChild("Shared")
    return {
        UIKit = require(shared:WaitForChild("UIKit")),
        Skin = require(shared:WaitForChild("WindowSkin")),
        MenuScale = require(shared:WaitForChild("MenuScale")),
        Navigation = require(shared:WaitForChild("ControllerNavigation")),
    }
end

function Window.GetParts(gui)
    local canvas = gui:FindFirstChild("SafeCanvas")
    local root = canvas and canvas:FindFirstChild("OfflineEarnings")
    local header = root and root:FindFirstChild("Header")
    if not root or not header then return nil end
    return {
        Canvas = canvas, Dim = canvas:FindFirstChild("Dim"), Root = root,
        Scale = root:FindFirstChild("UIScale"), Header = header,
        Title = header:FindFirstChild("Title"), Icon = header:FindFirstChild("Icon"),
        RewardIcon = root:FindFirstChild("RewardIcon"), Heading = root:FindFirstChild("Heading"),
        Amount = root:FindFirstChild("Amount"), Status = root:FindFirstChild("Status"),
        Claim = root:FindFirstChild("Claim"), Close = header:FindFirstChild("Close"),
    }
end

function Window.SetReward(gui, formattedMoney)
    local p = Window.GetParts(gui)
    if not p then return false end
    p.Amount.Text = tostring(formattedMoney or "$0")
    return true
end

function Window.SetIcon(gui, uri)
    local p = Window.GetParts(gui)
    if not p then return false end
    p.Icon.Image = uri or ""
    p.RewardIcon.Image = uri or ""
    return true
end

function Window.SetStatus(gui, message)
    local p = Window.GetParts(gui)
    if not p then return false end
    p.Status.Text = tostring(message or "")
    p.Status.Visible = p.Status.Text ~= ""
    return true
end

function Window.SetBusy(gui, busy)
    local p = Window.GetParts(gui)
    if not p then return false end
    busy = busy == true
    p.Root:SetAttribute("OfflineWindowBusy", busy)
    p.Claim.Active = not busy
    p.Claim.Selectable = not busy
    p.Claim:SetAttribute("Active", not busy)
    p.Close.Active = not busy
    p.Close.Selectable = not busy
    p.Close:SetAttribute("Active", not busy)
    p.Claim.Label.Text = busy and "Claiming..." or p.Root:GetAttribute("ClaimCaption") or "Claim!"
    return true
end

function Window.Adopt(gui, handlers, customDependencies)
    assert(not controllers[gui], "Offline earnings window is already adopted")
    handlers = handlers or {}
    local deps = dependencies(customDependencies)
    local p = assert(Window.GetParts(gui), "Offline earnings GUI is incomplete")
    deps.Skin.window(p.Root)
    deps.Skin.button(p.Claim)
    local connections, inkReleases = {}, {}
    local heldBlur = false
    local closing = false
    local previousSelection
    local destroyed = false
    local controller = {}
    controllers[gui] = controller
    local function connect(signal, callback)
        table.insert(connections, signal:Connect(callback))
    end

    function controller.Fit()
        local area = p.Canvas.AbsoluteSize
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
        if area.X <= 0 or area.Y <= 0 then area = viewport or Vector2.new(1000, 700) end
        local headroom = p.Root:GetAttribute("FitHeadRoom") or 39
        local size = p.Root.Size
        local scale = deps.MenuScale.compute(size.X.Offset + 20, size.Y.Offset + headroom, area, 0)
        p.Scale.Scale = scale
        p.Root.Position = UDim2.new(0.5, 0, 0.5, math.floor(headroom * scale * 0.5 + 0.5))
        return scale
    end

    function controller.IsOpen() return not destroyed and p.Root.Visible end
    function controller.IsBusy() return p.Root:GetAttribute("OfflineWindowBusy") == true end
    function controller.Open()
        if destroyed then return end
        local wasOpen = p.Root.Visible and not closing
        closing = false
        p.Root.Visible = true
        p.Dim.Visible = true
        gui.Enabled = true
        if not heldBlur then heldBlur = true deps.UIKit.blurHold(true) end
        local target = controller.Fit()
        if not wasOpen then
            deps.UIKit.popOpen(p.Scale, target)
            if UIS:GetLastInputType().Name:find("Gamepad", 1, true) then
                previousSelection = GuiService.SelectedObject
                GuiService.SelectedObject = p.Claim
            end
        end
    end
    function controller.Close()
        if destroyed then return end
        closing = true
        deps.UIKit.popClose(p.Root, function()
            closing = false
            p.Root.Visible = false
            p.Dim.Visible = false
            if heldBlur then heldBlur = false deps.UIKit.blurHold(false) end
        end)
        local selected = GuiService.SelectedObject
        if selected and selected:IsDescendantOf(p.Root) then
            GuiService.SelectedObject = previousSelection and previousSelection.Parent and previousSelection or nil
        end
        previousSelection = nil
    end
    function controller.RequestClose()
        if not controller.IsOpen() or controller.IsBusy() or GuiService.MenuIsOpen then return end
        if handlers.OnClose then handlers.OnClose(controller) else controller.Close() end
    end
    function controller.RequestClaim()
        if not controller.IsOpen() or controller.IsBusy() or GuiService.MenuIsOpen then return end
        if handlers.OnClaim then handlers.OnClaim(controller) end
    end
    function controller.Destroy()
        if destroyed then return end
        controller.Close()
        destroyed = true
        controllers[gui] = nil
        for _, connection in ipairs(connections) do connection:Disconnect() end
        for _, release in ipairs(inkReleases) do release() end
        table.clear(connections)
        table.clear(inkReleases)
    end

    table.insert(inkReleases, deps.Navigation.RegisterBack(p.Root, controller.RequestClose))
    connect(p.Claim.Activated, controller.RequestClaim)
    connect(p.Close.Activated, controller.RequestClose)
    connect(p.Canvas:GetPropertyChangedSignal("AbsoluteSize"), function()
        if controller.IsOpen() then controller.Fit() end
    end)
    connect(gui.Destroying, controller.Destroy)

    for _, pair in ipairs({ { p.Claim, "BtnBorder.BtnRim.BtnFill.BtnHover" }, { p.Close, "SkinFace.SkinGlow" } }) do
        local highlight = pair[1]
        for name in pair[2]:gmatch("[^.]+") do highlight = highlight and highlight:FindFirstChild(name) end
        if highlight then
            connect(pair[1].SelectionGained, function()
                TweenService:Create(highlight, deps.UIKit.Tween.fast, { BackgroundTransparency = 0.8 }):Play()
            end)
            connect(pair[1].SelectionLost, function()
                TweenService:Create(highlight, deps.UIKit.Tween.fast, { BackgroundTransparency = 1 }):Play()
            end)
        end
    end
    controller.Fit()
    return controller
end

return Window
