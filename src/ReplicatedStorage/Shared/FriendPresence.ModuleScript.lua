local M={}
function M.New(options)
 local live,peers,cache,pending,queue={},{},{},{},{} local active=0 local destroyed=false
 local clock=options.Clock or os.clock local spawn=options.Spawn or task.spawn
 local self={}local pump
 local function key(a,b)return math.min(a.UserId,b.UserId)..":"..math.max(a.UserId,b.UserId)end
 function self.Read(player)
  local rows={}if live[player.UserId]~=player then return rows end
  for id in peers[player.UserId]or{}do local other=live[id]
   if other and other~=player then table.insert(rows,{UserId=id,Name=other.Name,DisplayName=other.DisplayName})end
  end
  table.sort(rows,function(a,b)return a.UserId<b.UserId end)return rows
 end
 function self.Percent(player)return #self.Read(player)*(options.PercentPerFriend or 10)end
 function self.Multiplier(player)return 1+self.Percent(player)/100 end
 local function publish(player)if options.OnChange and live[player.UserId]==player then options.OnChange(player,self.Read(player),self.Percent(player))end end
 local function assign(a,b,yes)
  local previous=peers[a.UserId][b.UserId]==true
  peers[a.UserId][b.UserId]=yes and true or nil peers[b.UserId][a.UserId]=yes and true or nil
  if previous~=yes then publish(a)publish(b)end
 end
 pump=function()
  if destroyed then return end
  while active<(options.MaxConcurrent or 4)and #queue>0 do
   local job=table.remove(queue,1)local a,b=job.A,job.B
   if pending[job.Key]==job and live[a.UserId]==a and live[b.UserId]==b then
    active+=1 spawn(function()
     local ok,yes=pcall(options.Check,a,b)
     active-=1
     if not destroyed and pending[job.Key]==job and live[a.UserId]==a and live[b.UserId]==b then
      pending[job.Key]=nil
      if ok and type(yes)=="boolean"then
       cache[job.Key]={At=clock(),TTL=yes and(options.TrueTTL or 120)or(options.FalseTTL or 30)}assign(a,b,yes)
      else
       cache[job.Key]={At=clock(),TTL=options.ErrorTTL or 5}
      end
     end
     pump()
    end)
   end
  end
 end
 local function query(a,b)
  if a==b or a.UserId==b.UserId or a.UserId<=0 or b.UserId<=0 then return end
  local k=key(a,b)local stored=cache[k]
  if pending[k]or stored and clock()-stored.At<stored.TTL then return end
  local job={Key=k,A=a,B=b}pending[k]=job table.insert(queue,job)
 end
 function self.Add(player)
  if destroyed or live[player.UserId]==player then return end
  if live[player.UserId]then self.Remove(live[player.UserId])end
  live[player.UserId]=player peers[player.UserId]={}publish(player)
  for _,other in live do if other~=player then query(player,other)end end pump()
 end
 function self.Remove(player)
  if live[player.UserId]~=player then return end
  local id=player.UserId live[id]=nil peers[id]=nil
  for otherId,set in peers do if set[id]then set[id]=nil publish(live[otherId])end end
  for k,job in pending do if job.A==player or job.B==player then pending[k]=nil end end
  for k in cache do local a,b=k:match("^(%d+):(%d+)$")if tonumber(a)==id or tonumber(b)==id then cache[k]=nil end end
 end
 function self.Refresh()
  if destroyed then return end local players={}for _,p in live do table.insert(players,p)end
  for i,a in players do for j=i+1,#players do query(a,players[j])end end pump()
 end
 function self.Destroy()destroyed=true live={}peers={}cache={}pending={}queue={}end
 return self
end
return M
