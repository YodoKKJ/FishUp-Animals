local TextService = game:GetService("TextService")

local Notice = {}

local function escape(text)
    return tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")
end

local function hex(color)
    return string.format("#%02X%02X%02X", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
end

function Notice.GetParts(gui)
    local canvas = gui:FindFirstChild("SafeCanvas")
    local row = canvas and canvas:FindFirstChild("Notice")
    local label = row and row:FindFirstChild("Value")
    local scale = row and row:FindFirstChild("Scale")
    return canvas, row, label, scale
end

function Notice.SetAmount(gui, amountText, config)
    local ui = config.UI or config
    local _, row, label = Notice.GetParts(gui)
    if not label then return false end
    amountText = tostring(amountText or "$0")
    local plain = "You earn " .. amountText .. "/Day offline!"
    label.Text = ('You earn <font color="%s">%s</font>/Day offline!'):format(
        hex(ui.AmountColor or Color3.fromRGB(71, 255, 41)), escape(amountText))
    local width = TextService:GetTextSize(plain, label.TextSize, label.Font, Vector2.new(10000, ui.RowHeight or 56)).X
    row.Size = UDim2.fromOffset(math.ceil(width) + 16, row.Size.Y.Offset)
    return true
end

function Notice.Measure(pen, config)
    if not pen or not pen:IsA("Model") then return nil end
    local pivot = pen:GetPivot()
    local lo = Vector3.new(math.huge, math.huge, math.huge)
    local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
    local count = 0
    for _, part in ipairs(pen:GetChildren()) do
        if part:IsA("BasePart") and part.Transparency < 1
            and part.Name ~= "OwnerBadgeAnchor" and part.Name ~= "Sign"
            and part:GetAttribute("ExcludePlotBounds") ~= true then
            local relative = pivot:ToObjectSpace(part.CFrame)
            local right, up, look = relative.RightVector, relative.UpVector, relative.LookVector
            local size = part.Size
            local half = Vector3.new(
                math.abs(right.X) * size.X + math.abs(up.X) * size.Y + math.abs(look.X) * size.Z,
                math.abs(right.Y) * size.X + math.abs(up.Y) * size.Y + math.abs(look.Y) * size.Z,
                math.abs(right.Z) * size.X + math.abs(up.Z) * size.Y + math.abs(look.Z) * size.Z) * 0.5
            lo = lo:Min(relative.Position - half)
            hi = hi:Max(relative.Position + half)
            count += 1
        end
    end
    if count == 0 then return nil end
    local region = config.Region or {}
    local inset = region.FenceInset or 1
    if hi.X - lo.X <= inset * 2 or hi.Z - lo.Z <= inset * 2 then return nil end
    return {
        Pivot = pivot,
        MinX = lo.X + inset,
        MaxX = hi.X - inset,
        MinZ = lo.Z + inset,
        MaxZ = hi.Z - inset,
        MinY = lo.Y - (region.BelowGround or 6),
        MaxY = lo.Y + (region.AboveGround or 18),
    }
end

function Notice.Contains(bounds, position)
    if not bounds or typeof(position) ~= "Vector3" then return false end
    local p = bounds.Pivot:PointToObjectSpace(position)
    return p.X >= bounds.MinX and p.X <= bounds.MaxX
        and p.Z >= bounds.MinZ and p.Z <= bounds.MaxZ
        and p.Y >= bounds.MinY and p.Y <= bounds.MaxY
end

return Notice
