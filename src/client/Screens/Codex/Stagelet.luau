--!strict
-- A tiny stage in the Codex's combat guide: one hero launches a dummy, another one jumps
-- in. Both are the player's own if they have fitting ones, with the moves they really
-- have.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local Kit = require("../../UI")
local MoveText = require("../../Battle/MoveText")
local Paper = require("./Paper")
local Store = require("../../App/Store")

local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Stagelet = {}

Stagelet.HEIGHT = 176

local FLOOR = 26 -- height of the ground
local SCALE = 0.75
local DUMMY = "redwake_deckhand"
local LOOP = 4 -- seconds
local FIRST, SECOND, LAND = 0.7, 1.9, 2.9 -- the launch, the chase, and back on the floor
-- Where a launch puts somebody, and how far they tip over.
local POSE: { [string]: { x: number, y: number, turn: number } } = {
	HIGH_FLOAT = { x = 0, y = -58, turn = -20 },
	LOW_FLOAT = { x = 0, y = -26, turn = -10 },
	KNOCKDOWN = { x = 10, y = -14, turn = 90 },
	KNOCKBACK = { x = 56, y = 0, turn = 12 },
}

export type Pair = { starter: string, slot: string, move: any, chaser: string, chase: any }

-- Who can show this state: somebody who launches into it and somebody who follows it.
-- The player's own units first.
function Stagelet.pair(state: string): Pair
	local order: { string } = {}
	for _, own in { true, false } do
		for _, id in Units.roster do
			if (Store.profile.roster[id] ~= nil) == own then
				table.insert(order, id)
			end
		end
	end
	local starter, slot, move = "", "", nil :: any
	for _, id in order do
		for _, try in { "ATTACK", "SKILL", "ULT" } do
			local def: any = Moves[(Units.byId[id].kit :: any)[try]]
			if starter == "" and MoveText.applies(def) == state then
				starter, slot, move = id, try, def
			end
		end
	end
	for _, id in order do
		local chase: any = Moves[(Units.byId[id].kit :: any).CHASE]
		if id ~= starter and table.find(chase.triggers or {}, state) then
			return { starter = starter, slot = slot, move = move, chaser = id, chase = chase }
		end
	end
	error(`nobody follows a {state}`)
end

local function skin(id: string): string?
	local own = Store.profile.roster[id]
	return if own then own.skin else nil
end

-- Plays it over and over in `parent`. Standing still at the best moment if the player
-- asked for less movement.
function Stagelet.play(parent: Frame, state: string, pair: Pair)
	local width = parent.Size.X.Offset
	local box = Paper.frame(parent, {
		Name = "Stagelet",
		BackgroundColor3 = Color3.fromRGB(168, 208, 220),
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, Stagelet.HEIGHT),
	})
	Paper.frame(box, {
		Name = "Floor",
		BackgroundColor3 = Color3.fromRGB(150, 122, 98),
		Position = UDim2.new(0, 0, 1, -FLOOR),
		Size = UDim2.new(1, 0, 0, FLOOR),
	})
	Paper.frame(box, {
		Name = "FloorEdge",
		BackgroundColor3 = Color3.fromRGB(196, 168, 132),
		Position = UDim2.new(0, 0, 1, -FLOOR),
		Size = UDim2.new(1, 0, 0, 4),
	})
	local feet = Stagelet.HEIGHT - FLOOR / 2
	local target = Vector2.new(width * 0.66, feet)
	local function hero(id: string, x: number, z: number): Kit.Figure
		return Kit.figure(box, {
			unitId = id,
			skin = skin(id),
			scale = SCALE,
			Position = UDim2.fromOffset(x, feet),
			ZIndex = z,
		})
	end
	local starter = hero(pair.starter, width * 0.4, 4)
	local chaser = hero(pair.chaser, width * 0.16, 3)
	local dummy = Kit.figure(box, {
		unitId = DUMMY,
		look = -1,
		scale = SCALE,
		shadow = false,
		Position = UDim2.fromOffset(target.X, target.Y),
		ZIndex = 2,
	})
	local word = Kit.heading(box, BattleTheme.STATE_LABEL[state] .. "!", {
		Name = "Word",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Size = UDim2.fromOffset(170, 24),
		TextColor3 = Kit.Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 6,
		fit = true,
	})
	local icon = Kit.icon(box, state, {
		Name = "State",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 32),
		ZIndex = 6,
	})
	local pose = POSE[state]
	local struck = 0
	local function show(t: number)
		local up = math.clamp((t - FIRST) / 0.18, 0, 1) * (1 - math.clamp((t - LAND) / 0.25, 0, 1))
		-- The chase shakes the target once more.
		local shake = if t > SECOND and t < SECOND + 0.3 then math.round(math.sin(t * 60)) * 4 else 0
		dummy.root.Position = UDim2.fromOffset(target.X + pose.x * up + shake, target.Y + pose.y * up)
		if dummy.image then
			dummy.image.Rotation = pose.turn * up
		end
		-- The chaser runs up to the target and back.
		local run = math.clamp((t - SECOND + 0.35) / 0.3, 0, 1) * (1 - math.clamp((t - LAND) / 0.4, 0, 1))
		chaser.root.Position = UDim2.fromOffset(width * (0.16 + 0.3 * run) + pose.x * run, feet + pose.y * run * 0.6)
		local lit = t > FIRST and t < LAND
		word.Visible, icon.Visible = lit, lit
	end
	if Kit.Motion.reduced then
		show(SECOND)
		return
	end
	Kit.Motion.loop(box, function(seconds)
		local t = seconds % LOOP
		if t < FIRST - 0.3 then
			struck = 0
		elseif struck == 0 then
			struck = 1
			starter:play(pair.slot)
		elseif struck == 1 and t > SECOND - 0.35 then
			struck = 2
			chaser:play("CHASE")
		end
		show(t)
	end)
end

return Stagelet
