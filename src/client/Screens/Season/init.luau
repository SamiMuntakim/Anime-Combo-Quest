--!strict
-- The season: ten tiers with a free and a premium reward each. Tap any look to
-- see it worn, up where the season's best one stands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local CosmeticView = require("../UI/CosmeticView")
local Header = require("../App/Header")
local Kit = require("../UI")
local Lead = require("../App/Lead")
local Premium = require("@self/Premium")
local Router = require("../App/Router")
local Scenes = require("../UI/Scenes")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Season = require(ReplicatedStorage.Shared.Meta.Domains.Season)

local Theme = Kit.Theme

local TRACK = { x = 24, y = 298, w = 912, h = 234 }
local LABELS = 66 -- the words in front of the two rows
local CELL = Vector2.new(82, 92)
local PITCH = 84

type Pick = { cosmeticId: string, tier: number, paid: boolean }

-- What else the same tier gives, by name.
local function alsoIn(view: Season.View, pick: Pick): string
	local tier = view.tiers[pick.tier]
	local names = {}
	for _, entry in Kit.rewardEntries(if pick.paid then tier.paid.reward else tier.free.reward) do
		if entry.id ~= pick.cosmeticId then
			table.insert(names, entry.name)
		end
	end
	return if #names > 0 then ` Comes with {table.concat(names, " and ")}.` else ""
end

-- The season's showpiece: the last skin on the premium track.
local function headliner(view: Season.View): Pick?
	local found: Pick? = nil
	for _, tier in view.tiers do
		for _, id in tier.paid.reward.cosmetics or {} do
			if Cosmetics.byId[id].kind == "SKIN" then
				found = { cosmeticId = id, tier = tier.tier, paid = true }
			end
		end
	end
	return found
end

