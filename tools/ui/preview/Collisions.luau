--!strict
-- Finds things on screen that run into each other: buttons that touch, and words
-- under a button or under other words, and what lies half on, half off a card. Slanted buttons are compared by their real
-- outline, so a row of them may lean into each other's corners.

local Instances = require("./Instances")
local Layout = require("./Layout")

local Collisions = {}

Collisions.GAP = 4 -- canvas pixels there must be between two buttons

-- Pictures of a place, where people and signs may stand in front of each other, and
-- the Codex, whose lists are ruled paper.
local SCENERY = { "Backdrop", "Plaza", "Hud", "Stage", "Targets", "GuideLayer", "Book" }

-- Made to be on, under or half over their neighbour: a tap area over a whole card or scene,
-- the X on a window's corner, the "+" at the end of a currency, the marks along a track.
local JOINED = { "Tap", "OpenProfile", "Close", "Well", "Line", "Bar" }

type Thing = {
	node: any,
	name: string,
	group: any, -- only things of one group can collide: a window lies over the screen on purpose
	button: boolean,
	panel: boolean,
	x: number,
	y: number,
	r: number,
	b: number,
	-- What is seen of it, when a scrolling list cuts it off.
	top: number,
	bottom: number,
	lean: number, -- how far the left edge moves right from bottom to top
	straight: string?,
}

local function shown(node: any, canvas: any): boolean
	local at = node
	while at and at ~= canvas do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at == canvas
end

local function groupOf(node: any, canvas: any): any
	local at, below, second = node, nil, nil
	while at ~= canvas do
		second = below
		below = at
		at = at.Parent
	end
	return if below.Name == "Overlay" then second or below else below
end

-- Left and right edge at a height.
local function edges(it: Thing, y: number): (number, number)
	if it.lean == 0 then
		return it.x, it.r
	end
	local up = (it.b - y) / 2
	return if it.straight == "left" then it.x else it.x + up,
		if it.straight == "right" then it.r else it.r - it.lean + up
end

-- Below zero: how deep they are in each other.
local function gapOf(a: Thing, b: Thing): number
	local down = math.max(a.top, b.top) - math.min(a.bottom, b.bottom)
	if down >= 0 then
		local side = math.max(a.x, b.x) - math.min(a.r, b.r)
		return math.max(down, side)
	end
	local gap = math.huge
	for _, y in { math.max(a.top, b.top), math.min(a.bottom, b.bottom) } do
		local al, ar = edges(a, y)
		local bl, br = edges(b, y)
		gap = math.min(gap, math.max(al, bl) - math.min(ar, br))
	end
	return math.max(gap, down)
end

local function inside(a: Thing, b: Thing): boolean
	return a.x >= b.x - 4 and a.r <= b.r + 4 and a.top >= b.top - 4 and a.bottom <= b.bottom + 4
end

local function sameSize(a: Thing, b: Thing): boolean
	return math.abs(a.r - a.x - b.r + b.x) < 1 and math.abs(a.b - a.y - b.b + b.y) < 1
end

local function isShown(node: any): boolean
	return node.ClassName ~= "TextBox" and Layout.textOf(node) ~= "" and node.TextTransparency < 1
end

