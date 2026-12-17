local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local AssetQueue = require(RS:WaitForChild("Shared"):WaitForChild("AssetQueue"))
local SPEED_MAX = require(RS:WaitForChild("SpeedPassConfig")).max()

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("Shop")

local K = UIKit.Palette

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("ShopGui", math.huge)
local dim = gui:WaitForChild("Dim")
local shell = gui:WaitForChild("Shop")
local scale = shell:FindFirstChild("UIScale")
local frame = shell:WaitForChild("Frame")
local header = frame:WaitForChild("Header")
local close = header:WaitForChild("Close")
local body = frame:WaitForChild("Body")
local note = gui:FindFirstChild("Note")

do
    local ids = {}
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("ImageLabel") and d.Image ~= "" then ids[#ids + 1] = d.Image end
    end
    AssetQueue.want(ids)
end


local function fit()
    local cam = workspace.CurrentCamera
    if not cam then return 0.8 end

    local gift = shell:FindFirstChild("GiftWindow")
    local fitRoot = gift and gift.Visible and gift or frame
    local inset = GuiService:GetGuiInset().Y
    local s = require(RS.Shared.MenuScale).compute(fitRoot.Size.X.Offset + 20, fitRoot.Size.Y.Offset + 39, cam.ViewportSize, inset, gui.IgnoreGuiInset)
    if gift then
        local small = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 500
        local shift = (gui.IgnoreGuiInset and not small) and inset / 2 or 0
        gift.AnchorPoint = Vector2.new(0.5, 0.5)
        gift.Position = UDim2.new(0.5, 0, 0.5, 39 / 2 + shift / s)
    end
    scale.Scale = s
    shell.AnchorPoint = Vector2.new(0.5, 0.5)
    shell.Position = UDim2.fromScale(0.5, 0.5)
    shell:SetAttribute("LayoutScale", s)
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
UIKit.tintOnHover(close, K.close)

local openGift, closeGift

local cards = {}

local function sectionOf(caption)
    for _, c in ipairs(body:GetChildren()) do
        if c:GetAttribute("Section") == caption then return c end
    end
    return nil
end

local function adoptCard(card)
    if cards[card] then return cards[card] end
    local info = { card = card }
    cards[card] = info

    local buy = card:FindFirstChild("Buy")
    local gift = card:FindFirstChild("Gift")
    info.buy = buy
    info.gift = gift
    if buy then
        if typeof(buy:GetAttribute("BasePosition")) ~= "UDim2" then
            buy:SetAttribute("BasePosition", buy.Position)
            buy:SetAttribute("BaseSize", buy.Size)
        end
        info.buyPos, info.buySize = buy:GetAttribute("BasePosition"), buy:GetAttribute("BaseSize")
        info.rebase = UIKit.reactToCursor(buy, true)
        info.value = buy:FindFirstChild("Value", true)
        info.mark = buy:FindFirstChild("Mark", true)
        buy.Activated:Connect(function()
            if info.owned or not info.entry or not info.onSale then return end
            remote:FireServer("buy", info.entry.key)
        end)
    end
    if gift then
        UIKit.reactToCursor(gift, true)
        info.giftW = gift.Size.X.Offset + 10
        local grad = gift:FindFirstChildOfClass("UIGradient")
        info.giftColour, info.giftGrad = gift.BackgroundColor3, grad and grad.Color
        gift.Activated:Connect(function()
            if openGift and info.entry and info.giftOnSale then openGift(info.entry) end
        end)
    end
    return info
end

for _, d in ipairs(body:GetDescendants()) do
    if d:IsA("GuiObject") and d:GetAttribute("Kind") then
        adoptCard(d)
    end
end

local function fresh(kind, entry)
    local caption = kind == "pass" and "PASSES" or kind == "money" and "MONEY" or "SPEED"
    local section = sectionOf(caption)
    local sample
    local lastRow
    for _, d in ipairs(body:GetChildren()) do
        if d:IsA("Frame") and d ~= section then
            for _, c in ipairs(d:GetChildren()) do
                if c:GetAttribute("Kind") == kind then
                    sample = sample or c
                    if not lastRow or d.LayoutOrder > lastRow.LayoutOrder then lastRow = d end
                end
            end
        end
    end
    if not sample or not lastRow then return nil end
    local row = lastRow:Clone()
    for _, c in ipairs(row:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
    row.Name = lastRow.Name .. "_" .. entry.key
    row.LayoutOrder = lastRow.LayoutOrder
    for _, d in ipairs(body:GetChildren()) do
        if d:IsA("GuiObject") and d.LayoutOrder > lastRow.LayoutOrder then
            d.LayoutOrder += 1
        end
    end
    row.LayoutOrder = lastRow.LayoutOrder + 1
    row.Parent = body
    local card = sample:Clone()
    card.Name = entry.key
    card.Position = UDim2.fromOffset(0, 0)
    local title = card:FindFirstChild("Title")
    if title then title.Text = entry.name or entry.label or entry.key end
    local desc = card:FindFirstChild("Description")
    if desc then desc.Text = entry.blurb or "" end
    card.Parent = row
    return card
end

local function apply(info, entry)
    info.entry = entry
    info.owned = entry.owned == true
    info.onSale = entry.ready == true
    if entry.kind ~= "pass" and type(entry.label) == "string" and info.card then
        local title = info.card:FindFirstChild("Title", true)
        if title and title:IsA("TextLabel") then title.Text = entry.label end
    end
    if entry.key == "SpeedPass" and info.card then
        local title = info.card:FindFirstChild("Title")
        if title then title.Text = entry.name or title.Text end
        local desc = info.card:FindFirstChild("Description")
        if desc then desc.Text = entry.blurb or desc.Text end
        local mult = info.card:FindFirstChild("Multiplier", true)
        if mult and entry.next then mult.Text = "x" .. entry.next end
    end
    local buy = info.buy
    if not buy then return end
    local giftOn = info.gift ~= nil
    info.giftOnSale = giftOn and entry.giftReady == true
    if info.gift then
        info.gift.Visible = giftOn
        if info.giftOnSale then
            info.gift.BackgroundColor3 = info.giftColour
            local grad = info.gift:FindFirstChildOfClass("UIGradient")
            if grad and info.giftGrad then grad.Color = info.giftGrad end
        else
            UIKit.repaint(info.gift, K.lock)
        end
        info.gift:SetAttribute("Active", info.giftOnSale == true)
    end
    local shift = (info.gift and not giftOn) and info.giftW or 0
    buy.Position = info.buyPos - UDim2.fromOffset(shift, 0)
    buy.Size = info.buySize + UDim2.fromOffset(shift, 0)
    if info.rebase then info.rebase() end
    if info.owned then
        if info.mark then info.mark.Visible = false end
        if info.value then info.value.Text = entry.maxed and "MAX" or "OWNED" end
        UIKit.repaint(buy, K.lock)
        buy:SetAttribute("Active", false)
    elseif not info.onSale then
        if info.mark then info.mark.Visible = false end
        if info.value then info.value.Text = "Soon" end
        UIKit.repaint(buy, K.lock)
        buy:SetAttribute("Active", false)
    else
        if info.mark then info.mark.Visible = true end
        if info.value then info.value.Text = tostring(entry.price) end
        UIKit.repaint(buy, K.ready)
        buy:SetAttribute("Active", true)
    end
end

local function findCard(key)
    for card, info in pairs(cards) do
        if card.Name == key and card:IsDescendantOf(body) then return info end
    end
    local c = body:FindFirstChild(key, true)
    if c and c:GetAttribute("Kind") then return adoptCard(c) end
    return nil
end

local function layoutScroll()
    local ordered = {}
    for _, child in ipairs(body:GetChildren()) do
        if child:IsA("GuiObject") and child.Visible then table.insert(ordered, child) end
    end
    table.sort(ordered, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
    local layout = body:FindFirstChildOfClass("UIListLayout")
    local pad = layout and layout.Padding.Offset or 14
    local y = 8
    for _, child in ipairs(ordered) do
        child:SetAttribute("ScrollY", y)
        y += child.Size.Y.Offset + pad
    end
    local panel, h
    local function close()
        if panel then
            panel.Size = UDim2.fromOffset(panel.Size.X.Offset, h + 14)
        end
    end
    for _, child in ipairs(ordered) do
        if child:GetAttribute("Section") then
            close()
            panel = child:FindFirstChild("SectionPanel")
            h = child.Size.Y.Offset - (panel and panel.Position.Y.Offset or 0)
        elseif panel then
            h += pad + child.Size.Y.Offset
        end
    end
    close()
end

local function build(cat)
    local seen = {}
    local function fill(list, kind)
        for _, e in ipairs(list or {}) do
            local entry = table.clone(e)
            entry.kind = kind
            local info = findCard(entry.key)
            if not info then
                local card = fresh(kind, entry)
                if card then
                    card:SetAttribute("Kind", kind)
                    info = adoptCard(card)
                end
            end
            if info then
                seen[info.card] = true
                info.card.Visible = true
                apply(info, entry)
            end
        end
    end
    local passes = {}
    for _, e in ipairs(cat.passes or {}) do table.insert(passes, e) end
    fill(passes, "pass")
    fill(cat.money, "money")
    fill(cat.speed, "speed")
    for card in pairs(cards) do
        if not seen[card] then card.Visible = false end
    end
    layoutScroll()
end

local wanted

local function scrollTo(caption)
    if caption == nil then return end
    local holder = sectionOf(caption)
    if not holder then
        body.CanvasPosition = Vector2.new(0, 0)
        return
    end
    RunService.Heartbeat:Wait()
    local y = holder:GetAttribute("ScrollY") or 0
    body.CanvasPosition = Vector2.new(0, math.max(0, (y - 8) * (shell:GetAttribute("LayoutScale") or 1)))
end

local noteColour = note and note.TextColor3 or K.close.hi
local function say(text, colour)
    if not note then return end
    note.Text = text
    note.TextColor3 = colour or noteColour
    note.Visible = true
    local mine = {}
    note:SetAttribute("Token", tostring(mine))
    task.delay(3, function() if note:GetAttribute("Token") == tostring(mine) then note.Visible = false end end)
end

do
    local veil = shell:WaitForChild("GiftVeil")
    local win = shell:WaitForChild("GiftWindow")
    UIKit.adoptBlock(win)
    local gHead = win:WaitForChild("Header")
    local gTitle = gHead:FindFirstChild("Title")
    local gClose = gHead:WaitForChild("Close")
    UIKit.tintOnHover(gClose, K.close)
    local list = win:WaitForChild("Players")
    local rowTemplate = list:WaitForChild("RowTemplate")
    rowTemplate.Visible = false
    local empty = win:FindFirstChild("Empty")

    local current
    local function closeWindow()
        win.Visible = false
        veil.Visible = false
        frame.Visible = true
        current = nil
        shell:SetAttribute("GiftClosedAt", os.clock())
        fit()
    end
    win:SetAttribute("HidesHotbar", true)
    ControllerNavigation.RegisterBack(win, closeWindow)
    gClose.Activated:Connect(closeWindow)
    veil.Activated:Connect(function()
        closeWindow()
    end)

    local function render()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("GuiObject") and c ~= rowTemplate then c:Destroy() end
        end
        local others = {}
        for _, p in ipairs(Players:GetPlayers()) do if p ~= plr then others[#others + 1] = p end end
        table.sort(others, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
        if empty then empty.Visible = #others == 0 end
        for i, p in ipairs(others) do
            local row = rowTemplate:Clone()
            row.Name = "Row_" .. p.UserId
            row:SetAttribute("IsTemplate", nil)
            row.LayoutOrder = i
            row.Visible = true
            local avatar = row:FindFirstChild("Avatar")
            if avatar then
                avatar.Image = ""
                task.spawn(function()
                    local ok, img = pcall(function()
                        return Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
                    end)
                    if ok and avatar.Parent then avatar.Image = img end
                end)
            end
            local display = row:FindFirstChild("Display")
            if display then display.Text = p.DisplayName end
            local user = row:FindFirstChild("User")
            if user then user.Text = "@" .. p.Name end
            local owns = current and current.kind == "pass" and p:GetAttribute("Pass_" .. current.key) == true
            local maxTraining = current ~= nil and current.key == "SpeedPass"
            if maxTraining then owns = (tonumber(p:GetAttribute("SpeedMult")) or 1) >= SPEED_MAX end
            local select = row:FindFirstChild("Select")
            row.Parent = list
            if select then
                local _, _, setText, setTone = UIKit.adoptButton(select, {
                    tone = owns and K.lock or K.ready,
                    onClick = function()
                        if owns or not current then return end
                        remote:FireServer("gift", current.key, p.UserId)
                        closeWindow()
                    end,
                })
                setTone(owns and K.lock or K.ready)
                setText(owns and (maxTraining and "Max" or "Owned") or "Select")
            end
        end
    end

    openGift = function(entry)
        current = entry
        if gTitle then gTitle.Text = "Gift Player" end
        render()
        frame.Visible = false
        win.Visible = true
        fit()
    end
    closeGift = closeWindow
    Players.PlayerAdded:Connect(function() if win.Visible then render() end end)
    Players.PlayerRemoving:Connect(function() if win.Visible then task.defer(render) end end)
    shell:GetPropertyChangedSignal("Visible"):Connect(function()
        if not shell.Visible then
            closeWindow()
        end
    end)
end

remote.OnClientEvent:Connect(function(action, data)
    if action == "gifted" and type(data) == "table" then
        say(("%s gifted you %s!"):format(tostring(data.from), tostring(data.name)), K.ready.hi)
        return
    elseif action == "giftSent" and type(data) == "table" then
        say(("You gifted %s to %s!"):format(tostring(data.name), tostring(data.to)), K.ready.hi)
        return
    elseif action == "note" then
        say(tostring(data))
        return
    end
    if action == "state" and type(data) == "table" then
        build(data)
        local target = wanted
        wanted = nil
        task.defer(scrollTo, target)
    elseif action == "noProduct" then
        say(tostring(data) .. " - not available right now")
    end
end)

local blurHeld = false

local function hudGlow(on)
    if _G.PetHudGlow then pcall(_G.PetHudGlow, on) end
end

local function open(section)
    wanted = section or "TOP"
    hudGlow(false)
    remote:FireServer("state")
    dim.Visible = true
    shell.Visible = true
    if not blurHeld then
        blurHeld = true
        UIKit.blurHold(true)
    end
    UIKit.popOpen(scale, fit())
end

local function shut()
    hudGlow(true)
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
close.Activated:Connect(shut)
dim.Activated:Connect(function(input)
    if os.clock() - (shell:GetAttribute("GiftClosedAt") or 0) < 0.35 then return end
    local gw = shell:FindFirstChild("GiftWindow")
    if gw and gw.Visible then
        local pos = input and input.Position
        local hit = false
        if pos then
            local ap, as = gw.AbsolutePosition, gw.AbsoluteSize
            hit = pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
        end
        if not hit and closeGift then closeGift() end
        return
    end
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
    bus.Event:Connect(function(id, section)
        if id == "RobuxShop" then open(section)
        elseif shell.Visible then shut() end
    end)
end

layoutScroll()
task.delay(1, function()
    remote:FireServer("state")
end)
