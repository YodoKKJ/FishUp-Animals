local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerStorage")
local HS=game:GetService("HttpService")
local Core=require(RS.Shared.TradeCore)
local Tx=require(script.Parent.TradeTransactions)
local MAX_PETS=require(RS:WaitForChild("GameConfig")).MAX_PETS or 300
local function itemName(t) return t:GetAttribute("Species") or t.Name end
local remote=RS.Remotes:WaitForChild("Trade")
local requests,sessions,last={},{},{}
local previews=RS:FindFirstChild("TradePreviews") or Instance.new("Folder")
previews.Name="TradePreviews" previews.Parent=RS
local function previewOf(s,t)
 if not s.PreviewFolder then
 s.PreviewFolder=Instance.new("Folder") s.PreviewFolder.Name=HS:GenerateGUID(false) s.PreviewFolder.Parent=previews s.PreviewMap={}
 end
 if s.PreviewMap[t] then return s.PreviewMap[t] end
 local model=Instance.new("Tool") model.Name=t.Name model.RequiresHandle=false
 for k,v in pairs(t:GetAttributes()) do model:SetAttribute(k,v) end
 local handle=t:FindFirstChild("Handle")
 for _,p in ipairs(t:GetDescendants()) do if p:IsA("BasePart") then
 local copy=p:Clone()
 for _,d in ipairs(copy:GetDescendants()) do if not (d:IsA("DataModelMesh") or d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture")) then d:Destroy() end end
 local rest=p:GetAttribute("RestOffset")
 if handle and typeof(rest)=="CFrame" then copy.CFrame=handle.CFrame*rest end
 copy.Anchored=true copy.CanCollide=false copy.Parent=model
 end end
 model.Parent=s.PreviewFolder s.PreviewMap[t]=model return model
end
local function send(p,event,data) if p and p.Parent==Players then remote:FireClient(p,event,data) end end
local function profile(p) return _G.Profile and _G.Profile.get(p) end
local function owns(p,t)
 return typeof(t)=="Instance" and t:IsA("Tool") and (t.Parent==p:FindFirstChildOfClass("Backpack") or t.Parent==p.Character)
end
local function inventory(p)
 local out={}
 for _,holder in ipairs({p:FindFirstChildOfClass("Backpack"),p.Character}) do
 if holder then for _,t in ipairs(holder:GetChildren()) do
 if t:IsA("Tool") and t:GetAttribute("AnimalZone") then
 table.insert(out,{Tool=t,Name=itemName(t),Kind="Pet",Tier=t:GetAttribute("AnimalTier"),Size=t:GetAttribute("AnimalSize"),Gender=t:GetAttribute("Gender"),Kg=t:GetAttribute("WeightKg")})
 end end end
 end
 return out
end
local function gather(p,tools)
 if type(tools)~="table" or #tools>8 then return nil end
 local prof=profile(p) if not prof or prof.TradePending then return nil end
 local entries,used,seen={},{},{}
 for _,t in ipairs(tools) do
 if not owns(p,t) or seen[t] or not t:GetAttribute("AnimalZone") then return nil end seen[t]=true
 local list=prof.PetInventory
 local found
 for _,e in ipairs(list or {}) do
 if not used[e] and e.key==t:GetAttribute("SaveKey") then found=e break end
 end
 if not found then return nil end
 used[found]=true
 table.insert(entries,{Tool=t,Kind="Pet",Data=found,List=list})
 end
 return entries
end
local function side(s,p) return s.Players[1]==p and 1 or 2 end
local function update(s)
 for i,p in ipairs(s.Players) do
 local other=s.Players[3-i]
 local offers={}
 for j=1,2 do offers[j]={} for _,t in ipairs(s.Offers[j]) do
 table.insert(offers[j],{Tool=j==i and t or previewOf(s,t),Name=itemName(t),Kind="Pet",Tier=t:GetAttribute("AnimalTier"),Size=t:GetAttribute("AnimalSize"),Gender=t:GetAttribute("Gender"),Kg=t:GetAttribute("WeightKg")})
 end end
 send(p,"Session",{Partner=other.DisplayName,Side=i,Revision=s.Revision,Ready=s.Ready,Offers=offers,Inventory=inventory(p),State=s.State,ClientSeq=(s.ClientSeq and s.ClientSeq[i]) or 0})
 end
end
local function close(s,message)
 if s.State=="Saving" then return end
 s.State="Closed"
 if s.PreviewFolder then s.PreviewFolder:Destroy() end
 for _,p in ipairs(s.Players) do if sessions[p]==s then sessions[p]=nil end send(p,"Closed",message) end
end
local function pack(entries)
 local out={} for _,e in ipairs(entries) do table.insert(out,{Kind=e.Kind,Data=table.clone(e.Data)}) end return out
end
local function append(prof,entries)
 for _,e in ipairs(entries) do table.insert(prof.PetInventory,table.clone(e.Data)) end
end
local function commit(s)
 if s.State~="Open" then return end
 local a,b=s.Players[1],s.Players[2]
 if a:GetAttribute("ProfileCommitBusy") or b:GetAttribute("ProfileCommitBusy") then close(s,"Inventory is being saved. Please try again.") return end
 local characters={a.Character,b.Character}
 local pa,pb=profile(a),profile(b)
 local ea,eb=gather(a,s.Offers[1]),gather(b,s.Offers[2])
 if not ea or not eb or a.Parent~=Players or b.Parent~=Players then close(s,"Trade cancelled: inventory changed or this paid item cannot be traded.") return end
 if #(pa.PetInventory or {})-#ea+#eb>MAX_PETS or #(pb.PetInventory or {})-#eb+#ea>MAX_PETS then close(s,"Trade cancelled: a backpack would be over "..MAX_PETS.." pets.") return end
 s.State="Saving" a:SetAttribute("TradeSaving",true) b:SetAttribute("TradeSaving",true) update(s)
 local id=HS:GenerateGUID(false)
 local begun=Tx.begin(id,a.UserId,b.UserId)
 if not begun then a:SetAttribute("TradeSaving",false) b:SetAttribute("TradeSaving",false) s.State="Open" close(s,"Could not save trade. Please try again.") return end

 ea,eb=gather(a,s.Offers[1]),gather(b,s.Offers[2])
 if not ea or not eb or a.Parent~=Players or b.Parent~=Players then Tx.decide(id,"Cancelled") a:SetAttribute("TradeSaving",false) b:SetAttribute("TradeSaving",false) s.State="Open" close(s,"Trade cancelled: inventory changed.") return end
 local escrow=Instance.new("Folder") escrow.Name="TradeEscrow_"..id escrow.Parent=SS
 for _,entries in ipairs({ea,eb}) do for _,e in ipairs(entries) do
 e.Tool.Parent=escrow
 for i=#e.List,1,-1 do if e.List[i]==e.Data then table.remove(e.List,i) break end end
 end end
 local oa,ob=pack(ea),pack(eb)
 pa.TradePending={Id=id,Outgoing=oa,Incoming=ob}
 pb.TradePending={Id=id,Outgoing=ob,Incoming=oa}
 local savedA=_G.Profile.save(a)
 local savedB=_G.Profile.save(b)
 local decision=Tx.decide(id,savedA and savedB and "Committed" or "Cancelled")
 if not decision then

 a:Kick("Trade save interrupted. Please rejoin to recover your items.")
 b:Kick("Trade save interrupted. Please rejoin to recover your items.")
 escrow:Destroy() return
 end
 local success=decision=="Committed"
 local incomingA=success and ob or oa
 local incomingB=success and oa or ob
 for i,p in ipairs({a,b}) do
 local prof=i==1 and pa or pb
 local list=i==1 and incomingA or incomingB
 if profile(p)==prof and p.Parent==Players then
 append(prof,list)
 if success and _G.Animals and _G.Animals.discover then for _,e in ipairs(list) do _G.Animals.discover(p,e.Data) end end
 prof.TradePending=nil

 local entries=success and (i==1 and eb or ea) or (i==1 and ea or eb)
 local saved=_G.Profile.save(p)
 if saved and profile(p)==prof and p.Character==characters[i] then
 local bag=p:FindFirstChildOfClass("Backpack")
 for _,e in ipairs(entries) do if bag then e.Tool.Parent=bag end end
 p:SetAttribute("TradeSaving",false)
 else
 p:Kick("Your trade was saved. Please rejoin to refresh your backpack.")
 end
 end
 end
 escrow:Destroy()
 s.State="Open"
 close(s,success and "Trade completed!" or "Trade cancelled: save unavailable. Items returned.")
end
local function clearRequest(r,reason)
 if requests[r.To]==r then requests[r.To]=nil end
 send(r.From,"RequestEnded",{UserId=r.To.UserId,Reason=reason})
 send(r.To,"HideRequest",r.Id)
end
local ACTIONS={Request=true,Accept=true,Decline=true,Offer=true,Confirm=true,Unready=true,Cancel=true,Refresh=true}
remote.OnServerEvent:Connect(function(p,action,arg,revision)
 if not ACTIONS[action] then return end
 if p:GetAttribute("ProfileCommitBusy") and action~="Cancel" then return end
 local now=os.clock()
 local times=last[p] or {} last[p]=times
 if now-(times[action] or -10)<(action=="Request" and 5 or 0.15) then return end times[action]=now
 if not profile(p) or profile(p).TradePending then return end
 if action=="Request" then
 if sessions[p] then return end
 local target=type(arg)=="number" and Players:GetPlayerByUserId(arg)
 if not target or target==p or sessions[target] or requests[target] or not profile(target) or profile(target).TradePending then send(p,"Notice","That player is unavailable.") return end
 if p:GetAttribute("Throwing")==true or target:GetAttribute("Throwing")==true then send(p,"Notice","That player is busy.") return end
 for _,r in pairs(requests) do if r.From==p then send(p,"Notice","Wait for your current request.") return end end
 local r={From=p,To=target,Id=HS:GenerateGUID(false),Expires=now+30}
 requests[target]=r
 send(p,"Sent",{UserId=target.UserId})
 send(target,"Request",{Id=r.Id,Name=p.DisplayName,UserId=p.UserId})
 elseif action=="Accept" or action=="Decline" then
 local r=requests[p]
 if not r or r.Id~=arg or now>=r.Expires then return end
 if action=="Accept" and (p:GetAttribute("Throwing")==true or r.From:GetAttribute("Throwing")==true) then send(p,"Notice","Finish your shot first.") return end
 clearRequest(r,action)
 if action=="Accept" and r.From.Parent==Players and not sessions[p] and not sessions[r.From] and profile(r.From) and not profile(r.From).TradePending then
 local s=Core.new() s.Players={r.From,p} s.At=now
 sessions[p]=s sessions[r.From]=s update(s)
 end
 elseif action=="Offer" then
 local s=sessions[p]

 if s and s.Ready[side(s,p)] then send(p,"OfferRejected",revision) return end
 local partnerWasReady=s and s.Ready[3-side(s,p)]
 local entries=s and gather(p,arg)
 if s and s.State=="Open" and entries and Core.offer(s,side(s,p),arg) then
 if partnerWasReady then send(s.Players[3-side(s,p)],"Notice",p.DisplayName.." changed their offer! Check it again.") end
 s.ReviewAt=now
 s.ClientSeq=s.ClientSeq or {} s.ClientSeq[side(s,p)]=type(revision)=="number" and revision or 0
 update(s)
 else send(p,"OfferRejected",revision) end
 elseif action=="Confirm" then
 local s=sessions[p]
 if s and now-(s.ReviewAt or s.At)<3 then send(p,"Notice","Review the offer for 3 seconds before confirming.") return end
 if s and Core.confirm(s,side(s,p),revision) then task.spawn(function()
  local ok,err=pcall(commit,s)
  if ok then return end
  warn("[Trade] commit failed: "..tostring(err))
  for _,pl in ipairs(s.Players or {}) do if typeof(pl)=="Instance" and pl.Parent then pl:SetAttribute("TradeSaving",false) end end
  s.State="Open"
  pcall(close,s,"Could not save trade. Please try again.")
 end)
 elseif s then update(s) end
 elseif action=="Unready" then
 local s=sessions[p]
 if s and s.State=="Open" and s.Ready[side(s,p)] then s.Ready[side(s,p)]=false s.Revision+=1 update(s) end
 elseif action=="Cancel" then local s=sessions[p] if s then close(s,"Trade cancelled.") end
 elseif action=="Refresh" then local s=sessions[p] if s and s.State=="Open" then update(s) end
 end
end)
Players.PlayerRemoving:Connect(function(p)
 for _,r in pairs(requests) do if r.From==p or r.To==p then clearRequest(r,"Player left") end end
 local s=sessions[p] if s and s.State~="Saving" then close(s,"Player left the game.") end
 if s and s.PreviewFolder then s.PreviewFolder:Destroy() s.PreviewFolder=nil s.PreviewMap=nil end
 sessions[p]=nil last[p]=nil
end)
task.spawn(function()
 while task.wait(1) do
 for _,r in pairs(requests) do if os.clock()>=r.Expires then clearRequest(r,"Expired") end end
 local seen={}
 for _,s in pairs(sessions) do if not seen[s] then seen[s]=true
 if s.State=="Open" and os.clock()-s.At>300 then close(s,"Trade expired.") end
 end end
 end
end)
