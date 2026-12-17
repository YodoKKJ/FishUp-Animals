local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local WindowSkin = require(RS:WaitForChild("Shared"):WaitForChild("WindowSkin"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function consider(o)
	if o.Name == "Header" and o:IsA("GuiObject") then
		local panel = o.Parent
		if panel and panel:IsA("GuiObject") then
			task.spawn(WindowSkin.watch, panel)
		end
	end
end

playerGui.DescendantAdded:Connect(consider)
for _, d in playerGui:GetDescendants() do
	consider(d)
end
