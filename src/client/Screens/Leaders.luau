--!strict
-- The leaderboards: who has come furthest, in this server or in the whole
-- game. Always by waves and stars, never by Robux spent.
-- Params: board ("waves" or "stars"), everyone.

local Kit = require("../UI")
local Net = require("../App/Net")
local Plaza = require("../App/Plaza")
local Ranks = require("../App/Ranks")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")

local Theme = Kit.Theme

local LIST = { x = 236, y = 8, w = 700, h = 408 }
local ROW = Vector2.new(LIST.w - 16, 60)
local MEDAL_TEXT = { Theme.GOLD, Color3.fromRGB(222, 230, 246), Color3.fromRGB(240, 164, 110) }

type Row = { userId: number, name: string, score: number, unit: string?, skin: string?, vip: boolean? }

local function here(board: string): { Row }
	local rows: { Row } = {}
	for i, row in Ranks.here(board) do
		local look = row.look
		rows[i] = {
			userId = look.userId,
			name = look.name,
			score = row.score,
			unit = look.unit,
			skin = look.skin,
			vip = look.vip,
		}
	end
	return rows
end

local function drawRow(parent: Instance, row: Row, place: number, icon: string): GuiObject
	local mine = row.userId == Plaza.me.look.userId
	local line = Kit.panel(parent, {
		Name = "Place" .. place,
		tone = if mine then "violet" else "raised",
		edge = if place <= 3 then MEDAL_TEXT[place] else nil,
		Size = UDim2.fromOffset(ROW.X, ROW.Y),
	})
	Kit.heading(line, tostring(place), {
		Name = "Place",
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(0, 52, 1, 0),
		TextSize = if place <= 3 then Theme.HEADING else Theme.LABEL,
		TextColor3 = MEDAL_TEXT[place] or Theme.MUTED,
		fit = true,
	})
	local x = 68
	if row.unit then
		Kit.portrait(line, row.unit, {
			Position = UDim2.fromOffset(x, 4),
			Size = UDim2.fromOffset(52, 52),
		}, Kit.skin(row.skin))
		x += 62
	end
	if row.vip then
		Kit.icon(line, "CROWN", { Name = "Vip", Position = UDim2.fromOffset(x, 14) })
		x += 38
	end
	Kit.body(line, if mine then `{row.name} (you)` else row.name, {
		Name = "PlayerName",
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(1, -x - 170, 1, 0),
		TextSize = 20,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	Kit.icon(line, icon, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -124, 0.5, 0),
	})
	Kit.heading(line, Text.number(row.score), {
		Name = "Score",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 0),
		Size = UDim2.new(0, 100, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Theme.GOLD,
		fit = true,
	})
	return line
end

return {
	title = "BEST PLAYERS",
	tone = "gold",
	backdrop = "CROWN",
	wallet = {},
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Leaders", Size = UDim2.fromScale(1, 1) })
		local params = ctx.params
		if not Ranks.BOARDS[params.board] then
			params.board = "waves"
		end
		local side = Kit.group(root, { Name = "Boards", Size = UDim2.fromOffset(LIST.x, ctx.size.Y) })
		local spot = Kit.group(root, {
			Name = "List",
			Position = UDim2.fromOffset(LIST.x, LIST.y + 48),
			Size = UDim2.fromOffset(LIST.w, LIST.h),
		})
		local drawn = 0 -- goes up with every draw, so a late answer is dropped

		local function show(rows: { Row }, failed: boolean?)
			spot:ClearAllChildren()
			if #rows == 0 then
				Kit.empty(spot, {
					icon = Ranks.BOARDS[params.board].icon,
					title = if failed then "THAT DIDN'T WORK" else "NOBODY HERE YET",
					text = if failed
						then "We couldn't get the list. Try again in a moment."
						else "Play a little and be the first!",
				})
				return
			end
			Kit.grid(spot, {
				Size = UDim2.fromScale(1, 1),
				cell = ROW,
				gap = 6,
				columns = 1,
				items = rows,
				render = function(parent, row: Row, place: number)
					return drawRow(parent, row, place, Ranks.BOARDS[params.board].icon)
				end,
			})
		end

		local function draw()
			drawn += 1
			local mine = drawn
			if not params.everyone then
				show(here(params.board))
				return
			end
			spot:ClearAllChildren()
			Kit.loading(spot, { text = "GETTING THE LIST" })
			task.spawn(function()
				local result = Net.request("Leaders.top", { board = params.board })
				if drawn == mine and not ctx.scope.closed then
					show(if result.ok then result.data.rows else {}, not result.ok)
				end
			end)
		end

		local drawSide: () -> ()
		function drawSide()
			side:ClearAllChildren()
			for i, id in { "waves", "stars" } do
				local board = Ranks.BOARDS[id]
				Kit.button(side, {
					Name = "Board_" .. id,
					Position = UDim2.fromOffset(20, 56 + (i - 1) * 68),
					Size = UDim2.fromOffset(200, 60),
					text = board.title,
					textSize = Theme.SMALL,
					icon = board.icon,
					kind = if id == params.board then "primary" else "quiet",
					onPress = function()
						if params.board ~= id then
							params.board = id
							drawSide()
							draw()
						end
					end,
				})
			end
			local score = Ranks.BOARDS[params.board].score(Plaza.me.look)
			local yours = Kit.panel(side, {
				Name = "Yours",
				Position = UDim2.fromOffset(20, 210),
				Size = UDim2.fromOffset(200, 96),
			})
			Kit.body(yours, "Your score", {
				Position = UDim2.fromOffset(8, 10),
				Size = UDim2.new(1, -16, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = Theme.MUTED,
			})
			Kit.heading(yours, Text.number(score), {
				Position = UDim2.fromOffset(8, 38),
				Size = UDim2.new(1, -16, 0, 44),
				TextSize = Theme.TITLE,
				TextColor3 = Theme.GOLD,
				fit = true,
				outline = 3,
			})
		end

		Kit.tabs(root, {
			Name = "Who",
			Position = UDim2.fromOffset(LIST.x, 0),
			tabs = {
				{ id = "here", text = "THIS SERVER", icon = "TEAM" },
				{ id = "everyone", text = "EVERYONE", icon = "CROWN" },
			},
			tabWidth = 230,
			selected = if params.everyone then "everyone" else "here",
			onSelect = function(id)
				params.everyone = id == "everyone"
				draw()
			end,
		})
		ctx.scope:add(Store.watch({ "waves", "story" }, drawSide))
		draw()
		return {
			root = root,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
