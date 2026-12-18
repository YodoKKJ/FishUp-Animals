local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local UI=require(RS.Shared.UIKit)
local Skin=require(RS.Shared.WindowSkin)
local K=UI.Palette
local Config=require(RS.PlaytimeRewardsConfig)
local Core=require(RS.Shared.PlaytimeRewardsCore)
local cfg=require(RS.GameConfig)
local defs=Core.compile(Config,{MaxZone=cfg.ZONES,MaxTier=#cfg.TIERS,MaxSize=#cfg.SIZES})
local look=Config.UI or {}
local columns=look.Columns or 4
assert(type(columns)=="number" and columns==math.floor(columns) and columns>=1 and columns<=4,"UI.Columns must be 1–4")
local remote=RS.Remotes:WaitForChild("PlaytimeRewards")
local bus=RS.Remotes:WaitForChild("OpenPanel")
local screen=gui:WaitForChild("PlaytimeRewardsPanel", math.huge)
local root=screen:WaitForChild("Rewards")
root.Visible=false
if look.Title then root.Header.Title.Text=look.Title end
local _,panel=UI.adoptWindow(root)
local cards={}
local claimed,seconds={},0
local received=0
local CARD_RADIUS=UDim.new(0,10)
local function clock(n)
 n=math.max(0,math.ceil(n))
 if n>=3600 then return string.format("%d:%02d:%02d",n//3600,n%3600//60,n%60) end
 return string.format("%d:%02d",n//60,n%60)
end
local function toneOf(d)
 if typeof(d.CardColor)=="Color3" then return d.CardColor end
 if d.Kind=="Speed" then return Color3.fromRGB(30,140,255) end
 return Color3.fromRGB(46,214,70)
end
local function paintCard(card,tone)
 do local h,s=tone:ToHSV() tone=Color3.fromHSV(h,math.max(s,0.8),1) end
 local outline=card:FindFirstChildOfClass("UIStroke")
 if outline then outline.LineJoinMode=Enum.LineJoinMode.Round outline.Thickness=3 end
 local corner=card:FindFirstChildOfClass("UICorner")
 if corner then corner.CornerRadius=CARD_RADIUS end
 local st=card:FindFirstChild("Studs")
 local sc=st and st:FindFirstChildOfClass("UICorner")
 if sc then sc.CornerRadius=CARD_RADIUS end
 card:SetAttribute("WindowSkinned",true)
 card:SetAttribute("SkinCard","own")
 card.BackgroundColor3=Color3.new(1,1,1)
 card.BackgroundTransparency=0
 local studs=card:FindFirstChild("Studs")
 if studs then studs.ImageTransparency=0.3 end
 local g=card:FindFirstChild("Gradient")
 if g then
  g.Enabled=true
  g.Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,tone:Lerp(Color3.new(1,1,1),0.16)),
   ColorSequenceKeypoint.new(0.28,tone),
   ColorSequenceKeypoint.new(1,tone:Lerp(Color3.new(0,0,0),0.1)),
  })
  g.Rotation=90
 end
 local rim=card:FindFirstChild("LightRimFrame")
 local rs=rim and rim:FindFirstChildOfClass("UIStroke")
 if rs and g then
  rs.Color=Color3.new(1,1,1)
  local sg=rs:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
  local pts={}
  for _,k in ipairs(g.Color.Keypoints) do table.insert(pts,ColorSequenceKeypoint.new(k.Time,k.Value:Lerp(Color3.new(1,1,1),0.3))) end
  sg.Color=ColorSequence.new(pts) sg.Rotation=g.Rotation sg.Parent=rs
 end
end
local list=root:WaitForChild("Gifts")
local template=list:WaitForChild("GiftTemplate")
template.Visible=false
local overflow=math.ceil(#defs/columns)>3
local width=math.floor((list.Size.X.Offset-8-(columns-1)*24-(overflow and 12 or 0))/columns)
local grid=list:FindFirstChildOfClass("UIGridLayout")
grid.CellSize=UDim2.fromOffset(width,width)
local function rounded(o)
 if not o:FindFirstChildOfClass("UICorner") then
  local c=Instance.new("UICorner") c.CornerRadius=CARD_RADIUS c.Parent=o
 end
end
local function keepRounded(card)
 local function apply()
  pcall(rounded,card)
  local studs=card:FindFirstChild("Studs")
  if studs then pcall(rounded,studs) end
 end
 apply()
 card.DescendantRemoving:Connect(function(d)
  if d:IsA("UICorner") then task.defer(apply) end
 end)
 card.ChildAdded:Connect(function(c)
  if c.Name=="Studs" then task.defer(apply) end
 end)
end
grid.FillDirectionMaxCells=columns
local RAYS_IMAGE="rbxassetid://75235337881072"
local RAY_SPEED=8
local rays={}
local function addRays(card,w,tone)
 local icon=card:FindFirstChild("GiftIcon")
 if not icon or card:FindFirstChild("RaysClip") then return end
 local holder=Instance.new("Frame")
 holder.Name="RaysClip"
 holder.BackgroundTransparency=1
 holder.ClipsDescendants=true
 holder.Position=UDim2.fromOffset(4,4)
 holder.Size=UDim2.new(1,-8,1,-8)
 holder.ZIndex=2
 local studs=card:FindFirstChild("Studs")
 if studs then studs.ZIndex=1 end
 for _,n in ipairs({"Time","Reward"}) do
  local t=card:FindFirstChild(n)
  if t and t.ZIndex<4 then t.ZIndex=4 end
 end
 local sx=icon.Size.X.Offset+icon.Size.X.Scale*w
 local sy=icon.Size.Y.Offset+icon.Size.Y.Scale*w
 local cx=icon.Position.X.Offset+icon.Position.X.Scale*w+(0.5-icon.AnchorPoint.X)*sx
 local cy=icon.Position.Y.Offset+icon.Position.Y.Scale*w+(0.5-icon.AnchorPoint.Y)*sy
 local img=Instance.new("ImageLabel")
 img.Name="Rays"
 img.BackgroundTransparency=1
 img.Image=RAYS_IMAGE
 img.ImageColor3=tone and tone:Lerp(Color3.new(1,1,1),0.3) or Color3.new(1,1,1)
 img.ImageTransparency=tone and 0.5 or 0.78
 img.AnchorPoint=Vector2.new(0.5,0.5)
 img.Position=UDim2.fromOffset(cx-4,cy-4)
 local side=sy*2.4
 img.Size=UDim2.fromOffset(side,side)
 img.ZIndex=2
 img.Parent=holder
 holder.Parent=card
 table.insert(rays,img)
 if icon.ZIndex<=3 then icon.ZIndex=4 end
end
for i,d in ipairs(defs) do
 local card=template:Clone()
 card.Name="Gift"..i
 card:SetAttribute("IsTemplate",nil)
 card.Size=UDim2.fromOffset(width,width)
 keepRounded(card)
 card.LayoutOrder=i
 card.Time.Text=d.TimeLabel or (d.Seconds%60==0 and tostring(d.Seconds/60).." min" or tostring(d.Seconds).." sec")
 paintCard(card,toneOf(d))
 addRays(card,width,toneOf(d))
 card.GiftIcon.Image=d.Icon or (d.Kind=="Speed" and look.SpeedIcon) or (d.Kind=="Coins" and look.CoinsIcon) or look.DefaultIcon or ""
 if d.Kind=="Coins" then local gs=card.GiftIcon.Size card.GiftIcon.Size=UDim2.fromOffset(math.floor(gs.X.Offset*1.35),math.floor(gs.Y.Offset*1.35)) card.GiftIcon.Position=card.GiftIcon.Position-UDim2.fromOffset(0,math.floor(gs.Y.Offset*0.2)) end
 local amount=Config.AmountFor and Config.AmountFor(d,player) or d.Amount
 card.Reward.Text=d.Label or ((d.Kind=="Speed" and "+"..cfg.fmtShort(amount).." XP" or "+"..cfg.fmtMoney(amount)))
 card.Visible=true
 card.Parent=list
 Skin.button(card.Claim)
 local _,_,setText,setTone=UI.adoptButton(card.Claim,{tone=K.lock,onClick=function() remote:FireServer("Claim",d.Id) end})
 cards[i]={text=setText,tone=setTone}
end
local empty=root:FindFirstChild("EmptyRewards")
if empty then empty.Visible=#defs==0 end
local function render()
 local t=seconds
 for i,d in ipairs(defs) do
 local c=cards[i]
 if claimed[d.Id] then c.text("Claimed") c.tone(K.claimed)
 elseif received==0 then c.text("...") c.tone(K.lock)
 elseif t>=d.Seconds then c.text("Claim!") c.tone(K.ready)
 else c.text(clock(d.Seconds-t)) c.tone(K.lock) end
 end
end
local button=gui:WaitForChild("MenuTiles", math.huge):WaitForChild("LeftStack"):WaitForChild("PlaytimeGroup"):WaitForChild("Playtime")
local function notify()
 local ready=false
 if received~=0 and Config.Enabled~=false then
  for _,d in ipairs(defs) do
   if not claimed[d.Id] and seconds>=d.Seconds then ready=true break end
  end
 end
 button:SetAttribute("Notify",ready)
end
remote.OnClientEvent:Connect(function(c,t)
 claimed=c
 if seconds~=t or received==0 then seconds=t received=os.clock() end
 render()
 notify()
end)
button.Visible=Config.Enabled~=false
button.Activated:Connect(function() if Config.Enabled~=false then bus:Fire("PlaytimeRewards") end end)
bus.Event:Connect(function(id)
 if id=="PlaytimeRewards" and Config.Enabled~=false then
 if panel.isOpen() then panel.close() else render() panel.open() end
 elseif panel.isOpen() then panel.close() end
end)
task.spawn(function() while task.wait(1) do if panel.isOpen() then render() end end end)
game:GetService("RunService").Heartbeat:Connect(function(dt)
 if not panel.isOpen() then return end
 for _,r in ipairs(rays) do r.Rotation=(r.Rotation+dt*RAY_SPEED)%360 end
end)
render()
