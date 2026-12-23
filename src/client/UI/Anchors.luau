--!strict
-- Names for the places the first-session guide can point at. A screen marks a
-- button with `Kit.anchor("Home.Stages", button.root)`; the guide asks for it by name.

local Anchors = {}

local byId: { [string]: GuiObject } = {}
local skips: { [string]: Vector2 } = {}

-- `skipAt`: where on the canvas "Skip tips" goes, if beside the button is no place for it.
function Anchors.set(id: string, object: GuiObject, skipAt: Vector2?): GuiObject
	byId[id] = object
	skips[id] = skipAt :: any
	object.Destroying:Once(function()
		if byId[id] == object then
			byId[id], skips[id] = nil, nil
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

return Anchors
