-- examples/Demo.lua
-- Builds the full Christmas UI showcase and returns the library instance.
--
-- This is what runs when the built LocalScript is executed: it opens a real
-- window with three tabs, wires every widget to something visible, and can run
-- the self tests from the About tab.

local UI = require("Core/UI")
local Fx = require("Anim/Fx")

local THEMES = { "candy", "northpole", "aurora", "cocoa", "eggnog" }

local library = UI.new({ Theme = "candy", SnowDensity = 80 })

local window = library:Window({
	Title = "Christmas UI",
	Subtitle = "v" .. UI.Version .. "  ·  seasonal interface kit",
	Size = Vector2.new(640, 500),
})

local home = window:Tab({ Name = "Home", Icon = "❄" })
local widgets = window:Tab({ Name = "Widgets", Icon = "✦" })
local about = window:Tab({ Name = "About", Icon = "★" })

---------------------------------------------------------------------- Home

home:Label({
	Style = "Heading",
	Text = "Merry Christmas",
})

home:Label({
	Text = "A smooth, glowing interface for your script. Drag the title bar, switch tabs, "
		.. "and every control below is live: no screenshots, no placeholders.",
	Muted = true,
})

home:Badge({ Text = "ALL SYSTEMS FESTIVE", Kind = "success" })

home:Divider({ Gap = 2 })

local clicks = 0
local hello = home:Button({
	Name = "Say hello",
	Description = "Fires a toast and celebrates around the window.",
	Icon = "★",
	Variant = "primary",
	Callback = function()
		clicks += 1
		library:Notify({
			Title = "Hello there",
			Body = "You clicked " .. clicks .. " time" .. (clicks == 1 and "" or "s"),
			Icon = "★",
			Kind = "success",
			Duration = 3.5,
		})
		if clicks % 5 == 0 then
			library:Celebrate(24)
		end
	end,
})
hello:Pulse()

home:Button({
	Name = "Send three toasts",
	Description = "They stack, then collapse their own gaps.",
	Icon = "▸",
	Callback = function()
		local kinds = { "info", "success", "warn" }
		local icons = { "❄", "✓", "!" }
		for index = 1, 3 do
			library:Notify({
				Title = "Toast " .. index,
				Body = "They stack on the right.",
				Icon = icons[index],
				Kind = kinds[index],
				Duration = 3 + index,
			})
		end
	end,
})

home:Divider()

home:Toggle({
	Name = "Snowfall",
	Description = "A pooled flake field with depth.",
	State = true,
	Callback = function(toggle)
		library:SetSnow(toggle:GetValue())
	end,
})

home:Toggle({
	Name = "Aurora background",
	Description = "Slow drifting gradient veils.",
	State = true,
	Callback = function(toggle)
		library:SetAurora(toggle:GetValue())
	end,
})

home:Toggle({
	Name = "Starfield",
	Description = "Tiny twinkling stars behind everything.",
	State = true,
	Callback = function(toggle)
		library:SetStars(toggle:GetValue())
	end,
})

home:Dropdown({
	Name = "Theme",
	Options = THEMES,
	State = "candy",
	Callback = function(_, value)
		library:SetTheme(value)
		library:Notify({ Title = "Theme set", Body = "Now using " .. tostring(value), Icon = "✦", Duration = 2.5 })
	end,
})

------------------------------------------------------------------- Widgets

local inputs = widgets:Section("Inputs")

inputs:Slider({
	Name = "Snow density",
	Description = "How many flakes are on screen.",
	Min = 10,
	Max = 200,
	State = 80,
	Suffix = " flakes",
	Callback = function(_, value)
		library:SetSnowDensity(value)
	end,
})

inputs:Slider({
	Name = "Aurora intensity",
	Min = 0,
	Max = 100,
	State = 100,
	Suffix = "%",
	Callback = function(_, value)
		library:SetAuroraIntensity(value / 100)
	end,
})

