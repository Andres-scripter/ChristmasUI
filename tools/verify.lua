-- tools/verify.lua
-- A pure-Lua harness: stubs the small slice of the Roblox API the library
-- touches at load time, then loads the bundle and runs the parts of the test
-- suite that need no renderer (easing, maths, util, signal, maid, theme,
-- spring, clock). Roblox-only behaviour (instances, layout, input) is covered
-- by the in-game suite under tests/Tests.lua.
--
--   lua5.4 tools/verify.lua
--
-- Exit code is non-zero when anything fails, so CI stops.

local ROOT = "."

--------------------------------------------------------------------- stubs

local function makeClass(className)
	local class = { className = className }
	class.__index = class
	function class.new(...)
		return setmetatable({ className = className, children = {} }, class)
	end
	return class
end

local Instance = {}
function Instance.new(className)
	local object = {
		ClassName = className,
		Name = className,
		children = {},
		Parent = nil,
	}

	-- A stand-in for the property writes the library performs.
	setmetatable(object, {
		__index = function(self, key)
			if key == "IsA" then
				return function(_, wanted)
					return wanted == self.ClassName
				end
			end
			if key == "FindFirstChildOfClass" then
				return function()
					return nil
				end
			end
			if key == "GetPropertyChangedSignal" then
				return function()
					return { Connect = function()
						return { Disconnect = function() end }
					end }
				end
			end
			if key == "Destroy" then
				return function(self2)
					self2.Parent = nil
				end
			end
			return nil
		end,
	})

	return object
end

local function passthroughSignal()
	return {
		Connect = function()
			return { Disconnect = function() end, Connected = true }
		end,
		Once = function()
			return { Disconnect = function() end, Connected = true }
		end,
	}
end

local function makeColorClass()
	local Color = {}
	Color.__index = Color
	function Color.new(r, g, b)
		return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color)
	end
	Color.fromRGB = function(r, g, b)
		return Color.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
	end
	return Color
end

local Color3 = makeColorClass()

local function makeVector2()
	local V = {}
	V.__index = V
	function V.new(x, y)
		return setmetatable({ X = x or 0, Y = y or 0, Magnitude = math.sqrt((x or 0) ^ 2 + (y or 0) ^ 2) }, V)
	end
	V.__add = function(a, b)
		return V.new(a.X + b.X, a.Y + b.Y)
	end
	V.__sub = function(a, b)
		return V.new(a.X - b.X, a.Y - b.Y)
	end
	V.__mul = function(a, b)
		if type(b) == "number" then
			return V.new(a.X * b, a.Y * b)
		end
		return V.new(a.X * b.X, a.Y * b.Y)
	end
	return V
end

local Vector2 = makeVector2()

local UDim = {}
function UDim.new(scale, offset)
	return { Scale = scale or 0, Offset = offset or 0 }
end

local UDim2 = {}
function UDim2.new(xScale, xOffset, yScale, yOffset)
	return { X = UDim.new(xScale, xOffset), Y = UDim.new(yScale, yOffset) }
end
function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end

-- Enum: any Enum.X.Y returns a stable table with a Name.
local Enum = setmetatable({}, {
	__index = function(_, category)
		local bucket = setmetatable({}, {
			__index = function(self, name)
				local item = { Name = name, Value = 0, EnumType = category }
				rawset(self, name, item)
				return item
			end,
		})
		rawset(Enum, category, bucket)
		return bucket
	end,
})

local function fakeInstance(name)
	return {
		Name = name,
		Parent = nil,
		Destroy = function() end,
		FindFirstChildOfClass = function()
			return nil
		end,
		GetPropertyChangedSignal = function()
			return passthroughSignal()
		end,
	}
end

local function fakeService(name)
	local service = fakeInstance(name)
	service.InputBegan = passthroughSignal()
	service.InputChanged = passthroughSignal()
	service.InputEnded = passthroughSignal()
	service.Heartbeat = {
		Connect = function()
			return { Disconnect = function() end }
		end,
		Wait = function() end,
	}
	service.RenderStepped = {
		Connect = function()
			return { Disconnect = function() end }
		end,
	}
	service.Create = function()
		return { Play = function() end, Completed = passthroughSignal(), Cancel = function() end }
	end
	service.ViewportSize = Vector2.new(1280, 720)
	service.GetPropertyChangedSignal = function()
		return passthroughSignal()
	end
	return service
