local M = {}
local function finite(v)
 return type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function integer(v,minimum)
 return finite(v) and v>=minimum and v==math.floor(v)
end
function M.compile(config,limits)
 assert(type(config)=="table","PlaytimeRewardsConfig must be a table")
 assert(config.Enabled==nil or type(config.Enabled)=="boolean","Enabled must be boolean")
 limits=limits or {}
 local rows=config.Rewards or config
 assert(type(rows)=="table","Rewards must be an array")
 local defs,byId,seen={},{},{}
 for i,row in ipairs(rows) do
  assert(type(row)=="table","Reward "..i.." must be a table")
  assert(not config.Rewards or row.Id~=nil,"Reward "..i..": permanent Id required")
  local id=row.Id or tostring(i)
  assert(type(id)=="string" and #id>0 and #id<=64 and not id:match("^__"),"Reward "..i..": invalid Id")
  assert(not seen[id],"Duplicate reward Id: "..id) seen[id]=true
  local seconds=row.Seconds
  assert(not (seconds~=nil and row.Minutes~=nil),"Reward "..id..": use Minutes OR Seconds")
  if seconds==nil and finite(row.Minutes) then seconds=row.Minutes*60 end
  assert(integer(seconds,0),"Reward "..id..": time must be whole nonnegative seconds")
  assert(row.Kind=="Coins" or row.Kind=="Speed","Reward "..id..": unsupported Kind")
  local amount=row.Amount
  assert(integer(amount,1),"Reward "..id..": Amount must be a positive integer")
  assert(row.Enabled==nil or type(row.Enabled)=="boolean","Reward "..id..": Enabled must be boolean")
  for _,key in ipairs({"Label","TimeLabel","Icon"}) do
   assert(row[key]==nil or type(row[key])=="string","Reward "..id..": "..key.." must be text")
  end
  local d={Id=id,Seconds=seconds,Kind=row.Kind,Amount=amount,Label=row.Label,TimeLabel=row.TimeLabel,Icon=row.Icon}
  if row.Enabled~=false then defs[#defs+1]=d byId[id]=#defs end
 end
 if config.Enabled==false then return {},{} end
 return defs,byId
end
function M.claim(defs,seconds,claimed,index,grant)
 if not integer(index,1) or not finite(seconds) then return false end
 local d=defs[index]
 local key=d and (d.Id or tostring(index))
 if not d or seconds<d.Seconds or claimed[key] then return false end
 local ok,result=pcall(grant,d)
 if not ok or result~=true then return false end
 claimed[key]=true
 return true
end
return M
