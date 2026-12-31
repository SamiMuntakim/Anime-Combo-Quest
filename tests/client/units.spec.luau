--!strict
-- The Units screen: levels, awakening, gear, skins, the bag, and units still to
-- get.

local Economy = require("../../src/shared/Data/Economy")
local Page = require("../../tools/ui/preview/Page")
local Snapshot = require("../../src/shared/Content/Snapshot")
local Units = require("../../src/shared/Data/Units")
local Upgrades = require("../../src/shared/Meta/Upgrades")

return function(t)
	local function open(options: any, params: any?): Page.Page
		local page = Page.new(options)
		assert(page:open("Units", params), "Units didn't open")
		return page
	end
	local function profile(page: Page.Page): any
		return page.server.state.profile
	end
	local function clean(page: Page.Page)
		t.expect(table.concat(page:problems(), "\n")).toBe("")
	end

	t.describe("Units", function()
		t.it("shows what a level gives, then gives exactly that", function()
			local page = open({ state = "midgame" }, { unitId = "yellow_flash", tab = "level" })
			page:click("Amount") -- +5
			local promised = page:find("hpAfter").Text
			local level = profile(page).roster.yellow_flash.level
			page:click("LevelUp")
			page:step(1.5)
			t.expect(profile(page).roster.yellow_flash.level).toBe(level + 5)
			t.expect(page:find("Stats.hp").Text).toBe(promised)
			clean(page)
		end)

		t.it("has crests once chapter 5 is won: one to pick, Ore to raise it", function()
			local page = open({ state = "midgame" }, { unitId = "yellow_flash", tab = "level" })
			t.expect(page:has("Tabs.crest")).toBe(false)
			page = open({
				state = "rich",
				edit = function(state: any)
					state.profile.roster.yellow_flash.crest = nil
					state.profile.wallet.GEAR_ORE = 200
				end,
			}, { unitId = "yellow_flash", tab = "crest" })
			t.expect(page:has("PICK A CREST")).toBe(true)
			t.expect(page:has("Raise")).toBe(false)
			page:click("Crest_tiger")
			page:step(0.4)
			clean(page)
			page:click("Raise")
			page:step(0.6)
			local unit = profile(page).roster.yellow_flash
			t.expect(unit.crest).toBe("tiger")
			t.expect(unit.crestLevel).toBe(1)
			t.expect(page:has("GET MORE")).toBe(true)
			page:click("Crest_dragon")
			page:step(0.4)
			t.expect(profile(page).roster.yellow_flash.crestLevel).toBe(1)
			clean(page)
		end)

		t.it("says what the bar under the level is", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.roster.yellow_flash.xp = 40
				end,
			}, { unitId = "yellow_flash", tab = "level" })
			t.expect(page:has(`FIGHT XP 40 / {Upgrades.levelXp(profile(page).roster.yellow_flash.level)}`)).toBe(true)
			clean(page)
		end)

		t.it("MAX buys all it can and stops at the top", function()
			local page = open({
				state = "rich",
				edit = function(state: any)
					state.profile.roster.crimson_crow.level = 27
					state.profile.story.stars["s2-10"] = nil
					state.profile.story.stars["s3-10"] = nil
				end,
			}, { unitId = "crimson_crow", tab = "level" })
			local cap = Upgrades.levelCap(profile(page))
			t.expect(cap < 80).toBe(true)
			page:click("Amount") -- +5
			t.expect(page:find("NewLevel").Text).toBe("32")
			page:click("Amount") -- MAX
			page:click("LevelUp")
			page:step(1.5)
			t.expect(profile(page).roster.crimson_crow.level).toBe(cap)
			t.expect(page:has("TOP LEVEL!")).toBe(true)
			local what = table.concat(page:texts(), " ")
			t.expect(string.find(what, "Chapter 2, Duskveil Village", 1, true) ~= nil).toBe(true) -- what raises it
		end)

		t.it("TEAM shows what everyone gets before it spends anything", function()
			local page = open({ state = "midgame" }, { unitId = "yellow_flash", tab = "level" })
			local p = profile(page)
			local plan = Upgrades.teamPlan(p)
			local gold = p.wallet.GOLD
			t.expect(plan.gained > 0).toBe(true)
			page:click("TrainTeam")
			page:step(0.4)
			for id, level in plan.levels do
				local now = p.roster[id].level
				t.expect(page:find("After_" .. id).Text).toBe(if level > now then `{now} > {level}` else `{now}`)
			end
			t.expect(p.wallet.GOLD).toBe(gold)
			clean(page)
			page:click("Train")
			page:step(1.5)
			for id, level in plan.levels do
				t.expect(profile(page).roster[id].level).toBe(level)
			end
			t.expect(page:has("Train")).toBe(false)
			clean(page)
			-- With nothing left, it says how to earn more.
			page:click("TrainTeam")
			page:step(0.4)
			t.expect(page:has("Way1")).toBe(true)
		end)

		t.it("when something is short it says how to earn it, never the shop", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.wallet.UNIT_XP = 0
				end,
			}, { unitId = "yellow_flash", tab = "level" })
			page:click("LevelUp")
			page:step(0.5)
			t.expect(page:has("GET TRAINING XP")).toBe(true)
			t.expect(page:module("App/Router").current()).toBe("Units")
		end)

		t.it("shows any tier that is tapped, and a level that is still missing", function()
			local page = open({
				state = "rich",
				edit = function(state: any)
					state.profile.roster.yellow_flash.awakening = 3
				end,
			}, { unitId = "yellow_flash", tab = "awaken" })
			t.expect(page:has(`LEVEL {Economy.AWAKEN[4].level}`)).toBe(true)
			t.expect(page:has("Tier4.Face.Gives")).toBe(true)
			page:click("Tier5")
			page:step(0.3)
			t.expect(page:has("Tier5.Face.Gives")).toBe(true)
			t.expect(page:has("Tier4.Face.Gives")).toBe(false)
			clean(page)
		end)

		t.it("awakens a tier, and says when all are done", function()
			local page = open({ state = "rich" }, { unitId = "yellow_flash", tab = "awaken" })
			page:click("Awaken")
			page:step(1.5)
			t.expect(profile(page).roster.yellow_flash.awakening).toBe(3)
			clean(page)

			page = open({
				state = "rich",
				edit = function(state: any)
					local unit = state.profile.roster.yellow_flash
					unit.awakening, unit.level = 4, 60
				end,
			}, { unitId = "yellow_flash", tab = "awaken" })
			page:click("Awaken")
			page:step(1.5)
			t.expect(profile(page).roster.yellow_flash.awakening).toBe(5)
			t.expect(page:has("FULLY AWAKENED!")).toBe(true)
			clean(page)
		end)

		t.it("equips the best free gear, and takes gear off", function()
			local page = open({ state = "midgame" }, { unitId = "yellow_flash", tab = "gear" })
			local before = Snapshot.unitPower(profile(page), "yellow_flash")
			page:click("EquipBest")
			page:step(1.5)
			t.expect(profile(page).roster.yellow_flash.weapon ~= nil).toBe(true)
			t.expect(Snapshot.unitPower(profile(page), "yellow_flash") > before).toBe(true)
			page:click("Slot_WEAPON.TakeOff")
			page:step(0.5)
			t.expect(profile(page).roster.yellow_flash.weapon).toBe(nil)
			clean(page)
		end)

		t.it("says what the unique items a unit wears do", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					local p = state.profile
					local item = next(p.gear)
					for i, defId in { "rusty_hook_epic", "snail_shell_mythic" } do
						local piece = table.clone(p.gear[item])
						piece.defId, piece.level, piece.favorite = defId, 0, false
						p.gear[`item{i}`] = piece
					end
					p.roster.yellow_flash.weapon, p.roster.yellow_flash.charm = "item1", "item2"
				end,
			}, { unitId = "yellow_flash", tab = "gear" })
			t.expect(
				page:has(
					"Rusty Hook: The first enemy it hits in a battle gets Defense Down.\n"
						.. "Snail Shell: Starts every battle with a Shield worth 10% of its HP."
				)
			).toBe(true)
			clean(page)
			page:click("Slot_WEAPON.Change")
			page:step(0.5)
			t.expect(page:has("Unique Epic weapon")).toBe(true)
			t.expect(page:has("The first enemy it hits in a battle gets Defense Down. Only one per team works."))
				.toBe(true)
			clean(page)
		end)

		t.it("asks before taking gear from another unit", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					local p = state.profile
					for uid, item in p.gear do
						if string.match(item.defId, "^weapon") then
							p.roster.crimson_crow.weapon = uid
						else
							p.gear[uid] = nil
						end
					end
					for uid in p.gear do
						if uid ~= p.roster.crimson_crow.weapon then
							p.gear[uid] = nil
						end
					end
				end,
			}, { unitId = "yellow_flash", tab = "gear" })
			local uid = profile(page).roster.crimson_crow.weapon
			page:click("Slot_WEAPON.Add")
			page:click("Equip")
			page:step(0.4)
			t.expect(page:has("SWAP GEAR?")).toBe(true)
			t.expect(profile(page).roster.crimson_crow.weapon).toBe(uid)
			page:click("Yes")
			page:step(1)
			t.expect(profile(page).roster.yellow_flash.weapon).toBe(uid)
			t.expect(profile(page).roster.crimson_crow.weapon).toBe(nil)
		end)

		t.it("upgrades gear in the bag", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.wallet.GEAR_ORE = 500
				end,
			})
			page:click("Bag")
			local p = profile(page)
			local uid = ""
			for id, item in p.gear do
				if item.level == 0 then
					uid = id
				end
			end
			page:click("Gear_" .. uid)
			local level = p.gear[uid].level
			page:click("Upgrade")
			page:step(0.5)
			t.expect(p.gear[uid].level).toBe(level + 1)
			t.expect(#page.world.errors).toBe(0)
		end)

		t.it("salvages an upgraded piece after naming the ore that comes back", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					local p = state.profile
					local piece = table.clone(p.gear[next(p.gear)])
					piece.defId, piece.level, piece.favorite = "weapon_masterwork", 5, false
					p.gear.old = piece
				end,
			})
			local p = profile(page)
			local ore = p.wallet.GEAR_ORE
			page:click("Bag")
			page:click("Many")
			page:click("Gear_old") -- still safe here
			page:step(0.3)
			t.expect(page:has("SALVAGE 0")).toBe(true)
			page:click("Many")
			page:click("Gear_old")
			page:click("Salvage")
			page:step(0.4)
			t.expect(page:has("SALVAGE THIS?")).toBe(true)
			t.expect(string.find(table.concat(page:texts(), " "), "You get 120 Forge Ore", 1, true) ~= nil).toBe(true)
			t.expect(p.gear.old ~= nil).toBe(true)
			clean(page)
			page:click("Yes")
			page:step(1)
			t.expect(profile(page).gear.old).toBe(nil)
			t.expect(profile(page).wallet.GEAR_ORE).toBe(ore + 120)
		end)

		t.it("salvages many after a clear question, and never what is safe", function()
			local page = open({ state = "rich" })
			local p = profile(page)
			local function count(wanted: (any) -> boolean): number
				local n = 0
				for _, item in p.gear do
					n += if wanted(item) then 1 else 0
				end
				return n
			end
			local function plain(item: any): boolean
				return string.match(item.defId, "_common$") ~= nil and item.level == 0 and not item.favorite
			end
			local all, junk, ore = count(function()
				return true
			end), count(plain), p.wallet.GEAR_ORE
			t.expect(junk > 0).toBe(true)
			page:click("Bag")
			page:click("Many")
			page:click("All_COMMON")
			page:click("SalvageAll")
			page:step(0.4)
			t.expect(page:has(`SALVAGE {junk} ITEMS?`)).toBe(true)
			t.expect(count(plain)).toBe(junk)
			page:click("Yes")
			page:step(1)
			t.expect(count(plain)).toBe(0)
			t.expect(count(function()
				return true
			end)).toBe(all - junk)
			t.expect(p.wallet.GEAR_ORE > ore).toBe(true)
		end)

		t.it("tries skins on, wears owned ones, and sends the rest to the shop", function()
			local page = open({ state = "rich" }, { unitId = "yellow_flash", tab = "skins" })
			local id = page:module("Screens/Units/SkinsTab").list("yellow_flash")[2]
			page:click("Skin_" .. id)
			page:step(0.3)
			t.expect(profile(page).roster.yellow_flash.skin).toBe(nil)
			page:click("SEE IN SHOP")
			page:step(1)
			t.expect(page:module("App/Router").current()).toBe("Shop")

			page = open({
				state = "rich",
				edit = function(state: any)
					state.profile.cosmetics[id] = { source = "PRODUCT", at = 1 }
				end,
			}, { unitId = "yellow_flash", tab = "skins" })
			page:click("Skin_" .. id)
			page:click("Wear")
			page:step(1)
			t.expect(profile(page).roster.yellow_flash.skin).toBe(id)
			page:click("Skin_own")
			page:click("Wear")
			page:step(1)
			t.expect(profile(page).roster.yellow_flash.skin).toBe(nil)
		end)

		t.it("without the shop, a skin only says where it comes from", function()
			local page = open({
				state = "rich",
				edit = function(state: any)
					state.flags.SHOP_CORE = false
				end,
			}, { unitId = "yellow_flash", tab = "skins" })
			local id = page:module("Screens/Units/SkinsTab").list("yellow_flash")[2]
			page:click("Skin_" .. id)
			page:step(0.3)
			t.expect(page:has("SEE IN SHOP")).toBe(false)
			t.expect(page:has("Source")).toBe(true)
		end)

		t.it("a missing unit can be traded for with points, after a question", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.wallet.SUMMON_POINTS = 350
				end,
			}, { unitId = "limitless_frost" })
			t.expect(page:has("NOT YOURS YET")).toBe(true)
			page:click("Trade")
			page:step(0.4)
			t.expect(profile(page).roster.limitless_frost).toBe(nil)
			page:click("Yes")
			page:step(1)
			t.expect(profile(page).roster.limitless_frost ~= nil).toBe(true)
			t.expect(page:has("NEW TEAMMATE!")).toBe(true)
			t.expect(profile(page).wallet.SUMMON_POINTS).toBe(50)
		end)

		t.it("shows the +, what the next one gives, and uses a copy for it", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.roster.yellow_flash.grade = 2
					state.profile.copies.c1 =
						{ unitId = "yellow_flash", paid = false, originSource = "summon", createdAt = 1 }
				end,
			}, { unitId = "yellow_flash" })
			t.expect(page:find("Grade.Face.Bonus").Text).toBe("+4%")
			page:click("Grade")
			page:step(0.4)
			t.expect(page:find("Facts.NOW").Text).toBe("+4% HP, ATK and DEF")
			t.expect(page:find("Facts.NEXT").Text).toBe("+6% HP, ATK and DEF")
			page:click("UseCopy")
			page:step(0.4)
			t.expect(page.server.state.profile.roster.yellow_flash.grade).toBe(3)
			t.expect(next(page.server.state.profile.copies)).toBe(nil)
			t.expect(page:find("Facts.NOW").Text).toBe("+6% HP, ATK and DEF")
			t.expect(page:has("NO COPIES")).toBe(true)
			clean(page)

			page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.roster.yellow_flash.grade = 5
					state.profile.copies.c1 =
						{ unitId = "yellow_flash", paid = false, originSource = "summon", createdAt = 1 }
				end,
			}, { unitId = "yellow_flash" })
			t.expect(page:has("1 COPY")).toBe(true)
			page:click("Grade")
			page:step(0.4)
			t.expect(page:find("Facts.COPIES").Text).toBe("1 in your bag")
			t.expect(page:has("UseCopy")).toBe(false)
			clean(page)
		end)

		t.it("uses several copies at once after a question", function()
			local page = open({
				state = "midgame",
				edit = function(state: any)
					state.profile.roster.yellow_flash.grade = 1
					for i = 1, 6 do
						state.profile.copies["c" .. i] =
							{ unitId = "yellow_flash", paid = false, originSource = "summon", createdAt = 1 }
					end
				end,
			}, { unitId = "yellow_flash" })
			page:click("Grade")
			page:step(0.4)
			t.expect(page:has("USE 4 FOR +5")).toBe(true) -- two stay in the bag
			page:click("UseMany")
			page:step(0.4)
			t.expect(page:has("USE 4 COPIES?")).toBe(true)
			t.expect(profile(page).roster.yellow_flash.grade).toBe(1)
			clean(page)
			page:click("Yes")
			page:step(0.6)
			t.expect(profile(page).roster.yellow_flash.grade).toBe(5)
			t.expect(Upgrades.copies(profile(page), "yellow_flash")).toBe(2)
			t.expect(page:has("UseMany")).toBe(false)
			clean(page)
		end)

		t.it("lists the whole roster", function()
			local page = open({ state = "rich" })
			t.expect(#page:module("Screens/Team/Lineup").owned({}, "POWER")).toBe(#Units.roster)
			for _, id in Units.roster do
				t.expect(page.server.state.profile.roster[id] ~= nil).toBe(true)
			end
		end)

		t.it("opens where the first-session guide points, with its anchor", function()
			local page = open({
				state = "new",
				edit = function(state: any)
					state.profile.story.stars["s1-01"] = 1
					state.profile.ftue.step = "LEVEL_UP"
					state.profile.wallet.UNIT_XP, state.profile.wallet.GOLD = 500, 500
				end,
			})
			page:step(0.5)
			t.expect(page:has("LevelUp")).toBe(true)
			t.expect(page:has("Guide")).toBe(true)
			page:click("LevelUp")
			page:step(1)
			t.expect(page:has("Guide")).toBe(false)
		end)
	end)
end
