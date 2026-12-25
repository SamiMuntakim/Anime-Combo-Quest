--!strict
-- Checks enemy passives, boss phases and battlefield rules for mistakes that would only
-- show in a battle, or not at all: a misspelt field, a boss nobody can hurt, a hook that
-- hits its own side. Every message says what to change. The fields are explained in
-- docs/01-gameplay/enemy-toolbox.md.

local Statuses = require("../../src/shared/BattleSim/Statuses")

local ToolboxRules = {}

ToolboxRules.TEXT = 90 -- letters a player is asked to read at once
ToolboxRules.CHIP = 16 -- letters on the battlefield's chip
ToolboxRules.TITLE = 24 -- letters in a phase's or pulse's big words

local function set(list: string): { [string]: boolean }
	local out = {}
	for word in string.gmatch(list, "%S+") do
		out[word] = true
	end
	return out
end

local EFFECT = set("op scope mult scale status amount duration adds chance count ignoreDef sureVs missingHpBonus")
local OPS = set("DAMAGE HEAL SHIELD STATUS CLEANSE DISPEL SKILL_CHARGE ULT_CHARGE TAUNT")
local SCOPES = set("TARGETS SELF ALLIES LOWEST_HP_ALLY ENEMIES LOWEST_HP_ENEMY RANDOM_ENEMY")
local PHASE = set("below name holds effects moves")
local FIELD = set("id name text pulses stats healing chases chainLimit longChain ultFrom")
local PULSE = set("every from on name effects")
local STATS = set("element side hp atk def critRate")
local ON = set("ALL A B FRONT BACK RANDOM RANDOM_EACH LOWEST LOWEST_EACH")
local ELEMENTS = set("FIRE WIND WATER LIGHT DARK")
local PASSIVE = set(
	"id name text maxHpPct critRateVsComboState damageVsStatus damagePerMissingHp damageVsLowHp prey healingPct "
		.. "poisonMaxStacks immuneComboStates overhealShield chaseVsStatus onBattleStart onDodge onKill onEachKill "
		.. "onChase onInflict onComboBlocked onLongChain noHealingWith lastStand phases immuneStatuses damageCap "
		.. "immuneWhile protects onAllyDefeated onStatusReceived onChained onTurns reviveAlly"
)
-- Hooks whose TARGETS is the unit itself.
local OWN = { "onBattleStart", "onKill", "onEachKill", "onChase", "onComboBlocked", "lastStand", "onAllyDefeated" }

type Say = (string) -> ()

local function known(say: Say, where: string, value: any, keys: { [string]: boolean })
	for key in value do
		if not keys[tostring(key)] then
			say(`{where}: there is no "{key}"`)
		end
	end
end

local function statuses(say: Say, where: string, list: { string })
	for _, id in list do
		if not table.find(Statuses.ORDER :: { string }, id) then
			say(`{where}: unknown status {id}`)
		end
	end
end

-- `own`: TARGETS is the unit itself, so what hurts needs a scope.
local function effects(say: Say, where: string, list: any, own: boolean)
	if type(list) ~= "table" or #list == 0 then
		say(`{where}: needs a list of effects`)
		return
	end
	for i, e in list do
		local at = `{where}, effect {i}`
		known(say, at, e, EFFECT)
		if not OPS[e.op] then
			say(`{at}: {e.op} doesn't work here`)
		end
		if e.scope and not SCOPES[e.scope] then
			say(`{at}: unknown scope {e.scope}`)
		end
		local hurts = e.op == "DAMAGE" or e.op == "DISPEL"
		if e.op == "STATUS" then
			statuses(say, at, { e.status or "(none)" })
			hurts = Statuses.isDebuff(e.status)
		end
		if own and hurts and (e.scope == nil or e.scope == "TARGETS") then
			say(`{at}: this lands on the unit itself; add scope = "ENEMIES" or another`)
		end
	end
end

local function text(say: Say, where: string, value: any, most: number)
	if type(value) ~= "string" or value == "" then
		say(`{where}: needs words for the player`)
	elseif #value > most then
		say(`{where}: {#value} letters, at most {most}`)
	end
end

