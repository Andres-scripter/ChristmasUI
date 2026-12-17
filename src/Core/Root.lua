-- Core/Root.lua
-- Owns the ScreenGui and its z-ordered layers. Every widget ultimately lives
-- under one of these layers, so the whole UI can be torn down at once.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local Util = require("Core/Util")

local Root = {}
Root.__index = Root

local function tryParent(gui, instance)
	if not instance then
		return false
	end
	local ok = pcall(function()
		gui.Parent = instance
	end)
	return ok and gui.Parent == instance
end

-- Best-effort host, in the order executors and Studio both accept:
--   gethui()           -> a hidden, unprotected container (executors only)
--   PlayerGui          -> the normal place for a client GUI
--   CoreGui            -> Studio command bar, before a player exists
local function mount(gui)
	pcall(function()
		if type(gethui) == "function" then
			local hidden = gethui()
			if hidden then
				tryParent(gui, hidden)
			end
		end
	end)
	if gui.Parent then
		return true
	end

	local player = Players.LocalPlayer
	if player then
		local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
		if playerGui and tryParent(gui, playerGui) then
			return true
		end
	end

	if tryParent(gui, CoreGui) then
		return true
	end

	-- Last resort: an unprotected folder created inside PlayerGui-less Studio.
	local ok = pcall(function()
		gui.Parent = game:GetService("Players")
	end)
	return ok and gui.Parent ~= nil
end

function Root.new(config)
	config = config or {}
	local self = setmetatable({ Layers = {}, Config = config, Destroyed = false }, Root)

	local gui = Util.create("ScreenGui", {
		Name = config.Name or "ChristmasUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = config.DisplayOrder or 999,
	})
	self.Gui = gui

	if not mount(gui) then
		warn("[ChristmasUI] could not parent the ScreenGui; the interface will not be visible")
	end

	return self
end

-- Returns (creating on first use) a full-screen, input-transparent layer.
function Root:Layer(name, zIndex)
	if self.Destroyed then
		return nil
	end

	local existing = self.Layers[name]
	if existing then
		return existing
	end

	local layer = Util.create("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Active = false,
		ZIndex = zIndex or 1,
		Parent = self.Gui,
	})

	self.Layers[name] = layer
	return layer
end

function Root:SetDisplayOrder(order)
	if self.Gui then
		self.Gui.DisplayOrder = order
	end
end

function Root:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true

	for _, layer in pairs(self.Layers) do
		pcall(function()
			layer:Destroy()
		end)
	end
	self.Layers = {}

	if self.Gui then
		pcall(function()
			self.Gui:Destroy()
		end)
		self.Gui = nil
	end
end

return Root
