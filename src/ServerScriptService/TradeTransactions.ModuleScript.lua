local DSS=game:GetService("DataStoreService")
local STORE=require(game:GetService("ReplicatedStorage").Shared.Config).DataStores.Trades or "SnipeAnimalsTrades_v1"
local okStore,store=pcall(function() return DSS:GetDataStore(STORE) end)
if not okStore then store=nil end
local M={}
local function retry(fn)
 for i=1,3 do local ok,result=pcall(fn) if ok then return true,result end task.wait(i) end
 return false,nil
end
function M.begin(id,a,b)
 if not store then return false end
 return retry(function() return store:UpdateAsync(id,function(old)
 return old or {State="Pending",At=os.time(),A=a,B=b}
 end) end)
end
function M.decide(id,state)
 if not store then return nil end
 local ok,result=retry(function() return store:UpdateAsync(id,function(old)
 if not old then return nil end
 if old.State=="Pending" then old.State=state end
 return old
 end) end)
 if not ok or not result then return nil end
 return result.State
end
function M.apply(saved,state)
 local pending=saved.TradePending
 if type(pending)~="table" then return true end
 if state~="Committed" and state~="Cancelled" then return false end
 local list=state=="Committed" and pending.Incoming or pending.Outgoing
 for _,entry in ipairs(list or {}) do
  local key="PetInventory"
 saved[key]=saved[key] or {}
 table.insert(saved[key],entry.Data)
 end
 saved.TradePending=nil
 return true
end
function M.recover(saved)
 local pending=saved.TradePending
 if type(pending)~="table" then return true end
 if not store then return false end
 local state
 for _=1,35 do
 local ok,result=retry(function() return store:UpdateAsync(pending.Id,function(old)
 if old and old.State=="Pending" and os.time()-(old.At or 0)>120 then old.State="Cancelled" end
 return old
 end) end)
 if not ok then return false end
 state=result and result.State or "Cancelled"
 if state~="Pending" then break end
 task.wait(4)
 end
 if state=="Pending" then return false end
 return M.apply(saved,state)
end
return M
