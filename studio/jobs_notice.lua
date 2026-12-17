return function(log)
	local g = game.StarterGui.UnlockNoticeGui
	local card = g.Holder.Card
	log("holder", g.Holder.Size, g.Holder.Position, g.Holder.AnchorPoint)
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("GuiObject") then log(c.Name, c.ClassName, "pos", c.Position, "size", c.Size, "anchor", c.AnchorPoint, "z", c.ZIndex) end
	end
	log("card", card.Size, card.Position)
	for _, c in ipairs(card.Action:GetDescendants()) do log(" act", c.Name, c.ClassName) end
	for _, c in ipairs(card.IconBox:GetDescendants()) do log(" box", c.Name, c.ClassName, c:IsA("GuiObject") and tostring(c.Size) or "") end
end
