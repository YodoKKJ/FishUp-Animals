local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local plr = Players.LocalPlayer
local map = workspace:WaitForChild("GameWorld")
local folder = map:WaitForChild("PlacedAnimals", 60)
if not folder then return end

local playerGui = plr:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("PetInfoGui", math.huge)
local card = gui:WaitForChild("Card")
local genderLabel = card:WaitForChild("Gender")
local weightLabel = card:WaitForChild("Weight")
card.Visible = false

local function attr(name, default)
    local v = card:GetAttribute(name)
    if v == nil then return default end
    return v
end

local function commas(n)
    local s = tostring(math.floor(n + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

local function weightText(kg)
    if not kg then return "" end
    if kg >= 100 then return commas(kg) .. "kg" end
    local s = ("%.2f"):format(kg):gsub("0+$", ""):gsub("%.$", "")
    return s .. "kg"
end

local function boxHit(cf, size, origin, dir)
    local o = cf:PointToObjectSpace(origin)
    local d = cf:VectorToObjectSpace(dir)
    local h = size / 2
    local tmin, tmax = 0, math.huge
    for _, axis in ipairs({ "X", "Y", "Z" }) do
        local oo, dd, hh = o[axis], d[axis], h[axis]
        if math.abs(dd) < 1e-6 then
            if oo < -hh or oo > hh then return nil end
        else
            local t1, t2 = (-hh - oo) / dd, (hh - oo) / dd
            if t1 > t2 then t1, t2 = t2, t1 end
            tmin = math.max(tmin, t1)
            tmax = math.min(tmax, t2)
            if tmin > tmax then return nil end
        end
    end
    return tmin
end

local function petAt(ray)
    local origin, dir = ray.Origin, ray.Direction.Unit
    local best, bestT
    for _, m in ipairs(folder:GetChildren()) do
        if m:IsA("Model") then
            local cf, size = m:GetBoundingBox()
            local t = boxHit(cf, size, origin, dir)
            if t and t < 400 and (not bestT or t < bestT) then best, bestT = m, t end
        end
    end
    if not best then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = plr.Character and { plr.Character, folder } or { folder }
    local hit = workspace:Raycast(origin, dir * bestT, params)
    if hit and hit.Instance.Transparency < 0.95 then return nil end
    return best
end

local function overGui(x, y)
    local inset = GuiService:GetGuiInset()
    for _, o in ipairs(playerGui:GetGuiObjectsAtPosition(x, y - inset.Y)) do
        if not o:IsDescendantOf(gui) and (o:IsA("GuiButton") or o.BackgroundTransparency < 0.9) then
            return true
        end
    end
    return false
end

local shown
local function fill(m)
    if shown == m then return end
    shown = m
    local female = m:GetAttribute("Gender") == "Female"
    genderLabel.Text = female and attr("FemaleText", "Female") or attr("MaleText", "Male")
    genderLabel.TextColor3 = female and attr("FemaleColor", Color3.fromRGB(255, 105, 190))
        or attr("MaleColor", Color3.fromRGB(80, 170, 255))
    weightLabel.Text = weightText(tonumber(m:GetAttribute("WeightKg")))
end

local function place(m)
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local cf, size = m:GetBoundingBox()
    local v, onScreen = cam:WorldToViewportPoint(cf.Position + Vector3.new(0, size.Y * attr("Height", 0.15), 0))
    if not onScreen then return false end
    card.Position = UDim2.fromOffset(v.X, v.Y)
    return true
end

local function hide()
    card.Visible = false
    shown = nil
end

local tapUntil = 0
local tapPet
local hoverPet, hoverAt = nil, 0

UIS.TouchTapInWorld:Connect(function(pos, processed)
    if processed then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local m = petAt(cam:ScreenPointToRay(pos.X, pos.Y))
    if not m then
        tapUntil = 0
        hide()
        return
    end
    tapPet = m
    tapUntil = os.clock() + attr("TapSeconds", 3)
    fill(m)
end)

RunService.RenderStepped:Connect(function()
    if os.clock() < tapUntil then
        if tapPet and tapPet.Parent == folder then
            card.Visible = place(tapPet)
        else
            tapUntil = 0
            hide()
        end
        return
    end
    local onPad = UIS:GetLastInputType().Name:find("Gamepad") ~= nil
    if (not onPad and not UIS.MouseEnabled) or (onPad and GuiService.SelectedObject) then
        if card.Visible then hide() end
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    if now - hoverAt >= 0.1 then
        hoverAt = now
        local point = onPad and cam.ViewportSize / 2 or UIS:GetMouseLocation()
        local guiY = point.Y + (onPad and GuiService:GetGuiInset().Y or 0)
        hoverPet = not overGui(point.X, guiY) and petAt(cam:ViewportPointToRay(point.X, point.Y)) or nil
    end
    local m = hoverPet
    if m and m.Parent ~= folder then m = nil end
    if not m then
        if card.Visible then hide() end
        return
    end
    fill(m)
    card.Visible = place(m)
end)
