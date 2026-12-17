local M={}
function M.new()
 return {Offers={{},{}},Ready={false,false},Revision=0,State="Open"}
end
function M.offer(s,side,items)
 if s.State~="Open" or (side~=1 and side~=2) or type(items)~="table" or #items>8 then return false end
 s.Offers[side]=items s.Ready={false,false} s.Revision+=1 return true
end
function M.confirm(s,side,revision)
 if s.State~="Open" or (side~=1 and side~=2) or revision~=s.Revision then return false end
 if #s.Offers[1]+#s.Offers[2]==0 then return false end
 s.Ready[side]=true
 return s.Ready[1] and s.Ready[2]
end
return M
