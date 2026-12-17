-- Widgets/Window.lua
-- The main window: candy-cane top border, shimmering title, twinkling lights,
-- a spring-driven tab indicator, inertial dragging and a silky minimize.
--
-- Layout stack (bottom to top, all children of Body):
--   Gradient   body wash
--   Header     40px, drag surface, title + controls
--   TabBar     tabs + sliding indicator
--   Content    the page area, one ScrollingFrame per tab

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Spring = require("Anim/Spring")
local Tween = require("Anim/Tween")
local Fx = require("Anim/Fx")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Tab = require("Widgets/Tab")

local Window = {}
Window.__index = Window

local HEADER_HEIGHT = 42
local TAB_HEIGHT = 36
local STRIPE_HEIGHT = 3
local TITLE_AREA = STRIPE_HEIGHT + HEADER_HEIGHT

local MIN_WIDTH = 340
local MIN_HEIGHT = 220

function Window.new(ui, options)
	options = options or {}
	local theme = options.Theme or ui.Theme
	local viewport = ui:Viewport()

	local size = options.Size or Vector2.new(620, 480)
	-- Never open larger than the screen it is opening on.
	local width = math.clamp(size.X, MIN_WIDTH, math.max(MIN_WIDTH, viewport.X - 24))
	local height = math.clamp(size.Y, MIN_HEIGHT, math.max(MIN_HEIGHT, viewport.Y - 24))
	size = Vector2.new(width, height)

	local self = setmetatable({
		UI = ui,
		Theme = theme,
		Options = options,
		Title = options.Title or "Christmas UI",
		Subtitle = options.Subtitle,
		Size = size,
		Tabs = {},
		ActiveTab = nil,
		Minimized = false,
		Dragging = false,
		Destroyed = false,
	}, Window)

	self.Layer = ui.Root:Layer("Windows", 3)

	local x = options.X or math.floor((viewport.X - size.X) / 2)
	local y = options.Y or math.floor((viewport.Y - size.Y) / 2)
	x = Util.clamp(x, 8, math.max(8, viewport.X - size.X - 8))
	y = Util.clamp(y, 8, math.max(8, viewport.Y - size.Y - 8))

	-- Root of the window: holds the shadow, the glow and the body.
	self.Frame = Util.create("Frame", {
		Name = "Window",
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = UDim2.fromOffset(x, y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Layer,
	})

	self.Shadow = Fx.shadow(self.Frame, {
		Color = theme:Get("Shadow"),
		Strength = 0.22,
		Layers = 3,
		Offset = 14,
		Radius = 18,
		ZIndex = 0,
	})

	self.Body = Util.create("Frame", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme:Get("Background"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = self.Frame,
	})
	Util.corner(self.Body, 16)

	self.BodyGradient = Util.gradient(self.Body, {
		theme:Get("Background"),
		theme:Get("Background2"),
	}, 62)

	self.Stroke = Util.stroke(self.Body, theme:Get("Accent"), 0.72, 1.5)
	self.Glow = Fx.glow(self.Body, { Theme = theme, Stroke = self.Stroke, Speed = 1.6, Low = 0.82, High = 0.55 })

	-- Animated candy-cane border along the top edge. It is clipped by Body's
	-- corner radius, so the stripe follows the curve.
	self.Stripe = Fx.candy(self.Body, { Theme = theme, Height = STRIPE_HEIGHT, Speed = 0.34, ZIndex = 3 })

	-- Header
	self.Header = Util.create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		Position = UDim2.fromOffset(0, STRIPE_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 5,
		Parent = self.Body,
	})

	self.Icon = Util.create("TextLabel", {
		Name = "Icon",
		Text = options.Icon or "❄",
		FontFace = Fonts.Glyph,
		TextSize = 18,
		TextColor3 = theme:Get("Accent3"),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.fromOffset(14, 7),
		Parent = self.Header,
	})

	self.TitleLabel = Util.create("TextLabel", {
		Name = "Title",
		Text = self.Title,
		FontFace = Fonts.Display,
		TextSize = 18,
		TextColor3 = theme:Get("Text"),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = self.Subtitle and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -140, 0, self.Subtitle and 20 or HEADER_HEIGHT),
		Position = UDim2.fromOffset(46, self.Subtitle and 5 or 0),
		Parent = self.Header,
	})
	self.Shimmer = Fx.shimmer(self.TitleLabel, { Period = 4.2 })

	if self.Subtitle then
		self.SubtitleLabel = Util.create("TextLabel", {
			Name = "Subtitle",
			Text = self.Subtitle,
			FontFace = Fonts.Body,
			TextSize = 11,
			TextColor3 = theme:Get("TextMuted"),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -140, 0, 13),
			Position = UDim2.fromOffset(47, 25),
			Parent = self.Header,
		})
	end

	-- Fairy lights strung under the title.
	local lightsFrame = Util.create("Frame", {
		Name = "Lights",
		Size = UDim2.new(1, -28, 0, 5),
		Position = UDim2.new(0, 14, 1, -7),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Header,
	})
	self.Lights = Fx.lights(lightsFrame, { Theme = theme, Count = 12, Size = 4, Speed = 1.7, ZIndex = 6 })

	-- Window controls
	local controls = Util.create("Frame", {
		Name = "Controls",
		Size = UDim2.fromOffset(58, 24),
		Position = UDim2.new(1, -13, 0, 9),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Header,
	})
	self.Controls = controls

	local function controlButton(name, glyph, offsetX, callback, hoverColor)
		local button = Util.create("TextButton", {
			Name = name,
			Text = glyph,
			FontFace = Fonts.Glyph,
			TextSize = 13,
			TextColor3 = theme:Get("TextMuted"),
			AutoButtonColor = false,
			BackgroundColor3 = theme:Get("Surface2"),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.fromOffset(offsetX, 0),
			Parent = controls,
		})
		Util.corner(button, UDim.new(1, 0))

		local scale = Util.create("UIScale", { Scale = 1, Parent = button })

		button.MouseEnter:Connect(function()
			if self.Destroyed then
				return
			end
			Tween.hover(button, {
				BackgroundTransparency = 0,
				BackgroundColor3 = hoverColor or Util.colorLerp(theme:Get("Surface2"), theme:Get("Accent"), 0.4),
				TextColor3 = theme:Get("Text"),
			})
			Tween.play(scale, { Scale = 1.08 }, 0.18, "Back", "Out")
		end)
		button.MouseLeave:Connect(function()
			if self.Destroyed then
				return
			end
			Tween.hover(button, {
				BackgroundTransparency = 0.45,
				BackgroundColor3 = theme:Get("Surface2"),
				TextColor3 = theme:Get("TextMuted"),
			})
			Tween.play(scale, { Scale = 1 }, 0.18, "Back", "Out")
		end)
		button.InputBegan:Connect(function(input)
			if Util.isPress(input) then
				Tween.play(scale, { Scale = 0.9 }, 0.08, "Quad", "Out")
			end
		end)
		button.InputEnded:Connect(function(input)
			if Util.isPress(input) then
				Tween.play(scale, { Scale = 1.08 }, 0.2, "Back", "Out")
			end
		end)
		button.Activated:Connect(function()
			Util.try(callback)
		end)

		return button
	end

	self.MinimizeButton = controlButton("Minimize", "–", 0, function()
		self:ToggleMinimize()
	end)
	self.CloseButton = controlButton("Close", "✕", 32, function()
		self:Close()
	end, theme:Get("Danger"))

	-- Tab bar
	self.TabBar = Util.create("Frame", {
		Name = "TabBar",
		Size = UDim2.new(1, 0, 0, TAB_HEIGHT),
		Position = UDim2.fromOffset(0, TITLE_AREA),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = self.Body,
	})

	self.TabStrip = Util.create("Frame", {
		Name = "Strip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.TabBar,
	})

	local stripLayout = Instance.new("UIListLayout")
	stripLayout.FillDirection = Enum.FillDirection.Horizontal
	stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	stripLayout.Padding = UDim.new(0, 4)
	stripLayout.Parent = self.TabStrip

	Util.pad(self.TabStrip, UDim.new(0, 0), UDim.new(0, 14), UDim.new(0, 0), UDim.new(0, 12))

	self.TabLine = Util.create("Frame", {
		Name = "TabLine",
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.fromOffset(0, TAB_HEIGHT - 1),
		BackgroundColor3 = theme:Get("Stroke"),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = self.TabBar,
	})
	Util.fadeGradient(self.TabLine, theme:Get("Accent"), theme:Get("Stroke"), 0.7)
	self.TabLineGradient = self.TabLine:FindFirstChildOfClass("UIGradient")

	self.Indicator = Util.create("Frame", {
		Name = "Indicator",
		Size = UDim2.new(0, 0, 0, 2),
		Position = UDim2.new(0, 0, 1, -3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = self.TabBar,
	})
	Util.corner(self.Indicator, 1)
	self.IndicatorGradient = Util.gradient(self.Indicator, {
		theme:Get("Accent"),
		theme:Get("Accent2"),
	}, 0)

	-- The indicator glides between tabs instead of snapping.
	self.IndicatorSpring = Spring.new(Vector2.new(0, 0), {
		Stiffness = 300,
		Damping = 30,
		OnUpdate = function(value)
			if self.Destroyed or not self.Indicator then
				return
			end
			self.Indicator.Position = UDim2.new(0, value.X, 1, -3)
			self.Indicator.Size = UDim2.new(0, math.max(0, value.Y), 0, 2)
		end,
	})

	self.Content = Util.create("Frame", {
		Name = "Content",
		Size = UDim2.new(1, 0, 1, -(TITLE_AREA + TAB_HEIGHT)),
		Position = UDim2.fromOffset(0, TITLE_AREA + TAB_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = self.Body,
	})

	self:_bindDragging()
	self:_bindResize()

	self._themeConnection = theme:Subscribe(function()
		self:_paint()
	end)

	return self
end

-- Drag: the header pushes a spring target. The spring runs only while the
-- target is moving, so the window tracks the cursor without lag but still
-- eases into place on release.
function Window:_bindDragging()
	local dragOffset = Vector2.new(0, 0)
	local self_ = self

	local function startDrag(input)
		if self_.Destroyed or self_.Minimized then
			return
		end
		if not Util.isPress(input) then
			return
		end

		-- A press on the minimise/close buttons belongs to them, not a drag.
		if self_.Controls then
			local origin = self_.Controls.AbsolutePosition
			local size = self_.Controls.AbsoluteSize
			local mouse = input.Position
			if mouse.X >= origin.X - 4 and mouse.X <= origin.X + size.X + 4
				and mouse.Y >= origin.Y - 4 and mouse.Y <= origin.Y + size.Y + 4 then
				return
			end
		end

		local position = self_.Frame.AbsolutePosition
		self_.Dragging = true
		dragOffset = Vector2.new(input.Position.X - position.X, input.Position.Y - position.Y)

		if not self_.DragSpring then
			self_.DragSpring = Spring.new(Vector2.new(position.X, position.Y), {
				Stiffness = 900,
				Damping = 60,
				OnUpdate = function(value)
					if self_.Destroyed or not self_.Frame then
						return
					end
					self_.Frame.Position = UDim2.fromOffset(math.floor(value.X), math.floor(value.Y))
				end,
			})
		else
			self_.DragSpring:SetValue(Vector2.new(position.X, position.Y))
		end
	end

	self.Header.InputBegan:Connect(startDrag)

	self._changedConnection = UserInputService.InputChanged:Connect(function(input)
		if not self.Dragging or self.Destroyed or self.Minimized or not self.DragSpring then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end

		local viewport = self.UI:Viewport()
		local currentSize = self.Frame.AbsoluteSize
		local maxX = math.max(0, viewport.X - currentSize.X)
		local maxY = math.max(0, viewport.Y - math.min(currentSize.Y, 42))

		local targetX = Util.clamp(input.Position.X - dragOffset.X, 0, maxX)
		local targetY = Util.clamp(input.Position.Y - dragOffset.Y, 0, maxY)
		self.DragSpring:SetTarget(Vector2.new(targetX, targetY))
	end)

	self._endedConnection = UserInputService.InputEnded:Connect(function(input)
		if self.Dragging and Util.isPress(input) then
			self.Dragging = false
		end
	end)
end

-- Keeps the window on screen when the game window is resized, and re-measures
-- the tab indicator since its button may have moved.
function Window:_bindResize()
	self._camera = workspace.CurrentCamera
	if self._camera then
		self._resizeConnection = self._camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if self.Destroyed or not self.Frame then
				return
			end
			local viewport = self.UI:Viewport()
			local position = self.Frame.AbsolutePosition
			self.Frame.Position = UDim2.fromOffset(
				math.clamp(position.X, 0, math.max(0, viewport.X - self.Frame.AbsoluteSize.X)),
				math.clamp(position.Y, 0, math.max(0, viewport.Y - 42))
			)
			self:_placeIndicator(false)
		end)
	end
end

function Window:Tab(options)
	if self.Destroyed then
		return nil
	end
	local tab = Tab.new(self, options)
	self.Tabs[#self.Tabs + 1] = tab
	self:_createTabButton(tab, #self.Tabs)

	if not self.ActiveTab then
		self:SelectTab(tab)
	else
		self:_placeIndicator(false)
	end

	return tab
end

function Window:_createTabButton(tab, order)
	local theme = self.Theme

	local button = Util.create("TextButton", {
		Name = tostring(tab.Name) .. "Tab",
		Text = tab.Name,
		FontFace = Fonts.BodyBold,
		TextSize = 12,
		TextColor3 = theme:Get("TextMuted"),
		AutoButtonColor = false,
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = theme:Get("Surface2"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Size = UDim2.new(0, 0, 0, 26),
		Parent = self.TabStrip,
	})
	Util.corner(button, 7)
	Util.pad(button, UDim.new(0, 0), UDim.new(0, 12), UDim.new(0, 0), UDim.new(0, 12))

	button.MouseEnter:Connect(function()
		if self.Destroyed or self.ActiveTab == tab then
			return
		end
		Tween.hover(button, {
			BackgroundTransparency = 0.55,
			BackgroundColor3 = theme:Get("Surface3"),
			TextColor3 = theme:Get("Text"),
		})
	end)

	button.MouseLeave:Connect(function()
		if self.Destroyed or self.ActiveTab == tab then
			return
		end
		Tween.hover(button, { BackgroundTransparency = 1 })
		button.TextColor3 = theme:Get("TextMuted")
	end)

	button.Activated:Connect(function()
		if self.Destroyed then
			return
		end
		if self.ActiveTab == tab then
			tab:ScrollToTop()
			return
		end
		self:SelectTab(tab)
	end)

	tab.TabButton = button
	return button
end

function Window:SelectTab(tab, silent)
	if self.Destroyed or not tab or tab.Destroyed then
		return
	end

	if self.ActiveTab == tab then
		self:_placeIndicator(true)
		return
	end

	local previous = self.ActiveTab
	self.ActiveTab = tab
	local theme = self.Theme

	if previous then
		previous:Hide()
		if previous.TabButton then
			previous.TabButton.TextColor3 = theme:Get("TextMuted")
			previous.TabButton.BackgroundTransparency = 1
		end
	end

	tab:Show()
	if tab.TabButton then
		tab.TabButton.TextColor3 = theme:Get("Text")
	end

	-- The list layout may not have measured the new button this frame, so the
	-- first placement waits one heartbeat and the spring covers the rest.
	self:_placeIndicator(true)
	task.defer(function()
		if not self.Destroyed then
			self:_placeIndicator(true)
		end
	end)

	if not silent and self.Options.OnTabChanged then
		Util.try(self.Options.OnTabChanged, tab)
	end
end

-- Measures the active tab button and moves the indicator there. When the list
-- layout has not sized the button yet (new tab, same frame) it retries on the
-- next heartbeat instead of leaving the indicator stale.
function Window:_placeIndicator(animate, attempt)
	if self.Destroyed then
		return
	end
	local tab = self.ActiveTab
	if not tab or not tab.TabButton or not self.TabBar or not self.IndicatorSpring then
		return
	end

	local ok, x, width = pcall(function()
		local button = tab.TabButton
		local bar = self.TabBar
		return button.AbsolutePosition.X - bar.AbsolutePosition.X, button.AbsoluteSize.X
	end)

	if not ok or not x or not width or width <= 0 then
		attempt = attempt or 0
		if attempt < 3 then
			task.spawn(function()
				RunService.Heartbeat:Wait()
				if not self.Destroyed and self.ActiveTab == tab then
					self:_placeIndicator(animate, attempt + 1)
				end
			end)
		end
		return
	end

	local target = Vector2.new(x + 6, math.max(0, width - 12))
	if animate then
		self.IndicatorSpring:SetTarget(target)
	else
		self.IndicatorSpring:SetValue(target)
	end
end

function Window:SetTitle(text)
	self.Title = text
	if self.TitleLabel then
		self.TitleLabel.Text = text
	end
end

-- Moves the window, clamped to the screen. Cancels a drag in progress, so the
-- result is where the window ends up, not where the spring was heading.
function Window:SetPosition(x, y)
	if self.Destroyed or not self.Frame then
		return
	end
	local viewport = self.UI:Viewport()
	local size = self.Frame.AbsoluteSize
	local target = Vector2.new(
		Util.clamp(x or 0, 0, math.max(0, viewport.X - size.X)),
		Util.clamp(y or 0, 0, math.max(0, viewport.Y - math.min(size.Y, TITLE_AREA + 2)))
	)
	self.Dragging = false
	if self.DragSpring then
		self.DragSpring:SetValue(target)
	else
		self.Frame.Position = UDim2.fromOffset(math.floor(target.X), math.floor(target.Y))
	end
end

function Window:GetPosition()
	if not self.Frame then
		return Vector2.new(0, 0)
	end
	local position = self.Frame.Position
	return Vector2.new(position.X.Offset, position.Y.Offset)
end

function Window:SetSubtitle(text)
	self.Subtitle = text
	if self.SubtitleLabel then
		self.SubtitleLabel.Text = text
	end
end

function Window:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme

	if self.Body then
		self.Body.BackgroundColor3 = theme:Get("Background")
		self.BodyGradient.Color = ColorSequence.new({
			theme:Get("Background"),
			theme:Get("Background2"),
		})
	end

	if self.Stroke then
		self.Stroke.Color = theme:Get("Accent")
	end
	if self.Icon then
		self.Icon.TextColor3 = theme:Get("Accent3")
	end
	if self.TitleLabel then
		self.TitleLabel.TextColor3 = theme:Get("Text")
	end
	if self.SubtitleLabel then
		self.SubtitleLabel.TextColor3 = theme:Get("TextMuted")
	end
	if self.TabLine then
		self.TabLine.BackgroundColor3 = theme:Get("Stroke")
		-- The gradient is created once and its colour stops are updated: adding
		-- a new UIGradient on every repaint would leak one per theme change.
		if self.TabLineGradient then
			self.TabLineGradient.Color = ColorSequence.new({
				theme:Get("Accent"),
				theme:Get("Stroke"),
			})
		end
	end
	if self.IndicatorGradient then
		self.IndicatorGradient.Color = ColorSequence.new({ theme:Get("Accent"), theme:Get("Accent2") })
	end
	if self.CloseButton then
		self.CloseButton.BackgroundColor3 = theme:Get("Surface2")
		self.CloseButton.TextColor3 = theme:Get("TextMuted")
	end
	if self.MinimizeButton then
		self.MinimizeButton.BackgroundColor3 = theme:Get("Surface2")
		self.MinimizeButton.TextColor3 = theme:Get("TextMuted")
	end

	for _, tab in ipairs(self.Tabs) do
		local button = tab.TabButton
		if button then
			button.TextColor3 = (tab == self.ActiveTab) and theme:Get("Text") or theme:Get("TextMuted")
		end
	end
end

function Window:SetMinimized(minimized)
	if self.Destroyed or self.Minimized == minimized then
		return
	end
	self.Minimized = minimized

	local target = minimized and (TITLE_AREA + 2) or self.Size.Y
	Tween.play(self.Frame, { Size = UDim2.new(0, self.Size.X, 0, target) }, 0.34, "Quart", "Out")

	if self.MinimizeButton then
		-- The glyph swaps to a minus when expanded, so the button always shows
		-- the action that is coming next.
		self.MinimizeButton.Text = minimized and "+" or "–"
	end

	-- Hidden rather than left clipped: a collapsed window that still painted a
	-- scrolling page would keep doing layout work for nothing.
	if self.Content then
		self.Content.Visible = not minimized
	end
	if self.TabBar then
		self.TabBar.Visible = not minimized
	end
	if self.TabLine then
		self.TabLine.Visible = not minimized
	end
end

function Window:ToggleMinimize()
	self:SetMinimized(not self.Minimized)
end

function Window:SetVisible(visible)
	if self.Frame then
		self.Frame.Visible = visible
	end
end

function Window:Close()
	if self.Options.OnClose then
		Util.try(self.Options.OnClose, self)
	else
		self:Destroy()
	end
end

function Window:Destroy()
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
	if self._resizeConnection then
		self._resizeConnection:Disconnect()
		self._resizeConnection = nil
	end
	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end

	if self.Shimmer then
		self.Shimmer:Destroy()
		self.Shimmer = nil
	end
	if self.Lights then
		self.Lights:Destroy()
		self.Lights = nil
	end
	if self.Stripe then
		self.Stripe:Destroy()
		self.Stripe = nil
	end
	if self.Glow then
		self.Glow:Destroy()
		self.Glow = nil
	end
	if self.Shadow then
		self.Shadow:Destroy()
		self.Shadow = nil
	end
	if self.IndicatorSpring then
		self.IndicatorSpring:Destroy()
		self.IndicatorSpring = nil
	end
	if self.DragSpring then
		self.DragSpring:Destroy()
		self.DragSpring = nil
	end

	for _, tab in ipairs(self.Tabs) do
		pcall(function()
			tab:Destroy()
		end)
	end
	self.Tabs = {}

	if self.Frame then
		self.Frame:Destroy()
		self.Frame = nil
	end

	self.ActiveTab = nil
	self.Indicator = nil
	self.TabBar = nil
	self.TabStrip = nil
	self.Body = nil
	self.Content = nil
end

return Window
