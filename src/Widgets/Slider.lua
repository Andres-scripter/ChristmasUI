-- Widgets/Slider.lua
-- Card row with a gradient track, a draggable knob and a live readout.
--
-- The bar is drawn with two inner frames and the knob is driven by a spring, so
-- dragging feels weighted. Clicking anywhere on the track jumps there and the
-- drag continues from the cursor, exactly like a native slider.

local UserInputService = game:GetService("UserInputService")
local Spring = require("Anim/Spring")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Row = require("Widgets/Row")

local Slider = {}
Slider.__index = Slider

local TRACK_HEIGHT = 6
local KNOB_SIZE = 14

function Slider.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or container.Theme

	local min = options.Min or 0
	local max = options.Max or 100
	if max < min then
		min, max = max, min
	end

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Min = min,
		Max = max,
		Decimals = options.Decimals == nil and 0 or options.Decimals,
		Suffix = options.Suffix or "",
		Value = options.State or min,
		Dragging = false,
		Hovered = false,
		Destroyed = false,
	}, Slider)

	self.Row = Row.new(container, {
		Name = options.Name or "Slider",
		Description = options.Description,
		Theme = theme,
		Height = Row.Heights.Tall,
		Clickable = false,
	})
	self.Frame = self.Row.Frame
	self.Label = self.Row.Label

	self.ValueLabel = Util.create("TextLabel", {
		Name = "Value",
		Text = "",
		FontFace = Fonts.Mono,
		TextSize = 12,
		TextColor3 = theme and theme:Get("TextMuted") or Color3.fromRGB(196, 166, 176),
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 90, 0, 16),
		Position = UDim2.new(1, -Row.Padding, 0, 7),
		AnchorPoint = Vector2.new(1, 0),
		Parent = self.Frame,
	})

	-- The 24px-tall hit area spans the row so the whole strip is draggable.
	local hit = Util.create("Frame", {
		Name = "Hit",
		Size = UDim2.new(1, -(Row.Padding * 2), 0, 24),
		Position = UDim2.fromOffset(Row.Padding, 28),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		Parent = self.Frame,
	})
	self.Hit = hit

	local track = Util.create("Frame", {
		Name = "Track",
		Size = UDim2.new(1, 0, 0, TRACK_HEIGHT),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = theme and theme:Get("Surface2") or Color3.fromRGB(48, 32, 42),
		BorderSizePixel = 0,
		Parent = hit,
	})
	Util.corner(track, TRACK_HEIGHT / 2)
	self.Track = track

	self.TrackStroke = Util.stroke(track, theme and theme:Get("Stroke") or Color3.new(1, 1, 1), 0.94, 1)

	local fill = Util.create("Frame", {
		Name = "Fill",
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = track,
	})
	Util.corner(fill, TRACK_HEIGHT / 2)
	self.Fill = fill
	self.FillGradient = Util.gradient(fill, {
		theme and theme:Get("Accent") or Color3.fromRGB(255, 76, 94),
		theme and theme:Get("Accent2") or Color3.fromRGB(56, 214, 148),
	}, 0)

	-- A soft glow riding the front of the fill: ties the fill to the knob.
	local glow = Util.create("Frame", {
		Name = "Glow",
		Size = UDim2.new(0, 18, 0, 18),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = theme and theme:Get("Accent2") or Color3.fromRGB(56, 214, 148),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = fill,
	})
	Util.corner(glow, UDim.new(1, 0))
	self.Glow = glow

	local knob = Util.create("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(KNOB_SIZE, KNOB_SIZE),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 250, 252),
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = hit,
	})
	Util.corner(knob, UDim.new(1, 0))
	Util.stroke(knob, Color3.new(0, 0, 0), 0.82, 1)
	self.Knob = knob

	self.KnobScale = Util.create("UIScale", { Scale = 1, Parent = knob })

	-- Knob position lives in one place: an alpha driven by the spring.
	self.Spring = Spring.new(0, {
		Stiffness = 340,
		Damping = 30,
		OnUpdate = function(alpha)
			if self.Destroyed or not self.Knob then
				return
			end
			self.Fill.Size = UDim2.new(alpha, 0, 1, 0)
			self.Knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		end,
	})

	-- The range is read off the slider, not captured: SetRange can change it
	-- after construction, and the knob has to follow the new bounds.
	local function alphaOf(value)
		local low, high = self.Min, self.Max
		if high == low then
			return 0
		end
		return Util.clamp((value - low) / (high - low), 0, 1)
	end

	local function quantize(value)
		value = Util.clamp(value, self.Min, self.Max)
		if self.Decimals <= 0 then
			return math.floor(value + 0.5)
		end
		return Util.round(value, self.Decimals)
	end

	local function setValue(value, silent, animate)
		local previous = self.Value
		value = quantize(value)
		self.Value = value

		local alpha = alphaOf(value)
		if animate == false then
			self.Spring:SetValue(alpha)
			self.Fill.Size = UDim2.new(alpha, 0, 1, 0)
			self.Knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		else
			self.Spring:SetTarget(alpha)
		end

		self.ValueLabel.Text = Util.formatNumber(value, self.Decimals) .. self.Suffix

		if not silent and previous ~= value then
			Util.try(options.Callback, self, value)
		end
	end
	self._setValue = setValue

	local function valueFromInput(input)
		local width = self.Track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local alpha = Util.clamp((input.Position.X - self.Track.AbsolutePosition.X) / width, 0, 1)
		setValue(self.Min + (self.Max - self.Min) * alpha, false, false)
	end

	hit.InputBegan:Connect(function(input)
		if self.Destroyed or not Util.isPress(input) then
			return
		end
		self.Dragging = true
		self:_paint()
		valueFromInput(input)
	end)

	hit.MouseEnter:Connect(function()
		self.Hovered = true
		self:_paint()
	end)

	hit.MouseLeave:Connect(function()
		self.Hovered = false
		self:_paint()
	end)

	self._changedConnection = UserInputService.InputChanged:Connect(function(input)
		if not self.Dragging or self.Destroyed then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			valueFromInput(input)
		end
	end)

	self._endedConnection = UserInputService.InputEnded:Connect(function(input)
		if self.Dragging and Util.isPress(input) then
			self.Dragging = false
			self:_paint()
		end
	end)

	self:_paint()
	setValue(self.Value, true, false)

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

