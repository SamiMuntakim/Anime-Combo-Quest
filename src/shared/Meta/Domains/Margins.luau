--!strict
-- The Margins: starting a run, walking its map, picking boons, events, rests, its
-- battles and what it pays. Data/Margins has the numbers, Content/MarginFight the
-- battles. `begin`, `settle`, `leave` and `forfeit` are called by MarginService with
-- the server's own replay.
--
-- Everything random is rolled here, at the moment it happens, and saved with the same
-- action: leaving the game and coming back shows the same boons and the same fight.
-- What a run gives lasts until it is over; what it pays (pages) is limited by the week.

local ArenaTeam = require("../../Content/ArenaTeam")
local Calendar = require("../Calendar")
local Codex = require("./Codex")
local Counters = require("../Counters")
local Data = require("../../Data/Margins")
local Ftue = require("./Ftue")
local Ledger = require("../Ledger")
local MarginFight = require("../../Content/MarginFight")
local State = require("../State/Margins")
local Tasks = require("../Tasks")
local Teams = require("./Teams")
local Types = require("../Types")

type Profile = Types.Profile
type Ctx = Types.Ctx
type Result = Types.Result
type Run = State.Run
type Do = Data.Do

local FULL = 1000 -- run.hp counts in thousandths
local BOONS = Data.boons
local STEP: { [string]: number } = { PENCIL = 1, INK = 2, GOLD = 3 }

-- What the Battle screen may want to show next to the fight.
export type Mode = {
	kind: "MARGIN",
	run: string,
	fight: string, -- FIGHT, ELITE or BOSS
	foes: string, -- a line-up, or the boss
	row: number,
	boons: { State.Boon },
	skins: { [string]: string }, -- battle unit id -> skin
}

local Margins = {}

local function fail(code: string): Result
	return { ok = false, err = code }
end

function Margins.isOpen(p: Profile, ctx: Ctx): boolean
	return ctx.flags.MARGINS == true and Ftue.unlocked(p, "MARGINS")
end

-- See ROLLERS in Meta/init.
function Margins.refresh(p: Profile, ctx: Ctx)
	local week = Calendar.week(ctx.now)
	if p.margins.week ~= week then
		p.margins.week, p.margins.pages = week, 0
	end
end

function Margins.pagesLeft(p: Profile, ctx: Ctx): number
	local paid = if p.margins.week == Calendar.week(ctx.now) then p.margins.pages else 0
	return math.max(0, Data.PAGES_A_WEEK - paid)
end

---------------------------------------------------------------------------
-- Boons
---------------------------------------------------------------------------

local function own(run: Run, id: string): State.Boon?
	for _, boon in run.boons do
		if boon.id == id then
			return boon
		end
	end
	return nil
end

-- Good ones, or those that can still get better.
local function good(run: Run, growing: boolean?): { State.Boon }
	local out = {}
	for _, boon in run.boons do
		local def = BOONS.byId[boon.id]
		if def and not def.bad and not (growing and boon.level >= BOONS.LEVELS) then
			table.insert(out, boon)
		end
	end
	return out
end

