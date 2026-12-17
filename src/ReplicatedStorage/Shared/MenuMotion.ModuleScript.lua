local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Config = require(script.Parent:WaitForChild("Config"))

local CFG = Config.MenuMotion or {}
local M = {}
M.Enabled = CFG.Enabled ~= false

local OPEN_FROM = CFG.OpenFrom or 0.6
local OPEN_TIME = CFG.OpenTime or 0.32
local CLOSE_TIME = CFG.CloseTime or 0.12
local BLUR_SIZE = 28

local OPEN = TweenInfo.new(OPEN_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BLUR_IN = TweenInfo.new(OPEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(CLOSE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local states = setmetatable({}, { __mode = "k" })
local function stateOf(shell)
	local st = states[shell]
	if not st then
		st = { token = 0, closing = false, tweens = {} }
		states[shell] = st
	end
	return st
end

local function stopTweens(st)
	for _, t in ipairs(st.tweens) do t:Cancel() end
	table.clear(st.tweens)
	st.closing = false
end

local blurTween
local function stopBlur()
	if blurTween then blurTween:Cancel() blurTween = nil end
end
local function tweenBlur(blur, info, size)
	stopBlur()
	blurTween = TweenService:Create(blur, info, { Size = size })
	blurTween:Play()
	return blurTween
end

local function play(st, inst, info, goal)
	local t = TweenService:Create(inst, info, goal)
	table.insert(st.tweens, t)
	t:Play()
end

function M.open(scale, target, fadeBlur)
	local shell = scale and scale.Parent
	if not shell then return end
	local st = stateOf(shell)
	st.token += 1
	stopTweens(st)
	local blur = Lighting:FindFirstChild("PanelBlur")
	stopBlur()
	if not M.Enabled then
		scale.Scale = target
		if blur then blur.Size = BLUR_SIZE end
		return
	end
	scale.Scale = target * OPEN_FROM
	play(st, scale, OPEN, { Scale = target })
	if blur then
		if fadeBlur and blur.Enabled then
			blur.Size = 0
			tweenBlur(blur, BLUR_IN, BLUR_SIZE)
		else
			blur.Size = BLUR_SIZE
		end
	end
end

function M.close(shell, finish, fadeBlur)
	if not shell then finish() return end
	local st = stateOf(shell)
	if not M.Enabled or not shell.Visible then
		st.token += 1
		stopTweens(st)
		finish()
		return
	end
	if st.closing then return end
	st.token += 1
	stopTweens(st)
	st.closing = true
	local mine = st.token
	local scale = shell:FindFirstChildOfClass("UIScale")
	local full = scale and scale.Scale
	if scale then
		play(st, scale, CLOSE, { Scale = full * 0.8 })
	end
	local blur = fadeBlur and Lighting:FindFirstChild("PanelBlur")
	local fade
	if blur and blur.Enabled then
		fade = tweenBlur(blur, CLOSE, 0)
	else
		blur = nil
	end
	task.delay(CLOSE_TIME, function()
		if st.token ~= mine then return end
		stopTweens(st)
		finish()
		if scale and full then scale.Scale = full end
		if blur and blurTween == fade then
			stopBlur()
			blur.Size = BLUR_SIZE
		end
	end)
end

return M
