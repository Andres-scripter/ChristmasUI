-- Widgets/Keybind.lua
-- Click the row, press a key, done. Backspace or Delete clears the bind, Escape
-- cancels, and the chip pulses while it is listening so the state is obvious.

local UserInputService = game:GetService("UserInputService")
local Tween = require("Anim/Tween")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")
local Row = require("Widgets/Row")

local Keybind = {}
Keybind.__index = Keybind

function Keybind.new(container, options)
	options = type(options) == "string" and { Name = options } or options or {}
	local theme = options.Theme or container.Theme

	local self = setmetatable({
		Theme = theme,
		Options = options,
		Value = options.State or Enum.KeyCode.Unknown,
		Listening = false,
		Hovered = false,
		Destroyed = false,
	}, Keybind)

	self.Row = Row.new(container, {
		Name = options.Name or "Keybind",
		Description = options.Description,
		Theme = theme,
		Height = options.Description and Row.Heights.Tall or Row.Heights.Control,
		Clickable = true,
		Interactive = true,
		LabelWidth = -(112 + 10),
		OnClick = function()
			if self.Listening then
				self:StopListening()
			else
				self:StartListening()
			end
		end,
		OnHover = function(_, hovered)
			self.Hovered = hovered
			self:_paintNow()
		end,
	})
	self.Frame = self.Row.Frame
	self.Label = self.Row.Label
	self.Stroke = self.Row.Stroke

	self.Chip = Util.create("TextLabel", {
		Name = "Chip",
		Text = Util.keyName(self.Value),
		FontFace = Fonts.Mono,
		TextSize = 12,
		TextColor3 = theme and theme:Get("Text") or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundColor3 = theme and theme:Get("Surface2") or Color3.fromRGB(48, 32, 42),
		BorderSizePixel = 0,
		Size = UDim2.new(0, 96, 0, 24),
		Position = UDim2.new(1, -Row.Padding, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = self.Frame,
	})
	Util.corner(self.Chip, 8)
	self.ChipStroke = Util.stroke(
		self.Chip,
		theme and theme:Get("Stroke") or Color3.new(1, 1, 1),
		0.9,
		1
	)

	self._inputConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not self.Listening or self.Destroyed then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		local keyCode = input.KeyCode
		if keyCode == Enum.KeyCode.Escape then
			self:StopListening()
			return
		end
		if keyCode == Enum.KeyCode.Backspace or keyCode == Enum.KeyCode.Delete then
			self:SetValue(Enum.KeyCode.Unknown)
		else
			self:SetValue(keyCode)
		end
		self:StopListening()
	end)

	self:_paintNow()

	if theme then
		self._themeConnection = theme:Subscribe(function()
			self:_paintNow()
		end)
	end

	return self
end

function Keybind:StartListening()
	if self.Destroyed or self.Listening then
		return
	end
	self.Listening = true
	self.Chip.Text = "press…"
	Tween.play(self.Chip, { Size = UDim2.new(0, 104, 0, 26) }, 0.18, "Back", "Out")
	self:_paintNow()
end

function Keybind:StopListening()
	if not self.Listening or self.Destroyed then
		return
	end
	self.Listening = false
	self.Chip.Text = Util.keyName(self.Value)
	Tween.play(self.Chip, { Size = UDim2.new(0, 96, 0, 24) }, 0.22, "Back", "Out")
	self:_paintNow()
end

function Keybind:_paintNow()
	if self.Destroyed or not self.Theme then
		return
	end
	local theme = self.Theme
	local active = self.Listening

	self.Chip.BackgroundColor3 = active and theme:Get("Accent") or theme:Get("Surface2")
	self.Chip.TextColor3 = active and Color3.new(1, 1, 1) or theme:Get("Text")
	self.ChipStroke.Color = active and theme:Get("Accent") or theme:Get("Stroke")
	self.ChipStroke.Transparency = active and 0.3 or 0.9
end

function Keybind:SetValue(keyCode, silent)
	if self.Destroyed then
		return
	end
	self.Value = keyCode or Enum.KeyCode.Unknown
	self.Chip.Text = Util.keyName(self.Value)
	if not silent then
		Util.try(self.Options.Callback, self, self.Value)
	end
	self:_paintNow()
end

function Keybind:GetValue()
	return self.Value
end

function Keybind:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	if self._inputConnection then
		self._inputConnection:Disconnect()
		self._inputConnection = nil
	end
	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self.Row then
		self.Row:Destroy()
		self.Row = nil
	end
	self.Frame = nil
	self.Chip = nil
end

return Keybind
