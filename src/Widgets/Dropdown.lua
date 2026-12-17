-- Widgets/Dropdown.lua
-- Selector with a smoothly expanding option list. The list is a real child of
-- the row (not a floating menu), animated open with a Tween, and the chevron
-- rotates as one group so it never looks like a wobbly character.

local Tween = require("Anim/Tween")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Row = require("Widgets/Row")

local Dropdown = {}
Dropdown.__index = Dropdown

local OPTION_HEIGHT = 30
local LIST_GAP = 3
local LIST_PADDING = 5
local OPEN_DURATION = 0.22

function Dropdown.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	container = Util.container(container) or container
	local theme = options.Theme or container.Theme

	local items = options.Options or {}
	local state = options.State

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Items = items,
		Value = state,
		Open = false,
		Hovered = false,
		Destroyed = false,
	}, Dropdown)

	if self.Value == nil and options.Default then
		self.Value = options.Default
	end

	-- The outer frame grows with the list, so it belongs in the page flow.
	local frame = Util.create("Frame", {
		Name = options.Name or "Dropdown",
		Size = UDim2.new(1, 0, 0, Row.Heights.Control),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
	})
	container:add(frame)
	self.Frame = frame

	-- The header is a Row-like card, but the dropdown drives it directly so the
	-- whole row (label + value + chevron) stays one hit target.
	local header = Util.create("TextButton", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, Row.Heights.Control),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = theme and theme:Get("Surface") or Color3.fromRGB(35, 22, 30),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = frame,
	})
	Util.corner(header, Row.Radius)
	self.Header = header

	self.HeaderStroke = Util.stroke(
		header,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		theme and theme:Get("StrokeTransparency") or 0.86,
		1
	)

	self.Label = Util.create("TextLabel", {
		Name = "Label",
		Text = options.Name or "Dropdown",
		FontFace = Fonts.Body,
		TextSize = 14,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(0.5, -Row.Padding, 1, 0),
		Position = UDim2.fromOffset(Row.Padding, 0),
		Parent = header,
	})

	self.ValueLabel = Util.create("TextLabel", {
		Name = "Value",
		Text = self.Value ~= nil and tostring(self.Value) or "None",
		FontFace = Fonts.BodyBold,
		TextSize = 12,
		TextColor3 = theme and theme:Get("TextMuted") or Color3.fromRGB(196, 166, 176),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(0.5, -(Row.Padding + 36), 1, 0),
		Position = UDim2.new(1, -(Row.Padding + 22), 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		Parent = header,
	})

	local caret, caretGlyph = Util.caret(header, {
		Size = 13,
		Font = Fonts.Body,
		Color = theme and theme:Get("TextMuted") or Color3.new(1, 1, 1),
		Position = UDim2.new(1, -Row.Padding, 0.5, 0),
	})
	caret.Position = UDim2.new(1, -Row.Padding - 13, 0.5, 0)
	self.Caret = caret
	self.CaretGlyph = caretGlyph

	-- The list: a clipped wrapper that animates its own height, holding a
	-- self-sized card with one button per option.
	local wrapper = Util.create("Frame", {
		Name = "Wrapper",
		Size = UDim2.new(1, 0, 0, 0),
		Position = UDim2.new(0, 0, 0, Row.Heights.Control + 2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 2,
		Parent = frame,
	})
	self.Wrapper = wrapper

	local list = Util.create("Frame", {
		Name = "List",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme and theme:Get("Surface2") or Color3.fromRGB(48, 32, 42),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = wrapper,
	})
	Util.corner(list, Row.Radius)
	self.List = list
	self.ListStroke = Util.stroke(
		list,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		theme and theme:Get("StrokeTransparency") or 0.86,
		1
	)

	self.Content = require("Widgets/Container").attach(list, {
		Theme = theme,
		Padding = LIST_PADDING,
		Spacing = LIST_GAP,
	})

	function self._targetHeight()
		local count = #self.Items
		if count == 0 then
			return LIST_PADDING * 2
		end
		return LIST_PADDING * 2 + count * OPTION_HEIGHT + (count - 1) * LIST_GAP
	end

	header.MouseEnter:Connect(function()
		self.Hovered = true
		self:_paintHeader()
	end)
	header.MouseLeave:Connect(function()
		self.Hovered = false
		self:_paintHeader()
	end)
	header.Activated:Connect(function()
		self:SetOpen(not self.Open)
	end)

	self:_rebuild()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paintHeader()
			self:_paintList()
		end)
	end

	return self
end

function Dropdown:_paintHeader()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local surface = theme:Get("Surface")
	local active = self.Hovered or self.Open

	self.Header.BackgroundColor3 = active
			and Util.colorLerp(surface, theme:Get("Accent"), 0.1)
		or surface
	self.HeaderStroke.Color = active and theme:Get("Accent") or theme:Get("Stroke")
	self.HeaderStroke.Transparency = active and 0.6 or theme:Get("StrokeTransparency")
	self.Label.TextColor3 = theme:Get("Text")
	self.ValueLabel.TextColor3 = active and theme:Get("Text") or theme:Get("TextMuted")
	self.CaretGlyph.TextColor3 = active and theme:Get("Accent") or theme:Get("TextMuted")
end

function Dropdown:_paintList()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	self.List.BackgroundColor3 = theme:Get("Surface2")
	self.ListStroke.Color = theme:Get("Stroke")
	for _, option in ipairs(self.Content.Items) do
		local selected = option:GetAttribute("Selected") == true
		option.TextColor3 = selected and theme:Get("Accent") or theme:Get("Text")
	end
end

-- Recreates the option buttons from self.Items, keeping the list open/closed.
function Dropdown:_rebuild()
	if self.Destroyed then
		return
	end
	local theme = self.Theme

	self.Content:clear()

	for index, item in ipairs(self.Items) do
		local option = Util.create("TextButton", {
			Name = "Option" .. index,
			Text = tostring(item),
			FontFace = Fonts.Body,
			TextSize = 13,
			TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),
		})
		Util.corner(option, 7)
		Util.pad(option, UDim.new(0, 0), UDim.new(0, 9), UDim.new(0, 0), UDim.new(0, 9))

		option:SetAttribute("Selected", self.Value == item)

		option.MouseEnter:Connect(function()
			if self.Destroyed then
				return
			end
			Tween.hover(option, {
				BackgroundTransparency = 0,
				BackgroundColor3 = Util.colorLerp(
					self.Theme:Get("Surface2"),
					self.Theme:Get("Accent"),
					0.22
				),
			})
		end)
		option.MouseLeave:Connect(function()
			if self.Destroyed then
				return
			end
			Tween.hover(option, { BackgroundTransparency = 1 })
		end)
		option.Activated:Connect(function()
			if self.Destroyed then
				return
			end
			self:SetValue(item)
			self:SetOpen(false)
		end)

		self.Content:add(option)
	end

	if self.Open then
		self.Wrapper.Size = UDim2.new(1, 0, 0, self._targetHeight())
		self.Frame.Size = UDim2.new(1, 0, 0, Row.Heights.Control + 2 + self._targetHeight())
	end
