--!strict
-- The player's own page: their unit wearing everything they put on, all the
-- looks they have or can get, and what they have done so far.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local CosmeticArt = require("../UI/CosmeticArt")
local CosmeticFx = require("../UI/CosmeticFx")
local CosmeticView = require("../UI/CosmeticView")
local Kit = require("../UI")
local Lead = require("../App/Lead")
local Owned = require("@self/Owned")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Stats = require("@self/Stats")
local Store = require("../App/Store")
local WayTo = require("@self/WayTo")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Loadout = require(ReplicatedStorage.Shared.Meta.Domains.Loadout)

local Theme = Kit.Theme

-- The left side shows the player, the right side the tabs.
local LEFT = { x = 24, w = 320 }
local RIGHT = { x = 360, w = 576 }
local TOP = 64 -- below the tabs
local TILE = 88
local CELL = Vector2.new(98, 126)

local KINDS = {
	{ id = "FRAME", text = "FRAMES" },
	{ id = "TITLE", text = "TITLES" },
	{ id = "AURA", text = "AURAS" },
	{ id = "TRAIL", text = "TRAILS" },
	{ id = "FINISHER_SOUND", text = "SOUNDS" },
	{ id = "VICTORY_POSE", text = "POSES" },
}

local SHOW = {
	{ id = "ALL", text = "ALL" },
	{ id = "MINE", text = "MINE" },
	{ id = "MISSING", text = "TO GET" },
}

