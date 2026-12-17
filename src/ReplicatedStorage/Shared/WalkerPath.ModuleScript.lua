local Path = {}

function Path.build(seed, rarity, length, cfg)
	local b = cfg.Behaviour[rarity] or cfg.Behaviour[1]
	local rng = Random.new(seed)
	local segs = {}
	local t, d = 0, 0
	while d < length do
		local roll = rng:NextNumber()
		local seg
		if d > 12 and d < length - 12 and roll < b.pause then
			local dur = rng:NextNumber(0.8, 1.6)
			seg = { t, t + dur, d, d, "pause", 0 }
		elseif roll < b.pause + b.hop then
			local dur = rng:NextNumber(0.45, 0.7)
			local spin = rng:NextNumber() < (b.spin or 0)
			seg = { t, t + dur, d, d + b.speed * dur * 1.15, spin and "spin" or "hop", b.hopH * rng:NextNumber(0.8, 1.2) }
		elseif roll < b.pause + b.hop + b.sprint then
			local dur = rng:NextNumber(0.8, 1.4)
			seg = { t, t + dur, d, d + b.speed * 2 * dur, "sprint", 0 }
		else
			local dur = rng:NextNumber(0.6, 1.2)
			seg = { t, t + dur, d, d + b.speed * dur, "walk", 0 }
		end
		if seg[4] > length then
			local k = (length - seg[3]) / math.max(seg[4] - seg[3], 1e-3)
			seg[2] = seg[1] + (seg[2] - seg[1]) * k
			seg[4] = length
		end
		segs[#segs + 1] = seg
		t, d = seg[2], seg[4]
	end
	return {
		segs = segs,
		duration = t,
		length = length,
		zig = b.zig or 0,
		zigFreq = rng:NextNumber(0.25, 0.45),
		zigFreq2 = rng:NextNumber(0.6, 0.95),
		phase = rng:NextNumber(0, math.pi * 2),
		phase2 = rng:NextNumber(0, math.pi * 2),
		offset = rng:NextNumber(-(cfg.LaneSpread or 0), cfg.LaneSpread or 0),
	}
end

function Path.sample(plan, t)
	local segs = plan.segs
	if t <= 0 then return 0, 0, 0, 0, "wait" end
	if t >= plan.duration then return plan.length, 0, 0, 0, "done" end
	local lo, hi = 1, #segs
	while lo < hi do
		local mid = (lo + hi) // 2
		if segs[mid][2] < t then lo = mid + 1 else hi = mid end
	end
	local s = segs[lo]
	local a = math.clamp((t - s[1]) / math.max(s[2] - s[1], 1e-3), 0, 1)
	local d = s[3] + (s[4] - s[3]) * a
	local kind = s[5]
	local y, yaw = 0, 0
	if kind == "hop" or kind == "spin" then
		y = 4 * s[6] * a * (1 - a)
		if kind == "spin" then yaw = a * math.pi * 2 end
	elseif kind == "walk" then
		y = 0.25 * math.abs(math.sin(t * 9))
	elseif kind == "sprint" then
		y = 0.4 * math.abs(math.sin(t * 15))
	end
	local env = math.sin(math.pi * math.clamp(d / plan.length, 0, 1))
	local wave = 0.7 * math.sin(t * plan.zigFreq * math.pi * 2 + plan.phase)
		+ 0.3 * math.sin(t * (plan.zigFreq2 or 0.8) * math.pi * 2 + (plan.phase2 or 0))
	local side = plan.zig * env * wave + (plan.offset or 0)
	return d, y, side, yaw, kind
end

function Path.route(dir, z0, z1, cfg)
	local width = cfg.X_RIGHT - cfg.X_LEFT
	local lane = math.min(cfg.Lane or 46, width / 2 - 1)
	local mid = width - 2 * lane
	local dz = z1 - z0
	local diag = math.sqrt(mid * mid + dz * dz)
	return {
		x0 = dir > 0 and cfg.X_LEFT or cfg.X_RIGHT, dir = dir, z0 = z0, z1 = z1,
		lane = lane, mid = mid, diag = diag, length = 2 * lane + diag,
	}
end

function Path.at(r, d)
	local u, z, hx, hz
	if d <= r.lane then
		u, z, hx, hz = d, r.z0, 1, 0
	elseif d >= r.lane + r.diag then
		u, z, hx, hz = r.lane + r.mid + (d - r.lane - r.diag), r.z1, 1, 0
	else
		local f = (d - r.lane) / r.diag
		u = r.lane + r.mid * f
		z = r.z0 + (r.z1 - r.z0) * f
		hx, hz = r.mid / r.diag, (r.z1 - r.z0) / r.diag
	end
	return r.x0 + r.dir * u, z, Vector3.new(r.dir * hx, 0, hz)
end

return Path
