return function(log)
	local ids = { 79883874158545,127366082699138,138926013267839,102002541708334,72300337374962,100626934585762,136544992529314,74152643619321,72323206731990,85777606391767,126981820291451,134369792947865,110083852572719,75235337881072,78906183551247,126919252753467,102382554203100,119526918254736,96430493950944,126879941691280,116300902551647,119489204612445,110796950457022,86492348405849,93343089202752,96907991363614,118475985756678,133666238769600,138118225131918,117103965901763,99008537305574,132571502435226,97315287418933,113898500523313,138154336956230,88018709607401,106641817716313,109304102726067,115133294289107,78552049390701,111329978305847,122743159412976,83468632190111,81406655190015 }
	local old = game.StarterGui:FindFirstChild("_IconSheet") if old then old:Destroy() end
	local g = Instance.new("ScreenGui") g.Name = "_IconSheet" g.DisplayOrder = 999 g.IgnoreGuiInset = true
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundColor3 = Color3.fromRGB(90, 90, 110) bg.Parent = g
	local grid = Instance.new("UIGridLayout") grid.CellSize = UDim2.fromOffset(110, 110) grid.CellPadding = UDim2.fromOffset(6, 6) grid.SortOrder = Enum.SortOrder.LayoutOrder grid.Parent = bg
	for i, id in ipairs(ids) do
		local im = Instance.new("ImageLabel") im.LayoutOrder = i im.BackgroundTransparency = 0.7 im.Image = "rbxassetid://" .. id im.ScaleType = Enum.ScaleType.Fit im.Parent = bg
		local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 0.25) t.BackgroundTransparency = 1 t.TextScaled = true t.TextColor3 = Color3.new(1,1,0) t.TextStrokeTransparency = 0 t.Text = tostring(i) .. ":" .. tostring(id):sub(1,6) t.Parent = im
	end
	g.Parent = game.StarterGui
	return #ids
end
