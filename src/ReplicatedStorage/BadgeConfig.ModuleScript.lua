-- Badge ids (Creator Hub > the experience > Badges). Keep 0 until the badge exists: id 0 is skipped.
-- Awarded by ServerScriptService.BadgeService via _G.Badges.award(plr, key).
-- World* and IndexComplete are automatic (player attributes Level / IndexBonusZone);
-- FirstCatch, Giant, Golden and Secret are awarded by the fishing server (ThrowService).
return {
	-- "First Catch": catch your very first animal
	FirstCatch = { id = 0, name = "First Catch", desc = "Catch your first animal!" },
	-- "World 5": reach world 5 (strength opens the 5th sea)
	World5 = { id = 0, name = "World 5", desc = "Reach world 5." },
	-- "World 10": reach world 10
	World10 = { id = 0, name = "World 10", desc = "Reach world 10." },
	-- "World 15": reach world 15
	World15 = { id = 0, name = "World 15", desc = "Reach world 15." },
	-- "World 20": reach the last world
	World20 = { id = 0, name = "World 20", desc = "Reach the last world!" },
	-- "Giant Catch": catch an animal of the biggest sizes (Giant or bigger)
	Giant = { id = 0, name = "Giant Catch", desc = "Catch a giant animal." },
	-- "Golden": catch an animal with the Golden mutation (the rarest one)
	Golden = { id = 0, name = "Golden", desc = "Catch a Golden animal." },
	-- "Secret": catch one of the secret mythic creatures
	Secret = { id = 0, name = "Secret!", desc = "Catch a secret creature." },
	-- "Index Complete": complete the index of any world
	IndexComplete = { id = 0, name = "Index Complete", desc = "Complete the index of a world." },
}
