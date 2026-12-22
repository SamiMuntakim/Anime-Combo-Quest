--!strict
-- Give something to someone in this server: pick who, see exactly who gets
-- what, then Roblox's prompt. The server decides who can be given what.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Buy = require("./Buy")
local Kit = require("../../UI")
local Prices = require("../../App/Prices")
local Shelf = require("./Shelf")
local Text = require("../../App/Text")

local Products = require(ReplicatedStorage.Shared.Data.Products)

local Theme = Kit.Theme

local Gift = {}

export type Person = { userId: number, name: string }

Gift.friend = nil :: Person? -- the shop was opened to find something for them

local function choose(window: any, button: Kit.Button, card: Shelf.Card, person: Person)
	local giftSkuId = card.giftSkuId :: string
	local price = Prices.all()[giftSkuId]
	if not price then
		Kit.toast("The price isn't here yet. Try again in a moment.", "bad")
		Prices.load({ giftSkuId })
		return
	end
	local sure = Kit.confirm({
		title = "GIVE THIS GIFT?",
		text = `For {person.name}, for {price} Robux. {Products.byId[giftSkuId].text}`,
		yes = "GIVE IT",
		icon = "GIFT",
	})
	if sure and Buy.gift(button, giftSkuId, person.userId, person.name) and not window.closed then
		window.close()
	end
end

function Gift.open(card: Shelf.Card)
	Prices.load({ card.giftSkuId :: string })
	local window = Kit.window({ title = "WHO IS IT FOR?", tone = "pink", size = Vector2.new(560, 440) })
	local spot = Kit.group(window.body, { Size = UDim2.fromScale(1, 1) })
	Kit.loading(spot, { text = "LOOKING AROUND" })

	local function draw()
		local result = Act.run(nil, "Gift.recipients", nil, { quiet = true })
		if window.closed then
			return
		end
		spot:ClearAllChildren()
		local people: { Person } = if result.ok then result.data else {}
		local friend = Gift.friend
		if friend then
			for i, person in people do
				if person.userId == friend.userId then
					table.insert(people, 1, table.remove(people, i) :: Person)
					break
				end
			end
		end
		if #people == 0 then
			Kit.empty(spot, {
				icon = "GIFT",
				title = if result.ok then "NOBODY TO GIVE IT TO" else "THAT DIDN'T WORK",
				text = if result.ok
					then "Your friend has to be in this server and taking gifts. Ask them to join you!"
					else Text.error(result.err),
				button = "LOOK AGAIN",
				onPress = draw,
			})
			return
		end
		-- Their version, not the buyer's: Roblox decides who may have gems.
		local swap = Products.byId[card.skuId].gemFree ~= nil
		local top = if swap then 54 else 34
		Kit.body(
			spot,
			if swap
				then `They get {card.name}. Some players can't have Gems from Robux. They get Gold, Training XP and Forge Ore instead.`
				else `They get {card.name}.`,
			{
				Name = "What",
				Size = UDim2.new(1, 0, 0, top - 8),
				TextColor3 = Theme.MUTED,
				fit = true,
			}
		)
		Kit.grid(spot, {
			Position = UDim2.fromOffset(0, top),
			Size = UDim2.fromOffset(window.size.X, window.size.Y - top),
			cell = Vector2.new(window.size.X - 16, 60),
			gap = 8,
			columns = 1,
			items = people,
			render = function(parent, person: Person)
				local row = Kit.panel(parent, {
					Name = "Person" .. person.userId,
					tone = if friend and person.userId == friend.userId then "pink" else "raised",
					Size = UDim2.fromOffset(window.size.X - 16, 60),
				})
				Kit.icon(row, "TEAM", { Position = UDim2.fromOffset(14, 14) })
				Kit.body(row, person.name, {
					Position = UDim2.fromOffset(58, 0),
					Size = UDim2.new(1, -230, 1, 0),
					TextSize = 20,
					TextYAlignment = Enum.TextYAlignment.Center,
					fit = true,
				})
				Kit.button(row, {
					Name = "Give",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(150, 46),
					text = "GIVE",
					icon = "GIFT",
					onPress = function(button)
						choose(window, button, card, person)
					end,
				})
				return row
			end,
		})
	end
	task.spawn(draw)
end

return Gift
