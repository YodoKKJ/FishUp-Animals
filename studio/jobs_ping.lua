return function(log)
	log("game:", game.Name, "placeId:", game.PlaceId)
	log("RodModels:", #game.ReplicatedStorage.RodModels:GetChildren())
	return "pong"
end
