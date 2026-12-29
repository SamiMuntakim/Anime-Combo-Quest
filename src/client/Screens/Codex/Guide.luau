--!strict
-- The combat guide: launches, chases, statuses, elements, battlefields and turns, each
-- with a picture or a live example. Part of the Codex, and a window for anywhere else a
-- player may wonder: `Guide.window("CHASES")`. Every number comes from the battle's own
-- config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local Kit = require("../../UI")
local MoveText = require("../../Battle/MoveText")
local Paper = require("./Paper")
local Stagelet = require("./Stagelet")
local Store = require("../../App/Store")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)
local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Query = require(ReplicatedStorage.Shared.BattleSim.Query)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local TeamChain = require(ReplicatedStorage.Shared.Meta.TeamChain)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Guide = {}

local function percent(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

---------------------------------------------------------------------------
-- The four launches
---------------------------------------------------------------------------

local STATES = { "HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK" }
local STATE_TEXT: { [string]: string } = {
	HIGH_FLOAT = "Way up in the air.",
	LOW_FLOAT = "A small hop off the ground.",
	KNOCKDOWN = "Flat on the floor.",
	KNOCKBACK = "Pushed a few steps away.",
}

local function states(flow: Paper.Flow, params: { [string]: any }, redraw: () -> ())
	local state: string = if STATE_TEXT[params.state] then params.state else STATES[1]
	flow.text(
		"Many moves launch their target. That is an open door for the next hero! There are four ways to be launched."
	)
	local pair = Stagelet.pair(state)
	Stagelet.play(flow.box(Stagelet.HEIGHT), state, pair)
	flow.text(
		`{Units.byId[pair.starter].name}'s {pair.move.name} launches, and {Units.byId[pair.chaser].name} jumps in with {pair.chase.name}.`,
		Paper.BLUE
	)
	local row = flow.box(56)
	for i, id in STATES do
		local wide = row.Size.X.Offset / #STATES
		Kit.button(row, {
			Name = id,
			Position = UDim2.fromOffset((i - 1) * wide, 0),
			Size = UDim2.fromOffset(wide - 6, 52),
			icon = id,
			iconSize = 32,
			tone = if id == state then "gold" else "quiet",
			onPress = function()
				params.state = id
				redraw()
			end,
		})
	end
	flow.item(state, BattleTheme.STATE_LABEL[state], STATE_TEXT[state])
	flow.text(
		"In a battle the icon hangs over the enemy. The same icons on your heroes' cards say which one they wait for."
	)
end

---------------------------------------------------------------------------
-- Chases
---------------------------------------------------------------------------

local function chases(flow: Paper.Flow)
	flow.text(
		"When an enemy is launched, a teammate who waits for that launch jumps in by itself. That's a chase! It may launch again, and so on."
	)
	local slots: { string } = {}
	for _, id in Teams.active(Store.profile).slots do
		if id ~= "" and Store.profile.roster[id] then
			table.insert(slots, id)
		end
	end
	local play = TeamChain.best(Snapshot.teamFromProfile(Store.profile, slots))
	if play and #play.links > 0 then
		flow.section("YOUR TEAM'S LONGEST CHAIN")
		local row = flow.box(70)
		local faces = { { id = slots[play.slot], trigger = nil :: string? } }
		for _, link in play.links do
			table.insert(faces, { id = slots[link.slot], trigger = link.trigger })
		end
		local pitch = math.min(96, (row.Size.X.Offset - 64) / math.max(#faces - 1, 1))
		for i, face in faces do
			local spot = Paper.frame(row, {
				Name = "Face" .. i,
				BackgroundColor3 = Paper.PAGE:Lerp(Theme.ELEMENT_COLOR[Units.byId[face.id].element], 0.4),
				Position = UDim2.fromOffset((i - 1) * pitch, 4),
				Size = UDim2.fromOffset(60, 60),
				ZIndex = 2,
			})
			Kit.portrait(spot, face.id, {
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.fromOffset(54, 54),
			}, Kit.skin(Store.profile.roster[face.id].skin))
			if face.trigger then
				Kit.icon(row, face.trigger, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset((i - 1) * pitch - (pitch - 60) / 2, 34),
					ZIndex = 3,
				})
			end
		end
		flow.text(`{Units.byId[slots[play.slot]].name} starts it, and it makes {play.hits} hits.`, Paper.BLUE)
	end
	flow.section("GOOD TO KNOW")
	flow.item("LINK", nil, "Everybody can chase once in every chain, whoever started it included.")
	flow.item(
		"ULT",
		nil,
		`Full team combo: when all 4 heroes are part of a chain, the team strikes every enemy: {percent(
			Config.TEAM_FINISH[4]
		)} Attack for the one you comboed, {percent(Config.TEAM_FINISH_OTHERS)} for the others.`
	)
	flow.item("SWAP", nil, "If two could jump in, the one who stands first in your team goes. Try another order!")
	flow.item("STUN", nil, "Heroes who are stunned, frozen or asleep can't chase.")
	flow.item(
		"MARK",
		nil,
		`A chase on a Marked enemy does {percent(Config.MARK_BONUS)} more damage and uses the Mark up.`
	)
end

---------------------------------------------------------------------------
-- Statuses
---------------------------------------------------------------------------

-- Everything that can hang over a fighter, except the chip for an enemy's own trick.
local STATUS: { [string]: string } = {
	PREY = "Somebody hunts it, and every hit from them hurts more than the last.",
	BURN = `Hurts at the start of every turn, usually for {percent(Config.BURN_ATK_MULT)} of the Attack of whoever lit it.`,
	POISON = `Hurts at the start of every turn, for {percent(Config.POISON_MAX_HP_PCT)} of max HP. Stacks up to {Config.POISON_MAX_STACKS} times.`,
	STUN = "Loses the next turn. No chases either.",
	CHARM = "Loses the next turn, but can still chase.",
	FREEZE = `Loses the next turn. The hit that breaks the ice does {percent(Config.SHATTER_BONUS)} more damage.`,
	SLEEP = `Sleeps for {Config.SLEEP_DURATION} turns, or until any hit.`,
	SILENCE = "No Skill and no Ult. Attacks and chases still work.",
	PROVOKE = "Has to aim at whoever taunted it.",
	MARK = `The next chase does {percent(Config.MARK_BONUS)} more damage.`,
	ATTACK_DOWN = `Usually {percent(Config.ATTACK_MOD)} less Attack.`,
	DEFENSE_DOWN = `Usually {percent(Config.DEFENSE_MOD)} less Defense.`,
	SHIELD = "Takes the damage before any HP is lost.",
	DODGE = "The next enemy move misses.",
	COUNTERATTACK = `Strikes back when attacked, with {percent(Config.COUNTER_MULT)} of an Attack.`,
	ATTACK_UP = `Usually {percent(Config.ATTACK_MOD)} more Attack.`,
	DEFENSE_UP = `Usually {percent(Config.DEFENSE_MOD)} more Defense.`,
	SPEED_UP = `Usually fills the turn bar {percent(Config.SPEED_MOD)} faster.`,
	SPEED_DOWN = `Usually fills the turn bar {percent(Config.SPEED_MOD)} slower.`,
	REGEN = `Usually heals {percent(Config.REGEN_MAX_HP_PCT)} of max HP at the start of every turn.`,
	TAUNT = "Enemies have to aim here.",
	GUARD = `Takes {percent(Config.GUARD_SHARE)} of the damage aimed at a friend.`,
	BRACE = `Takes {percent(Config.BRACE_MOD)} less damage from moves.`,
	LIFELINE = "The next enemy hit that would knock it out hits a rock instead. Lasts until the end of the next round, or until whoever tied it falls.",
	TIDE = "Holds stitches. Every chase of the team uses one to heal its weakest member.",
}
Guide.STATUS = STATUS

local function statuses(flow: Paper.Flow)
	flow.text(
		"Small icons over a fighter: something is up with them. Tap one in a battle to see exactly what and for how long."
	)
	local ids: { string } = {}
	for id in STATUS do
		table.insert(ids, id)
	end
	table.sort(ids, function(a: string, b: string): boolean
		return BattleTheme.STATUS[a].order < BattleTheme.STATUS[b].order
	end)
	for _, buff in { false, true } do
		flow.section(if buff then "GOOD ONES" else "BAD ONES", if buff then Paper.BLUE else Paper.RED)
		for _, id in ids do
			if BattleTheme.STATUS[id].buff == buff then
				flow.item(id, BattleTheme.STATUS[id].label, STATUS[id])
			end
		end
		if not buff then
			flow.text(
				"Whoever just lost a turn can't lose the next one, too. That counts for your team and for theirs.",
				Paper.SOFT,
				14
			)
		end
	end
end

---------------------------------------------------------------------------
-- Elements
---------------------------------------------------------------------------

local ELEMENTS = { "FIRE", "WIND", "WATER", "LIGHT", "DARK" }

local function elementName(id: string): string
	return string.sub(id, 1, 1) .. string.lower(string.sub(id, 2))
end

local function elements(flow: Paper.Flow)
	flow.text("Every fighter has an element. Some elements beat others.")
	local pairsOf: { { string } } = {}
	for _, a in ELEMENTS do
		for _, b in ELEMENTS do
			if Query.elementRelation(a :: any, b :: any) > 0 then
				table.insert(pairsOf, { a, b })
			end
		end
	end
	local columns = 2
	local row = flow.box(math.ceil(#pairsOf / columns) * 50)
	local wide = row.Size.X.Offset / columns
	for i, pair in pairsOf do
		local spot = Paper.frame(row, {
			Name = pair[1] .. "Beats" .. pair[2],
			BackgroundColor3 = Paper.SHADE,
			Position = UDim2.fromOffset((i - 1) % columns * wide, (i - 1) // columns * 50),
			Size = UDim2.fromOffset(wide - 8, 44),
		})
		Kit.icon(spot, pair[1], { Position = UDim2.fromOffset(12, 6) })
		Kit.icon(spot, pair[2], { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6) })
		Paper.words(spot, "beats", {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
	end
	flow.item(
		"ARROW_UP",
		"The better element",
		`{percent(Config.ELEMENT_ADV_DAMAGE - 1)} more damage and more critical hits.`
	)
	flow.item(
		"ARROW_DOWN",
		"The worse element",
		`{percent(1 - Config.GLANCE_DAMAGE)} less damage, and never a critical hit.`
	)
	flow.section("YOUR TEAM")
	local mine: { [string]: { string } } = {}
	for _, id in Teams.active(Store.profile).slots do
		local def = Units.byId[id]
		if def then
			mine[def.element] = mine[def.element] or {}
			table.insert(mine[def.element], def.name)
		end
	end
	for _, id in ELEMENTS do
		if mine[id] then
			flow.item(id, elementName(id), table.concat(mine[id], ", "))
		end
	end
	flow.text(
		"On a stage's page, green and red arrows on the enemies tell you who has it easy and who doesn't.",
		Paper.SOFT,
		14
	)
end

---------------------------------------------------------------------------
-- Battlefields
---------------------------------------------------------------------------

-- The rule of the furthest stage won that has one, and how many others were seen.
local function fields(flow: Paper.Flow)
	flow.text("Some places have a rule of their own. It's on nobody's side: it works for you and for them.")
	local seen: { { name: string, text: string, at: string } } = {}
	local had: { [string]: boolean } = {}
	local unseen = 0
	for _, chapter in StageData.chapters do
		for i, stageId in chapter.stages do
			local stage = StageData.get(stageId) :: StageData.StageDef
			local field = stage.field
			if field and not had[field.id] then
				had[field.id] = true
				if Stages.stars(Store.profile, stageId) > 0 then
					table.insert(seen, { name = field.name, text = field.text, at = `Stage {chapter.id}-{i}` })
				else
					unseen += 1
				end
			end
		end
	end
	flow.item(
		"MAP",
		"Where to read it",
		"On the stage's page, and at the start of the fight. Under PAUSE you can tap its name again."
	)
	flow.item(
		"STAR",
		"What to do with it",
		"Let it work for you: be ready when it helps, and be healed up when it doesn't."
	)
	flow.section("RULES YOU KNOW")
	if #seen == 0 then
		flow.text("None yet. The first ones wait in chapter 3.", Paper.SOFT)
	end
	for i = #seen, 1, -1 do -- the newest first
		flow.item(nil, seen[i].name, seen[i].text, seen[i].at)
	end
	if unseen > 0 then
		flow.item("LOCK", nil, `{unseen} more to find in the story.`)
	end
end

---------------------------------------------------------------------------
-- Turns
---------------------------------------------------------------------------

local function turns(flow: Paper.Flow)
	flow.text(
		"The thin bar under a fighter's HP fills up with Speed. Whoever has a full one acts, and starts over. The faces at the top run toward their turn: your team over the line, the enemy under it."
	)
	flow.text("On a turn, a fighter uses one of three moves.")
	local id = Teams.active(Store.profile).slots[1]
	id = if Units.byId[id or ""] then id else Units.roster[1]
	local kit: any = Units.byId[id].kit
	local text: { [string]: string } = {
		ATTACK = "Always ready.",
		SKILL = `Ready on the first turn, then usually every {Config.SKILL_COOLDOWN} turns.`,
		ULT = `The big one. Ready from turn {Config.ULT_INITIAL_COOLDOWN}, then usually every {Config.ULT_COOLDOWN} turns.`,
		CHASE = "Never picked: it happens by itself when somebody launches an enemy.",
	}
	flow.section(string.upper(Units.byId[id].name))
	for _, slot in { "ATTACK", "SKILL", "ULT", "CHASE" } do
		local move: any = Moves[kit[slot]]
		flow.item(nil, `{slot}: {move.name}`, text[slot], MoveText.describe(move))
	end
	flow.section("AUTO OR BY HAND")
	flow.item("PLAY", nil, "With AUTO on, your team fights by itself. Tap an enemy, and everybody aims there.")
	flow.item("SWAP", nil, "With AUTO off, you pick every move. That pays off against bosses.")
end

---------------------------------------------------------------------------

type Topic = {
	id: string,
	name: string,
	icon: string,
	draw: (flow: Paper.Flow, params: { [string]: any }, redraw: () -> ()) -> (),
}

Guide.TOPICS = {
	{ id = "STATES", name = "Launches", icon = "HIGH_FLOAT", draw = states },
	{ id = "CHASES", name = "Chases", icon = "KNOCKBACK", draw = chases },
	{ id = "TURNS", name = "Turns and moves", icon = "PLAY", draw = turns },
	{ id = "ELEMENTS", name = "Elements", icon = "FIRE", draw = elements },
	{ id = "STATUSES", name = "Icons over a fighter", icon = "POISON", draw = statuses },
	{ id = "FIELDS", name = "Places with rules", icon = "MAP", draw = fields },
} :: { Topic }

local ROW = 58

-- `params.topic`: what is open.
function Guide.draw(book: Paper.Book, params: { [string]: any }, redraw: () -> ())
	local topic: Topic = Guide.TOPICS[1]
	for _, other in Guide.TOPICS do
		topic = if other.id == params.topic then other else topic
	end
	for i, other in Guide.TOPICS do
		local row = Paper.row(
			book.left,
			"Topic_" .. other.id,
			{
				Position = UDim2.fromOffset(0, (i - 1) * ROW),
				Size = UDim2.new(1, 0, 0, ROW),
			},
			other == topic,
			function()
				params.topic = other.id
				redraw()
			end
		)
		Kit.icon(row, other.icon, { Position = UDim2.fromOffset(8, 12) })
		Paper.words(row, other.name, {
			Name = "TopicName",
			Position = UDim2.fromOffset(50, 0),
			Size = UDim2.new(1, -56, 1, -2),
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
	end
	Paper.title(book.right, string.upper(topic.name), {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 28),
		TextSize = Theme.HEADING,
	})
	topic.draw(
		Paper.flow(book.right, UDim2.fromOffset(0, 32), Vector2.new(book.size.X, book.size.Y - 32)),
		params,
		redraw
	)
end

-- The guide on its own, over whatever is on screen: also in the middle of a battle, and
-- before the Codex itself has opened.
function Guide.window(topic: string?, onClose: (() -> ())?)
	local window = Kit.window({
		title = "HOW FIGHTS WORK",
		tone = "teal",
		size = Vector2.new(880, 510),
		onClose = onClose,
	})
	local params: { [string]: any } = { topic = topic }
	local function draw()
		window.body:ClearAllChildren()
		Guide.draw(Paper.book(window.body, UDim2.new(), window.size, 0.3), params, draw)
	end
	draw()
end

return Guide
