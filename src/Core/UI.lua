-- Core/UI.lua
-- Public entry point. Owns the theme, the screen layers and the ambient
-- effects, and hands out windows and notifications.
--
-- Layers, back to front:
--   Backdrop 1  aurora veils + stars
--   Snow     2  falling flakes
--   Windows  3  every window
--   Overlay  5  notification host

local Maid = require("Core/Maid")
local Root = require("Core/Root")
local Theme = require("Theme/Theme")
local Snow = require("Anim/Snow")
local Stars = require("Anim/Stars")
local Aurora = require("Anim/Aurora")
local Fx = require("Anim/Fx")
local Util = require("Core/Util")
local Window = require("Widgets/Window")
local Notification = require("Widgets/Notification")

local UI = {}
UI.__index = UI

UI.Version = "2.0.0"

-- config = {
--   Theme = "candy",            preset name
--   Snow = true, Aurora = true, Stars = true,
--   SnowDensity = 70,           flakes on screen
--   StarCount = 60,
--   Name = "ChristmasUI",       ScreenGui name
--   DisplayOrder = 999,
-- }
function UI.new(config)
	config = config or {}

	local self = setmetatable({
		Maid = Maid.new(),
		Theme = Theme.new(config.Theme or "candy"),
		Windows = {},
		Notifications = {},
		NotificationOrder = 0,
		Destroyed = false,
		Config = config,
	}, UI)

	self.Root = Root.new(config)
	local backdrop = self.Root:Layer("Backdrop", 1)

	if config.Aurora ~= false then
		self.Aurora = Aurora.new(backdrop, self.Theme)
		self.Maid:add(self.Aurora)
	end

	if config.Stars ~= false then
		self.Stars = Stars.new(backdrop, {
			Count = config.StarCount or 60,
			Color = self.Theme:Get("Snow"),
			ZIndex = 2,
		})
		self.Maid:add(self.Stars)
	end

	if config.Snow ~= false then
		self.Snow = Snow.new(self.Root:Layer("Snow", 2), {
			Density = config.SnowDensity or 70,
			Wind = config.Wind,
			Color = self.Theme:Get("Snow"),
			Scale = config.SnowScale or 1,
		})
		self.Maid:add(self.Snow)
	end

	self.Maid:add(self.Theme:Subscribe(function()
		self:_repaintAmbient()
	end))

	-- Overlay host: every notification stacks here, top-right.
	self.Host = Util.create("Frame", {
		Name = "Notifications",
		Size = UDim2.new(0, 320, 1, -32),
		Position = UDim2.new(1, -16, 0, 16),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = self.Root:Layer("Overlay", 5),
	})

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, 10)
	layout.Parent = self.Host

	return self
end

function UI:_repaintAmbient()
	local snowColor = self.Theme:Get("Snow")
	if self.Snow then
		self.Snow:SetColor(snowColor)
	end
	if self.Stars then
		self.Stars:SetColor(snowColor)
	end
end

-- The usable screen area in pixels.
function UI:Viewport()
	return Util.viewport()
end

-- options = { Title = "My Script", Size = Vector2.new(620, 480), X, Y }
function UI:Window(options)
	if self.Destroyed then
		return nil
	end
	local window = Window.new(self, options or {})
	self.Windows[#self.Windows + 1] = window
	return window
end

-- options = { Title = "Done", Body = "...", Icon = "★", Kind = "success",
--             Duration = 4 }
function UI:Notify(options)
	if self.Destroyed then
		return nil
	end
	local notification = Notification.new(self, options or {})
	self.Notifications[#self.Notifications + 1] = notification
	return notification
end

-- Clears every toast at once, used on destroy and on script reload.
function UI:ClearNotifications()
	for index = #self.Notifications, 1, -1 do
		local notification = self.Notifications[index]
		pcall(function()
			notification:Destroy(true)
		end)
	end
	self.Notifications = {}
end

function UI:SetTheme(name)
	if self.Theme then
		self.Theme:Set(name)
	end
end

function UI:NextTheme(step)
	if self.Theme then
		return self.Theme:Next(step)
	end
	return nil
end

function UI:SetSnow(enabled)
	if self.Snow then
		self.Snow:SetEnabled(enabled == true)
	end
end

function UI:SetSnowDensity(density)
	if self.Snow then
		self.Snow:SetDensity(density)
	end
end

function UI:SetAurora(enabled)
	if self.Aurora then
		self.Aurora:SetVisible(enabled == true)
	end
end

function UI:SetAuroraIntensity(intensity)
	if self.Aurora then
		self.Aurora:SetIntensity(intensity)
	end
end

function UI:SetStars(enabled)
	if self.Stars then
		self.Stars:SetEnabled(enabled == true)
	end
end

-- A short burst of confetti across the whole screen. Purely decorative, used
-- when the script loads and when the theme changes.
function UI:Celebrate(count)
	if self.Destroyed then
		return
	end
	local layer = self.Root:Layer("Overlay", 5)
	Fx.confetti(layer, {
		Count = count or 18,
		Position = UDim2.fromScale(0.5, 0.42),
		Colors = { self.Theme:Get("Accent"), self.Theme:Get("Accent2"), self.Theme:Get("Accent3") },
		Duration = 1.1,
	})
end

function UI:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	for _, window in ipairs(self.Windows) do
		pcall(function()
			window:Destroy()
		end)
	end
	self.Windows = {}

	self:ClearNotifications()

	if self.Host then
		pcall(function()
			self.Host:Destroy()
		end)
		self.Host = nil
	end

	if self.Maid then
		self.Maid:destroy()
		self.Maid = nil
	end

	if self.Theme then
		self.Theme:Destroy()
		self.Theme = nil
	end

	if self.Root then
		self.Root:Destroy()
		self.Root = nil
	end
end

return UI
