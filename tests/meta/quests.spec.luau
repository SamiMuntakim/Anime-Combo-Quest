--!strict
-- Quest progress, claims, tracks, resets and the main objective.

local Calendar = require("../../src/shared/Meta/Calendar")
local Counters = require("../../src/shared/Meta/Counters")
local Data = require("../../src/shared/Data/Quests")
local Economy = require("../../src/shared/Data/Economy")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local Quests = require("../../src/shared/Meta/Domains/Quests")
local Seasons = require("../../src/shared/Data/Seasons")
local StageData = require("../../src/shared/Data/Stages")
local Table = require("../../src/shared/Meta/Table")

local function clearChapter(p: any, last: number)
	for n = 1, last do
		p.story.stars[string.format("s1-%02d", n)] = 3
	end
end

-- A day whose set is the design doc's example: wins, chases, upgrade, test, waves.
local function firstSetDay(): number
	local day = Calendar.day(Seasons.list[1].startsAt)
	while day % #Data.DAILY_SETS ~= 0 do
		day += 1
	end
	return day * Calendar.DAY + 3600
end

local function start(cleared: number?): (any, any)
	local ctx = Fixtures.ctx({ now = firstSetDay() })
	local p = Fixtures.profile(ctx)
	p.ftue.step = "DONE"
	clearChapter(p, cleared or 10)
	Meta.refresh(p, ctx)
	return p, ctx
end

local function ids(tasks: { any }): { string }
	local out = {}
	for _, task in tasks do
		table.insert(out, task.id)
	end
	return out
end

