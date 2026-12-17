-- Anim/Fx.lua
-- Small festive effects: candy-cane stripes, shimmering text, twinkling fairy
-- lights and a breathing glow. Each returns a controller with :Destroy().
--
-- All of them animate through Clock, so they cost one property write per frame
-- and stop the instant they are destroyed.

local Clock = require("Core/Clock")
local Util = require("Core/Util")
local Fonts = require("Theme/Fonts")

local Fx = {}

local function controller(disconnect)
	local self = { Destroyed = false }
	function self:Destroy()
		if self.Destroyed then
			return
		end
		self.Destroyed = true
		if disconnect then
			disconnect()
			disconnect = nil
		end
	end
	return self
end

-- Endless scrolling candy-cane stripes. Works on any frame: a 3px top border,
-- a progress bar, a tab indicator.
function Fx.candy(parent, options)
	options = options or {}
	local theme = options.Theme
	local speed = options.Speed or 0.45
	local height = options.Height or 3

	local bar = Util.create("Frame", {
		Name = "CandyCane",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = options.ZIndex or 3,
		Parent = parent,
	})

	local gradient = Instance.new("UIGradient")
	gradient.Parent = bar

	local function paint()
		local accent = theme and theme:Get("Accent") or Color3.fromRGB(255, 76, 94)
		local warm = theme and theme:Get("Accent3") or Color3.fromRGB(255, 204, 112)
		local white = Color3.new(1, 1, 1)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accent),
			ColorSequenceKeypoint.new(0.125, white),
			ColorSequenceKeypoint.new(0.25, warm),
			ColorSequenceKeypoint.new(0.375, white),
			ColorSequenceKeypoint.new(0.5, accent),
			ColorSequenceKeypoint.new(0.625, white),
			ColorSequenceKeypoint.new(0.75, warm),
			ColorSequenceKeypoint.new(0.875, white),
			ColorSequenceKeypoint.new(1, accent),
		})
	end
	paint()

	local themeConnection = nil
	if theme then
		themeConnection = theme:Subscribe(paint)
	end

	local tickDisconnect = Clock.onTick(function(_, time)
		-- The stripe pattern repeats every 0.25 of the gradient domain, so
		-- wrapping the offset at 0.25 makes the loop seamless.
		gradient.Offset = Vector2.new(-(time * speed) % 0.25, 0)
	end)

	local self = controller(function()
		if themeConnection then
			themeConnection:Disconnect()
		end
		tickDisconnect()
		if bar then
			bar:Destroy()
		end
	end)
	self.Frame = bar
	return self
end

-- A soft band of light that sweeps across a TextLabel. Ends are fully faded
-- so looping the offset from -1 to 1 has no visible seam.
function Fx.shimmer(textLabel, options)
	options = options or {}
	local period = options.Period or 3.4

	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.4, 0.9),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.6, 0.9),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	gradient.Parent = textLabel

	local tickDisconnect = Clock.onTick(function(_, time)
		local cycle = (time % period) / period
		gradient.Offset = Vector2.new(cycle * 2 - 1, 0)
	end)

	local self = controller(function()
		tickDisconnect()
		if gradient then
			gradient:Destroy()
		end
	end)
	self.Gradient = gradient
	return self
end

