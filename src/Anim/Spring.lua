-- Anim/Spring.lua
-- Critically damped spring for silky motion: window dragging, toggle knobs and
-- anything else that should glide instead of snapping.
--
-- The spring sleeps once it has settled (no tick, no math) and wakes the
-- moment a new target arrives, so a resting UI is free.

local Clock = require("Core/Clock")

local Spring = {}
Spring.__index = Spring

local MAX_STEP = 1 / 120
local REST_EPSILON = 0.0015
local REST_SPEED = 0.06

local function magnitude(vector)
	if type(vector) == "number" then
		return math.abs(vector)
	end
	return vector.Magnitude
end

local function zeroLike(value)
	if type(value) == "number" then
		return 0
	end
	return value * 0
end

function Spring.new(initial, options)
	options = options or {}
	local value = initial or 0

	local self = setmetatable({
		Value = value,
		Velocity = zeroLike(value),
		Target = value,
		Stiffness = options.Stiffness or 220,
		Damping = options.Damping or 26,
		Mass = options.Mass or 1,
		OnUpdate = options.OnUpdate,
		Asleep = false,
	}, Spring)

	self._tick = nil

	return self
end

function Spring:_wake()
	if self._tick then
		return
	end
	self.Asleep = false
	self._tick = Clock.onTick(function(deltaTime)
		self:Step(deltaTime)
	end)
end

function Spring:_sleep()
	if self._tick then
		self._tick()
		self._tick = nil
	end
	self.Asleep = true
end

function Spring:SetTarget(target, snap)
	self.Target = target

	if snap then
		self.Value = target
		self.Velocity = zeroLike(target)
		self:_publish()
		self:_sleep()
		return
	end

	self:_wake()
end

-- Jumps to a value without animating.
function Spring:SetValue(value)
	self.Value = value
	self.Target = value
	self.Velocity = zeroLike(value)
	self:_publish()
end

function Spring:AddVelocity(impulse)
	self.Velocity += impulse
	self:_wake()
end

function Spring:IsSettled()
	return magnitude(self.Target - self.Value) <= REST_EPSILON
		and magnitude(self.Velocity) <= REST_SPEED
end

-- Semi-implicit Euler with sub-stepping so fast frames stay stable.
-- A sleeping spring is at rest: stepping it again is a no-op, so a stray
-- tick cannot wake it up or repaint anything.
function Spring:Step(deltaTime)
	if self.Asleep then
		return
	end

	local stiffness, damping, mass = self.Stiffness, self.Damping, self.Mass
	local steps = math.max(1, math.ceil(deltaTime / MAX_STEP))
	local step = deltaTime / steps

	for _ = 1, steps do
		local force = (self.Target - self.Value) * stiffness - self.Velocity * damping
		self.Velocity += force / mass * step
		self.Value += self.Velocity * step
	end

	if self:IsSettled() then
		self.Value = self.Target
		self.Velocity = zeroLike(self.Target)
		self:_publish()
		self:_sleep()
		return
	end

	self:_publish()
end

function Spring:_publish()
	if self.OnUpdate then
		local ok, err = pcall(self.OnUpdate, self.Value, self.Velocity)
		if not ok then
			warn("[ChristmasUI] spring update error: " .. tostring(err))
		end
	end
end

function Spring:Destroy()
	self:_sleep()
	self.OnUpdate = nil
end

return Spring
