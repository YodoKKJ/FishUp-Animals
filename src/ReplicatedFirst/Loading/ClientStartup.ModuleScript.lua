local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local M = {}
local properties = {
 Texture = {"Texture"}, Decal = {"Texture"}, ImageLabel = {"Image"}, ImageButton = {"Image"},
 Sound = {"SoundId"}, Animation = {"AnimationId"}, MeshPart = {"MeshId", "TextureID"},
 SpecialMesh = {"MeshId", "TextureId"}, ParticleEmitter = {"Texture"}, Beam = {"Texture"},
 Trail = {"Texture"}, SurfaceAppearance = {"ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap"},
}
function M.NewManifest()
 return {Ids = {}, Seen = {}, Types = {}, Scanned = 0}
end
function M.Add(manifest, id, class, property)
 if type(id) ~= "string" or id == "" then return false end
 if id:match("^rbxthumb://") then return false end
 local numeric = id:match("^rbxassetid://(%d+)") or id:match("[?&]id=(%d+)")
 if numeric then
  if tonumber(numeric) == 0 then return false end
  id = "rbxassetid://" .. numeric
 end
 if manifest.Seen[id] then return false end
 manifest.Seen[id] = true
 if property == "MeshId" then manifest.Types[id] = {"SpecialMesh", "MeshId"}
 elseif class == "Sound" or id:match("^rbxasset://sounds/") then manifest.Types[id] = {"Sound", "SoundId"}
 elseif class == "Animation" then manifest.Types[id] = {"Animation", "AnimationId"}
 else manifest.Types[id] = {"ImageLabel", "Image"} end
 table.insert(manifest.Ids, id)
 return true
end
function M.Collect(roots, manifest, options)
 manifest = manifest or M.NewManifest()
 options = options or {}
 local yieldFrame = options.Yield or function() RunService.Heartbeat:Wait() end
 local queue = table.clone(roots)
 local visited = {}
 local index = 1
 while index <= #queue do
  if options.Cancelled and options.Cancelled() then break end
  local object = queue[index]
  index += 1
  if object and not visited[object] then
   visited[object] = true
   manifest.Scanned += 1
   for _,name in properties[object.ClassName] or {} do
    local ok, id = pcall(function() return object[name] end)
    if ok then M.Add(manifest, id, object.ClassName, name) end
   end
   for _,child in object:GetChildren() do table.insert(queue, child) end
   if manifest.Scanned % (options.ScanBatchSize or 160) == 0 then
    if options.OnScan then options.OnScan(manifest.Scanned, #manifest.Ids) end
    yieldFrame()
   end
  end
 end
 return manifest
end
function M.Load(input, options)
 local ids = input.Ids or input
 local types = input.Types or {}
 options = options or {}
 local provider = options.Provider or ContentProvider
 local clock = options.Clock or os.clock
 local yieldFrame = options.Yield or function() RunService.Heartbeat:Wait() end
 local started = clock()
 local report = {Total = #ids, Completed = 0, Failed = 0, TimedOut = 0, Skipped = false, Stalled = false, Settled = {}}
 local settled = {}
 local allowed = {} for _,id in ids do allowed[id] = true end
 local open = true
 local function complete(id, success)
  if not open or not allowed[id] or settled[id] then return end
  settled[id] = true
  report.Completed += 1
  report.Settled = settled
  if not success then report.Failed += 1 end
  if options.OnProgress then options.OnProgress(report) end
 end
 for first = 1,#ids,(options.BatchSize or 6) do
  if options.Cancelled and options.Cancelled() then report.Skipped = true break end
  if clock() - started >= (options.TotalTimeout or 24) then
   report.TimedOut = #ids - report.Completed
   break
  end
  local batch = {}
  for i=first,math.min(#ids,first+(options.BatchSize or 6)-1) do table.insert(batch,ids[i]) end
  local proxies = {}
  for _,id in batch do
   local descriptor = types[id] or {"ImageLabel","Image"}
   local proxy = Instance.new(descriptor[1])
   if proxy:IsA("SpecialMesh") then proxy.MeshType = Enum.MeshType.FileMesh end
   proxy[descriptor[2]] = id
   table.insert(proxies,proxy)
  end
  local done = false
  local ok = false
  local requestStarted = clock()
  task.spawn(function()
   ok = pcall(function()
    provider:PreloadAsync(proxies, function(id, status)
     complete(id, status == Enum.AssetFetchStatus.Success)
    end)
   end)
   for _,proxy in proxies do proxy:Destroy() end
   done = true
  end)
  repeat
   yieldFrame()
   if not done and clock()-requestStarted >= (options.BatchTimeout or 7) then
    open = false
    report.Stalled = true
    report.TimedOut = #ids-report.Completed
    return report
   end
  until done
  for _,id in batch do complete(id, ok) end
  local untilTime = clock()+(options.BatchPause or .04)
  repeat yieldFrame() until clock()>=untilTime
 end
 open = false
 return report
end
return M
