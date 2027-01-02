--!strict
-- The window for a guild's name, emblem and door: for a new one, and for the leader of
-- one that is there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../../App/Act")
local Kit = require("../../UI")
local Text = require("../../App/Text")

local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local Theme = Kit.Theme

local Design = {}

local TILE, GAP, COLUMNS = 64, 8, 6

-- `guild`: the one to change; nil for a new one.
function Design.open(guild: Protocol.GuildView?)
	local window = Kit.window({
		title = if guild then "GUILD SETTINGS" else "NEW GUILD",
		size = Vector2.new(560, if guild then 384 else 448),
	})
	local body = window.body
	local emblem = if guild then guild.emblem else Guilds.EMBLEMS[1].id
	local door = if guild then guild.door else "OPEN"
	local level = if guild then Guilds.level(guild.progress.total) else 1
	local y = 0
	local input: any = nil
	if not guild then
		input = Kit.textInput(body, {
			Name = "GuildName",
			placeholder = `Name: {Guilds.NAME_MIN} to {Guilds.NAME_MAX} letters or numbers`,
			limit = Guilds.NAME_MAX,
			Position = UDim2.fromOffset(0, 2),
			Size = UDim2.new(1, 0, 0, 50),
		})
		y = 64
	end
	local tiles = Kit.group(body, {
		Name = "Emblems",
		Position = UDim2.fromOffset(math.floor((window.size.X - COLUMNS * (TILE + GAP) + GAP) / 2), y),
		Size = UDim2.fromOffset(COLUMNS * (TILE + GAP) - GAP, 2 * (TILE + GAP)),
	})
	local function draw()
		tiles:ClearAllChildren()
		for i, def in Guilds.EMBLEMS do
			local locked = def.level > level
			local button = Kit.button(tiles, {
				Name = "Emblem_" .. def.id,
				Position = UDim2.fromOffset((i - 1) % COLUMNS * (TILE + GAP), (i - 1) // COLUMNS * (TILE + GAP)),
				Size = UDim2.fromOffset(TILE, TILE),
				tone = if def.id == emblem then "snow" else def.tone,
				enabled = not locked,
				onDenied = function()
					Kit.toast(`A guild of level {def.level} can wear this one.`, "info")
				end,
				onPress = function()
					emblem = def.id
					draw()
				end,
			})
			Kit.icon(button.face, if locked then "LOCK" else def.icon, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(40, 40),
			})
		end
	end
	draw()
	y += 2 * (TILE + GAP) + 4
	Kit.body(body, "Who can join?", {
		Name = "DoorLabel",
		Position = UDim2.fromOffset(4, y),
		Size = UDim2.fromOffset(180, 48),
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	Kit.cycle(body, {
		Name = "Door",
		Position = UDim2.new(1, -300, 0, y),
		Size = UDim2.fromOffset(300, 48),
		icon = "SWAP",
		options = { { id = "OPEN", text = "ANYBODY" }, { id = "ASK", text = "ONLY IF WE SAY YES" } },
		selected = door,
		onPick = function(id)
			door = id
		end,
	})
	local send = Kit.button(body, {
		Name = "Send",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(320, 60),
		kind = "primary",
		text = if guild then "SAVE" else `CREATE FOR {Text.number(Guilds.COST)}`,
		icon = if guild then "CHECK" else "GOLD",
		onPress = function(button)
			local result = if guild
				then Act.run(button, "Guild.edit", { emblem = emblem, door = door }, { good = "Saved!" })
				else Act.run(
					button,
					"Guild.create",
					{ name = input.text(), emblem = emblem, door = door },
					{ good = "Your guild is open. Bring your friends!" }
				)
			if result.ok and not window.closed then
				window.close()
			end
		end,
	})
	if guild then
		Kit.focus(send.root)
	end
	if not guild then
		Kit.body(body, "The name can't be changed later.", {
			Name = "Note",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -66),
			Size = UDim2.new(1, 0, 0, 20),
			TextSize = Theme.NOTE,
			TextColor3 = Theme.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
end

return Design
