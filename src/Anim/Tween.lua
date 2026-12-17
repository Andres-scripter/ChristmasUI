-- Anim/Tween.lua
-- Thin, curated wrapper over TweenService so every widget animates with the
-- same easing vocabulary. Tweens are cancelled per instance+property before a
-- new one starts, so a fast hover in/out never leaves two tweens fighting.

local TweenService = game:GetService("TweenService")

local Tween = {}

local STYLES = {
	Linear = Enum.EasingStyle.Linear,
	Sine = Enum.EasingStyle.Sine,
	Back = Enum.EasingStyle.Back,
	Quad = Enum.EasingStyle.Quad,
	Quart = Enum.EasingStyle.Quart,
	Quint = Enum.EasingStyle.Quint,
	Bounce = Enum.EasingStyle.Bounce,
	Elastic = Enum.EasingStyle.Elastic,
	Exponential = Enum.EasingStyle.Exponential,
	Circular = Enum.EasingStyle.Circular,
}

local DIRECTIONS = {
	In = Enum.EasingDirection.In,
	Out = Enum.EasingDirection.Out,
	InOut = Enum.EasingDirection.InOut,
}

-- Tracks the newest tween per instance so repeated hovers do not stack.
local active = setmetatable({}, { __mode = "k" })

function Tween.info(duration, style, direction)
	return TweenInfo.new(
		duration or 0.2,
		STYLES[style or "Quart"] or Enum.EasingStyle.Quart,
		DIRECTIONS[direction or "Out"] or Enum.EasingDirection.Out
	)
end

local function cancelPrevious(instance)
	local previous = active[instance]
	if previous then
		pcall(function()
			previous:Cancel()
		end)
		active[instance] = nil
	end
end

-- Plays a tween and returns it, so callers can Cancel() or inspect it.
-- Returns nil when the instance is gone, which keeps destroyed-widget
-- callbacks harmless.
function Tween.play(instance, properties, duration, style, direction)
	if instance == nil then
		return nil
	end

	cancelPrevious(instance)
	local tween = TweenService:Create(instance, Tween.info(duration, style, direction), properties)
	active[instance] = tween
	tween:Play()
	return tween
end

-- Plays a tween and yields nothing; returns a function that waits for it.
function Tween.playThen(instance, properties, duration, style, direction)
	local tween = Tween.play(instance, properties, duration, style, direction)
	if not tween then
		return function() end
	end
	local completed = false
	local connection = tween.Completed:Connect(function()
		completed = true
	end)
	return function()
		if not completed then
			pcall(function()
				tween.Completed:Wait()
			end)
		end
		connection:Disconnect()
	end
end

-- Quick, subtle tween for hover states.
function Tween.hover(instance, properties, duration)
	return Tween.play(instance, properties, duration or 0.14, "Quad", "Out")
end

-- Bouncy scale for a UIScale (used for buttons and toggles).
function Tween.pop(uiScale, target, duration)
	return Tween.play(uiScale, { Scale = target }, duration or 0.3, "Back", "Out")
end

-- Pushes a UIScale and returns it to 1 with a soft overshoot.
function Tween.press(uiScale)
	if not uiScale then
		return
	end
	Tween.play(uiScale, { Scale = 0.96 }, 0.1, "Quad", "Out")
end

function Tween.release(uiScale)
	if not uiScale then
		return
	end
	Tween.play(uiScale, { Scale = 1 }, 0.34, "Back", "Out")
end

function Tween.stop(tween)
	if tween then
		pcall(function()
			tween:Cancel()
		end)
	end
end

-- Fades any GuiObject with a BackgroundTransparency property.
function Tween.fade(instance, transparency, duration, style, direction)
	return Tween.play(instance, { BackgroundTransparency = transparency }, duration or 0.2, style, direction)
end

return Tween
