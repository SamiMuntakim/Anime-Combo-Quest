--!strict
-- The cozy room pets live in, with one of them on the rug, and the nest and egg
-- of the Den. Art: tools/ui/draw_pet_room.py.

local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local PetRoomData = require("../../UI/PetRoomData")
local Sprites = require("../../Battle/Sprites")

local Room = {}

Room.SIZE = Vector2.new(480, 192)
Room.NEST = Vector2.new(144, 52)

local images: { [string]: any } = {}

local function picture(parent: Instance, name: string, props: { [string]: any }): ImageLabel
	local data = (PetRoomData :: any)[name]
	if images[name] == nil then
		images[name] = Sprites.image(data)
	end
	local label = Icons.image(parent, props)
	label.Name = name
	label.ImageContent = images[name]
	return label
end

-- The room with a pet standing in it. Options: petId, locked.
function Room.new(parent: Instance, petId: string?, locked: boolean): (Frame, Kit.PetFigure?)
	local root = Kit.group(parent, {
		Name = "Room",
		ClipsDescendants = true,
		Size = UDim2.fromOffset(Room.SIZE.X, Room.SIZE.Y),
	})
	picture(root, "room", { Size = UDim2.fromScale(1, 1) })
	local figure = if petId
		then Kit.pet(root, {
			petId = petId,
			scale = 2,
			locked = locked,
			Position = UDim2.fromOffset(240, 170),
			ZIndex = 2,
		})
		else nil
	return root, figure
end

function Room.nest(parent: Instance, props: { [string]: any }): ImageLabel
	props.Size = UDim2.fromOffset(Room.NEST.X, Room.NEST.Y)
	return picture(parent, "nest", props)
end

-- An egg standing at `props.Position`. Call the result with 0 to 3: still,
-- leaning left, leaning right, cracked.
function Room.egg(parent: Instance, props: { [string]: any }): (ImageLabel, (number) -> ())
	props.AnchorPoint = Vector2.new(0.5, 30 / 32)
	props.Size = UDim2.fromOffset(128, 128)
	local label = picture(parent, "egg", props)
	local function show(frame: number)
		Sprites.show(label, frame, 32, 4, 1)
	end
	show(0)
	return label, show
end

return Room
