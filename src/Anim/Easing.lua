-- Anim/Easing.lua
-- Easing curves for the flourishes that cannot go through TweenService
-- (snow sway, aurora drift, light pulses, panel reveals).

local Easing = {}

local function clamp01(t)
	if t < 0 then
		return 0
	elseif t > 1 then
		return 1
	end
	return t
end

Easing.clamp01 = clamp01

function Easing.linear(t)
	return t
end

function Easing.quadIn(t)
	return t * t
end

function Easing.quadOut(t)
	return 1 - (1 - t) ^ 2
end

function Easing.quadInOut(t)
	if t < 0.5 then
		return 2 * t * t
	end
	return 1 - (-2 * t + 2) ^ 2 / 2
end

function Easing.cubicIn(t)
	return t ^ 3
end

function Easing.cubicOut(t)
	return 1 - (1 - t) ^ 3
end

function Easing.cubicInOut(t)
	if t < 0.5 then
		return 4 * t * t * t
	end
	return 1 - (-2 * t + 2) ^ 3 / 2
end

function Easing.quartOut(t)
	return 1 - (1 - t) ^ 4
end

function Easing.quintOut(t)
	return 1 - (1 - t) ^ 5
end

function Easing.expoOut(t)
	if t >= 1 then
		return 1
	end
	if t <= 0 then
		return 0
	end
	return 1 - 2 ^ (-10 * t)
end

function Easing.sineIn(t)
	return 1 - math.cos(t * math.pi / 2)
end

function Easing.sineOut(t)
	return math.sin(t * math.pi / 2)
end

function Easing.sineInOut(t)
	return -(math.cos(math.pi * t) - 1) / 2
end

function Easing.circOut(t)
	return math.sqrt(math.max(0, 1 - (t - 1) ^ 2))
end

function Easing.backIn(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return c3 * t * t * t - c1 * t * t
end

function Easing.backOut(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

function Easing.elasticOut(t)
	if t == 0 or t == 1 then
		return t
	end
	return 2 ^ (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) + 1
end

function Easing.bounceOut(t)
	if t < 1 / 2.75 then
		return 7.5625 * t * t
	elseif t < 2 / 2.75 then
		t -= 1.5 / 2.75
		return 7.5625 * t * t + 0.75
	elseif t < 2.5 / 2.75 then
		t -= 2.25 / 2.75
		return 7.5625 * t * t + 0.9375
	end
	t -= 2.625 / 2.75
	return 7.5625 * t * t + 0.984375
end

-- Looks up an easing by name with a safe fallback.
function Easing.get(name)
	local fn = Easing[name]
	if type(fn) == "function" then
		return fn
	end
	return Easing.linear
end

-- Applies an easing by name, clamping t into [0, 1].
function Easing.apply(name, t)
	return Easing.get(name)(clamp01(t))
end

-- A smooth 0..1..0 pulse with no seams, for idle breathing animations.
function Easing.pulse(time, speed, phase)
	return 0.5 + 0.5 * math.sin(time * (speed or 1) + (phase or 0))
end

return Easing
