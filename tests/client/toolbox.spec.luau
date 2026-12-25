--!strict
-- The enemy toolbox on screen: boss phases, battlefield rules, enemy passives, Freeze,
-- Sleep and Mark (docs/01-gameplay/enemy-toolbox.md).

local BattleHost = require("../lib/BattleHost")
local BattleSim = require("../../src/shared/BattleSim")
local Mobs = require("../../src/shared/Data/Mobs")
local Page = require("../../tools/ui/preview/Page")
local Snapshot = require("../../src/shared/Content/Snapshot")
local StageData = require("../../src/shared/Data/Stages")
local Toolbox = require("../lib/Toolbox")
local Units = require("../../src/shared/Data/Units")

local FIELD = {
	id = "test_ice",
	name = "Thin Ice",
	text = "Every 2nd round the ice cracks.",
	pulses = { { every = 2, on = "ALL", effects = { { op = "DAMAGE", scale = "MAX_HP", mult = 0.02 } } } },
	ultFrom = 3,
}

return function(t)
	-- An open battle whose own fight is dropped, so a log of the test's can play on its stage.
	local function stage(skip: boolean): (Page.Page, any)
		local page = BattleHost.page({ state = "midgame" })
		page:open("Battle", { stageId = "s1-01" })
		page:step(1)
		local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
		rig.controls:cancel()
		rig.clock:reset()
		rig.player.skip = skip
		return page, rig
	end

	local function watch(page: Page.Page, rig: any, log: { any }, each: (() -> ())?)
		local done = false
		rig.clock:reset()
		rig.controls:cancel()
		page:run(function()
			rig.player:play(log)
			done = true
		end)
		for _ = 1, 20000 do
			if done then
				return
			end
			page:step(1 / 20)
			if each then
				each()
			end
		end
		error("the log never ended")
	end

	t.describe("Enemy toolbox on screen", function()
		t.it("what the player sees is what the battle says, whatever happens", function()
			local gen = BattleSim.Rng.new(5)
			local pool = table.clone(Units.roster)
			table.move(Mobs.order, 1, #Mobs.order, #pool + 1, pool)
			local function team(): any
				local ids = {}
				for i = 1, 4 do
					ids[i] = pool[BattleSim.Rng.int(gen, 1, #pool)]
				end
				local out = Snapshot.team(ids, { level = 20 })
				Toolbox.equip(gen, out)
				return out
			end
			local page, rig = stage(true)
			for seed = 1, 4 do
				local state = BattleSim.new(team(), team(), seed, Toolbox.options(gen))
				local turns = 0
				while state.phase ~= "ENDED" and turns < 24 do
					local log = BattleSim.step(state)
					turns += 1
					if turns % 6 > 0 and state.phase ~= "ENDED" then
						-- Several turns in one go.
						table.move(BattleSim.step(state), 1, 500, #log + 1, log)
						turns += 1
					end
					watch(page, rig, log)
					t.expect(page.world.errors[1]).toBe(nil)
					for id, unit in state.units do
						local actor = rig.player.actors[id]
						t.expect(actor.alive).toBe(unit.alive)
						t.expect(actor.hp).toBe(unit.hp)
						t.expect(actor.shield).toBe(if unit.statuses.SHIELD then unit.statuses.SHIELD.value else 0)
						for status, held in unit.statuses :: { [string]: any } do
							local shown = actor.statuses[status]
							if not shown then
								error(`{id} has {status}, but nobody can see it`)
							end
							t.expect(shown.turns).toBe(held.duration)
						end
						for status in actor.statuses do
							if status ~= "TRICK" and status ~= "PREY" and not (unit.statuses :: any)[status] then
								error(`{id} still shows {status}`)
							end
						end
					end
				end
			end
		end)

		t.it("names a phase in big words, and brings the boss's new moves", function()
			local page, rig = stage(false)
			local a, b = Snapshot.team({ "gale_ronin" }), Snapshot.team({ "redwake_captain" })
			b[1].stats.hp = 100
			b[1].passive = {
				id = "p",
				name = "P",
				phases = { { below = 0.9, name = "Full Sail", holds = true } },
			}
			local state = BattleSim.new(a, b, 1)
			local log = {}
			for _ = 1, 2 do
				table.move(BattleSim.step(state), 1, 500, #log + 1, log)
			end
			local seen = false
			watch(page, rig, log, function()
				seen = seen or (rig.hud.title.Visible and rig.hud.title.Text == "FULL SAIL!")
			end)
			t.expect(seen).toBe(true)
			t.expect(rig.hud.title.Visible).toBe(false)
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("shows the battlefield's rule, and locks Ults until it allows them", function()
			local page, rig = stage(true)
			local options: any = { field = FIELD, manual = { A = true } }
			local state = BattleSim.new(Snapshot.team({ "gale_ronin" }), Snapshot.team({ "iron_monk" }), 1, options)
			local log, awaiting = BattleSim.step(state)
			watch(page, rig, log)
			t.expect(rig.hud.field.hit.Visible).toBe(true)
			t.expect(rig.hud.field.label.Text).toBe("Thin Ice")
			t.expect(rig.hud.fieldText.Text).toBe(FIELD.text)
			rig.controls:setActors(rig.player.actors)
			rig.controls:setAuto(true)
			rig.controls:request(state, awaiting)
			t.expect(rig.controls.cards.ULT.cooldown.Text).toBe("R3")
			t.expect(page.world.errors).toEqual({})
			-- The next battle has none.
			watch(page, rig, BattleSim.new(Snapshot.team({ "gale_ronin" }), Snapshot.team({ "iron_monk" }), 1).events)
			t.expect(rig.hud.field.hit.Visible).toBe(false)
		end)

		t.it("a whole battle with a rule plays, and the server sees the same one", function()
			local page, host = BattleHost.page({
				state = "midgame",
				serve = nil,
			})
			local plain = page.server.handle
			page.server.handle = function(self: any, world: any, name: string, args: any): any
				local result = plain(self, world, name, args)
				if name == "Battle.begin" then
					-- On the server's own ticket and on the client's copy of it.
					host.tickets[#host.tickets].options.field = FIELD
					result.data.options.field = FIELD
				end
				return result
			end
			page:open("Battle", { stageId = "s1-02" })
			page:click("Speed")
			page:click("Skip")
			for _ = 1, 200 do
				page:step(0.5)
				if page:has("Results") then
					break
				end
			end
			page:step(3)
			t.expect(host.replays[1].ok).toBe(true)
			t.expect(page:has("VICTORY!")).toBe(host.replays[1].won)
			t.expect(page:has("Rewards")).toBe(host.replays[1].won)
			t.expect(page.world.errors).toEqual({})
		end)

		t.it("the stage's page says its rule, in Hard Mode too", function()
			for _, stageId in { "s1-02", "h1-02" } do
				local page = Page.new({ state = "midgame" })
				local Info = page:module("Screens/Stages/Info")
				local find = Info.find
				Info.find = function(id: string): any
					local found = find(id)
					if found then
						found = table.clone(found)
						found.field = FIELD
					end
					return found
				end
				page:open("Stages", { stageId = stageId })
				t.expect(page:has("Thin Ice")).toBe(true)
				-- The chip has the rule, so the stage keeps its own words.
				t.expect(page:has(`Thin Ice: {FIELD.text}`)).toBe(false)
				local text = StageData.get(stageId).text
				t.expect(page:has(text)).toBe(stageId == "s1-02") -- Hard Mode says its modifier
				t.expect(table.concat(page:problems(), "\n")).toBe("")
				page:click("Field")
				t.expect(page:has(FIELD.text)).toBe(true)
			end
		end)

		t.it("moves say what they do to Freeze, Sleep, Mark and far targets", function()
			local MoveText = Page.new({ state = "new" }):module("Battle/MoveText")
			local text = MoveText.describe({
				target = "SINGLE_ENEMY",
				effects = {
					{ op = "DAMAGE", mult = 1 },
					{ op = "STATUS", status = "FREEZE", chance = 0.5 },
					{ op = "STATUS", status = "SLEEP", scope = "RANDOM_ENEMY" },
					{ op = "STATUS", status = "MARK", scope = "ENEMIES", amount = 0.6 },
					{ op = "DAMAGE", scale = "MAX_HP", mult = 0.05, scope = "ENEMIES" },
					{ op = "ULT_CHARGE", count = 2 },
				},
			})
			t.expect(text).toBe(
				"100% damage - 50% Freeze - Sleep to a random enemy - Mark (60%) to ALL enemies"
					.. " - 5% of max HP as damage to ALL enemies - Ult 2 turns sooner"
			)
		end)
	end)
end
