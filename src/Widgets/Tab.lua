-- Widgets/Tab.lua
-- A page: a scrolling frame with the shared vertical widget layout. The tab
-- button itself is built by the window so it can live in the tab bar.

local Container = require("Widgets/Container")
local Creator = require("Widgets/Creator")
local Tween = require("Anim/Tween")
local Util = require("Core/Util")

local Tab = {}
Tab.__index = Tab

local FADE_IN = 0.24

function Tab.new(window, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or window.Theme

	local self = setmetatable({
		Window = window,
		Theme = theme,
		Name = options.Name or "Tab",
		Icon = options.Icon,
		Active = false,
		Destroyed = false,
	}, Tab)

	-- The page is wrapped so the fade-in can move the content without touching
	-- the scroll frame itself, which would fight with the scroll position.
	local page = Util.create("ScrollingFrame", {
		Name = self.Name,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme and theme:Get("Accent") or Color3.new(1, 1, 1),
		ScrollBarImageTransparency = 0.35,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ScrollingEnabled = true,
		Active = true,
		Parent = window.Content,
	})
	self.Page = page

	self.Content = Container.attach(page, {
		Theme = theme,
		PaddingTop = 14,
		PaddingBottom = 18,
		PaddingLeft = 14,
		PaddingRight = 10,
		Spacing = 8,
	})

	Creator.mixin(self)

	if theme then
		self._themeConnection = theme:Subscribe(function()
			if self.Destroyed or not self.Page then
				return
			end
			self.Page.ScrollBarImageColor3 = theme:Get("Accent")
		end)
	end

	return self
end

function Tab:Show()
	if self.Destroyed or not self.Page then
		return
	end
	self.Active = true
	self.Page.Visible = true
	self.Page.ScrollBarImageTransparency = 0.35

	-- A short settle: the scroll content slides up 8px into place. The tween is
	-- on the scroller itself, because its children are laid out by the list and
	-- moving one of them would be overwritten.
	self.Page.Position = UDim2.fromOffset(0, 8)
	Tween.play(self.Page, { Position = UDim2.fromOffset(0, 0) }, FADE_IN, "Quart", "Out")
end

function Tab:Hide()
	if not self.Page then
		return
	end
	self.Active = false
	self.Page.Visible = false
end

-- Scrolls the page to the top, used when a tab is re-selected.
function Tab:ScrollToTop()
	if self.Page then
		self.Page.CanvasPosition = Vector2.new(0, 0)
	end
end

function Tab:Destroy()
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
	if self.TabButton then
		self.TabButton:Destroy()
		self.TabButton = nil
	end
	if self.Page then
		self.Page:Destroy()
		self.Page = nil
	end
	self.Active = false
end

return Tab
