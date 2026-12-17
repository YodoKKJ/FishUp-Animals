local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local Money = require(RS:WaitForChild("MonetizationConfig"))
local CFG = Money.SERVER_BOOST or {}
local STEPS = CFG.steps or { 2, 4, 8 }
local K = UIKit.Palette
local RAY_SPEED = 8

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local remote = RS:WaitForChild("Remotes"):WaitForChild("Shop")

local shop = pg:WaitForChild("ShopGui", math.huge):WaitForChild("Shop")
local panel = shop:WaitForChild("Frame"):WaitForChild("Body"):WaitForChild("ServerStatusRow"):WaitForChild("ServerBoost")
local info = panel:WaitForChild("Info")
local nowLabel = panel:WaitForChild("Now")
local nextLabel = panel:WaitForChild("Next")
local badge = panel:WaitForChild("Multiplier")
local muscle = panel:WaitForChild("Muscle")
local upCap = panel:WaitForChild("UpgradeCap")
local upBtn = panel:WaitForChild("Upgrade")
local timeCap = panel:WaitForChild("ExtendCap")
local timeBtn = panel:WaitForChild("Extend")

local function parts(btn)
	return btn:FindFirstChild("Value", true), btn:FindFirstChild("Mark", true)
end
local upValue, upMark = parts(upBtn)
local timeValue, timeMark = parts(timeBtn)
local rebaseUp = UIKit.reactToCursor(upBtn, true)
UIKit.reactToCursor(timeBtn, true)

local UP_X, TIME_X = upBtn.Position.X.Offset, timeBtn.Position.X.Offset
local MID_X = math.floor((UP_X + TIME_X) / 2 + 0.5)
local placedLive
local function place(live)
	if placedLive == live then return end
	placedLive = live
	local x = live and UP_X or MID_X
	upBtn.Position = UDim2.fromOffset(x, upBtn.Position.Y.Offset)
	upCap.Position = UDim2.fromOffset(x, upCap.Position.Y.Offset)
	timeBtn.Visible = live
	timeCap.Visible = live
	rebaseUp()
end

local function boost()
	local now = workspace:GetServerTimeNow()
	local mult = tonumber(workspace:GetAttribute("ServerBoostMult")) or 1
	local ends = tonumber(workspace:GetAttribute("ServerBoostEnds")) or 0
	local live = mult > 1 and ends > now
	return live and mult or 1, live and ends - now or 0, live
end

local function nextAfter(mult)
	for i, s in ipairs(STEPS) do
		if s == mult then return STEPS[i + 1] end
	end
	return STEPS[1]
end

local function upgradeFor(mult)
	for _, u in ipairs(CFG.upgrades or {}) do
		if u.mult == mult then return u end
	end
end

local function clock(s)
	s = math.max(0, math.floor(s))
	local h, m, sec = s // 3600, (s % 3600) // 60, s % 60
	if h > 0 then return ("%dh %d min %02ds"):format(h, m, sec) end
	if m > 0 then return ("%d min %02ds"):format(m, sec) end
	return ("%ds"):format(sec)
end

local priceOf = {}
local function price(e)
	if not e then return "" end
	local p = priceOf[e.key]
	if p == nil then
		p = e.price
		priceOf[e.key] = p
		task.spawn(function()
			priceOf[e.key] = Money.displayPrice(e.productId, false, e.price)
		end)
	end
	return tostring(p)
end

local function paint(btn, value, mark, text, on)
	value.Text = text
	if mark then mark.Visible = on end
	UIKit.repaint(btn, on and K.ready or K.lock)
	btn:SetAttribute("Active", on)
end

local function onSale(e)
	return e ~= nil and (tonumber(e.productId) or 0) > 0
end

local state = { live = false, maxed = false }

local function render()
	local mult, left, live = boost()
	local nextMult = nextAfter(mult)
	state.live, state.maxed = live, nextMult == nil
	if live then
		info.Text = ('Everyone trains <font color="#5CFF3F">x%d</font> for <font color="#FFDE33">%s</font>!'):format(mult, clock(left))
	else
		info.Text = 'Boost <font color="#FFDE33">everyone</font> on the server!'
	end
	nowLabel.Text = "x" .. mult
	badge.Text = "x" .. mult
	if nextMult then
		nextLabel.Text = "x" .. nextMult
		upCap.Text = ('Upgrade to <font color="#FFDE33">x%d</font>'):format(nextMult)
		local up = upgradeFor(nextMult)
		if onSale(up) then
			paint(upBtn, upValue, upMark, price(up), true)
		else
			paint(upBtn, upValue, upMark, "Soon", false)
		end
	else
		nextLabel.Text = "MAX"
		upCap.Text = 'Max <font color="#FFDE33">boost</font>!'
		paint(upBtn, upValue, upMark, "MAX", false)
	end
	timeCap.Text = ('<font color="#5CFF3F">+%d</font> Minutes'):format((CFG.extend and CFG.extend.minutes) or CFG.minutes or 15)
	place(live)
	if live then
		if onSale(CFG.extend) then
			paint(timeBtn, timeValue, timeMark, price(CFG.extend), true)
		else
			paint(timeBtn, timeValue, timeMark, "Soon", false)
		end
	end
end

upBtn.Activated:Connect(function()
	if state.maxed or upBtn:GetAttribute("Active") == false then return end
	remote:FireServer("serverBoost", "upgrade")
end)
timeBtn.Activated:Connect(function()
	if not state.live or timeBtn:GetAttribute("Active") == false then return end
	remote:FireServer("serverBoost", "extend")
end)

local rays = {}
local function track(d)
	if d:IsA("ImageLabel") and d.Name == "Rays" then rays[d] = true end
end
for _, d in ipairs(shop:GetDescendants()) do track(d) end
shop.DescendantAdded:Connect(track)
shop.DescendantRemoving:Connect(function(d) rays[d] = nil end)

local baseSize = muscle.Size.X.Offset
local t, acc = 0, 0
RunService.RenderStepped:Connect(function(dt)
	if not shop.Visible then return end
	t += dt
	for r in pairs(rays) do r.Rotation = (r.Rotation + dt * RAY_SPEED) % 360 end
	local beat = t % 1.6
	local pump = beat < 0.25 and math.sin(beat / 0.25 * math.pi) * 0.08 or 0
	local s = baseSize * (1 + 0.03 * math.sin(t * 2) + pump)
	muscle.Size = UDim2.fromOffset(s, s)
	muscle.Rotation = math.sin(t * 1.6) * 6
	acc += dt
	if acc >= 0.25 then
		acc = 0
		render()
	end
end)
workspace:GetAttributeChangedSignal("ServerBoostMult"):Connect(render)
workspace:GetAttributeChangedSignal("ServerBoostEnds"):Connect(render)
render()
