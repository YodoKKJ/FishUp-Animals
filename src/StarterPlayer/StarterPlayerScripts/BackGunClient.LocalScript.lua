local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Rods = require(RS:WaitForChild("RodConfig"))
local rodModels = RS:WaitForChild("RodModels")

local TILT = math.rad(38)
local GAP = 0.05
local DOWN = -0.15

local worn = {}

local function wantShown(who)
	if who == Players.LocalPlayer then
		-- our own rod stays on the back until the hand actually grabs it at the dock
		return who:GetAttribute("RodInHand") ~= true and who:GetAttribute("OnTreadmill") ~= true
	end
	return who:GetAttribute("Throwing") ~= true and who:GetAttribute("OnTreadmill") ~= true
end

local function clear(who)
	local w = worn[who]
	if w and w.model then w.model:Destroy() end
	worn[who] = nil
end

local function build(who)
	local ch = who.Character
	local torso = ch and (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"))
	if not torso then return end
	local def = Rods.byId(who:GetAttribute("Rod") or "") or Rods.byId(Rods.DEFAULT)
	local src = def and rodModels:FindFirstChild(def.model)
	if not (src and src:GetAttribute("Gun")) then return end
	local m = src:Clone()
	m.Name = "BackGun"
	m:ScaleTo(m:GetScale() * (src:GetAttribute("HoldScale") or 0.6))
	local box, size = m:GetBoundingBox()
	local rel = box:Inverse() * m:GetPivot()
	local tip = m:FindFirstChild("Tip")
	local flip = tip and box:PointToObjectSpace(tip.Position).X < 0
	local angle = flip and (TILT + math.pi) or TILT
	local back = torso.CFrame * CFrame.new(0, DOWN, torso.Size.Z / 2 + size.Z / 2 + GAP) * CFrame.Angles(0, 0, angle)
	m:PivotTo(back * rel)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = torso
			w.Part1 = p
			w.Parent = p
		end
	end
	m.Parent = ch
	worn[who] = { model = m, key = tostring(who:GetAttribute("Rod")) }
end

local function refresh(who)
	local w = worn[who]
	local ch = who.Character
	local ok = ch and ch.Parent and wantShown(who)
	if not ok then
		clear(who)
		return
	end
	if w and w.model.Parent == ch and w.key == tostring(who:GetAttribute("Rod")) then return end
	clear(who)
	build(who)
end

local function bind(who)
	who:GetAttributeChangedSignal("Throwing"):Connect(function() refresh(who) end)
	who:GetAttributeChangedSignal("RodInHand"):Connect(function() refresh(who) end)
	who:GetAttributeChangedSignal("OnTreadmill"):Connect(function() refresh(who) end)
	who:GetAttributeChangedSignal("Rod"):Connect(function() refresh(who) end)
	who.CharacterAdded:Connect(function(ch)
		clear(who)
		ch:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.5)
		refresh(who)
	end)
	who.CharacterRemoving:Connect(function() clear(who) end)
	if who.Character then task.defer(refresh, who) end
end

for _, who in ipairs(Players:GetPlayers()) do bind(who) end
Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(clear)

task.spawn(function()
	while true do
		task.wait(2)
		for _, who in ipairs(Players:GetPlayers()) do refresh(who) end
	end
end)
