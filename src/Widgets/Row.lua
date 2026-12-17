-- Widgets/Row.lua
-- The shared card row every control is built on. One place decides the height,
-- corner radius, stroke, hover treatment and press feedback, so buttons,
-- toggles, sliders, inputs, dropdowns and keybinds line up pixel for pixel.
--
-- Usage:
--   local row = Row.new(container, { Name = "Speed", Height = Row.Heights.Control })
--   row.Label ... row.Frame ... row:SetHovered(true) ... row:Destroy()

local UserInputService = game:GetService("UserInputService")
local Tween = require("Anim/Tween")
local Fx = require("Anim/Fx")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Row = {}
Row.__index = Row

-- The canonical heights. Every row on a page uses one of these so gaps look
-- deliberate rather than accidental.
Row.Heights = {
	Control = 38,
	Tall = 56,
	Section = 30,
	Divider = 1,
}

Row.Padding = 14
Row.Radius = 10
Row.Spacing = 8

-- Options:
--   Name, Description, Height, Theme, Container, Clickable (bool),
--   OnClick, OnHover(boolean), Interactive (adds press feedback)
function Row.new(container, options)
	options = options or {}
	container = Util.container(container) or container
	local theme = options.Theme or container.Theme
	local height = options.Height or Row.Heights.Control
	local clickable = options.Clickable == true

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Hovered = false,
		Pressed = false,
		Destroyed = false,
	}, Row)

	local properties = {
		Name = options.Name or "Row",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = theme and theme:Get("Surface") or Color3.fromRGB(35, 22, 30),
		BorderSizePixel = 0,
		ClipsDescendants = false,
	}
	if clickable then
		properties.AutoButtonColor = false
		properties.Text = ""
	end

	local frame = Util.create(clickable and "TextButton" or "Frame", properties)
	self.Frame = frame

	Util.corner(frame, Row.Radius)

	self.Stroke = Util.stroke(
		frame,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		theme and theme:Get("StrokeTransparency") or 0.86,
		1
	)

	-- A 1px inner highlight along the top of the card: the trick that makes a
	-- flat dark row look like it has a lit rim.
	self.Rim = Util.create("Frame", {
		Name = "Rim",
		Size = UDim2.new(1, -2, 0, 1),
		Position = UDim2.fromOffset(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = frame,
	})
	Util.corner(self.Rim, 1)

	self.Scale = Util.create("UIScale", { Scale = 1, Parent = frame })

	-- The label column. A description steals the lower half.
	local labelWidth = options.LabelWidth or -1
	local hasDescription = options.Description ~= nil

	self.Label = Util.create("TextLabel", {
		Name = "Label",
		Text = options.Name or "",
		FontFace = hasDescription and Fonts.BodyBold or Fonts.Body,
		TextSize = hasDescription and 13 or 14,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = hasDescription and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = hasDescription and UDim2.new(labelWidth, 0, 0, 17)
			or UDim2.new(labelWidth, 0, 1, 0),
		Position = hasDescription and UDim2.fromOffset(Row.Padding, 9)
			or UDim2.fromOffset(Row.Padding, 0),
		Parent = frame,
	})

	if hasDescription then
		self.Description = Util.create("TextLabel", {
			Name = "Description",
			Text = options.Description,
			FontFace = Fonts.Body,
			TextSize = 11,
			TextColor3 = theme and theme:Get("TextMuted") or Color3.fromRGB(196, 166, 176),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			Size = UDim2.new(labelWidth, 0, 0, 14),
			Position = UDim2.fromOffset(Row.Padding, 28),
			Parent = frame,
		})
	end

	self:_paint()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	if clickable then
		frame.MouseEnter:Connect(function()
			self:SetHovered(true)
		end)
		frame.MouseLeave:Connect(function()
			self:SetHovered(false)
			self:SetPressed(false)
		end)
		frame.Activated:Connect(function()
			self:Activate()
		end)
		if options.Interactive ~= false then
			self._inputBegan = frame.InputBegan:Connect(function(input)
				if Util.isPress(input) then
					self:SetPressed(true)
				end
			end)
			self._inputEnded = frame.InputEnded:Connect(function(input)
				if Util.isPress(input) then
					self:SetPressed(false)
				end
			end)
		end
	end

	if container and container.add then
		container:add(frame)
	elseif options.Parent then
		frame.Parent = options.Parent
	end

	return self
end

function Row:SetHovered(hovered)
	if self.Destroyed or self.Hovered == hovered then
		return
	end
	self.Hovered = hovered
	self:_paint()
	if self.Options.OnHover then
		Util.try(self.Options.OnHover, self, hovered)
	end
end

function Row:SetPressed(pressed)
	if self.Destroyed or self.Pressed == pressed then
		return
	end
	self.Pressed = pressed
	if pressed then
		Tween.press(self.Scale)
		Fx.ripple(self.Frame, self.Frame.AbsoluteSize.X * 0.5, self.Frame.AbsoluteSize.Y * 0.5, {
			Transparency = 0.82,
			Growth = 12,
			Duration = 0.5,
			ZIndex = 1,
		})
	else
		Tween.release(self.Scale)
	end
end

function Row:Activate()
	if self.Destroyed then
		return
	end
	if self.Options.OnClick then
		Util.try(self.Options.OnClick, self)
	end
end

function Row:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local surface = theme:Get("Surface")

	self.Frame.BackgroundColor3 = self.Hovered and Util.colorLerp(surface, theme:Get("Accent"), 0.1) or surface
	self.Stroke.Color = self.Hovered and theme:Get("Accent") or theme:Get("Stroke")
	self.Stroke.Transparency = self.Hovered and 0.6 or theme:Get("StrokeTransparency")
	self.Label.TextColor3 = theme:Get("Text")
	if self.Description then
		self.Description.TextColor3 = theme:Get("TextMuted")
	end
	self.Rim.BackgroundColor3 = theme:Get("Text")
	self.Rim.BackgroundTransparency = self.Hovered and 0.9 or 0.94
end
-- Adds a right-aligned chip: the standard way to show a value or key.
function Row:Chip(width, text, options)
	options = options or {}
	local theme = self.Theme

	local chip = Util.create("TextLabel", {
		Name = "Chip",
		Text = text or "",
		FontFace = options.Font or Fonts.Mono,
		TextSize = options.TextSize or 12,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundColor3 = theme and theme:Get("Surface2") or Color3.fromRGB(48, 32, 42),
		BorderSizePixel = 0,
		Size = options.Size or UDim2.new(0, width or 96, 0, 24),
		Position = options.Position or UDim2.new(1, -Row.Padding, 0.5, 0),
		AnchorPoint = options.AnchorPoint or Vector2.new(1, 0.5),
		Parent = self.Frame,
	})
	Util.corner(chip, options.Radius or 8)
	local chipStroke = Util.stroke(chip, theme and theme:Get("Stroke") or Color3.new(1, 1, 1), 0.9, 1)
	chip.UIStroke = chipStroke

	self._chipTheme = theme and theme:Subscribe(function()
		chip.BackgroundColor3 = theme:Get("Surface2")
		chip.TextColor3 = options.Accent and theme:Get("Accent") or theme:Get("Text")
		chipStroke.Color = theme:Get("Stroke")
	end)

	return chip
end

function Row:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self._chipTheme then
		self._chipTheme:Disconnect()
		self._chipTheme = nil
	end
	if self._inputBegan then
		self._inputBegan:Disconnect()
		self._inputBegan = nil
	end
	if self._inputEnded then
		self._inputEnded:Disconnect()
		self._inputEnded = nil
	end

	if self.Frame then
		self.Frame:Destroy()
		self.Frame = nil
	end
end

return Row
