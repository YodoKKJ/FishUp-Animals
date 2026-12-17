local Navigation = {}
local registrations = setmetatable({}, { __mode = "k" })

function Navigation.RegisterBack(root, callback)
    assert(typeof(root) == "Instance" and root:IsA("GuiObject"), "A GUI root is required")
    assert(type(callback) == "function", "A close callback is required")
    local previous = registrations[root]
    if previous then previous.Connection:Disconnect() end
    local record = { Callback = callback }
    registrations[root] = record
    record.Connection = root.Destroying:Connect(function()
        if registrations[root] == record then registrations[root] = nil end
    end)
    return function()
        if registrations[root] ~= record then return end
        registrations[root] = nil
        record.Connection:Disconnect()
    end
end

function Navigation.Back(root)
    local current = root
    while current do
        local record = registrations[current]
        if record then
            record.Callback()
            return true
        end
        current = current.Parent
    end
    return false
end

return Navigation
