local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Core=require(RS.Shared.PlaytimeRewardsCore)
local Config=require(RS.PlaytimeRewardsConfig)
local Training = require(game:GetService("ServerScriptService"):WaitForChild("Training"))
local Defs,byId=Core.compile(Config)
local remote=RS.Remotes:WaitForChild("PlaytimeRewards")
local update=Config.UpdateSeconds or 1
local cooldown=Config.ClaimCooldown or .5
assert(type(update)=="number" and update>=.1 and update<math.huge,"Invalid UpdateSeconds")
assert(type(cooldown)=="number" and cooldown>=0 and cooldown<math.huge,"Invalid ClaimCooldown")
local busy,last={},{}
local session={}
local function state(p)
 local P=_G.Profile
 local profile=P and P.get(p)
 if not profile then return end
 local s=session[p]
 if not s then s={start=os.clock(),claimed={}} session[p]=s end
 return s.claimed,math.max(0,math.floor(os.clock()-s.start))
end
local function publish(p)
 local claimed,seconds=state(p)
 if claimed and p.Parent then remote:FireClient(p,claimed,seconds) end
end
local function grant(p,d)
 local P=_G.Profile
 local amount=Config.AmountFor and Config.AmountFor(d,p) or d.Amount
 if d.Kind=="Coins" then return P.set(p,"Coins",P.value(p,"wallet","Coins")+amount)~=nil
 elseif d.Kind=="Speed" then
  Training.add(p,amount) return true end
 return false
end
remote.OnServerEvent:Connect(function(p,action,id)
 if Config.Enabled==false or busy[p] or os.clock()-(last[p] or -10)<cooldown then return end
 if action~="Claim" and action~="ClaimAll" then return end
 last[p]=os.clock()
 local claimed,seconds=state(p)
 if not claimed then return end
 busy[p]=true
 local count=0
 if action=="Claim" then
  local index=type(id)=="string" and byId[id] or (type(id)=="number" and id or nil)
  if Core.claim(Defs,seconds,claimed,index,function(d) return grant(p,d) end) then count=1 end
 else
  for i in ipairs(Defs) do
   if Core.claim(Defs,seconds,claimed,i,function(d) return grant(p,d) end) then count+=1 end
  end
 end
 publish(p)
 if count>0 then (_G.Profile.saveSoon or _G.Profile.save)(p) end
 busy[p]=nil
end)
Players.PlayerRemoving:Connect(function(p) busy[p]=nil last[p]=nil session[p]=nil end)
task.spawn(function()
 while task.wait(update) do for _,p in ipairs(Players:GetPlayers()) do publish(p) end end
end)
