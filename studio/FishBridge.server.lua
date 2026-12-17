-- FishBridge: local dev bridge (only talks to 127.0.0.1). Remove this file from
-- %LOCALAPPDATA%\Roblox\Plugins when you no longer need it.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

if RunService:IsRunning() then return end

local URL = "http://localhost:8765"
local enabled = true

local toolbar = plugin:CreateToolbar("FishBridge")
local button = toolbar:CreateButton("FishBridge", "Liga/desliga a ponte com o Claude", "rbxassetid://4458901886")
button:SetActive(true)
button.Click:Connect(function()
	enabled = not enabled
	button:SetActive(enabled)
	print("[FishBridge]", enabled and "ligado" or "desligado")
end)

local function post(path, body)
	pcall(function()
		HttpService:RequestAsync({ Url = URL .. path, Method = "POST", Body = body, Headers = { ["Content-Type"] = "text/plain" } })
	end)
end

local function runJob(id, code)
	local logs = {}
	local function log(...)
		local t = table.pack(...)
		for i = 1, t.n do t[i] = tostring(t[i]) end
		table.insert(logs, table.concat(t, " ", 1, t.n))
	end
	local m = Instance.new("ModuleScript")
	m.Name = "FishBridgeJob_" .. id
	local status = "ok"
	local ret
	local okSrc, errSrc = pcall(function() m.Source = code end)
	if not okSrc then
		status, ret = "error", "source: " .. tostring(errSrc)
	else
		local rec = ChangeHistoryService:TryBeginRecording("FishBridge " .. id)
		local ok, res = xpcall(function()
			local f = require(m)
			if type(f) == "function" then return f(log) end
			return f
		end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
		if rec then
			ChangeHistoryService:FinishRecording(rec, ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
		end
		if ok then ret = res else status, ret = "error", res end
	end
	m:Destroy()
	local out = "STATUS: " .. status .. "\n"
	if ret ~= nil then out ..= "RETURN: " .. tostring(ret) .. "\n" end
	out ..= table.concat(logs, "\n")
	post("/result?id=" .. id, out)
	print("[FishBridge] job", id, status)
end

task.spawn(function()
	local warned = false
	while true do
		task.wait(0.5)
		if enabled then
			local ok, res = pcall(function()
				return HttpService:RequestAsync({ Url = URL .. "/next", Method = "GET" })
			end)
			if ok and res.StatusCode == 200 and #res.Body > 0 then
				warned = false
				local nl = res.Body:find("\n", 1, true)
				if nl then runJob(res.Body:sub(1, nl - 1), res.Body:sub(nl + 1)) end
			elseif not ok and not warned then
				warned = true
				warn("[FishBridge] sem conexao:", res)
			end
		end
	end
end)
print("[FishBridge] pronto")
