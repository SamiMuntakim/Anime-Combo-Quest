--!strict
local Calendar = require("../../src/shared/Meta/Calendar")
local Fixtures = require("../lib/MetaFixtures")
local Loadout = require("../../src/shared/Meta/Domains/Loadout")
local Meta = require("../../src/shared/Meta")

return function(t)
	local function setup(passes: { [string]: boolean }?)
		local ctx = Fixtures.ctx({ passes = passes or {} })
		local p = Fixtures.profile(ctx)
		local function run(name: string, args: any): any
			return (Meta.run(p, ctx, name, args, true))
		end
		return p, run, ctx
	end

	t.describe("Loadout", function()
		t.it("equips and takes off cosmetics that are owned", function()
			local p, run = setup({ PASS_VIP = true })
			t.expect(run("Loadout.equip", { cosmeticId = "aura_firefly" }).err).toBe("NOT_OWNED")
			t.expect(run("Loadout.equip", { cosmeticId = "nope" }).err).toBe("UNKNOWN_COSMETIC")
			t.expect(run("Loadout.equip", { cosmeticId = "skin_crimson_crow_phantom" }).err).toBe("IS_A_SKIN")
			t.expect(run("Loadout.equip", { cosmeticId = "aura_vip" }).ok).toBe(true)
			t.expect(p.equipped.AURA).toBe("aura_vip")
			p.cosmetics.aura_firefly = { source = "PRODUCT", at = 0 }
			t.expect(run("Loadout.equip", { cosmeticId = "aura_firefly" }).ok).toBe(true)
			t.expect(p.equipped.AURA).toBe("aura_firefly")
			t.expect(run("Loadout.unequip", { kind = "AURA" }).ok).toBe(true)
			t.expect(p.equipped.AURA).toBe(nil)
			t.expect(run("Loadout.unequip", { kind = "AURA" }).err).toBe("NOT_EQUIPPED")
		end)

		t.it("puts a skin only on its own unit", function()
			local p, run = setup()
			local skin = "skin_crimson_crow_phantom"
			t.expect(run("Loadout.equipSkin", { unitId = "crimson_crow", cosmeticId = skin }).err).toBe("NOT_OWNED")
			p.cosmetics[skin] = { source = "PRODUCT", at = 0 }
			t.expect(run("Loadout.equipSkin", { unitId = "yellow_flash", cosmeticId = skin }).err).toBe("WRONG_UNIT")
			t.expect(run("Loadout.equipSkin", { unitId = "limitless_frost", cosmeticId = skin }).err)
				.toBe("UNIT_NOT_OWNED")
			t.expect(run("Loadout.equipSkin", { unitId = "crimson_crow", cosmeticId = skin }).ok).toBe(true)
			t.expect(p.roster.crimson_crow.skin).toBe(skin)
			t.expect(run("Loadout.equipSkin", { unitId = "crimson_crow" }).ok).toBe(true)
			t.expect(p.roster.crimson_crow.skin).toBe(nil)
		end)

		t.it("shelves what is owned first, then only what can be had right now", function()
			local p, _, ctx = setup()
			p.cosmetics.aura_moon_path = { source = "EARNED", at = 0 } -- from a season that isn't on
			p.equipped.AURA = "aura_moon_path"
			local function auras(): { [string]: any }
				local out = {}
				for _, item in Loadout.shelf(p, ctx, "AURA") do
					out[item.id] = item
				end
				return out
			end
			local first = Loadout.shelf(p, ctx, "AURA")[1]
			t.expect(first.id).toBe("aura_moon_path")
			t.expect(first.equipped).toBe(true)
			-- 2027-12-23: Snow Lanterns and season 8 are on.
			ctx.now = Calendar.utc(2027, 12, 23)
			local open = auras()
			t.expect(open.aura_falling_snow.owned).toBe(false)
			t.expect(open.aura_northern_lights ~= nil).toBe(true)
			t.expect(open.aura_firefly ~= nil).toBe(true)
			t.expect(open.aura_deep_tide ~= nil).toBe(true)
			t.expect(open.aura_rising_confetti).toBe(nil)
			t.expect(open.aura_harbor_lamps).toBe(nil)
			ctx.flags = { SHOP_CORE = true }
			open = auras()
			t.expect(open.aura_falling_snow).toBe(nil)
			t.expect(open.aura_northern_lights).toBe(nil)
			t.expect(open.aura_firefly).toBe(nil)
			t.expect(open.aura_deep_tide ~= nil).toBe(true) -- an achievement
			t.expect(open.aura_moon_path.owned).toBe(true)
			for _, id in { "frame_arena_rival", "frame_molten_crown", "title_raid_captain" } do
				t.expect(Loadout.obtainable(ctx, id)).toBe(false) -- their modes are off
			end
			ctx.flags = { ARENA = true, RAIDS = true }
			t.expect(Loadout.obtainable(ctx, "frame_arena_rival")).toBe(true)
			t.expect(Loadout.obtainable(ctx, "title_raid_captain")).toBe(true)
		end)

		t.it("checks every setting", function()
			local p, run = setup()
			t.expect(run("Loadout.setSetting", { key = "music", level = 0.25 }).ok).toBe(true)
			t.expect(p.settings.music).toBe(0.25)
			t.expect(run("Loadout.setSetting", { key = "music", level = 1.1 }).err).toBe("BAD_VALUE")
			t.expect(run("Loadout.setSetting", { key = "music", level = -0.1 }).err).toBe("BAD_VALUE")
			t.expect(run("Loadout.setSetting", { key = "music", on = true }).err).toBe("BAD_VALUE")
			t.expect(run("Loadout.setSetting", { key = "music", level = 0 / 0 }).err).toBe("BAD_ARGS")
			t.expect(run("Loadout.setSetting", { key = "refuseGifts", on = true }).ok).toBe(true)
			t.expect(p.settings.refuseGifts).toBe(true)
			t.expect(run("Loadout.setSetting", { key = "refuseGifts", on = false }).ok).toBe(true)
			t.expect(p.settings.refuseGifts).toBe(false)
			t.expect(run("Loadout.setSetting", { key = "vfxQuality", choice = "LOW" }).ok).toBe(true)
			t.expect(run("Loadout.setSetting", { key = "vfxQuality", choice = "ULTRA" }).err).toBe("BAD_VALUE")
			t.expect(run("Loadout.setSetting", { key = "battleSpeed", choice = "2" }).ok).toBe(true)
			t.expect(p.settings.battleSpeed).toBe("2")
			t.expect(run("Loadout.setSetting", { key = "battleSpeed", choice = "LOW" }).err).toBe("BAD_VALUE")
			t.expect(run("Loadout.setSetting", { key = "gems", level = 1 }).err).toBe("UNKNOWN_SETTING")
		end)

		t.it("skips summon animations only with the pass", function()
			local p, run, ctx = setup()
			t.expect(run("Loadout.setSetting", { key = "skipSummonReveal", on = true }).err).toBe("NEEDS_PASS")
			t.expect(run("Loadout.setSetting", { key = "skipSummonReveal", on = false }).ok).toBe(true)
			ctx.passes = { PASS_SKIP_SUMMON = true }
			t.expect(run("Loadout.setSetting", { key = "skipSummonReveal", on = true }).ok).toBe(true)
			t.expect(p.settings.skipSummonReveal).toBe(true)
		end)

		t.it("has a rule for every setting in a profile", function()
			local p, run = setup()
			for key, value in p.settings :: any do
				local kind = type(value)
				local args: any = { key = key }
				args[if kind == "number" then "level" elseif kind == "boolean" then "on" else "choice"] = value
				t.expect(run("Loadout.setSetting", args).ok).toBe(true)
			end
		end)

		t.it("takes off pass items when the pass or trial ends, and nothing else", function()
			local p, run, ctx = setup({ PASS_VIP = true, PASS_COMBO_SOUND = true })
			p.cosmetics.trail_owned = { source = "EARNED", at = 0 }
			run("Loadout.equip", { cosmeticId = "aura_vip" })
			run("Loadout.equip", { cosmeticId = "sound_fanfare" })
			p.equipped.TRAIL = "trail_owned"
			t.expect(Loadout.dropUnowned(p, ctx.passes)).toEqual({})
			ctx.passes = { PASS_COMBO_SOUND = true }
			t.expect(Meta.run(p, ctx, "Store.syncPasses", {}).data.dropped).toEqual({ "aura_vip" })
			t.expect(p.equipped).toEqual({ FINISHER_SOUND = "sound_fanfare", TRAIL = "trail_owned" })
			ctx.passes = {}
			Meta.run(p, ctx, "Store.syncPasses", {})

			t.expect(p.equipped).toEqual({ TRAIL = "trail_owned" })
			t.expect(p.cosmetics.aura_vip).toBe(nil) -- never saved
		end)
	end)
end
