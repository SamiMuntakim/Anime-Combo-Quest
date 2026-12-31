--!strict
-- Everything about a banner's chances, straight from the function the server
-- rolls with: the usual odds, the odds of this player's next pull, what an
-- extra copy gives, and the rules in short sentences.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("../../UI")
local Store = require("../../App/Store")
local Text = require("../../App/Text")

local Banners = require(ReplicatedStorage.Shared.Data.Banners)
local Economy = require(ReplicatedStorage.Shared.Data.Economy)
local Summon = require(ReplicatedStorage.Shared.Meta.Domains.Summon)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local Details = {}

local BEST_FIRST = { "MYTHIC", "LEGENDARY", "EPIC", "RARE" }

local function title(rarity: string): string
	return string.sub(rarity, 1, 1) .. string.lower(string.sub(rarity, 2))
end
Details.rarityName = title

-- Chances to the hundredth: rounding more would make them stop adding up.
function Details.chance(percent: number): string
	return (string.gsub(string.gsub(string.format("%.2f", percent), "0+$", ""), "%.$", "")) .. "%"
end

-- "Legendary or better" ("Mythic" has nothing better).
function Details.promise(rarity: string): string
	return if rarity == "MYTHIC" then "Mythic" else `{title(rarity)} or better`
end

local function rules(banner: Banners.Banner): { string }
	local paid = banner.currency == "PAID_GEMS"
	local out = if paid
		then {
			`{Text.number(banner.pullCost * 10)} Paid Gems give 10 units at once. There are no Rares in here.`,
			"Paid Gems are sold for Robux. You can't earn them, and they only work here.",
		}
		else {
			`One pull costs {banner.pullCost} Gems. Ten pulls cost {Text.number(banner.pullCost * 10)}, with the same odds.`,
			"You earn Gems by playing.",
		}
	local promises = {}
	for _, promise in Summon.guarantees(banner, { epic = 0, legendary = 0, mythic = 0 }) do
		table.insert(promises, `{Details.promise(promise.rarity)} within {promise.within} pulls`)
	end
	table.insert(out, `You always get {table.concat(promises, ", ")}.`)
	table.insert(
		out,
		"Getting one starts that count again. Ten pulls count one by one, so the odds can change on the way."
	)
	if banner.featured then
		local unit = Units.byId[banner.featured]
		table.insert(out, `{unit.name} takes half of the {title(unit.rarity)} chance.`)
	end
	if paid then
		table.insert(out, "These counts are only for this summon. Other summons don't move them.")
	elseif Store.flag("FEATURED_BANNER") then
		table.insert(out, "All summons with Gems share the same counts, and they carry over.")
	end
	table.insert(
		out,
		`Extra copies go in your bag. Use one on its unit for +1, up to +{Economy.GRADE_MAX}. Each + gives {Economy.GRADE_STATS * 100}% more HP, ATK and DEF.`
	)
	table.insert(
		out,
		`Rare and Epic copies you have no more use for become Gold. You always keep Legendary and Mythic ones.`
	)
	table.insert(
		out,
		if banner.points > 0
			then `Every pull gives {banner.points} Summon Point. Trade points for the unit you want.`
			else "This summon gives no Summon Points."
	)
	return out
end

local USUAL, NEXT = 268, 352 -- right edges of the two number columns

local function number(parent: Instance, share: number, right: number, bright: boolean, size: number)
	Kit.heading(parent, Details.chance(share), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(right, 0),
		Size = UDim2.new(0, 74, 1, 0),
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = if bright then Theme.GOLD else Theme.TEXT,
	})
end

function Details.open(banner: Banners.Banner)
	local usual = Summon.odds(banner)
	local now = Summon.odds(banner, Summon.pity(Store.profile, banner))
	local window = Kit.window({ title = "ODDS AND RULES", tone = "pink", size = Vector2.new(800, 480) })
	local body = window.body

	-- Left: every rarity and every unit.
	local head = Kit.group(body, { Name = "Head", Size = UDim2.fromOffset(384, 40) })
	for _, column in { { "USUAL", USUAL }, { "YOUR NEXT", NEXT } } :: { { any } } do
		Kit.heading(head, column[1], {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(column[2], 14),
			Size = UDim2.fromOffset(96, 20),
			TextSize = Theme.NOTE,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if column[2] == NEXT then Theme.GOLD else Theme.MUTED,
			fit = true,
		})
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = "Odds"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 40)
	list.ScrollBarImageColor3 = Theme.tone("quiet").shine
	list.ScrollBarThickness = 8
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Size = UDim2.fromOffset(384, window.size.Y - 40)
	list.Parent = body
	local y = 0
	for _, rarity in BEST_FIRST do
		if (usual.rarity :: any)[rarity] <= 0 then
			continue
		end
		local row = Kit.panel(list, {
			Name = rarity,
			tone = rarity,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(368, 34),
		})
		Kit.heading(row, rarity, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(0, 170, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = Theme.SMALL,
		})
		number(row, (usual.rarity :: any)[rarity], USUAL, false, Theme.SMALL)
		number(row, (now.rarity :: any)[rarity], NEXT, true, Theme.SMALL)
		y += 38
		for i, entry in usual.units do
			if entry.rarity ~= rarity then
				continue
			end
			local line = Kit.group(list, {
				Name = entry.unitId,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.fromOffset(368, 40),
			})
			Kit.portrait(line, entry.unitId, {
				Position = UDim2.fromOffset(12, 0),
				Size = UDim2.fromOffset(38, 38),
			})
			Kit.body(line, Units.byId[entry.unitId].name, {
				Position = UDim2.fromOffset(58, 0),
				Size = UDim2.new(0, 144, 1, 0),
				TextSize = Theme.NOTE,
				TextYAlignment = Enum.TextYAlignment.Center,
				fit = true,
			})
			number(line, entry.chance, USUAL, false, Theme.SMALL)
			number(line, now.units[i].chance, NEXT, true, Theme.SMALL)
			y += 42
		end
		y += 6
	end
	list.CanvasSize = UDim2.fromOffset(0, y)

	-- Right: the rules.
	local panel = Kit.panel(body, {
		Name = "Rules",
		tone = "raised",
		title = "HOW IT WORKS",
		Position = UDim2.fromOffset(400, 4),
		Size = UDim2.fromOffset(window.size.X - 400, window.size.Y - 4),
	})
	local stack = Kit.stack(panel, {
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 1, -54),
		gap = 12,
	})
	for i, rule in rules(banner) do
		local row = Kit.group(stack, {
			LayoutOrder = i,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
		})
		local mark = Kit.group(row, { Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(6, 6) })
		mark.BackgroundTransparency = 0
		mark.BackgroundColor3 = Theme.GOLD
		Kit.body(row, rule, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -16, 0, 0),
			TextSize = Theme.NOTE,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
end

return Details
