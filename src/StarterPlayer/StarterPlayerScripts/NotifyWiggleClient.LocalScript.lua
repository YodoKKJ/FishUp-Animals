local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "NotifyWiggle"
local PERIOD = 1.6
local SHAKE = 0.55
local ANGLE = 14
local POP = 0.14

local items = {}
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local function add(o)
	if not o:IsA("GuiObject") or items[o] or not o:IsDescendantOf(pg) then return end
	local sc = o:FindFirstChild("WiggleScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "WiggleScale"
		sc.Parent = o
	end
	items[o] = { scale = sc, rot = o.Rotation, seed = 0 }
end
local function remove(o)
	items[o] = nil
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, o in ipairs(CollectionService:GetTagged(TAG)) do add(o) end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for o, s in pairs(items) do
		if not o.Parent then
			items[o] = nil
		elseif o.Visible then
			local phase = (t + s.seed) % PERIOD
			local env = phase < SHAKE and (1 - phase / SHAKE) or 0
			o.Rotation = s.rot + ANGLE * env * math.sin(phase * 34)
			s.scale.Scale = 1 + POP * math.sin(math.min(phase / SHAKE, 1) * math.pi) * (env > 0 and 1 or 0)
		end
	end
end)
