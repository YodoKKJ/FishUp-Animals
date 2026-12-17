local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local F=RS:WaitForChild("Tutorial")local C=require(F:WaitForChild("Config"))local R=F:WaitForChild("Remote")
if C.Enabled==false then return end
local STORE=C.StoreName or "SnipeAnimals_Tutorial_v1"
local store
if not Run:IsStudio()then local ok,s=pcall(function()return game:GetService("DataStoreService"):GetDataStore(STORE)end)if ok then store=s end end

local profiles={}local busy={}local rates={}local manualRates={}local snapRates={}local loading={}
local function num(v)v=tonumber(v)return v and v==v and math.abs(v)<math.huge and v or 0 end
local function normalize(d)
 d=type(d)=="table"and d or{}
 return {Step=math.clamp(math.floor(num(d.Step)),1,#C.Steps),Done=d.Done==true}
end
local function send(p,message)
 if not p.Parent then return end
 local s=profiles[p]
 R:FireClient(p,{Ready=s~=nil,State=s and {Step=s.Step,Done=s.Done}or{Step=1,Done=false},Message=message})
end
local function count(t) local n=0 for _ in pairs(type(t)=="table"and t or{})do n+=1 end return n end
local function experienced(p)
 if Run:IsStudio() and C.StudioAlwaysNew then return false end
 local prof=_G.Profile and _G.Profile.get(p)
 if not prof then return false end
 if count(prof.PetInventory)>0 or count(prof.NestAnimals)>0 or count(prof.PetIndex)>0 then return true end
 if count(prof.FoodOwned)>0 or num(_G.Profile.value(p,"stats","Rebirths"))>0 then return true end
 return false
end
local function load(p)
 if loading[p]or profiles[p]then return end loading[p]=true
 local ok,d=true,nil
 if store then ok,d=pcall(function()return store:GetAsync(tostring(p.UserId))end)end
 if ok and d==nil then
  local t=os.clock()while p.Parent and not(_G.Profile and _G.Profile.get(p))and os.clock()-t<40 do task.wait(.2)end
  task.wait(2)
 end
 loading[p]=nil
 if not p.Parent then return end
 if ok and d==nil and C.ForNewPlayers~=false and not(_G.Profile and _G.Profile.get(p))then send(p)return end
 if ok then
  if d==nil and (C.ForNewPlayers==false or experienced(p))then
   profiles[p]={Step=#C.Steps,Done=true}
   if store then task.spawn(pcall,function()store:UpdateAsync(tostring(p.UserId),function(raw)return raw or{Step=#C.Steps,Done=true}end)end)end
  else profiles[p]=normalize(d)end
 end
 send(p,not ok and "Tutorial progress is loading. Retrying..." or nil)
end
local function allowed(p,id)
 local prof=_G.Profile and _G.Profile.get(p)
 if id=="shore"then return p:GetAttribute("Throwing")==true end
 if id=="cast"then return num(p:GetAttribute("Casts"))>0 end
 if id=="catch"then return prof~=nil and (count(prof.PetInventory)>0 or count(prof.NestAnimals)>0)end
 if id=="place"then return prof~=nil and count(prof.NestAnimals)>0 end
 if id=="train"then
  local xp=num(p:GetAttribute("XP"))
  if p:GetAttribute("OnTreadmill")~=true then p:SetAttribute("TutorialXP",nil) return false end
  if p:GetAttribute("TutorialXP")==nil then p:SetAttribute("TutorialXP",xp) return false end
  return xp>num(p:GetAttribute("TutorialXP"))
 end
 if id=="bait"then return prof~=nil and count(prof.FoodOwned)>0 end
 return true
end
local function save(p,change)
 if not store then return true,change(profiles[p])end
 return pcall(function()return store:UpdateAsync(tostring(p.UserId),change)end)
end
R.OnServerEvent:Connect(function(p,action,expected)
 if type(action)~="string"then return end
 local manual=action=="Skip"
 local bucket=manual and manualRates or(action=="Snapshot"and snapRates or rates)
 if os.clock()-(bucket[p]or-10)<(manual and .35 or .5)then return end bucket[p]=os.clock()
 if action=="Snapshot"then if not profiles[p]then task.spawn(load,p)else send(p)end return end
 local current=profiles[p]if not current or busy[p]then send(p)return end
 local to=current.Step+1
 if action=="Advance"then
  if current.Done or expected~=current.Step or not allowed(p,C.Steps[current.Step].Id)then send(p)return end
  while to<#C.Steps and not C.Steps[to].Info and allowed(p,C.Steps[to].Id)do to+=1 end
 elseif action~="Skip"then return end
 busy[p]=true
 local function change(raw)
  local d=normalize(raw or current)
  if action=="Skip"then d.Done=true
  elseif d.Step==expected and not d.Done then d.Done=expected==#C.Steps d.Step=math.min(#C.Steps,to)end
  return d
 end
 local ok,d=save(p,change)
 busy[p]=nil
 if not p.Parent then return end
 if ok then profiles[p]=normalize(d)end
 send(p,not ok and "Could not save tutorial progress. Please try again." or nil)
end)
Players.PlayerAdded:Connect(load)
Players.PlayerRemoving:Connect(function(p)profiles[p]=nil busy[p]=nil rates[p]=nil manualRates[p]=nil snapRates[p]=nil loading[p]=nil end)
for _,p in Players:GetPlayers()do task.spawn(load,p)end