-- `moves` is the table to look phase moves up in.
function ToolboxRules.passive(passive: any, moves: { [string]: any }): { string }
	local out: { string } = {}
	local function say(line: string)
		table.insert(out, line)
	end
	known(say, "passive", passive, PASSIVE)
	if type(passive.id) ~= "string" then
		say("passive: needs an id")
	end
	text(say, "passive name", passive.name, ToolboxRules.TITLE)
	text(say, "passive text", passive.text, ToolboxRules.TEXT)
	for _, hook in OWN do
		if passive[hook] and not (hook == "lastStand" and #passive[hook] == 0) then
			effects(say, hook, passive[hook], true)
		end
	end
	for _, hook in { "onDodge" } do
		if passive[hook] then
			effects(say, hook, passive[hook], false)
		end
	end
	for _, hook in { "onStatusReceived", "onChained" } do
		if passive[hook] then
			effects(say, hook, passive[hook].effects, false)
		end
	end
	for _, hook in { "onInflict", "onLongChain", "onTurns" } do
		if passive[hook] then
			effects(say, hook, passive[hook].effects, true)
		end
	end
	if passive.onStatusReceived then
		statuses(say, "onStatusReceived", passive.onStatusReceived.statuses or {})
	end
	statuses(say, "immuneStatuses", passive.immuneStatuses or {})
	if passive.onTurns and not (type(passive.onTurns.every) == "number" and passive.onTurns.every >= 1) then
		say("onTurns: needs every = 1 or more")
	end
	if passive.onChained and not (type(passive.onChained.chases) == "number" and passive.onChained.chases >= 1) then
		say("onChained: needs chases = 1 or more")
	end
	if passive.damageCap and (passive.damageCap < 0.05 or passive.damageCap >= 1) then
		say("damageCap: a share from 0.05 to 1")
	end
	if passive.protects and not (type(passive.protects.share) == "number" and passive.protects.share <= 1) then
		say("protects: needs share = 0 to 1")
	end
	if passive.reviveAlly and not (type(passive.reviveAlly.hp) == "number" and passive.reviveAlly.hp <= 1) then
		say("reviveAlly: needs hp = 0 to 1")
	end
	local line = 1
	for i, phase in passive.phases or {} do
		local where = `phase {i}`
		known(say, where, phase, PHASE)
		text(say, `{where} name`, phase.name, ToolboxRules.TITLE)
		if type(phase.below) ~= "number" or phase.below <= 0 or phase.below >= line then
			say(`{where}: below has to be under {line} and over 0`)
		else
			line = phase.below
		end
		if phase.effects then
			effects(say, where, phase.effects, true)
		elseif not phase.moves then
			say(`{where}: does nothing; give it effects or moves`)
		end
		for slot, id in phase.moves or {} do
			local move = moves[id]
			if not move then
				say(`{where}: unknown move {id}`)
			elseif move.slot ~= slot then
				say(`{where}: {id} is a {move.slot}, used as {slot}`)
			end
		end
	end
	return out
end

function ToolboxRules.field(field: any): { string }
	local out: { string } = {}
	local function say(line: string)
		table.insert(out, line)
	end
	known(say, "field", field, FIELD)
	if type(field.id) ~= "string" then
		say("field: needs an id")
	end
	text(say, "field name", field.name, ToolboxRules.CHIP)
	text(say, "field text", field.text, ToolboxRules.TEXT)
	for i, pulse in field.pulses or {} do
		local where = `pulse {i}`
		known(say, where, pulse, PULSE)
		if not ON[pulse.on or ""] then
			say(`{where}: unknown on = {pulse.on}`)
		end
		if (pulse.every or 1) < 1 or (pulse.from or 1) < 1 then
			say(`{where}: every and from start at 1`)
		end
		if pulse.name then
			text(say, `{where} name`, pulse.name, ToolboxRules.TITLE)
		end
		effects(say, where, pulse.effects, false)
		for _, e in pulse.effects or {} do
			if e.scope then
				say(`{where}: "on" says who it lands on; drop the scope`)
			end
			if (e.op == "DAMAGE" or e.op == "HEAL" or e.op == "SHIELD") and e.scale ~= "MAX_HP" then
				say(`{where}: {e.op} needs scale = "MAX_HP", the battlefield has no ATK of its own`)
			end
			if e.op == "DAMAGE" and (e.mult or 1) > 0.2 then
				say(`{where}: takes more than a fifth of max HP`)
			end
		end
	end
	for i, rule in field.stats or {} do
		known(say, `stats {i}`, rule, STATS)
		if rule.element and not ELEMENTS[rule.element] then
			say(`stats {i}: unknown element {rule.element}`)
		end
		if rule.side and rule.side ~= "A" and rule.side ~= "B" then
			say(`stats {i}: side is "A" (the player) or "B"`)
		end
	end
	if field.healing and field.healing < -1 then
		say("healing: -1 already stops all of it")
	end
	if field.chases and (field.chases < 1 or field.chases > 3) then
		say("chases: 1 to 3")
	end
	if field.chainLimit and field.chainLimit < 1 then
		say("chainLimit: 1 or more")
	end
	if field.longChain and not (field.longChain.from and field.longChain.bonus) then
		say("longChain: needs from and bonus")
	end
	if field.ultFrom and field.ultFrom > 6 then
		say("ultFrom: most battles are over by round 6")
	end
	return out
end

-- Whether every enemy of a line-up can be beaten. `team` is a list of mob definitions,
-- `moves` where to look their moves up.
function ToolboxRules.lineup(team: { any }, moves: { [string]: any }): { string }
	local out: { string } = {}
	for _, mob in team do
		for _, id in if mob.passive and mob.passive.immuneWhile then mob.kit or {} else {} do
			for _, e in if moves[id] then moves[id].effects else {} do
				if e.op == "TAUNT" then
					table.insert(
						out,
						`{mob.id}: {id} Taunts, but it can't be hurt; heroes would have to hit it in vain`
					)
				end
			end
		end
	end
	local standing = table.clone(team)
	local fell = true
	while fell do
		fell = false
		for i = #standing, 1, -1 do
			local passive = standing[i].passive
			local rule = if passive then passive.immuneWhile else nil
			local safe = false
			for j, ally in if rule then standing else {} do
				safe = safe or (j ~= i and (rule.ally == nil or rule.ally == ally.id))
			end
			if not safe then
				table.remove(standing, i)
				fell = true
			end
		end
	end
	for _, mob in standing do
		table.insert(out, `{mob.id} can never be hurt: whoever protects it can't be beaten first`)
	end
	for _, mob in team do
		for _, key in { "immuneWhile", "protects" } do
			local rule = if mob.passive then mob.passive[key] else nil
			local wanted = if rule then rule.ally else nil
			local found = wanted == nil
			for _, ally in team do
				found = found or (ally ~= mob and ally.id == wanted)
			end
			if not found then
				table.insert(out, `{mob.id}: {key} names {wanted}, who isn't in this stage`)
			end
		end
	end
	return out
end

return ToolboxRules
