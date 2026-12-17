-- Widgets/Section.lua
-- Collapsible group with an animated caret and a smooth height collapse.
--
-- Heights are measured from the content while it is still automatic, then
-- tweened, then handed back to AutomaticSize. That is the only way to get a
-- glitch-free collapse in Roblox without a custom layout.

local RunService = game:GetService("RunService")
local Container = require("Widgets/Container")
local Creator = require("Widgets/Creator")
local Tween = require("Anim/Tween")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Section = {}
Section.__index = Section

local DURATION = 0.24

function Section.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	container = Util.container(container) or container
	local theme = options.Theme or container.Theme

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Expanded = options.Collapsed ~= true,
		Destroyed = false,
	}, Section)

	local outer = Util.create("Frame", {
		Name = "Section",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
	})
	container:add(outer)
	self.Outer = outer

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.Padding = UDim.new(0, 6)
	layout.Parent = outer
	self.Layout = layout

	local header = Util.create("TextButton", {
		Name = "Header",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 1,
		Parent = outer,
	})
	self.Header = header

	-- Hover wash behind the header, so the group reads as one clickable band.
	self.Wash = Util.create("Frame", {
		Name = "Wash",
		Size = UDim2.new(1, 8, 1, 4),
		Position = UDim2.fromOffset(-4, -2),
		BackgroundColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = header,
	})
	Util.corner(self.Wash, 8)

	local caret = Util.caret(header, {
		Size = 12,
		Font = Fonts.Body,
		Color = theme and theme:Get("TextMuted") or Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(2, 14),
	})
	caret.LayoutOrder = 0
	self.Caret = caret
	self.CaretGlyph = caret.Glyph

	self.Dot = Util.create("Frame", {
		Name = "Dot",
		Size = UDim2.fromOffset(5, 5),
		Position = UDim2.fromOffset(26, 14),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = theme and theme:Get("Accent") or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = header,
	})
	Util.corner(self.Dot, UDim.new(1, 0))

	self.Title = Util.create("TextLabel", {
		Name = "Title",
		Text = string.upper(options.Name or "Section"),
		FontFace = Fonts.BodyBold,
		TextSize = 11,
		TextColor3 = theme and theme:Get("TextMuted") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -110, 1, 0),
		Position = UDim2.fromOffset(38, 0),
		Parent = header,
	})
	-- A little letter spacing imitation: a wider tracking via a second glyph
	-- is overkill, so the caps text plus weight carries it.
	self.Title.Size = UDim2.new(1, -60, 1, 0)

	-- A hairline that fades out to the right, under the header.
	self.Line = Util.create("Frame", {
		Name = "Line",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		Parent = outer,
	})
	Util.fadeGradient(
		self.Line,
		theme and theme:Get("Accent") or Color3.new(1, 1, 1),
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		1
	)

	local wrapper = Util.create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = 3,
		Parent = outer,
	})
	self.Wrapper = wrapper

	self.Content = Container.new(wrapper, {
		Theme = theme,
		PaddingTop = 4,
		PaddingBottom = 4,
		Spacing = 8,
		LayoutOrder = 1,
	})

	Creator.mixin(self)

	if not self.Expanded then
		wrapper.AutomaticSize = Enum.AutomaticSize.None
		wrapper.Size = UDim2.new(1, 0, 0, 0)
		wrapper.Visible = false
		caret.Rotation = -90
	end

	header.Activated:Connect(function()
		self:SetExpanded(not self.Expanded)
	end)
	header.MouseEnter:Connect(function()
		self:_setWash(0.94)
	end)
	header.MouseLeave:Connect(function()
		self:_setWash(1)
	end)

	self:_paint()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paint()
		end)
	end

	return self
end

function Section:_setWash(transparency)
	if not self.Wash then
		return
	end
	Tween.hover(self.Wash, { BackgroundTransparency = transparency }, 0.16)
end

function Section:_paint()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	self.Title.TextColor3 = theme:Get("TextMuted")
	self.CaretGlyph.TextColor3 = theme:Get("TextMuted")
	self.Dot.BackgroundColor3 = theme:Get("Accent")
	self.Line.BackgroundColor3 = theme:Get("Stroke")
	self.Wash.BackgroundColor3 = theme:Get("Text")
end

function Section:SetExpanded(expanded)
	if self.Destroyed or self.Expanded == expanded then
		return
	end
	self.Expanded = expanded

	local wrapper = self.Wrapper
	local caret = self.Caret
	if not wrapper then
		return
	end

	if caret then
		Tween.play(caret, { Rotation = expanded and 0 or -90 }, DURATION, "Back", "Out")
	end
	if self.Title then
		Tween.play(self.Title, { TextColor3 = expanded and self.Theme:Get("Text") or self.Theme:Get("TextMuted") }, DURATION, "Quad", "Out")
	end

	if expanded then
		wrapper.Visible = true
		wrapper.AutomaticSize = Enum.AutomaticSize.Y
		wrapper.Size = UDim2.new(1, 0, 0, 0)

		-- Let the automatic layout compute the natural height, then animate to it.
		task.spawn(function()
			RunService.Heartbeat:Wait()
			if self.Destroyed or not self.Expanded or not wrapper.Parent then
				return
			end

			local target = wrapper.AbsoluteSize.Y
			wrapper.AutomaticSize = Enum.AutomaticSize.None
			wrapper.Size = UDim2.new(1, 0, 0, target)
			Tween.play(wrapper, { Size = UDim2.new(1, 0, 0, target) }, DURATION, "Quart", "Out")

			task.delay(DURATION + 0.05, function()
				if not self.Destroyed and self.Expanded and wrapper.Parent then
					wrapper.AutomaticSize = Enum.AutomaticSize.Y
					wrapper.Size = UDim2.new(1, 0, 0, 0)
				end
			end)
		end)
	else
		-- Anchor the height before it is animated, so a section that was never
		-- measured (or was just expanded) still collapses to nothing.
		local target = wrapper.AbsoluteSize.Y
		wrapper.AutomaticSize = Enum.AutomaticSize.None
		wrapper.Size = UDim2.new(1, 0, 0, target)

		if target <= 0 then
			wrapper.Visible = false
			return
		end

		Tween.play(wrapper, { Size = UDim2.new(1, 0, 0, 0) }, DURATION - 0.04, "Quart", "Out")

		task.delay(DURATION, function()
			if not self.Destroyed and not self.Expanded and wrapper.Parent then
				wrapper.Visible = false
			end
		end)
	end
end

function Section:Toggle()
	self:SetExpanded(not self.Expanded)
end

function Section:Destroy()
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
	if self.Outer then
		self.Outer:Destroy()
		self.Outer = nil
	end
end

return Section
