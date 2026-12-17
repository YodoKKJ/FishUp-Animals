return function(log)
	local p = workspace:FindFirstChild("PondPreview")
	if p then p:Destroy() end
	return "removed"
end
