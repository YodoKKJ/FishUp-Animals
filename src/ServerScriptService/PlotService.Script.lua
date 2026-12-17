local Players = game:GetService("Players")

local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))

local map = workspace:WaitForChild("GameWorld")
local pens = map:WaitForChild("SpawnPens")
local mills = map:WaitForChild("Treadmills")

local UpgradeCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("UpgradeConfig"))
local AWARD_EVERY = UpgradeCfg.MILL.awardEvery or 0.5

local TICK = 0.05

local ENTRY_ACROSS = 1.0
local ENTRY_DWELL = 0
local ENTRY_BELOW = 1.0
local ENTRY_ABOVE = 5

local EXIT_COOLDOWN = 1.0

local PAD_BELOW = 5
local PAD_HEIGHT = 10

local STAY_RADIUS = 2.5
local STAY_BELOW = 9
local STAY_ABOVE = 4


local BAR_FACE = Vector3.new(0, 0, 1)
local BAR_BEHIND = 1.4

local plots = {}

for _, pen in ipairs(pens:GetChildren()) do
    local mill = mills:FindFirstChild("Mill_" .. pen.Name)
    if mill then
        local sign = pen:FindFirstChild("Sign")
        local cf = pen:GetBoundingBox()
        plots[#plots + 1] = {
            name = pen.Name,
            pen = pen,
            mill = mill,
            penSign = sign,
            millSign = mill:FindFirstChild("Sign"),
            centre = Vector3.new(cf.Position.X, 0, cf.Position.Z),
            owner = nil,
        }
    end
end
table.sort(plots, function(a, b) return a.name < b.name end)

for index, plot in ipairs(plots) do
    plot.index = index
    plot.pen:SetAttribute("OwnerUserId", 0)
    plot.pen:SetAttribute("OwnerName", "")
    plot.pen:SetAttribute("PlotLevel", 1)
    plot.mill:SetAttribute("OwnerUserId", 0)
    plot.mill:SetAttribute("MillLevel", 1)
    plot.mill:SetAttribute("Running", false)
end


local byPlayer = {}

local function release(plr)
    local plot = byPlayer[plr]
    if not plot then return end
    byPlayer[plr] = nil
    plot.owner = nil
    plot.pen:SetAttribute("OwnerUserId", 0)
    plot.pen:SetAttribute("OwnerName", "")
    plot.mill:SetAttribute("OwnerUserId", 0)
    plot.mill:SetAttribute("Running", false)
    plot.pen:SetAttribute("PlotLevel", 1)
    plot.mill:SetAttribute("MillLevel", 1)
end

local function assign(plr)
    for _, plot in ipairs(plots) do
        if not plot.owner then
            plot.owner = plr
            byPlayer[plr] = plot
            plot.pen:SetAttribute("OwnerUserId", plr.UserId)
            plot.pen:SetAttribute("OwnerName", plr.DisplayName)
            plot.mill:SetAttribute("OwnerUserId", plr.UserId)
            return plot
        end
    end
    return nil
end

local function noPlot(plr)
    local hops = 0
    pcall(function()
        local data = plr:GetJoinData().TeleportData
        hops = type(data) == "table" and tonumber(data.PlotHops) or 0
    end)
    if hops >= 2 then
        plr:Kick("This server is full (all plots are taken). Please rejoin to get another server.")
        return
    end
    local ok = pcall(function()
        local options = Instance.new("TeleportOptions")
        options:SetTeleportData({ PlotHops = hops + 1 })
        game:GetService("TeleportService"):TeleportAsync(game.PlaceId, { plr }, options)
    end)
    if not ok then
        plr:Kick("This server is full (all plots are taken). Please rejoin to get another server.")
    end
end

game:GetService("TeleportService").TeleportInitFailed:Connect(function(plr)
    if plr.Parent and not byPlayer[plr] then
        plr:Kick("This server is full (all plots are taken). Please rejoin to get another server.")
    end
end)

Players.PlayerAdded:Connect(function(plr)
    if not assign(plr) then
        noPlot(plr)
    end
end)

Players.PlayerRemoving:Connect(release)

for _, plr in ipairs(Players:GetPlayers()) do
    if not byPlayer[plr] then
        if not assign(plr) then
            noPlot(plr)
        end
    end
end

local function rootOf(plr)
    local ch = plr.Character
    return ch and ch:FindFirstChild("HumanoidRootPart") or nil
end

local padOf = {}
for _, plot in ipairs(plots) do
    local pad = plot.mill:FindFirstChild("PullPad", true)
    local bar = plot.mill:FindFirstChild("Bar", true)
    local face = BAR_FACE
    if bar and plot.pen then
        local penCentre = plot.pen:IsA("Model") and plot.pen:GetBoundingBox().Position or plot.pen.Position
        local d = (bar.Position - penCentre) * Vector3.new(1, 0, 1)
        if d.Magnitude > 0.1 then
            face = math.abs(d.X) > math.abs(d.Z) and Vector3.new(math.sign(d.X), 0, 0) or Vector3.new(0, 0, math.sign(d.Z))
        end
    end
    local dummy = plot.mill:FindFirstChild("TargetDummy")
    if bar and dummy then
        local d = (dummy:GetPivot().Position - bar.Position) * Vector3.new(1, 0, 1)
        if d.Magnitude > 0.5 then face = d.Unit end
    end
    padOf[plot.index] = {
        cf = pad and pad.CFrame or nil,
        size = pad and pad.Size or nil,
        bar = bar and bar.CFrame or nil,
        barSize = bar and bar.Size or Vector3.new(6, 0.6, 0.6),
        face = face,
    }
end

