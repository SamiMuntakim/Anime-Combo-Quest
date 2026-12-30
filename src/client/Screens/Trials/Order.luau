--!strict
-- The team of a trial, left to right as it will stand. If the player picks the
-- order, tapping two of them swaps their places. The button under each tells
-- what that hero can do: most players don't own them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Desk = require("./Desk")
local Hero = require("./Hero")
local Kit = require("../../UI")
local Press = require("../../UI/Press")

local Data = require(ReplicatedStorage.Shared.Data.Trials)
local TrialFight = require(ReplicatedStorage.Shared.Content.TrialFight)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Order = {}

local PITCH = 120
Order.SIZE = Vector2.new(4 * PITCH - 8, 202)

function Order.draw(parent: Frame, trial: Data.Trial, onChange: (() -> ())?)
	local held: number? = nil
	local row = Kit.group(parent, { Name = "Team", Size = UDim2.fromScale(1, 1) })
	local function draw()
		row:ClearAllChildren()
		local ids = TrialFight.team(trial, Desk.order(trial)) :: { string }
		local left = (Order.SIZE.X - (#ids * PITCH - 8)) / 2
		for i, unitId in ids do
			local x = left + (i - 1) * PITCH
			local tile = Kit.unitTile(row, {
				Name = "Place" .. i,
				Position = UDim2.fromOffset(x, 0),
				unitId = unitId,
				slot = i,
				selected = held == i,
				onPress = function()
					if trial.pick == "MOVES" then
						Hero.open(trial, unitId)
					elseif not held then
						held = i
						draw()
					else
						local first = held :: number
						held = nil
						if first ~= i then
							Desk.swap(trial, first, i)
							Kit.Sound.play("launch")
						end
						draw()
						if onChange and first ~= i then
							onChange()
						end
					end
				end,
			})
			if held and held ~= i then
				Kit.icon(tile.root, "SWAP", {
					Name = "Swap",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(56, 64),
					Size = UDim2.fromOffset(48, 48),
					ZIndex = 6,
				})
			end
			local about = Press.button("About" .. i)
			about.Position = UDim2.fromOffset(x, 162)
			about.Size = UDim2.fromOffset(112, 40)
			about.Parent = row
			Kit.panel(about, { Name = "Back", tone = "quiet", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
			Kit.icon(about, "INFO", { Position = UDim2.fromOffset(4, 8), Size = UDim2.fromOffset(24, 24) })
			Kit.body(about, Units.byId[unitId].name, {
				Name = "HeroName",
				Position = UDim2.fromOffset(31, 2),
				Size = UDim2.new(1, -36, 1, -4),
				TextSize = Theme.NOTE,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
			Press.bind(about, {
				press = function()
					Hero.open(trial, unitId)
				end,
			})
		end
	end
	draw()
	return row
end

-- How to use it, in one line.
function Order.help(trial: Data.Trial): string
	return if trial.pick == "MOVES"
		then "You pick every move"
		elseif trial.pick == "ORDER" then "Tap two to swap them. Then they fight by themselves"
		else "Tap two to swap them. You also pick the moves"
end

Order.helpColor = Theme.MUTED

return Order
