-- Widgets/Container.lua
-- Vertical list layout for pages, sections and dropdown menus. Items are added
-- through :add so nothing is ever parented without a LayoutOrder.

local Util = require("Core/Util")

local Container = {}
Container.__index = Container

-- Creates a new invisible, auto-height frame somewhere below `parent`.
function Container.new(parent, options)
	options = options or {}
	local frame = Util.create("Frame", {
		Name = options.Name or "Container",
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		LayoutOrder = options.LayoutOrder or 0,
		AutomaticSize = options.AutomaticSize or Enum.AutomaticSize.Y,
		Parent = parent,
	})
	return Container.attach(frame, options)
end

-- Wraps an existing frame (e.g. a scrolling page) with the layout.
function Container.attach(frame, options)
	options = options or {}

	local self = setmetatable({
		Frame = frame,
		Theme = options.Theme,
		Order = 0,
		Items = {},
	}, Container)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, options.Spacing or 8)
	layout.Parent = frame
	self.Layout = layout

	local padding = options.Padding or 0
	Util.pad(
		frame,
		options.PaddingTop or padding,
		options.PaddingRight or padding,
		options.PaddingBottom or padding,
		options.PaddingLeft or padding
	)

	return self
end

function Container:nextOrder()
	self.Order += 1
	return self.Order
end

-- Adds an item to the list: assigns LayoutOrder and parents it.
function Container:add(item, order)
	if not item then
		return item
	end
	item.LayoutOrder = order or self:nextOrder()
	item.Parent = self.Frame
	if not item.Parent and self.Items then
		-- Parent assignment failed (destroyed frame); do not track it.
		return item
	end
	self.Items[#self.Items + 1] = item
	return item
end

-- Removes one item from the list and destroys it.
function Container:remove(item)
	for index = #self.Items, 1, -1 do
		if self.Items[index] == item then
			table.remove(self.Items, index)
			break
		end
	end
	pcall(function()
		item:Destroy()
	end)
end

function Container:clear()
	for index = #self.Items, 1, -1 do
		local item = self.Items[index]
		self.Items[index] = nil
		pcall(function()
			item:Destroy()
		end)
	end
	self.Order = 0
end

function Container:SetSpacing(spacing)
	if self.Layout then
		self.Layout.Padding = UDim.new(0, spacing)
	end
end

function Container:Destroy()
	self:clear()
	if self.Layout then
		self.Layout:Destroy()
		self.Layout = nil
	end
	if self.Frame then
		self.Frame:Destroy()
		self.Frame = nil
	end
end

return Container
