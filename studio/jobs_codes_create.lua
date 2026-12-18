return function(log)
	local function ensure(parent, name, class)
		local s = parent:FindFirstChild(name)
		if not s then
			s = Instance.new(class)
			s.Name = name
			s.Parent = parent
			log("created " .. s:GetFullName())
		else
			log("exists " .. s:GetFullName() .. " (" .. s.ClassName .. ")")
		end
	end
	ensure(game.ReplicatedStorage, "BadgeConfig", "ModuleScript")
	ensure(game.ReplicatedStorage, "CodesConfig", "ModuleScript")
	ensure(game.ServerScriptService, "BadgeService", "Script")
	ensure(game.ServerScriptService, "CodesService", "Script")
	ensure(game.StarterPlayer.StarterPlayerScripts, "CodesClient", "LocalScript")
	return "ok"
end
