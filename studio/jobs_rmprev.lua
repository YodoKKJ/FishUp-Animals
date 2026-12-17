return function(log)
	local p = workspace:FindFirstChild("RodPreview")
	if p then p:Destroy() end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
	return "removed"
end
