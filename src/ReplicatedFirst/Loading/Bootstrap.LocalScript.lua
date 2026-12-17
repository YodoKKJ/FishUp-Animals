local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RF = game:GetService("ReplicatedFirst")
local ContextActionService = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local config = require(script.Parent.Config)
local Startup = require(script.Parent.ClientStartup)
local View = require(script.Parent.LoadingView)
local view = View.Create(player:WaitForChild("PlayerGui"),nil,config)
RF:RemoveDefaultLoadingScreen()
player:SetAttribute("LoadingComplete",false)
local started = os.clock()
local retry = false
local trying = false
local manifest = Startup.NewManifest()
local report
ContextActionService:BindActionAtPriority("LoadingStartupLock",function()
 return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+10,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,
 Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.Thumbstick1)
local clickConnection = view.Skip.Activated:Connect(function()
 if view.Skip.Active and retry and not trying then trying = true retry = false view.Button("SKIP",false) end
end)
local function frame() RunService.Heartbeat:Wait() end
local function waitFor(check, message)
 view.Status(message)
 local untilTime = os.clock()+config.CriticalTimeout
 repeat
  local value = check()
  if value then return value end
  frame()
 until os.clock()>=untilTime
 return nil
end
local function prepare()
 if not waitFor(function() return game:IsLoaded() end,"Joining server...") then return false end
 view.Progress(.12)
 local spawn = waitFor(function()
  local world = workspace:FindFirstChild("GameWorld")
  return world and world:FindFirstChild("MainSpawn")
 end,"Preparing the map...")
 if not spawn then return false end
 view.Progress(.22)
 local character = waitFor(function()
  local c = player.Character
  local h = c and c:FindFirstChildOfClass("Humanoid")
  return c and c:FindFirstChild("HumanoidRootPart") and h and h.Health>0 and c
 end,"Preparing player...")
 if not character then return false end
 view.Progress(.3)
 if not waitFor(function() return player:FindFirstChild("stats") ~= nil and player:GetAttribute("Speed") ~= nil end,"Loading your progress...") then return false end
 view.Progress(.4)
 Startup.Add(manifest,config.Image)
 view.Status("Checking assets...")
 Startup.Collect({spawn,character,player.PlayerGui},manifest,{
  ScanBatchSize=config.ScanBatchSize,
 })
 view.Progress(.45)
 view.Status("Loading textures and models...")
 report = Startup.Load(manifest,{
  BatchSize=config.BatchSize, BatchTimeout=config.BatchTimeout, TotalTimeout=config.TotalPreloadTimeout,
  OnProgress=function(value)
   view.Progress(.45+.5*(value.Completed/math.max(1,value.Total)))
  end,
 })
 return true
end
while true do
 trying = true
 local ok,ready = pcall(prepare)
 trying = false
 if ok and ready then break end
 if not ok then warn("Loading: "..tostring(ready)) end
 view.Status("Connection is slow. Please try again.")
 view.Button("RETRY",true)
 retry = true
 repeat frame() until trying
end
view.Progress(.98)
view.Status("Ready!")
repeat frame() until os.clock()-started>=config.MinimumVisibleTime
view.Progress(1)
player:SetAttribute("LoadingComplete",true)
ContextActionService:UnbindAction("LoadingStartupLock")
clickConnection:Disconnect()
view.Close()
if report and not report.Stalled then
 local remaining = {}
 for _,id in manifest.Ids do if not report.Settled[id] then table.insert(remaining,id) end end
 if #remaining>0 then
  task.wait(.6)
  Startup.Load({Ids=remaining,Types=manifest.Types},{BatchSize=3,BatchPause=.18,BatchTimeout=7,TotalTimeout=30})
 end
end
