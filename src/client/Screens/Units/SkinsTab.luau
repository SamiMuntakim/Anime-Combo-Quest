--!strict
-- Looks for one unit. Tapping one tries it on the figure; owned ones can be
-- worn, the others say where they come from.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Parts = require("./Parts")
local ShopLink = require("../../App/ShopLink")
local Store = require("../../App/Store")

local Cosmetics = require(ReplicatedStorage.Shared.Data.Cosmetics)
local Loadout = require(ReplicatedStorage.Shared.Meta.Domains.Loadout)
local Ownership = require(ReplicatedStorage.Shared.Meta.Ownership)
local Products = require(ReplicatedStorage.Shared.Data.Products)
local Units = require(ReplicatedStorage.Shared.Data.Units)

local Theme = Kit.Theme

local SkinsTab = {}

-- "" is the unit's own look; then skins they own or can get now.
function SkinsTab.list(unitId: string): { string }
	local p, ctx = Store.profile, Store.ctx()
	local out = { "" }
	for _, id in Cosmetics.order do
		if
			Cosmetics.byId[id].unitId == unitId and (Ownership.has(p, ctx.passes, id) or Loadout.obtainable(ctx, id))
		then
			table.insert(out, id)
		end
	end
	return out
end

-- What sells this look to this player now: on its own if it can, else a product
-- that includes it.
local function seller(cosmeticId: string): string?
	local single = Products.byCosmetic[cosmeticId]
	if single and ShopLink.can(single.skuId) then
		return single.skuId
	end
	for _, skuId in Products.order do
		local grants = Products.byId[skuId].grants.cosmetics
		if grants and table.find(grants, cosmeticId) and ShopLink.can(skuId) then
			return skuId
		end
	end
	return nil
end

-- `trying` is the look being tried on; nil starts with the one it wears.
function SkinsTab.draw(view: Parts.View, trying: string?)
	local area, unitId, p = view.area, view.unitId, Store.profile
	area:ClearAllChildren()
	local worn = p.roster[unitId].skin or ""
	local chosen = trying or worn
	view.try(if chosen ~= "" then chosen else nil)
	local scroll = Kit.grid(area, {
		Name = "Skins",
		Size = UDim2.new(1, 0, 0, 218),
		cell = Kit.TILE_SIZE,
		gap = 10,
		columns = 3,
		items = SkinsTab.list(unitId),
		render = function(parent: Instance, id: string): GuiObject
			local function choose()
				SkinsTab.draw(view, id)
			end
			if id == "" then
				local tile = Kit.button(parent, {
					Name = "Skin_own",
					Size = UDim2.fromOffset(Kit.TILE_SIZE.X, Kit.TILE_SIZE.Y),
					kind = if chosen == "" then "primary" else "quiet",
					onPress = choose,
				})
				Kit.portrait(tile.face, unitId, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 2),
					Size = UDim2.fromOffset(58, 58),
				})
				Kit.heading(tile.face, "Own", {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -2),
					Size = UDim2.new(1, -8, 0, 18),
					TextSize = Theme.SMALL,
				})
				return tile.root
			end
			local owned = Ownership.has(p, Store.session.passes, id)
			local root = Kit.cosmeticTile(parent, {
				Name = "Skin_" .. id,
				cosmeticId = id,
				selected = chosen == id,
				onPress = choose,
			}).root
			if not owned then
				Kit.icon(root, "LOCK", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -4, 0, 4),
					Size = UDim2.fromOffset(26, 26),
					ZIndex = 4,
				})
			end
			if worn == id then
				Kit.icon(root, "CHECK", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -4, 0, 4),
					Size = UDim2.fromOffset(26, 26),
					ZIndex = 4,
				})
			end
			return root
		end,
	})
	scroll.root.Name = "Skins"

	local def = Cosmetics.byId[chosen]
	local owned = chosen == "" or Ownership.has(p, Store.session.passes, chosen)
	local card = Kit.panel(area, {
		Name = "About",
		Position = UDim2.fromOffset(0, 224),
		Size = UDim2.new(1, 0, 0, 88),
	})
	Kit.body(card, if def then def.name else `{Units.byId[unitId].name}'s own look`, {
		Name = "SkinName",
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 24),
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	Kit.body(card, if def then def.text else "The look it came with.", {
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -28, 0, if owned then 50 else 30),
		TextSize = Theme.NOTE,
		TextYAlignment = Enum.TextYAlignment.Top,
		fit = true,
	})
	if not owned then
		Kit.body(card, `From: {def.source}`, {
			Name = "Source",
			Position = UDim2.fromOffset(14, 60),
			Size = UDim2.new(1, -28, 0, 22),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			fit = true,
		})
	end

	local skuId = if def and not owned then seller(chosen) else nil
	local props: { [string]: any } = {
		Name = "Wear",
		Position = UDim2.fromOffset(0, 322),
		Size = UDim2.new(1, 0, 0, 72),
		textSize = Theme.LABEL,
	}
	if owned and chosen == worn then
		props.text, props.icon, props.kind, props.enabled = "WEARING IT", "CHECK", "quiet", false
	elseif owned then
		props.text, props.kind = "WEAR THIS", "primary"
		props.onPress = function(button)
			local args = { unitId = unitId, cosmeticId = if chosen ~= "" then chosen else nil }
			if Act.run(button, "Loadout.equipSkin", args).ok then
				view.cheer()
			end
		end
	elseif skuId then
		props.text, props.icon, props.kind = "SEE IN SHOP", "SHOP", "secondary"
		props.onPress = function()
			ShopLink.open(skuId, "units")
		end
	else
		props.text, props.icon, props.kind, props.enabled = "NOT YOURS YET", "LOCK", "quiet", false
	end
	Kit.button(area, props)
end

return SkinsTab
