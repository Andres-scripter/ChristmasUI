-- Anim/Stars.lua
-- A fixed field of tiny twinkling stars behind everything. Each star owns a
-- phase and speed so the field shimmers instead of blinking in unison.
--
-- Rebuilt only when the viewport changes; per frame it writes one property.

local Clock = require("Core/Clock")
local Util = require("Core/Util")

local Stars = {}
Stars.__index = Stars

local function newStar(self, index)
	local depth = math.random()
	local size = depth > 0.86 and 3 or (depth > 0.5 and 2 or 1)

	local frame = Util.create("Frame", {
		Name = "Star" .. index,
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(math.random() * self.Width, math.random() * self.Height),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = self.Color,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Parent = self.Layer,
	})
	Util.corner(frame, UDim.new(1, 0))

	return {
		Frame = frame,
		Phase = math.random() * math.pi * 2,
		Speed = 0.7 + math.random() * 1.6,
		Base = 0.35 + (1 - depth) * 0.45,
		Amplitude = 0.18 + depth * 0.3,
	}
end

function Stars.new(parent, options)
	options = options or {}
	local viewport = Util.viewport()

	local self = setmetatable({
		Layer = Util.create("Frame", {
			Name = "Stars",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			ZIndex = options.ZIndex or 1,
			Parent = parent,
		}),
		Count = math.max(0, options.Count or 60),
		Color = options.Color or Color3.fromRGB(255, 250, 252),
		Width = viewport.X,
		Height = viewport.Y,
		Stars = {},
		Enabled = true,
	}, Stars)

	self:_rebuild()

	self._disconnect = Clock.onTick(function(_, time)
		if not self.Enabled then
			return
		end
		local stars = self.Stars
		for index = 1, #stars do
			local star = stars[index]
			star.Frame.BackgroundTransparency = star.Base
				- star.Amplitude * (0.5 + 0.5 * math.sin(time * star.Speed + star.Phase))
		end
	end)

	return self
end

function Stars:_rebuild()
	local stars = self.Stars
	while #stars < self.Count do
		stars[#stars + 1] = newStar(self, #stars + 1)
	end
	while #stars > self.Count do
		local star = table.remove(stars)
		if star and star.Frame then
			star.Frame:Destroy()
		end
	end
end

function Stars:SetColor(color)
	self.Color = color
	for _, star in ipairs(self.Stars) do
		star.Frame.BackgroundColor3 = color
	end
end

function Stars:SetEnabled(enabled)
	self.Enabled = enabled
	self.Layer.Visible = enabled
end

function Stars:Destroy()
	if self._disconnect then
		self._disconnect()
		self._disconnect = nil
	end
	for index = #self.Stars, 1, -1 do
		local star = self.Stars[index]
		if star.Frame then
			pcall(function()
				star.Frame:Destroy()
			end)
		end
		self.Stars[index] = nil
	end
	self.Stars = {}
	if self.Layer then
		self.Layer:Destroy()
		self.Layer = nil
	end
end

return Stars
