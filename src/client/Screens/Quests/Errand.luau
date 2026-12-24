--!strict
-- The errand of one townsperson in a window: who asks, what to do, what it pays, and
-- the way there. Opens on the plaza and from the TOWN tab of the quests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Router = require("../../App/Router")
local Screens = require("../../Screens")
local TaskRow = require("./TaskRow")
local Town = require("../../App/Town")

local Townsfolk = require(ReplicatedStorage.Shared.Data.Townsfolk)

local Theme = Kit.Theme

local SIZE = Vector2.new(640, 372)
local LEFT = 176

local Errand = {}

-- A head shot; Crease has none and shows the face of the pet.
function Errand.face(parent: Instance, person: Townsfolk.Person, size: number, props: { [string]: any }): ImageLabel
	local all: { [string]: any } = { Size = UDim2.fromOffset(size, size) }
	for key, value in props do
		all[key] = value
	end
	if person.unit == "CREASE" then
		all.petId = nil
		return Kit.petFace(parent, "paper_crane", all)
	end
	return Kit.portrait(parent, person.unit, all)
end

-- Where an errand is done, or nil if that isn't open.
local function placeOf(errand: Townsfolk.Errand): (string?, (() -> ())?)
	local goal = errand.goal
	local win = goal.win
	if win then
		local screen = if win.stage or win.flawless or win.combo then "Stages" else "Team"
		return if Screens.canOpen(screen) then screen else nil,
			function()
				Router.open(screen, if win.stage then { stageId = win.stage } else nil)
			end
	end
	local place = TaskRow.place(goal.count or goal.best)
	if not place then
		return nil, nil
	end
	return place.screen, function()
		TaskRow.go(place)
	end
end

function Errand.canGo(errand: Townsfolk.Errand): boolean
	return placeOf(errand) ~= nil
end

function Errand.go(errand: Townsfolk.Errand)
	local screen, open = placeOf(errand)
	if screen and open then
		open()
	end
end

function Errand.open(neighbor: Town.Neighbor)
	local view = neighbor.errand
	if not view then
		return
	end
	local person, errand, task = neighbor.person, view.errand, view.task
	local window = Kit.window({ title = "ERRAND", tone = "teal", size = SIZE })
	local body = window.body

	local stage = Kit.panel(body, { Name = "Stage", tone = "raised", Size = UDim2.fromOffset(LEFT, 218) })
	if person.unit == "CREASE" then
		Kit.pet(stage, { petId = "paper_crane", scale = 1.5, Position = UDim2.fromOffset(LEFT / 2, 130) })
	else
		Kit.figure(stage, { unitId = person.unit, Position = UDim2.fromOffset(LEFT / 2, 154), ZIndex = 2 })
	end
	Kit.heading(stage, person.name, {
		Name = "Name",
		Position = UDim2.fromOffset(6, 170),
		Size = UDim2.new(1, -12, 0, 20),
		TextSize = Theme.SMALL,
		TextColor3 = Theme.GOLD,
		ZIndex = 3,
		fit = true,
	})
	Kit.body(stage, person.role, {
		Name = "Role",
		Position = UDim2.fromOffset(6, 192),
		Size = UDim2.new(1, -12, 0, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		fit = true,
	})

	local x, wide = LEFT + 18, window.size.X - LEFT - 18
	Kit.body(body, `Errand {errand.index} of {#person.errands}`, {
		Name = "Count",
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(wide, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
	})
	Kit.body(body, errand.text, {
		Name = "Text",
		Position = UDim2.fromOffset(x, 22),
		Size = UDim2.fromOffset(wide, 62),
		TextSize = 24,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	Kit.bar(body, {
		Position = UDim2.fromOffset(x, 94),
		Size = UDim2.fromOffset(wide, 26),
		value = task.progress,
		max = task.target,
		tone = if task.ready then "green" else "gold",
	})
	local pay = Kit.panel(body, {
		Name = "Pays",
		tone = "raised",
		Position = UDim2.fromOffset(x, 134),
		Size = UDim2.fromOffset(wide, 84),
	})
	Kit.body(pay, "For your help", {
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.fromScale(0.4, 1),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	TaskRow.chips(pay, errand.reward, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0) })

	local function button(name: string, text: string, kind: string, right: number, width: number, press: (any) -> ())
		return Kit.button(body, {
			Name = name,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -right, 1, 0),
			Size = UDim2.fromOffset(width, 54),
			text = text,
			kind = kind,
			onPress = press,
		})
	end
	Kit.button(body, {
		Name = "Why",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(LEFT, 54),
		text = "WHAT FOR?",
		kind = "quiet",
		onPress = function()
			window.close()
			Town.ask(errand)
			Errand.open(neighbor)
		end,
	})
	local far = Errand.canGo(errand)
	if not view.taken then
		button("Take", "I'M ON IT!", "primary", 0, 220, function(pressed)
			if Act.run(pressed, "Town.take", { errand = errand.id }).ok and not window.closed then
				Kit.Sound.confirm()
				window.close()
			end
		end)
		button("Later", "LATER", "quiet", 232, 150, window.close)
	elseif far then
		button("Go", "GO", "primary", 0, 220, function()
			window.close()
			Errand.go(errand)
		end)
		button("Later", "LATER", "quiet", 232, 150, window.close)
	else
		button("Later", "LATER", "quiet", 0, 220, window.close)
	end
end

return Errand
