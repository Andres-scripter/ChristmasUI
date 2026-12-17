-- Anim/Snow.lua
-- Asset-free snowfall: a fixed pool of soft round frames drifting down with
-- wind sway. Flakes carry a depth value so near flakes are bigger, brighter and
-- faster, which reads as real depth without any cost per frame.
--
-- Per frame we only write Position/Transparency on existing instances: no
-- allocation, no automatic-layout work, so it stays smooth at 240 flakes.

local Clock = require("Core/Clock")
local Util = require("Core/Util")

local Snow = {}
Snow.__index = Snow

local function newFlake(self)
	local depth = math.random() * math.random() -- bias towards far, small flakes
	local size = 2 + depth * 5

	local frame = Util.create("Frame", {
		Name = "Flake",
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(math.random() * self.Width, math.random() * self.Height),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = self.Color,
		BackgroundTransparency = 0.55 - depth * 0.4,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	Util.corner(frame, UDim.new(1, 0))

	-- A soft outer halo on the nearest flakes sells the blur without an image.
	if depth > 0.72 then
		local halo = Util.create("Frame", {
			Name = "Halo",
			Size = UDim2.fromScale(2.6, 2.6),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = self.Color,
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = frame,
		})
		Util.corner(halo, UDim.new(1, 0))
	end

	frame.Parent = self.Layer

	return {
		Frame = frame,
		Depth = depth,
		Speed = (24 + depth * 62) * self.Scale,
		Sway = (8 + depth * 26) * self.Scale,
		Frequency = 0.5 + depth * 1.2,
		Phase = math.random() * math.pi * 2,
		Spin = (math.random() - 0.5) * 2,
		X = math.random() * self.Width,
		Y = math.random() * self.Height,
		Transparency = 0.55 - depth * 0.4,
	}
end

function Snow.new(parent, options)
	options = options or {}
	local viewport = Util.viewport()

	local self = setmetatable({
		Layer = Util.create("Frame", {
			Name = "Snow",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			ZIndex = 1,
			Parent = parent,
		}),
		Color = options.Color or Color3.fromRGB(255, 250, 252),
		Wind = options.Wind or 14,
		Density = math.max(0, options.Density or 70),
		Scale = options.Scale or 1,
		Width = viewport.X,
		Height = viewport.Y,
		Enabled = true,
		Flakes = {},
		Time = 0,
	}, Snow)

	self:_resize()

	self._disconnect = Clock.onTick(function(deltaTime, time)
		self.Time = time
		if self.Enabled then
			self:_update(deltaTime, time)
		end
	end)

	return self
end

function Snow:_resize()
	local flakes = self.Flakes
	while #flakes < self.Density do
		flakes[#flakes + 1] = newFlake(self)
	end
	while #flakes > self.Density do
		local flake = table.remove(flakes)
		if flake and flake.Frame then
			flake.Frame:Destroy()
		end
	end
end

function Snow:_update(deltaTime, time)
	local viewport = Util.viewport()
	local resized = viewport.X ~= self.Width or viewport.Y ~= self.Height
	self.Width, self.Height = viewport.X, viewport.Y

	local wind = self.Wind + math.sin(time * 0.31) * self.Wind * 0.65
	local flakes = self.Flakes
	local width, height = self.Width, self.Height

	for index = 1, #flakes do
		local flake = flakes[index]

		flake.Y += flake.Speed * deltaTime
		flake.X += (wind + math.cos(time * flake.Frequency + flake.Phase) * flake.Sway) * deltaTime

		if flake.Y > height + 16 or (resized and flake.Y > height) then
			flake.Y = -16
			flake.X = math.random() * width
		end

		if flake.X < -16 then
			flake.X = width + 14
		elseif flake.X > width + 16 then
			flake.X = -14
		end

		flake.Frame.Position = UDim2.fromOffset(flake.X, flake.Y)

		-- Near flakes twinkle slightly; far ones stay steady so it never looks
		-- like noise.
		if flake.Depth > 0.55 then
			local twinkle = 0.5 + 0.5 * math.sin(time * 2.2 + flake.Phase)
			flake.Frame.BackgroundTransparency = flake.Transparency + twinkle * 0.16
		end
	end
end

function Snow:SetColor(color)
	self.Color = color
	for _, flake in ipairs(self.Flakes) do
		flake.Frame.BackgroundColor3 = color
		local halo = flake.Frame:FindFirstChild("Halo")
		if halo then
			halo.BackgroundColor3 = color
		end
	end
end

function Snow:SetDensity(density)
	density = math.max(0, math.floor(density or 0))
	if density == self.Density then
		return
	end
	self.Density = density
	self:_resize()
end

function Snow:SetEnabled(enabled)
	self.Enabled = enabled
	self.Layer.Visible = enabled
end

function Snow:Destroy()
	if self._disconnect then
		self._disconnect()
		self._disconnect = nil
	end
	for index = #self.Flakes, 1, -1 do
		local flake = self.Flakes[index]
		if flake.Frame then
			pcall(function()
				flake.Frame:Destroy()
			end)
		end
		self.Flakes[index] = nil
	end
	self.Flakes = {}
	if self.Layer then
		self.Layer:Destroy()
		self.Layer = nil
	end
end

return Snow
