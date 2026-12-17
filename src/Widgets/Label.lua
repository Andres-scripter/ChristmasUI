-- Widgets/Label.lua
-- Text block for paragraphs, headings and captions. Wrapped, auto-height, with
-- a few preset styles so pages stay typographically consistent.

local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Label = {}
Label.__index = Label

-- Style presets. `Heading` also draws a small accent tick to the left.
Label.Styles = {
	Body = { Font = Fonts.Body, Size = 13, Key = "Text" },
	Muted = { Font = Fonts.Body, Size = 12, Key = "TextMuted" },
	Heading = { Font = Fonts.Title, Size = 15, Key = "Text" },
	Caption = { Font = Fonts.BodyBold, Size = 10, Key = "TextDim" },
	Accent = { Font = Fonts.BodyBold, Size = 12, Key = "Accent" },
}

-- Options: Text, Muted, Bold, TextSize, Style, Align ("left"|"center"|"right"),
--          Theme
function Label.new(container, options)
	options = type(options) == "string" and { Text = options } or options or {}
	container = Util.container(container) or container
	local theme = options.Theme or container.Theme

	local style = Label.Styles[options.Style or (options.Muted and "Muted" or "Body")] or Label.Styles.Body
	local colorKey = options.ColorKey or style.Key

	local self = setmetatable({
		Theme = theme,
		Options = options,
		ColorKey = colorKey,
	}, Label)

	local align = Enum.TextXAlignment.Left
	if options.Align == "center" then
		align = Enum.TextXAlignment.Center
	elseif options.Align == "right" then
		align = Enum.TextXAlignment.Right
	end

	local isHeading = options.Style == "Heading"

	local holder = Util.create("Frame", {
		Name = "Label",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	self.Holder = holder

	local leftInset = 0
	if isHeading then
		leftInset = 12
		self.Tick = Util.create("Frame", {
			Name = "Tick",
			Size = UDim2.new(0, 3, 0, 14),
			Position = UDim2.fromOffset(0, 3),
			BackgroundColor3 = theme and theme:Get("Accent") or Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = holder,
		})
		Util.corner(self.Tick, 2)
	end

	local label = Util.create("TextLabel", {
		Name = "Text",
		Text = options.Text or options.Name or "",
		FontFace = options.Bold and Fonts.BodyBold or style.Font,
		TextSize = options.TextSize or style.Size,
		TextColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		TextXAlignment = align,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -leftInset, 0, 0),
		Position = UDim2.fromOffset(leftInset, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = holder,
	})
	self.Frame = label

	container:add(holder)

	if theme then
		self._themeConnection = theme:Subscribe(function()
			label.TextColor3 = theme:Get(colorKey)
			if self.Tick then
				self.Tick.BackgroundColor3 = theme:Get("Accent")
			end
		end)
	end

	return self
end

function Label:SetText(text)
	if self.Frame then
		self.Frame.Text = text
	end
end

function Label:GetText()
	return self.Frame and self.Frame.Text or ""
end

function Label:Destroy()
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

return Label
