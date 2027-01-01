--!strict
-- Plain-language summaries of moves for the move bar, built from the move data
-- so they can never disagree with what the move does.

local Theme = require("./Theme")

local MoveText = {}

local OP_TEXT: { [string]: string } = {
	TAUNT = "Taunts all enemies",
	GUARD = "Guards the weakest ally",
}

local TARGET_TEXT: { [string]: string } = {
	AOE_ENEMY = " to ALL enemies",
	AOE_ALLY = " your team",
	LOWEST_HP_ALLY = " the weakest ally",
	SELF = " self",
}

-- Effects that reach past what the move hits.
local SCOPE_TEXT: { [string]: string } = {
	ENEMIES = " to ALL enemies",
	RANDOM_ENEMY = " to a random enemy",
	LOWEST_HP_ALLY = " on the weakest ally",
	LOWEST_HP_ENEMY = " to the weakest enemy",
}

local function charge(what: string, count: number?): string
	local turns = count or 1
	return if turns >= 9 then `{what} ready again` else `{what} {turns} {if turns == 1 then "turn" else "turns"} sooner`
end

-- "Fills your team's turn bars by 15%"
local function barText(e: any, move: any): string
	local by = `{math.floor(math.abs(e.amount) * 100 + 0.5)}%`
	local whose = if e.scope == "ALLIES" or (not e.scope and move.target == "AOE_ALLY")
		then "your team's turn bars"
		elseif e.scope == "SELF" or (not e.scope and move.target == "SELF") then "own turn bar"
		else "turn bar"
	return if e.amount > 0 then `Fills {whose} by {by}` else `Pushes {whose} back {by}`
end

local function percent(mult: number?): string
	return `{math.floor((mult or 1) * 100 + 0.5)}%`
end

local function statusName(id: string?): string
	local info = Theme.STATUS[id or ""]
	return if info then info.label else tostring(id)
end

local function statusText(e: any, target: string?): string
	local text = statusName(e.status)
	if e.amount then
		text ..= ` ({percent(e.amount)})`
	end
	if e.sureVs and e.chance == 0 then -- Combo Trials leave nothing to luck
		return `{text}, but only vs {statusName(e.sureVs)}`
	end
	if e.chance and e.chance < 1 then
		text = `{math.floor(e.chance * 100 + 0.5)}% {text}{if e.perHit then " per hit" else ""}`
	end
	if e.sureVs then
		text ..= ` (always vs {statusName(e.sureVs)})`
	end
	if e.scope == "ALLIES" or (not e.scope and target == "AOE_ALLY") then
		text ..= " to your team"
	elseif e.scope == "SELF" or (not e.scope and target == "SELF") then
		text ..= " on self"
	elseif SCOPE_TEXT[e.scope or ""] then
		text ..= SCOPE_TEXT[e.scope]
	elseif not e.scope and target == "AOE_ENEMY" and e.chance and e.chance < 1 then
		text ..= " on each enemy"
	end
	if e.extends then
		text ..= ", +1 turn if they have it"
	end
	return text
end

-- " the weakest ally 18% of own max HP"
local function amountText(e: any, where: string): string
	local who = if e.scope == "LOWEST_HP_ALLY"
		then TARGET_TEXT.LOWEST_HP_ALLY
		elseif e.scope == "ALLIES" then TARGET_TEXT.AOE_ALLY
		elseif e.scope == "SELF" then TARGET_TEXT.SELF
		else where
	local of = if e.scale == "CASTER_MAX_HP" then " of own max HP" elseif e.scale == "MAX_HP" then " of max HP" else ""
	local also = if e.adds then ", on top of any Shield" else ""
	return `{who} {percent(e.mult)}{of}{also}`
end

function MoveText.describe(move: any): string
	local parts = {}
	local where = TARGET_TEXT[move.target or ""] or ""
	for _, e in move.effects do
		if e.note then
			table.insert(parts, e.note)
		elseif e.op == "DAMAGE" then
			local whom = if e.scope == "PRIMARY"
				then ""
				elseif e.scope == "OTHERS" then " to the others"
				else SCOPE_TEXT[e.scope or ""] or where
			local of = if e.scale == "MAX_HP" then " of max HP as" else ""
			local text = `{percent(e.mult)}{of} damage{whom}`
			if e.ignoreDef then
				text ..= ", ignores Defense"
			end
			if e.sureVs then
				text ..= `, always crits vs {statusName(e.sureVs)}`
			end
			if e.missingHpBonus then
				text ..= ", stronger at low HP"
			end
			table.insert(parts, text)
		elseif e.op == "HEAL" then
			table.insert(parts, "Heals" .. amountText(e, where))
		elseif e.op == "SHIELD" then
			table.insert(parts, "Shields" .. amountText(e, where))
			if e.mend then
				table.insert(
					parts,
					`When it breaks, heals {percent(e.mend.broken)} of its size. If it lasts, {percent(e.mend.expired)} and {percent(
						e.mend.absorbed
					)} of what it stopped`
				)
			end
		elseif e.op == "STATUS" then
			table.insert(parts, statusText(e, move.target))
		elseif e.op == "CLEANSE" then
			table.insert(parts, `Removes {e.count or 1} debuff`)
		elseif e.op == "DISPEL" then
			table.insert(parts, `Strips {e.count or 1} buff{if (e.count or 1) > 1 then "s" else ""}`)
		elseif e.op == "COMBO" then
			table.insert(parts, Theme.STATE_LABEL[e.state])
		elseif e.op == "SKILL_CHARGE" then
			table.insert(parts, charge("Skill", e.count))
		elseif e.op == "ULT_CHARGE" then
			table.insert(parts, charge("Ult", e.count))
		elseif e.op == "BAR" then
			table.insert(parts, barText(e, move) .. (if e.vs then ` vs {statusName(e.vs)}` else ""))
		elseif e.op == "BAR_STEAL" then
			table.insert(parts, `Steals up to {percent(e.amount)} of the turn bar for the ally closest to acting`)
		elseif OP_TEXT[e.op] then
			table.insert(parts, OP_TEXT[e.op])
		end
	end
	return table.concat(parts, " - ")
end

-- Whether a chase follows every launch there is. Its icons don't list them all then.
function MoveText.followsAll(move: any): boolean
	return move.triggers ~= nil and #move.triggers >= 4
end

-- What a chase waits for: "HIGH FLOAT or KNOCKBACK".
function MoveText.waitsFor(move: any): string
	if MoveText.followsAll(move) then
		return "ANY LAUNCH"
	end
	local on = {}
	for _, trigger in move.triggers or {} do
		table.insert(on, Theme.STATE_LABEL[trigger])
	end
	return table.concat(on, " or ")
end

-- The combo state a move applies, if any.
function MoveText.applies(move: any): string?
	for _, e in move.effects do
		if e.op == "COMBO" then
			return e.state
		end
	end
	return nil
end

return MoveText
