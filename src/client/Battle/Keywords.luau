--!strict
-- The words in a move, passive or item that mean something exact, like Burn or Lifeline:
-- finds them in a text, says which colour they have and what they do. Everything that
-- explains one reads it here: the Codex, the menus (UI/Explained) and the battle.
--
-- The data writes them with a capital ("20% damage to Burning enemies"), so "marks" or
-- "slow" in an ordinary sentence stays an ordinary word.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require("./Theme")

local Config = require(ReplicatedStorage.Shared.BattleSim.Config)

-- `from` and `to` are places in the text.
export type Mark = { from: number, to: number, id: string }

local Keywords = {}

local function percent(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

-- Everything that can hang over a fighter, except the chip for an enemy's own trick.
Keywords.STATUS = {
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
} :: { [string]: string }

-- `icon` is a glyph (Icons.setGlyph).
type Info = { title: string, color: Color3, text: string, icon: string }

-- Exact words that are no status.
local OTHER: { [string]: Info } = {
	HIGH_FLOAT = {
		title = "High Float",
		icon = "HIGH_FLOAT",
		color = Theme.MINT,
		text = "Launches the target high into the air. Friends whose chase waits for it jump in.",
	},
	LOW_FLOAT = {
		title = "Low Float",
		icon = "LOW_FLOAT",
		color = Theme.MINT,
		text = "Launches the target a little into the air. Friends whose chase waits for it jump in.",
	},
	KNOCKDOWN = {
		title = "Knockdown",
		icon = "KNOCKDOWN",
		color = Theme.MINT,
		text = "Drops the target on the floor. Friends whose chase waits for it jump in.",
	},
	KNOCKBACK = {
		title = "Knockback",
		icon = "KNOCKBACK",
		color = Theme.MINT,
		text = "Pushes the target away. Friends whose chase waits for it jump in.",
	},
	COMBO = {
		title = "Combo state",
		icon = "HIGH_FLOAT",
		color = Theme.MINT,
		text = "Launched or knocked down: High Float, Low Float, Knockdown or Knockback.",
	},
	TURN_BAR = {
		title = "Turn bar",
		icon = "SPEED_UP",
		color = Theme.TURN,
		text = "The thin bar under the HP. It fills up with Speed, and whoever has a full one acts.",
	},
	DEBUFF = {
		title = "Debuff",
		icon = "DEFENSE_DOWN",
		color = Theme.STATUS.DEFENSE_DOWN.color,
		text = "Anything bad on a fighter, like Burn, Stun or Defense Down.",
	},
	BUFF = {
		title = "Buff",
		icon = "ATTACK_UP",
		color = Theme.STATUS.ATTACK_UP.color,
		text = "Anything good on a fighter, like Dodge or Attack Up.",
	},
	CLEANSE = {
		title = "Cleanse",
		icon = "REGEN",
		color = Theme.STATUS.ATTACK_UP.color,
		text = "Takes bad effects off a friend.",
	},
}

-- How each one is written. Labels of statuses count by themselves.
local FORMS: { [string]: { string } } = {
	BURN = { "Burns", "Burning", "Burned" },
	POISON = { "Poisons", "Poisoned" },
	STUN = { "Stuns", "Stunned" },
	CHARM = { "Charms", "Charming", "Charmed" },
	FREEZE = { "Freezes", "Frozen" },
	SLEEP = { "Sleeps", "Asleep" },
	SILENCE = { "Silences", "Silencing", "Silenced" },
	TAUNT = { "Taunts" },
	MARK = { "Marks", "Marked" },
	SHIELD = { "Shields" },
	DODGE = { "Dodges", "Dodging" },
	GUARD = { "Guards" },
	-- Launches are also written in capitals, or in the middle of a sentence.
	HIGH_FLOAT = { "HIGH FLOAT", "High Float", "high float" },
	LOW_FLOAT = { "LOW FLOAT", "Low Float", "low float" },
	KNOCKDOWN = { "KNOCKDOWN", "Knockdown", "knockdown" },
	KNOCKBACK = { "KNOCKBACK", "Knockback", "knockback" },
	COMBO = { "combo state", "combo states" },
	TURN_BAR = { "turn bar", "turn bars" },
	DEBUFF = { "debuff", "debuffs" },
	BUFF = { "buff", "buffs" },
	CLEANSE = { "Cleanse", "cleanse" },
}

-- Every way to write one, by its first letter; the longest first, so "Shields" isn't "Shield".
type Form = { word: string, id: string }
local byLetter: { [string]: { Form } } = {}
do
	local function add(word: string, id: string)
		local letter = string.sub(word, 1, 1)
		byLetter[letter] = byLetter[letter] or {}
		table.insert(byLetter[letter], { word = word, id = id })
	end
	for id in Keywords.STATUS do
		add(Theme.STATUS[id].label, id)
	end
	for id, words in FORMS do
		for _, word in words do
			add(word, id)
		end
	end
	for _, words in byLetter do
		table.sort(words, function(a: Form, b: Form): boolean
			return #a.word > #b.word
		end)
	end
end

local function isLetter(text: string, at: number): boolean
	return string.find(string.sub(text, at, at), "%w") ~= nil
end

-- Every keyword in a text, in order.
function Keywords.find(text: string): { Mark }
	local marks: { Mark } = {}
	local at = 1
	while at <= #text do
		local length = 1
		if not isLetter(text, at - 1) or at == 1 then
			for _, entry in byLetter[string.sub(text, at, at)] or {} do
				local to = at + #entry.word - 1
				if string.sub(text, at, to) == entry.word and not isLetter(text, to + 1) then
					table.insert(marks, { from = at, to = to, id = entry.id })
					length = #entry.word
					break
				end
			end
		end
		at += length
	end
	return marks
end

-- Its name, colour and what it does.
function Keywords.info(id: string): Info
	local status = Theme.STATUS[id]
	return OTHER[id] or { title = status.label, color = status.color, text = Keywords.STATUS[id], icon = id }
end

-- "Burn: Hurts at the start of every turn...", a line for each keyword in a text.
function Keywords.lines(text: string): { string }
	local lines, seen = {}, {}
	for _, mark in Keywords.find(text) do
		if not seen[mark.id] then
			seen[mark.id] = true
			local info = Keywords.info(mark.id)
			table.insert(lines, `{info.title}: {info.text}`)
		end
	end
	return lines
end

-- The text with its keywords in colour, as rich text. `paint` changes how one is written.
function Keywords.rich(
	text: string,
	marks: { Mark },
	paint: (word: string, id: string) -> string,
	escape: ((string) -> string)?
): string
	local plain = escape or function(part: string): string
		return part
	end
	local parts = {}
	local at = 1
	for _, mark in marks do
		table.insert(parts, plain(string.sub(text, at, mark.from - 1)))
		table.insert(parts, paint(plain(string.sub(text, mark.from, mark.to)), mark.id))
		at = mark.to + 1
	end
	table.insert(parts, plain(string.sub(text, at)))
	return table.concat(parts)
end

function Keywords.colored(word: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{word}</font>`
end

return Keywords