function Collisions.find(canvas: any): { string }
	local at = canvas.AbsolutePosition
	local scale = canvas.AbsoluteSize.X / 960
	local things: { Thing } = {}
	for _, node in canvas:GetDescendants() do
		if not node:IsA("GuiObject") or not shown(node, canvas) then
			continue
		end
		local button = (node:IsA("GuiButton") or node:IsA("TextBox")) and node.Selectable
		local words = not button and Layout.TEXT[node.ClassName] and isShown(node)
		local panel = not button
			and node:FindFirstChild("Box") ~= nil
			and not node:FindFirstAncestorWhichIsA("GuiButton")
		if not button and not words and not panel then
			continue
		end
		local scenery = false
		for _, name in SCENERY do
			scenery = scenery or node:FindFirstAncestor(name) ~= nil
		end
		if scenery then
			continue
		end
		local box = Instances.state(node).box :: Instances.Box
		local x, y = (box.x - at.X) / scale, (box.y - at.Y) / scale
		local w, h = box.w / scale, box.h / scale
		if words then
			local tw, th = (box.textW or 0) / scale, (box.textH or 0) / scale
			local alignX = tostring(node.TextXAlignment)
			local alignY = tostring(node.TextYAlignment)
			x += if string.find(alignX, "Center")
				then (w - tw) / 2
				elseif string.find(alignX, "Right") then w - tw
				else 0
			y += if string.find(alignY, "Center")
				then (h - th) / 2
				elseif string.find(alignY, "Bottom") then h - th
				else 0
			w, h = tw, th
		end
		local thing: Thing = {
			node = node,
			name = (string.gsub(Instances.path(node), "^.*Canvas%.", "")),
			group = groupOf(node, canvas),
			button = button,
			panel = panel,
			x = x,
			y = y,
			r = x + w,
			b = y + h,
			top = y,
			bottom = y + h,
			lean = 0,
			straight = nil,
		}
		if button and node:GetAttribute("Slanted") then
			thing.lean = h / 2
		end
		local above = node.Parent
		while above ~= canvas do
			if above:IsA("ScrollingFrame") or above.ClipsDescendants then
				local cut = Instances.state(above).box :: Instances.Box
				local left, top = (cut.x - at.X) / scale, (cut.y - at.Y) / scale
				thing.x, thing.r = math.max(thing.x, left), math.min(thing.r, left + cut.w / scale)
				thing.top, thing.bottom = math.max(thing.top, top), math.min(thing.bottom, top + cut.h / scale)
			end
			above = above.Parent
		end
		if thing.r - thing.x > 1 and thing.bottom - thing.top > 1 then
			table.insert(things, thing)
		end
	end

	local out = {}
	for i, a in things do
		for k = i + 1, #things do
			local b = things[k]
			-- Most are far apart, and that is quick to see.
			local apart = math.max(a.top, b.top) - math.min(a.bottom, b.bottom)
			if apart >= Collisions.GAP or math.max(a.x, b.x) - math.min(a.r, b.r) >= Collisions.GAP then
				continue
			end
			if table.find(JOINED, a.node.Name) or table.find(JOINED, b.node.Name) then
				continue
			end
			if a.panel or b.panel then
				-- Of cards on cards (a row of heads may overlap), and of buttons on cards.
				local loose = a.group == b.group
					and (a.panel or a.button)
					and (b.panel or b.button)
					and not (a.panel and b.panel and sameSize(a, b))
				if loose and gapOf(a, b) < -2 and not inside(a, b) and not inside(b, a) then
					table.insert(out, `over the edge: {a.name} and {b.name}`)
				end
				continue
			end
			if a.group ~= b.group or b.node:IsDescendantOf(a.node) or a.node:IsDescendantOf(b.node) then
				continue
			end
			-- A clear button laid over a card, to make all of it tappable.
			if a.button ~= b.button and a.node.Parent == b.node.Parent then
				local on, words = if a.button then a else b, if a.button then b else a
				if words.x >= on.x and words.r <= on.r and words.y >= on.y and words.b <= on.b then
					continue
				end
			end
			-- The words of two buttons collide only if the buttons do.
			if not a.button and not b.button then
				local on, other =
					a.node:FindFirstAncestorWhichIsA("GuiButton"), b.node:FindFirstAncestorWhichIsA("GuiButton")
				if on and other and on ~= other then
					continue
				end
			end
			local gap = gapOf(a, b)
			local least = if a.button and b.button then Collisions.GAP - 0.5 else -2
			if gap < least then
				table.insert(
					out,
					string.format(
						"%s: %s and %s (%.0f px)",
						if a.button and b.button then "buttons too close" else "overlap",
						a.name,
						b.name,
						gap
					)
				)
			end
		end
	end
	return out
end

return Collisions
