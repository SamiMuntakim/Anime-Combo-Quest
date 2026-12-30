--!strict
-- Names for the places the first-session guide can point at. A screen marks a
-- button with `Kit.anchor("Home.Stages", button.root)`; the guide asks for it by name.

local Anchors = {}

local byId: { [string]: GuiObject } = {}
local skips: { [string]: Vector2 } = {}
local sides: { [string]: boolean } = {}

-- `skipAt`: where on the canvas "Skip tips" goes, if beside the button is no place for it.
-- `beside`: the arrow points from the side, though the button is at the bottom.
function Anchors.set(id: string, object: GuiObject, skipAt: Vector2?, beside: boolean?): GuiObject
	byId[id] = object
	sides[id] = beside == true
	skips[id] = skipAt :: any
	object.Destroying:Once(function()
		if byId[id] == object then
			byId[id], skips[id], sides[id] = nil, nil, nil
		end
	end)
	return object
end

function Anchors.get(id: string): GuiObject?
	return byId[id]
end

function Anchors.skipAt(id: string): Vector2?
	return skips[id]
end

function Anchors.beside(id: string): boolean
	return sides[id] == true
end

return Anchors
