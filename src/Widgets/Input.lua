-- Widgets/Input.lua
-- Card row with an inline text box. Focus glows the border in the accent colour
-- and the caret colour follows the theme, so typing never looks out of place.

local Tween = require("Anim/Tween")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Row = require("Widgets/Row")

local Input = {}
Input.__index = Input

-- Options: Name, Placeholder, Text, ClearOnFocus, Callback(self, text, enter),
--          Width (fraction of the row given to the box)
function Input.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or container.Theme
	local widthScale = options.Width or 0.52

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Focused = false,
		Hovered = false,
		Destroyed = false,
	}, Input)

	self.Row = Row.new(container, {
		Name = options.Name or "Input",
		Description = options.Description,
		Theme = theme,
		Height = options.Description and Row.Heights.Tall or Row.Heights.Control,
		Clickable = true,
		Interactive = false,
		LabelWidth = -(widthScale * 300 + 20),
		OnClick = function()
			if self.Box then
				self.Box:CaptureFocus()
			end
		end,
		OnHover = function(_, hovered)
			self.Hovered = hovered
			self:_paint()
		end,
	})
	self.Frame = self.Row.Frame
	self.Label = self.Row.Label
	self.Stroke = self.Row.Stroke

	local box = Util.create("TextBox", {
		Name = "Box",
		Text = options.Text or "",
		PlaceholderText = options.Placeholder or "",
		PlaceholderColor3 = theme and theme:Get("TextDim") or Color3.fromRGB(140, 114, 124),
		FontFace = Fonts.Body,
		TextSize = 13,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ClearTextOnFocus = options.ClearOnFocus == true,
		BackgroundColor3 = theme and theme:Get("Surface2") or Color3.fromRGB(48, 32, 42),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.new(widthScale, 0, 0, 26),
		Position = UDim2.new(1, -Row.Padding, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = self.Frame,
	})
	Util.corner(box, 8)
	Util.pad(box, UDim.new(0, 0), UDim.new(0, 9), UDim.new(0, 0), UDim.new(0, 9))
	self.Box = box
	self.BoxStroke = Util.stroke(
		box,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		theme and theme:Get("StrokeTransparency") or 0.86,
		1
	)

	box.Focused:Connect(function()
		self.Focused = true
		self:_paint()
	end)

	box.FocusLost:Connect(function(enterPressed)
		self.Focused = false
		self:_paint()
		self:Submit(enterPressed)
	end)

	self:_paint()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

function Input:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local active = self.Focused or self.Hovered

	self.Box.BackgroundColor3 = self.Focused
			and Util.colorLerp(theme:Get("Surface2"), theme:Get("Accent"), 0.14)
		or theme:Get("Surface2")
	self.Box.TextColor3 = theme:Get("Text")
	self.Box.PlaceholderColor3 = theme:Get("TextDim")

	if self.Focused then
		self.BoxStroke.Color = theme:Get("Accent")
		self.BoxStroke.Transparency = 0.25
	elseif active then
		self.BoxStroke.Color = theme:Get("Stroke")
		self.BoxStroke.Transparency = 0.72
	else
		self.BoxStroke.Color = theme:Get("Stroke")
		self.BoxStroke.Transparency = 0.88
	end
end

-- Runs the input's callback with the current text. Called on focus loss and
-- by tests.
function Input:Submit(enterPressed)
	if self.Destroyed or not self.Box then
		return
	end
	Util.try(self.Options.Callback, self, self.Box.Text, enterPressed == true)
end

function Input:SetText(text)
	if self.Box then
		self.Box.Text = text or ""
	end
end

function Input:GetText()
	return self.Box and self.Box.Text or ""
end

function Input:Focus()
	if self.Box then
		self.Box:CaptureFocus()
	end
end

function Input:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self.Row then
		self.Row:Destroy()
		self.Row = nil
	end
	self.Frame = nil
	self.Box = nil
end

return Input
