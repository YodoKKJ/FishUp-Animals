local ControllerNavigation = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ControllerNavigation"))
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local CAS=game:GetService("ContextActionService")
local player=Players.LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local UI=require(RS.Shared.UIKit)
local K=UI.Palette
local remote=RS.Remotes:WaitForChild("Trade")
local bus=RS.Remotes:WaitForChild("OpenPanel")
local screen=gui:WaitForChild("TradePanel", math.huge)
local root=screen.TradePlayers
local _,picker=UI.adoptWindow(root)
local _,tradePanel=UI.adoptWindow(screen.Trade)
local GridScroll=require(RS.Shared.ContentGridScroll)

local SCROLL={Columns=3,MinVisibleRows=2,MaxVisibleRows=3,ScrollBarThickness=10,ScrollBarColor=Color3.fromRGB(255,214,90)}
local mineView=GridScroll.Attach(screen.Trade.Inventory,SCROLL)
local theirView=GridScroll.Attach(screen.Trade.Theirs,SCROLL)
local tradeFit=UI.fitWindow(screen.Trade,screen.Trade:FindFirstChildOfClass("UIScale"))
screen.Trade.EmptyMine.Text="No animals in your backpack."
screen.Trade.EmptyTheirs.Text="Nothing offered yet."

local function placeY(b,y)
 local moved=b:GetAttribute("MovedBy") or UDim2.new()
 local baseX=b:GetAttribute("FitBaseX") if not baseX then baseX=b.Position.X.Offset-moved.X.Offset b:SetAttribute("FitBaseX",baseX) end
 local baseY=b:GetAttribute("FitBaseY") if not baseY then baseY=b.Position.Y.Offset-moved.Y.Offset b:SetAttribute("FitBaseY",baseY) end
 moved=UDim2.new(moved.X.Scale,moved.X.Offset,0,y-baseY)
 b:SetAttribute("MovedBy",moved)
 b.Position=UDim2.new(b.Position.X.Scale,baseX+moved.X.Offset,0,y)
end
local function fitOffers()
 local window=screen.Trade
 local top=window.Inventory.Position.Y.Offset

 local shared=math.max(mineView.Height,theirView.Height)
 for _,f in ipairs({window.Inventory,window.Theirs}) do f.Size=UDim2.new(f.Size.X.Scale,f.Size.X.Offset,0,shared) end
 local mineHeight,theirHeight=shared,shared
 local bottom=top+shared
 local controlsY=bottom+28
 placeY(window.Cancel,controlsY)
 placeY(window.Confirm,controlsY)
 local statusY=controlsY+window.Confirm.Size.Y.Offset+8
 window.Status.Position=UDim2.fromOffset(window.Status.Position.X.Offset,statusY)
 window.EmptyMine.Position=UDim2.fromOffset(window.Inventory.Position.X.Offset,top+(mineHeight-window.EmptyMine.Size.Y.Offset)/2)
 window.EmptyTheirs.Position=UDim2.fromOffset(window.Theirs.Position.X.Offset,top+(theirHeight-window.EmptyTheirs.Size.Y.Offset)/2)
 window.ExchangeIcon.Position=UDim2.fromOffset(window.ExchangeIcon.Position.X.Offset,top+math.min(mineHeight,theirHeight)/2-window.ExchangeIcon.Size.Y.Offset/2)
 local height=statusY+window.Status.Size.Y.Offset+18
 if window.Size.Y.Offset~=height then
  window.Size=UDim2.fromOffset(window.Size.X.Offset,height)
  window:SetAttribute("BlockHeight",height)
  tradeFit()
 end
end
fitOffers()
local rows,sent={},{}
local rowTemplate=root.Players.RowTemplate
local session,selected,request=nil,{},nil
local cancelPending=false
local confirmText,confirmTone
local function notice(text)
 screen.Notice.Text=text screen.Notice.Visible=true
 task.delay(4,function() if screen.Notice.Text==text then screen.Notice.Visible=false end end)
end
local function avatarFor(row,p)
 local avatar=row.Avatar
 avatar.Visible=true avatar.ImageTransparency=0 avatar.ScaleType=Enum.ScaleType.Fit

 local id=p.UserId>0 and p.UserId or 1
 avatar.Image="rbxthumb://type=Avatar&id="..id.."&w=150&h=150"
 if p.UserId<=0 then return end
 task.spawn(function()
  for attempt=1,5 do
   if not row.Parent then return end
   local ok,img,ready=pcall(Players.GetUserThumbnailAsync,Players,p.UserId,Enum.ThumbnailType.AvatarThumbnail,Enum.ThumbnailSize.Size150x150)
   if ok and row.Parent and type(img)=="string" and img~="" then avatar.Image=img end
   if ok and ready then return end
   task.wait(0.75)
  end
 end)
