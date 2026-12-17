-- Widgets/Button.lua
-- The workhorse button, built on Row so it matches every other control.
-- Hover slides in a gradient accent rail, the body warms with the accent, and a
-- ripple confirms the press.

local Tween = require("Anim/Tween")
local Fx = require("Anim/Fx")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Row = require("Widgets/Row")

local Button = {}
Button.__index = Button

-- Options: Name, Description, Callback, Icon, Theme, Danger, Variant
--   Variant = "row" (default) | "primary" | "ghost"
function Button.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or container.Theme
	local variant = options.Variant or "row"

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Hovered = false,
		Destroyed = false,
	}, Button)

	self.Row = Row.new(container, {
		Name = options.Name or "Button",
		Description = options.Description,
		Theme = theme,
		Height = options.Description and Row.Heights.Tall or Row.Heights.Control,
		Clickable = true,
		Interactive = true,
		LabelWidth = -(options.Icon and 44 or 20),
		OnClick = function(row)
			self:Click()
		end,
		OnHover = function(row, hovered)
			self.Hovered = hovered
			self:_paint()
		end,
	})
	self.Frame = self.Row.Frame
	self.Label = self.Row.Label

	-- Accent rail on the left edge, hidden until hover.
	self.Rail = Util.create("Frame", {
		Name = "Rail",
		Size = UDim2.new(0, 3, 1, -18),
		Position = UDim2.new(0, 6, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = theme and theme:Get(options.Danger and "Danger" or "Accent") or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = self.Frame,
	})
	Util.corner(self.Rail, 2)
	self.RailGradient = Util.gradient(self.Rail, {
		theme and theme:Get(options.Danger and "Danger" or "Accent") or Color3.new(1, 1, 1),
		theme and theme:Get("Accent3") or Color3.fromRGB(255, 204, 112),
	}, 90)

	-- Optional trailing glyph, vertically centred like a chevron.
	if options.Icon then
		self.Icon = Util.create("TextLabel", {
			Name = "Icon",
			Text = options.Icon,
			FontFace = Fonts.Glyph,
			TextSize = 14,
			TextColor3 = theme and theme:Get("TextMuted") or Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(20, 20),
			Position = UDim2.new(1, -Row.Padding, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			Parent = self.Frame,
		})
	end

	-- Fill layer for the primary variant.
	if variant == "primary" then
		self.Fill = Util.create("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = self.Frame,
		})
		Util.corner(self.Fill, Row.Radius)
		self.FillGradient = Util.gradient(self.Fill, {
			theme and theme:Get("Accent") or Color3.fromRGB(255, 76, 94),
			theme and theme:Get("Accent2") or Color3.fromRGB(56, 214, 148),
		}, 0)
	end

	self:_paint()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

function Button:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local accent = theme:Get(self.Options.Danger and "Danger" or "Accent")

	self.RailGradient.Color = ColorSequence.new({ accent, theme:Get("Accent3") })
	if self.Icon then
		self.Icon.TextColor3 = self.Hovered and accent or theme:Get("TextMuted")
	end
	if self.FillGradient then
		self.FillGradient.Color = ColorSequence.new({ accent, theme:Get("Accent2") })
		self.Fill.BackgroundTransparency = self.Hovered and 0.72 or 0.86
		self.Label.TextColor3 = theme:Get("Text")
	end
end

-- Runs the button's callback. Called by clicks and by tests.
function Button:Click()
	if self.Destroyed then
		return
	end
	Util.try(self.Options.Callback, self)
end

function Button:SetName(text)
	if self.Label then
		self.Label.Text = text
	end
end

-- Briefly flashes the accent rail, used to suggest "this is the one".
function Button:Pulse()
	if self.Destroyed or not self.Rail then
		return
	end
	self.Rail.BackgroundTransparency = 0
	Tween.play(self.Rail, { BackgroundTransparency = 1 }, 0.6, "Quart", "Out")
end

function Button:Destroy()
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
	self.Label = nil
end

return Button
