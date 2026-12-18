return function(log)
	local p = workspace:FindFirstChild("AnimPreview")
	if p then p:Destroy() end
	return "ok"
end
