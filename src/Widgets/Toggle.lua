-- Widgets/Toggle.lua
-- Pill switch with a spring-driven knob and an accent gradient track. The knob
-- overshoots very slightly on release, which is what makes it feel physical.

local Spring = require("Anim/Spring")
local Util = require("Core/Util")
local Row = require("Widgets/Row")

local Toggle = {}
Toggle.__index = Toggle

local TRACK_WIDTH = 44
local TRACK_HEIGHT = 24
local KNOB_SIZE = 18
local KNOB_INSET = 3

function Toggle.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or container.Theme

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Value = options.State == true,
		Hovered = false,
		Destroyed = false,
	}, Toggle)

	self.Row = Row.new(container, {
		Name = options.Name or "Toggle",
		Description = options.Description,
		Theme = theme,
		Height = options.Description and Row.Heights.Tall or Row.Heights.Control,
		Clickable = true,
		Interactive = true,
		LabelWidth = -(TRACK_WIDTH + 28),
		OnClick = function()
			self:Toggle()
		end,
		OnHover = function(_, hovered)
			self.Hovered = hovered
			self:_paint()
		end,
	})
	self.Frame = self.Row.Frame
	self.Label = self.Row.Label

	local track = Util.create("Frame", {
		Name = "Track",
		Size = UDim2.fromOffset(TRACK_WIDTH, TRACK_HEIGHT),
		Position = UDim2.new(1, -Row.Padding, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = self.Frame,
	})
	Util.corner(track, TRACK_HEIGHT / 2)
	self.Track = track

	self.TrackGradient = Instance.new("UIGradient")
	self.TrackGradient.Parent = track

	self.TrackStroke = Util.stroke(track, theme and theme:Get("Text") or Color3.new(1, 1, 1), 0.88, 1)

	local knob = Util.create("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(KNOB_SIZE, KNOB_SIZE),
		Position = UDim2.new(0, KNOB_INSET, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 250, 252),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = track,
	})
	Util.corner(knob, UDim.new(1, 0))
	self.Knob = knob

	-- A soft shadow under the knob gives it thickness.
	self.KnobShadow = Util.create("Frame", {
		Name = "Shadow",
		Size = UDim2.new(1, 2, 1, 2),
		Position = UDim2.new(0.5, 0, 0.5, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		ZIndex = -1,
		Parent = knob,
	})
	Util.corner(self.KnobShadow, UDim.new(1, 0))

	local travel = TRACK_WIDTH - KNOB_SIZE - KNOB_INSET * 2
	self.Travel = travel

	self.Spring = Spring.new(self.Value and 1 or 0, {
		Stiffness = 320,
		Damping = 26,
		OnUpdate = function(alpha)
			if self.Destroyed or not self.Knob then
				return
			end
			self.Knob.Position = UDim2.new(0, KNOB_INSET + travel * alpha, 0.5, 0)
			self.TrackGradient.Offset = Vector2.new(-0.18 * (1 - alpha), 0)
		end,
	})
	self.Spring:SetValue(self.Value and 1 or 0)

	self:_paint()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

function Toggle:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local on = self.Value

	local accent = theme:Get("Accent")
	local accent2 = theme:Get("Accent2")
	local surface2 = theme:Get("Surface2")

	self.TrackGradient.Color = ColorSequence.new({
		on and accent or surface2,
		on and accent2 or surface2,
	})
	self.TrackStroke.Color = on and Util.colorLerp(accent, theme:Get("Text"), 0.35) or theme:Get("Text")
	self.TrackStroke.Transparency = on and 0.42 or 0.9
	self.Knob.BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(236, 230, 234)

	if self.Hovered and not on then
		self.TrackGradient.Color = ColorSequence.new({
			Util.colorLerp(surface2, accent, 0.18),
			Util.colorLerp(surface2, accent2, 0.14),
		})
	end
end

-- Flips the switch. Called by clicks and by tests.
function Toggle:Toggle()
	self:SetValue(not self.Value)
end

function Toggle:SetValue(value, silent)
	value = value == true
	if self.Value == value then
		return
	end

	self.Value = value
	self:_paint()
	if self.Spring then
		self.Spring:SetTarget(value and 1 or 0)
	end

	if not silent then
		Util.try(self.Options.Callback, self)
	end
end

function Toggle:GetValue()
	return self.Value
end

function Toggle:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self.Spring then
		self.Spring:Destroy()
		self.Spring = nil
	end
	if self.Row then
		self.Row:Destroy()
		self.Row = nil
	end
	self.Frame = nil
	self.Label = nil
end

return Toggle
