--!strict
-- Content validators: catch broken data before it reaches a battle.

local fs = require("@lune/fs")

local IconData = require("../../src/client/Battle/IconData")
local Look = require("../../src/client/Battle/Worlds/Look")
local Mobs = require("../../src/shared/Data/Mobs")
local Moves = require("../../src/shared/Data/Moves")
local Passives = require("../../src/shared/Data/Passives")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Stages = require("../../src/shared/Data/Stages")
local StatGrades = require("../../src/shared/Data/StatGrades")
local Units = require("../../src/shared/Data/Units")
local Worlds = require("../../src/client/Battle/Worlds")

-- Enemies of later worlds that borrow another mob's art.
local standIns: { [string]: Look.Borrowed } = {}
for _, world in Worlds do
	for id, look in world.standIns do
		standIns[id] = look
	end
end

local COMBO_STATES = { HIGH_FLOAT = true, LOW_FLOAT = true, KNOCKDOWN = true, KNOCKBACK = true }
local KIT_SLOTS = { "ATTACK", "SKILL", "ULT", "CHASE" }

return function(t)
	t.describe("Content data", function()
		t.it("every unit has a complete 5-part kit with matching slots", function()
			for _, id in Units.order do
				local unit = Units.byId[id]
				for _, slot in KIT_SLOTS do
					local move = Moves[(unit.kit :: any)[slot]]
					if not move then
						error(`{id}: missing {slot} move {(unit.kit :: any)[slot]}`)
					end
					if move.slot ~= slot then
						error(`{id}: {move.id} is a {move.slot}, used as {slot}`)
					end
				end
				if not Passives[unit.passive] then
					error(`{id}: missing passive {unit.passive}`)
				end
				if not Passives[unit.passive].text then
					error(`{id}: passive has no text for the player`)
				end
				Snapshot.unit(id) -- builds without error
			end
		end)

		t.it("chases trigger on valid combo states and only chases have triggers", function()
			for id, move in Moves do
				if move.slot == "CHASE" then
					if not move.triggers or #move.triggers == 0 then
						error(`{id}: chase without triggers`)
					end
					for _, s in move.triggers do
						if not COMBO_STATES[s] then
							error(`{id}: unknown trigger {s}`)
						end
					end
				elseif move.triggers then
					error(`{id}: only CHASE moves may have triggers`)
				end
				for _, effect in move.effects do
					if effect.op == "COMBO" and not COMBO_STATES[effect.state :: string] then
						error(`{id}: unknown combo state`)
					end
				end
			end
		end)

		t.it("extra passive chases can't loop on their own", function()
			for _, id in Units.order do
				local extra = Passives[Units.byId[id].passive].chaseVsStatus
				for _, effect in Moves[Units.byId[id].kit.CHASE].effects do
					if extra and effect.op == "COMBO" and table.find(extra.triggers, effect.state :: any) then
						error(`{id}: chase re-triggers itself`)
					end
				end
			end
		end)

		t.it("passives never apply combo states", function()
			for id, passive in Passives do
				for _, key in
					{ "onBattleStart", "onDodge", "onKill", "onEachKill", "onChase", "onComboBlocked", "lastStand" }
				do
					for _, effect in (passive :: any)[key] or {} do
						if effect.op == "COMBO" then
							error(`{id}: passive applies a combo state`)
						end
					end
				end
				for _, effect in if passive.onInflict then passive.onInflict.effects else {} do
					if effect.op == "COMBO" then
						error(`{id}: passive applies a combo state`)
					end
				end
			end
		end)

		t.it("every status, launch state and element has an icon, and icon sets are complete", function()
			local glyphs = IconData.glyphs :: { [string]: number }
			local needed = { "THEN", "BURN", "POISON", "REGEN", "STUN", "SILENCE", "SHIELD", "COUNTERATTACK" }
			for _, id in
				{
					"ATTACK_DOWN",
					"DEFENSE_DOWN",
					"ATTACK_UP",
					"DEFENSE_UP",
					"TAUNT",
					"GUARD",
					"DODGE",
					"BRACE",
					"TIDE",
					"LIFELINE",
					"CHARM",
					"PROVOKE",
					"FREEZE",
					"SLEEP",
					"MARK",
					"TRICK",
					"PREY",
					"FIELD",
				}
			do
				table.insert(needed, id)
			end
			for state in COMBO_STATES do
				table.insert(needed, state)
			end
			local minis = IconData.minis.cells :: { [string]: number }
			for _, id in needed do
				if not minis[id] then
					error(`no small icon for {id}`)
				end
			end
			for _, id in Units.order do
				table.insert(needed, Units.byId[id].element)
			end
			for _, id in Mobs.order do
				local look = standIns[id]
				if not (IconData.portraits :: { [string]: any })[if look then look.sheet else id] then
					error(`no face for {id}`)
				end
			end
			for _, id in needed do
				if not glyphs[id] then
					error(`no icon for {id}`)
				end
			end
			local units: { [string]: boolean } = {}
			for _, file in fs.readDir("src/client/Battle/MoveIcons") do
				local id = string.match(file, "^(.+)_%u+%.luau$") or file
				if not Units.byId[id] then
					error(`icons for unknown unit {id}`)
				end
				units[id] = true
			end
			for id in units do
				for _, slot in { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" } do
					local icon = (require :: any)(`../../src/client/Battle/MoveIcons/{id}_{slot}`)
					if icon.cell <= 16 or icon.cell > 200 or icon.width ~= icon.cell or icon.height ~= icon.cell then
						error(`invalid FX icon for {id} {slot}`)
					end
					local count = 0
					for run, key in string.gmatch(icon.pixels, "(%d+)(%a)") do
						assert(key == "Z" or icon.palette[key], `unknown color for {id} {slot}`)
						count += tonumber(run) :: number
					end
					assert(count == icon.width * icon.height and next(icon.palette), `bad pixels for {id} {slot}`)
				end
			end
		end)

		t.it("released units without their own move icons borrow ones that exist", function()
			local Page = require("../../tools/ui/preview/Page")
			local Icons = Page.new({}):module("Battle/Icons")
			for _, id in Units.roster do
				local borrowed = Icons.BORROWED[id]
				for _, slot in { "ATTACK", "SKILL", "ULT", "CHASE", "PASSIVE" } do
					local name = if borrowed then borrowed[slot] else `{id}_{slot}`
					local drawn = (IconData.glyphs :: { [string]: number })[name] ~= nil
					if not drawn and not fs.isFile(`src/client/Battle/MoveIcons/{name}.luau`) then
						error(`{id} {slot}: no icon called {name}`, 0)
					end
				end
			end
		end)

		t.it("mobs have an Attack, elites also a Skill and maybe a Chase, and they build", function()
			for _, id in Mobs.order do
				local mob = Mobs.byId[id]
				if Units.byId[id] then
					error(`{id}: also a playable unit`)
				end
				if (mob.kit.SKILL ~= nil) ~= (mob.tier == "ELITE") then
					error(`{id}: only elites have a Skill`)
				elseif mob.kit.CHASE and mob.tier ~= "ELITE" then
					error(`{id}: only elites chase`)
				end
				local built = Snapshot.unit(id, { level = 3 })
				for slot, move in built.kit do
					if move.slot ~= slot then
						error(`{id}: {move.id} is a {move.slot}, used as {slot}`)
					end
				end
			end
		end)

		t.it("every chapter has ten stages of 1 to 4 known mobs, with bosses at 5 and 10", function()
			local all = table.clone(Stages.chapters)
			for _, chapter in Stages.hard do
				table.insert(all, chapter)
			end
			for _, chapter in all do
				t.expect(#chapter.stages).toBe(10)
				for i, stageId in chapter.stages do
					local stage = Stages.get(stageId) :: Stages.StageDef
					t.expect(stage.chapter).toBe(chapter.id)
					t.expect(stage.index).toBe(i)
					t.expect(stage.boss).toBe(i == 5 or i == 10)
					t.expect(#stage.enemies >= 1 and #stage.enemies <= 4).toBeTruthy()
					for _, enemy in stage.enemies do
						if not Mobs.byId[enemy.unitId] then
							error(`{stage.id}: unknown mob {enemy.unitId}`)
						end
					end
				end
			end
		end)

		t.it("stat grades spend the 12-point budget (±1 only with a written reason)", function()
			for _, id in Units.order do
				local unit = Units.byId[id]
				local diff = StatGrades.cost(unit.grades) - StatGrades.BUDGET
				if diff ~= 0 and not (math.abs(diff) == 1 and unit.budgetException) then
					error(`{id}: grade cost off budget by {diff}`)
				end
			end
		end)
	end)
end
