-- tools/roblox-stubs.lua
-- The slice of the Roblox API the library touches, as real Luau locals.
--
-- This file is not run on its own. tools/compose.lua concatenates it with a
-- built bundle and tools/verify.lua into one chunk, so `game`, `Instance`,
-- `Color3` and friends resolve as upvalues inside the library, exactly as they
-- would in Roblox. That is how the library gets exercised without a renderer.
--
-- Nothing here returns: a `return` in the middle of the combined chunk would
-- end it. The names are simply locals, picked up by the code that follows.

-- task, first: the stubs below schedule with it, and a local is only visible
-- from the point it is declared.
-- Frames nobody drives in a headless run, so spawned work runs immediately and
-- delayed work waits in a queue the checks flush by hand (`task.advance(sec)`).
-- That keeps `task.delay(duration, destroy)` from destroying a toast the moment
-- it is created.
local pending = {}
local pendingId = 0
local now = 0

local task = {}

function task.spawn(callback, ...)
	callback(...)
end

function task.defer(callback, ...)
	callback(...)
end

function task.wait(seconds)
	return seconds or 0
end

function task.delay(seconds, callback, ...)
	pendingId += 1
	pending[pendingId] = {
		At = now + math.max(0, seconds or 0),
		Callback = callback,
		Args = { ... },
	}
end

