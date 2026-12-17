return function(log)
	local Z0, BASE, STEP = -108, 200, 20
	local function bounds(n) local top = Z0 for i = 1, n - 1 do top -= BASE + (i - 1) * STEP end return top, top - (BASE + (n - 1) * STEP) end
	local RGB = Color3.fromRGB
	local M = Enum.Material
	local TINT = {
		{ RGB(70, 175, 210), 0.45 }, { RGB(55, 145, 115), 0.4 }, { RGB(95, 150, 195), 0.45 }, { RGB(85, 115, 60), 0.35 },
		{ RGB(160, 140, 85), 0.4 }, { RGB(50, 205, 200), 0.45 }, { RGB(30, 225, 215), 0.45 }, { RGB(45, 125, 80), 0.35 },
		{ RGB(15, 75, 175), 0.3 }, { RGB(175, 225, 248), 0.4 }, { RGB(115, 100, 75), 0.35 }, { RGB(70, 95, 50), 0.35 },
		{ RGB(195, 95, 225), 0.4 }, { RGB(95, 175, 160), 0.4 }, { RGB(90, 70, 210), 0.35 }, { RGB(255, 95, 15), 0.1, M.Neon },
		{ RGB(200, 235, 255), 0.35 }, { RGB(75, 90, 105), 0.3 }, { RGB(12, 8, 35), 0.15 }, { RGB(55, 0, 85), 0.25, M.Neon },
	}
	local n = 0
	for _, f in ipairs(workspace.GameWorld.Zones:GetChildren()) do
		local zn = tonumber(f.Name:match("^Zone(%d+)_"))
		local wy = f:GetAttribute("WaterY")
		local sea = f:FindFirstChild("Sea")
		if zn and wy and sea then
			local old = sea:FindFirstChild("SeaTint") if old then old:Destroy() end
			local t = TINT[zn]
			local top, bot = bounds(zn)
			local p = Instance.new("Part")
			p.Name = "SeaTint"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = Vector3.new(158, 0.2, top - bot)
			p.CFrame = CFrame.new(1500, wy - 0.7, (top + bot) / 2)
			p.Color = t[1]
			p.Transparency = t[2]
			p.Material = t[3] or M.SmoothPlastic
			p.Parent = sea
			f:SetAttribute("SeaColor", t[1])
			n += 1
		end
	end
	return n
end
