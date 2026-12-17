local Paint = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

Paint.TIER = {
    [1] = { tint = nil,                 amount = 0.00, glow = false },
    [2] = { tint = rgb(150, 230, 160),  amount = 0.14, glow = false },
    [3] = { tint = rgb(120, 180, 246),  amount = 0.20, glow = false },
    [4] = { tint = rgb(250, 205, 110),  amount = 0.24, glow = true  },
}

local function words(name)    local spaced = name:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
    local t = {}
    for w in spaced:lower():gmatch("%a+") do t[w] = true end
    return t
end

local HEAD  = { "head" }
local EYES  = { "eye", "pupil" }
local SNOUT = { "nose", "snout", "muzzle", "beak", "bill", "mouth", "jaw" }
local TAILS = { "tail" }

local function centroid(parts, list)
    local sum, n = Vector3.zero, 0
    for _, p in ipairs(parts) do
        if p:IsA("BasePart") then
            local hit = list == nil
            if not hit then
                local name = p.Name:lower()
                for _, k in ipairs(list) do
                    if name:find(k, 1, true) then hit = true break end
                end
            end
            if hit then
                sum += p.Position
                n += 1
            end
        end
    end
    return n > 0 and sum / n or nil
end

function Paint.frontDir(parts, up)
    up = up or Vector3.yAxis
    local front = centroid(parts, EYES) or centroid(parts, SNOUT) or centroid(parts, HEAD)
    local back = centroid(parts, TAILS) or centroid(parts)
    if not (front and back) then return nil end
    local d = front - back
    d -= up * d:Dot(up)
    if d.Magnitude < 1e-3 then return nil end
    return d.Unit
end

function Paint.previewEye(front, up)
    up = up or Vector3.yAxis
    return (front + front:Cross(up) * 0.55 + up * 0.3).Unit
end

function Paint.pivotOf(source)
    if typeof(source) ~= "Instance" then return nil end
    if source:IsA("Tool") then
        local handle = source:FindFirstChild("Handle")
        local offset = handle and handle:GetAttribute("PivotOffset")
        if typeof(offset) == "CFrame" then return handle.CFrame * offset end
        return nil
    end
    if source:IsA("Model") then return source:GetPivot() end
    return nil
end

function Paint.viewDir(parts, source)
    local pivot = Paint.pivotOf(source)
    if pivot then
        return Paint.previewEye(pivot.LookVector, pivot.UpVector), pivot.UpVector
    end
    local front = Paint.frontDir(parts)
    if not front then return nil end
    return Paint.previewEye(front), Vector3.yAxis
end

function Paint.paint(model, tier)
    if model:GetAttribute("Design") ~= "StudsBlock" then return end
    local rule = Paint.TIER[tier or 1] or Paint.TIER[1]
    if not (rule.tint and rule.amount > 0) then return end
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") and p.Transparency < 1 then
            local tok = words(p.Name)
            if not (tok.eye or tok.glint or tok.mouth) then
                p.Color = p.Color:Lerp(rule.tint, rule.amount)
            end
        end
    end
end

return Paint
