local Tutorial=game:GetService("ReplicatedStorage"):WaitForChild("Tutorial")
local C=require(Tutorial:WaitForChild("Config"))
if C.Enabled==false then return end
require(Tutorial:WaitForChild("Client")).start()
