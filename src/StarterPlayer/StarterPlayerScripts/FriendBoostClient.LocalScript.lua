local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local UIKit = require(RS:WaitForChild("Shared"):WaitForChild("UIKit"))
local GameInvite = require(RS:WaitForChild("Shared"):WaitForChild("GameInvite"))
local Config = require(RS:WaitForChild("FriendBoostConfig"))

local player = Players.LocalPlayer
local K = UIKit.Palette
local remotes = RS:WaitForChild("Remotes")

local screen = player:WaitForChild("PlayerGui"):WaitForChild("FriendBoostPanel", math.huge)
local root = screen:WaitForChild("FriendBoost")
local _, panel = UIKit.adoptWindow(root)

local info = root:WaitForChild("Info")
local value = root:WaitForChild("Bonus"):WaitForChild("Value")
local note = root:FindFirstChild("Note")
local GREEN = Color3.fromRGB(45, 235, 34)

local perFriend = math.max(1, Config.PercentPerFriend or 10)
local maxPercent = math.max(perFriend, Config.MaxPercent or 50)

local noteToken = 0
local function say(text)
	if not note then return end
	noteToken += 1
	local mine = noteToken
	note.Text = text
	note.Visible = true
	task.delay(3, function()
		if noteToken == mine then
			note.Visible = false
		end
	end)
end

local controller = GameInvite.New({
	Player = player,
	CanInvite = function() return SocialService:CanSendGameInviteAsync(player) end,
	Prompt = function() SocialService:PromptGameInvite(player) end,
	Closed = SocialService.GameInvitePromptClosed,
	Notify = say,
})

UIKit.adoptButton(root:WaitForChild("InviteButton"), {
	tone = K.ready,
	onClick = function()
		controller.Request()
	end,
})

local function refresh()
	local percent = math.clamp(tonumber(player:GetAttribute("FriendBoostPercent")) or 0, 0, maxPercent)
	info.Text = ('<font color="#%s">+%d%%</font> per Friend Online'):format(GREEN:ToHex(), perFriend)
	value.Text = ("+%d%%"):format(percent)
	value.TextColor3 = percent > 0 and GREEN or Color3.new(1, 1, 1)
end

player:GetAttributeChangedSignal("FriendBoostPercent"):Connect(refresh)
refresh()

local bus = remotes:WaitForChild("OpenPanel")
bus.Event:Connect(function(id)
	if id == "FriendBoost" then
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

script.Destroying:Connect(function() controller.Destroy() end)
