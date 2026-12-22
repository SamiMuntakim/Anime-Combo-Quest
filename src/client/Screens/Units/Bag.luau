--!strict
-- The gear bag. For one unit's place it picks what to wear; on its own it is
-- for upgrading, and for salvaging many pieces at once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local EarnGuide = require("../../App/EarnGuide")
local GearText = require("./GearText")
local Kit = require("../../UI")
local Parts = require("./Parts")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Ftue = require(ReplicatedStorage.Shared.Meta.Domains.Ftue)
local GearData = require(ReplicatedStorage.Shared.Data.Gear)
local GearDomain = require(ReplicatedStorage.Shared.Meta.Domains.Gear)
local Ledger = require(ReplicatedStorage.Shared.Meta.Ledger)
local Snapshot = require(ReplicatedStorage.Shared.Content.Snapshot)
local Types = require(ReplicatedStorage.Shared.Meta.Types)
local Units = require(ReplicatedStorage.Shared.Data.Units)
local Upgrades = require(ReplicatedStorage.Shared.Meta.Upgrades)

local Theme = Kit.Theme

local Bag = {}

export type Options = { unitId: string?, slot: string? } -- both, or neither

local SIZE = Vector2.new(900, 480)
local LEFT = 508 -- the grid's width
local WIDE = SIZE.X - 40 - LEFT - 12
local RANK: { [string]: number } = { COMMON = 1, REFINED = 2, MASTERWORK = 3 }

-- Gear for a slot (or all of it): the best first, then by name.
function Bag.list(slot: string?): { string }
	local gear = Store.profile.gear
	local out: { string } = {}
	for uid, item in gear do
		if not slot or GearData.byId[item.defId].slot == slot then
			table.insert(out, uid)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		local x, y = gear[a], gear[b]
		local p, q = RANK[GearData.byId[x.defId].quality], RANK[GearData.byId[y.defId].quality]
		if p ~= q then
			return p > q
		elseif x.level ~= y.level then
			return x.level > y.level
		elseif x.defId ~= y.defId then
			return x.defId < y.defId
		end
		return a < b
	end)
	return out
end

-- The same rule as Gear.salvage: nothing worn, loved or worked on.
local function canSalvage(uid: string, wearers: { [string]: string }): boolean
	local item = Store.profile.gear[uid]
	return not wearers[uid] and not item.favorite and item.level == 0
end