local function drawProgress(parent: Frame, view: Season.View, tone: string)
	local card = Kit.panel(parent, {
		Name = "Progress",
		Position = UDim2.fromOffset(24, 76),
		Size = UDim2.fromOffset(420, 212),
	})
	local badge = Kit.panel(card, {
		Name = "Badge",
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(76, 76),
		tone = tone,
	})
	Kit.heading(badge, "TIER", {
		Position = UDim2.fromOffset(0, 9),
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = Theme.SMALL,
	})
	Kit.heading(badge, tostring(view.tier), {
		Name = "Tier",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 0, 48),
		TextSize = Theme.TITLE,
		outline = 3,
		fit = true,
	})
	local full = view.tier >= #view.tiers
	Kit.heading(card, if full then "EVERY TIER REACHED!" else `NEXT: TIER {view.tier + 1}`, {
		Name = "Next",
		Position = UDim2.fromOffset(108, 16),
		Size = UDim2.new(1, -124, 0, 24),
		TextColor3 = Theme.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.bar(card, {
		Name = "Xp",
		Position = UDim2.fromOffset(106, 46),
		Size = UDim2.fromOffset(300, 28),
		value = view.tierXp,
		max = view.tierXpNeeded,
		text = if full then "DONE" else `{Text.number(view.tierXp)} / {Text.number(view.tierXpNeeded)} XP`,
	})
	Kit.countdown(card, {
		Name = "Ends",
		Position = UDim2.fromOffset(108, 76),
		Size = UDim2.new(1, -124, 0, 18),
		TextColor3 = Theme.MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
		endsAt = view.endsAt,
		now = Store.now,
		prefix = "Season runs for ",
		doneText = "This season is over",
		fit = true,
	})
	Kit.icon(card, "SEASON", { Position = UDim2.fromOffset(18, 104) })
	Kit.body(card, `{view.focusText} pay extra Season XP. Anything you forget to collect goes to your inbox.`, {
		Name = "How",
		Position = UDim2.fromOffset(60, 98),
		Size = UDim2.new(1, -76, 0, 44),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local waiting = false
	for _, tier in view.tiers do
		waiting = waiting or tier.free.ready or tier.paid.ready
	end
	if waiting then
		Kit.button(card, {
			Name = "ClaimAll",
			Position = UDim2.fromOffset(14, 148),
			Size = UDim2.fromOffset(244, 52),
			text = "CLAIM ALL",
			icon = "GIFT",
			kind = "primary",
			onPress = function(button)
				Act.claim(button, "Season.claimAll")
			end,
		})
	end
	if Screens.canOpen("Quests") then
		Kit.button(card, {
			Name = "ToQuests",
			Position = UDim2.fromOffset(if waiting then 266 else 14, 148),
			Size = UDim2.fromOffset(if waiting then 140 else 392, 52),
			text = "QUESTS",
			icon = if waiting then nil else "QUESTS",
			kind = if waiting then "quiet" else "primary",
			onPress = function()
				Router.open("Quests")
			end,
		})
	end
end

local function drawShow(parent: Frame, view: Season.View, pick: Pick)
	local def = Cosmetics.byId[pick.cosmeticId]
	local unitId, skin = Lead.get()
	CosmeticView.new(parent, {
		cosmeticId = pick.cosmeticId,
		unitId = unitId,
		skin = skin,
		Position = UDim2.fromOffset(450, 74),
		Size = UDim2.fromOffset(236, 230),
		ZIndex = 1,
	})
	local card = Kit.panel(parent, {
		Name = "About",
		Position = UDim2.fromOffset(692, 76),
		Size = UDim2.fromOffset(244, 212),
		edge = if pick.paid then Theme.GOLD else nil,
	})
	Kit.heading(card, `TIER {pick.tier} {if pick.paid then "PREMIUM" else "FREE"}`, {
		Name = "Where",
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.new(1, -28, 0, 18),
		TextSize = Theme.SMALL,
		TextColor3 = if pick.paid then Theme.GOLD else Theme.GOOD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Kit.heading(card, def.name, {
		Name = "LookName",
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		fit = true,
	})
	Kit.body(card, def.text .. alsoIn(view, pick), {
		Name = "LookText",
		Position = UDim2.fromOffset(14, 64),
		Size = UDim2.new(1, -28, 0, 78),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	if view.premium then
		Kit.icon(card, "CROWN", { Position = UDim2.new(0, 14, 1, -54) })
		Kit.heading(card, "PREMIUM ON", {
			Name = "PremiumOn",
			Position = UDim2.new(0, 52, 1, -54),
			Size = UDim2.new(1, -64, 0, 32),
			TextColor3 = Theme.GOOD,
			TextXAlignment = Enum.TextXAlignment.Left,
			fit = true,
		})
	elseif Premium.product(view.id) then
		Kit.button(card, {
			Name = "SeePremium",
			Position = UDim2.new(0, 10, 1, -62),
			Size = UDim2.new(1, -20, 0, 52),
			text = "PREMIUM",
			icon = "CROWN",
			tone = "violet",
			onPress = function()
				Premium.open(view)
			end,
		})
	end
end

local function drawTile(
	track: Frame,
	slot: Season.SlotView,
	tier: Season.TierView,
	paid: boolean,
	view: Season.View,
	picked: string?,
	onPick: (Pick) -> ()
)
	local entries = Kit.rewardEntries(slot.reward)
	local first = entries[1]
	local locked = paid and not view.premium
	local tile: any
	tile = Kit.rewardTile(track, {
		entry = first,
		locked = if first.kind == "cosmetic" then locked else nil, -- it makes room for the lock
		Name = `{if paid then "Paid" else "Free"}{tier.tier}`,
		done = slot.claimed or nil,
		dim = slot.claimed or nil,
		ready = slot.ready,
		Position = UDim2.fromOffset(LABELS + (tier.tier - 1) * PITCH, if paid then 138 else 40),
		Size = UDim2.fromOffset(CELL.X, CELL.Y),
		onPress = function()
			if slot.ready then
				task.spawn(function()
					Act.claim(nil, "Season.claim", { tier = tier.tier, track = if paid then "PAID" else "FREE" })
				end)
			elseif first.kind == "cosmetic" then
				onPick({ cosmeticId = first.id, tier = tier.tier, paid = paid })
			else
				Kit.tip(tile.root, first.name, `{Text.number(first.amount)} at tier {tier.tier}.`)
			end
		end,
	})
	if slot.ready or first.id == picked then
		tile.setSelected(true)
	end
	if #entries > 1 then
		Kit.pill(tile.root, {
			text = `+{#entries - 1}`,
			tone = "gold",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -2, 0, 2),
			ZIndex = 6,
		})
	end
	if locked and first.kind ~= "cosmetic" then
		Kit.icon(tile.root, "LOCK", {
			Name = "Locked",
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(24, 24),
			ZIndex = 6,
		})
	end
end

local function drawTrack(parent: Frame, view: Season.View, picked: string?, onPick: (Pick) -> ())
	local track = Kit.panel(parent, {
		Name = "Track",
		Position = UDim2.fromOffset(TRACK.x, TRACK.y),
		Size = UDim2.fromOffset(TRACK.w, TRACK.h),
	})
	for row, look in
		{
			{ text = "Free", icon = "GIFT", y = 40, color = Theme.GOOD },
			{ text = "Premium", icon = "CROWN", y = 138, color = Theme.GOLD },
		}
	do
		Kit.icon(track, look.icon, { Position = UDim2.fromOffset(17, look.y + 16) })
		Kit.body(track, look.text, {
			Name = "Row" .. row,
			Position = UDim2.fromOffset(4, look.y + 52),
			Size = UDim2.fromOffset(60, 20),
			TextSize = 15,
			TextColor3 = look.color,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = false,
		})
	end
	-- One long line through all ten tiers, filled as far as the player is.
	local along = (view.tier + (if view.tier < #view.tiers then view.tierXp / view.tierXpNeeded else 0)) / #view.tiers
	Kit.bar(track, {
		Name = "Line",
		Position = UDim2.fromOffset(LABELS, 14),
		Size = UDim2.fromOffset(PITCH * #view.tiers - 2, 16),
		value = along,
		max = 1,
		text = "",
	})
	for _, tier in view.tiers do
		local mark = Kit.panel(track, {
			Name = "Tier" .. tier.tier,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(LABELS + tier.tier * PITCH - 2, 6),
			Size = UDim2.fromOffset(36, 32),
			tone = if tier.reached then "gold" else "raised",
			ZIndex = 3,
		})
		Kit.heading(mark, tostring(tier.tier), {
			Size = UDim2.fromScale(1, 1),
			TextSize = Theme.SMALL,
			TextColor3 = if tier.reached then Theme.TEXT else Theme.MUTED,
		})
		drawTile(track, tier.free, tier, false, view, picked, onPick)
		drawTile(track, tier.paid, tier, true, view, picked, onPick)
	end
end

return {
	title = "SEASON",
	tone = "violet",
	backdrop = "CROWN",
	header = false, -- it wears the season's own name
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Season", Size = UDim2.fromScale(1, 1) })
		local built: Screens.Built = {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
		local first = Season.view(Store.profile, Store.ctx())
		if not first then
			Header.new(root, { title = "SEASON", tone = "violet", wallet = {} }, ctx.scope, Router.back)
			Kit.empty(root, {
				icon = "SEASON",
				title = "NO SEASON RIGHT NOW",
				text = "The next season is on its way. Quests still pay their other rewards!",
				button = "HOME",
				onPress = Router.home,
			})
			return built
		end

		local tone = Scenes.tone(first.tint)
		Scenes.new(root, first.id, first.tint, UDim2.fromScale(0.5, 0.5))
		Header.new(root, { title = first.name, tone = tone, wallet = {} }, ctx.scope, Router.back)
		local blurb = Kit.panel(root, {
			Name = "Blurb",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -24, 0, 12),
			Size = UDim2.fromOffset(420, 40),
			ZIndex = 4,
		})
		Kit.body(blurb, first.blurb, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -24, 1, 0),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			fit = true,
		})
		local show = Kit.group(root, { Name = "Show", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		local body = Kit.group(root, { Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = 3 })

		local shown: string? = nil
		local pick = headliner(first)
		local draw: () -> ()
		function draw()
			local view = Season.view(Store.profile, Store.ctx())
			if not view or view.id ~= first.id then
				Router.home() -- it ended, and what was left is in the inbox
				return
			end
			body:ClearAllChildren()
			drawProgress(body, view, tone)
			drawTrack(body, view, if pick then pick.cosmeticId else nil, function(to)
				pick = to
				draw()
			end)
			-- The unit up there keeps moving unless something about it changed.
			local key = if pick then `{pick.cosmeticId}:{view.premium}` else nil
			if key ~= shown and pick then
				shown = key
				show:ClearAllChildren()
				drawShow(show, view, pick)
			end
		end
		ctx.scope:add(Store.watch({ "season", "cosmetics", "session" }, draw))
		return built
	end,
} :: Screens.Screen
