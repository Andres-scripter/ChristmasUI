-- Anim/Aurora.lua
-- Slow, drifting northern lights behind the windows: oversized gradient veils
-- that rotate, breathe and slide. Edge transparency fades to nothing so the
-- rectangles never read as rectangles.

local Clock = require("Core/Clock")
local Util = require("Core/Util")

local Aurora = {}
Aurora.__index = Aurora

local VEIL_COUNT = 3

local FALLBACK = {
	Color3.fromRGB(255, 76, 94),
	Color3.fromRGB(56, 214, 148),
}

local function veilColors(theme)
	local colors = theme and theme:Get("Aurora")
	if type(colors) == "table" and #colors >= 2 then
		return colors
	end
	return FALLBACK
end

local function createVeil(self, index)
	local frame = Util.create("Frame", {
		Name = "Veil" .. index,
		Size = UDim2.fromScale(1.35, 1.05),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = index,
	})

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(veilColors(self.Theme))
	gradient.Rotation = index * 32 - 40
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.22, 0.78),
		NumberSequenceKeypoint.new(0.5, 0.62),
		NumberSequenceKeypoint.new(0.78, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = frame

	frame.Parent = self.Layer

	return {
		Frame = frame,
		Gradient = gradient,
		Base = index * 52,
		Phase = index * 2.1,
		Speed = 3.2 + index * 0.9,
		X = 0.5 + (index - 2) * 0.09,
		Y = 0.5 + (index - 2) * 0.05,
	}
end

function Aurora.new(parent, theme, options)
	options = options or {}

	local self = setmetatable({
		Layer = Util.create("Frame", {
			Name = "Aurora",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			ZIndex = options.ZIndex or 1,
			Parent = parent,
		}),
		Theme = theme,
		Veils = {},
		Intensity = options.Intensity or 1,
		Enabled = true,
	}, Aurora)

	for index = 1, VEIL_COUNT do
		self.Veils[index] = createVeil(self, index)
	end

	if theme then
		self._themeConnection = theme:Subscribe(function()
			local colors = ColorSequence.new(veilColors(theme))
			for _, veil in ipairs(self.Veils) do
				veil.Gradient.Color = colors
			end
		end)
	end

	self._disconnect = Clock.onTick(function(_, time)
		if not self.Enabled then
			return
		end
		for _, veil in ipairs(self.Veils) do
			local pulse = 0.5 + 0.5 * math.sin(time * 0.24 + veil.Phase)
			veil.Frame.Rotation = veil.Base + time * veil.Speed
			veil.Frame.Size = UDim2.fromScale(1.28 + pulse * 0.12, 1.0 + pulse * 0.08)
			veil.Frame.Position = UDim2.fromScale(
				veil.X + math.sin(time * 0.16 + veil.Phase) * 0.05,
				veil.Y + math.cos(time * 0.13 + veil.Phase) * 0.04
			)
		end
	end)

	self:SetIntensity(self.Intensity)

	return self
end

function Aurora:SetVisible(visible)
	self.Enabled = visible
	self.Layer.Visible = visible
end

-- 0 hides the veils, 1 is the default, above 1 brightens them.
function Aurora:SetIntensity(intensity)
	self.Intensity = math.clamp(intensity or 1, 0, 2)
	for _, veil in ipairs(self.Veils) do
		veil.Frame.BackgroundTransparency = 1 - math.clamp(self.Intensity, 0, 1)
	end
end

function Aurora:Destroy()
	if self._themeConnection then
		self._themeConnection:Disconnect()
		self._themeConnection = nil
	end
	if self._disconnect then
		self._disconnect()
		self._disconnect = nil
	end
	if self.Layer then
		self.Layer:Destroy()
		self.Layer = nil
	end
	self.Veils = {}
end

return Aurora