-- Runs every delayed callback whose time has come, in order.
function task.advance(seconds)
	now += seconds or 0

	local due = {}
	for id, entry in next, pending do
		if entry.At <= now then
			due[#due + 1] = entry
			pending[id] = nil
		end
	end

	table.sort(due, function(a, b)
		return a.At < b.At
	end)

	for index = 1, #due do
		local entry = due[index]
		entry.Callback(table.unpack(entry.Args))
	end
end

-- Warnings are collected rather than printed: anything the library warns about
-- is something that went wrong, so the checks fail on a non-empty list.
local warnings = {}

local function warn(...)
	local message = {}
	for index = 1, select("#", ...) do
		message[index] = tostring(select(index, ...))
	end
	warnings[#warnings + 1] = table.concat(message, " ")
end

local function warningList()
	return warnings
end

local function makeSignal()
	local handlers = {}

	local signal = {}

	function signal:Connect(callback)
		local entry = { Callback = callback, Connected = true }
		handlers[#handlers + 1] = entry
		return {
			Connected = true,
			Disconnect = function(self)
				entry.Connected = false
				self.Connected = false
			end,
		}
	end

	function signal:Once(callback)
		local connection
		connection = self:Connect(function(...)
			connection:Disconnect()
			callback(...)
		end)
		return connection
	end

	function signal:Fire(...)
		-- Snapshot, so a handler may disconnect mid-fire.
		local snapshot = table.clone and table.clone(handlers) or handlers
		for _, entry in ipairs(snapshot) do
			if entry.Connected then
				entry.Callback(...)
			end
		end
	end

	function signal:Wait()
		return nil
	end

	return signal
end

local Color3 = {}
Color3.__index = Color3
Color3.__rbxclass = "Color3"

function Color3.new(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3)
end

function Color3.fromRGB(r, g, b)
	return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

local Vector2 = {}
Vector2.__index = Vector2
Vector2.__rbxclass = "Vector2"

function Vector2.new(x, y)
	return setmetatable({
		X = x or 0,
		Y = y or 0,
		Magnitude = math.sqrt((x or 0) ^ 2 + (y or 0) ^ 2),
	}, Vector2)
end

function Vector2.__add(a, b)
	return Vector2.new(a.X + b.X, a.Y + b.Y)
end

function Vector2.__sub(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y)
end

function Vector2.__mul(a, b)
	if type(b) == "number" then
		return Vector2.new(a.X * b, a.Y * b)
	end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end

function Vector2.__div(a, b)
	if type(b) == "number" then
		return Vector2.new(a.X / b, a.Y / b)
	end
	return Vector2.new(a.X / b.X, a.Y / b.Y)
end

function Vector2.__unm(a)
	return Vector2.new(-a.X, -a.Y)
end

local UDim = {}
UDim.__index = UDim
UDim.__rbxclass = "UDim"

function UDim.new(scale, offset)
	return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDim)
end

function UDim.__add(a, b)
	return UDim.new(a.Scale + b.Scale, a.Offset + b.Offset)
end

function UDim.__sub(a, b)
	return UDim.new(a.Scale - b.Scale, a.Offset - b.Offset)
end

local UDim2 = {}
UDim2.__index = UDim2
UDim2.__rbxclass = "UDim2"

function UDim2.new(xScale, xOffset, yScale, yOffset)
	return setmetatable({ X = UDim.new(xScale, xOffset), Y = UDim.new(yScale, yOffset) }, UDim2)
end

function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end

function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end

function UDim2.__add(a, b)
	return UDim2.new(
		a.X.Scale + b.X.Scale,
		a.X.Offset + b.X.Offset,
		a.Y.Scale + b.Y.Scale,
		a.Y.Offset + b.Y.Offset
	)
end

function UDim2.__sub(a, b)
	return UDim2.new(
		a.X.Scale - b.X.Scale,
		a.X.Offset - b.X.Offset,
		a.Y.Scale - b.Y.Scale,
		a.Y.Offset - b.Y.Offset
	)
end

-- Enums resolve lazily and are cached, so Enum.KeyCode.E is one object.
-- Each bucket is its own table, so the upvalue it captures is the bucket rather
-- than the outer Enum table.
local Enum = {}

setmetatable(Enum, {
	__index = function(target, category)
		local bucket = setmetatable({}, {
			__index = function(self, name)
				local item = { Name = name, Value = 0, EnumType = category }
				rawset(self, name, item)
				return item
			end,
		})
		rawset(target, category, bucket)
		return bucket
	end,
})

local Instance = {}
Instance.__rbxclass = "Instance"

local instanceMethods = {}

function instanceMethods:FindFirstChildOfClass(className)
	for _, child in ipairs(self.children) do
		if child.ClassName == className then
			return child
		end
	end
	return nil
end

function instanceMethods:FindFirstChild(name)
	for _, child in ipairs(self.children) do
		if child.Name == name then
			return child
		end
	end
	return nil
end

function instanceMethods:GetPropertyChangedSignal()
	return makeSignal()
end

function instanceMethods:GetChildren()
	return self.children
end

function instanceMethods:IsA(className)
	return self.ClassName == className
end

-- Attributes: the dropdown tags its options as selected.
function instanceMethods:SetAttribute(name, value)
	local attributes = rawget(self, "attributes")
	if not attributes then
		attributes = {}
		rawset(self, "attributes", attributes)
	end
	attributes[name] = value
end

function instanceMethods:GetAttribute(name)
	local attributes = rawget(self, "attributes")
	if attributes then
		return attributes[name]
	end
	return nil
end

function instanceMethods:GetAttributes()
	return rawget(self, "attributes") or {}
end

function instanceMethods:Destroy()
	if self.Parent then
		local siblings = self.Parent.children
		for index = #siblings, 1, -1 do
			if siblings[index] == self then
				table.remove(siblings, index)
			end
		end
	end
	rawset(self, "Parent", nil)
	rawset(self, "Destroyed", true)
end

-- Every instance is one table with a metatable that intercepts `Parent`, so
-- assigning it registers the child. That is what makes the library's
-- FindFirstChildOfClass("UIGradient") lookups behave like Roblox.
local instanceMeta = {
	__index = function(self, key)
		local value = rawget(self, key)
		if value ~= nil then
			return value
		end
		-- A GuiObject's pixel size follows its Size, so a window built at
		-- Size = UDim2.fromOffset(560, 420) measures 560x420. There is no
		-- layout engine here, so a scale axis has nothing to resolve against
		-- and falls back to a nominal size: that keeps placement code from
		-- bailing out early. Real layout is covered in-game.
		if key == "AbsoluteSize" then
			local size = rawget(self, "Size")
			local x, y = 0, 0
			if type(size) == "table" and type(size.X) == "table" and type(size.Y) == "table" then
				x, y = size.X.Offset or 0, size.Y.Offset or 0
			end
			if x <= 0 then
				x = 120
			end
			if y <= 0 then
				y = 24
			end
			return Vector2.new(x, y)
		end
		return instanceMethods[key]
	end,

	__newindex = function(self, key, value)
		if key == "Parent" then
			local previous = rawget(self, "Parent")
			if previous then
				local siblings = rawget(previous, "children")
				if siblings then
					for index = #siblings, 1, -1 do
						if siblings[index] == self then
							table.remove(siblings, index)
						end
					end
				end
			end

			rawset(self, "Parent", value)

			if value then
				local children = rawget(value, "children")
				if children then
					children[#children + 1] = self
				end
			end
			return
		end

		rawset(self, key, value)
	end,
}

function Instance.new(className)
	local object = {
		ClassName = className,
		Name = className,
		children = {},
		AbsolutePosition = Vector2.new(0, 0),
		Text = "",
		Visible = true,
		TextBounds = Vector2.new(40, 14),
		ViewportSize = Vector2.new(1280, 720),
	}

	-- Signals the library connects to on any instance it creates.
	object.MouseEnter = makeSignal()
	object.MouseLeave = makeSignal()
	object.Activated = makeSignal()
	object.InputBegan = makeSignal()
	object.InputEnded = makeSignal()
	object.Focused = makeSignal()
	object.FocusLost = makeSignal()

	return setmetatable(object, instanceMeta)
end

local services = {}

local game = {
	__rbxclass = "DataModel",
	GetService = function(_, name)
		local service = services[name]
		if not service then
			service = Instance.new(name)
			service.InputBegan = makeSignal()
			service.InputChanged = makeSignal()
			service.InputEnded = makeSignal()
			service.Heartbeat = makeSignal()
			service.RenderStepped = makeSignal()
			service.ViewportSize = Vector2.new(1280, 720)
			service.Create = function(_, _, _, properties)
				-- Tweens complete on the next resumption, since nothing renders.
				local tween = {
					Properties = properties,
					Completed = makeSignal(),
				}
				function tween:Play()
					task.defer(function()
						self.Completed:Fire("Completed")
					end)
					return self
				end
				function tween:Cancel() end
				function tween:Pause() end
				return tween
			end
			services[name] = service
		end
		return service
	end,
	FindService = function(_, name)
		return services[name]
	end,
}

local workspace = {
	__rbxclass = "Workspace",
	CurrentCamera = {
		ViewportSize = Vector2.new(1280, 720),
		GetPropertyChangedSignal = function()
			return makeSignal()
		end,
	},
}

-- Frames nobody drives in a headless run, so the checks pump the frame signal
-- by hand. Each tick runs the library's clock, which drives the snow, stars,
-- aurora, lights, stripes, shimmer, glow and every spring.
local function tick(seconds)
	local runService = services.RunService
	if not runService then
		runService = game.GetService(game, "RunService")
	end
	runService.RenderStepped:Fire(seconds or 1 / 60)
end

local function tickCount(count, seconds)
	for _ = 1, count or 1 do
		tick(seconds or 1 / 60)
	end
end

-- The library calls Font.fromName / Font.fromEnum as globals. This local is
-- named so it can never be confused with Enum.Font, which the library also
-- reads (`Enum.Font.GothamBold`).
local FFont = {
	fromName = function(family, weight)
		return { Family = family, Weight = weight, __rbxclass = "Font" }
	end,
	fromEnum = function(value)
		return { Family = value, __rbxclass = "Font" }
	end,
}

-- Exposed to the runtime under the name the library expects.
local Font = FFont

local FontWeight = {
	Thin = "Thin",
	Light = "Light",
	Regular = "Regular",
	Medium = "Medium",
	SemiBold = "SemiBold",
	Bold = "Bold",
	Heavy = "Heavy",
}

local FontStyle = { Normal = "Normal", Italic = "Italic" }

-- These are datatypes with constructors, so the library calls
-- ColorSequence.new(...) / TweenInfo.new(...): they must be tables, not
-- functions.
local ColorSequence = {}
function ColorSequence.new(...)
	return { Stops = { ... }, __rbxclass = "ColorSequence" }
end

local NumberSequence = {}
function NumberSequence.new(...)
	return { Stops = { ... }, __rbxclass = "NumberSequence" }
end

local ColorSequenceKeypoint = {}
function ColorSequenceKeypoint.new(time, value)
	return { Time = time, Value = value }
end

local NumberSequenceKeypoint = {}
function NumberSequenceKeypoint.new(time, value)
	return { Time = time, Value = value }
end

local TweenInfo = {}
function TweenInfo.new(duration, style, direction)
	return {
		Time = duration,
		Style = style,
		Direction = direction,
		__rbxclass = "TweenInfo",
	}
end

-- typeof, narrowed for the stub types. Being a local, this shadows the builtin
-- for every function the bundle defines below it.
local rawTypeof = typeof

local function typeof(value)
	if type(value) == "table" then
		local class = value.__rbxclass
		if class then
			return class
		end
		if value.EnumType then
			return "EnumItem"
		end
		if value.ClassName then
			return "Instance"
		end
	end
	return rawTypeof(value)
end
