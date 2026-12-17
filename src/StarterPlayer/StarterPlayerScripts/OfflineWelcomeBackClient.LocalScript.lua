local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Config = require(RS:WaitForChild("OfflineEarningsConfig"))
local Window = require(RS:WaitForChild("Shared"):WaitForChild("OfflineEarningsWindow"))
local fmtMoney = require(RS:WaitForChild("GameConfig")).fmtMoney
local remotes = RS:WaitForChild("Remotes")
local claimRemote = remotes:WaitForChild("OfflineEarningsClaim")
local bus = remotes:WaitForChild("OpenPanel")

local gui = pg:WaitForChild(Config.Window.GuiName, math.huge)
Window.SetIcon(gui, Config.Window.Icon)
Window.SetBusy(gui, false)
local controller
local activeId, shownId, completedId
local busy, destroyed = false, false
local openedAt = os.clock() + (Config.Window.OpenDelay or 0.6)
local connections = {}

local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end

local function collect(fromClose)
    if busy or destroyed or not activeId or not controller.IsOpen() then return end
    local claimId = activeId
    busy = true
    activeId = nil
    Window.SetStatus(gui, "")
    controller.Close()
    task.spawn(function()
        local ok, result = pcall(function() return claimRemote:InvokeServer(claimId) end)
        if destroyed then return end
        busy = false
        if ok and type(result) == "table" and result.Ok == true and result.Id == claimId then
            completedId = claimId
            pcall(function() require(RS.Shared.Sfx).play("reward") end)
        elseif fromClose then
            shownId = nil
        else
            activeId = claimId
            Window.SetStatus(gui, ok and type(result) == "table" and result.Message
                or "Could not collect your reward. Please try again.")
            controller.Open()
        end
    end)
end

controller = Window.Adopt(gui, { OnClaim = function() collect(false) end, OnClose = function() collect(true) end })
controller.Close()

local function state()
    local amount = player:GetAttribute("OfflineRewardAmount")
    local id = player:GetAttribute("OfflineRewardId")
    local valid = player:GetAttribute("OfflineRewardReady") == true and type(id) == "string"
        and #id > 0 and id ~= completedId and type(amount) == "number"
        and amount == amount and amount > 0 and amount < math.huge
    return valid and id or nil, valid and amount or 0
end

local function refresh()
    if destroyed or busy then return end
    local id, amount = state()
    if not id then
        activeId = nil
        controller.Close()
        return
    end
    activeId = id
    Window.SetReward(gui, fmtMoney(amount))
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if shownId ~= id and os.clock() >= openedAt and humanoid and humanoid.Health > 0
        and not GuiService.MenuIsOpen then
        bus:Fire("OfflineEarnings")
        shownId = id
        controller.Open()
    end
end

for _, attribute in ipairs({ "OfflineRewardId", "OfflineRewardAmount", "OfflineRewardReady" }) do
    connect(player:GetAttributeChangedSignal(attribute), function() task.defer(refresh) end)
end
connect(player.CharacterAdded, function() task.defer(refresh) end)
connect(bus.Event, function(id)
    if id ~= "OfflineEarnings" and controller.IsOpen() then collect() end
end)
connect(UIS.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.Escape and not GuiService.MenuIsOpen then
        controller.RequestClose()
    end
end)

task.spawn(function()
    while not destroyed do
        refresh()
        task.wait(0.25)
    end
end)

do
    local win = gui:FindFirstChild("OfflineEarnings", true)
    local rays = win and win:FindFirstChild("Rays", true)
    if rays then
        connect(game:GetService("RunService").Heartbeat, function(dt)
            if win.Visible then rays.Rotation = (rays.Rotation + dt * 8) % 360 end
        end)
    end
end

connect(script.Destroying, function()
    destroyed = true
    controller.Destroy()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
end)
