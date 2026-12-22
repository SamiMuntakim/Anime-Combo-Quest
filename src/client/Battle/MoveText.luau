--!strict
-- Plain-language summaries of moves for the move bar, built from the move data
-- so they can never disagree with what the move does.

local Theme = require("./Theme")

local MoveText = {}

local OP_TEXT: { [string]: string } = {
	SHIELD = "Shields",
	TAUNT = "Taunts all enemies",
	GUARD = "Guards the weakest ally",
	SKILL_CHARGE = "Skill 1 turn sooner",
	ULT_CHARGE = "Ult 1 turn sooner",
}

local TARGET_TEXT: { [string]: string } = {
	AOE_ENEMY = " to ALL enemies",
	AOE_ALLY = " your team",
	LOWEST_HP_ALLY = " the weakest ally",
	SELF = " self",
}

local function percent(mult: number?): string
	return `{math.floor((mult or 1) * 100 + 0.5)}%`
end

local function statusName(id: string?): string
	local info = Theme.STATUS[id or ""]
	return if info then info.label else tostring(id)
end

local function statusText(e: any, target: string?): string
	local text = statusName(e.status)
	if e.chance and e.chance < 1 then
		text = `{math.floor(e.chance * 100)}% {text}`
	end
	if e.sureVs then
		text ..= ` (always vs {statusName(e.sureVs)})`
	end
	if e.scope == "ALLIES" or (not e.scope and target == "AOE_ALLY") then
		text ..= " to your team"
	elseif e.scope == "SELF" or (not e.scope and target == "SELF") then
		text ..= " on self"
	end
	return text
end

function MoveText.describe(move: any): string
	local parts = {}
	local where = TARGET_TEXT[move.target or ""] or ""
	for _, e in move.effects do
		if e.op == "DAMAGE" then
			local text = `{percent(e.mult)} damage{where}`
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
			table.insert(
				parts,
				`Heals{if e.scope == "LOWEST_HP_ALLY" then TARGET_TEXT.LOWEST_HP_ALLY else where} {percent(e.mult)}`
			)
		elseif e.op == "STATUS" then
			table.insert(parts, statusText(e, move.target))
		elseif e.op == "CLEANSE" then
			table.insert(parts, `Removes {e.count or 1} debuff`)
		elseif e.op == "DISPEL" then
			table.insert(parts, `Strips {e.count or 1} buff{if (e.count or 1) > 1 then "s" else ""}`)
		elseif e.op == "COMBO" then
			table.insert(parts, Theme.STATE_LABEL[e.state])
		elseif OP_TEXT[e.op] then
			table.insert(parts, OP_TEXT[e.op])
		end
	end
	return table.concat(parts, " - ")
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
