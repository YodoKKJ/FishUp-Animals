local Rows={}
function Rows.setEntries(gui,entries)
 local list=gui:FindFirstChild("RankingList")
 if not list then return end
 for i=1,100 do
  local row=list:FindFirstChild("Row_"..i) local entry=entries[i]
  if row then
   row.PlayerName.Text=entry and tostring(entry.name) or "—"
   row.Value.Text=entry and tostring(entry.value) or "—"
   local userId=entry and tonumber(entry.userId)
   row.Avatar.Image=userId and ("rbxthumb://type=AvatarHeadShot&id="..math.floor(userId).."&w=150&h=150") or ""
   row.Avatar.Visible=userId~=nil
   row.Avatar.Placeholder.Visible=false
  end
 end
 if gui:FindFirstChild("Status") then gui.Status:Destroy() end
end
return Rows