end

function Dropdown:SetOpen(open)
	if self.Destroyed or self.Open == open then
		return
	end
	self.Open = open

	local height = open and self._targetHeight() or 0
	if open then
		self.Wrapper.Visible = true
	end

	self.Frame.Size = UDim2.new(1, 0, 0, Row.Heights.Control + 2 + height)
	Tween.play(self.Wrapper, { Size = UDim2.new(1, 0, 0, height) }, OPEN_DURATION, "Quart", "Out")
	Tween.play(self.Caret, { Rotation = open and 180 or 0 }, OPEN_DURATION + 0.06, "Back", "Out")
	self:_paintHeader()

	if not open then
		task.delay(OPEN_DURATION + 0.02, function()
			if not self.Destroyed and not self.Open and self.Wrapper then
				self.Wrapper.Visible = false
			end
		end)
	end
end

function Dropdown:ToggleOpen()
	self:SetOpen(not self.Open)
end

function Dropdown:SetValue(value, silent)
	self.Value = value
	if self.ValueLabel then
		self.ValueLabel.Text = value ~= nil and tostring(value) or "None"
	end

	for _, option in ipairs(self.Content.Items) do
		option:SetAttribute("Selected", option.Text == tostring(value))
	end
	self:_paintList()

	if not silent then
		Util.try(self.Options.Callback, self, value)
	end
end

function Dropdown:GetValue()
	return self.Value
end

function Dropdown:SetOptions(items)
	self.Items = items or {}
	if self.Value == nil and self.Items[1] ~= nil then
		self.Value = self.Items[1]
		self.ValueLabel.Text = tostring(self.Value)
	end
	self:_rebuild()
end

function Dropdown:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self.Content then
		self.Content:clear()
		self.Content = nil
	end
	if self.Frame then
		self.Frame:Destroy()
		self.Frame = nil
	end
	self.Header = nil
	self.Label = nil
end

return Dropdown
