local M = {DesktopScale=0.8}
function M.room(viewport,inset,fullScreen)
 if fullScreen and math.min(viewport.X,viewport.Y)<500 then
  return math.max(1,viewport.X-16),math.max(1,viewport.Y-12)
 end
 return math.max(1,viewport.X-32),math.max(1,viewport.Y-(inset or 0)-24)
end
function M.compute(width,height,viewport,inset,fullScreen)
 local roomX,roomY=M.room(viewport,inset,fullScreen)
 return math.min(M.DesktopScale,roomX/math.max(width,1),roomY/math.max(height,1))
end
return M
