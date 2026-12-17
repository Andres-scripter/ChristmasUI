-- Core/Util.lua
-- Shared helpers: instance construction, shapes, colour maths, key names.
-- Everything here is pure and side-effect free apart from creating instances.

local Util = {}

local function udim(value)
	if value == nil then
		return UDim.new(0, 0)
	elseif typeof(value) == "UDim" then
		return value
	end
	return UDim.new(0, value)
end

Util.udim = udim

-- Util.create("Frame", { Size = ..., Parent = ... }, { child1, child2 })
-- Parent is assigned last so the instance is complete before it is shown, which
-- avoids a one-frame flash at the wrong size.
function Util.create(className, properties, children)
	local instance = Instance.new(className)

	local parent = nil
	if properties then
		for key, value in pairs(properties) do
			if key == "Parent" then
				parent = value
			else
				instance[key] = value
			end
		end
	end

	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end

	if parent then
		instance.Parent = parent
	end

	return instance
end

function Util.corner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 8)
	corner.Parent = parent
	return corner
end

function Util.stroke(parent, color, transparency, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Color3.new(1, 1, 1)
	stroke.Transparency = transparency or 0.9
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = parent
	return stroke
end

-- A UIGradient blending the given list of Color3 stops.
function Util.gradient(parent, colors, rotation)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(colors)
	gradient.Rotation = rotation or 0
	gradient.Parent = parent
	return gradient
end

-- A left-to-right fade used for hairline dividers and accent rails.
function Util.fadeGradient(parent, from, to, toTransparency)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(from, to)
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.55, 0.15),
		NumberSequenceKeypoint.new(1, toTransparency or 1),
	})
	gradient.Parent = parent
	return gradient
end

function Util.pad(parent, top, right, bottom, left)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = udim(top)
	padding.PaddingRight = udim(right or top)
	padding.PaddingBottom = udim(bottom or top)
	padding.PaddingLeft = udim(left or right or top)
	padding.Parent = parent
	return padding
end

-- A small caret (▾) that rotates as one unit, so the animation never fights
-- with the text baseline.
function Util.caret(parent, options)
	options = options or {}
	local size = options.Size or 14
	local group = Util.create("Frame", {
		Name = "Caret",
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Rotation = options.Rotation or 0,
		AnchorPoint = options.AnchorPoint or Vector2.new(0, 0.5),
		Position = options.Position or UDim2.fromOffset(0, 0),
		Parent = parent,
	})

	local label = Util.create("TextLabel", {
		Name = "Glyph",
		Text = "▾",
		FontFace = options.Font,
		TextSize = math.floor(size * 0.95),
		TextColor3 = options.Color or Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = group,
	})

	group.Glyph = label
	return group, label
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

function Util.colorLerp(a, b, t)
	return Color3.new(Util.lerp(a.R, b.R, t), Util.lerp(a.G, b.G, t), Util.lerp(a.B, b.B, t))
end

function Util.clamp(value, minimum, maximum)
	if value < minimum then
		return minimum
	elseif value > maximum then
		return maximum
	end
	return value
end

function Util.map(value, inMin, inMax, outMin, outMax)
	if inMax == inMin then
		return outMin
	end
	return outMin + (value - inMin) / (inMax - inMin) * (outMax - outMin)
end

function Util.round(value, decimals)
	local factor = 10 ^ (decimals or 0)
	local rounded = math.floor(value * factor + 0.5) / factor
	return rounded
end

-- Trimmed number formatting: 40 -> "40", 40.5 -> "40.5", 0.333 -> "0.33".
function Util.formatNumber(value, decimals)
	decimals = decimals or 0
	if decimals <= 0 then
		return tostring(math.floor(value + 0.5))
	end
	local text = string.format("%." .. decimals .. "f", value)
	text = text:gsub("0+$", ""):gsub("%.$", "")
	if text == "-0" then
		text = "0"
	end
	return text
end

-- Calls a user callback safely so one broken handler cannot take the UI down.
function Util.try(callback, ...)
	if type(callback) ~= "function" then
		return false
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn("[ChristmasUI] callback error: " .. tostring(err))
	end
	return ok
end

local KEY_ALIASES = {
	LeftControl = "L-Ctrl",
	RightControl = "R-Ctrl",
	LeftShift = "L-Shift",
	RightShift = "R-Shift",
	LeftAlt = "L-Alt",
	RightAlt = "R-Alt",
	MouseButton1 = "LMB",
	MouseButton2 = "RMB",
	MouseButton3 = "MMB",
	Escape = "Esc",
	Return = "Enter",
	Backspace = "Bksp",
	Delete = "Del",
	Space = "Space",
	Tab = "Tab",
	Up = "↑",
	Down = "↓",
	Left = "←",
	Right = "→",
}

function Util.keyName(keyCode)
	if keyCode == nil or keyCode == Enum.KeyCode.Unknown then
		return "None"
	end
	local name = typeof(keyCode) == "EnumItem" and keyCode.Name or tostring(keyCode)
	return KEY_ALIASES[name] or name
end

-- True while a mouse button or finger is held on a GuiObject's input.
function Util.isPress(input)
	local kind = input.UserInputType
	return kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
end

-- Widgets are handed a Tab, a Section or a Container. Only a Container can
-- accept children through :add, and both pages expose theirs as .Content, so
-- every constructor resolves its target through here.
function Util.container(container)
	if type(container) ~= "table" then
		return nil
	end
	if type(container.add) == "function" and container.add ~= nil then
		return container
	end
	local content = container.Content
	if type(content) == "table" and type(content.add) == "function" then
		return content
	end
	return container
end

-- Visible pixel rectangle of the screen the UI may use.
function Util.viewport()
	local camera = workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		if size.X > 0 and size.Y > 0 then
			return size
		end
	end
	return Vector2.new(1280, 720)
end

return Util