-- A row of twinkling fairy lights wired along a soft cord.
function Fx.lights(parent, options)
	options = options or {}
	local theme = options.Theme
	local count = math.max(1, options.Count or 8)
	local size = options.Size or 5
	local speed = options.Speed or 2.1
	local zIndex = options.ZIndex or 5

	local cord = Util.create("Frame", {
		Name = "Cord",
		Size = UDim2.new(1, -size, 0, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		ZIndex = zIndex - 1,
		Parent = parent,
	})

	local dots = {}
	local halos = {}

	local function paintDot(index, dot, halo)
		local colorKey = ({ "Accent", "Accent3", "Accent2" })[(index - 1) % 3 + 1]
		local color = theme and theme:Get(colorKey) or Color3.new(1, 1, 1)
		dot.BackgroundColor3 = color
		if halo then
			halo.BackgroundColor3 = color
		end
	end

	for index = 1, count do
		local wrapper = Util.create("Frame", {
			Name = "Light" .. index,
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.fromScale((index - 0.5) / count, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = parent,
		})

		local halo = Util.create("Frame", {
			Name = "Halo",
			Size = UDim2.fromScale(2.4, 2.4),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			ZIndex = zIndex - 1,
			Parent = wrapper,
		})
		Util.corner(halo, UDim.new(1, 0))

		local dot = Util.create("Frame", {
			Name = "Dot",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = wrapper,
		})
		Util.corner(dot, UDim.new(1, 0))

		paintDot(index, dot, halo)
		dots[index] = dot
		halos[index] = halo
	end

	local themeConnection = nil
	if theme then
		themeConnection = theme:Subscribe(function()
			for index, dot in ipairs(dots) do
				paintDot(index, dot, halos[index])
			end
			cord.BackgroundColor3 = theme:Get("Text")
		end)
		cord.BackgroundColor3 = theme:Get("Text")
	end

	local tickDisconnect = Clock.onTick(function(_, time)
		for index, dot in ipairs(dots) do
			local wave = 0.5 + 0.5 * math.sin(time * speed + index * 0.9)
			dot.BackgroundTransparency = Util.lerp(0.62, 0.08, wave)
			local halo = halos[index]
			if halo then
				halo.BackgroundTransparency = Util.lerp(0.94, 0.7, wave)
			end
			-- The wrapper around the dot carries the size, so the dot's own
			-- 1x1 scale keeps its rounding correct at every size.
			local wrapper = dot.Parent
			if wrapper then
				local scale = 0.82 + wave * 0.34
				wrapper.Size = UDim2.fromOffset(size * scale, size * scale)
			end
		end
	end)

	return controller(function()
		if themeConnection then
			themeConnection:Disconnect()
		end
		tickDisconnect()
		if cord then
			cord:Destroy()
		end
		for _, dot in ipairs(dots) do
			pcall(function()
				local wrapper = dot.Parent
				if wrapper then
					wrapper:Destroy()
				end
			end)
		end
	end)
end

-- Breathing glow on a UIStroke. Uses the given stroke or adds a new one.
function Fx.glow(instance, options)
	options = options or {}
	local theme = options.Theme
	local stroke = options.Stroke
	if not stroke then
		stroke = instance:FindFirstChildOfClass("UIStroke")
			or Util.stroke(instance, theme and theme:Get("Accent") or Color3.new(1, 1, 1), 0.7, 1.5)
	end

	local speed = options.Speed or 2
	local phase = options.Phase or 0
	local low = options.Low or 0.85
	local high = options.High or 0.45

	local tickDisconnect = Clock.onTick(function(_, time)
		local wave = 0.5 + 0.5 * math.sin(time * speed + phase)
		stroke.Transparency = Util.lerp(low, high, wave)
	end)

	return controller(tickDisconnect)
end

-- A one-shot ring that expands out of a point and fades: the click feedback on
-- buttons, toggles and tab buttons. Sells responsiveness more than any easing.
function Fx.ripple(parent, x, y, options)
	options = options or {}
	local size = options.Size or 18
	local color = options.Color or Color3.new(1, 1, 1)
	local duration = options.Duration or 0.42

	local ring = Util.create("Frame", {
		Name = "Ripple",
		Size = UDim2.fromOffset(size, size),
		Position = UDim2.fromOffset(x, y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BackgroundTransparency = options.Transparency or 0.55,
		BorderSizePixel = 0,
		ZIndex = options.ZIndex or 1,
		Parent = parent,
	})
	Util.corner(ring, UDim.new(1, 0))

	local progress = 0
	local disconnect
	disconnect = Clock.onTick(function(deltaTime)
		progress += deltaTime / duration
		if progress >= 1 or not ring.Parent then
			if disconnect then
				disconnect()
				disconnect = nil
			end
			ring:Destroy()
			return
		end
		local eased = 1 - (1 - progress) ^ 3
		local scale = 0.4 + eased * (options.Growth or 5)
		ring.Size = UDim2.fromOffset(size * scale, size * scale)
		ring.BackgroundTransparency = Util.lerp(options.Transparency or 0.55, 1, eased)
	end)
end

-- Sprinkles a quick burst of confetti frames from a point. Used on big wins
-- (theme change, script load) and kept deliberately short.
function Fx.confetti(parent, options)
	options = options or {}
	local count = options.Count or 14
	local colors = options.Colors or { Color3.fromRGB(255, 76, 94), Color3.fromRGB(56, 214, 148), Color3.fromRGB(255, 204, 112) }
	local origin = options.Position or UDim2.fromScale(0.5, 0.5)
	local spread = options.Spread or 90
	local duration = options.Duration or 0.9

	local pieces = {}
	for index = 1, count do
		local piece = Util.create("Frame", {
			Name = "Confetti" .. index,
			Size = UDim2.fromOffset(math.random(3, 6), math.random(3, 6)),
			Position = origin,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = colors[(index - 1) % #colors + 1],
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Rotation = math.random(0, 360),
			ZIndex = options.ZIndex or 20,
			Parent = parent,
		})
		Util.corner(piece, 2)

		local angle = (index / count) * math.pi * 2 + math.random() * 0.4
		local speed = spread * (0.6 + math.random() * 0.7)
		pieces[index] = {
			Frame = piece,
			VX = math.cos(angle) * speed,
			VY = math.sin(angle) * speed - 30,
			Spin = (math.random() - 0.5) * 540,
			Life = 0,
		}
	end

	local progress = 0
	local disconnect
	disconnect = Clock.onTick(function(deltaTime)
		progress += deltaTime / duration
		if progress >= 1 then
			if disconnect then
				disconnect()
				disconnect = nil
			end
			for index = #pieces, 1, -1 do
				pcall(function()
					pieces[index].Frame:Destroy()
				end)
				pieces[index] = nil
			end
			return
		end

		for index = 1, #pieces do
			local piece = pieces[index]
			if piece then
				piece.VY += 260 * deltaTime
				piece.VX *= 0.985
				piece.Life += deltaTime
				local frame = piece.Frame
				frame.Position = frame.Position + UDim2.fromOffset(piece.VX * deltaTime, piece.VY * deltaTime)
				frame.Rotation += piece.Spin * deltaTime
				frame.BackgroundTransparency = math.max(0, (piece.Life / duration - 0.4) / 0.6)
			end
		end
	end)

	return controller(function()
		if disconnect then
			disconnect()
		end
		for index = #pieces, 1, -1 do
			pcall(function()
				pieces[index].Frame:Destroy()
			end)
			pieces[index] = nil
		end
	end)
end

-- Rounded, soft drop shadow behind a window or panel. Two stacked strokes of
-- increasing blur sell depth without an image asset.
function Fx.shadow(parent, options)
	options = options or {}
	local color = options.Color or Color3.new(0, 0, 0)

	local layers = {}
	for index = 1, (options.Layers or 3) do
		local layer = Util.create("Frame", {
			Name = "Shadow" .. index,
			Size = UDim2.new(1, index * 6, 1, index * 6),
			Position = UDim2.new(0.5, 0, 0.5, (options.Offset or 12) + index * 3),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color,
			BackgroundTransparency = 1 - (options.Strength or 0.16) / index,
			BorderSizePixel = 0,
			ZIndex = options.ZIndex or 0,
			Parent = parent,
		})
		Util.corner(layer, UDim.new(0, (options.Radius or 20) + index * 4))
		layers[index] = layer
	end

	return controller(function()
		for _, layer in ipairs(layers) do
			pcall(function()
				layer:Destroy()
			end)
		end
	end)
end

return Fx
