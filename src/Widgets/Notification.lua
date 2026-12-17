-- Widgets/Notification.lua
-- Sliding toast with a draining progress bar. Stacks in the UI's overlay host,
-- slides in from the right with a soft overshoot, pauses its drain on hover and
-- collapses its slot on the way out so the stack never jumps.

local Tween = require("Anim/Tween")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Notification = {}
Notification.__index = Notification

local SLIDE_OFFSET = 360

-- kind -> which theme token colours the icon and bar
local KINDS = {
	info = "Accent",
	success = "Success",
	warn = "Warn",
	danger = "Danger",
}

function Notification.new(ui, options)
	options = type(options) == "string" and { Title = options } or options or {}
	local theme = options.Theme or ui.Theme
	local colorKey = KINDS[options.Kind or "info"] or "Accent"
	local hasBody = options.Body ~= nil

	local self = setmetatable({
		UI = ui,
		Theme = theme,
		Options = options,
		ColorKey = colorKey,
		Duration = options.Duration or 4,
		Destroyed = false,
		Remaining = options.Duration or 4,
	}, Notification)

	ui.NotificationOrder = (ui.NotificationOrder or 0) + 1

	local holderHeight = hasBody and 72 or 56

	local wrapper = Util.create("Frame", {
		Name = "Notification",
		Size = UDim2.new(1, 0, 0, holderHeight),
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		BorderSizePixel = 0,
		LayoutOrder = ui.NotificationOrder,
		Parent = ui.Host,
	})
	self.Wrapper = wrapper
	self.Height = holderHeight

	local card = Util.create("Frame", {
		Name = "Card",
		Size = UDim2.new(1, 0, 0, holderHeight),
		Position = UDim2.fromOffset(SLIDE_OFFSET, 0),
		BackgroundColor3 = theme and theme:Get("Surface") or Color3.fromRGB(35, 22, 30),
		BorderSizePixel = 0,
		Parent = wrapper,
	})
	self.Card = card
	Util.corner(card, 12)

	self.Stroke = Util.stroke(
		card,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		theme and theme:Get("StrokeTransparency") or 0.86,
		1
	)

	-- A 3px kind-coloured rail on the left edge.
	self.Rail = Util.create("Frame", {
		Name = "Rail",
		Size = UDim2.new(0, 3, 1, -20),
		Position = UDim2.fromOffset(0, 10),
		BackgroundColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	})
	Util.corner(self.Rail, UDim.new(1, 0))

	self.Icon = Util.create("TextLabel", {
		Name = "Icon",
		Text = options.Icon or "❄",
		FontFace = Fonts.Glyph,
		TextSize = 16,
		TextColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.fromOffset(11, hasBody and 10 or 14),
		Parent = card,
	})

	self.TitleLabel = Util.create("TextLabel", {
		Name = "Title",
		Text = options.Title or "Merry Christmas",
		FontFace = Fonts.BodyBold,
		TextSize = 13,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = hasBody and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -110, 0, hasBody and 16 or holderHeight),
		Position = UDim2.fromOffset(45, hasBody and 11 or 0),
		Parent = card,
	})

	if hasBody then
		self.BodyLabel = Util.create("TextLabel", {
			Name = "Body",
			Text = options.Body,
			FontFace = Fonts.Body,
			TextSize = 11,
			TextColor3 = theme and theme:Get("TextMuted") or Color3.fromRGB(196, 166, 176),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -60, 0, 32),
			Position = UDim2.fromOffset(45, 29),
			Parent = card,
		})
	end

	-- Close affordance, so a toast is never in the way.
	self.CloseButton = Util.create("TextButton", {
		Name = "Close",
		Text = "✕",
		FontFace = Fonts.Glyph,
		TextSize = 11,
		TextColor3 = theme and theme:Get("TextDim") or Color3.fromRGB(140, 114, 124),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(1, -8, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		Parent = card,
	})
	self.CloseButton.Activated:Connect(function()
		self:Destroy()
	end)
	self.CloseButton.MouseEnter:Connect(function()
		if self.CloseButton then
			self.CloseButton.TextColor3 = self.Theme:Get("Text")
		end
	end)
	self.CloseButton.MouseLeave:Connect(function()
		if self.CloseButton then
			self.CloseButton.TextColor3 = self.Theme:Get("TextDim")
		end
	end)

	self.Bar = Util.create("Frame", {
		Name = "Progress",
		Size = UDim2.new(1, -18, 0, 2),
		Position = UDim2.new(0, 9, 1, -6),
		BackgroundColor3 = theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	})
	Util.corner(self.Bar, 1)
	self.BarGradient = Util.gradient(self.Bar, {
		theme and theme:Get(colorKey) or Color3.new(1, 1, 1),
		theme and theme:Get("Accent2") or Color3.fromRGB(56, 214, 148),
	}, 0)

	-- Hook over the card: the drain finishes on a timer we own, because the
	-- bar's size is also being animated.
	self:_startDrain()

	self:CloseButtonHide()

	card.MouseEnter:Connect(function()
		if self.Destroyed then
			return
		end
		self:_pauseDrain()
		self:CloseButtonShow()
	end)

	card.MouseLeave:Connect(function()
		if self.Destroyed then
			return
		end
		self:_resumeDrain()
		self:CloseButtonHide()
	end)

	Tween.play(card, { Position = UDim2.fromOffset(0, 0) }, 0.4, "Back", "Out")

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

-- The drain finishes on a timer we own, because the bar's size is also being
-- animated. Hovering pauses both, so a toast never vanishes while it is read.
function Notification:_startDrain(remaining)
	local duration = math.max(0.2, remaining or self.Duration)
	self.Remaining = duration
	self._pausedAt = nil

	self.Bar.Size = UDim2.new(1, -18, 0, 2)
	self._drain = Tween.play(self.Bar, { Size = UDim2.new(0, 0, 0, 2) }, duration, "Linear", "Out")

	self._drainToken = (self._drainToken or 0) + 1
	local token = self._drainToken
	task.delay(duration, function()
		if not self.Destroyed and not self.Paused and self._drainToken == token then
			self:Destroy()
		end
	end)
end

function Notification:_pauseDrain()
	if self.Paused or self.Destroyed then
		return
	end
	self.Paused = true
	self._pausedAt = os.clock()
	-- A token bump invalidates the pending destroy without touching the bar.
	self._drainToken = (self._drainToken or 0) + 1
	Tween.stop(self._drain)
end

function Notification:_resumeDrain()
	if not self.Paused or self.Destroyed then
		return
	end
	self.Paused = false
	local pausedFor = os.clock() - (self._pausedAt or os.clock())
	self.Remaining = math.max(0.6, self.Remaining - pausedFor)
	self:_startDrain(self.Remaining)
end

function Notification:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local color = theme:Get(self.ColorKey)

	if self.Card then
		self.Card.BackgroundColor3 = theme:Get("Surface")
	end
	self.Stroke.Color = theme:Get("Stroke")
	self.Stroke.Transparency = theme:Get("StrokeTransparency")
	self.TitleLabel.TextColor3 = theme:Get("Text")
	if self.BodyLabel then
		self.BodyLabel.TextColor3 = theme:Get("TextMuted")
	end
	if self.Icon then
		self.Icon.TextColor3 = color
	end
	self.Rail.BackgroundColor3 = color
	self.BarGradient.Color = ColorSequence.new({ color, theme:Get("Accent2") })
end

function Notification:SetTitle(text)
	if self.TitleLabel then
		self.TitleLabel.Text = text
	end
end

-- The close glyph only shows on hover, so a resting toast stays uncluttered.
function Notification:CloseButtonShow()
	if self.CloseButton then
		self.CloseButton.TextTransparency = 0
	end
end

function Notification:CloseButtonHide()
	if self.CloseButton then
		self.CloseButton.TextTransparency = 1
	end
end

function Notification:Destroy(immediate)
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end

	local list = self.UI and self.UI.Notifications
	if list then
		for index = #list, 1, -1 do
			if list[index] == self then
				table.remove(list, index)
				break
			end
		end
	end

	local wrapper = self.Wrapper
	local card = self.Card
	local height = self.Height
	self.Wrapper = nil
	self.Card = nil

	if not wrapper then
		return
	end

	if immediate or not card then
		wrapper:Destroy()
		return
	end

	Tween.play(card, { Position = UDim2.fromOffset(SLIDE_OFFSET, 0) }, 0.24, "Quart", "In")
	local collapse = Tween.play(wrapper, { Size = UDim2.new(1, 0, 0, 0) }, 0.28, "Quart", "Out")
	if collapse then
		collapse.Completed:Once(function()
			pcall(function()
				wrapper:Destroy()
			end)
		end)
	else
		wrapper:Destroy()
	end
end

return Notification
