return function(log)
	local g = game.StarterGui:FindFirstChild("_IconSheet") if g then g:Destroy() end
	return "removed"
end
