local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local GuiService=game:GetService("GuiService")
local M={}
function M.Create(parent,_Theme,config)
 local gui=script.Parent:WaitForChild("LoadingScreen"):Clone()
 local canvas=gui:WaitForChild("Backdrop")
 local panel=canvas:WaitForChild("Content")
 local scale=panel:WaitForChild("UIScale")
 local heading=panel:WaitForChild("Heading")
 local dots=heading:WaitForChild("Dots")
 local icon=panel:WaitForChild("Icon")
 if config.Image and config.Image ~= "" then icon.Image=config.Image end
 local percent=panel:WaitForChild("Percent")
 local status=panel:WaitForChild("RecoveryStatus")
 local retry=panel:WaitForChild("Retry")
 local function resize()
  local top=GuiService:GetGuiInset().Y
  local area=canvas.AbsoluteSize
  scale.Scale=math.clamp(math.min((area.X-40)/520,(area.Y-top-36)/panel.Size.Y.Offset,1),.35,1)
  panel.Position=UDim2.new(.5,0,.5,top/2)
  retry.Size=UDim2.fromOffset(170,math.max(48,math.ceil(44/scale.Scale)))
 end
 local resizeConnection=canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 local target,shown=0,0
 local running=true
 local recovery=false
 local started=os.clock()
 local renderConnection
 local function cleanup()
  running=false
  if renderConnection then renderConnection:Disconnect() end
  resizeConnection:Disconnect()
 end
 renderConnection=RunService.RenderStepped:Connect(function(dt)
  shown+=(target-shown)*(1-math.exp(-dt*7))
  percent.Text=string.format("%d%%",math.floor(shown*100+.0001))
  local elapsed=os.clock()-started
  dots.Text=string.rep(".",math.floor(elapsed/.42)%4)
  icon.Position=UDim2.fromOffset(260,147+math.sin(elapsed*3)*3)
  icon.Rotation=math.sin(elapsed*2)*1.1
 end)
 gui.Destroying:Connect(cleanup)
 gui.Parent=parent
 resize()
 local api={Gui=gui,Panel=panel,Skip=retry}
 function api.Progress(fraction)
  if not running then return end
  target=math.max(target,math.clamp(fraction,0,1))
 end
 function api.Status(value)
  if not running then return end
  status.Text=value
 end
 function api.Button(text,enabled)
  if not running then return end
  recovery=text=="RETRY" and enabled
  retry.Visible=recovery retry.Active=recovery retry.Selectable=recovery
  status.Visible=recovery
  panel.Size=UDim2.fromOffset(520,recovery and 480 or 330)
  resize()
  if recovery and game:GetService("UserInputService").GamepadEnabled then GuiService.SelectedObject=retry end
 end
 function api.Close()
  if not running then return end
  target=1
  local deadline=os.clock()+.7
  repeat RunService.RenderStepped:Wait() until shown>=.998 or os.clock()>=deadline or not running
  if not running then return end
  percent.Text="100%"
  task.wait(.12)
  if not running then return end
  cleanup()
  local info=TweenInfo.new(.25)
  local last=TweenService:Create(canvas,info,{BackgroundTransparency=1})
  for _,d in ipairs(canvas:GetDescendants()) do
   if d:IsA("TextLabel") or d:IsA("TextButton") then
    TweenService:Create(d,info,{TextTransparency=1,BackgroundTransparency=1}):Play()
   elseif d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("ViewportFrame") then
    TweenService:Create(d,info,{ImageTransparency=1,BackgroundTransparency=1}):Play()
   elseif d:IsA("Frame") then
    TweenService:Create(d,info,{BackgroundTransparency=1}):Play()
   elseif d:IsA("UIStroke") then
    TweenService:Create(d,info,{Transparency=1}):Play()
   end
  end
  last:Play() last.Completed:Wait()
  gui:Destroy()
 end
 return api
end
return M
