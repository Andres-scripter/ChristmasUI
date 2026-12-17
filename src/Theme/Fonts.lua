-- Theme/Fonts.lua
-- Font objects for the library. Font.fromName is protected, and so is
-- Font.fromEnum, so an older client that lacks a family degrades to Gotham
-- instead of erroring before the UI is built.

local Fonts = {}

-- Font.fromEnum takes a single Enum.Font rather than a family name, so the
-- lookup is done here and the fallback chain is explicit.
local function enumFont(name, fallback)
	local ok, value = pcall(function()
		return Enum.Font[name]
	end)
	if ok and value then
		return value
	end
	return Enum.Font[fallback] or Enum.Font.Gotham
end

local function load(family, weight, fallbackName)
	local ok, font = pcall(function()
		return Font.fromName(family, weight or Enum.FontWeight.Regular, Enum.FontStyle.Normal)
	end)
	if ok and font then
		return font
	end
	return Font.fromEnum(enumFont(fallbackName, "Gotham"))
end

-- Rounded, chunky display face for titles and the window header.
Fonts.Display = load("FredokaOne", Enum.FontWeight.Bold, "FredokaOne")
-- Clean geometric sans for everything readable.
Fonts.Title = load("Montserrat", Enum.FontWeight.Bold, "GothamBold")
Fonts.Body = load("Montserrat", Enum.FontWeight.Medium, "GothamMedium")
Fonts.BodyBold = load("Montserrat", Enum.FontWeight.Bold, "GothamBold")
-- Numerals for sliders and readouts.
Fonts.Mono = load("RobotoMono", Enum.FontWeight.Regular, "RobotoMono")
-- Glyphs (★ ❄ ✕ ▸) that exist in every built-in face.
Fonts.Glyph = Font.fromEnum(enumFont("GothamBold", "GothamBold"))

return Fonts