local function lines(parent: Instance, y: number, rows: { GearText.Line })
	for i, row in rows do
		Kit.heading(parent, row.name, {
			Position = UDim2.fromOffset(0, y + (i - 1) * 24),
			Size = UDim2.fromOffset(90, 22),
			TextSize = Theme.SMALL,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Kit.heading(parent, row.now, {
			Position = UDim2.fromOffset(92, y + (i - 1) * 24),
			Size = UDim2.fromOffset(80, 22),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		if row.after then
			Kit.icon(parent, "ARROW_RIGHT", {
				Position = UDim2.fromOffset(172, y + 3 + (i - 1) * 24),
				Size = UDim2.fromOffset(16, 16),
			})
			Kit.heading(parent, row.after, {
				Name = row.stat .. "After",
				Position = UDim2.fromOffset(194, y + (i - 1) * 24),
				Size = UDim2.fromOffset(WIDE - 194, 22),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.GOOD,
				TextXAlignment = Enum.TextXAlignment.Left,
				fit = true,
			})
		end
	end
end

-- Picks a new second stat. Nothing is random.
local function reforge(uid: string)
	local item = Store.profile.gear[uid]
	local window = Kit.window({ title = "CHANGE A STAT", tone = "teal", size = Vector2.new(560, 400) })
	local picked: string? = nil
	local draw: () -> ()
	function draw()
		window.body:ClearAllChildren()
		Kit.body(window.body, "Pick the second stat. You always get the one you pick.", {
			Size = UDim2.new(1, 0, 0, 26),
			fit = true,
		})
		for i, stat in GearData.legalSecondaries(item.defId) do
			local mine = stat == item.secondary
			Kit.button(window.body, {
				Name = "Stat_" .. stat,
				Position = UDim2.fromOffset((i - 1) % 2 * 264, 36 + (i - 1) // 2 * 62),
				Size = UDim2.fromOffset(256, 56),
				kind = if picked == stat then "primary" else "quiet",
				enabled = not mine,
				text = GearText.stat(stat),
				note = if mine then "Now" else `+{Text.percent(GearData.bonuses(item.defId, item.level, stat)[stat])}`,
				onPress = function()
					picked = stat
					draw()
				end,
			})
		end
		local cost = Upgrades.reforgeCost()
		local prices = Kit.group(window.body, {
			Position = UDim2.fromOffset(0, 168),
			Size = UDim2.fromOffset(Parts.SIZE.X, 44),
		})
		Parts.costs(prices, 0, cost)
		local short = Parts.short(cost)
		Kit.button(window.body, {
			Name = "Reforge",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 72),
			kind = if short then "secondary" else "primary",
			enabled = picked ~= nil or short ~= nil,
			text = if short then "GET MORE" elseif picked then `CHANGE TO {GearText.stat(picked)}` else "PICK A STAT",
			onPress = function(button)
				if short then
					EarnGuide.open(short)
				elseif Act.run(button, "Gear.reforge", { uid = uid, stat = picked }, { good = "Changed!" }).ok then
					window.close()
				end
			end,
		})
	end
	draw()
end

function Bag.open(options: Options)
	local unitId, slot = options.unitId, options.slot
	local p = Store.profile
	local window = Kit.window({
		title = if slot == "WEAPON" then "PICK A WEAPON" elseif slot == "CHARM" then "PICK A CHARM" else "GEAR BAG",
		tone = "teal",
		size = SIZE,
	})
	local body = window.body
	local detail = Kit.group(body, {
		Name = "Detail",
		Position = UDim2.fromOffset(LEFT + 12, 0),
		Size = UDim2.new(1, -LEFT - 12, 1, 0),
	})
	local filter = slot -- the bag on its own can show one kind
	local chosen: string? = nil
	local many: { [string]: boolean }? = nil -- salvaging many: what is picked
	local wearers = GearDomain.wearers(p)
	local grid: Kit.Grid
	local draw: (keepPlace: boolean) -> ()

	if unitId then
		local unit = p.roster[unitId]
		chosen = if slot == "WEAPON" then unit.weapon else unit.charm
	end

	-----------------------------------------------------------------------
	-- One piece
	-----------------------------------------------------------------------

	local function drawPiece(uid: string)
		local item: Types.GearInstance = p.gear[uid]
		local def = GearData.byId[item.defId]
		local quality = GearData.QUALITY[def.quality]
		local owner = wearers[uid]
		local canUpgrade = Ftue.unlocked(p, "GEAR_UPGRADE")
		local cost = if canUpgrade then Upgrades.gearCost(item.level) else nil
		Kit.gearTile(detail, { defId = item.defId, level = item.level, favorite = item.favorite, equippedBy = owner })
		Kit.body(detail, def.name, {
			Name = "PieceName",
			Position = UDim2.fromOffset(104, 0),
			Size = UDim2.new(1, -156, 0, 26),
			TextSize = 20,
			TextColor3 = Theme.GOLD,
			fit = true,
		})
		Kit.body(detail, `{quality.name} {string.lower(def.slot)}`, {
			Position = UDim2.fromOffset(104, 28),
			Size = UDim2.new(1, -156, 0, 22),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
		})
		if owner then
			Kit.body(detail, `Worn by {Units.byId[owner].name}`, {
				Name = "WornBy",
				Position = UDim2.fromOffset(104, 52),
				Size = UDim2.new(1, -108, 0, 40),
				TextSize = Theme.NOTE,
				TextYAlignment = Enum.TextYAlignment.Top,
				fit = true,
			})
		end
		local heart = Kit.iconButton(detail, "HEART", {
			Name = "Favorite",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(46, 46),
			kind = if item.favorite then "primary" else "quiet",
			onPress = function(button)
				Act.run(button, "Gear.favorite", { uid = uid, on = not item.favorite })
			end,
		})
		heart.root.LayoutOrder = 2

		lines(detail, 104, GearText.lines(item, if cost then item.level + 1 else nil))
		local y = 158
		if cost then
			local short = Parts.short(cost)
			local prices = Kit.group(detail, { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 44) })
			Parts.costs(prices, 0, cost)
			Kit.button(detail, {
				Name = "Upgrade",
				Position = UDim2.fromOffset(0, y + 48),
				Size = UDim2.new(1, 0, 0, 56),
				kind = if short then "quiet" elseif unitId then "secondary" else "primary",
				text = if short then "GET MORE" else `UPGRADE TO +{item.level + 1}`,
				textSize = Theme.SMALL,
				note = if short then nil else "Always works",
				onPress = function(button)
					if short then
						EarnGuide.open(short)
					elseif Act.run(button, "Gear.upgrade", { uid = uid }).ok then
						Kit.Sound.play("heavy")
					end
				end,
			})
		else
			Kit.body(detail, if canUpgrade then "Fully upgraded!" else "Win Stage 1-8 to upgrade gear.", {
				Name = "UpgradeNote",
				Position = UDim2.fromOffset(0, y + 8),
				Size = UDim2.new(1, 0, 0, 40),
				TextColor3 = if canUpgrade then Theme.GOOD else Theme.MUTED,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
		end
		y += 112
		local half = UDim2.new(0.5, -4, 0, 48)
		if Ftue.unlocked(p, "REFORGE") then
			Kit.button(detail, {
				Name = "Reforge",
				Position = UDim2.fromOffset(0, y),
				Size = half,
				kind = "quiet",
				text = "CHANGE STAT",
				textSize = Theme.SMALL,
				onPress = function()
					reforge(uid)
				end,
			})
		end
		if canSalvage(uid, wearers) then
			Kit.button(detail, {
				Name = "Salvage",
				Position = UDim2.new(0.5, 4, 0, y),
				Size = half,
				kind = "quiet",
				text = "SALVAGE",
				textSize = Theme.SMALL,
				onPress = function(button)
					local ore = Upgrades.salvageOre(item.defId)
					local sure = Kit.confirm({
						title = "SALVAGE THIS?",
						text = `{def.name} will be gone. You get {ore} Forge Ore.`,
						yes = "SALVAGE",
						danger = true,
						icon = "GEAR_ORE",
					})
					if sure then
						Act.run(button, "Gear.salvage", { uids = { uid } }, { good = `+{ore} Forge Ore` })
					end
				end,
			})
		end

		if unitId and slot then
			local wearing = owner == unitId
			local now = Snapshot.unitPower(p, unitId)
			local with = Snapshot.unitPower(p, unitId, if slot == "WEAPON" then { weapon = uid } else { charm = uid })
			Kit.hero(detail, {
				Name = "Equip",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, -4, 1, 4),
				Size = UDim2.fromOffset(WIDE + 8, 76),
				kind = "primary",
				enabled = not wearing,
				text = if wearing then "WEARING IT" else "EQUIP",
				textSize = Theme.HEADING,
				note = if wearing
					then nil
					elseif with == now then "Same power"
					else `Power {Text.number(now)} > {Text.number(with)}`,
				onPress = function(button)
					local from = owner
					if from then
						local sure = Kit.confirm({
							title = "SWAP GEAR?",
							text = `{Units.byId[from].name} is wearing this. Give it to {Units.byId[unitId :: string].name}?`,
							yes = "GIVE IT",
						})
						if not sure then
							return
						end
					end
					if Act.run(button, "Gear.equip", { unitId = unitId, uid = uid }).ok then
						Kit.Sound.confirm()
						window.close()
					end
				end,
			})
		end
	end

	-----------------------------------------------------------------------
	-- Many pieces
	-----------------------------------------------------------------------

	local function drawMany(picked: { [string]: boolean })
		local uids, ore = {}, 0
		for uid in picked do
			table.insert(uids, uid)
			ore += Upgrades.salvageOre(p.gear[uid].defId)
		end
		Kit.heading(detail, "SALVAGE MANY", {
			Size = UDim2.new(1, 0, 0, 28),
			TextColor3 = Theme.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Kit.body(detail, "Tap the gear you don't need. Gear that is worn, upgraded or has a heart is safe.", {
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 66),
			TextYAlignment = Enum.TextYAlignment.Top,
			fit = true,
		})
		for i, quality in { "COMMON", "REFINED" } do
			Kit.button(detail, {
				Name = "All_" .. quality,
				Position = UDim2.fromOffset(0, 108 + (i - 1) * 56),
				Size = UDim2.new(1, 0, 0, 50),
				kind = "quiet",
				text = `PICK ALL {string.upper(GearData.QUALITY[quality :: any].name)}`,
				textSize = Theme.SMALL,
				onPress = function()
					for _, uid in Bag.list(filter) do
						if GearData.byId[p.gear[uid].defId].quality == quality and canSalvage(uid, wearers) then
							picked[uid] = true
						end
					end
					draw(true)
				end,
			})
		end
		local sum = Kit.panel(detail, {
			Name = "Sum",
			tone = "raised",
			Position = UDim2.fromOffset(0, 226),
			Size = UDim2.new(1, 0, 0, 56),
		})
		Kit.icon(sum, "GEAR_ORE", { Position = UDim2.fromOffset(14, 12) })
		Kit.heading(sum, `{Text.plural(#uids, "item")}: +{ore}`, {
			Name = "Total",
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, -66, 1, 0),
			TextSize = Theme.SMALL,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
		Kit.button(detail, {
			Name = "SalvageAll",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -58),
			Size = UDim2.new(1, 0, 0, 56),
			kind = "danger",
			icon = "TRASH",
			iconSize = 26,
			text = `SALVAGE {#uids}`,
			enabled = #uids > 0,
			onPress = function(button)
				local sure = Kit.confirm({
					title = `SALVAGE {Text.plural(#uids, "ITEM", "ITEMS")}?`,
					text = `They will be gone for good. You get {ore} Forge Ore.`,
					yes = `SALVAGE {#uids}`,
					danger = true,
					icon = "GEAR_ORE",
				})
				if sure and Act.run(button, "Gear.salvage", { uids = uids }, { good = `+{ore} Forge Ore` }).ok then
					many = nil
					draw(false)
				end
			end,
		})
		Kit.button(detail, {
			Name = "Cancel",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 50),
			kind = "quiet",
			text = "DONE",
			textSize = Theme.SMALL,
			onPress = function()
				many = nil
				draw(true)
			end,
		})
	end

	-----------------------------------------------------------------------
	-- The grid and its controls
	-----------------------------------------------------------------------

	local top = Kit.group(body, { Name = "Top", Size = UDim2.fromOffset(LEFT, 46) })
	local function drawTop()
		top:ClearAllChildren()
		local count, most = Ledger.gearCount(p), Ledger.gearCapacity(Store.ctx())
		local room = ShopLink.can("PASS_GEAR_BAG")
		Kit.heading(top, `{count}/{most}`, {
			Name = "Count",
			Size = UDim2.fromOffset(110, 44),
			TextSize = Theme.SMALL,
			TextColor3 = if count >= most then Theme.BAD else Theme.TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		if room then
			Kit.iconButton(top, "PLUS", {
				Name = "MoreRoom",
				Position = UDim2.fromOffset(92, 0),
				Size = UDim2.fromOffset(44, 44),
				iconSize = 24,
				onPress = function()
					window.close()
					ShopLink.open("PASS_GEAR_BAG", "gear")
				end,
			})
		end
		if unitId then
			return
		end
		for i, kind in { "ALL", "WEAPON", "CHARM" } do
			local on = (filter or "ALL") == kind
			Kit.button(top, {
				Name = "Show_" .. kind,
				Position = UDim2.fromOffset(146 + (i - 1) * 62, 0),
				Size = UDim2.fromOffset(58, 44),
				kind = if on then "primary" else "quiet",
				icon = if kind == "ALL" then nil else kind,
				iconSize = 26,
				text = if kind == "ALL" then "ALL" else nil,
				textSize = Theme.SMALL,
				onPress = function()
					filter = if kind == "ALL" then nil else kind
					draw(false)
				end,
			})
		end
		Kit.button(top, {
			Name = "Many",
			Position = UDim2.fromOffset(340, 0),
			Size = UDim2.fromOffset(160, 44),
			kind = if many then "primary" else "quiet",
			icon = "TRASH",
			iconSize = 24,
			text = "SALVAGE",
			textSize = Theme.SMALL,
			onPress = function()
				many = if many then nil else {}
				draw(true)
			end,
		})
	end

	grid = Kit.grid(body, {
		Name = "Gear",
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(0, LEFT, 1, -48),
		cell = Kit.TILE_SIZE,
		gap = 6,
		columns = 5,
		render = function(parent: Instance, uid: string)
			local item = p.gear[uid]
			local picked = many
			local root = Kit.gearTile(parent, {
				Name = "Gear_" .. uid,
				defId = item.defId,
				level = item.level,
				favorite = item.favorite,
				equippedBy = wearers[uid],
				dim = picked ~= nil and not canSalvage(uid, wearers),
				selected = if picked then picked[uid] == true else chosen == uid,
				onPress = function()
					if not picked then
						chosen = uid
					elseif picked[uid] then
						picked[uid] = nil
					elseif canSalvage(uid, wearers) then
						picked[uid] = true
					else
						Kit.toast("This one is safe: it is worn, upgraded or has a heart.", "info")
					end
					draw(true)
				end,
			}).root
			if picked and picked[uid] then
				Kit.icon(root, "CHECK", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.4),
					Size = UDim2.fromOffset(48, 48),
					ZIndex = 5,
				})
			end
			return root
		end,
	})

	function draw(keepPlace: boolean)
		p = Store.profile
		wearers = GearDomain.wearers(p)
		local list = Bag.list(filter)
		if many then
			-- What can be salvaged comes first, plainest first.
			local free, safe = {}, {}
			for i = #list, 1, -1 do
				table.insert(if canSalvage(list[i], wearers) then free else safe, list[i])
			end
			list = table.move(safe, 1, #safe, #free + 1, free)
		end
		if not chosen or not table.find(list, chosen) then
			chosen = list[1]
		end
		for uid in many or {} do
			if not p.gear[uid] then
				(many :: any)[uid] = nil
			end
		end
		drawTop()
		grid.set(list, keepPlace)
		detail:ClearAllChildren()
		if many then
			drawMany(many)
		elseif chosen then
			drawPiece(chosen)
		else
			Kit.empty(detail, {
				icon = "WEAPON",
				title = "NO GEAR YET",
				text = "Bosses and boss waves drop gear.",
			})
		end
	end
	draw(false)
	window.scope:add(Store.on({ "gear", "roster", "wallet", "session" }, function()
		draw(true)
	end))
end

return Bag
