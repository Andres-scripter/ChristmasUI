-- Theme/Theme.lua
-- Colour presets plus the live theme object. Widgets read colours through
-- Theme:Get(key) and subscribe to Theme.Changed to repaint themselves.
--
-- Every preset defines the same token set, so switching presets can never
-- leave a widget with a missing colour:
--   Background/Background2  the window body gradient
--   Surface/Surface2/3      rows, tracks, elevated chips
--   Stroke/StrokeTransparency
--   Text/TextMuted/TextDim  three levels of contrast
--   Accent/Accent2/Accent3  primary, secondary and warm highlight
--   Danger/Success/Warn     state colours
--   Snow                    particle colour
--   Aurora                  four stops for the background veils

local Signal = require("Core/Signal")

local Theme = {}
Theme.__index = Theme

local function preset(name, tokens)
	tokens.Name = name
	return tokens
end

Theme.Presets = {
	candy = preset("candy", {
		Background = Color3.fromRGB(23, 13, 19),
		Background2 = Color3.fromRGB(33, 19, 27),
		Surface = Color3.fromRGB(35, 22, 30),
		Surface2 = Color3.fromRGB(48, 32, 42),
		Surface3 = Color3.fromRGB(62, 42, 54),
		Stroke = Color3.fromRGB(255, 236, 240),
		StrokeTransparency = 0.86,
		Text = Color3.fromRGB(255, 246, 248),
		TextMuted = Color3.fromRGB(196, 166, 176),
		TextDim = Color3.fromRGB(140, 114, 124),
		Accent = Color3.fromRGB(255, 76, 94),
		Accent2 = Color3.fromRGB(56, 214, 148),
		Accent3 = Color3.fromRGB(255, 204, 112),
		Danger = Color3.fromRGB(255, 104, 104),
		Success = Color3.fromRGB(88, 220, 156),
		Warn = Color3.fromRGB(255, 196, 104),
		Snow = Color3.fromRGB(255, 250, 252),
		Shadow = Color3.fromRGB(8, 2, 6),
		Aurora = {
			Color3.fromRGB(255, 76, 94),
			Color3.fromRGB(255, 140, 96),
			Color3.fromRGB(56, 214, 148),
			Color3.fromRGB(120, 96, 255),
		},
	}),

	northpole = preset("northpole", {
		Background = Color3.fromRGB(7, 15, 27),
		Background2 = Color3.fromRGB(12, 24, 41),
		Surface = Color3.fromRGB(15, 27, 46),
		Surface2 = Color3.fromRGB(23, 40, 65),
		Surface3 = Color3.fromRGB(33, 54, 84),
		Stroke = Color3.fromRGB(220, 238, 255),
		StrokeTransparency = 0.84,
		Text = Color3.fromRGB(240, 248, 255),
		TextMuted = Color3.fromRGB(150, 176, 208),
		TextDim = Color3.fromRGB(104, 128, 158),
		Accent = Color3.fromRGB(96, 190, 255),
		Accent2 = Color3.fromRGB(136, 255, 220),
		Accent3 = Color3.fromRGB(238, 248, 255),
		Danger = Color3.fromRGB(255, 122, 132),
		Success = Color3.fromRGB(132, 244, 204),
		Warn = Color3.fromRGB(255, 214, 132),
		Snow = Color3.fromRGB(236, 248, 255),
		Shadow = Color3.fromRGB(2, 6, 14),
		Aurora = {
			Color3.fromRGB(96, 190, 255),
			Color3.fromRGB(136, 255, 220),
			Color3.fromRGB(120, 140, 255),
			Color3.fromRGB(200, 240, 255),
		},
	}),

	aurora = preset("aurora", {
		Background = Color3.fromRGB(11, 9, 25),
		Background2 = Color3.fromRGB(21, 17, 43),
		Surface = Color3.fromRGB(23, 19, 46),
		Surface2 = Color3.fromRGB(34, 28, 64),
		Surface3 = Color3.fromRGB(46, 38, 84),
		Stroke = Color3.fromRGB(228, 220, 255),
		StrokeTransparency = 0.86,
		Text = Color3.fromRGB(244, 240, 255),
		TextMuted = Color3.fromRGB(170, 160, 208),
		TextDim = Color3.fromRGB(120, 112, 152),
		Accent = Color3.fromRGB(150, 112, 255),
		Accent2 = Color3.fromRGB(72, 236, 200),
		Accent3 = Color3.fromRGB(255, 160, 224),
		Danger = Color3.fromRGB(255, 110, 140),
		Success = Color3.fromRGB(112, 240, 208),
		Warn = Color3.fromRGB(255, 206, 146),
		Snow = Color3.fromRGB(240, 238, 255),
		Shadow = Color3.fromRGB(4, 2, 12),
		Aurora = {
			Color3.fromRGB(150, 112, 255),
			Color3.fromRGB(72, 236, 200),
			Color3.fromRGB(255, 160, 224),
			Color3.fromRGB(96, 168, 255),
		},
	}),

	cocoa = preset("cocoa", {
		Background = Color3.fromRGB(25, 17, 13),
		Background2 = Color3.fromRGB(39, 27, 21),
		Surface = Color3.fromRGB(41, 29, 23),
		Surface2 = Color3.fromRGB(55, 39, 31),
		Surface3 = Color3.fromRGB(70, 50, 40),
		Stroke = Color3.fromRGB(255, 236, 214),
		StrokeTransparency = 0.86,
		Text = Color3.fromRGB(255, 244, 230),
		TextMuted = Color3.fromRGB(200, 172, 148),
		TextDim = Color3.fromRGB(150, 124, 104),
		Accent = Color3.fromRGB(224, 118, 68),
		Accent2 = Color3.fromRGB(246, 198, 112),
		Accent3 = Color3.fromRGB(255, 226, 186),
		Danger = Color3.fromRGB(232, 98, 84),
		Success = Color3.fromRGB(168, 214, 132),
		Warn = Color3.fromRGB(248, 196, 120),
		Snow = Color3.fromRGB(255, 244, 232),
		Shadow = Color3.fromRGB(10, 5, 2),
		Aurora = {
			Color3.fromRGB(224, 118, 68),
			Color3.fromRGB(246, 198, 112),
			Color3.fromRGB(255, 226, 186),
			Color3.fromRGB(184, 98, 74),
		},
	}),

	eggnog = preset("eggnog", {
		Background = Color3.fromRGB(250, 246, 240),
		Background2 = Color3.fromRGB(255, 252, 248),
		Surface = Color3.fromRGB(255, 255, 255),
		Surface2 = Color3.fromRGB(244, 238, 232),
		Surface3 = Color3.fromRGB(232, 224, 216),
		Stroke = Color3.fromRGB(60, 40, 46),
		StrokeTransparency = 0.82,
		Text = Color3.fromRGB(48, 32, 38),
		TextMuted = Color3.fromRGB(120, 98, 104),
		TextDim = Color3.fromRGB(166, 148, 152),
		Accent = Color3.fromRGB(212, 52, 74),
		Accent2 = Color3.fromRGB(24, 158, 108),
		Accent3 = Color3.fromRGB(206, 138, 40),
		Danger = Color3.fromRGB(206, 56, 56),
		Success = Color3.fromRGB(34, 158, 104),
		Warn = Color3.fromRGB(202, 146, 40),
		Snow = Color3.fromRGB(120, 160, 210),
		Shadow = Color3.fromRGB(120, 104, 96),
		Aurora = {
			Color3.fromRGB(212, 52, 74),
			Color3.fromRGB(255, 214, 170),
			Color3.fromRGB(24, 158, 108),
			Color3.fromRGB(150, 190, 255),
		},
	}),
}

