local A = {}
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local T = require(RS:WaitForChild("ThrowConfig"))

local Y = '<font color="#FFE33C">%s</font>'
local G = '<font color="#7CFF4F">%s</font>'
local FIRST_BAIT = "Worm"

local function root(p)
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function world()
	return workspace:FindFirstChild("GameWorld")
end
local function gui(p, ...)
	local o = p:FindFirstChild("PlayerGui")
	for _, n in ipairs({ ... }) do
		o = o and o:FindFirstChild(n)
	end
	return o
end
local function shown(o)
	if not (o and o:IsA("GuiObject")) then return false end
	local a = o
	while a and not a:IsA("PlayerGui") do
		if a:IsA("GuiObject") and not a.Visible then return false end
		if a:IsA("LayerCollector") and not a.Enabled then return false end
		a = a.Parent
	end
	return o.AbsoluteSize.X > 0
end
local function enabled(o)
	return o ~= nil and o:IsA("LayerCollector") and o.Enabled
end
local function pivotOf(o)
	if not o then return nil end
	if o:IsA("Model") then return o:GetPivot().Position end
	if o:IsA("BasePart") then return o.Position end
	return nil
end
local function myPen(p)
	local w = world()
	local pens = w and w:FindFirstChild("SpawnPens")
	for _, pen in ipairs(pens and pens:GetChildren() or {}) do
		if pen:GetAttribute("OwnerUserId") == p.UserId then return pen end
	end
	return nil
end
local function penCentre(p)
	local pen = myPen(p)
	if not pen then return nil end
	local cf = pen:GetBoundingBox()
	return cf.Position
end
local function inPen(p)
	local pen, r = myPen(p), root(p)
	if not (pen and r) then return false end
	local cf, size = pen:GetBoundingBox()
	local rel = cf:PointToObjectSpace(r.Position)
	return math.abs(rel.X) <= size.X / 2 + 2 and math.abs(rel.Z) <= size.Z / 2 + 2
end
local function near(p, pos, dist)
	local r = root(p)
	if not (r and pos) then return false end
	return (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(r.Position.X, 0, r.Position.Z)).Magnitude <= dist
end
local function barbell(p)
	local pen, w = myPen(p), world()
	local mills = w and w:FindFirstChild("Treadmills")
	local mill = pen and mills and mills:FindFirstChild("Mill_" .. pen.Name)
	return pivotOf(mill and (mill:FindFirstChild("PullPad") or mill))
end
-- Visible training bonus bubble (TrainingBonusClient: holder Frames with a UIScale, besides "Turbo")
local function trainingBubble(p)
	local g = gui(p, "TrainingBubble")
	if not enabled(g) then return nil end
	for _, c in ipairs(g:GetChildren()) do
		if c:IsA("Frame") and c.Name ~= "Turbo" and c:FindFirstChildOfClass("UIScale") and shown(c) then return c end
	end
	return nil
end
local function shopRing(name)
	local w = world()
	local shops = w and w:FindFirstChild("Shops")
	return pivotOf(shops and shops:FindFirstChild(name))
end
local function isAnimal(t)
	return t:IsA("Tool") and t:GetAttribute("AnimalZone") ~= nil
end
local function holdingAnimal(p)
	local t = p.Character and p.Character:FindFirstChildOfClass("Tool")
	return t ~= nil and isAnimal(t)
end
local function hasAnimal(p)
	local bag = p:FindFirstChildOfClass("Backpack")
	for _, t in ipairs(bag and bag:GetChildren() or {}) do
		if isAnimal(t) then return true end
	end
	return holdingAnimal(p)
end
local function coins(p)
	local w = p:FindFirstChild("wallet")
	local c = w and w:FindFirstChild("Coins")
	return c and c.Value or 0
end
local function device()
	local last = UIS:GetLastInputType()
	if last.Name:find("Gamepad") then return "pad" end
	if last == Enum.UserInputType.Touch or (UIS.TouchEnabled and not UIS.MouseEnabled) then return "touch" end
	return "keys"
end
local function castTip()
	local d = device()
	local what = G:format("power bar")
	if d == "pad" then return ("Hold %s to fill the %s, release to cast. Press %s when you see %s!"):format(Y:format("RT"), what, Y:format("RT"), Y:format("!")) end
	if d == "touch" then return ("Hold the screen to fill the %s, release to cast. Tap fast on %s!"):format(what, Y:format("!")) end
	return ("Hold %s to fill the %s, release to cast. Click fast on %s!"):format(Y:format("click"), what, Y:format("!"))
end
local function placeTip()
	local d = device()
	local tank = Y:format("plot")
	if d == "pad" then return ("Stand in your %s and press %s"):format(tank, G:format("R2")) end
	if d == "touch" then return ("%s inside your %s to put it there"):format(G:format("Tap"), tank) end
	return ("%s inside your %s to put it there"):format(G:format("Click"), tank)