function Slider:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local active = self.Hovered or self.Dragging

	self.Label.TextColor3 = theme:Get("Text")
	self.ValueLabel.TextColor3 = active and theme:Get("Text") or theme:Get("TextMuted")
	self.Track.BackgroundColor3 = theme:Get("Surface2")
	self.TrackStroke.Color = theme:Get("Stroke")
	self.FillGradient.Color = ColorSequence.new({ theme:Get("Accent"), theme:Get("Accent2") })

	local scale = active and 1.18 or 1
	if self.KnobScale then
		self.KnobScale.Scale = scale
	end
	self.Glow.BackgroundTransparency = self.Dragging and 0.62 or 0.84
	self.Glow.BackgroundColor3 = theme:Get("Accent2")
end

function Slider:SetValue(value, silent)
	self._setValue(value, silent)
end

function Slider:GetValue()
	return self.Value
end

-- Sets the bounds, clamping the current value into the new range.
function Slider:SetRange(minimum, maximum)
	if maximum < minimum then
		minimum, maximum = maximum, minimum
	end
	self.Min, self.Max = minimum, maximum
	self._setValue(self.Value, true)
end

function Slider:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._changedConnection then
		self._changedConnection:Disconnect()
		self._changedConnection = nil
	end
	if self._endedConnection then
		self._endedConnection:Disconnect()
		self._endedConnection = nil
	end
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

return Slider
