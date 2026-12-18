local M = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- ordered from most common to rarest; Golden is the rarest (x5 money)
M.LIST = {
	{ id = "Diamond", name = "Diamond", chance = 40, mult = 1.5, dark = rgb(30, 175, 205), light = rgb(200, 255, 255) },
	{ id = "Frozen", name = "Frozen", chance = 100, mult = 2, dark = rgb(175, 215, 245), light = rgb(255, 255, 255) },
	{ id = "Lava", name = "Lava", chance = 100, mult = 2, dark = rgb(45, 18, 15), light = rgb(255, 115, 25), glow = rgb(255, 110, 30) },
	{ id = "Neon", name = "Neon", chance = 250, mult = 2.5, dark = rgb(255, 40, 190), light = rgb(70, 255, 235), glow = rgb(80, 255, 230) },
	{ id = "Shadow", name = "Shadow", chance = 500, mult = 3, dark = rgb(12, 8, 18), light = rgb(85, 65, 115), glow = rgb(150, 80, 230) },
	{ id = "Galaxy", name = "Galaxy", chance = 1000, mult = 3.5, dark = rgb(25, 20, 110), light = rgb(205, 120, 255), glow = rgb(140, 90, 255) },
	{ id = "Rainbow", name = "Rainbow", chance = 2500, mult = 4, rainbow = true, glow = rgb(255, 200, 255) },
	{ id = "Golden", name = "Golden", chance = 6000, mult = 5, dark = rgb(170, 110, 20), light = rgb(255, 232, 120), glow = rgb(255, 210, 60) },
}

-- dice luck helps the rare ones more: chance = luck ^ power / chance, power from LUCK_POWER_MIN (most
-- common) to LUCK_POWER_MAX (rarest)
M.LUCK_POWER_MIN = 0.13
M.LUCK_POWER_MAX = 0.33

local byId = {}
for i, m in ipairs(M.LIST) do
	m.order = i
	byId[m.id] = m
end

function M.byId(id)
	return id and byId[id] or nil
end

function M.luckOf(id)
	local m = byId[id or ""]
	return m and (m.mult - 1) * 100 or nil
end

function M.powerOf(m)
	local k = (m.order - 1) / math.max(1, #M.LIST - 1)
	return M.LUCK_POWER_MIN + (M.LUCK_POWER_MAX - M.LUCK_POWER_MIN) * k
end

function M.chanceOf(m, luck)
	return math.max(1, luck or 1) ^ M.powerOf(m) / m.chance
end

function M.roll(rng, luck)
	for i = #M.LIST, 1, -1 do
		local m = M.LIST[i]
		if rng:NextNumber() < math.min(1, M.chanceOf(m, luck)) then return m.id end
	end
	return nil
end

local function isEye(part)
	local n = part.Name:lower()
	return n:find("eye") or n:find("pupil")
end

local function luminance(c)
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

function M.apply(model, id)
	local m = byId[id or ""]
	if not (model and m) then return end
	model:SetAttribute("Mutation", m.id)
	local parts = {}
	local minY, maxY = math.huge, -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and not isEye(p) then
			table.insert(parts, p)
			minY = math.min(minY, p.Position.Y)
			maxY = math.max(maxY, p.Position.Y)
		end
	end
	for _, p in ipairs(parts) do
		local c = p.Color
		if m.rainbow then
			local h = (p.Position.Y - minY) / math.max(0.1, maxY - minY)
			p:SetAttribute("RainbowH", h)
			p.Color = Color3.fromHSV(h % 1, 0.75, 1)
			game:GetService("CollectionService"):AddTag(p, "MutationRainbow")
		else
			local k = math.clamp(luminance(c) * 1.15, 0, 1)
			p.Color = m.dark:Lerp(m.light, k)
		end
	end
	local root
	do
		local best = 0
		for _, p in ipairs(parts) do
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if v > best then root, best = p, v end
		end
	end
	if root then
		root:SetAttribute("Mutation", m.id)
		game:GetService("CollectionService"):AddTag(root, "MutationRoot")
	end
end

return M
