--!strict
-- A unit's + as a row of gems: one for each extra copy used so far, and empty
-- places for the ones still to come.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require("../Battle/Icons")
local Motion = require("./Motion")
local Paint = require("./Paint")
local Props = require("./Props")
local Theme = require("./Theme")

local Economy = require(ReplicatedStorage.Shared.Data.Economy)

local Pips = {}

local CELL = 11 -- art pixels

local function picture(lit: boolean): Paint.Picture
	return Paint.picture(`pip:{lit}`, CELL, CELL, function(canvas)
		local tone = Theme.tone("teal")
		local middle = CELL // 2
		for y = 0, CELL - 1 do
			for x = 0, CELL - 1 do
				local far = math.abs(x - middle) + math.abs(y - middle)
				if far > middle then
					continue
				elseif far == middle then
					Paint.set(canvas, x, y, Paint.pack(Theme.INK))
				elseif not lit then
					Paint.set(
						canvas,
						x,
						y,
						Paint.pack(if far == middle - 1 then Theme.EDGE else Theme.tone("panel").deep)
					)
				else
					local up = (x - middle) + (y - middle)
					local color = if up < -1 then tone.shine elseif up < 2 then tone.light else tone.base
					Paint.set(canvas, x, y, Paint.pack(color))
				end
			end
		end
	end)
end

-- Options: grade, size (of one gem, default 22), fresh (the last lit gem is
-- new and drops into its place).
function Pips.new(parent: Instance, props: Props.Props): Frame
	local grade, size = props.grade, props.size or CELL * 2
	local pitch = size + 4
	local root = Instance.new("Frame")
	root.Name = "Pips"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(pitch * Economy.GRADE_MAX - 4, size)
	Props.apply(root, props, { "grade", "size", "fresh" })
	for i = 1, Economy.GRADE_MAX do
		local lit = i <= grade
		local gem = Icons.image(root, {
			Name = if lit then "Lit" .. i else "Empty" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, (i - 1) * pitch + size / 2, 0.5, 0),
			Size = UDim2.fromOffset(size, size),
			ZIndex = if i == grade then 3 else 2,
		})
		Paint.apply(gem, picture(lit), if lit then Theme.tone("teal").light else Theme.EDGE)
		if props.fresh and i == grade then
			Motion.pop(gem, 3, 0.45)
		end
	end
	root.Parent = parent
	return root
end

return Pips
