-- tools/verify.lua
-- A runtime harness: stubs the slice of the Roblox API the library touches,
-- loads a built bundle, and drives it with real assertions — library, theme
-- switching, window, tabs, every widget, toasts and teardown.
--
--   luau tools/verify.lua
--
-- Roblox-only behaviour (automatic layout, real input, tween visuals) is
-- covered by the in-game suite in tests/Tests.lua. This catches the logic bugs
-- that would otherwise only appear once a user runs the script.
--
-- Exit code is non-zero when anything fails, so CI stops.
--
-- How it works: tools/roblox-stubs.lua is prepended to the bundle and the whole
-- chunk is compiled at once, so the library's global reads (`game`,
-- `Instance`, `Color3`) resolve to the stub locals. Luau's own `require` is
-- left alone; the bundle defines its own private one.

local STUBS = "tools/roblox-stubs.lua"
local BUNDLE = "dist/ChristmasUI.lua"
local LIBRARY = "dist/ChristmasUI.Library.lua"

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

local function readFile(path)
	local handle = assert(io.open(path, "rb"), "missing file (run build.lua first): " .. path)
	local contents = handle:read("*a")
	handle:close()
	return contents
end

-- Builds one chunk: stubs first (as locals), then the bundle. The bundle's
-- trailing `return` becomes the chunk's return value.
local stubs = readFile(STUBS)

local function loadWithStubs(bundlePath)
	local source = stubs .. "\n\n" .. readFile(bundlePath)
	local chunk, err = loadstring(source, "=" .. bundlePath)
	if not chunk then
		error("does not compile: " .. tostring(err))
	end
	return chunk()
end

---------------------------------------------------------------- library only

-- The stubs first, so the harness can use the same Vector2/Enum as the library.
local SIM = nil
do
	local ok, probe = pcall(function()
		return loadstring(stubs .. "\n\nreturn __stub", "=stubs")()
	end)
	if ok then
		SIM = probe
	end
end
check("stubs load", SIM ~= nil)

local Vector2 = SIM and SIM.Vector2
local Enum = SIM and SIM.Enum

local UI = nil
local loaded, loadErr = pcall(function()
	UI = loadWithStubs(LIBRARY)
end)

check("library bundle loads", loaded, loadErr)
check("library bundle returns UI", type(UI) == "table" and type(UI.new) == "function")

if UI and UI.new and SIM then
	local library
	local built, buildErr = pcall(function()
		library = UI.new({ Theme = "candy", SnowDensity = 6, StarCount = 4 })
	end)
	check("UI.new builds", built and library ~= nil, buildErr)

	if library then
		check("version is 2.x", tostring(UI.Version):sub(1, 2) == "2.")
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

		local nextName = library:NextTheme(1)
		check("next theme advances", nextName ~= "candy")

		library:SetSnow(false)
		library:SetSnow(true)
		library:SetAurora(false)
		library:SetAurora(true)
		library:SetStars(true)
		library:SetSnowDensity(10)
		check("snow density applied", #library.Snow.Flakes == 10)

		local celebrateOk = pcall(function()
			library:Celebrate(6)
		end)
		check("celebrate does not error", celebrateOk)

		local window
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
			check("plain button uses control height", plain.Frame.Size.Y.Offset == 38)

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
			check("toggle passes itself", toggleSelf == toggle)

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
			check("slider range clamps value", slider:GetValue() == 2)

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
			check("keybind shows the key", keybind.Chip.Text == "E")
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

			-- Hover and press paths, which only run through signals in-game.
			local paintOk = pcall(function()
				button.Row:SetHovered(true)
				button.Row:SetPressed(true)
				button.Row:SetPressed(false)
				button.Row:SetHovered(false)
			end)
			check("hover and press do not error", paintOk)

			local toast = library:Notify({ Title = "Toast", Body = "Body", Duration = 5 })
			check("toast builds", toast ~= nil and toast.Wrapper.Parent == library.Host)
			check("toast tracks itself", #library.Notifications == 1)
			toast:Destroy()
			check("toast destroys", toast.Wrapper == nil and #library.Notifications == 0)

			local toast2 = library:Notify({ Title = "Stack", Duration = 5 })
			library:ClearNotifications()
			check("notifications clear", #library.Notifications == 0)
			check("cleared toast is inert", toast2.Wrapper == nil)

			window:Destroy()
			check("window destroys", window.Destroyed == true and window.Frame == nil)
			check("window tabs released", #window.Tabs == 0)
		end

		library:Destroy()
		check("library destroys", library.Destroyed == true and library.Root == nil)
		check("double destroy is safe", pcall(function()
			library:Destroy()
		end))
	end
end

--------------------------------------------------------------- full showcase

local showcaseOk, showcaseErr = pcall(function()
	local demo = loadWithStubs(BUNDLE)
	if type(demo) == "table" and demo.Destroy then
		demo:Destroy()
	end
end)
check("showcase bundle runs end to end", showcaseOk, showcaseErr)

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
