--!strict
-- What a chain came to, for a moment in place of the hit counter: how many hits, and under it
-- the damage of the whole chain counting up. An enemy's chain is one small red line. It goes by
-- itself while the battle goes on, so nobody waits for it.

local Clock = require("./Clock")
local Lettering = require("./Lettering")
local Theme = require("./Theme")

local SECONDS, FADE = 1.2, 0.25 -- on screen, the last part of it fading
local PUNCH, COUNT_UP = 0.14, 0.25
local NUMBER, WORDS = 45, 30 -- sizes the counter has loaded already
local GAP = 10
local TOP = 120 -- of the hits, from the top of the HUD: right under speed and AUTO
local HEIGHT, DAMAGE_Y = 76, 48

local ChainEnd = {}
ChainEnd.__index = ChainEnd

ChainEnd.FLOOR = TOP + HEIGHT -- its lowest edge, for words that keep clear of it

export type ChainEnd = typeof(setmetatable(
	{} :: {
		clock: Clock.Clock,
		root: Frame,
		scale: UIScale,
		number: TextLabel,
		words: TextLabel,
		damage: TextLabel,
		half: number, -- half its width
		shows: number, -- so far; a new one takes over from the last
	},
	ChainEnd
))

function ChainEnd.new(clock: Clock.Clock, parent: Frame): ChainEnd
	local root = Theme.frame(parent, {
		Name = "ChainEnd",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(400, HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function label(name: string, size: number, y: number, height: number): TextLabel
		return Theme.label(root, {
			Name = name,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, height),
			Text = "",
			TextSize = size,
			TextYAlignment = Enum.TextYAlignment.Bottom,
		})
	end
	local number = label("Hits", NUMBER, 0, 44)
	number.TextXAlignment = Enum.TextXAlignment.Left
	local words = label("Words", WORDS, 0, 44)
	words.TextXAlignment, words.Text = Enum.TextXAlignment.Left, "HIT CHAIN!"
	return setmetatable({
		clock = clock,
		root = root,
		scale = scale,
		number = number,
		words = words,
		damage = label("Damage", WORDS, DAMAGE_Y, 28),
		half = 0,
		shows = 0,
	}, ChainEnd)
end

-- `x` is its middle, `top` the top of the HUD.
function ChainEnd.place(self: ChainEnd, x: number, top: number)
	self.root.Position = UDim2.fromOffset(x, top + TOP + HEIGHT / 2)
end

function ChainEnd.hide(self: ChainEnd)
	self.shows += 1
	self.root.Visible = false
end

-- `damage`: nil if it was told already. `calm`: reduced motion, so it doesn't jump at you.
function ChainEnd.show(self: ChainEnd, hits: number, damage: number?, enemy: boolean, calm: boolean)
	self.shows += 1
	local mine = self.shows
	local count = tostring(hits)
	local color = if enemy then Theme.HP_ENEMY else Theme.GOLD
	local size = if enemy then WORDS else NUMBER
	self.number.TextSize, self.number.Text = size, count
	local wide = Lettering.measure(count, size)
	local all = wide + GAP + Lettering.measure(self.words.Text, WORDS)
	local left = math.floor((self.root.Size.X.Offset - all) / 2)
	self.number.Position = UDim2.fromOffset(left, 0)
	self.words.Position = UDim2.fromOffset(left + wide + GAP, 0)
	self.half = all / 2
	local total = if enemy then nil else damage
	self.damage.Visible = total ~= nil
	if total then
		self.half = math.max(self.half, Lettering.measure(`{total} DAMAGE`, WORDS) / 2)
	end
	self.number.TextColor3, self.words.TextColor3 = color, color
	self.root.Visible = true

	local jump = if enemy or calm then 0 else math.min(0.3 + hits * 0.02, 0.6)
	self.clock:animate(PUNCH, "outQuad", function(a)
		if mine == self.shows then
			self.scale.Scale = 1 + jump * (1 - a)
		end
	end)
	if total then
		self.clock:animate(COUNT_UP, "outQuad", function(a)
			if mine == self.shows then
				self.damage.Text = `{math.floor(total * a + 0.5)} DAMAGE`
			end
		end)
	end
	self.clock:animate(SECONDS, "linear", function(a)
		if mine ~= self.shows then
			return
		end
		local faded = math.max(0, (a * SECONDS - SECONDS + FADE) / FADE)
		for _, label in { self.number, self.words, self.damage } do
			label.TextTransparency = faded
		end
		if a >= 1 then
			self:hide()
		end
	end)
end

-- The damage a side did from the move that began the chain up to event `last`, or nil if the
-- team combo has shown its own total since.
function ChainEnd.damageOf(events: { { [string]: any } }, last: number): number?
	local first = last
	while first > 1 and events[first].type ~= "ACTION_CAST" do
		if events[first].type == "TEAM_FINISH" then
			return nil
		end
		first -= 1
	end
	local by: string? = events[first].caster
	if not by then
		return nil
	end
	local total = 0
	for i = first, last do
		local e = events[i]
		local hurt = if e.type == "HIT_LANDED" then e.target elseif e.type == "GUARD_REDIRECT" then e.guardian else nil
		if hurt and string.sub(hurt, 1, 1) ~= string.sub(by, 1, 1) then
			total += e.damage
		end
	end
	return total
end

return ChainEnd
