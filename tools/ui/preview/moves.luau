--!strict
-- Takes a picture of every move of a unit in a real battle, without Studio:
--
--   lune run tools/ui/preview/moves <unitId> [option=value ...]
--
-- device  desktop (default), phone or tablet
-- side    A (default) or B, to see it mirrored
-- skin    a skin id from Cosmetics/Shop.luau
-- frames  which frames to take, instead of the first contact frame of every move:
--         frames=SKILL-02,ULT-04. A form's frames start with its id: awakened_wolf-ATTACK-05.
-- launch  allies launch into this, to see a chase off it: launch=LOW_FLOAT
-- out     folder for the PNGs (default /tmp/acq-moves)
--
-- Ends with the frames it never saw, and any errors.

local fs = require("@lune/fs")
local process = require("@lune/process")

local BattleSim = require("../../../src/shared/BattleSim")
local Page = require("./Page")
local Snapshot = require("../../../src/shared/Content/Snapshot")
local Units = require("../../../src/shared/Data/Units")

local STARTERS = { "ATTACK", "SKILL", "ULT" }

local options: { [string]: string } = {}
for i, arg in process.args do
	local key, value = string.match(arg, "^(%w+)=(.*)$")
	if key then
		options[key] = value :: string
	elseif i == 1 then
		options.unit = arg
	end
end
local unitId = options.unit
assert(unitId and Units.byId[unitId], "Give the id of a unit in Units.luau")
local side = options.side or "A"
local out = options.out or "/tmp/acq-moves"
if not fs.isDir(out) then
	fs.writeDir(out)
end

local unit: any = Snapshot.unit(unitId)

-- The first of a unit's moves that starts one of the unit's chases.
local function opener(kit: any): string?
	for _, slot in STARTERS do
		for _, effect in kit[slot].effects do
			if effect.op == "COMBO" and table.find(unit.kit.CHASE.triggers, effect.state) then
				return slot
			end
		end
	end
	return nil
end

-- Three allies that set up its chase, those who can't take the link themselves first.
local allies: { { id: string, rank: number } } = {}
for i, id in Units.order do
	local def = Units.byId[id]
	local other: any = Snapshot.unit(id)
	if id ~= unitId and not def.isFixture then
		local rival = false
		for _, state in unit.kit.CHASE.triggers do
			rival = rival or table.find(other.kit.CHASE.triggers, state) ~= nil
		end
		local rank = i + (if opener(other.kit) then 0 else 1000) + (if rival then 100 else 0)
		table.insert(allies, { id = id, rank = rank })
	end
end
table.sort(allies, function(a, b)
	return a.rank < b.rank
end)

local own = Snapshot.team({ unitId, allies[1].id, allies[2].id, allies[3].id }) :: { any }
if options.launch then
	for i = 2, 4 do
		local kit = table.clone(own[i].kit)
		kit.ATTACK = table.clone(kit.ATTACK)
		kit.ATTACK.effects = { { op = "DAMAGE", mult = 0.5 }, { op = "COMBO", state = options.launch } }
		kit.ATTACK.target = "SINGLE_ENEMY"
		kit.CHASE = nil
		own[i].kit = kit
	end
end
local foes = Snapshot.team({ "iron_monk", "lotus_sage", "gale_ronin", "venom_shade" }) :: { any }
for _, team in { own, foes } do
	for _, member in team do
		member.stats.hp *= 40 -- nobody falls before every move was seen
	end
end

local page = Page.new({ state = "everything", device = options.device or "desktop" })
assert(page:open("Battle", { stageId = "s1-05" }))
page:step(5) -- until the stage title is gone
local rig = page:module("Screens/Battle/Rig").mount(page:find("Battle"))
rig.controls:cancel()
rig.clock:reset()
local player = rig.player
local MoveClip = page:module("Battle/MoveClip")
local me = side .. "1"
table.clear(player.skins)
if options.skin then
	player.skins[me] = page:module("UI/Tiles").skin(options.skin)
end

local wanted: { [string]: boolean } = {}
local function want(prefix: string, sheetId: string, slots: { string })
	local data = page:module(`Battle/SpriteData/{sheetId}`)
	for _, slot in slots do
		for i, frame in data.moves[slot].frames do
			if frame.hit then
				wanted[string.format("%s%s-%02d", prefix, slot, i)] = true
				break
			end
		end
	end
end
if options.frames then
	for name in string.gmatch(options.frames, "[^,]+") do
		wanted[name] = true
	end
else
	want("", Units.byId[unitId].visualManifestId, { "ATTACK", "SKILL", "CHASE" })
	local form = Units.byId[unitId].form
	if form then
		local changed = {}
		for slot in form.kit do
			table.insert(changed, slot)
		end
		want(`{form.id}-`, form.id, changed)
		want(`{form.id}-`, form.id, { "ULT" }) -- the change happens before the hit
	else
		want("", Units.byId[unitId].visualManifestId, { "ULT" })
	end
end

local taken: { [string]: boolean } = {}
local function watch()
	local actor = player.actors[me]
	if not (actor and actor.pose == "MOVE" and actor.clip) then
		return
	end
	for slot, clip in actor.sprite.moves do
		if clip.start == actor.clip.start then
			local frame = MoveClip.frameAt(actor.clip, actor.clock.now - actor.poseAt)
			local prefix = if actor.formId then `{actor.formId}-` else ""
			local name = string.format("%s%s-%02d", prefix, slot, frame)
			if wanted[name] and not taken[name] then
				taken[name] = true
				page:shoot(`{out}/{unitId}-{name}.png`)
				print(`{out}/{unitId}-{name}.png`)
			end
		end
	end
end

local function missing(): { string }
	local list = {}
	for name in wanted do
		if not taken[name] then
			table.insert(list, name)
		end
	end
	table.sort(list)
	return list
end

-- Everyone else sets up its chase; it plays the move it has used least.
local state = BattleSim.new(
	if side == "A" then own else foes,
	if side == "A" then foes else own,
	3,
	{ manual = { [side] = true } } :: any
) :: any
state.units[me].cooldowns.ULT = 2
local used = { ATTACK = 0, SKILL = 0, ULT = 0 }
local function choose(awaiting: any): any
	local best, bestScore = awaiting.actions[1], math.huge
	for _, action in awaiting.actions do
		local score = if awaiting.unitId == me
			then used[action.slot]
			elseif action.slot == (if options.launch then "ATTACK" else opener(state.units[awaiting.unitId].kit)) then 0
			else 1
		if score < bestScore then
			best, bestScore = action, score
		end
	end
	if awaiting.unitId == me then
		used[best.slot] += 1
	end
	return { slot = best.slot, targetId = best.targets[1] }
end

local done = false
page:run(function()
	local events, awaiting = BattleSim.step(state)
	player:play(events)
	while state.phase ~= "ENDED" and #missing() > 0 do
		events, awaiting = BattleSim.step(state, if awaiting then choose(awaiting) else nil)
		player:play(events)
	end
	done = true
end)
for _ = 1, 9000 do
	page:step(1 / 30)
	watch()
	if done or #missing() == 0 or #page.world.errors > 0 then
		break
	end
end

local failed = #page.world.errors > 0 or #missing() > 0
for _, name in missing() do
	print(`! never saw {name}`)
end
for _, problem in page:problems() do
	print(`! {problem}`)
end
process.exit(if failed then 1 else 0)
