local M = {}
function M.New(options)
    local busy, open, destroyed = false, false, false
    local clock = options.Clock or os.clock
    local spawn = options.Spawn or task.spawn
    local last = -math.huge
    local self = {}
    local closed
    if options.Closed then
        closed = options.Closed:Connect(function(player)
            if not options.Player or player == options.Player then open = false end
        end)
    end
    local function notify(message)
        if not destroyed and options.Notify then options.Notify(message) end
    end
    function self.Request()
        if destroyed or busy or open or clock() - last < 1 then return false end
        busy, last = true, clock()
        spawn(function()
            local ok, allowed = pcall(options.CanInvite)
            if destroyed then return end
            if not ok or allowed ~= true then
                busy = false
                notify("Invites aren't available right now.")
                return
            end
            open = true
            local shown = pcall(options.Prompt)
            busy = false
            if not shown then
                open = false
                notify("Unable to open invites. Please try again.")
            end
        end)
        return true
    end
    function self.Destroy()
        destroyed = true
        if closed then closed:Disconnect() end
    end
    return self
end
return M
