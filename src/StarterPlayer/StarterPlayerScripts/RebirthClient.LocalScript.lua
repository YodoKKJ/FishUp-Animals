local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local Rebirth = require(RS:WaitForChild("RebirthConfig"))
local Money = require(RS:WaitForChild("MonetizationConfig"))

local plr = Players.LocalPlayer
local K = UIKit.Palette
local remotes = RS:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Rebirth")

local SKIP = Money.REBIRTH_SKIP or { productId = 0, price = 0 }

local stats = plr:WaitForChild("stats", math.huge)
local wallet = plr:WaitForChild("wallet", math.huge)

local PINK = { hi = Color3.fromRGB(255, 120, 220), base = Color3.fromRGB(240, 60, 190), sh = Color3.fromRGB(170, 20, 130) }

local short = require(RS:WaitForChild("GameConfig")).fmtShort

local function multText(m)
	local text = ("%.2f"):format(math.floor(m * 100 + 0.5) / 100):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. text .. " XP"
end

local screen = plr:WaitForChild("PlayerGui"):WaitForChild("RebirthPanel", math.huge)
local root = screen:WaitForChild("Rebirth")
local _, panel = UIKit.adoptWindow(root)

local function label(name)
	local b = root:FindFirstChild(name)
	return b and b:FindFirstChild("Label")
end

local levelLabel = label("Level")
local nowLabel = label("Now")
local nextLabel = label("Next")
local track = root:FindFirstChild("Progress")
local fill = track and track:FindFirstChild("Fill")
local progressLabel = track and track:FindFirstChild("Text")
local note = root:FindFirstChild("Note")
local petRow = root:FindFirstChild("PetNeed")
local Photos = require(RS:WaitForChild("PetIndexPhotos"))
local Cfg = require(RS:WaitForChild("GameConfig"))

local function photoOf(name)
	for zone, list in pairs(Photos.Zones) do
		for slot, e in pairs(list) do
			if e.Name == name then return zone, slot, e.Tier end
		end
	end
end

local function showPet(name, has)
	if not petRow then return end
	petRow.Visible = name ~= nil
	if not name then return end
	local zone, slot, tier = photoOf(name)
	local img = petRow:FindFirstChild("Photo")
	if img then
		local asset, offset, size = nil, nil, nil
		if zone then asset, offset, size = Photos.Get(zone, slot) end
		img.Image = asset or ""
		img.ImageRectOffset = offset or Vector2.zero
		img.ImageRectSize = size or Vector2.zero
	end
	local nameLabel = petRow:FindFirstChild("PetName")
	if nameLabel then
		nameLabel.Text = name
		local t = Cfg.TIERS and Cfg.TIERS[tier or 1]
		nameLabel.TextColor3 = t and t.color or Color3.new(1, 1, 1)
	end
	local owned = petRow:FindFirstChild("Owned")
	if owned then owned.Visible = has end
	local missing = petRow:FindFirstChild("Missing")
	if missing then missing.Visible = not has end
end

local noteToken = 0
local function say(text)
	if not note then return end
	noteToken += 1
	local mine = noteToken
	note.Text = text
	note.Visible = true
	task.delay(2.2, function()
		if noteToken == mine then
			note.Visible = false
		end
	end)
end

local _, setRebirthEnabled = UIKit.adoptButton(root:WaitForChild("RebirthButton"), {
	tone = K.ready,
	onClick = function()
		remote:FireServer("rebirth")
	end,
})
local skipOnSale = (tonumber(SKIP.productId) or 0) > 0
local _, setSkipEnabled = UIKit.adoptButton(root:WaitForChild("SkipButton"), {
	tone = PINK,
	onClick = function()
		local id = tonumber(SKIP.productId) or 0
		local done = (stats:FindFirstChild("Rebirths") and stats.Rebirths.Value) or 0
		if Rebirth.maxed(done) then
			say("Max rebirth reached!")
		elseif id > 0 then
			MarketplaceService:PromptProductPurchase(plr, id)
		else
			say("Skip Rebirth - not available right now")
		end
	end,
})

do
	local priceLabel = root:FindFirstChild("SkipButton") and root.SkipButton:FindFirstChild("Price")
	local value = priceLabel and priceLabel:FindFirstChild("Value")
	local glyph = priceLabel and priceLabel:FindFirstChild("Glyph")
	if glyph then glyph.Visible = skipOnSale end
	if value and not skipOnSale then
		value.Text = "Soon"
	elseif value then
		value.Text = tostring(SKIP.price or "")
		task.spawn(function()
			local p = Money.displayPrice(SKIP.productId, false, SKIP.price)
			if p then value.Text = tostring(p) end
		end)
	end
end

local rebirthTile
local refresh
task.spawn(function()
	local tiles = plr:WaitForChild("PlayerGui"):WaitForChild("MenuTiles", math.huge)
	rebirthTile = tiles:WaitForChild("LeftStack"):WaitForChild("RebirthGroup"):WaitForChild("Rebirth")
	task.defer(function() if refresh then pcall(refresh) end end)
end)

function refresh()
	local rebirths = (stats:FindFirstChild("Rebirths") and stats.Rebirths.Value) or 0
	local coins = (wallet:FindFirstChild("Coins") and wallet.Coins.Value) or 0
	local cost = Rebirth.cost(rebirths)
	local maxed = Rebirth.maxed(rebirths)
	if levelLabel then levelLabel.Text = "Level " .. (rebirths + 1) end
	if nowLabel then nowLabel.Text = multText(Rebirth.mult(rebirths)) end
	if nextLabel then nextLabel.Text = maxed and "MAX" or multText(Rebirth.mult(rebirths + 1)) end
	if fill then fill.Size = UDim2.fromScale(maxed and 1 or math.clamp(coins / math.max(cost, 1), 0, 1), 1) end
	if progressLabel then progressLabel.Text = maxed and "MAX" or ("$%s / $%s"):format(short(coins), short(cost)) end
	local pet = Rebirth.pet(rebirths)
	local hasPet = plr:GetAttribute("RebirthHasPet") == true
	showPet(pet, hasPet)
	local ready = not maxed and coins >= cost and (pet == nil or hasPet)
	setRebirthEnabled(ready)
	if rebirthTile then rebirthTile:SetAttribute("Notify", ready) end
	setSkipEnabled(skipOnSale)
end

local function watch(folder, name)
	local v = folder:FindFirstChild(name) or folder:WaitForChild(name, 30)
	if v then
		v.Changed:Connect(refresh)
	end
end
task.spawn(watch, stats, "Rebirths")
task.spawn(watch, wallet, "Coins")
plr:GetAttributeChangedSignal("RebirthHasPet"):Connect(refresh)
refresh()

remote.OnClientEvent:Connect(function(kind, value)
	if kind == "fail" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("deny")
		say(tostring(value or "Not enough cash!"))
	elseif kind == "done" then require(game:GetService("ReplicatedStorage").Shared.Sfx).play("rebirth")
		refresh()
	end
end)

local bus = remotes:WaitForChild("OpenPanel")
bus.Event:Connect(function(id)
	if id == "Rebirth" then

		if panel.isOpen() then
			panel.close()
		else
			refresh()
			panel.open()
		end
	elseif panel.isOpen() then
		panel.close()
	end
end)