end
local function rowFor(p)
 local row=rowTemplate:Clone() row.Name="Player"..p.UserId row.Visible=true row.Parent=root.Players
 row:FindFirstChild("Name").Text=p.DisplayName
 row.Username.Text="@"..p.Name
 avatarFor(row,p)
 local _,_,text,tone=UI.adoptButton(row.Trade,{tone=K.ready,onClick=function()
 if not sent[p.UserId] then remote:FireServer("Request",p.UserId) end
 end})
 rows[p.UserId]={Row=row,Text=text,Tone=tone}
end
local function renderPlayers()
 local live={}
 for _,p in ipairs(Players:GetPlayers()) do if p~=player then
 live[p.UserId]=true if not rows[p.UserId] then rowFor(p) end
 local r=rows[p.UserId] r.Text(sent[p.UserId] and "Sent!" or "Trade") r.Tone(sent[p.UserId] and K.inProgress or K.ready)
 end end
 for id,r in pairs(rows) do if not live[id] then r.Row:Destroy() rows[id]=nil sent[id]=nil end end
 root.Empty.Visible=next(live)==nil
end
local Cfg=require(RS.GameConfig)
local PetPaint=require(RS.AnimalPaint)
local PetQueue=require(RS.Shared.AssetQueue)
local function preview(view, tool)

    local holder = Instance.new("Model")

    local handle = tool:FindFirstChild("Handle")
    for _, p in ipairs(tool:GetDescendants()) do
        if p:IsA("BasePart") then
            local c = p:Clone()
            for _,child in ipairs(c:GetChildren()) do
                if not (child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then child:Destroy() end
            end
            c.Anchored = true
            local rest = p:GetAttribute("RestOffset")
            if handle and typeof(rest) == "CFrame" then
                c.CFrame = handle.CFrame * rest
            end
            c.Parent = holder
        end
    end
    if #holder:GetChildren() == 0 then holder:Destroy() return end
    PetQueue.want(holder)
    holder.Parent = view

    local cf = holder:GetBoundingBox()
    local cam = Instance.new("Camera")
    cam.FieldOfView = 30
    local eye = Vector3.new(0.6, 0.35, 1).Unit
    local up = Vector3.yAxis

    local viewEye, viewUp = PetPaint.viewDir(holder:GetChildren(), tool)
    if viewEye then eye, up = viewEye, viewUp end
    local probe = CFrame.lookAt(cf.Position + eye * 10, cf.Position, up)
    local reach = 0
    for _, p in ipairs(holder:GetChildren()) do
        for dx = -1, 1, 2 do
            for dy = -1, 1, 2 do
                for dz = -1, 1, 2 do
                    local corner = (p.CFrame * CFrame.new(p.Size * Vector3.new(dx, dy, dz) / 2)).Position
                    local inCam = probe:PointToObjectSpace(corner)
                    reach = math.max(reach, math.abs(inCam.X), math.abs(inCam.Y))
                end
            end
        end
    end
    if reach <= 0 then reach = 1 end
    local dist = reach / math.tan(math.rad(cam.FieldOfView / 2)) * 1.1
    cam.CFrame = CFrame.lookAt(cf.Position + eye * dist, cf.Position, up)
    cam.Parent = view
    view.CurrentCamera = cam
end

local category="All"
local clientSeq=0
local pendingSeq=0
local cardNodes={}
local theirCardNodes={}
local toolIds=setmetatable({},{__mode="k"})
local nextToolId=0
local function idOf(t)
 if not t then return "nil" end
 if not toolIds[t] then nextToolId+=1 toolIds[t]=nextToolId end
 return tostring(toolIds[t])
end
local function rarity(i)
 return Cfg.TIERS[i.Tier or 1] or Cfg.TIERS[1]
end
local function paint(card,on,i)
 local tier=rarity(i)
 local template=screen.Trade.Inventory.CardTemplate
 local colour=template:GetAttribute("PickedColor") or Color3.fromRGB(38,92,40)
 local green=template:GetAttribute("PickedStroke") or Color3.fromRGB(71,255,72)
 card.BackgroundColor3=on and colour or template.BackgroundColor3:Lerp(tier.color,0.16)
 local stroke=card:FindFirstChildOfClass("UIStroke")
 if stroke then stroke.Color=on and green or tier.color stroke.Thickness=on and 4 or 3 end
 card.Check.Visible=on
end
local redrawInventory
local function updateCard(card,i)
 card.Line.Text=i.Name
 card.Rarity.Text=(rarity(i).name or ""):upper()
 card.Rarity.TextColor3=rarity(i).color
 card.Rarity.Visible=true
 card.Weight.Visible=i.Kind=="Pet"
 card.Weight.Text=i.Kind=="Pet" and i.Kg and string.format("%.1fkg",i.Kg) or ""
 card.Fallback.Image="rbxassetid://134369792947865"
end
local function buildCard(grid,i,order,clickable)
 local card=grid.CardTemplate:Clone()
 card.Name="Item" card:SetAttribute("IsTemplate",nil) card.Visible=true card.LayoutOrder=order
 updateCard(card,i)
 card.Fallback.Visible=true
 card.Parent=grid
 paint(card,clickable and selected[i.Tool]==true,i)
 task.spawn(function()
 for _=1,20 do
 if not card.Parent then return end
 if i.Tool and i.Tool.Parent and i.Tool:FindFirstChildWhichIsA("BasePart",true) then
 local ok=pcall(preview,card.Preview,i.Tool)
 if ok and card.Preview.CurrentCamera then card.Fallback.Visible=false end
 return
 end
 task.wait(0.1)
 end
 end)
 if clickable then
 card.Activated:Connect(function()
 if not session or cancelPending or session.State~="Open" then return end
 if session.Ready and session.Ready[session.Side] then notice("Your offer is locked. Click WAITING to change it.") return end
 if selected[i.Tool] then selected[i.Tool]=nil else
 local n=0 for _ in pairs(selected) do n+=1 end
 if n>=8 then notice("You can offer up to 8 animals.") return end
 selected[i.Tool]=true
 end
 for t,c in pairs(cardNodes) do paint(c.Card,selected[t]==true,c.Item) end
 local count=0 for _ in pairs(selected) do count+=1 end
 screen.Trade.MineSummary.Text=count.." / 8 selected"
 clientSeq+=1 pendingSeq=clientSeq
 task.defer(function() if session then redrawInventory(session) end end)

 local seq=clientSeq
 task.delay(0.2,function()
 if seq~=clientSeq or not session or cancelPending or session.State~="Open" then return end
 local tools={} for t in pairs(selected) do table.insert(tools,t) end
 remote:FireServer("Offer",tools,seq)
 end)
 end)
 end
 return card
end
local function syncCards(grid,nodes,items,clickable)
 local live={}
 for order,i in ipairs(items) do
  local t=i.Tool
  if t then
   live[t]=true
   local node=nodes[t]
   if not node or node.Card.Parent~=grid then
    node={Card=buildCard(grid,i,order,clickable),Item=i}
    nodes[t]=node
   else
    node.Item=i
    updateCard(node.Card,i)
   end
   node.Card.LayoutOrder=order
   paint(node.Card,clickable and selected[t]==true,i)
  end
 end
 for t,node in pairs(nodes) do
  if not live[t] then node.Card:Destroy() nodes[t]=nil end
 end
 return nodes
end
redrawInventory=function(s)
 local items={} local valid={} local sig=category
 for _,i in ipairs(s.Inventory) do if i.Tool then valid[i.Tool]=true end end
 for t in pairs(selected) do if not valid[t] then selected[t]=nil end end

 for _,i in ipairs(s.Inventory) do
 if i.Tool and selected[i.Tool] then table.insert(items,i) end
 end
 for _,i in ipairs(s.Inventory) do
 if i.Tool and not selected[i.Tool] and (category=="All" or i.Kind==category) then table.insert(items,i) end
 end
 for _,i in ipairs(items) do sig=sig.."|"..idOf(i.Tool)..":"..i.Name end
 cardNodes=syncCards(screen.Trade.Inventory,cardNodes,items,true)
 screen.Trade.EmptyMine.Visible=#items==0
 mineView:Update(#items)
 fitOffers()
 local count=0 for _ in pairs(selected) do count+=1 end
 screen.Trade.MineSummary.Text=count.." / 8 selected"
end
local function cancelForOtherMenu()
 if not session or cancelPending or session.State~="Open" then return end
 cancelPending=true
 player:SetAttribute("Trading",false)
 selected={} pendingSeq=0 clientSeq+=1
 tradePanel.close()
 remote:FireServer("Cancel")
end
local function renderSession(s)
 session=s
 local mine=s.Side local other=3-mine
 if (s.ClientSeq or 0)>=pendingSeq then
 selected={}
 for _,i in ipairs(s.Offers[mine]) do if i.Tool then selected[i.Tool]=true end end
 pendingSeq=0
 end
 redrawInventory(s)
 local sig=tostring(s.Revision)
 for _,i in ipairs(s.Offers[other]) do sig=sig.."|"..idOf(i.Tool) end
 theirCardNodes=syncCards(screen.Trade.Theirs,theirCardNodes,s.Offers[other],false)
 screen.Trade.EmptyTheirs.Visible=#s.Offers[other]==0
 theirView:Update(#s.Offers[other])
 fitOffers()
 screen.Trade.TheirSummary.Text=#s.Offers[other].." offered"
 local meReady,themReady=s.Ready[mine],s.Ready[other]
 local room=type(s.Room)=="table" and s.Room or {}
 local status
 if s.State=="Saving" then status="Saving your trade..."
 elseif room[mine]==false then status="Not enough room in your backpack for this trade."
 elseif room[other]==false then status=s.Partner.."'s backpack is too full for this trade."
 elseif meReady and themReady then status="Both ready - trading..."
 elseif meReady then status="Your offer is locked. Waiting for "..s.Partner.."..."
 elseif themReady then status=s.Partner.." is READY! Check their offer and click READY."
 else status="Changing an offer resets both confirmations." end
 screen.Trade.Status.Text=status
 screen.Trade.MineTitle.Text=meReady and "Your Offer - READY!" or "Your Offer"
 screen.Trade.TheirTitle.Text=s.Partner..(themReady and "'s Offer - READY!" or "'s Offer")
 screen.Trade.MineTitle.TextColor3=meReady and Color3.fromRGB(110,255,90) or Color3.new(1,1,1)
 screen.Trade.TheirTitle.TextColor3=themReady and Color3.fromRGB(110,255,90) or Color3.new(1,1,1)
 for f,on in pairs({[screen.Trade.Inventory]=meReady,[screen.Trade.Theirs]=themReady}) do
  local st=f:FindFirstChild("ReadyGlow") or Instance.new("UIStroke")
  st.Name="ReadyGlow" st.Color=Color3.fromRGB(80,255,80) st.Thickness=4 st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border st.Enabled=on==true st.Parent=f
 end
 if confirmText then confirmText(s.State=="Saving" and "SAVING..." or (meReady and "WAITING..." or "READY")) end
 if confirmTone then confirmTone(meReady and K.inProgress or K.ready) end
end
local _
_,_,confirmText,confirmTone=UI.adoptButton(screen.Trade.Confirm,{tone=K.ready,onClick=function()
 if pendingSeq>0 then notice("Wait for your offer to update.") return end
 if not session or cancelPending or session.State~="Open" then return end

 if session.Ready[session.Side] then remote:FireServer("Unready") else remote:FireServer("Confirm",nil,session.Revision) end
end})

local _,_,_,cancelTone=UI.adoptButton(screen.Trade.Cancel,{tone=K.close,onClick=function() remote:FireServer("Cancel") end})
cancelTone(K.close)
ControllerNavigation.RegisterBack(screen.Trade, function() remote:FireServer("Cancel") end)
screen.Trade.Header.Close.Activated:Connect(function() remote:FireServer("Cancel") end)
local requestRoot=screen.TradeRequest
UI.adoptButton(requestRoot.Accept,{tone=K.ready,onClick=function() if request then remote:FireServer("Accept",request.Id) end end})
local _,_,_,declineTone=UI.adoptButton(requestRoot.Decline,{tone=K.close,onClick=function() if request then remote:FireServer("Decline",request.Id) end end})
declineTone(K.close)
requestRoot:SetAttribute("HidesHotbar", false)
ControllerNavigation.RegisterBack(requestRoot, function() if request then remote:FireServer("Decline",request.Id) end end)
local function placeRequest()
 local cam=workspace.CurrentCamera
 local sc=requestRoot:FindFirstChildOfClass("UIScale")
 sc.Scale=require(RS.Shared.MenuScale).compute(480,219,cam.ViewportSize,36)
 requestRoot.AnchorPoint=Vector2.new(0.5,1)
 local bottom=screen.AbsoluteSize.Y-100
 local bag=gui:FindFirstChild("PetBag")
 local hotbar=bag and bag:FindFirstChild("Hotbar")
 if hotbar and bag.Enabled and hotbar.Visible then
  local top
  for _,slot in ipairs(hotbar:GetChildren()) do
   if slot:IsA("GuiObject") and slot.Visible and slot.AbsoluteSize.Y>0 then
    top=math.min(top or math.huge,slot.AbsolutePosition.Y)
   end
  end
  if top then bottom=top-screen.AbsolutePosition.Y-12 end
 end
 requestRoot.Position=UDim2.new(0.5,0,0,math.floor(bottom))
end
placeRequest()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeRequest)
local function onRequestBack(_,state)
 if state~=Enum.UserInputState.Begin or not (request and requestRoot.Visible) then return Enum.ContextActionResult.Pass end
 local sel=GuiService.SelectedObject
 if sel and not sel:IsDescendantOf(requestRoot) then return Enum.ContextActionResult.Pass end
 remote:FireServer("Decline",request.Id)
 return Enum.ContextActionResult.Sink
end
local function showRequest(data)
 request=data
 requestRoot.Player.Text=data.Name
 requestRoot.Visible=true
 placeRequest()
 CAS:BindActionAtPriority("TradeRequestBack",onRequestBack,false,3000,Enum.KeyCode.ButtonB)
end
local function hideRequest()
 request=nil
 requestRoot.Visible=false
 CAS:UnbindAction("TradeRequestBack")
 local sel=GuiService.SelectedObject
 if sel and sel:IsDescendantOf(requestRoot) then GuiService.SelectedObject=nil end
end
remote.OnClientEvent:Connect(function(event,data)
 if event=="Sent" then sent[data.UserId]=true renderPlayers()
 elseif event=="RequestEnded" then sent[data.UserId]=nil renderPlayers()
 elseif event=="Request" then showRequest(data)
 elseif event=="HideRequest" then if request and request.Id==data then hideRequest() end
 elseif event=="Notice" then notice(data)
 elseif event=="OfferRejected" then if not cancelPending then pendingSeq=0 notice("Your backpack changed. Please pick your animals again.") remote:FireServer("Refresh") end
 elseif event=="Session" then
 if cancelPending then
  if data.State~="Saving" then return end

  cancelPending=false bus:Fire("TradeSession") tradePanel.open()
 end
 if not session then category="All" selected={} clientSeq=0 pendingSeq=0 mineView:Reset() theirView:Reset() bus:Fire("TradeSession") picker.close() renderSession(data) tradePanel.open() player:SetAttribute("Trading",true)
 else renderSession(data) end
 elseif event=="Closed" then cancelPending=false player:SetAttribute("Trading",false) session=nil selected={} pendingSeq=0 clientSeq+=1 tradePanel.close() notice(data)
 end
end)
gui:WaitForChild("MenuTiles", math.huge):WaitForChild("LeftStack"):WaitForChild("TradeGroup"):WaitForChild("Trade").Activated:Connect(function() bus:Fire("TradePlayers") end)
bus.Event:Connect(function(id)
 if id=="TradePlayers" and session then return end
 if id~="TradeSession" and id~="PetBag" then cancelForOtherMenu() end
 if id=="TradePlayers" then if picker.isOpen() then picker.close() else renderPlayers() picker.open() end
 elseif id~="TradeSession" then picker.close() end
end)

task.spawn(function()
 local changed=gui:WaitForChild("MenuHotbarVisibilityChanged")
 local connection=changed.Event:Connect(function(openMenus)
  if not screen.Parent then return end
  for _,menu in ipairs(openMenus) do
   if menu~=screen.Trade and not menu:IsDescendantOf(screen.Trade) and menu~=requestRoot then
    cancelForOtherMenu()
    return
   end
  end
 end)
 screen.Destroying:Connect(function() connection:Disconnect() end)
end)
Players.PlayerAdded:Connect(renderPlayers)
Players.PlayerRemoving:Connect(function() task.defer(renderPlayers) end)
task.spawn(function() while task.wait(2) do if session and not cancelPending and session.State=="Open" then remote:FireServer("Refresh") end end end)
renderPlayers()