-- The looks the player has come first, the one in use at the very front: there are
-- dozens of each kind.
local function shelfOf(kind: string, show: string?): { Loadout.ShelfItem }
	local worn, mine, missing = {}, {}, {}
	for _, item in Loadout.shelf(Store.profile, Store.ctx(), kind :: any) do
		table.insert(if item.equipped then worn elseif item.owned then mine else missing, item)
	end
	table.move(mine, 1, #mine, #worn + 1, worn)
	if show == "MISSING" then
		return missing
	elseif show ~= "MINE" then
		table.move(missing, 1, #missing, #worn + 1, worn)
	end
	return worn
end

-- Face, name and title. `worn` is what is on, with the picked look tried on.
local function drawPlate(parent: Frame, worn: { [string]: string })
	local unitId, skin = Lead.get()
	local plate = Kit.panel(parent, {
		Name = "Plate",
		Position = UDim2.fromOffset(LEFT.x, 8),
		Size = UDim2.fromOffset(LEFT.w, 88),
		ZIndex = 4,
	})
	CosmeticView.portrait(plate, unitId, skin, worn.FRAME, 64, { Position = UDim2.fromOffset(12, 12) })
	Kit.body(plate, (Players.LocalPlayer :: Player).DisplayName, {
		Name = "PlayerName",
		Position = UDim2.fromOffset(90, if worn.TITLE then 12 else 30),
		Size = UDim2.new(1, -104, 0, 28),
		TextSize = 22,
		fit = true,
	})
	if worn.TITLE then
		CosmeticArt.nameplate(plate, worn.TITLE, {
			Position = UDim2.fromOffset(86, 44),
			width = 222,
			height = 32,
		})
	end
end

local function drawUnit(parent: Frame, worn: { [string]: string }, posing: boolean, big: boolean)
	local unitId, skin = Lead.get()
	local scale = if big then 2 else 1.5
	local feet = Vector2.new(LEFT.x + LEFT.w / 2 + (if worn.TRAIL then 24 else 0), if big then 430 else 306)
	local pose: string? = worn.VICTORY_POSE
	if posing and pose then
		CosmeticFx.victory(parent, pose, { feet })
	end
	local at = UDim2.fromOffset(feet.X, feet.Y)
	local figure = Kit.figure(parent, {
		unitId = unitId,
		skin = skin,
		scale = scale,
		aura = worn.AURA,
		trail = worn.TRAIL,
		Position = at,
		ZIndex = 2,
	})
	CosmeticView.stage(parent, figure, Vector2.new(106, 126) * scale, at)
end

-- About the picked look, and the one thing to do with it.
local function drawCard(parent: Frame, picked: string?)
	local card = Kit.panel(parent, {
		Name = "Card",
		Position = UDim2.fromOffset(LEFT.x, 322),
		Size = UDim2.fromOffset(LEFT.w, 142),
		ZIndex = 4,
	})
	if not picked then
		Kit.body(card, "Tap a look to try it on.", {
			Name = "Hint",
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 1, 0),
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		return
	end
	local def = Cosmetics.byId[picked]
	local item: Loadout.ShelfItem? = nil
	for _, entry in shelfOf(def.kind) do
		if entry.id == picked then
			item = entry
		end
	end
	Kit.body(card, def.name, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 0, 26),
		TextSize = 20,
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	Kit.body(card, def.text, {
		Name = "Text",
		Position = UDim2.fromOffset(16, 34),
		Size = UDim2.new(1, -32, 0, 42),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	if item and item.owned then
		local equipped = item.equipped
		local button: Kit.Button
		button = Kit.button(card, {
			Name = if equipped then "TakeOff" else "PutOn",
			Position = UDim2.new(0, 14, 1, -60),
			Size = UDim2.new(1, -28, 0, 48),
			text = if equipped then "TAKE OFF" else "PUT ON",
			kind = if equipped then "secondary" else "primary",
			onPress = function()
				local result = if equipped
					then Act.run(button, "Loadout.unequip", { kind = def.kind })
					else Act.run(button, "Loadout.equip", { cosmeticId = picked })
				if result.ok then
					Kit.Sound.confirm()
				end
			end,
		})
		return
	end
	local way = WayTo(picked)
	Kit.icon(card, "LOCK", { Position = UDim2.new(0, 14, 1, -52) })
	Kit.body(card, if string.find(def.source, "^Comes with") then def.source else `From: {def.source}`, {
		Name = "Source",
		Position = UDim2.new(0, 52, 1, -60),
		Size = UDim2.new(1, if way then -156 else -68, 0, 48),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	if way then
		Kit.button(card, {
			Name = "Go",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 1, -60),
			Size = UDim2.fromOffset(84, 48),
			text = "GO",
			kind = "good",
			onPress = function()
				Router.open(way.screen, way.params)
			end,
		})
	end
end

local function shelfTile(parent: Instance, item: Loadout.ShelfItem, picked: boolean, onPick: () -> ()): Frame
	local cell = Kit.group(parent, { Name = item.id, Size = UDim2.fromOffset(CELL.X, CELL.Y) })
	local tile = Kit.cosmeticTile(cell, {
		Name = "Tile",
		cosmeticId = item.id,
		dim = not item.owned or nil,
		selected = picked or nil,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(TILE, TILE),
		onPress = onPick,
	})
	if item.equipped or not item.owned then
		Kit.icon(tile.root, if item.equipped then "CHECK" else "LOCK", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(24, 24),
			ZIndex = 8,
		})
	end
	Kit.body(cell, Cosmetics.byId[item.id].name, {
		Name = "LookName",
		Position = UDim2.fromOffset(0, TILE + 4),
		Size = UDim2.new(1, 0, 0, 36),
		TextSize = Theme.NOTE,
		TextColor3 = if item.owned then Theme.TEXT else Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	return cell
end

return {
	title = "PROFILE",
	tone = "blue",
	backdrop = "ROAD",
	wallet = {},
	build = function(ctx: Screens.Ctx): Screens.Built
		local params = ctx.params
		local root = Kit.group(nil :: any, { Name = "Profile", Size = UDim2.fromScale(1, 1) })
		local me = Kit.group(root, { Name = "Me", Size = UDim2.fromScale(1, 1) })
		local side = Kit.group(root, {
			Name = "Side",
			Position = UDim2.fromOffset(RIGHT.x, TOP),
			Size = UDim2.fromOffset(RIGHT.w, 476 - TOP),
		})
		local tab: string = params.tab or "looks"
		local kind: string = params.kind or KINDS[1].id
		local picked: string? = params.picked or Store.profile.equipped[kind]
		local grid: any = nil
		local drawLooks: () -> ()

		local function showPicked()
			for i, item in if tab == "looks" then shelfOf(kind, params.show) else {} do
				if item.id == picked then
					grid.scrollTo(i)
				end
			end
		end

		local function drawMe()
			me:ClearAllChildren()
			local worn = table.clone(Store.profile.equipped)
			if tab == "looks" and picked then
				worn[kind] = picked
			end
			drawPlate(me, worn)
			drawUnit(me, worn, tab == "looks" and kind == "VICTORY_POSE", tab ~= "looks")
			if tab == "looks" then
				drawCard(me, picked)
			end
		end

		local function pick(id: string)
			picked = id
			params.picked = id
			if kind == "FINISHER_SOUND" then
				CosmeticFx.finisher(id)
			end
			grid.refresh()
			drawMe()
		end

		local function showKind(id: string)
			kind = id
			picked = Store.profile.equipped[id]
			params.kind, params.picked = id, nil
			drawLooks()
			showPicked()
			drawMe()
		end

		function drawLooks()
			side:ClearAllChildren()
			local i = 0
			for _, entry in KINDS do
				if #shelfOf(entry.id) == 0 then
					continue -- nothing to get in this version of the game yet
				end
				i += 1
				Kit.button(side, {
					Name = "Kind_" .. entry.id,
					Position = UDim2.fromOffset((i - 1) * 97, 0),
					Size = UDim2.fromOffset(91, 44),
					text = entry.text,
					textSize = Theme.SMALL,
					tone = if entry.id == kind then "blue" else "quiet",
					onPress = function()
						if entry.id ~= kind then
							showKind(entry.id)
						end
					end,
				})
			end
			grid = Kit.grid(side, {
				Position = UDim2.fromOffset(-8, 52),
				Size = UDim2.fromOffset(RIGHT.w + 16, 476 - TOP - 60),
				cell = CELL,
				gap = 12,
				columns = 5,
				items = shelfOf(kind, params.show),
				render = function(parent, item)
					return shelfTile(parent, item, item.id == picked, function()
						pick(item.id)
					end)
				end,
			})
			if #shelfOf(kind, params.show) == 0 then
				Kit.empty(side, {
					icon = "CROWN",
					title = if params.show == "MINE" then "NONE YET" else "YOU HAVE THEM ALL",
					text = if params.show == "MINE"
						then "Quests, events, waves and raids give looks. TO GET shows how."
						else "Every single one. Wow!",
					Position = UDim2.fromOffset(0, 60),
					Size = UDim2.new(1, 0, 0, 260),
				})
			end
		end

		local showButton = Kit.cycle(root, {
			Name = "Show",
			Position = UDim2.fromOffset(RIGHT.x + RIGHT.w - 124, 8),
			Size = UDim2.fromOffset(124, 44),
			icon = "FILTER",
			options = SHOW,
			selected = params.show,
			onPick = function(id: string)
				params.show = id
				drawLooks()
			end,
		})

		local function drawSide()
			showButton.root.Visible = tab == "looks"
			if tab == "looks" then
				drawLooks()
			else
				side:ClearAllChildren()
				local draw = if tab == "owned" then Owned else Stats
				draw(side)
			end
		end

		Kit.tabs(root, {
			Position = UDim2.fromOffset(RIGHT.x, 8),
			tabWidth = 158,
			selected = tab,
			tabs = {
				{ id = "looks", text = "LOOKS", icon = "CROWN" },
				{ id = "stats", text = "STATS", icon = "STAR" },
				{ id = "owned", text = "OWNED", icon = "CHEST" },
			},
			onSelect = function(id: string)
				tab = id
				params.tab = id
				drawSide()
				showPicked()
				drawMe()
			end,
		})
		drawSide()
		ctx.scope:add(Store.on({ "equipped", "cosmetics", "session" }, function()
			if tab == "looks" then
				grid.set(shelfOf(kind, params.show), true)
			end
			drawMe()
		end))
		ctx.scope:add(Store.on({ "commerce", "session" }, function()
			if tab == "owned" then
				drawSide()
			end
		end))
		drawMe()
		return {
			root = root,
			onOpen = showPicked,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
