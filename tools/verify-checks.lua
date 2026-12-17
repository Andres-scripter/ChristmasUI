-- tools/verify-checks.lua
-- The assertions of the runtime harness. tools/compose.lua concatenates this
-- after the Roblox stubs and the built bundles, so `UI`, `Vector2`, `Enum` and
-- friends are already in scope when this runs.
--
--   LUAU=tools/verify.luau
--
-- Roblox-only behaviour (automatic layout, real input, tween visuals) is
-- covered by the in-game suite in tests/Tests.lua. This catches the logic bugs
-- that would otherwise only appear once a user runs the script.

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

----------------------------------------------------------------- the library

local UI = nil
local loaded, loadErr = pcall(function()
	UI = __loadLibrary()
end)

check("library bundle loads", loaded, loadErr)
check("library bundle returns UI", type(UI) == "table" and type(UI.new) == "function")

if UI and UI.new then
	check("version is 2.x", tostring(UI.Version):sub(1, 2) == "2.")

	local library = nil
	local built, buildErr = pcall(function()
		library = UI.new({ Theme = "candy", SnowDensity = 6, StarCount = 4 })
	end)
	check("UI.new builds", built and library ~= nil, buildErr)

	if library then
		check("theme is set", library.Theme.Preset == "candy")
		check("snow pool sized", library.Snow ~= nil and #library.Snow.Flakes == 6)
		check("star count", library.Stars ~= nil and #library.Stars.Stars == 4)
		check("aurora veils", library.Aurora ~= nil and #library.Aurora.Veils == 3)
		check("gui is parented", library.Root.Gui ~= nil and library.Root.Gui.Parent ~= nil)

		local themeOk, themeErr = pcall(function()
			library:SetTheme("northpole")
			library:SetTheme("eggnog")
			library:SetTheme("cocoa")
			library:SetTheme("aurora")
			library:SetTheme("candy")
		end)
		check("theme switching works", themeOk, themeErr)
		check("theme cycled back", library.Theme.Preset == "candy")

		local advanced = library:NextTheme(1)
		check("next theme advances", advanced ~= nil and advanced ~= "candy")

		library:SetSnow(false)
		library:SetSnow(true)
		library:SetAurora(false)
		library:SetAurora(true)
		library:SetStars(true)
		library:SetSnowDensity(10)
		check("snow density applied", #library.Snow.Flakes == 10)

		check("celebrate does not error", pcall(function()
			library:Celebrate(6)
		end))

		local window = nil
		local windowOk, windowErr = pcall(function()
			window = library:Window({ Title = "Verify", Size = Vector2.new(560, 420) })
		end)
		check("window builds", windowOk and window ~= nil, windowErr)

		if window then
			check("window title applied", window.TitleLabel.Text == "Verify")
			check("window is parented", window.Frame.Parent ~= nil)

			local page = window:Tab("Main")
			check("tab builds", page ~= nil and window.ActiveTab == page)
			check("tab button is parented", page.TabButton.Parent == window.TabStrip)

			local clicked = 0
			local button = page:Button({
				Name = "Click",
				Callback = function()
					clicked += 1
				end,
			})
			check("button parented into the page", button.Frame.Parent == page.Content.Frame)
			button:Click()
			check("button fires once", clicked == 1)

			local plain = page:Button({ Name = "Plain" })
			check("plain button uses the control height", plain.Frame.Size.Y.Offset == 38)

			local toggled = 0
			local toggleSelf = nil
			local toggle = page:Toggle({
				Name = "Toggle",
				State = false,
				Callback = function(self)
					toggleSelf = self
					toggled += 1
				end,
			})
			toggle:Toggle()
			check("toggle flips", toggle:GetValue() == true and toggled == 1)
			check("toggle passes itself to its callback", toggleSelf == toggle)

			local sliderValue = nil
			local slider = page:Slider({
				Name = "Slider",
				Min = 0,
				Max = 10,
				State = 5,
				Callback = function(_, value)
					sliderValue = value
				end,
			})
			slider:SetValue(7)
			check("slider sets and calls back", slider:GetValue() == 7 and sliderValue == 7)
			slider:SetValue(99)
			check("slider clamps high", slider:GetValue() == 10)
			slider:SetValue(-5)
			check("slider clamps low", slider:GetValue() == 0)
			slider:SetRange(2, 4)
			check("slider range clamps the value", slider:GetValue() == 2)

			local dropdownValue = nil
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
			dropdown:SetOpen(true)
			check("dropdown opens", dropdown.Open == true and dropdown.Wrapper.Visible == true)
			dropdown:SetOpen(false)
			check("dropdown closes", dropdown.Open == false)
			dropdown:SetOptions({ "x", "y" })
			check("dropdown replaces options", #dropdown.Content.Items == 2)

			local inputText, inputEnter = nil, nil
			local input = page:Input({
				Name = "Input",
				Callback = function(_, text, enter)
					inputText = text
					inputEnter = enter
				end,
			})
			input:SetText("hello")
			input:Submit(true)
			check("input round-trips text", inputText == "hello" and inputEnter == true)
			check("input reads back", input:GetText() == "hello")

			local keyValue = nil
			local keybind = page:Keybind({
				Name = "Bind",
				State = Enum.KeyCode.E,
				Callback = function(_, keyCode)
					keyValue = keyCode
				end,
			})
			check("keybind renders the key", keybind.Chip.Text == "E")
			keybind:SetValue(Enum.KeyCode.Q)
			check("keybind stores the key", keybind:GetValue() == Enum.KeyCode.Q and keyValue == Enum.KeyCode.Q)

			local label = page:Label({ Text = "Paragraph", Muted = true })
			check("label builds", label:GetText() == "Paragraph")
			label:SetText("Changed")
			check("label updates", label:GetText() == "Changed")

			local badge = page:Badge({ Text = "v2" })
			check("badge builds", badge.Frame.Text == "v2")

			local section = page:Section("Group")
			check("section starts expanded", section.Expanded == true)
			local inner = section:Button({ Name = "Inner" })
			check("section hosts widgets", inner.Frame.Parent == section.Content.Frame)
			section:SetExpanded(false)
			check("section collapses", section.Expanded == false)
			section:SetExpanded(true)
			check("section expands", section.Expanded == true)

			check("divider builds", page:Divider() ~= nil)
			page:Space(8)

			-- Frames: the animation clock, snow, stars, aurora, lights, the
			-- springs and every effect run here. A broken tick only shows up
			-- at runtime, which is why the harness pumps it by hand.
			local tickOk, tickErr = pcall(function()
				tickCount(120, 1 / 60)
			end)
			check("120 animation frames run cleanly", tickOk, tickErr)

			-- Dragging the window: press on the header, move the mouse, let go.
			-- The drag spring, the clamping and the InputChanged handler only
			-- run while a drag is live, so the harness drives them.
			local dragOk, dragErr = pcall(function()
				local header = window.Header
				local input = game.GetService(game, "UserInputService")
				local press = {
					UserInputType = Enum.UserInputType.MouseButton1,
					Position = Vector2.new(300, 160),
				}

				local startX = window.Frame.Position.X.Offset
				header.InputBegan:Fire(press)
				check("drag starts", window.Dragging == true)

				for step = 1, 20 do
					input.InputChanged:Fire({
						UserInputType = Enum.UserInputType.MouseMovement,
						Position = Vector2.new(200, 160),
					})
					tick(1 / 60)
				end
				local movedX = window.Frame.Position.X.Offset
				check("drag moves the window", movedX < startX)

				input.InputEnded:Fire(press)
				check("drag ends", window.Dragging == false)

				-- Dragging off screen is clamped inside the viewport.
				header.InputBegan:Fire(press)
				input.InputChanged:Fire({
					UserInputType = Enum.UserInputType.MouseMovement,
					Position = Vector2.new(99999, 99999),
				})
				for step = 1, 30 do
					tick(1 / 60)
				end
				-- The drag is clamped so the title bar stays on screen:
				-- the window's own height may hang below the bottom edge.
				check(
					"drag clamps to the viewport",
					window.Frame.Position.X.Offset <= 1280 - window.Size.X
						and window.Frame.Position.Y.Offset <= 720 - 42
				)
				input.InputEnded:Fire(press)

				window:SetPosition(40, 40)
				check(
					"window position can be set",
					window.Frame.Position.X.Offset == 40 and window.Frame.Position.Y.Offset == 40
				)
			end)
			check("window dragging runs cleanly", dragOk, dragErr)

			local second = window:Tab("Second")
			window:SelectTab(second)
			check("tab switch hides the old page", second.Page.Visible == true and page.Page.Visible == false)
			check("tab switch updates the active tab", window.ActiveTab == second)

			window:SetTitle("Renamed")
			check("title updates", window.TitleLabel.Text == "Renamed")

			window:SetMinimized(true)
			check("window minimizes", window.Minimized == true and window.Content.Visible == false)
			window:SetMinimized(false)
			check("window restores", window.Minimized == false and window.Content.Visible == true)

			-- Hover and press only run through signals in game, so drive them.
			check("hover and press do not error", pcall(function()
				button.Row:SetHovered(true)
				button.Row:SetPressed(true)
				button.Row:SetPressed(false)
				button.Row:SetHovered(false)
			end))

			local toast = library:Notify({ Title = "Toast", Body = "Body", Duration = 5 })
			check("toast builds", toast ~= nil and toast.Wrapper.Parent == library.Host)
			check("toast tracks itself", #library.Notifications == 1)
			task.advance(1)
			check("toast stays before its duration", #library.Notifications == 1)
			task.advance(5)
			check("toast dismisses itself when it drains", #library.Notifications == 0 and toast.Wrapper == nil)

			local toast2 = library:Notify({ Title = "Stack", Duration = 5 })
			library:ClearNotifications()
			check("notifications clear", #library.Notifications == 0)
			check("cleared toast is inert", toast2.Wrapper == nil)

			window:Destroy()
			check("window destroys", window.Destroyed == true and window.Frame == nil)
			check("window releases its tabs", #window.Tabs == 0)
		end

		library:Destroy()
		check("library destroys", library.Destroyed == true and library.Root == nil)
		check("double destroy is safe", pcall(function()
			library:Destroy()
		end))
	end
end

--------------------------------------------------------------- the showcase

local showcaseOk, showcaseErr = pcall(function()
	local showcase = __loadShowcase()
	if type(showcase) == "table" and showcase.Destroy then
		showcase:Destroy()
	end
end)
check("showcase bundle runs end to end", showcaseOk, showcaseErr)

-- Anything the library warned about so far is something that went wrong. The
-- suite below triggers warnings on purpose (a broken callback, a bad preset),
-- so it is only this stretch that must be silent.
local libraryWarnings = warningList()
check("library run logs no warnings", #libraryWarnings == 0, libraryWarnings[1])
for index = 1, #libraryWarnings do
	print("  WARN  " .. tostring(libraryWarnings[index]))
end

------------------------------------------------------------------ the suite

-- The built-in suite is the one users run in game, so it runs here too. Its
-- bundle ends with `return require("Tests").run()`, which gives the report.
local report = nil
local suiteOk, suiteErr = pcall(function()
	report = __loadSuite()
end)
check("in-game suite runs", suiteOk, suiteErr)
check("in-game suite returns a report", type(report) == "table" and type(report.Failed) == "number")

if type(report) == "table" then
	check("in-game suite has checks", (report.Passed or 0) > 0)
	check("in-game suite passes", report.Failed == 0, report.Failed)
	for _, failure in ipairs(report.Failures or {}) do
		print("  SUITE FAIL  " .. tostring(failure))
	end
end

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