inputs:Input({
	Name = "Your name",
	Placeholder = "type here",
	Callback = function(_, text, enter)
		if enter and text ~= "" then
			library:Notify({ Title = "Saved", Body = "Hello, " .. text, Icon = "✉", Kind = "success" })
		end
	end,
})

inputs:Input({
	Name = "Search",
	Placeholder = "ornaments, lights…",
	Width = 0.42,
})

inputs:Keybind({
	Name = "Toggle menu",
	Description = "Click, then press a key.",
	State = Enum.KeyCode.RightShift,
	Callback = function(_, keyCode)
		library:Notify({ Title = "Keybind set", Body = keyCode.Name, Icon = "⌨", Duration = 2 })
	end,
})

local toggles = widgets:Section("Toggles")
toggles:Toggle({ Name = "Low power mode" })
toggles:Toggle({ Name = "Sparkles", State = true })
toggles:Toggle({ Name = "Snow on the title bar", State = true })

local collapsed = widgets:Section({ Name = "Collapsed by default", Collapsed = true })
collapsed:Label({ Text = "Hidden until expanded. The reveal is a real height tween.", Muted = true })
collapsed:Button({
	Name = "Secret button",
	Icon = "★",
	Callback = function()
		library:Notify({ Title = "Found it", Icon = "★", Kind = "success" })
	end,
})

widgets:Divider()

widgets:Dropdown({
	Name = "Language",
	Options = { "English", "Deutsch", "Français", "Español", "Русский" },
	State = "English",
})

widgets:Button({
	Name = "Twinkle the lights",
	Description = "A small confirmation, and the About tab has the rest.",
	Icon = "✦",
	Callback = function()
		Fx.confetti(window.Content, { Count = 16, Position = UDim2.fromScale(0.5, 0.3) })
		library:Notify({ Title = "Sprinkles", Body = "Delivered.", Icon = "✦" })
	end,
})

widgets:Button({
	Name = "Close this window",
	Description = "Calls Window:Destroy, then rebuilds the showcase.",
	Icon = "✕",
	Danger = true,
	Callback = function()
		window:Destroy()
		library:Notify({ Title = "Window closed", Icon = "·", Duration = 3 })
	end,
})

--------------------------------------------------------------------- About

about:Label({ Style = "Heading", Text = "Christmas UI" })

about:Label({
	Text = "Version " .. UI.Version .. ". A Luau interface library: one ScreenGui, one "
		.. "animation clock, no images and no dependencies.",
})

about:Badge({ Text = "THEMES: " .. table.concat(library.Theme:Names(), " · "), Kind = "muted" })

about:Divider()

about:Button({
	Name = "Next theme",
	Description = "Cycles through the built-in palettes.",
	Icon = "▸",
	Callback = function()
		local name = library:NextTheme(1)
		library:Notify({ Title = "Theme", Body = tostring(name), Icon = "✦", Duration = 2 })
	end,
})

about:Button({
	Name = "Celebrate",
	Description = "A short confetti burst.",
	Icon = "★",
	Callback = function()
		library:Celebrate(28)
	end,
})

about:Button({
	Name = "Run self tests",
	Description = "Runs the built-in suite and prints the report.",
	Icon = "✓",
	Callback = function()
		local Tests = require("Tests")
		local report = Tests.run()
		library:Notify({
			Title = report.Failed == 0 and "All tests passed" or "Tests failed",
			Body = report.Passed .. " passed, " .. report.Failed .. " failed",
			Icon = report.Failed == 0 and "✓" or "!",
			Kind = report.Failed == 0 and "success" or "danger",
			Duration = 6,
		})
	end,
})

about:Label({
	Text = "Toggle snow, aurora and the starfield back on the Home tab. "
		.. "Everything here is built from Frames, gradients and strokes.",
	Muted = true,
})

library:Notify({
	Title = "Merry Christmas",
	Body = "Christmas UI loaded. Try switching tabs.",
	Icon = "❄",
	Duration = 6,
})

library:Celebrate(20)

return library