return function(t)
	t.describe("Quests", function()
		t.it("says what each quest counts, and which achievement look is closest", function()
			local p, ctx = start()
			local view = Quests.view(p, ctx)
			t.expect(view.daily.tasks[1].counter).toBe("BATTLES_WON")
			t.expect(view.achievements[1].counter).toBe("BATTLES_WON")
			Counters.add(p, "MAX_COMBO_REACHED", 18)
			local near = Quests.nextLook(p, ctx)
			t.expect(near and near.cosmeticId).toBe("title_chain_master")
			t.expect(near and near.task.progress).toBe(18)
			for _, def in Data.achievements do
				for _, tier in def.tiers do
					p.counters.life.claimed[`{def.id}_{tier.target}`] = true
				end
			end
			t.expect(Quests.nextLook(p, ctx)).toBe(nil)
		end)

		t.it("finishes the daily track with any 3 of 5", function()
			local p, ctx = start()
			Counters.add(p, "BATTLES_WON", 3)
			Counters.add(p, "TEAM_TESTED")
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "daily_track" }, true).err).toBe("NOT_FINISHED")
			Counters.add(p, "WAVES_CLEARED", 3)
			local view = Quests.view(p, ctx)
			t.expect(view.daily.track.ready).toBe(true)
			t.expect(view.daily.resetsAt).toBe(Calendar.nextDay(ctx.now))
			local result = Meta.run(p, ctx, "Quests.claimAll", {}, true)
			t.expect(result.data.claimed).toEqual({ "d_win_3", "d_test_1", "d_waves_3", "daily_track" })
			t.expect(result.data.granted.resources.GOLD).toBe(3 * 150 + 600)
			t.expect(result.data.granted.seasonXp).toBe(100)
			t.expect(Meta.run(p, ctx, "Quests.claimAll", {}, true).err).toBe("NOTHING_TO_CLAIM")
		end)

		t.it("pays a quest once and refuses made-up ids", function()
			local p, ctx = start()
			Counters.add(p, "BATTLES_WON", 3)
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_win_3" }, true).ok).toBe(true)
			local before = Table.clone(p)
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_win_3" }, true).err).toBe("ALREADY_CLAIMED")
			-- Real quests, but not in today's set.
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_win_5" }, true).err).toBe("UNKNOWN_QUEST")
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "nope" }, true).err).toBe("UNKNOWN_QUEST")
			t.expect(p).toEqual(before)
		end)

		t.it("starts over the next day, and a stale profile already shows it", function()
			local p, ctx = start()
			Counters.add(p, "BATTLES_WON", 3)
			Meta.run(p, ctx, "Quests.claim", { questId = "d_win_3" }, true)
			local before = Table.clone(p)
			ctx.now += #Data.DAILY_SETS * Calendar.DAY -- same set again
			local task = Quests.view(p, ctx).daily.tasks[1]
			t.expect(task.id).toBe("d_win_3")
			t.expect(task.progress).toBe(0)
			t.expect(task.claimed).toBe(false)
			t.expect(p).toEqual(before) -- view is pure
		end)

		t.it("mails what was finished but not collected, in one item", function()
			local p, ctx = start()
			Counters.add(p, "BATTLES_WON", 3)
			Counters.add(p, "TEAM_TESTED")
			Counters.add(p, "WAVES_CLEARED", 3)
			Meta.run(p, ctx, "Quests.claim", { questId = "d_win_3" }, true)
			local season = p.season.xp
			ctx.now += Calendar.DAY
			Meta.refresh(p, ctx)
			t.expect(#p.commerce.inbox).toBe(1)
			t.expect(p.commerce.inbox[1].reward.resources.GOLD).toBe(2 * 150 + 600)
			t.expect(p.season.id == "" or p.season.xp > season).toBe(true)
			Meta.refresh(p, ctx) -- nothing twice
			t.expect(p.commerce.inbox[1].reward.resources.GOLD).toBe(2 * 150 + 600)
			-- The next miss joins the same item, also after a long time away.
			Counters.add(p, "BATTLES_WON", 5000)
			Counters.add(p, "CHASES_TRIGGERED", 5000)
			Counters.add(p, "UPGRADES_DONE", 5000)
			Counters.add(p, "SUMMONS_PERFORMED", 5000)
			Counters.add(p, "GOLD_SPENT", 5000)
			ctx.now += 30 * Calendar.DAY
			Meta.refresh(p, ctx)
			local mail = {}
			for _, item in p.commerce.inbox do
				if item.stack == "quests" then
					table.insert(mail, item)
				end
			end
			t.expect(#mail).toBe(1)
			local gems = 2 * Economy.DAILY_TRACK_GEMS + Economy.WEEKLY_TRACK_GEMS
			t.expect(mail[1].reward.resources.FREE_GEMS).toBe(gems)
			t.expect(mail[1].reward.resources.GOLD > 900).toBe(true)
			t.expect(Meta.run(p, ctx, "Store.claimInbox", { id = mail[1].id }, true).ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS >= gems).toBe(true)
		end)

		t.it("swaps wave quests for story ones until waves open", function()
			local p, ctx = start(9)
			t.expect(table.find(ids(Quests.view(p, ctx).daily.tasks), "d_waves_3")).toBe(nil)
			t.expect(table.find(ids(Quests.view(p, ctx).daily.tasks), "d_story_2")).toBeTruthy()
			Counters.add(p, "STORY_CLEARED", 2)
			clearChapter(p, 10)
			-- Finished before waves opened: it stays, and stays after claiming.
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_story_2" }, true).ok).toBe(true)
			Counters.add(p, "WAVES_CLEARED", 3)
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_waves_3" }, true).err).toBe("UNKNOWN_QUEST")
			local fresh, freshCtx = start(10)
			t.expect(table.find(ids(Quests.view(fresh, freshCtx).daily.tasks), "d_waves_3")).toBeTruthy()
		end)

		t.it("asks for a mode only where it is open, and keeps what was finished before", function()
			local p, ctx = start()
			ctx.now += 2 * Calendar.DAY -- the set with a Combo Trial
			local function has(id: string): boolean
				return table.find(ids(Quests.view(p, ctx).daily.tasks), id) ~= nil
			end
			Meta.refresh(p, ctx)
			t.expect(has("d_test_1") and not has("d_trial_1")).toBe(true)
			p.story.stars["s2-01"], p.story.stars["s2-02"] = 1, 1
			t.expect(has("d_trial_1") and not has("d_test_1")).toBe(true)
			ctx.flags.COMBO_TRIALS = false
			t.expect(has("d_test_1")).toBe(true)
			ctx.flags.COMBO_TRIALS = true
			Counters.add(p, "TEAM_TESTED")
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_test_1" }, true).ok).toBe(true)
			Counters.add(p, "TRIAL_WINS")
			t.expect(has("d_test_1") and not has("d_trial_1")).toBe(true)
			ctx.now += #Data.DAILY_SETS * Calendar.DAY
			Meta.refresh(p, ctx)
			Counters.add(p, "TRIAL_WINS")
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "d_trial_1" }, true).ok).toBe(true)
		end)

		t.it("pays gems for the two tracks and nothing else", function()
			local p, ctx = start()
			for _, id in { "BATTLES_WON", "CHASES_TRIGGERED", "UPGRADES_DONE", "SUMMONS_PERFORMED", "GOLD_SPENT" } do
				Counters.add(p, id :: any, 5000)
			end
			Counters.add(p, "MAX_COMBO_REACHED", 16)
			Counters.add(p, "UNITS_LEVELED", 200)
			t.expect(Meta.run(p, ctx, "Quests.claim", { questId = "weekly_track" }, true).ok).toBe(true)
			t.expect(p.wallet.FREE_GEMS).toBe(Economy.WEEKLY_TRACK_GEMS)
			Meta.run(p, ctx, "Quests.claimAll", {}, true)
			t.expect(p.wallet.FREE_GEMS).toBe(Economy.WEEKLY_TRACK_GEMS + Economy.DAILY_TRACK_GEMS)
		end)

		t.it("shows one row per achievement and moves up a tier after a claim", function()
			local p, ctx = start()
			Counters.add(p, "BATTLES_WON", 60)
			local row = Quests.view(p, ctx).achievements[1]
			t.expect(row.text).toBe("Win 10 battles")
			t.expect(row.ready).toBe(true)
			Meta.run(p, ctx, "Quests.claim", { questId = row.id }, true)
			row = Quests.view(p, ctx).achievements[1]
			t.expect(row.text).toBe("Win 50 battles")
			Meta.run(p, ctx, "Quests.claimAll", {}, true)
			row = Quests.view(p, ctx).achievements[1]
			t.expect(row.progress).toBe(60)
			t.expect(row.target).toBe(200)
		end)

		t.it("hides achievements and season XP for closed features", function()
			local p, ctx = start(1)
			ctx.flags.SEASON_PASS = false
			local view = Quests.view(p, ctx)
			for _, row in view.achievements do
				t.expect(string.find(row.id, "best_wave", 1, true)).toBe(nil)
			end
			t.expect(view.daily.track.reward.seasonXp).toBe(nil)
		end)
	end)

	t.describe("Training goal", function()
		t.it("asks for Training while the next stage is too strong and levels can be paid", function()
			local p, ctx = start()
			Counters.add(p, "SUMMONS_PERFORMED")
			Counters.add(p, "UNITS_LEVELED", 12) -- by fighting
			local function goal(): any
				return Quests.view(p, ctx).main
			end
			t.expect(goal().id).toBe("s2-01") -- nothing to pay with
			p.wallet.GOLD, p.wallet.UNIT_XP = 3800, 1500
			t.expect(goal().text).toBe("Level up your team for Stage 2-1")
			t.expect(goal().screen).toBe("Units")
			for _, unit in p.roster do
				unit.level = 28 -- strong enough: no need, though there is still XP
			end
			t.expect(goal().id).toBe("s2-01")
		end)
	end)

	t.describe("Main objective", function()
		local function main(p: any, ctx: any): any
			return Quests.view(p, ctx).main
		end

		t.it("leads through the first session and never at something locked", function()
			local ctx = Fixtures.ctx()
			local p = Profile.new(ctx.now)
			t.expect(main(p, ctx).id).toBe("prologue")
			Meta.run(p, ctx, "Ftue.finishPrologue", {})
			t.expect(main(p, ctx).screen).toBe("Summon")
			Counters.add(p, "SUMMONS_PERFORMED")
			t.expect(main(p, ctx).id).toBe("s1-01")
			-- Affordable, but leveling opens after the first stage.
			p.wallet.GOLD, p.wallet.UNIT_XP = 5000, 5000
			t.expect(main(p, ctx).id).toBe("s1-01")
			clearChapter(p, 1)
			t.expect(main(p, ctx).screen).toBe("Units")
			Counters.add(p, "UNITS_LEVELED")
			t.expect(main(p, ctx).id).toBe("s1-02")
			p.wallet.GOLD, p.wallet.UNIT_XP = 0, 0
			clearChapter(p, 10)
			t.expect(main(p, ctx).id).toBe("s2-01")
			for _, chapter in StageData.chapters do
				for _, stageId in chapter.stages do
					p.story.stars[stageId] = 1
				end
			end
			t.expect(main(p, ctx).id).toBe("h1-01")
			ctx.flags.HARD_MODE = false
			t.expect(main(p, ctx).id).toBe("wave_10")
			p.waves.best = 10
			t.expect(main(p, ctx).target).toBe(20)
			p.teams.presets[1].slots[3] = ""
			t.expect(main(p, ctx).screen).toBe("Team")
		end)

		t.it("goes on with Hard Mode after the story, and with waves after that", function()
			local p, ctx = start()
			Counters.add(p, "SUMMONS_PERFORMED")
			for _, chapters in { StageData.chapters, StageData.hard } do
				for _, chapter in chapters do
					for _, stageId in chapter.stages do
						p.story.stars[stageId] = 1
					end
				end
			end
			t.expect(main(p, ctx).id).toBe("wave_10")
			p.story.stars["h3-04"] = nil
			local goal = main(p, ctx)
			t.expect(string.match(goal.text, "^Clear Hard 3%-4: ") ~= nil).toBe(true)
			t.expect(goal.params.stageId).toBe("h3-04")
		end)
	end)
end
