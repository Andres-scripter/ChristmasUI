-- Core/Clock.lua
-- One heartbeat for the whole library: every animated part (snow, aurora,
-- shimmer, springs, candy stripes) registers a tick here instead of opening its
-- own RenderStepped/Heartbeat connection.
--
-- Two things matter for smoothness:
--   * RenderStepped when it is available (client), so motion is committed with
--     the frame instead of after it (Heartbeat) and never tears.
--   * The connection closes when nothing is animating, so an idle UI costs
--     exactly zero per frame.

local RunService = game:GetService("RunService")

local Clock = {}

local WARN_AFTER = 3

local entries = {}
local order = {}
local nextId = 0
local live = 0
local dirty = false
local connection = nil
local elapsed = 0

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

local function start()
	if connection then
		return
	end
	local ok, conn = pcall(function()
		return RunService.RenderStepped:Connect(function(deltaTime)
			Clock._step(deltaTime)
		end)
	end)
	if ok and conn then
		connection = conn
		return
	end
	connection = RunService.Heartbeat:Connect(function(deltaTime)
		Clock._step(deltaTime)
	end)
end

local function remove(id)
	if entries[id] == nil then
		return
	end
	entries[id] = nil
	live -= 1
	dirty = true
	if live <= 0 then
		live = 0
		stop()
	end
end

-- Rebuilt only when tasks come or go, so a steady frame does no bookkeeping.
local function rebuild()
	order = {}
	for id = 1, nextId do
		local entry = entries[id]
		if entry then
			order[#order + 1] = entry
		end
	end
	dirty = false
end

function Clock._step(deltaTime)
	-- A pathological frame (tab restored after minutes) must not teleport the
	-- snow across the screen, so cap the step.
	if deltaTime < 0 then
		deltaTime = 0
	elseif deltaTime > 1 / 15 then
		deltaTime = 1 / 15
	end

	elapsed += deltaTime

	if dirty then
		rebuild()
	end

	local snapshot = order
	for index = 1, #snapshot do
		local entry = snapshot[index]

		if entries[entry.Id] then
			local ok, err = pcall(entry.Callback, deltaTime, elapsed)
			if not ok then
				entry.Errors += 1
				if entry.Errors >= WARN_AFTER then
					remove(entry.Id)
					warn("[ChristmasUI] animation disabled after repeated errors: " .. tostring(err))
				end
			else
				entry.Errors = 0
			end
		end
	end
end

-- Registers a callback(deltaTime, elapsed) run every frame.
-- Returns a disconnect function that is safe to call more than once.
function Clock.onTick(callback)
	assert(type(callback) == "function", "Clock.onTick expects a function")

	nextId += 1
	local id = nextId
	entries[id] = { Id = id, Callback = callback, Errors = 0 }
	live += 1
	dirty = true

	start()

	return function()
		remove(id)
	end
end

-- Registers a callback that runs for a fixed number of frames, then stops.
function Clock.every(callback, frames)
	local remaining = frames or 1
	local connection = nil
	connection = Clock.onTick(function(deltaTime, elapsed)
		remaining -= 1
		callback(deltaTime, elapsed)
		if remaining <= 0 and connection then
			connection()
			connection = nil
		end
	end)
	return connection
end

-- Seconds of animation time since the clock was first used.
function Clock.elapsed()
	return elapsed
end

-- Number of live tasks, handy when profiling.
function Clock.count()
	return live
end

function Clock.isRunning()
	return connection ~= nil
end

return Clock
