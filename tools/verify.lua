-- tools/verify.lua
-- A runtime harness: stubs the slice of the Roblox API the library touches,
-- loads a built bundle, and drives the parts that need no renderer (easing,
-- maths, util, signal, maid, theme, spring, clock) with real assertions.
--
--   luau tools/verify.lua
--
-- Roblox-only behaviour (instances, automatic layout, input) is covered by the
-- in-game suite in tests/Tests.lua; this script catches the logic bugs that
-- would otherwise only appear when a user runs the script.
--
-- Exit code is non-zero when anything fails, so CI stops.

local ROOT = "."

local passed = 0
local failed = 0
local failures = {}

local function check(name, condition, detail)
	if condition then
		passed += 1
	else
		failed += 1
		failures[#failures + 1] = name .. (detail and (": " .. tostring(detail)) or "")
	end
end

local function near(a, b, epsilon)
	return math.abs((a or 0) - (b or 0)) <= (epsilon or 0.001)
end

--------------------------------------------------------------------- stubs

-- A signal-shaped object: Connect/Once return something with Disconnect.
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
		for _, entry in ipairs(handlers) do
			if entry.Connected then
				entry.Callback(...)
			end
		end
	end

	return signal
end

local function makeColor()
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

local Color3 = makeColor()

local Vector2 = {}
Vector2.__index = Vector2

function Vector2.new(x, y)
	return setmetatable({
		X = x or 0,
		Y = y or 0,
		Magnitude = math.sqrt((x or 0) ^ 2 + (y or 0) ^ 2),
	}, Vector2)
end

Vector2.__add = function(a, b)
	return Vector2.new(a.X + b.X, a.Y + b.Y)
end
Vector2.__sub = function(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y)
end
Vector2.__mul = function(a, b)
	if type(b) == "number" then
		return Vector2.new(a.X * b, a.Y * b)
	end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end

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

local Instance = {}
function Instance.new(className)
	local object = {
		ClassName = className,
		Name = className,
		Parent = nil,
		children = {},
		AbsolutePosition = Vector2.new(0, 0),
		AbsoluteSize = Vector2.new(100, 20),
		Text = "",
	}

	-- Signals the library connects to on a freshly created instance.
	object.MouseEnter = makeSignal()
	object.MouseLeave = makeSignal()
	object.Activated = makeSignal()
	object.InputBegan = makeSignal()
	object.InputEnded = makeSignal()
	object.Focused = makeSignal()
	object.FocusLost = makeSignal()

	-- The stub's own children are kept on `children`, not as real instances, so
	-- a lookup for a child class (a UIStroke, a UIGradient) must be explicit.
	function object.FindFirstChildOfClass(_, className)
		for _, child in ipairs(object.children) do
			if child.ClassName == className then
				return child
			end
		end
		return nil
	end

	function object.FindFirstChild()
		return nil
	end

	function object.GetPropertyChangedSignal()
		return makeSignal()
	end

	function object.Destroy(self)
		self.Parent = nil
	end

	return object
end

local function fakeService(name)
	local service = Instance.new(name)
	service.InputBegan = makeSignal()
	service.InputChanged = makeSignal()
	service.InputEnded = makeSignal()
	service.Heartbeat = makeSignal()
	service.RenderStepped = makeSignal()
	service.ViewportSize = Vector2.new(1280, 720)
	service.Create = function(_, _, _, properties)
		return {
			Properties = properties,
			Play = function() end,
			Cancel = function() end,
			Completed = makeSignal(),
		}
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

local Font = {
	fromName = function(family)
		return { Family = family }
	end,
	fromEnum = function(value)
		return { Family = value }
	end,
}

_G.game = game
_G.workspace = workspace
_G.Instance = Instance
_G.Color3 = Color3
_G.Vector2 = Vector2
_G.UDim = UDim
_G.UDim2 = UDim2
_G.Enum = Enum
_G.Font = Font
_G.FontWeight = { Regular = "Regular", Medium = "Medium", Bold = "Bold" }
_G.FontStyle = { Normal = "Normal" }
_G.ColorSequence = function(...)
	return { ... }
end
_G.NumberSequence = function(...)
	return { ... }
end
_G.NumberSequenceKeypoint = function(time, value)
	return { Time = time, Value = value }
end
_G.ColorSequenceKeypoint = function(time, value)
	return { Time = time, Value = value }
end
_G.TweenInfo = function(duration)
	return { Time = duration }
end
_G.warn = function() end
_G.task = {
	spawn = function(fn, ...)
		fn(...)
	end,
	defer = function(fn, ...)
		fn(...)
	end,
	delay = function() end,
	wait = function() end,
}

-- typeof is Luau's; emulate what the library relies on.
local rawTypeOf = _G.typeof
_G.typeof = function(value)
	if rawTypeOf then
		local ok, result = pcall(rawTypeOf, value)
		if ok and result then
			return result
		end
	end
	if type(value) == "table" and value.EnumType then
		return "EnumItem"
	end
	if type(value) == "table" and value.ClassName then
		return "Instance"
	end
	return type(value)
end

------------------------------------------------------------------ modules

-- Load the library bundle, which returns the UI module table.
local function loadBundle(path)
	local handle = assert(io.open(path, "rb"), "run build.lua first: " .. path .. " is missing")
	local source = handle:read("*a")
	handle:close()

	local chunk, err = loadstring(source, "=" .. path)
	if not chunk then
		error("bundle does not compile: " .. tostring(err))
	end
	return chunk()
end

local UI = loadBundle(ROOT .. "/dist/ChristmasUI.Library.lua")
check("library bundle returns UI", type(UI) == "table" and type(UI.new) == "function")

-- Modules are reachable through the public API; grab internals the same way the
-- tests do by reading them off the returned library instance.
local library
local ok, err = pcall(function()
	library = UI.new({ Theme = "candy", SnowDensity = 6, StarCount = 4 })
end)
check("UI.new builds", ok and library ~= nil, err)

if library then
	check("theme is set", library.Theme.Preset == "candy")
	check("snow pool sized", library.Snow ~= nil and #library.Snow.Flakes == 6)
	check("star count", library.Stars ~= nil and #library.Stars.Stars == 4)
	check("aurora veils", library.Aurora ~= nil and #library.Aurora.Veils == 3)

	-- Theme switching
	local themeOk = pcall(function()
		library:SetTheme("northpole")
		library:SetTheme("eggnog")
		library:SetTheme("cocoa")
		library:SetTheme("aurora")
		library:SetTheme("candy")
	end)
	check("theme switching works", themeOk)
	check("theme cycled back", library.Theme.Preset == "candy")

	-- Window: build, tabs, widgets, teardown.
	local window
	local windowOk, windowErr = pcall(function()
		window = library:Window({ Title = "Verify", Size = Vector2.new(560, 420) })
	end)
	check("window builds", windowOk and window ~= nil, windowErr)

	if window then
		local page = window:Tab("Main")
		check("tab builds", page ~= nil and window.ActiveTab == page)
		check("tab button is parented", page.TabButton ~= nil and page.TabButton.Parent == window.TabStrip)

		local clicked = 0
		local button = page:Button({
			Name = "Click",
			Callback = function()
				clicked += 1
			end,
		})
		check("button is parented into the page", button.Frame.Parent == page.Content.Frame)
		button:Click()
		check("button fires once", clicked == 1)

		local toggled = 0
		local toggle = page:Toggle({
			Name = "Toggle",
			State = false,
			Callback = function(self)
				check("toggle passes itself", self == toggle)
				toggled += 1
			end,
		})
		toggle:Toggle()
		check("toggle flips", toggle:GetValue() == true and toggled == 1)

		local sliderValue
		local slider = page:Slider({ Name = "Slider", Min = 0, Max = 10, State = 5 })
		slider.Options.Callback = function(_, value)
			sliderValue = value
		end
		slider:SetValue(7)
		check("slider sets", slider:GetValue() == 7 and sliderValue == 7)
		slider:SetValue(99)
		check("slider clamps", slider:GetValue() == 10)

		local dropdownValue
		local dropdown = page:Dropdown({
			Name = "Dropdown",
			Options = { "a", "b", "c" },
			State = "a",
			Callback = function(_, value)
				dropdownValue = value
			end,
		})
		check("dropdown lists options", #dropdown.Content.Items == 3)
		dropdown:SetValue("c")
		check("dropdown selects", dropdown:GetValue() == "c" and dropdownValue == "c")

		local inputText
		local input = page:Input({
			Name = "Input",
			Callback = function(_, text)
				inputText = text
			end,
		})
		input:SetText("hello")
		input:Submit(true)
		check("input round-trips text", inputText == "hello")

		local keyValue
		local keybind = page:Keybind({ Name = "Bind", State = Enum.KeyCode.E })
		keybind.Options.Callback = function(_, keyCode)
			keyValue = keyCode
		end
		keybind:SetValue(Enum.KeyCode.Q)
		check("keybind stores the key", keybind:GetValue() == Enum.KeyCode.Q and keyValue == Enum.KeyCode.Q)

		local label = page:Label({ Text = "Paragraph", Muted = true })
		check("label builds", label:GetText() == "Paragraph")

		local section = page:Section("Group")
		check("section expands", section.Expanded == true)
		local inner = section:Button({ Name = "Inner" })
		check("section hosts widgets", inner.Frame.Parent == section.Content.Frame)
		section:SetExpanded(false)
		check("section collapses", section.Expanded == false)

		check("divider builds", page:Divider() ~= nil)

		local second = window:Tab("Second")
		window:SelectTab(second)
		check("tab switch hides the old page", second.Page.Visible == true and page.Page.Visible == false)

		window:SetMinimized(true)
		check("window minimizes", window.Minimized == true)
		window:SetMinimized(false)
		check("window restores", window.Minimized == false)

		local toast = library:Notify({ Title = "Toast", Duration = 5 })
		check("toast builds", toast ~= nil and toast.Wrapper.Parent == library.Host)
		toast:Destroy()
		check("toast destroys", toast.Wrapper == nil and #library.Notifications == 0)

		window:Destroy()
		check("window destroys", window.Destroyed == true and window.Frame == nil)
	end

	library:Destroy()
	check("library destroys", library.Destroyed == true and library.Root == nil)
	check("double destroy is safe", pcall(function()
		library:Destroy()
	end))
end

-- The full bundle also has to load and open its showcase without exploding.
local demoOk, demoErr = pcall(function()
	local demo = loadBundle(ROOT .. "/dist/ChristmasUI.lua")
	if type(demo) == "table" and demo.Destroy then
		demo:Destroy()
	end
end)
check("showcase bundle runs", demoOk, demoErr)

--------------------------------------------------------------------- summary

print(string.format("verify: %d passed, %d failed", passed, failed))

if failed > 0 then
	print("")
	for _, failure in ipairs(failures) do
		print("  FAIL  " .. failure)
	end
	os.exit(1)
end

print("verify: OK")