local function onEntryPad(root, pad)
    if not pad.cf then return false end
    local p = pad.cf:PointToObjectSpace(root.Position)
    return Vector2.new(p.X, p.Z).Magnitude <= pad.size.X / 2 * ENTRY_ACROSS
       and p.Y > -ENTRY_BELOW and p.Y <= ENTRY_ABOVE
end

local function onPadAny(root, pad)
    if not pad.cf then return false end
    local p = pad.cf:PointToObjectSpace(root.Position)
    return Vector2.new(p.X, p.Z).Magnitude <= pad.size.X / 2 + 1
       and p.Y > -PAD_BELOW and p.Y <= PAD_HEIGHT
end

local function atBar(root, pad)
    if not pad.bar then return false end
    local p = pad.bar:PointToObjectSpace(root.Position)
    return math.abs(p.X) <= STAY_RADIUS
       and math.abs(p.Z) <= STAY_RADIUS
       and p.Y > -STAY_BELOW and p.Y <= STAY_ABOVE
end

local function padState(root, pad, wasRunning, armed, offAt)
    if wasRunning then
        return atBar(root, pad), true
    end

    local cooled = (not offAt) or (os.clock() - offAt >= EXIT_COOLDOWN)

    if not armed then
        armed = not onPadAny(root, pad)
        if not armed then return false, false end
    end

    if not cooled then return false, true end

    return onEntryPad(root, pad) or atBar(root, pad), true
end

local function hangCF(pad, ch, root)
    if not (pad.bar and pad.cf) then return nil end
    local face = pad.face or BAR_FACE
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local y = pad.cf.Position.Y + pad.size.Y / 2 + (hum and hum.HipHeight or 2) + root.Size.Y / 2
    local b = pad.bar.Position
    local spot = Vector3.new(b.X, y, b.Z) - face * BAR_BEHIND
    return CFrame.lookAt(spot, spot + face)
end

local function dropCF(pad, hum, root)
    local face = pad.face or BAR_FACE
    local p = root.Position
    local y = pad.cf.Position.Y + pad.size.Y / 2 + hum.HipHeight + root.Size.Y / 2 + 0.1
    local spot = Vector3.new(p.X, y, p.Z)
    return CFrame.lookAt(spot, spot + face)
end

local function setRunning(plot, running)
    local plr = plot.owner
    if not plr then return end
    plr:SetAttribute("OnTreadmill", running)

    local ch = plr.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (root and hum) then return end
    local pad = padOf[plot.index]

    if running then
        local cf = hangCF(pad, ch, root)
        if not cf then return end
        root.Anchored = true
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = cf
        plot.hangRoot = root
        return
    end

    if plot.hangRoot == root then
        local back = atBar(root, pad)
        root.Anchored = false
        if back and pad.cf then root.CFrame = dropCF(pad, hum, root) end
    end
    plot.hangRoot = nil
end

local exitRemote = Instance.new("RemoteEvent")
exitRemote.Name = "PullBarExit"
exitRemote.Parent = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local shotRemote = Instance.new("RemoteEvent")
shotRemote.Name = "TargetShot"
shotRemote.Parent = exitRemote.Parent

exitRemote.OnServerEvent:Connect(function(plr)
    local plot = byPlayer[plr]
    if plot then plot.jumpOff = true end
end)

task.spawn(function()
    while true do
        task.wait(TICK)
        for _, plot in ipairs(plots) do
            local running = false
            if plot.owner then
                local mult = (_G.SpeedMult and _G.SpeedMult(plot.owner) or 1) * (_G.GlobalBoost and _G.GlobalBoost.value("speed") or 1) * (_G.RebirthMult and _G.RebirthMult(plot.owner) or 1) * (tonumber(plot.owner:GetAttribute("TrailTrain")) or 1)
                if plot.owner:GetAttribute("TrainMult") ~= mult then plot.owner:SetAttribute("TrainMult", mult) end
                local root = rootOf(plot.owner)
                if root then

                    local was = plot.mill:GetAttribute("Running")
                    local now, armed = padState(root, padOf[plot.index], was,
                        plot.armed ~= false, plot.offAt)
                    plot.armed = armed

                    if now and not was then
                        plot.dwell = (plot.dwell or 0) + TICK
                        if ENTRY_DWELL > 0 and plot.dwell < ENTRY_DWELL then now = false end
                    elseif not now then
                        plot.dwell = 0
                    end
                    if now and was then
                        local hum = plot.owner.Character
                            and plot.owner.Character:FindFirstChildOfClass("Humanoid")
                        local moving = hum and hum.MoveDirection.Magnitude > 0.1

                        if not moving then plot.moveArmed = true end
                        if plot.moveArmed and moving then now = false end
                        if plot.jumpOff then now = false end
                    end
                    if now and _G.Profile and _G.Profile.get(plot.owner) then
                        running = true
                        plot.owed = (plot.owed or 0) + TICK
                        if plot.owed >= AWARD_EVERY then
                            plot.owed = plot.owed - AWARD_EVERY
                            local level = plot.mill:GetAttribute("MillLevel") or 1
                            local award = UpgradeCfg.award(level) * mult
                            plot.awardLeft = (plot.awardLeft or 0) + award
                            local whole = math.floor(plot.awardLeft)
                            plot.awardLeft = plot.awardLeft - whole
                            Training.add(plot.owner, whole)
                            if whole > 0 then shotRemote:FireAllClients(plot.owner, whole, plot.mill) end
                        end
                    end
                end
            end
            if plot.mill:GetAttribute("Running") ~= running then
                plot.mill:SetAttribute("Running", running)
                plot.moveArmed = false
                plot.jumpOff = false
                setRunning(plot, running)

                if not running then
                    plot.owed = 0
                    plot.armed = false
                    plot.offAt = os.clock()
                end
            end
        end
    end
end)

_G.Plots = {
    of = function(plr) return byPlayer[plr] end,
}
