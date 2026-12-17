-- Widgets/Badge.lua
-- Small inline pill for labels and status, e.g. "v1.0" next to a heading or
-- "active" in green. Lays out horizontally with an optional icon glyph.

local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Badge = {}
Badge.__index = Badge

-- kind: "accent" | "success" | "warn" | "danger" | "muted"
local KINDS = {
	accent = "Accent",
	success = "Success",
	warn = "Warn",
	danger = "Danger",
	muted = "TextMuted",
}

-- Options: Text, Kind, Icon, Theme
function Badge.new(container, options)
	options = type(options) == "string" and { Text = options } or options or {}
	container = Util.container(container) or container
	local theme = options.Theme or container.Theme
	local colorKey = KINDS[options.Kind or "accent"] or "Accent"

	local self = setmetatable({ Theme = theme, Options = options }, Badge)

	local holder = Util.create("Frame", {
		Name = "Badge",
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	self.Holder = holder

	local pill = Util.create("Frame", {
		Name = "Pill",
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		BackgroundTransparency = 0.84,
		BorderSizePixel = 0,
		Parent = holder,
	})
	Util.corner(pill, UDim.new(1, 0))
	Util.pad(pill, UDim.new(0, 0), UDim.new(0, 9), UDim.new(0, 0), UDim.new(0, 9))
	self.Pill = pill

	local label = Util.create("TextLabel", {
		Name = "Text",
		Text = options.Text or options.Name or "",
		FontFace = Fonts.BodyBold,
		TextSize = 10,
		TextColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = pill,
	})
	self.Frame = label

	container:add(holder)

	if theme then
		self._themeConnection = theme:Subscribe(function()
			local color = theme:Get(colorKey)
			label.TextColor3 = color
			pill.BackgroundColor3 = color
			pill.BackgroundTransparency = 0.84
		end)
	end

	return self
end

function Badge:SetText(text)
	if self.Frame then
		self.Frame.Text = text
	end
end

function Badge:Destroy()
	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self.Holder then
		self.Holder:Destroy()
		self.Holder = nil
		self.Frame = nil
	end
end

return Badge