-- Fallback for any token a custom preset forgets.
Theme.Defaults = Theme.Presets.candy

function Theme.new(name)
	local self = setmetatable({
		Changed = Signal.new(),
		Preset = nil,
		Current = nil,
	}, Theme)
	self:Set(name or "candy", true)
	return self
end

-- Returns a colour, number or table from the active preset.
function Theme:Get(key)
	local current = self.Current
	if current and current[key] ~= nil then
		return current[key]
	end
	local fallback = Theme.Defaults[key]
	if fallback == nil and key ~= nil then
		warn("[ChristmasUI] theme token missing: " .. tostring(key))
	end
	return fallback
end

-- A token from the active preset with an alpha applied: Theme:Alpha("Accent", 0.2)
function Theme:Alpha(key, transparency)
	return self:Get(key), transparency
end

function Theme:Set(name, silent)
	local preset = Theme.Presets[name]
	if not preset then
		warn("[ChristmasUI] unknown theme preset: " .. tostring(name) .. ", falling back to candy")
		preset = Theme.Presets.candy
	end

	if self.Current == preset and not silent then
		return
	end

	self.Preset = preset.Name
	self.Current = preset

	if not silent then
		self.Changed:Fire(preset)
	end
end

-- Registers a new preset at runtime: Theme:Register("mine", { ... })
function Theme:Register(name, tokens)
	assert(type(name) == "string", "Theme:Register expects a name")
	Theme.Presets[name] = preset(name, tokens or {})
	return Theme.Presets[name]
end

-- Convenience wrapper around Theme.Changed:Connect.
function Theme:Subscribe(callback)
	return self.Changed:Connect(callback)
end

function Theme:Names()
	local names = {}
	for name in pairs(Theme.Presets) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

function Theme:Next(step)
	local names = self:Names()
	local count = #names
	if count == 0 then
		return self.Preset
	end

	local index = 1
	for position, name in ipairs(names) do
		if name == self.Preset then
			index = position
			break
		end
	end

	index = ((index - 1 + (step or 1)) % count) + 1
	self:Set(names[index])
	return names[index]
end

function Theme:Destroy()
	if self.Changed then
		self.Changed:Destroy()
		self.Changed = nil
	end
end

return Theme