end
local function castGuide(p, tip)
	if enabled(gui(p, "FishingHud")) then return { NoDim = true, Tip = castTip(), TipY = 0.1 } end
	if p:GetAttribute("Throwing") == true then return { Tip = tip } end
	return { Target = T.CENTER, Tip = ("Walk to the %s to start fishing"):format(Y:format("fishing dock")) }
end

function A.WindowOpen(p)
	local blur = Lighting:FindFirstChild("PanelBlur")
	if blur ~= nil and blur.Enabled then return true end
	-- Auto Sell window has no blur: count it as an open window too
	return enabled(gui(p, "AutoSellGui"))
end

function A.TileButton(p, step)
	if not step or not step.Tile then return nil end
	local group = gui(p, "MenuTiles", step.Tile[1], step.Tile[2])
	return group and group:FindFirstChildWhichIsA("GuiButton")
end

function A.Paused(p, step)
	if p:GetAttribute("LoadingComplete") ~= true then return true end
	if p:GetAttribute("Trading") == true then return true end
	if p:GetAttribute("OnTreadmill") == true and not (step and (step.Id == "train" or step.WhileTraining)) then return true end
	if step and step.Tile and A.WindowOpen(p) then return true end
	if enabled(gui(p, "LoadingScreen")) then return true end
	if enabled(gui(p, "ThrowResult")) then return true end
	local barUp = enabled(gui(p, "FishingHud"))
	if p:GetAttribute("Throwing") == true and not barUp then return true end
	if A.WindowOpen(p) then
		if step and step.Id == "bait" and shown(gui(p, "BaitShopGui", "BaitShop")) then return false end
		return true
	end
	return false
end

function A.Guide(p, step, advance)
	if not step.Info then advance("Advance") end
	if step.Id == "shore" then
		if p:GetAttribute("Throwing") == true then return { Tip = step.Title } end
		return { Target = T.CENTER }
	elseif step.Id == "cast" then
		return castGuide(p, step.Title)
	elseif step.Id == "catch" then
		return castGuide(p, ("Cast again to %s an animal"):format(G:format("hook")))
	elseif step.Id == "place" then
		if not hasAnimal(p) then return castGuide(p, ("Cast to %s an animal"):format(G:format("hook"))) end
		if not holdingAnimal(p) then
			local bar = gui(p, "PetBag", "Hotbar")
			if shown(bar) then return { TargetUI = bar, NoDim = true, Tip = ("Take your %s from the hotbar"):format(Y:format("animal")) } end
			return { Tip = ("Take your %s from your backpack"):format(Y:format("animal")) }
		end
		if inPen(p) then return { Tip = placeTip() } end
		return { Target = penCentre(p) }
	elseif step.Id == "train" then
		local at = barbell(p)
		if p:GetAttribute("OnTreadmill") == true then return { Tip = step.Title, TipY = 0.3 } end
		if near(p, at, 6) then return { Tip = ("Step up to your %s"):format(Y:format("fishing pond")) } end
		return { Target = at }
	elseif step.Id == "bait" then
		local shop = gui(p, "BaitShopGui", "BaitShop")
		if shown(shop) then
			local card = gui(p, "BaitShopGui", "BaitShop", "Frame", "Cards", FIRST_BAIT)
			local buy = card and card:FindFirstChild("Card") and card.Card:FindFirstChild("Price")
			return { TargetUI = buy, Below = true, NoDim = true, Tip = ("Buy the %s"):format(G:format(require(RS:WaitForChild("FoodConfig")).byId(FIRST_BAIT).name)) }
		end
		local price = 500
		pcall(function()
			local def = require(RS:WaitForChild("FoodConfig")).byId(FIRST_BAIT)
			price = def and def.price or price
		end)
		if coins(p) < price then
			return { Tip = ("Your %s earns money. Get %s, then buy bait"):format(Y:format("plot"), G:format("$" .. price)) }
		end
		local ring = shopRing("ShopFoodRing")
		if near(p, ring, 6) then return { Tip = ("Step into the %s shop"):format(Y:format("Bait")) } end
		return { Target = ring }
	elseif step.Id == "info_bubbles" then
		local bubble = p:GetAttribute("OnTreadmill") == true and trainingBubble(p)
		if bubble then return { TargetUI = bubble, NoDim = true, Below = true, Tip = step.Title } end
		return { Tip = step.Title, TipY = p:GetAttribute("OnTreadmill") == true and 0.3 or nil }
	elseif step.Tile then
		return { TargetUI = gui(p, "MenuTiles", step.Tile[1], step.Tile[2]), NoDim = true,
			Side = step.Tile[1] == "RightTiles" and "left" or "right" }
	elseif step.Info then
		return { Tip = step.Title }
	end
	return {}
end
return A
