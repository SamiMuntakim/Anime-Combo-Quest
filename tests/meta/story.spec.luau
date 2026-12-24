--!strict
-- When a story scene is due, and that it never comes back.

local AnalyticsPlan = require("../../src/server/Lib/AnalyticsPlan")
local Fixtures = require("../lib/MetaFixtures")
local Meta = require("../../src/shared/Meta")
local Profile = require("../../src/shared/Meta/Profile")
local StageData = require("../../src/shared/Data/Stages")
local Story = require("../../src/shared/Meta/Domains/Story")

local ONE, TWO = StageData.chapters[1], StageData.chapters[2]

return function(t)
	local function setup(cleared: number): (any, any)
		local ctx = Fixtures.ctx()
		local p = Fixtures.profile(ctx)
		for i = 1, cleared do
			p.story.stars[if i <= 10 then ONE.stages[i] else TWO.stages[i - 10]] = 1
		end
		return p, ctx
	end
	local function stage(id: string): any
		return StageData.get(id)
	end
	local function saw(p: any, ctx: any, id: string, skipped: boolean?): any
		return (Meta.run(p, ctx, "Story.saw", { scene = id, skipped = skipped == true }, true))
	end

	t.describe("Story", function()
		t.it("a scene is due until it was seen, also after a loss", function()
			local p, ctx = setup(4)
			local before: any = Story.before(p, stage("s1-05"))
			t.expect(before.id).toBe("s1-05:before")
			t.expect(saw(p, ctx, before.id).ok).toBe(true)
			t.expect(Story.before(p, stage("s1-05"))).toBe(nil)
			t.expect((Story.after(p, stage("s1-05")) :: any).id).toBe("s1-05:after")
			t.expect(saw(p, ctx, "s1-05:after").ok).toBe(true)
			t.expect(Story.after(p, stage("s1-05"))).toBe(nil)
			t.expect((Story.before(setup(9), stage("s1-10")) :: any).id).toBe("s1-10:before")
		end)

		t.it("a stage that was won before has nothing to say", function()
			local p = setup(5)
			t.expect(Story.before(p, stage("s1-05"))).toBe(nil)
			t.expect(Story.after(p, stage("s1-05"))).toBe(nil)
			t.expect(Story.before(p, stage("h1-05"))).toBe(nil)
			t.expect(Story.before(p, stage("prologue"))).toBe(nil)
			t.expect(Story.before(p, stage("wave-1"))).toBe(nil)
		end)

		t.it("an intro comes with the open chapter, or with its first battle", function()
			local p, ctx = setup(9)
			t.expect(Story.opening(p, TWO)).toBe(nil) -- locked
			t.expect(Story.opening(p, ONE)).toBe(nil) -- long begun
			p.story.stars["s1-10"] = 1
			t.expect((Story.opening(p, TWO) :: any).id).toBe("2:intro")
			local both: any = Story.before(p, stage("s2-01"))
			t.expect(both.id).toBe("s2-01:before")
			t.expect(#both.lines).toBe(#(TWO.intro :: any) + #stage("s2-01").scenes.before)
			t.expect(#(TWO.intro :: any)).toBe(2) -- the data itself is untouched
			saw(p, ctx, "2:intro")
			t.expect(Story.opening(p, TWO)).toBe(nil)
			t.expect(#(Story.before(p, stage("s2-01")) :: any).lines).toBe(#stage("s2-01").scenes.before)
			t.expect(Story.opening(p, StageData.hard[1])).toBe(nil)
		end)

		t.it("can be switched off", function()
			local p, ctx = setup(0)
			t.expect(Story.opening(p, ONE) ~= nil).toBe(true)
			Meta.run(p, ctx, "Loadout.setSetting", { key = "storyScenes", on = false }, true)
			t.expect(Story.opening(p, ONE)).toBe(nil)
			t.expect(Story.after(p, stage("s1-03"))).toBe(nil)
		end)

		t.it("takes no nonsense, and counts a scene once", function()
			local p, ctx = setup(4)
			for _, id in { "", "1:intro2", "99:intro", "s1-04:before", "s1-05:later", "h1-05:before", "wave-3:after" } do
				t.expect(saw(p, ctx, id).err).toBe("UNKNOWN_SCENE")
			end
			t.expect(saw(p, ctx, "s1-10:before").err).toBe("STAGE_LOCKED")
			t.expect(p.story.scene).toBe(0)
			saw(p, ctx, "s1-05:before", true)
			saw(p, ctx, "s1-05:before", false)
			saw(p, ctx, "1:intro")
			t.expect(p.story.scene).toBe(109)
			local calls = AnalyticsPlan.fromLog(ctx.log)
			local scenes = {}
			for _, call: any in calls do
				if call.name == "story_scene" then
					table.insert(scenes, call.fields)
				end
			end
			t.expect(scenes).toEqual({ { "scene: s1-05:before", "skipped: true" } })
		end)

		t.it("an old save starts from nothing seen", function()
			local old: any = setup(12)
			old.story.scene, old.settings.storyScenes = nil, nil
			local p = Profile.upgrade(old, 0)
			t.expect(p.story.scene).toBe(0)
			t.expect(p.settings.storyScenes).toBe(true)
			t.expect(Story.opening(p, TWO)).toBe(nil) -- begun before there were scenes
			t.expect((Story.after(p, stage("s2-03")) :: any).id).toBe("s2-03:after")
		end)

		t.it("the log opens stage by stage", function()
			local function open(p: any): number
				local n = 0
				for _, entry in Story.log(p, ONE) do
					n += if entry.lines then 1 else 0
				end
				return n
			end
			t.expect(#Story.log(setup(0), ONE)).toBe(6)
			t.expect(open(setup(0))).toBe(0)
			t.expect(open(setup(1))).toBe(1)
			t.expect(open(setup(4))).toBe(2)
			t.expect(open(setup(10))).toBe(6)
			-- The scenes before and after a fight are one entry.
			t.expect(#(Story.log(setup(10), ONE)[6].lines :: any)).toBe(8)
			t.expect(#Story.log(setup(10), StageData.hard[1])).toBe(0)
		end)
	end)
end
