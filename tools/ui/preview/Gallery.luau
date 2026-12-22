--!strict
-- Every piece of the UI kit on one screen, page by page. Preview only:
--
--   lune run tools/ui/preview/render Gallery rich params=page:cards
--
-- Pages: buttons, cards, roster, displays, overlay.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../UI")
local Store = require("../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local PAGES: { [string]: (root: Frame) -> () } = {}

function PAGES.buttons(root)
	local y = 8
	for i, kind in { "primary", "secondary", "quiet", "danger", "good" } do
		Kit.button(root, {
			Name = kind,
			Position = UDim2.fromOffset(20, y + (i - 1) * 56),
			text = string.upper(kind),
			kind = kind,
		})
	end
	local waiting = Kit.button(root, { Position = UDim2.fromOffset(212, y), text = "BUSY", kind = "primary" })
	waiting:setBusy(true)
	Kit.button(root, { Position = UDim2.fromOffset(212, y + 56), text = "OFF", enabled = false })
	Kit.button(root, { Position = UDim2.fromOffset(212, y + 112), text = "CLAIM", kind = "primary", ready = true })
	Kit.button(root, {
		Position = UDim2.fromOffset(212, y + 168),
		Size = UDim2.fromOffset(180, 60),
		text = "x10",
		icon = "GEMS",
		note = "1,000 Gems",
		kind = "primary",
	})
	Kit.priceButton(root, { Position = UDim2.fromOffset(212, y + 236), price = 149 })
	Kit.priceButton(root, { Position = UDim2.fromOffset(20, y + 292) })
	Kit.priceButton(root, { Position = UDim2.fromOffset(212, y + 292), price = 149, owned = true })
	for i, icon in { "ARROW_LEFT", "CLOSE", "PLUS", "SETTINGS", "TRASH", "FILTER" } do
		Kit.iconButton(root, icon, { Position = UDim2.fromOffset(20 + (i - 1) * 60, y + 352) })
	end
	Kit.hero(root, {
		Position = UDim2.fromOffset(420, y),
		Size = UDim2.fromOffset(320, 96),
		text = "SUMMON",
		textSize = Kit.Theme.TITLE,
		icon = "SUMMON",
		iconSize = 48,
		tone = "pink",
	})
	for i, tone in { "gold", "blue", "green", "violet", "teal", "red" } do
		Kit.hero(root, {
			Name = tone,
			Position = UDim2.fromOffset(420 + (i - 1) % 3 * 156, y + 110 + (i - 1) // 3 * 62),
			Size = UDim2.fromOffset(176, 56),
			text = string.upper(tone),
			tone = tone,
		})
	end
	Kit.tabs(root, {
		Position = UDim2.fromOffset(420, y + 246),
		tabs = {
			{ id = "daily", text = "DAILY", ready = true },
			{ id = "weekly", text = "WEEKLY" },
			{ id = "goals", text = "GOALS", icon = "STAR" },
		},
	})
	Kit.toggle(root, { Position = UDim2.fromOffset(420, y + 304), on = true })
	Kit.toggle(root, { Position = UDim2.fromOffset(524, y + 304) })
	Kit.slider(root, { Position = UDim2.fromOffset(640, y + 304), value = 0.6 })
	Kit.textInput(root, { Position = UDim2.fromOffset(420, y + 360), placeholder = "Type a code", upper = true })
end

-- The first `count` units of the roster, or all of them.
local function some(count: number): { string }
	return table.move(Units.roster, 1, math.min(count, #Units.roster), 1, {})
end

local function unitTile(root: Instance, unitId: string, props: { [string]: any })
	local owned = Store.profile.roster[unitId]
	props.unitId = unitId
	props.level = owned and owned.level
	props.awakening = owned and owned.awakening
	props.skin = owned and owned.skin
	props.locked = not owned
	props.onPress = function() end
	return Kit.unitTile(root, props).root
end

-- Every unit there is, as a card and as a figure.
function PAGES.roster(root)
	Kit.grid(root, {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.fromOffset(936, 328),
		cell = Kit.UNIT_SIZE,
		gap = 4,
		items = Units.roster,
		render = function(parent: Instance, unitId: string): GuiObject
			return unitTile(parent, unitId, {})
		end,
	})
	local pitch = 860 / math.max(1, #Units.roster - 1)
	for i, unitId in Units.roster do
		Kit.figure(root, {
			unitId = unitId,
			Position = UDim2.fromOffset(math.floor(50 + (i - 1) * pitch), 466),
			ZIndex = if i % 2 == 0 then 3 else 2,
		})
	end
end

function PAGES.cards(root)
	for i, unitId in some(7) do
		unitTile(root, unitId, {
			slot = if i <= 2 then i else nil,
			selected = i == 2,
			ready = i == 3,
			Position = UDim2.fromOffset(20 + (i - 1) * 122, 6),
		})
	end
	-- The same card in the rarities no unit has yet.
	for i, rarity in { "RARE", "EPIC", "LEGENDARY", "MYTHIC" } do
		local tone = Kit.Theme.elementTone(({ "WATER", "WIND", "FIRE", "DARK" })[i])
		local Shapes = require("../UI/Shapes")
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.Position = UDim2.fromOffset(20 + (i - 1) * 122, 168)
		label.Size = UDim2.fromOffset(112, 156)
		label.ImageContent = Shapes.cardPicture(rarity, 112, 156, tone, false).content
		label.Parent = root
		Kit.heading(label, rarity, {
			Position = UDim2.fromOffset(8, 112),
			Size = UDim2.new(1, -16, 0, 16),
			TextSize = Kit.Theme.SMALL,
			TextColor3 = Kit.Theme.tone(rarity).light,
			fit = true,
		})
	end
	Kit.grades(root, "lightning_avenger", { Position = UDim2.fromOffset(520, 180) })
	Kit.chase(root, "lightning_avenger", { Position = UDim2.fromOffset(520, 224), size = 32 })
	Kit.pips(root, { grade = 3, Position = UDim2.fromOffset(700, 228) })
	for i, defId in { GearData.order[1], GearData.order[2], GearData.order[3], GearData.order[6] } do
		Kit.gearTile(root, {
			defId = defId,
			level = i,
			favorite = i == 2,
			equippedBy = if i == 3 then "crimson_crow" else nil,
			selected = i == 4,
			Position = UDim2.fromOffset(520 + (i - 1) * 100, 268),
			onPress = function() end,
		})
	end
	for i, id in { "GOLD", "FREE_GEMS", "UNIT_XP", "AWAKEN_MAT", "GEAR_ORE", "EVENT_TOKENS" } do
		Kit.itemTile(root, {
			resource = id,
			amount = 250 * i ^ 3,
			done = i == 5,
			dim = i == 5,
			have = if i == 4 then 1200 else nil,
			Position = UDim2.fromOffset(20 + (i - 1) * 98, 372),
		})
	end
	local seen, x = {}, 620
	for _, id in Cosmetics.order do
		local def = Cosmetics.byId[id]
		local key = def.kind .. (def.tier or "")
		if not seen[key] and x < 860 then
			seen[key] = true
			Kit.cosmeticTile(root, { cosmeticId = id, Position = UDim2.fromOffset(x, 372) })
			x += 98
		end
	end
end

function PAGES.displays(root)
	local panel = Kit.panel(root, {
		title = "UPGRADE",
		Position = UDim2.fromOffset(20, 8),
		Size = UDim2.fromOffset(300, 220),
	})
	Kit.body(panel, "A panel with a title. Sentences use this font, big enough to read on a phone.", {
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.fromOffset(268, 70),
	})
	Kit.bar(panel, { Position = UDim2.fromOffset(16, 122), Size = UDim2.fromOffset(268, 24), value = 7, max = 10 })
	Kit.bar(panel, {
		Position = UDim2.fromOffset(16, 156),
		Size = UDim2.fromOffset(268, 24),
		value = 3,
		max = 4,
		tone = "green",
		text = "",
	})
	Kit.pill(panel, { Position = UDim2.fromOffset(16, 184), text = "NEW", tone = "red" })
	Kit.pill(panel, { Position = UDim2.fromOffset(86, 184), text = "Lv 12", icon = "XP" })
	local raised = Kit.panel(root, {
		tone = "raised",
		Position = UDim2.fromOffset(340, 8),
		Size = UDim2.fromOffset(280, 220),
	})
	Kit.empty(raised, {
		icon = "INBOX",
		title = "NO MAIL YET",
		text = "Gifts and messages will show up here.",
		button = "PLAY",
	})
	local busy = Kit.panel(root, { Position = UDim2.fromOffset(640, 8), Size = UDim2.fromOffset(300, 220) })
	Kit.loading(busy, {})
	Kit.plate(root, { Position = UDim2.fromOffset(20, 244), text = "CHAPTER 1", tone = "gold", icon = "STORY" })
	Kit.plate(root, { Position = UDim2.fromOffset(270, 244), text = "SEASON", tone = "violet" })
	Kit.countdown(root, {
		Position = UDim2.fromOffset(530, 252),
		Size = UDim2.fromOffset(200, 24),
		endsAt = Store.now() + 187200,
		now = Store.now,
		prefix = "Ends in ",
	})
	Kit.currencies(root, {
		Position = UDim2.fromOffset(20, 296),
		resources = { "GOLD", "UNIT_XP", "AWAKEN_MAT", "GEAR_ORE" },
	}).set(Store.profile.wallet)
	for i, unitId in some(6) do
		local figure = Kit.figure(root, {
			unitId = unitId,
			skin = Store.profile.roster[unitId] and Store.profile.roster[unitId].skin,
			Position = UDim2.fromOffset(100 + (i - 1) * 150, 460),
			aura = if i == 1 then Kit.Theme.GOLD else nil,
		})
		if i == 3 then
			figure:play("ATTACK")
		end
	end
end

function PAGES.overlay(root)
	Kit.button(root, {
		Name = "Ask",
		Position = UDim2.fromOffset(20, 8),
		text = "ASK",
		onPress = function()
			local yes = Kit.confirm({
				title = "SALVAGE GEAR",
				text = "Turn 3 pieces of gear into 45 Forge Ore? You can't undo this.",
				yes = "SALVAGE",
				danger = true,
				icon = "ORE",
			})
			Kit.toast(
				if yes then "Salvaged. You got 45 Forge Ore." else "Nothing changed.",
				if yes then "good" else "info"
			)
		end,
	})
	Kit.button(root, {
		Name = "Reward",
		Position = UDim2.fromOffset(220, 8),
		text = "REWARD",
		onPress = function()
			Kit.rewards(
				Kit.rewardEntries({
					units = { "crimson_crow" },
					cosmetics = { Cosmetics.order[1] },
					gear = { { defId = GearData.order[3] } },
					resources = { FREE_GEMS = 300, GOLD = 12000, UNIT_XP = 450 },
					eventTokens = 40,
				}),
				{ note = "Your bag is full, so some gear is waiting in your inbox." }
			)
		end,
	})
	local tip
	tip = Kit.button(root, {
		Name = "Explain",
		Position = UDim2.fromOffset(420, 8),
		text = "EXPLAIN",
		onPress = function()
			Kit.tip(
				tip.root,
				"HIGH FLOAT",
				"Launches the target high into the air. Allies who chase High Float jump in for free."
			)
		end,
	})
	Kit.button(root, {
		Name = "Oops",
		Position = UDim2.fromOffset(620, 8),
		text = "OOPS",
		onPress = function()
			Kit.toast("You need more Gold.", "bad")
		end,
	})
	local items = {}
	for uid, item in Store.profile.gear do
		table.insert(items, { uid = uid, item = item })
	end
	Kit.grid(root, {
		Position = UDim2.fromOffset(12, 70),
		Size = UDim2.fromOffset(936, 396),
		cell = Kit.TILE_SIZE,
		items = items,
		render = function(parent: Instance, entry: any): GuiObject
			return Kit.gearTile(parent, {
				defId = entry.item.defId,
				level = entry.item.level,
				favorite = entry.item.favorite,
				onPress = function() end,
			}).root
		end,
	})
end

return {
	title = "KIT GALLERY",
	backdrop = "DOJO",
	build = function(ctx: any): any
		local root = Instance.new("Frame")
		root.Name = "Gallery"
		root.BackgroundTransparency = 1
		root.Size = UDim2.fromScale(1, 1)
		PAGES[ctx.params.page or "buttons"](root)
		return {
			root = root,
			destroy = function() end,
		}
	end,
}
