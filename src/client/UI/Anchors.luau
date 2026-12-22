--!strict
-- Names for the places the first-session guide can point at. A screen marks a
-- button with `Kit.anchor("Home.Stages", button.root)`; the guide asks for it by name.

local Anchors = {}

local byId: { [string]: GuiObject } = {}

function Anchors.set(id: string, object: GuiObject): GuiObject
	byId[id] = object
	object.Destroying:Once(function()
		if byId[id] == object then
			byId[id] = nil
		end
	end)
	return object
end

function Anchors.get(id: string): GuiObject?
	return byId[id]
end

return Anchors
