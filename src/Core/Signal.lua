-- Core/Signal.lua
-- Minimal, dependency-free signals used by the theme and widgets.

local Signal = {}
Signal.__index = Signal

local connectionMethods = {}
connectionMethods.__index = connectionMethods

function connectionMethods:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local signal = self._signal
	if signal then
		signal._connections[self._id] = nil
	end
end

local function newConnection(signal, id, callback)
	return setmetatable({
		Connected = true,
		_id = id,
		_signal = signal,
		_callback = callback,
	}, connectionMethods)
end

function Signal.new()
	return setmetatable({ _connections = {}, _nextId = 0 }, Signal)
end

function Signal:Connect(callback)
	assert(type(callback) == "function", "Signal:Connect expects a function")

	self._nextId += 1
	local id = self._nextId
	local connection = newConnection(self, id, callback)
	self._connections[id] = connection
	return connection
end

-- Fires once, then disconnects itself.
function Signal:Once(callback)
	assert(type(callback) == "function", "Signal:Once expects a function")

	local connection
	connection = self:Connect(function(...)
		if connection then
			connection:Disconnect()
		end
		callback(...)
	end)
	return connection
end

-- Yields until the signal fires; returns the fired arguments.
function Signal:Wait()
	local thread = coroutine.running()
	local connection = self:Once(function(...)
		task.spawn(thread, ...)
	end)
	return function()
		connection:Disconnect()
	end
end

function Signal:Fire(...)
	-- Snapshot first so a handler may connect/disconnect safely mid-fire.
	local snapshot = {}
	for _, connection in next, self._connections do
		snapshot[#snapshot + 1] = connection
	end

	for index = 1, #snapshot do
		local connection = snapshot[index]
		if connection.Connected then
			local ok, err = pcall(connection._callback, ...)
			if not ok then
				warn("[ChristmasUI] signal handler error: " .. tostring(err))
			end
		end
	end
end

function Signal:DisconnectAll()
	for id, connection in next, self._connections do
		connection.Connected = false
		self._connections[id] = nil
	end
end

function Signal:IsEmpty()
	return next(self._connections) == nil
end

function Signal:Destroy()
	self:DisconnectAll()
	self._connections = {}
end

return Signal
