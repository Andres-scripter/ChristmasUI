-- Core/Maid.lua
-- Cleanup helper: tracks connections, widgets and anything else with a
-- Destroy()/Disconnect() method, and tears all of it down together.

local Maid = {}
Maid.__index = Maid

local function cleanup(task)
	if type(task) == "function" then
		pcall(task)
	elseif typeof(task) == "Instance" then
		pcall(function()
			task:Destroy()
		end)
	elseif type(task) == "RBXScriptConnection" then
		pcall(function()
			task:Disconnect()
		end)
	elseif type(task) == "table" then
		local destroy = task.Destroy
		if type(destroy) == "function" then
			pcall(destroy, task)
			return
		end
		local disconnect = task.Disconnect
		if type(disconnect) == "function" then
			pcall(disconnect, task)
		end
	end
end

function Maid.new()
	return setmetatable({ _tasks = {}, _destroyed = false }, Maid)
end

function Maid:add(task, key)
	if task == nil then
		return task
	end
	if self._destroyed then
		cleanup(task)
		return task
	end

	if key ~= nil then
		-- Replacing a keyed task cleans the previous one up immediately.
		local previous = self._tasks[key]
		if previous ~= nil and previous ~= task then
			cleanup(previous)
		end
		self._tasks[key] = task
		return task
	end

	self._tasks[#self._tasks + 1] = task
	return task
end

function Maid:remove(task)
	if task == nil then
		return task
	end
	for key, value in pairs(self._tasks) do
		if value == task then
			self._tasks[key] = nil
			break
		end
	end
	return task
end

function Maid:clean()
	local tasks = self._tasks
	self._tasks = {}
	for key in next, tasks do
		if type(key) == "number" then
			cleanup(tasks[key])
		end
	end
	for key, task in next, tasks do
		if type(key) ~= "number" then
			cleanup(task)
		end
	end
end

function Maid:destroy()
	if self._destroyed then
		return
	end
	self:clean()
	self._destroyed = true
end

return Maid
