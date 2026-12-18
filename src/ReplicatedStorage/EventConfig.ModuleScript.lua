-- Weekend events: every Saturday and Sunday (UTC) the whole game gets a x2 boost, alternating week by week
-- between x2 Money and x2 Training. Server: GlobalBoostService.value multiplies it in; client: EventClient
-- shows the badge with the time left. Set Enabled = false to turn it off.
local E = {}

E.Enabled = true
E.Mult = 2
E.Rotation = {
	{ kind = "money", name = "x2 MONEY WEEKEND" },
	{ kind = "speed", name = "x2 TRAINING WEEKEND" },
}

-- the event running at time t (os.time, UTC), or nil: { kind, mult, name, ends }
function E.current(t)
	if not E.Enabled then return nil end
	t = t or os.time()
	local d = os.date("!*t", t)
	-- wday: 1 = Sunday, 7 = Saturday
	if d.wday ~= 7 and d.wday ~= 1 then return nil end
	local dayStart = t - (d.hour * 3600 + d.min * 60 + d.sec)
	local ends = dayStart + (d.wday == 7 and 2 or 1) * 86400 -- Monday 00:00 UTC
	local week = math.floor((ends - 1) / 604800)
	local pick = E.Rotation[week % #E.Rotation + 1]
	return { kind = pick.kind, mult = E.Mult, name = pick.name, ends = ends }
end

function E.mult(kind, t)
	local ev = E.current(t)
	return (ev and ev.kind == kind) and ev.mult or 1
end

return E
