local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local plr = Players.LocalPlayer
local remote = RS:WaitForChild("Remotes"):WaitForChild("FreeReward")
local openPanel = RS.Remotes:FindFirstChild("OpenPanel")

local gui = plr:WaitForChild("PlayerGui"):WaitForChild("RewardNotice", math.huge)
local note = gui:WaitForChild("Note")
note.Visible = false
local NOTE_INK = note.TextColor3

local token = 0
local function say(text, colour)
    note.Text = text
    note.TextColor3 = colour or NOTE_INK
    note.Visible = true
    token += 1
    local mine = token
    task.delay(2.6, function()
        if token == mine then note.Visible = false end
    end)
end

local state = { claimed = false, joined = false }

remote.OnClientEvent:Connect(function(action, arg)
    if action == "state" and type(arg) == "table" then
        state.claimed = arg.claimed == true
        state.joined = arg.joined == true
    elseif action == "granted" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("reward")
        state.claimed = true
        say("Reward claimed!", Color3.fromRGB(126, 255, 120))
    elseif action == "denied" then
        if arg == "already claimed" then
            say("You already claimed the group reward")
        elseif arg == "join the group first" then
            say("Join the group first")
        else
            say("Reward unavailable")
        end
    end
end)

task.spawn(function()
    task.wait(2)
    remote:FireServer("get")
end)

task.spawn(function()
    local map = workspace:WaitForChild("GameWorld")
    local rewards = map:WaitForChild("Rewards", math.huge)
    local ring = rewards:WaitForChild("GroupChestRing", math.huge)
    local cf, size = ring:GetBoundingBox()
    local centre = cf.Position
    local halfX, halfZ = size.X / 2, size.Z / 2
    local inside = false
    while true do
        task.wait(0.15)
        local ch = plr.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if root then
            local rel = cf:PointToObjectSpace(root.Position)
            local flat = math.max(math.abs(rel.X) - halfX, math.abs(rel.Z) - halfZ)
            local level = math.abs(root.Position.Y - centre.Y) < 12
            if not inside and level and flat <= 0 and not plr:GetAttribute("Trading") then
                inside = true

                remote:FireServer("get")
                if state.claimed then
                    say("You already claimed the group reward")
                end
                local panels = plr.PlayerGui:FindFirstChild("GamePanels")
                local shell = panels and panels:FindFirstChild("FreeRewards")
                if not openPanel then
                    say("The rewards window hasn't loaded yet")
                elseif not (shell and shell.Visible) then
                    openPanel:Fire("FreeRewards")
                end
            elseif inside and (flat > 3 or not level) then
                inside = false

                if _G.ClosePanels then pcall(_G.ClosePanels) end
            end
        end
    end
end)
