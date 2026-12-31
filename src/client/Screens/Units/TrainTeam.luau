--!strict
-- One button that levels the whole team evenly. It spends all there is, so a window
-- first shows what everyone gets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local Kit = require("../../UI")
local Parts = require("./Parts")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local TrainTeam = {}

local GAP = 12

-- The team in turn order, without empty places.
local function members(): { string }
	local out = {}
	for _, unitId in Teams.active(Store.profile).slots do
		if Store.profile.roster[unitId] then
			table.insert(out, unitId)
		end
	end
	return out
end

-- Why no level can be bought right now.
local function explain(short: string)
	local resource = string.match(short, "^NOT_ENOUGH_(.+)$")
	if resource then
		EarnGuide.open(resource)
	elseif short == "MAX_LEVEL" then
		Kit.toast("Your whole team is at the top level!", "good")
	else
		Kit.toast(Text.error(short), "info")
	end
end

-- `cheer` celebrates on the screen behind, once the window is closed.
local function open(cheer: (cue: string?) -> ())
	local window = Kit.window({ title = "TRAIN THE TEAM", tone = "teal", size = Vector2.new(560, 424) })
	local body = window.body
	local busy = false
	local function draw()
		local p, plan = Store.profile, Upgrades.teamPlan(Store.profile)
		if busy then
			return
		elseif plan.short then
			window.close() -- it was spent somewhere else meanwhile
			return
		end
		body:ClearAllChildren()
		local team = members()
		Kit.body(body, "Your lowest heroes level up first, with all you have.", {
			Name = "How",
			Size = UDim2.new(1, 0, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Theme.MUTED,
			fit = true,
		})
		local wide = #team * Kit.UNIT_SIZE.X + (#team - 1) * GAP
		local row = Kit.group(body, {
			Name = "Team",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 32),
			Size = UDim2.fromOffset(wide, Kit.UNIT_SIZE.Y + 32),
		})
		for i, unitId in team do
			local unit, level = p.roster[unitId], plan.levels[unitId]
			local x = (i - 1) * (Kit.UNIT_SIZE.X + GAP)
			Kit.unitTile(row, {
				Name = "Unit_" .. unitId,
				unitId = unitId,
				awakening = unit.awakening,
				skin = unit.skin,
				Position = UDim2.fromOffset(x, 0),
			})
			Kit.heading(row, if level > unit.level then `{unit.level} > {level}` else tostring(unit.level), {
				Name = "After_" .. unitId,
				Position = UDim2.fromOffset(x, Kit.UNIT_SIZE.Y + 2),
				Size = UDim2.fromOffset(Kit.UNIT_SIZE.X, 30),
				TextSize = Theme.LABEL,
				TextColor3 = if level > unit.level then Theme.GOOD else Theme.MUTED,
				fit = true,
			})
		end
		local prices = Kit.group(body, {
			Name = "Prices",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 230),
			Size = UDim2.fromOffset(Parts.SIZE.X, 42),
		})
		Parts.costs(prices, 0, plan.costs)
		Kit.button(body, {
			Name = "Train",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 282),
			Size = UDim2.fromOffset(Parts.SIZE.X, 60),
			kind = "primary",
			icon = "ARROW_UP",
			text = `TRAIN: +{Text.plural(plan.gained, "LEVEL", "LEVELS")}`,
			onPress = function(button)
				busy = true
				local result = Act.run(button, "Roster.trainTeam")
				busy = false
				if result.ok then
					window.close()
					cheer("levelup")
					Kit.toast(`Your team gained {Text.plural(result.data.gained, "level")}!`, "good")
				elseif body.Parent then
					draw()
				end
			end,
		})
	end
	draw()
	window.scope:add(Store.on({ "roster", "wallet", "teams", "story" }, draw))
end

-- nil without a team to share it out to.
function TrainTeam.button(parent: Instance, cheer: (cue: string?) -> (), props: { [string]: any }): Kit.Button?
	if #members() < 2 then
		return nil
	end
	return Kit.button(parent, {
		Name = "TrainTeam",
		Position = props.Position,
		Size = props.Size,
		kind = "secondary",
		text = props.text,
		textSize = Theme.SMALL,
		icon = "TEAM",
		iconSize = 26,
		note = props.note,
		onPress = function()
			local short = Upgrades.teamPlan(Store.profile).short
			if short then
				explain(short)
			else
				open(cheer)
			end
		end,
	})
end

return TrainTeam