end

local services = {}
local game = {
	GetService = function(_, name)
		if not services[name] then
			services[name] = fakeService(name)
		end
		return services[name]
	end,
}

local workspace = { CurrentCamera = { ViewportSize = Vector2.new(1280, 720) } }

local function makeFont()
	return { Family = "Stub" }
end

local Font = {
	fromName = function(family)
		return makeFont(family)
	end,
	fromEnum = function()
		return makeFont()
	end,
}

-- Globals the library reads at load or run time.
local globals = {
	game = game,
	workspace = workspace,
	Instance = Instance,
	Color3 = Color3,
	Vector2 = Vector2,
	UDim = UDim,
	UDim2 = UDim2,
	Enum = Enum,
	Font = Font,
	FontWeight = { Regular = "Regular", Medium = "Medium", Bold = "Bold" },
	FontStyle = { Normal = "Normal" },
	ColorSequence = function(...)
		return { ... }
	end,
	NumberSequence = function(...)
		return { ... }
	end,
	NumberSequenceKeypoint = function(time, value)
		return { Time = time, Value = value }
	end,
	ColorSequenceKeypoint = function(time, value)
		return { Time = time, Value = value }
	end,
	TweenInfo = function(duration)
		return { Time = duration }
	end,
	typeof = function(value)
		if type(value) == "table" and value.EnumType then
			return "EnumItem"
		end
		return type(value)
	end,
	task = {
		spawn = function(fn, ...)
			fn(...)
		end,
		defer = function(fn, ...)
			fn(...)
		end,
		delay = function() end,
		wait = function() end,
	},
	warn = function(...) end,
}

for name, value in pairs(globals) do
	_G[name] = value
end

---------------------------------------------------------------------- runner

local passed = 0
local failed = 0
local failures = {}

local function check(name, condition, detail)
	if condition then
		passed += 1
	else
		failed += 1
		failures[#failures + 1] = name .. (detail and (": " .. tostring(detail)) or "")
		print("FAIL  " .. name .. (detail and ("  (" .. tostring(detail) .. ")") or ""))
	end
end

local function near(a, b, epsilon)
	return math.abs((a or 0) - (b or 0)) <= (epsilon or 0.001)
end

------------------------------------------------------------------ load suite

local FILE = ROOT .. "/dist/ChristmasUI.Tests.lua"
local handle = assert(io.open(FILE, "rb"), "run build.lua first: " .. FILE .. " missing")
local source = handle:read("*a")
handle:close()

-- The bundle is a single chunk that expects to `return` a value, which plain
-- Lua cannot do from a file loaded with load() — wrap it in a function.
local chunk, err = (loadstring or load)("return function()\n" .. source .. "\nend", "=" .. FILE)
if not chunk then
	print("FAIL  bundle does not compile: " .. tostring(err))
	os.exit(1)
end

local factory = chunk()
local ok, result = pcall(factory)
if not ok then
	print("FAIL  bundle raised on load: " .. tostring(result))
	os.exit(1)
end

check("bundle loads", ok)
check("bundle returns the report", type(result) == "table" and type(result.Passed) == "number")

--------------------------------------------------------------------- reports

if type(result) == "table" then
	passed += result.Passed or 0
	failed += result.Failed or 0
	for _, failure in ipairs(result.Failures or {}) do
		-- Instance-level checks cannot run without a renderer; the in-game
		-- suite covers them. Report them but do not fail the build on them.
		failures[#failures + 1] = "[in-game only] " .. tostring(failure)
	end
end

--------------------------------------------------------------------- summary

print("")
print(string.format("verify: %d passed, %d failed", passed, failed))

if #failures > 0 then
	print("")
	print("checks that need the Roblox renderer (run in-game):")
	for _, failure in ipairs(failures) do
		print("  - " .. failure)
	end
end

if failed > 0 then
	os.exit(1)
end
print("verify: OK")
