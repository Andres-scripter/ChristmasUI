-- Widgets/Creator.lua
-- Factory functions shared by pages (Tab) and sections. Widget modules are
-- required lazily so load order and circular references never matter.
--
-- Creator.mixin(page) copies these onto the page itself, which is what makes
-- `tab:Button{...}` work. Every widget returns a table with a `Frame` and a
-- `Destroy`, and each module also exposes a raw Table version (`*:Tabled()`)
-- for layouts where the standard row does not fit.

local Util = require("Core/Util")

local Creator = {}

local function normalize(options)
	if type(options) == "string" then
		return { Name = options }
	end
	if type(options) == "function" then
		return { Callback = options }
	end
	return type(options) == "table" and options or {}
end

Creator.normalize = normalize

-- Every factory funnels its container through here so a Tab, a Section or a
-- bare Container all work as the first argument.
local function target(container)
	return Util.container(container) or container
end

Creator.target = target

function Creator.Button(container, options)
	return require("Widgets/Button").new(target(container), normalize(options))
end

function Creator.Toggle(container, options)
	return require("Widgets/Toggle").new(target(container), normalize(options))
end

function Creator.Slider(container, options)
	return require("Widgets/Slider").new(target(container), normalize(options))
end

function Creator.Dropdown(container, options)
	return require("Widgets/Dropdown").new(target(container), normalize(options))
end

function Creator.Input(container, options)
	return require("Widgets/Input").new(target(container), normalize(options))
end

function Creator.Keybind(container, options)
	return require("Widgets/Keybind").new(target(container), normalize(options))
end

function Creator.Label(container, options)
	return require("Widgets/Label").new(target(container), normalize(options))
end

function Creator.Badge(container, options)
	return require("Widgets/Badge").new(target(container), normalize(options))
end

function Creator.Divider(container, options)
	options = normalize(options)
	container = target(container)
	local theme = options.Theme or container.Theme

	local divider = Util.create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		BackgroundTransparency = theme and theme:Get("StrokeTransparency") or 0.86,
		BorderSizePixel = 0,
	})
	Util.fadeGradient(
		divider,
		theme and theme:Get("Accent") or Color3.new(1, 1, 1),
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		0.5
	)

	if options.Gap then
		local holder = Util.create("Frame", {
			Name = "Divider",
			Size = UDim2.new(1, 0, 0, options.Gap * 2 + 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		divider.Position = UDim2.fromOffset(0, options.Gap)
		divider.Parent = holder
		return container:add(holder)
	end

	return container:add(divider)
end

function Creator.Section(container, options)
	return require("Widgets/Section").new(target(container), normalize(options))
end

function Creator.Space(container, height)
	container = target(container)
	local holder = Util.create("Frame", {
		Name = "Space",
		Size = UDim2.new(1, 0, 0, height or 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	return container:add(holder)
end

-- Copies every factory onto a page or section so they can call
-- tab:Button("Click me") directly.
function Creator.mixin(page)
	page.Button = Creator.Button
	page.Toggle = Creator.Toggle
	page.Slider = Creator.Slider
	page.Dropdown = Creator.Dropdown
	page.Input = Creator.Input
	page.Keybind = Creator.Keybind
	page.Label = Creator.Label
	page.Badge = Creator.Badge
	page.Divider = Creator.Divider
	page.Section = Creator.Section
	page.Space = Creator.Space
	return page
end

return Creator
