local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local Rows = require(RS:WaitForChild("Shared"):WaitForChild("LeaderboardRows"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local folder = workspace:WaitForChild("GameWorld", math.huge):WaitForChild("Leaderboards", math.huge)

local function connect(board)
	local key = board:GetAttribute("StatKey")
	if not key then return end
	local panel = board:WaitForChild("Panel")
	local template = panel:WaitForChild("RankingUI")
	local gui = template:Clone()
	gui.Name = "LocalRanking_" .. key
	gui.Adornee = panel
	gui.Active = true
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	gui.MaxDistance = 250
	gui.Parent = playerGui
	template.Enabled = false

	local lastTop
	local function updateList()
		local top = board:GetAttribute("Top") or "[]"
		if top == lastTop then return end
		lastTop = top
		local ok, data = pcall(HttpService.JSONDecode, HttpService, top)
		if ok and type(data) == "table" then
			Rows.setEntries(gui, data)
		end
	end

	local row = gui:WaitForChild("YourResult")
	row.PlayerName.Text = player.Name
	row.Avatar.Visible = player.UserId > 0
	row.Avatar.Placeholder.Visible = false
	row.Avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	local function updateOwn()
		local rank = player:GetAttribute("LeaderboardRank_" .. key)
		row.Rank.Text = rank and ("#" .. rank) or "#—"
		row.Value.Text = player:GetAttribute("LeaderboardValue_" .. key) or "—"
	end

	local connections = {
		board:GetAttributeChangedSignal("Top"):Connect(updateList),
		player:GetAttributeChangedSignal("LeaderboardRank_" .. key):Connect(updateOwn),
		player:GetAttributeChangedSignal("LeaderboardValue_" .. key):Connect(updateOwn),
	}
	board.Destroying:Connect(function()
		for _, connection in ipairs(connections) do connection:Disconnect() end
		gui:Destroy()
	end)
	updateList()
	updateOwn()
end

for _, board in ipairs(folder:GetChildren()) do
	task.spawn(connect, board)
end
folder.ChildAdded:Connect(function(board)
	task.spawn(connect, board)
end)
