--!strict
-- The five parts of a unit's kit in plain words. Tapping one shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guide = require("../Codex/Guide")
local Icons = require("../../Battle/Icons")
local Kit = require("../../UI")
local MoveText = require("../../Battle/MoveText")
local Parts = require("./Parts")
local Press = require("../../UI/Press")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local KitTab = {}

local ROW = 82
local ORDER = { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" }

-- "Every 3 turns", for the parts that need a rest.
local function rest(move: any, slot: string): string
	local turns = if slot == "SKILL"
		then move.cooldown or Config.SKILL_COOLDOWN
		elseif slot == "ULT" then move.cooldown or Config.ULT_COOLDOWN
		else nil
	return if turns then `Rests {turns} turns` elseif slot == "ATTACK" then "Any time" else "By itself"
end

-- When it can be used again, and the statuses in it in plain words.
local function about(move: any, slot: string): string
	local lines = { rest(move, slot) .. "." }
	for _, effect in move.effects or {} do
		local line = if effect.status then Text.status(effect.status) else nil
		if line and not table.find(lines, line) then
			table.insert(lines, line)
		end
	end
	return table.concat(lines, " ")
end

function KitTab.draw(view: Parts.View)
	local area, unitId = view.area, view.unitId
	area:ClearAllChildren()
	local def = Units.byId[unitId]
	-- As this player has it, so an awakened Ult shows its real numbers.
	local unit = Snapshot.fromProfile(Store.profile, unitId)
	for i, slot in ORDER do
		local move: any = if slot == "PASSIVE" then unit.passive else (unit.kit :: any)[slot]
		local row = Press.button("Part_" .. slot)
		row.Position = UDim2.fromOffset(0, (i - 1) * ROW)
		row.Size = UDim2.new(1, 0, 0, ROW - 4)
		row.Parent = area
		Kit.panel(row, {
			Name = "Back",
			tone = "raised",
			edge = if slot == "CHASE" then Theme.GOLD else nil,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 0,
		})
		local art = Icons.image(row, {
			Name = "Art",
			Position = UDim2.fromOffset(8, 12),
			Size = UDim2.fromOffset(54, 54),
			BackgroundTransparency = 0,
			BackgroundColor3 = Icons.backdrop(unitId, def.element),
		})
		Icons.setMove(art, unitId, slot)
		Kit.body(row, move.name, {
			Name = "PartName",
			Position = UDim2.fromOffset(72, 5),
			Size = UDim2.new(1, -176, 0, 22),
			TextColor3 = Theme.GOLD,
			fit = true,
		})
		Kit.heading(row, slot, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 6),
			Size = UDim2.fromOffset(96, 18),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local chase = slot == "CHASE"
		Kit.body(row, if slot == "PASSIVE" then move.text else MoveText.describe(move), {
			Name = "Does",
			Position = UDim2.fromOffset(72, 27),
			Size = UDim2.new(1, if chase then -130 else -82, 0, if chase then 24 else 46),
			TextSize = 15,
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
		if chase then
			-- The states it waits for, and the one it leaves.
			local icons = Kit.chase(row, unitId, { Position = UDim2.fromOffset(72, 51), size = 22 })
			local left = 80 + icons.Size.X.Offset
			Kit.body(row, `After {string.lower(MoveText.waitsFor(move))}`, {
				Name = "When",
				Position = UDim2.fromOffset(left, 51),
				Size = UDim2.new(1, -58 - left, 0, 22),
				TextSize = 14,
				TextColor3 = Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
			Kit.button(row, {
				Name = "HowChases",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -8, 1, -8),
				Size = UDim2.fromOffset(40, 40),
				icon = "INFO",
				kind = "secondary",
				onPress = function()
					Guide.window("CHASES")
				end,
			})
		end
		Press.bind(row, {
			press = function()
				if slot ~= "PASSIVE" then
					view.play(slot)
				end
				Kit.tip(row, move.name, about(move, slot))
			end,
		})
	end
end

return KitTab
