-- tests/Tests.lua
-- Self-contained test suite. Runs inside Roblox on the live instances, so it
-- exercises the real widgets rather than mocks.
--
--   * From the demo: About tab -> "Run self tests"
--   * From a script:  local report = require("Tests").run()
--
-- Returns { Passed, Failed, Failures } and prints one line per failing check.

local Signal = require("Core/Signal")
local Maid = require("Core/Maid")
local Util = require("Core/Util")
local Clock = require("Core/Clock")
local Easing = require("Anim/Easing")
local Spring = require("Anim/Spring")
local Theme = require("Theme/Theme")
local Row = require("Widgets/Row")
local UI = require("Core/UI")

local Tests = {}

local passed = 0
local failed = 0
local failures = {}

local function check(name, condition, detail)
	if condition then
		passed += 1
	else
		failed += 1
		failures[#failures + 1] = name .. (detail and (": " .. tostring(detail)) or "")
		warn("[TEST FAILED] " .. name .. (detail and (": " .. tostring(detail)) or ""))
	end
end

local function near(a, b, epsilon)
	return math.abs(a - b) <= (epsilon or 0.001)
end

local function testEasing()
	check("easing endpoints", near(Easing.linear(0), 0) and near(Easing.linear(1), 1))
	check("easing ease-in curve", near(Easing.quadIn(0.5), 0.25) and near(Easing.cubicIn(0.5), 0.125))
	check("easing ease-out curve", near(Easing.quadOut(0.5), 0.75))
	check("easing sine in-out", near(Easing.sineInOut(0.5), 0.5) and near(Easing.sineInOut(0), 0))
	check("easing in-out symmetry", near(Easing.cubicInOut(0.25), 0.0625))
	check("easing elastic endpoints", near(Easing.elasticOut(0), 0) and near(Easing.elasticOut(1), 1))
	check("easing bounce endpoints", near(Easing.bounceOut(0), 0) and near(Easing.bounceOut(1), 1))
	check("easing unknown falls back", near(Easing.get("nope")(0.5), 0.5))
	check("easing clamps", near(Easing.apply("quadOut", 2), 1) and near(Easing.apply("quadOut", -1), 0))
	check("easing pulse is in range", Easing.pulse(1.3) >= 0 and Easing.pulse(1.3) <= 1)
end

local function testUtil()
	check("util clamp", Util.clamp(5, 0, 3) == 3)
	check("util lerp", near(Util.lerp(10, 20, 0.25), 12.5))
	check("util round", Util.round(1.2345, 2) == 1.23 and Util.round(1.5, 0) == 2)
	check("util map", near(Util.map(0.5, 0, 1, 10, 20), 15))
	check("util map degenerate", Util.map(3, 4, 4, 7, 9) == 7)

	local white = Color3.new(1, 1, 1)
	local black = Color3.new(0, 0, 0)
	local grey = Util.colorLerp(black, white, 0.5)
	check("util colorLerp", near(grey.R, 0.5) and near(grey.G, 0.5) and near(grey.B, 0.5))

	check("util keyName unknown", Util.keyName(Enum.KeyCode.Unknown) == "None")
	check("util keyName alias", Util.keyName(Enum.KeyCode.LeftShift) == "L-Shift")
	check("util keyName plain", Util.keyName(Enum.KeyCode.Q) == "Q")

	check("util formatNumber integer", Util.formatNumber(42, 0) == "42")
	check("util formatNumber trims", Util.formatNumber(12.5, 2) == "12.5")
	check("util formatNumber rounds", Util.formatNumber(-0.001, 2) == "0")
	check("util formatNumber negative", Util.formatNumber(-3.25, 2) == "-3.25")

	local ok = pcall(function()
		Util.try(function()
			error("boom")
		end)
	end)
	check("util try swallows errors", ok)

	check("util viewport is sane", Util.viewport().X > 0 and Util.viewport().Y > 0)
end

local function testSignal()
	local signal = Signal.new()
	local fired = 0
	local lastA, lastB = nil, nil

	local connection = signal:Connect(function(a, b)
		fired += 1
		lastA, lastB = a, b
	end)

	signal:Fire(1, "x")
	check("signal fires", fired == 1 and lastA == 1 and lastB == "x")

	connection:Disconnect()
	signal:Fire(2)
	check("signal disconnect stops firing", fired == 1)
	check("signal disconnect is idempotent", pcall(function()
		connection:Disconnect()
	end))

	local once = 0
	signal:Once(function()
		once += 1
	end)
	signal:Fire()
	signal:Fire()
	check("signal once fires once", once == 1)

	local order = {}
	local first
	first = signal:Connect(function()
		order[#order + 1] = "first"
		first:Disconnect()
	end)
	signal:Connect(function()
		order[#order + 1] = "second"
	end)
	signal:Fire()
	check("signal safe disconnect during fire", #order == 2 and order[1] == "first" and order[2] == "second")

	signal:Destroy()
	check("signal destroy clears", signal:IsEmpty())
end

local function testMaid()
	local maid = Maid.new()
	local cleanCount = 0

	maid:add(function()
		cleanCount += 1
	end)
	maid:add({
		Destroy = function()
			cleanCount += 1
		end,
	})
	local connection = Signal.new():Connect(function() end)
	maid:add(connection)

	maid:clean()
	check("maid cleans everything", cleanCount == 2 and connection.Connected == false)

	-- A cleaned maid is still usable: it only runs what it holds on destroy.
	local late = 0
	maid:add(function()
		late += 1
	end)
	check("maid keeps tasks added after clean", late == 0)
	maid:destroy()
	check("maid destroy runs the late task", late == 1)

	-- Anything added after destroy is cleaned immediately.
	local after = 0
	maid:add(function()
		after += 1
	end)
	check("maid cleans tasks added after destroy", after == 1)
	check("maid destroy is idempotent", pcall(function()
		maid:destroy()
	end))
end

local function testTheme()
	local theme = Theme.new("candy")
	check("theme default", theme.Preset == "candy")
	check("theme color lookup", typeof(theme:Get("Accent")) == "Color3")
	check("theme has background2", typeof(theme:Get("Background2")) == "Color3")

	local changes = 0
	local connection = theme:Subscribe(function(preset)
		changes += 1
		check("theme change payload", preset.Name == "northpole")
	end)

	theme:Set("northpole")
	check("theme changed signal", changes == 1 and theme.Preset == "northpole")

	-- Re-setting the same preset must not repaint the whole UI.
	local before = changes
	theme:Set("northpole")
	check("theme ignores same preset", changes == before)

	connection:Disconnect()
	theme:Set("nope")
	check("theme unknown falls back", theme.Preset == "candy")

	local names = theme:Names()
	check("theme names", #names >= 5 and names[1] == "aurora")

	theme:Register("testpreset", { Accent = Color3.fromRGB(1, 2, 3) })
	theme:Set("testpreset")
	check("theme register", theme.Preset == "testpreset" and theme:Get("Accent").R > 0)
	check("theme missing token falls back", typeof(theme:Get("Surface")) == "Color3")

	theme:Set("candy")
	local nextName = theme:Next(1)
	check("theme next advances", nextName ~= "candy")

	theme:Destroy()
end

local function testSpring()
	local updates = 0
	local lastValue = nil
	local spring = Spring.new(0, {
		Stiffness = 200,
		Damping = 26,
		OnUpdate = function(value)
			updates += 1
			lastValue = value
		end,
	})

	spring:SetTarget(10)
	for _ = 1, 180 do
		spring:Step(1 / 60)
	end
	check("spring converges", near(lastValue, 10, 0.05), lastValue)
	check("spring ran updates", updates > 0)
	check("spring settles asleep", spring.Asleep == true)

	local frozen = updates
	spring:Step(1 / 60)
	check("spring quiet once asleep", updates == frozen)

	spring:SetTarget(4)
	spring:SetTarget(10, true)
	check("spring snap", near(spring.Value, 10))

	spring:SetValue(2)
	check("spring set value", near(spring.Value, 2) and near(spring.Target, 2))

	spring:Destroy()
	check("spring destroy clears callback", spring.OnUpdate == nil)
end

local function testClock()
	check("clock viewport clock runs", Clock.count() >= 0)

	local ticks = 0
	local disconnect = Clock.onTick(function()
		ticks += 1
	end)
	local before = Clock.count()
	Clock._step(1 / 60)
	check("clock ticks", ticks == 1)
	disconnect()
	disconnect()
	Clock._step(1 / 60)
	check("clock disconnect stops ticks", ticks == 1)
	check("clock count drops", Clock.count() < before)

	-- The step is capped so a long hitch cannot teleport the snow.
	local elapsedBefore = Clock.elapsed()
	Clock._step(10)
	check("clock caps a huge step", Clock.elapsed() - elapsedBefore <= 1 / 15 + 0.0001)
end

local function testUI()
	local library = UI.new({ Theme = "candy", SnowDensity = 12, StarCount = 10 })
	check("ui created gui", library.Root.Gui ~= nil)
	check("ui created layers", library.Root:Layer("Windows", 3) ~= nil)
	check("ui created snow", library.Snow ~= nil and #library.Snow.Flakes == 12)
	check("ui created aurora", library.Aurora ~= nil and #library.Aurora.Veils == 3)
	check("ui created stars", library.Stars ~= nil and #library.Stars.Stars == 10)
	check("ui viewport is sane", library:Viewport().X > 0 and library:Viewport().Y > 0)

	local window = library:Window({ Title = "Test Window", Size = Vector2.new(520, 400) })
	check("window created", window.Frame ~= nil and window.TitleLabel.Text == "Test Window")
	check("window starts with no tabs", #window.Tabs == 0)

	local page = window:Tab("General")
	check("tab created", #window.Tabs == 1 and window.ActiveTab == page and page.Page.Visible == true)
	check("tab button exists", page.TabButton ~= nil and page.TabButton.Parent == window.TabStrip)

	-- Row baseline: every control is the same height, which is the whole point.
	local buttonClicks = 0
	local button = page:Button({
		Name = "Click me",
		Description = "Test button",
		Callback = function()
			buttonClicks += 1
		end,
	})
	check("button built", button.Frame ~= nil and button.Frame.Parent == page.Content.Frame)
	check("button tall row has description", button.Frame.Size.Y.Offset == Row.Heights.Tall)
	button:Click()
	check("button callback fired", buttonClicks == 1)

	local plain = page:Button({ Name = "Plain" })
	check("button row height", plain.Frame.Size.Y.Offset == Row.Heights.Control)

	local toggleValue = nil
	local toggle = page:Toggle({
		Name = "Toggle me",
		State = true,
		Callback = function(self)
			toggleValue = self:GetValue()
		end,
	})
	check("toggle initial state", toggle:GetValue() == true)
	toggle:SetValue(false)
	check("toggle set value", toggle:GetValue() == false and toggleValue == false)
	toggle:Toggle()
	check("toggle click flips", toggle:GetValue() == true and toggleValue == true)

	local sliderValue = nil
	local slider = page:Slider({
		Name = "Slide me",
		Min = 0,
		Max = 100,
		State = 25,
		Callback = function(_, value)
			sliderValue = value
		end,
	})
	check("slider initial", slider:GetValue() == 25)
	slider:SetValue(80)
	check("slider set value", slider:GetValue() == 80 and sliderValue == 80)
	slider:SetValue(999)
	check("slider clamps high", slider:GetValue() == 100)
	slider:SetValue(-50)
	check("slider clamps low", slider:GetValue() == 0)

	slider:SetRange(10, 20)
	check("slider set range", slider.Min == 10 and slider.Max == 20 and slider:GetValue() == 10)

	local decimal = page:Slider({ Name = "Decimal", Min = 0, Max = 1, Decimals = 2, State = 0.5 })
	check("slider decimals", decimal:GetValue() == 0.5)

	local dropdownValue = nil
	local dropdown = page:Dropdown({
		Name = "Pick one",
		Options = { "Alpha", "Beta", "Gamma" },
		State = "Alpha",
		Callback = function(_, value)
			dropdownValue = value
		end,
	})
	check("dropdown options", #dropdown.Content.Items == 3)
	check("dropdown starts closed", dropdown.Open == false and dropdown.Wrapper.Visible == false)
	dropdown:SetOpen(true)
	check("dropdown opens", dropdown.Open == true and dropdown.Wrapper.Visible == true)
	dropdown:SetOpen(false)
	dropdown:SetValue("Beta")
	check("dropdown set value", dropdown:GetValue() == "Beta" and dropdownValue == "Beta")
	dropdown:SetOptions({ "One", "Two" })
	check("dropdown options replaced", #dropdown.Content.Items == 2)

	local inputText, inputEnter = nil, nil
	local input = page:Input({
		Name = "Type here",
		Callback = function(_, text, enter)
			inputText = text
			inputEnter = enter
		end,
	})
	input:SetText("hello")
	input:Submit(true)
	check("input callback", inputText == "hello" and inputEnter == true and input:GetText() == "hello")

	local keyValue = nil
	local keybind = page:Keybind({
		Name = "Bind me",
		State = Enum.KeyCode.E,
		Callback = function(_, keyCode)
			keyValue = keyCode
		end,
	})
	check("keybind initial", keybind:GetValue() == Enum.KeyCode.E and keybind.Chip.Text == "E")
	keybind:SetValue(Enum.KeyCode.F)
	check("keybind set value", keyValue == Enum.KeyCode.F and keybind.Chip.Text == "F")
	keybind:StartListening()
	check("keybind listens", keybind.Listening == true)
	keybind:StopListening()
	check("keybind stops", keybind.Listening == false and keybind.Chip.Text == "F")

	local label = page:Label({ Text = "Some text", Muted = true })
	check("label built", label:GetText() == "Some text")
	label:SetText("Changed")
	check("label set text", label:GetText() == "Changed")

	local heading = page:Label({ Text = "Heading", Style = "Heading" })
	check("label heading tick", heading.Tick ~= nil)

	local badge = page:Badge({ Text = "v2", Kind = "success" })
	check("badge built", badge.Frame.Text == "v2")

	local section = page:Section("Group")
	check("section expanded", section.Expanded == true and section.Wrapper.Visible == true)
	section:SetExpanded(false)
	check("section collapses", section.Expanded == false)
	section:SetExpanded(true)
	check("section expands", section.Expanded == true)
	section:ToggleExpanded()
	check("section toggles", section.Expanded == false)
	section:ToggleExpanded()

	local collapsed = page:Section({ Name = "Collapsed", Collapsed = true })
	check("section starts collapsed", collapsed.Expanded == false and collapsed.Wrapper.Visible == false)

	local inner = collapsed:Button({ Name = "Inner" })
	check("section hosts widgets", inner.Frame ~= nil and inner.Frame.Parent == collapsed.Content.Frame)

	local divider = page:Divider()
	check("divider built", divider ~= nil and divider.Parent == page.Content.Frame)

	page:Space(6)
	check("space built", #page.Content.Items > 0)

	-- Tab switching
	local second = window:Tab("Second")
	check("second tab hidden until selected", second.Page.Visible == false)
	window:SelectTab(second)
	check("tab switch", window.ActiveTab == second and second.Page.Visible == true and page.Page.Visible == false)

	-- Minimize restores the exact original height.
	window:SetMinimized(true)
	check("window minimizes", window.Minimized == true)
	window:SetMinimized(false)
	check("window restores", window.Minimized == false)

	-- Position is clamped to the viewport.
	window:SetPosition(24, 24)
	check("window position set", window:GetPosition().X == 24 and window:GetPosition().Y == 24)
	window:SetPosition(-999, -999)
	check("window position clamps low", window:GetPosition().X == 0 and window:GetPosition().Y == 0)

	-- Themes repaint without error, including the light preset.
	local okThemes = pcall(function()
		library:SetTheme("northpole")
		library:SetTheme("eggnog")
		library:SetTheme("cocoa")
	end)
	check("theme switching repaints", okThemes)
	library:SetTheme("eggnog")
	check("light theme is light", library.Theme:Get("Text").R < 0.4 and library.Theme:Get("Surface").R > 0.9)

	library:SetTheme("candy")
	local nextName = library:NextTheme(1)
	check("next theme cycles", nextName ~= "candy" and library.Theme.Preset == nextName)
	library:SetTheme("candy")

	-- Effects must survive being created and torn down.
	local effectsOk = pcall(function()
		library:Celebrate(6)
	end)
	check("celebrate runs", effectsOk)

	-- Notifications
	local notification = library:Notify({
		Title = "Done",
		Body = "Testing",
		Duration = 10,
	})
	check("notification created", notification ~= nil and notification.Card ~= nil)
	check("notification host", notification.Wrapper.Parent == library.Host)
	check("notification close hidden until hover", notification.CloseButton.TextTransparency == 1)
	notification:Destroy()
	check("notification destroyed", notification.Wrapper == nil)
	check("notification removed from list", #library.Notifications == 0)

	local toast = library:Notify({ Title = "Stack", Duration = 10 })
	check("notification stacks", toast.Wrapper.LayoutOrder > 0)
	library:ClearNotifications()
	check("notifications cleared", #library.Notifications == 0)

	-- Full teardown
	window:Destroy()
	check("window destroyed", window.Destroyed == true and window.Frame == nil)
	check("window tabs destroyed", #window.Tabs == 0)
	library:Destroy()
	check("library destroyed", library.Destroyed == true and library.Root == nil)
	check("library destroys gui", library.Host == nil)

	-- Destroying twice must be harmless.
	check("double destroy is safe", pcall(function()
		library:Destroy()
	end))
end

function Tests.run()
	passed = 0
	failed = 0
	failures = {}

	print("[ChristmasUI] running tests...")

	local sections = {
		{ "Easing", testEasing },
		{ "Util", testUtil },
		{ "Signal", testSignal },
		{ "Maid", testMaid },
		{ "Theme", testTheme },
		{ "Spring", testSpring },
		{ "Clock", testClock },
		{ "UI", testUI },
	}

	for _, entry in ipairs(sections) do
		local ok, err = pcall(entry[2])
		if not ok then
			failed += 1
			failures[#failures + 1] = entry[1] .. " crashed: " .. tostring(err)
			warn("[TEST FAILED] " .. entry[1] .. " crashed: " .. tostring(err))
		end
	end

	if failed == 0 then
		print("[ChristmasUI] all " .. passed .. " checks passed")
	else
		print("[ChristmasUI] " .. passed .. " passed, " .. failed .. " failed")
		for _, message in ipairs(failures) do
			print("  - " .. message)
		end
	end

	return {
		Passed = passed,
		Failed = failed,
		Failures = failures,
	}
end

return Tests