local function any<T>(ctx: Ctx, list: { T }): T
	return list[math.floor(ctx.roll() * #list) + 1]
end

-- `count` different boons that would do something for this team, of rarity `least` or
-- better, or with `only` of exactly that one. If they run out it goes one rarity down.
local function rollBoons(run: Run, ctx: Ctx, count: number, least: string?, only: boolean?): { string }
	local facts = MarginFight.facts(run.team, run.boons)
	local themes = {}
	for _, boon in good(run) do
		themes[BOONS.byId[boon.id].theme] = true
	end
	local left: { [string]: { string } } = { PENCIL = {}, INK = {}, GOLD = {} }
	for _, id in BOONS.good do
		if MarginFight.suits(id, facts, run.boons) then
			table.insert(left[BOONS.byId[id].rarity], id)
		end
	end
	local out: { string } = {}
	local from = STEP[least or "PENCIL"]
	while #out < count and from >= 1 do
		local total = 0
		local function weight(id: string): number
			local def = BOONS.byId[id]
			return Data.WEIGHTS[def.rarity] / #left[def.rarity] * (if themes[def.theme] then Data.SAME_THEME else 1)
		end
		local pool = {}
		for i, rarity in BOONS.RARITIES do
			if i == from or (i > from and not only) then
				for _, id in left[rarity] do
					table.insert(pool, id)
					total += weight(id)
				end
			end
		end
		if #pool == 0 then
			from -= 1
			continue
		end
		local at = ctx.roll() * total
		local found = pool[#pool]
		for _, id in pool do
			at -= weight(id)
			if at < 0 then
				found = id
				break
			end
		end
		table.insert(out, found)
		local list = left[BOONS.byId[found].rarity]
		table.remove(list, table.find(list, found))
	end
	return out
end

local function offer(run: Run, ctx: Ctx, least: string?)
	run.offer = rollBoons(run, ctx, Data.rules(run.heat).choices, least)
end

local function give(p: Profile, run: Run, id: string): State.Boon
	local boon = { id = id, level = 1 }
	table.insert(run.boons, boon)
	p.margins.found[id] = true
	return boon
end

local function stain(p: Profile, run: Run, ctx: Ctx, id: string?): State.Boon?
	local left = {}
	for _, bad in BOONS.bad do
		if not own(run, bad) then
			table.insert(left, bad)
		end
	end
	if #left == 0 then
		return nil
	end
	return give(p, run, if id and not own(run, id) then id else any(ctx, left))
end

---------------------------------------------------------------------------
-- HP
---------------------------------------------------------------------------

local function heal(run: Run, share: number)
	for i, hp in run.hp do
		run.hp[i] = math.min(FULL, math.floor(hp + share * FULL + 0.5))
	end
end

local function hurt(run: Run, share: number)
	for i, hp in run.hp do
		run.hp[i] = math.max(math.min(hp, Data.LEAST * FULL), math.floor(hp - share * FULL + 0.5))
	end
end

---------------------------------------------------------------------------
-- The map
---------------------------------------------------------------------------

-- Line-ups come from worlds the player has been to, and from the Margins' own people:
-- the crew of the Blank Page. Its two bosses are kept for those who finished the story.
function Margins.lineups(p: Profile, led: boolean): { string }
	local out = {}
	local last = MarginFight.WORLDS
	for world = 1, last do
		local been = world == 1 or p.story.stars[`s{world}-01`] ~= nil
		if been or (world == last and not led) then
			for _, i in if led then MarginFight.LED else MarginFight.ORDINARY do
				table.insert(out, `{world}-{i}`)
			end
		end
	end
	return out
end

local function drawMap(p: Profile, ctx: Ctx): { { State.Place } }
	local map: { { State.Place } } = {}
	local pools: { [string]: { string } } = {}
	-- Every line-up once, before any comes a second time.
	local function foes(led: boolean): string
		local key = if led then "led" else "ordinary"
		local pool = pools[key]
		if not pool or #pool == 0 then
			pool = Margins.lineups(p, led)
			pools[key] = pool
		end
		return table.remove(pool, math.floor(ctx.roll() * #pool) + 1) :: string
	end
	for r, kinds in Data.ROWS do
		local left = table.clone(kinds)
		local row: { State.Place } = {}
		for i = 1, #kinds do
			local kind: string = table.remove(left, math.floor(ctx.roll() * #left) + 1) :: string
			local place: State.Place = { kind = kind, to = {} }
			if kind == "FIGHT" or kind == "ELITE" then
				place.foes = foes(kind == "ELITE")
				place.field = if kind == "ELITE" then any(ctx, Data.fieldOrder) else nil
			end
			row[i] = place
		end
		map[r] = row
	end
	-- Straight on is always a way, and most neighbors are joined by one more. Never both
	-- across the same gap: the lines would cross.
	for r = 1, #map - 1 do
		local row, after = map[r], #map[r + 1]
		for i, place in row do
			place.to = { math.min(i, after) }
		end
		if after > 1 then
			for i = 1, #row - 1 do
				local roll = ctx.roll()
				if roll < Data.CROSSINGS / 2 then
					table.insert(row[i].to, i + 1)
				elseif roll < Data.CROSSINGS then
					table.insert(row[i + 1].to, 1, i)
				end
			end
		end
	end
	return map
end

-- The places of the next row the team can go to.
function Margins.ways(run: Run): { number }
	if run.row == 0 then
		local out = {}
		for i in run.map[1] do
			out[i] = i
		end
		return out
	end
	local row = run.map[run.row]
	return if row then row[run.at].to else {}
end

---------------------------------------------------------------------------
-- The end of a run
---------------------------------------------------------------------------

local function met(state: State.State, milestone: Data.Milestone): boolean
	local beaten = 0
	for _ in state.bosses do
		beaten += 1
	end
	return (milestone.wins == nil or state.wins >= milestone.wins)
		and (milestone.heat == nil or state.best >= milestone.heat)
		and (milestone.bosses == nil or beaten >= milestone.bosses)
end

-- Ends the run. Returns the rewards of milestones reached with it.
local function finish(p: Profile, ctx: Ctx, won: boolean): { Types.Reward }
	local state = p.margins
	local run = state.run :: Run
	local last: State.Last = {
		won = won,
		heat = run.heat,
		boss = run.boss,
		row = run.row,
		fights = run.won,
		pages = run.pages,
		team = run.team,
		boons = run.boons,
		milestones = {},
	}
	local rewards = {}
	if won then
		state.wins += 1
		state.bosses[run.boss] = (state.bosses[run.boss] or 0) + 1
		state.best = math.max(state.best, run.heat)
		if run.heat == state.heat and state.heat < #Data.HEATS then
			state.heat += 1
			last.opened = state.heat
		end
		Counters.add(p, "MARGINS_WON")
		for _, milestone in Data.MILESTONES do
			if not state.claimed[milestone.id] and met(state, milestone) then
				state.claimed[milestone.id] = true
				table.insert(last.milestones, milestone.id)
				table.insert(rewards, milestone.reward)
			end
		end
	end
	state.last, state.run = last, nil
	local names = {}
	for _, boon in run.boons do
		table.insert(names, boon.id)
	end
	table.insert(ctx.log, {
		name = "margin_run",
		fields = {
			won = won,
			heat = run.heat,
			boss = run.boss,
			row = run.row,
			power = run.power,
			boons = table.concat(names, ","),
		},
	})
	return rewards
end

-- A lost fight ends the run, unless the Spare Page is still there. True if it is over.
local function lose(p: Profile, ctx: Ctx): boolean
	local run = p.margins.run :: Run
	local again = if run.spare then 0 else MarginFight.extra(run.boons, "again")
	if again <= 0 then
		finish(p, ctx, false)
		return true
	end
	run.spare = true
	for i in run.hp do
		run.hp[i] = math.floor(FULL * again)
	end
	local fight = run.fight :: State.Fight
	fight.begun, fight.seed, fight.battle = false, 0, nil
	return false
end

---------------------------------------------------------------------------
-- What the player does between fights
---------------------------------------------------------------------------

local function current(p: Profile, ctx: Ctx, step: string): (Run?, Result)
	local run = p.margins.run
	if not ctx.flags.MARGINS then
		return nil, fail("FEATURE_OFF")
	elseif not run or run.step ~= step then
		return nil, fail("MARGIN_STEP")
	end
	return run, { ok = true, data = {} }
end

local function start(p: Profile, ctx: Ctx, args: any): Result
	local state = p.margins
	local heat = args.heat
	if not ctx.flags.MARGINS then
		return fail("FEATURE_OFF")
	elseif not Margins.isOpen(p, ctx) then
		return fail("MARGIN_LOCKED")
	elseif state.run then
		return fail("MARGIN_RUNNING")
	elseif heat ~= math.floor(heat) or heat < 0 or heat > state.heat then
		return fail("BAD_ARGS")
	end
	local team = ArenaTeam.pack(p, Teams.active(p).slots, ctx.flags.PETS)
	local size = #ArenaTeam.looks(team)
	if size == 0 then
		return fail("EMPTY_TEAM")
	end
	state.runs += 1
	state.last = nil
	-- Bosses that weren't beaten yet come first.
	local bosses = {}
	for _, id in Data.bosses.order do
		if not state.bosses[id] then
			table.insert(bosses, id)
		end
	end
	local run: Run = {
		id = tostring(state.runs),
		heat = heat,
		team = team,
		power = ArenaTeam.power(team),
		hp = table.create(size, FULL),
		boss = any(ctx, if #bosses > 0 then bosses else Data.bosses.order),
		map = drawMap(p, ctx),
		row = 0,
		at = 0,
		step = "PICK",
		boons = {},
		met = {},
		marks = {},
		won = 0,
		pages = 0,
		breaks = 0,
		spare = false,
	}
	state.run = run
	for _ = 1, Data.rules(heat).stains do
		stain(p, run, ctx)
	end
	offer(run, ctx)
	table.insert(ctx.log, { name = "margin_start", fields = { heat = heat, power = run.power } })
	return { ok = true, data = {} }
end

-- `at`: which of the offer; 0 for none of them, which heals a little instead.
local function pick(p: Profile, ctx: Ctx, args: any): Result
	local run, refused = current(p, ctx, "PICK")
	if not run then
		return refused
	end
	local id = (run.offer or {})[args.at]
	if args.at == 0 then
		heal(run, Data.SKIP_HEAL)
	elseif id then
		give(p, run, id)
	else
		return fail("BAD_ARGS")
	end
	run.offer, run.step = nil, "MAP"
	return { ok = true, data = { boon = id } }
end

local function fightAt(run: Run, kind: string, foes: string, field: string?)
	run.fight = { kind = kind, foes = foes, field = field, seed = 0, begun = false }
	run.step = "FIGHT"
end

-- One that waits for something remembered comes for sure; the others once a run each.
local function rollEvent(run: Run, ctx: Ctx): string
	local stained = #run.boons > #good(run)
	local pool = {}
	for _, id in Data.events.order do
		local def = Data.events.byId[id]
		if not table.find(run.met, id) then
			if def.after then
				if table.find(run.marks, def.after) then
					return id
				end
			elseif not def.stained or stained then
				table.insert(pool, id)
			end
		end
	end
	return any(ctx, pool)
end

local function move(p: Profile, ctx: Ctx, args: any): Result
	local run, refused = current(p, ctx, "MAP")
	if not run then
		return refused
	elseif not table.find(Margins.ways(run), args.at) then
		return fail("BAD_ARGS")
	end
	run.row += 1
	run.at = args.at
	local place = run.map[run.row][run.at]
	if place.kind == "EVENT" then
		run.event = rollEvent(run, ctx)
		table.insert(run.met, run.event :: string)
		run.step = "EVENT"
	elseif place.kind == "REST" then
		run.step = "REST"
	else
		fightAt(run, place.kind, if place.kind == "BOSS" then run.boss else place.foes :: string, place.field)
	end
	return { ok = true, data = { step = run.step } }
end

-- Whether an option of the event can be picked.
function Margins.allowed(run: Run, option: Data.Option): boolean
	local needs = option.needs
	if not needs then
		return true
	end
	local growing = false
	for _, result in option.results do
		for _, act in result.acts do
			growing = growing or act.op == "GROW"
		end
	end
	return #good(run, growing) >= (needs.boons or 0) and (not needs.stain or #run.boons > #good(run))
end

type Told = { boons: { State.Boon }, lost: { string }, pages: number }

local function pay(p: Profile, ctx: Ctx, count: number): (number, Types.Reward)
	local pages = math.min(count, Margins.pagesLeft(p, ctx))
	p.margins.pages += pages
	local run = p.margins.run
	if run then
		run.pages += pages
	end
	local resources = {}
	for resource, amount in Data.PAGE :: { [string]: number } do
		resources[resource] = amount * pages
	end
	return pages, { resources = resources }
end

local act: { [string]: (p: Profile, run: Run, ctx: Ctx, what: Do, told: Told) -> () } = {
	HEAL = function(_, run, _, what)
		heal(run, what.share :: number)
	end,
	HURT = function(_, run, _, what)
		hurt(run, what.share :: number)
	end,
	WEAKEST = function(_, run, _, what)
		local weakest = 1
		for i, hp in run.hp do
			weakest = if hp < run.hp[weakest] then i else weakest
		end
		run.hp[weakest] = math.min(FULL, run.hp[weakest] + math.floor((what.share :: number) * FULL))
	end,
	BOON = function(p, run, ctx, what, told)
		local id = rollBoons(run, ctx, 1, what.rarity, true)[1]
		if id then
			table.insert(told.boons, table.clone(give(p, run, id)))
		end
	end,
	OFFER = function(_, run, ctx, what)
		offer(run, ctx, what.rarity)
	end,
	GROW = function(_, run, ctx, what, told)
		for _ = 1, what.count or 1 do
			local list = good(run, true)
			if #list > 0 then
				local boon = any(ctx, list)
				boon.level += 1
				table.insert(told.boons, table.clone(boon))
			end
		end
	end,
	DROP = function(_, run, ctx, _, told)
		local list = good(run)
		if #list > 0 then
			local boon = any(ctx, list)
			table.remove(run.boons, table.find(run.boons, boon))
			table.insert(told.lost, boon.id)
		end
	end,
	SWAP = function(p, run, ctx, _, told)
		local list = good(run)
		if #list > 0 then
			local boon = any(ctx, list)
			local rarer = math.min(#BOONS.RARITIES, STEP[BOONS.byId[boon.id].rarity] + 1)
			-- Rolled while the old one is still there, so it can't come back.
			local id = rollBoons(run, ctx, 1, BOONS.RARITIES[rarer], true)[1]
			if id then
				table.remove(run.boons, table.find(run.boons, boon))
				table.insert(told.lost, boon.id)
				table.insert(told.boons, table.clone(give(p, run, id)))
			end
		end
	end,
	STAIN = function(p, run, ctx, what, told)
		local bad = stain(p, run, ctx, what.id)
		if bad then
			table.insert(told.boons, table.clone(bad))
		end
	end,
	CLEAN = function(_, run, _, _, told)
		for i = #run.boons, 1, -1 do
			local def = BOONS.byId[run.boons[i].id]
			if def and def.bad then
				table.insert(told.lost, def.id)
				table.remove(run.boons, i)
			end
		end
	end,
	PAGES = function(p, _, ctx, what, told)
		local pages, reward = pay(p, ctx, what.count or 1)
		Ledger.grant(p, ctx, reward, "margins")
		told.pages += pages
	end,
	MARK = function(_, run, _, what)
		table.insert(run.marks, what.id :: string)
	end,
	FIGHT = function(p, run, ctx)
		fightAt(run, "ELITE", any(ctx, Margins.lineups(p, true)), any(ctx, Data.fieldOrder))
	end,
}

local function choose(p: Profile, ctx: Ctx, args: any): Result
	local run, refused = current(p, ctx, "EVENT")
	if not run then
		return refused
	end
	local event = Data.events.byId[run.event or ""]
	local option = if event then event.options[args.option] else nil
	if not option or not Margins.allowed(run, option) then
		return fail("BAD_ARGS")
	end
	local at, result = ctx.roll(), option.results[#option.results]
	for _, one in option.results do
		at -= one.odds or 1
		if at < 0 then
			result = one
			break
		end
	end
	local told: Told = { boons = {}, lost = {}, pages = 0 }
	for _, what in result.acts do
		act[what.op](p, run, ctx, what, told)
	end
	run.result = { text = result.text, boons = told.boons, lost = told.lost, pages = told.pages }
	run.step = "RESULT"
	table.insert(ctx.log, { name = "margin_event", fields = { event = run.event, option = args.option } })
	return { ok = true, data = {} }
end

-- On from how an event went: to its fight, its boons, or the map.
local function go(p: Profile, ctx: Ctx, _args: any): Result
	local run, refused = current(p, ctx, "RESULT")
	if not run then
		return refused
	end
	run.event, run.result = nil, nil
	run.step = if run.fight then "FIGHT" elseif run.offer then "PICK" else "MAP"
	return { ok = true, data = { step = run.step } }
end

-- Heals, or traces over the boon `grow`: it gets better.
local function rest(p: Profile, ctx: Ctx, args: any): Result
	local run, refused = current(p, ctx, "REST")
	if not run then
		return refused
	end
	if args.grow then
		local boon = own(run, args.grow)
		if not boon or not table.find(good(run, true), boon) then
			return fail("BAD_ARGS")
		end
		boon.level += 1
	else
		heal(run, Data.rules(run.heat).rest)
	end
	run.step = "MAP"
	return { ok = true, data = {} }
end

local function quit(p: Profile, ctx: Ctx, _args: any): Result
	if not p.margins.run then
		return fail("MARGIN_STEP")
	end
	finish(p, ctx, false)
	return { ok = true, data = {} }
end

local function seen(p: Profile, _ctx: Ctx, _args: any): Result
	p.margins.last = nil
	return { ok = true, data = {} }
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

-- "margin-12-4": the fight on row 4 of run 12.
function Margins.stageId(run: Run): string
	return `margin-{run.id}-{run.row}`
end

local function begin(p: Profile, ctx: Ctx, args: any): Result
	local run, refused = current(p, ctx, "FIGHT")
	if not run then
		return refused
	elseif args.stageId ~= Margins.stageId(run) then
		return fail("MARGIN_STEP")
	end
	local fight = run.fight :: State.Fight
	if fight.begun then
		if run.breaks >= Data.BREAKS then
			return fail("MARGIN_SPENT") -- the service then calls `forfeit`
		end
		run.breaks += 1
	else
		fight.begun, fight.seed = true, args.seed
	end
	fight.battle = args.battleId
	local ticket = MarginFight.ticket(run)
	local skins = {}
	for i, look in ArenaTeam.looks(run.team) do
		skins[`A{i}`] = look.skin
		if fight.kind == "BOSS" and Data.bosses.byId[fight.foes].mirror then
			skins[`B{i}`] = look.skin
		end
	end
	ticket.battleId = args.battleId
	ticket.stageId = args.stageId
	ticket.mode = {
		kind = "MARGIN",
		run = run.id,
		fight = fight.kind,
		foes = fight.foes,
		row = run.row,
		boons = run.boons,
		skins = skins,
	} :: Mode
	return { ok = true, data = ticket }
end

-- The run a battle belongs to, if it is still at that battle.
local function fighting(p: Profile, battleId: string): Run?
	local run = p.margins.run
	return if run and run.step == "FIGHT" and run.fight and run.fight.battle == battleId then run else nil
end

-- A battle that was started is paid even if the mode was switched off since.
local function settle(p: Profile, ctx: Ctx, args: any): Result
	local run = fighting(p, args.battleId)
	if not run then
		return fail("MARGIN_STEP")
	end
	local fight = run.fight :: State.Fight
	table.insert(ctx.log, {
		name = "margin_fight",
		fields = { won = args.won, foes = fight.foes, row = run.row, heat = run.heat, rounds = args.rounds },
	})
	Counters.add(p, "CHASES_TRIGGERED", args.chases)
	if fight.kind ~= "BOSS" then -- bosses only borrow somebody's looks
		Codex.record(p, MarginFight.faces(fight.foes), args.won)
	end
	if not args.won then
		local over = lose(p, ctx)
		return { ok = true, data = { over = over, spare = not over, pages = 0 } }
	end
	Counters.add(p, "BATTLES_WON")
	run.won += 1
	local rules = Data.rules(run.heat)
	local lunch = MarginFight.extra(run.boons, "rest")
	for i in run.hp do
		local share = args.hp[i] or 0
		local left = if share <= 0 then rules.getUp else share + (1 - share) * rules.afterFight + lunch
		run.hp[i] = math.clamp(math.floor(left * FULL + 0.5), 1, FULL)
	end
	run.fight = nil
	local boss = fight.kind == "BOSS"
	local pages, reward = pay(p, ctx, if boss then Data.bossPages(run.heat) else Data.PAGES[fight.kind])
	local rewards = { reward }
	if boss then
		table.move(finish(p, ctx, true), 1, #Data.MILESTONES, 2, rewards)
	else
		offer(run, ctx, if fight.kind == "ELITE" then "INK" else nil)
		run.step = "PICK"
	end
	local granted = Ledger.grant(p, ctx, Tasks.merge(rewards), "margins")
	return { ok = true, data = { over = boss, spare = false, pages = pages, granted = granted } }
end

-- Walking out of a fight is losing it.
local function leave(p: Profile, ctx: Ctx, args: any): Result
	if fighting(p, args.battleId) then
		lose(p, ctx)
	end
	return { ok = true, data = {} }
end

-- The fight broke off too often: that counts as losing it.
local function forfeit(p: Profile, ctx: Ctx, _args: any): Result
	local run = p.margins.run
	if run and run.step == "FIGHT" and run.fight and run.fight.begun and run.breaks >= Data.BREAKS then
		lose(p, ctx)
	end
	return { ok = true, data = {} }
end

local actions: { [string]: Types.Action } = {
	start = { args = { heat = "number" }, run = start },
	pick = { args = { at = "number" }, run = pick },
	move = { args = { at = "number" }, run = move },
	choose = { args = { option = "number" }, run = choose },
	go = { args = {}, run = go },
	rest = { args = { grow = "string?" }, run = rest },
	quit = { args = {}, run = quit },
	seen = { args = {}, run = seen },
	begin = {
		args = { stageId = "string", battleId = "string", seed = "number" },
		internal = true,
		run = begin,
	},
	settle = {
		args = { battleId = "string", won = "boolean", chases = "number", rounds = "number", hp = "data" },
		internal = true,
		run = settle,
	},
	leave = { args = { battleId = "string" }, internal = true, run = leave },
	forfeit = { args = {}, internal = true, run = forfeit },
}

Margins.actions = actions

return Margins
