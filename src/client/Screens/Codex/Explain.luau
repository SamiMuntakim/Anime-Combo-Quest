--!strict
-- What an enemy does and how to beat it, in plain words. All of it is read from the
-- enemy's own moves, passive and numbers, so it is right after every change of them.
-- For a new kind of passive (BattleSim/Types PassiveDef) add a rule to TIPS, and a line
-- to `numbers` if it has a number worth knowing: tests/client/codex fails for one that
-- isn't explained.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTheme = require("../../Battle/Theme")
local MoveText = require("../../Battle/MoveText")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)
local Fighters = require(ReplicatedStorage.Shared.Data.Fighters)
local Mobs = require(ReplicatedStorage.Shared.Data.Mobs)
local Moves = require(ReplicatedStorage.Shared.Data.Moves)
local Raids = require(ReplicatedStorage.Shared.Data.Raids)
local Statuses = require(ReplicatedStorage.Shared.BattleSim.Statuses)

export type Move = { slot: string, name: string, plain: string, exact: string }

local Explain = {}

local SLOTS = { "ATTACK", "SKILL", "ULT", "CHASE" }
local MOST_TIPS = 3

---------------------------------------------------------------------------
-- Small words
---------------------------------------------------------------------------

local function percent(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

local function status(id: string?): string
	local info = BattleTheme.STATUS[id or ""]
	return if info then info.label else "something odd"
end

local function list(words: { string }): string
	if #words < 2 then
		return words[1] or ""
	end
	local all = table.clone(words)
	local last = table.remove(all) :: string
	return `{table.concat(all, ", ")} and {last}`
end

local function capital(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function nth(n: number): string
	return if n == 1
		then "every turn"
		elseif n == 2 then "every 2nd turn"
		elseif n == 3 then "every 3rd turn"
		else `every {n}th turn`
end

---------------------------------------------------------------------------
-- Moves
---------------------------------------------------------------------------

local AIM: { [string]: string } = {
	FRONT = "someone in your front row",
	BACK = "someone in your back row",
	LOWEST_HP = "your weakest hero",
	MARKED = "whoever has a Mark",
}
local AT: { [string]: string } = {
	AOE_ENEMY = "your whole team",
	SINGLE_ALLY = "a friend",
	LOWEST_HP_ALLY = "the weakest friend",
	AOE_ALLY = "the whole crew",
	SELF = "itself",
}
local SCOPE: { [string]: string } = {
	SELF = "itself",
	ALLIES = "the whole crew",
	LOWEST_HP_ALLY = "the weakest friend",
	ENEMIES = "your whole team",
	LOWEST_HP_ENEMY = "your weakest hero",
	RANDOM_ENEMY = "one of your heroes",
	OTHERS = "the neighbors",
}
local LAUNCH: { [string]: string } = {
	HIGH_FLOAT = "throws them high up",
	LOW_FLOAT = "bumps them up a little",
	KNOCKDOWN = "knocks them down",
	KNOCKBACK = "knocks them back",
}

local function target(move: any): string
	if move.slot == "CHASE" then
		return "that hero again"
	end
	local whom = AT[move.target or ""] or AIM[move.aim or ""] or "one hero"
	return if move.target == "SPLASH_ENEMY" then `{whom} and the neighbors` else whom
end

local function onAllies(move: any): boolean
	return move.target == "SINGLE_ALLY"
		or move.target == "LOWEST_HP_ALLY"
		or move.target == "AOE_ALLY"
		or move.target == "SELF"
end

-- One effect as "gives them Burn"; nil for what nobody needs to know. `said` is whom the
-- sentence is about already.
local function clause(e: any, move: any, said: string?): (string?, string?)
	local scope = e.scope or "TARGETS"
	local whom = SCOPE[scope] or target(move)
	local them = if whom == said and whom ~= "itself" then "them" else whom
	if e.op == "DAMAGE" then
		if e.mult == 0 or scope == "OTHERS" then
			return nil, said -- "and the neighbors" says it already
		end
		return `hits {them}{if e.ignoreDef then " right through Defense" else ""}`, whom
	elseif e.op == "HEAL" then
		return if whom == "itself" then "heals up" else `heals {them}`, whom
	elseif e.op == "SHIELD" then
		return if whom == "itself" then "puts up a Shield" else `gives {them} a Shield`, whom
	elseif e.op == "STATUS" then
		local often = if e.chance == nil or e.chance >= 1
			then ""
			elseif e.chance == 0 then ""
			elseif e.chance >= 0.5 then "often "
			else "sometimes "
		local only = if e.sureVs and e.chance == 0 then ` if they have {status(e.sureVs)}` else ""
		if whom == "itself" then
			return `{often}gets {status(e.status)}`, whom
		end
		return `{often}gives {them} {status(e.status)}{only}`, whom
	elseif e.op == "CLEANSE" then
		return `wipes debuffs off {them}`, whom
	elseif e.op == "DISPEL" then
		return `wipes boosts off {them}`, whom
	elseif e.op == "SKILL_CHARGE" then
		return "gets the Skill back sooner", said
	elseif e.op == "ULT_CHARGE" then
		return "gets the Ult back sooner", said
	elseif e.op == "BAR" then
		if e.amount > 0 then
			return if whom == "itself" then "gets its next turn sooner" else `gives {them} the next turn sooner`, whom
		end
		return `makes {them} wait longer for a turn`, whom
	elseif e.op == "BAR_STEAL" then
		return `steals turn bar from {them}`, whom
	elseif e.op == "TAUNT" then
		return "makes everybody aim here", said
	elseif e.op == "GUARD" then
		return "guards the weakest friend", said
	elseif e.op == "COMBO" then
		return LAUNCH[e.state], said
	end
	return nil, said
end

local function sentence(effects: { any }, move: any): string
	local parts: { string } = {}
	local said: string? = nil
	for _, e in effects do
		local text
		text, said = clause(e, move, said)
		if text and not table.find(parts, text) then
			table.insert(parts, text)
		end
	end
	return if #parts == 0 then "" else capital(list(parts)) .. "."
end

-- "Hits your weakest hero and gives them Poison."
function Explain.move(move: any): string
	local text = sentence(move.effects, move)
	if move.slot == "CHASE" then
		return `After a {string.lower(MoveText.waitsFor(move))}: {string.lower(string.sub(text, 1, 1))}{string.sub(
			text,
			2
		)}`
	end
	return text
end

-- When it can be used, for players who want to count along.
local function rhythm(move: any): string
	if move.slot == "SKILL" then
		return `Every {move.cooldown or Config.SKILL_COOLDOWN} turns`
	elseif move.slot == "ULT" then
		local first = move.initialCooldown or Config.ULT_INITIAL_COOLDOWN
		local again = move.cooldown or Config.ULT_COOLDOWN
		return if again > 20 then `Once, on turn {first}` else `From turn {first}, every {again} turns`
	elseif move.slot == "CHASE" then
		return "Once in every chain"
	end
	return "Any turn"
end

---------------------------------------------------------------------------
-- Who
---------------------------------------------------------------------------

export type Who = {
	id: string,
	name: string,
	title: string,
	element: string,
	kit: { [string]: string },
	passive: any,
	stats: { hp: number, atk: number, def: number, spd: number? }?, -- at level 1; none for raids
	raid: any, -- Raids.BossDef
}

function Explain.who(id: string): Who
	local mob = Mobs.byId[id]
	if mob then
		return {
			id = id,
			name = mob.name,
			title = mob.title,
			element = mob.element,
			kit = mob.kit :: any,
			passive = mob.passive,
			stats = mob.stats,
			raid = nil,
		}
	end
	local boss = Raids.bosses[id]
	return {
		id = id,
		name = boss.name,
		title = boss.title,
		element = boss.element,
		kit = boss.kit :: any,
		passive = boss.passive,
		stats = nil,
		raid = boss,
	}
end

-- The exact line of a unit card, told from the player's side: a card says "your team" and means
-- the team of whoever makes the move.
local function exactly(move: any): string
	local text = MoveText.describe(move)
	text = string.gsub(text, "your team", "its team")
	text = string.gsub(text, "ALL enemies", "your whole team")
	text = string.gsub(text, "each enemy", "each hero")
	return `{text}. {rhythm(move)}.`
end

function Explain.moves(id: string): { Move }
	local who = Explain.who(id)
	local out: { Move } = {}
	local function add(slot: string, moveId: string, from: string?)
		local move: any = Moves[moveId]
		table.insert(out, {
			slot = slot,
			name = move.name,
			plain = (if from then from .. ": " else "") .. Explain.move(move),
			exact = exactly(move),
		})
	end
	for _, slot in SLOTS do
		if who.kit[slot] then
			add(slot, who.kit[slot])
		end
	end
	for _, phase in if who.passive then who.passive.phases or {} else {} do
		for _, slot in SLOTS do
			local moveId = if phase.moves then phase.moves[slot] else nil
			if moveId then
				add(slot, moveId, `From {percent(phase.below)} HP`)
			end
		end
	end
	return out
end

-- Every effect it can put on the player's team, with the new moves of its phases.
local function eachEffect(who: Who, fn: (e: any, move: any) -> ())
	local ids: { string } = {}
	for _, slot in SLOTS do
		table.insert(ids, who.kit[slot])
	end
	for _, phase in if who.passive then who.passive.phases or {} else {} do
		for _, moveId in phase.moves or {} do
			table.insert(ids, moveId)
		end
		for _, e in phase.effects or {} do
			fn(e, { target = "SELF" })
		end
	end
	for _, moveId in ids do
		local move: any = Moves[moveId]
		for _, e in move.effects do
			fn(e, move)
		end
	end
end

---------------------------------------------------------------------------
-- How to beat it
---------------------------------------------------------------------------

-- What a list of passive effects does to its own side: "Attack Up", "a Shield".
local function gains(effects: { any }): string
	local out = {}
	for _, e in effects do
		local word = if e.op == "SHIELD"
			then "a Shield"
			elseif e.op == "HEAL" then "HP back"
			elseif e.op == "STATUS" and not Statuses.isDebuff(e.status) then status(e.status)
			else nil
		if word and not table.find(out, word) then
			table.insert(out, word)
		end
	end
	return list(out)
end

-- What it does to somebody else: "Silence", "a hit".
local function harms(effects: { any }, own: boolean): string
	local out = {}
	for _, e in effects do
		local self = e.scope == "SELF" or (own and (e.scope == nil or e.scope == "TARGETS"))
		if self or e.scope == "ALLIES" then
			continue
		end
		local word = if e.op == "DAMAGE"
			then "a hit"
			elseif e.op == "STATUS" and Statuses.isDebuff(e.status) then status(e.status)
			else nil
		if word and not table.find(out, word) then
			table.insert(out, word)
		end
	end
	return list(out)
end

-- What it does to itself that is bad for it: the plan is to set this off.
local function backfires(effects: { any }, own: boolean): string?
	for _, e in effects do
		local self = e.scope == "SELF" or (own and (e.scope == nil or e.scope == "TARGETS"))
		if self and e.op == "STATUS" and Statuses.isDebuff(e.status) then
			return `gives {if e.status == "STUN" then "it a Stun" else "it " .. status(e.status)}`
		elseif self and e.op == "DISPEL" then
			return "takes its boosts away"
		end
	end
	return nil
end

type Rule = { fields: { string }, tip: (who: Who, passive: any) -> string? }

local function nameOf(id: string?): string?
	return if id then Fighters.get(id).name else nil
end

-- In order: what decides the fight comes first. A tip is one or two short sentences.
local TIPS: { Rule } = {
	{
		fields = { "immuneWhile" },
		tip = function(who, passive)
			local ally = nameOf(passive.immuneWhile.ally)
			return if ally
				then `Beat {ally} first. Until then nothing hurts {who.name}.`
				else `Beat the others first. Until then nothing hurts {who.name}.`
		end,
	},
	{
		fields = { "reviveAlly" },
		tip = function(who, passive)
			return `Beat {who.name} before the others, or somebody gets back up with {percent(passive.reviveAlly.hp)} HP.`
		end,
	},
	{
		fields = { "protects" },
		tip = function(who, passive)
			local ally = nameOf(passive.protects.ally)
			if ally then
				return `Use moves that hit everybody: what lands on {ally} hurts {who.name}, too.`
			end
			return `Beat {who.name} first, or use moves that hit everybody. Stun, Freeze and Sleep also stop the blocking.`
		end,
	},
	{
		fields = { "damageCap" },
		tip = function(_, passive)
			return `Bring long chains, not big hits. One hit takes {percent(passive.damageCap)} of the HP at most.`
		end,
	},
	{
		fields = { "onChained", "onLongChain" },
		tip = function(_, passive)
			local rule = passive.onChained or passive.onLongChain
			local own = passive.onChained == nil
			local bad = backfires(rule.effects, own)
			if bad then
				return `Land a chain with {rule.chases} or more chases: that {bad}.`
			end
			local harm = harms(rule.effects, own)
			return if harm ~= ""
				then `Whoever ends a chain of {rule.chases} or more gets {harm}. Let a hero finish who can take it.`
				else `A chain of {rule.chases} or more only helps this one. Keep chains short.`
		end,
	},
	{
		fields = { "noHealingWith" },
		tip = function(_, passive)
			local words = {}
			for _, id in passive.noHealingWith do
				table.insert(words, status(id))
			end
			return `Bring {table.concat(words, " or ")}. While that lasts, there is no healing.`
		end,
	},
	{
		fields = { "onBattleStart" },
		tip = function(who, passive)
			for _, e in passive.onBattleStart do
				if e.op == "STATUS" and e.status == "SLEEP" then
					return `Let {who.name} sleep and beat the others. No moves that hit everybody!`
				end
			end
			local gain = gains(passive.onBattleStart)
			return if gain ~= "" then `Starts the fight with {gain}. Small hits first, big moves later.` else nil
		end,
	},
	{
		fields = { "onTurns" },
		tip = function(who, passive)
			local rule = passive.onTurns
			local harm = harms(rule.effects, true)
			local bad = backfires(rule.effects, true)
			local gain = gains(rule.effects)
			local when = capital(nth(rule.every))
			if harm ~= "" then
				return `{when} your team gets {harm}. Win quickly, or Stun {who.name} in time.`
			elseif gain ~= "" then
				return `{when} there is {gain}. Beat {who.name} early, or keep a Stun ready.`
			end
			return if bad then `{when} it {bad}. That's your moment!` else nil
		end,
	},
	{
		fields = { "onAllyDefeated" },
		tip = function(_, passive)
			local gain = gains(passive.onAllyDefeated)
			return if gain ~= ""
				then `Gets {gain} when a friend falls. Weaken everybody first, then beat them close together.`
				else nil
		end,
	},
	{
		fields = { "lastStand" },
		tip = function(who)
			return `Keep a small hit ready: once, {who.name} stays up with 1 HP.`
		end,
	},
	{
		fields = { "onStatusReceived" },
		tip = function(who, passive)
			local rule = passive.onStatusReceived
			local words = {}
			for _, id in rule.statuses or {} do
				table.insert(words, status(id))
			end
			local harm = harms(rule.effects, false)
			return `Don't put {if #words > 0 then table.concat(words, " or ") else "debuffs"} on {who.name}. {if harm
					~= ""
				then `You get {harm} back.`
				else "They don't stay."}`
		end,
	},
	{
		fields = { "damageVsStatus" },
		tip = function(_, passive)
			local worst, most = nil, 0
			for id, bonus in passive.damageVsStatus do
				if bonus > most then
					worst, most = id, bonus
				end
			end
			return `Hits heroes with {status(worst)} {percent(most)} harder. Cleanse it quickly!`
		end,
	},
	{
		fields = { "damageVsLowHp" },
		tip = function(_, passive)
			return `Keep everybody over {percent(passive.damageVsLowHp.below)} HP. Below that the hits get much harder.`
		end,
	},
	{
		fields = { "damagePerMissingHp" },
		tip = function(who)
			return `The less HP, the harder the hits. Don't leave {who.name} half beaten: finish in one go.`
		end,
	},
	{
		fields = { "phases" },
		tip = function(_, passive)
			local phases = passive.phases
			local last = phases[#phases]
			return if last.holds
				then `HP stops at {percent(last.below)} for a moment. Save your biggest move for after that.`
				elseif
					#phases > 1
				then `New tricks start at {percent(phases[1].below)} and {percent(last.below)} HP. Be healed up by then.`
				else `New tricks start at {percent(last.below)} HP. Be healed up by then.`
		end,
	},
	{
		fields = { "onInflict" },
		tip = function(_, passive)
			return `It feeds on {status(passive.onInflict.status)}. Cleanse that, or win quickly.`
		end,
	},
	{
		fields = { "immuneComboStates" },
		tip = function(_, passive)
			local blocked, works = {}, {}
			for state, label in BattleTheme.STATE_LABEL do
				table.insert(
					if table.find(passive.immuneComboStates, state) then blocked else works,
					string.lower(label)
				)
			end
			table.sort(blocked)
			table.sort(works)
			return `A {table.concat(blocked, " or ")} does nothing. Start your chains with a {table.concat(
				works,
				" or "
			)}.`
		end,
	},
	{
		fields = { "immuneStatuses" },
		tip = function(_, passive)
			local words = {}
			for _, id in passive.immuneStatuses do
				table.insert(words, status(id))
			end
			return `{list(words)} {if #words == 1 then "does" else "do"} nothing here.`
		end,
	},
}

-- What its moves ask for, after the passive.
local function moveTips(who: Who): { string }
	local seen: { [string]: boolean } = {}
	local out: { string } = {}
	local function say(key: string, text: string)
		if not seen[key] then
			seen[key] = true
			table.insert(out, text)
		end
	end
	eachEffect(who, function(e, move)
		if
			e.op == "HEAL"
			and (onAllies(move) or e.scope == "ALLIES" or e.scope == "LOWEST_HP_ALLY")
			and move.target ~= "SELF"
		then
			say("heal", `Beat {who.name} early. Every heal makes the fight longer.`)
		elseif e.op == "DISPEL" and not onAllies(move) and e.scope ~= "SELF" then
			say("dispel", "Hit first, boost later: your Shields and boosts get wiped off.")
		elseif e.op == "STATUS" then
			local id = e.status
			if id == "COUNTERATTACK" and not Statuses.isDebuff(id) then
				say("counter", "Strikes back at every attack. One big hit is better than many small ones.")
			elseif id == "DODGE" then
				say("dodge", "Dodges the next move. Waste a small hit on it first.")
			elseif Statuses.isDebuff(id) and e.scope ~= "SELF" and not onAllies(move) then
				if id == "PROVOKE" then
					say("taunt", `Whoever is Taunted has to aim at {who.name}. Save big moves until that ends.`)
				elseif id == "SLEEP" then
					say("cleanse", "Any hit wakes a sleeping hero. A Cleanse does, too.")
				elseif id == "SILENCE" then
					say("silence", "Silence blocks Skills and Ults. Use your big moves before it lands.")
				elseif id == "MARK" then
					say("mark", "Cleanse the Mark, or the next chase on that hero really hurts.")
				else
					say("cleanse", `Bring somebody who can Cleanse {status(id)}, or beat {who.name} first.`)
				end
			end
		end
	end)
	for _, slot in SLOTS do
		local move: any = if who.kit[slot] then Moves[who.kit[slot]] else nil
		if move and slot == "CHASE" and not MoveText.followsAll(move) then
			say(
				"chase",
				`Jumps in after a {string.lower(MoveText.waitsFor(move))}. Beat the friend who does that first.`
			)
		elseif move and slot == "ATTACK" and move.aim == "BACK" then
			say("back", "Aims at your back row, so don't hide your weakest hero there.")
		elseif move and slot == "ATTACK" and move.aim == "FRONT" then
			say("front", "Aims at your front row. Put your toughest hero there.")
		elseif move and slot == "ATTACK" and move.aim == "LOWEST_HP" then
			say("weak", "Goes for your weakest hero. Heal that one, or win first.")
		end
	end
	return out
end

-- At most three tips, the one that decides the fight first. Never empty.
function Explain.tips(id: string): { string }
	local who = Explain.who(id)
	local out: { string } = {}
	if who.raid then
		table.insert(out, who.raid.tip)
	end
	local passive = who.passive
	for _, rule in TIPS do
		for _, field in rule.fields do
			if passive and passive[field] then
				local text = rule.tip(who, passive)
				if text then
					table.insert(out, text)
				end
				break
			end
		end
	end
	for _, text in moveTips(who) do
		table.insert(out, text)
	end
	if #out == 0 then
		table.insert(out, "No tricks at all. Any good chain will do.")
	end
	while #out > MOST_TIPS do
		table.remove(out)
	end
	return out
end

-- The names of passive fields that the tips know, for the test.
function Explain.known(): { string }
	local out = {}
	for _, rule in TIPS do
		for _, field in rule.fields do
			table.insert(out, field)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- The numbers, for those who beat it a few times
---------------------------------------------------------------------------

-- The biggest value of each stat among the story's enemies, for the bars.
local most = { hp = 1, atk = 1, def = 1, spd = 1 }
for _, id in Mobs.order do
	for key, value in most do
		most[key] = math.max(value, (Mobs.byId[id].stats :: any)[key])
	end
end

-- Shares of the best, 0..1; nil for raid bosses.
function Explain.bars(id: string): { { label: string, value: number, share: number } }?
	local stats: any = Explain.who(id).stats
	if not stats then
		return nil
	end
	local out = {}
	for _, stat in { { "hp", "HP" }, { "atk", "ATK" }, { "def", "DEF" }, { "spd", "SPEED" } } do
		table.insert(out, { label = stat[2], value = stats[stat[1]], share = stats[stat[1]] / (most :: any)[stat[1]] })
	end
	return out
end

function Explain.numbers(id: string): { string }
	local who = Explain.who(id)
	local passive = who.passive or {}
	local out: { string } = {}
	local function say(text: string)
		table.insert(out, text)
	end
	if passive.protects then
		say(`Takes {percent(passive.protects.share)} of the damage aimed at friends.`)
	end
	if passive.damageCap then
		say(`One hit takes {percent(passive.damageCap)} of max HP at most. Burn and Poison don't count.`)
	end
	if passive.phases then
		for _, phase in passive.phases do
			say(
				`"{phase.name}" begins at {percent(phase.below)} HP{if phase.holds
					then ", and HP stops there first"
					else ""}.`
			)
		end
	end
	if passive.damagePerMissingHp then
		local rule = passive.damagePerMissingHp
		say(`{percent(rule.bonus)} more damage for every {percent(rule.step)} HP lost, {percent(rule.max)} at most.`)
	end
	if passive.damageVsLowHp then
		say(
			`{percent(passive.damageVsLowHp.bonus)} more damage to heroes under {percent(passive.damageVsLowHp.below)} HP.`
		)
	end
	local WHEN =
		{ onBattleStart = "At the start, the", lastStand = "The last", onAllyDefeated = "The", onTurns = "The" }
	for _, hook in { "onBattleStart", "onTurns", "onAllyDefeated", "lastStand" } do
		local rule = passive[hook]
		for _, e in if rule then rule.effects or rule else {} do
			local share = if e.scale then percent(e.mult) .. " of max HP" else nil
			if share and (e.op == "SHIELD" or e.op == "HEAL") then
				say(`{WHEN[hook]} {if e.op == "SHIELD" then "Shield" else "heal"} is {share}.`)
			elseif e.op == "STATUS" and e.amount then
				say(`{status(e.status)} is {percent(e.amount)}.`)
			end
		end
	end
	if who.raid then
		for _, difficulty in Raids.DIFFICULTIES do
			if #out < 5 then
				say(`{difficulty.name}: {Raids.pool(who.raid, difficulty, 1)} HP for one player.`)
			end
		end
	end
	return out
end

return Explain
