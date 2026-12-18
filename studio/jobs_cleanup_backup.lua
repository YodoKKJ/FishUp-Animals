-- Deletes the old map copy (ServerStorage.GameWorld_Backup), approved by the owner on 18/12/2026.
-- Studio version history still has it if ever needed.
return function(log)
	local b = game.ServerStorage:FindFirstChild("GameWorld_Backup")
	if not b then return "already gone" end
	local n = 0
	for _, d in ipairs(b:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	local total = 0
	for _, d in ipairs(game:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
	b:Destroy()
	return ("removed GameWorld_Backup: %d parts (of %d in the place)"):format(n, total)
end
