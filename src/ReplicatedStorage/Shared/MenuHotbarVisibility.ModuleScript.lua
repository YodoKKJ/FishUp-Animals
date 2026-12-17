local Visibility={}
local sessions=setmetatable({},{__mode="k"})

function Visibility.Start(playerGui,config)
 config=config or {}
 assert(type(config.HotbarPath)=="table","HotbarPath is required")
 if sessions[playerGui] then return sessions[playerGui] end
 local controller={}
 local changed=Instance.new("BindableEvent")
 changed.Name="MenuHotbarVisibilityChanged" changed.Parent=playerGui
 controller.MenusChanged=changed.Event
 local previousOpen={}
 local alive=true
 local queued=false
 local roots={}
 local connections={}
 local targetConnections={}
 local target
 local apply
 local register
 local function disconnect(list)
  for _,c in ipairs(list) do c:Disconnect() end
  table.clear(list)
 end
 local function effective(root)
  if not root:IsDescendantOf(playerGui) then return false end
  local node=root
  while node and node~=playerGui do
   if node:IsA("GuiObject") and not node.Visible then return false end
   if node:IsA("ScreenGui") and not node.Enabled then return false end
   node=node.Parent
  end
  return node==playerGui
 end
 local function resolve(path)
  local node=playerGui
  for _,name in ipairs(path) do
   node=node and node:FindFirstChild(name)
   if not node then return nil end
  end
  return node
 end
 local function queue()
  if queued or not alive then return end
  queued=true
  task.defer(function()
   queued=false
   if alive then apply() end
  end)
 end
 local function bindTarget()
  local nextTarget=resolve(config.HotbarPath)
  if target==nextTarget then return end
  disconnect(targetConnections)
  target=nextTarget
  if target then
   table.insert(targetConnections,target:GetAttributeChangedSignal("GameplayHidden"):Connect(queue))
   table.insert(targetConnections,target.AncestryChanged:Connect(queue))
  end
 end
 local function isMenu(root)
  if not root:IsA("GuiObject") then return false end
  local explicit=root:GetAttribute("HidesHotbar")
  if explicit~=nil then return explicit==true end
  return root:FindFirstChild("Header")~=nil
 end
 register=function(root)
  if roots[root] or not isMenu(root) then return end
  local rec={Connections={}}
  roots[root]=rec
  local function hookAncestors()
   disconnect(rec.Connections)
   if not root:IsDescendantOf(playerGui) then roots[root]=nil queue() return end
   local node=root
   while node and node~=playerGui do
    if node:IsA("GuiObject") then
     table.insert(rec.Connections,node:GetPropertyChangedSignal("Visible"):Connect(queue))
    elseif node:IsA("ScreenGui") then
     table.insert(rec.Connections,node:GetPropertyChangedSignal("Enabled"):Connect(queue))
    end
    node=node.Parent
   end
   table.insert(rec.Connections,root:GetAttributeChangedSignal("HidesHotbar"):Connect(queue))
   table.insert(rec.Connections,root.AncestryChanged:Connect(hookAncestors))
   queue()
  end
  hookAncestors()
 end
 apply=function()
  bindTarget()
  local count=0
  local openMenus={} local openSet={} local different=false
  for root in pairs(roots) do
   if root:GetAttribute("HidesHotbar")~=false and effective(root) then
    count+=1 table.insert(openMenus,root) openSet[root]=true
    if not previousOpen[root] then different=true end
   end
  end
  for root in pairs(previousOpen) do if not openSet[root] then different=true break end end
  previousOpen=openSet
  local blocked=count>0
  playerGui:SetAttribute("HotbarMenuOpen",blocked)
  if target then
   local visible=not blocked and target:GetAttribute("GameplayHidden")~=true
   if target.Visible~=visible then target.Visible=visible end
   if not visible then
    local gs=game:GetService("GuiService")
    if gs.SelectedObject and gs.SelectedObject:IsDescendantOf(target) then gs.SelectedObject=nil end
   end
  end
  if different then changed:Fire(openMenus) end
 end
 local function configured(root)
  for _,path in ipairs(config.MenuPaths or {}) do
   if root==resolve(path) then root:SetAttribute("HidesHotbar",true) register(root) return end
  end
 end
 for _,path in ipairs(config.MenuPaths or {}) do
  local root=resolve(path)
  if root then root:SetAttribute("HidesHotbar",true) end
 end
 for _,node in ipairs(playerGui:GetDescendants()) do register(node) end
 table.insert(connections,playerGui.DescendantAdded:Connect(function(node)
  configured(node)
  register(node)
  if node.Name=="Header" and node.Parent then register(node.Parent) end
  queue()
 end))
 table.insert(connections,playerGui.DescendantRemoving:Connect(queue))
 function controller:Refresh() if alive then apply() end end
 function controller:Watch(root)
  root:SetAttribute("HidesHotbar",true)
  register(root)
  apply()
 end
 function controller:Stop()
  if not alive then return end
  alive=false
  disconnect(connections) disconnect(targetConnections)
  for _,rec in pairs(roots) do disconnect(rec.Connections) end
  table.clear(roots)
  playerGui:SetAttribute("HotbarMenuOpen",nil)
  if target and target.Parent then
   target.Visible=target:GetAttribute("GameplayHidden")~=true
  end
  changed:Destroy()
  sessions[playerGui]=nil
 end
 sessions[playerGui]=controller
 apply()
 return controller
end
return Visibility
