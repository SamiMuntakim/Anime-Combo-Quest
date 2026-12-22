--!strict
-- Rankings of the players in this server, from what the plaza knows of them.
-- By skill and progress only, never by Robux spent.

local Plaza = require("./Plaza")

local Protocol = require(game:GetService("ReplicatedStorage").Shared.Net.Protocol)

export type Row = { look: Protocol.PlazaLook, score: number }

local Ranks = {}

type Board = { title: string, icon: string, score: (Protocol.PlazaLook) -> number }
Ranks.BOARDS = {
	waves = {
		title = "BEST WAVE",
		icon = "WAVES",
		score = function(look)
			return look.best
		end,
	},
	stars = {
		title = "STORY STARS",
		icon = "STAR",
		score = function(look)
			return look.stars
		end,
	},
} :: { [string]: Board }

-- Best first. Players without a score are left out.
function Ranks.here(board: string): { Row }
	local score = Ranks.BOARDS[board].score
	local rows: { Row } = {}
	local function add(look: Protocol.PlazaLook)
		if score(look) > 0 then
			table.insert(rows, { look = look, score = score(look) })
		end
	end
	add(Plaza.me.look)
	for _, person in Plaza.people do
		add(person.look)
	end
	table.sort(rows, function(a: Row, b: Row)
		return if a.score == b.score then a.look.userId < b.look.userId else a.score > b.score
	end)
	return rows
end

return Ranks
