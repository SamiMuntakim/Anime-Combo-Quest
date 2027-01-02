--!strict
-- The plaza on screen: scrolls after our unit, walks everybody, and turns taps,
-- keys and the stick into places to go. Nobody needs it to reach a menu: every
-- station is also a button on the HUD.
--
-- To keep phones fast: one frame moves the whole street, people off screen are
-- hidden, and only the nearest few have names, auras and full animation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Card = require("./Card")
local CosmeticFx = require("../../UI/CosmeticFx")
local Dummy = require("./Dummy")
local Emotes = require("./Emotes")
local Errand = require("../Quests/Errand")
local Folk = require("./Folk")
local Kit = require("../../UI")
local Moods = require("../../UI/Scenes/Plaza/Moods")
local Net = require("../../App/Net")
local Overlay = require("../../UI/Overlay")
local Pedestal = require("./Pedestal")
local Plaza = require("../../App/Plaza")
local Podium = require("./Podium")
local Router = require("../../App/Router")
local Screen = require("../../App/Screen")
local Store = require("../../App/Store")
local Street = require("./Street")
local Town = require("../../App/Town")
local TownArt = require("../../UI/Scenes/Plaza/Town")
local Walker = require("./Walker")

local PlazaData = require(ReplicatedStorage.Shared.Data.Plaza)

local HALF = 480 -- half the canvas
local BUTTONS = 146 -- from the left edge of the screen: a column of Hud's buttons and half a sign
local COVERED = 122 -- a sign nearer to that edge than this is partly behind those buttons
local EDGE = 60 -- from the right edge: half a name
-- Crease flies as high as the top rows: from the left edge the goal and half a sign, from
-- the right Settings, the Menu button and half a sign.
local GOAL, CORNER = 428, 200
local SIGHT = 240 -- from the edge of the screen to where nobody is seen
local FOLLOW = 5 -- how quickly the camera catches up, per second
local REACH = 90 -- this close to a station counts as being there
local TALK = 70 -- and this close to somebody; tapped from further away, we walk up to them
local COAST = 34 -- a little further after a key is let go, so others see no step back
local HIT_EVERY = 0.45

local NAMES = 14 -- people with a name
local NAME_ROOM = 72 -- closer together than this, only one of them shows it
local RICH = 5 -- people with aura and trail, us included
local SMOOTH = 10 -- people animated every frame; the rest every third
local SORT_EVERY = 0.4 -- seconds between looking who is near
local SPAWN_EVERY = 0.05 -- between two new people: a new sprite takes a moment to load

local BUBBLE_TIME = 2.6

type Bubble = { root: Frame, icon: ImageLabel, until_: number, over: Walker.Walker? }

local View = {}

export type View = {
	sky: Frame, -- behind the town, for fireworks
	emote: (id: string) -> (),
}

local function sign(value: number): number
	return if value > 0 then 1 elseif value < 0 then -1 else 0
end

local KEYS: { [Enum.KeyCode]: Vector2 } = {
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.A] = Vector2.new(-1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0),
	[Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.W] = Vector2.new(0, -1),
	[Enum.KeyCode.Down] = Vector2.new(0, 1),
	[Enum.KeyCode.S] = Vector2.new(0, 1),
}
local USE = { [Enum.KeyCode.E] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true }

local function sight(): number
	return HALF + Screen.side() + SIGHT
end

-- Petals, or snow, drifting past.
local function petals(root: Frame)
	local list = {}
	local snow, tones = Moods.now.snow, Moods.now.tones
	for i = 1, if snow then 44 else 16 do
		local petal = Instance.new("Frame")
		petal.Name = "Petal"
		petal.BackgroundColor3 = if i % 3 == 0 then tones.petal else tones.petalDark
		petal.BorderSizePixel = 0
		local flake = if i % 3 == 0 then 6 else 4
		petal.Size = if snow then UDim2.fromOffset(flake, flake) else UDim2.fromOffset(if i % 2 == 0 then 6 else 4, 4)
		petal.ZIndex = 4
		petal.Parent = root
		list[i] = petal
	end
	Kit.Motion.loop(root, function(t)
		local side = Screen.side()
		for i, petal in list do
			local x = (i * 211 - t * (18 + i * 5 % 14) + math.sin(t * 1.1 + i) * 26) % (1300 + side * 2) - 170 - side
			local y = (i * 97 + t * (22 + i * 7 % 16)) % 560 - 60
			petal.Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2)
			petal.BackgroundTransparency = math.clamp((y - 400) / 90, 0, 1)
		end
	end)
end

function View.new(parent: Frame, scope: Kit.Scope): View
	local root = Kit.group(parent, { Name = "Plaza", Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local sky = Kit.group(root, { Name = "Sky", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local travel = PlazaData.WIDTH - HALF * 2
	local layers: { { root: Frame, speed: number } } = {}
	local function layer(strip: TownArt.Strip, bottom: number, speed: number, z: number)
		local length = HALF * 2 + 320 + travel * speed
		table.insert(layers, { root = Street.strip(root, strip, bottom, length, z), speed = speed })
	end
	layer(TownArt.FAR, 306, 0.12, 2)
	layer(TownArt.ROOFTOPS, 344, 0.35, 3)

	-- Catches taps on the open ground, also past the canvas on wide screens.
	local ground = Instance.new("TextButton")
	ground.Name = "Walk"
	ground.AnchorPoint = Vector2.new(0.5, 0.5)
	ground.AutoButtonColor = false
	ground.BackgroundTransparency = 1
	ground.Position = UDim2.fromScale(0.5, 0.5)
	ground.Selectable = false
	ground.Size = UDim2.fromOffset(HALF * 6, 720)
	ground.Text = ""
	ground.ZIndex = 4
	ground.Parent = root
	local world = Kit.group(root, { Name = "World", Size = UDim2.fromOffset(2, 2), ZIndex = 5 })
	petals(Kit.group(root, { Name = "Petals", Size = UDim2.fromScale(1, 1), ZIndex = 6 }))

	local me: Plaza.Person = Plaza.me
	local time = 0
	local camera = math.clamp(me.x, HALF, PlazaData.WIDTH - HALF)
	local walkers: { [Plaza.Person]: Walker.Walker } = {}
	local waiting: { Plaza.Person } = {} -- not drawn yet
	local bubbles: { Bubble } = {}
	local spots: { Street.Spot } = {}
	local nearest: Street.Spot? = nil
	-- What to do on arrival. Going anywhere else forgets it.
	local plan: { x: number, act: () -> () }? = nil

	local function go(x: number, lane: number, act: (() -> ())?)
		plan = if act then { x = x, act = act } else nil
		Plaza.go(x, lane)
	end

	---------------------------------------------------------------------------
	-- Training dummy
	---------------------------------------------------------------------------
	local dummy: Dummy.Dummy
	local hitAt = -10
	local function hit()
		local mine = walkers[me]
		if time - hitAt < HIT_EVERY or not mine then
			return
		end
		hitAt = time
		mine:attack(if me.x < PlazaData.DUMMY.x then 1 else -1)
		Kit.Sound.play("dash")
		dummy:hit(time, me.x)
		Plaza.hit()
	end
	dummy = Dummy.new(world, Street.FLOOR, function()
		local at = PlazaData.DUMMY
		if math.abs(me.x - at.x) <= at.reach and me.x == me.toX then
			hit()
		else
			go(at.x + (if me.x < at.x then -84 else 84), at.lane, hit)
		end
	end)

	---------------------------------------------------------------------------
	-- Stations
	---------------------------------------------------------------------------
	local function use(station: PlazaData.Station)
		if math.abs(me.x - station.x) <= REACH then
			Kit.Sound.tap()
			Router.open(station.screen)
		else
			go(station.x, station.lane, function()
				Router.open(station.screen)
			end)
		end
	end

	-- The townsfolk who are in town and near enough to be drawn.
	local folk: { [string]: Folk.Folk } = {}
	local places = Folk.places()
	local beside: Folk.Folk? = nil -- the one we could talk to
	local function visit(id: string)
		Kit.Sound.tap()
		Town.visit(id, Errand.open)
	end
	local function talkTo(place: Folk.Place)
		local one = folk[place.person]
		local x = if one then one.x else place.x
		if math.abs(me.x - x) <= TALK + 20 then
			visit(place.person)
		else
			go(x + (if me.x < x then -TALK else TALK), 34, function()
				visit(place.person)
			end)
		end
	end
	local signs: { [string]: Town.Sign } = {}
	local present: { [string]: boolean } = {}
	local function meet()
		table.clear(present)
		table.clear(signs)
		for _, neighbor in Town.neighbors() do
			if neighbor.here then
				present[neighbor.person.id] = true
				signs[neighbor.person.id] = Town.sign(neighbor) :: any
			end
		end
		for id, one in folk do
			if present[id] then
				one:setSign(signs[id])
			end
		end
	end
	scope:add(Store.watch({ "story", "hub", "counters", "session" }, meet))

	local built = ""
	local function drawStreet()
		local featured = Pedestal.featured()
		local open, key, gardens = {}, Street.key() .. Pedestal.key(featured), {}
		for _, station in PlazaData.STATIONS do
			if Street.isOpen(station) then
				table.insert(open, station)
				key ..= station.id .. " "
			elseif station.id == "Auction" or station.id == "Arena" then
				table.insert(gardens, station.x)
			end
		end
		if key == built then
			return
		end
		built = key
		local old = world:FindFirstChild("Street")
		if old then
			old:Destroy()
		end
		local street = Kit.group(world, { Name = "Street", Size = UDim2.fromScale(1, 1), ZIndex = 1 })
		Street.build(street, gardens)
		for i, x in PlazaData.PEDESTALS do
			local it = featured[i]
			if it then
				Pedestal.new(street, it, x, Street.BASE, function()
					Kit.Sound.tap()
					Router.open("Shop", { skuId = it.skuId, placement = "plaza" })
				end)
			else
				Street.flowers(street, x)
			end
		end
		table.clear(spots)
		nearest = nil
		for _, station in open do
			table.insert(
				spots,
				Street.station(street, station, function()
					use(station)
				end)
			)
		end
	end
	scope:add(Store.watch({ "story", "ftue", "session", "wallet", "counters", "waves" }, drawStreet))

	local podiums: { () -> () } = {}
	if Store.flag("HUB") then
		for _, it in PlazaData.PODIUMS do
			table.insert(
				podiums,
				Podium.new(world, it.board, it.x, Street.BASE, function()
					Router.open("Leaders", { board = it.board })
				end)
			)
		end
	end

	---------------------------------------------------------------------------
	-- People
	---------------------------------------------------------------------------
	local function draw(person: Plaza.Person)
		local walker: Walker.Walker
		walker = Walker.new(world, person, person == me, function()
			if person == me then
				walker:attack(walker.facing)
				Kit.Sound.play("dash")
			else
				Kit.Sound.tap()
				Card.open(person.look)
			end
		end)
		walkers[person] = walker
	end
	draw(me)
	for _, person in Plaza.people do
		table.insert(waiting, person)
	end
	scope:add(Plaza.joined:connect(function(person)
		table.insert(waiting, person)
	end))
	scope:add(Plaza.left:connect(function(person)
		local at = table.find(waiting, person)
		if at then
			table.remove(waiting, at)
		end
		local walker = walkers[person]
		if walker then
			walkers[person] = nil
			walker:destroy()
		end
	end))
	local shownLook = me.look
	scope:add(Plaza.looked:connect(function(person)
		local walker = walkers[person]
		if walker and person ~= me then
			walker:dress()
		elseif walker then
			-- Our own profile changes all the time, mostly in ways nobody sees.
			local a, b = shownLook, me.look
			if
				a.unit ~= b.unit
				or a.skin ~= b.skin
				or a.title ~= b.title
				or a.aura ~= b.aura
				or a.trail ~= b.trail
				or a.pet ~= b.pet
				or a.vip ~= b.vip
				or (a.guild and a.guild.name) ~= (b.guild and b.guild.name)
			then
				shownLook = b
				walker:dress()
			end
		end
	end))

	for i = 1, 8 do
		local bubble = Kit.panel(world, {
			Name = "Bubble" .. i,
			tone = "raised",
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromOffset(48, 46),
			ZIndex = 2000,
		})
		bubble.Visible = false
		bubbles[i] = {
			root = bubble,
			icon = Emotes.show(bubble, "SMILE", { Position = UDim2.fromOffset(8, 6) }),
			until_ = 0,
			over = nil,
		}
	end
	scope:add(Plaza.effect:connect(function(person: Plaza.Person, effect: any)
		local walker = walkers[person]
		if not walker then
			return
		end
		if effect.hit then
			if person ~= me then
				walker:attack(if person.x < PlazaData.DUMMY.x then 1 else -1)
			end
			dummy:hit(time, person.x, effect.hit)
		elseif effect.emote then
			-- The one that is oldest, or already over this head.
			local pick = bubbles[1]
			for _, bubble in bubbles do
				if bubble.over == walker then
					pick = bubble
					break
				elseif bubble.until_ < pick.until_ then
					pick = bubble
				end
			end
			pick.over, pick.until_ = walker, time + BUBBLE_TIME
			Emotes.set(pick.icon, effect.emote)
			pick.root.Visible = true
			Kit.Motion.pop(pick.root, 0.4)
			if walker.seen then
				Kit.Sound.play("tap", 1.4)
			end
		end
	end))

	---------------------------------------------------------------------------
	-- Taps, keys and the stick
	---------------------------------------------------------------------------
	local finger: InputObject? = nil
	local held: { [Enum.KeyCode]: Vector2 } = {}
	local stick = Vector2.zero
	local steering = false

	local function follow(input: InputObject)
		local mounted = Screen.current
		if mounted then
			local canvas, scale = mounted.canvas, mounted.scale.Scale
			local x = (input.Position.X - canvas.AbsolutePosition.X) / scale
			local y = (input.Position.Y - canvas.AbsolutePosition.Y) / scale
			go(camera - HALF + x, y - Street.FLOOR)
		end
	end
	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	ground.InputBegan:Connect(function(input)
		if isPointer(input) then
			finger = input
			follow(input)
		end
	end)
	local lastPointer: InputObject? = nil
	scope:add(UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local x, y = input.Position.X, input.Position.Y
			stick = Vector2.new(if math.abs(x) > 0.3 then sign(x) else 0, if math.abs(y) > 0.5 then -sign(y) else 0)
		elseif finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseMovement) then
			lastPointer = input
		end
	end))
	scope:add(UserInputService.InputEnded:Connect(function(input)
		if finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseButton1) then
			finger, lastPointer = nil, nil
		end
		held[input.KeyCode] = nil
	end))
	scope:add(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or Overlay.top() then
			return
		end
		held[input.KeyCode] = KEYS[input.KeyCode]
		if USE[input.KeyCode] then
			if beside then
				visit(beside.id)
			elseif nearest then
				for _, station in PlazaData.STATIONS do
					if station.id == nearest.id then
						use(station)
					end
				end
			elseif math.abs(me.x - PlazaData.DUMMY.x) <= PlazaData.DUMMY.reach then
				hit()
			end
		end
	end))

	local function steer()
		local dx, dy = stick.X, stick.Y
		for _, way in held do
			dx += way.X
			dy += way.Y
		end
		dx, dy = sign(dx), sign(dy)
		if Overlay.top() then
			dx, dy = 0, 0
		end
		if dx == 0 and dy == 0 then
			if steering then
				steering = false
				go(me.x + sign(me.toX - me.x) * COAST, me.lane)
			end
			return
		end
		steering = true
		if dy == 0 then
			-- All the way: the goal stays the same, so there is little to send.
			go(if dx > 0 then PlazaData.WIDTH else 0, me.lane)
		else
			go(me.x + dx * 120, me.lane + dy * 120)
		end
	end

	---------------------------------------------------------------------------
	-- News
	---------------------------------------------------------------------------
	scope:add(Net.notice:connect(function(notice)
		if notice.kind ~= "MYTHIC_PULL" then
			return
		end
		for _, station in PlazaData.STATIONS do
			if station.id == "Altar" then
				local party = Kit.group(world, {
					Name = "MythicPull",
					Position = UDim2.fromOffset(station.x - 280, 40),
					Size = UDim2.fromOffset(560, 340),
					ZIndex = 3,
				})
				CosmeticFx.victory(party, "", { Vector2.new(280, Street.BASE - 40) }, 1.4)
				CosmeticFx.fireworks(party, Vector2.new(560, 150), 3)
				task.delay(9, function()
					party:Destroy()
				end)
			end
		end
	end))

	---------------------------------------------------------------------------
	-- Every frame
	---------------------------------------------------------------------------
	local sortAt, spawnAt, frame = 0, 0, 0
	local near: { Walker.Walker } = {} -- on screen, nearest first
	local function byDistance(a: Walker.Walker, b: Walker.Walker): boolean
		local da, db = math.abs(a.person.x - camera), math.abs(b.person.x - camera)
		return if da == db then a.person.slot < b.person.slot else da < db
	end
	local namedAt: { number } = {}
	local function hasRoom(x: number): boolean
		for _, other in namedAt do
			if math.abs(other - x) < NAME_ROOM then
				return false
			end
		end
		return true
	end
	-- They come and go with the camera, so their sheets don't stay in memory. Their names
	-- go before those of other players, who may stand anywhere, and above ours.
	local crowded: { [string]: boolean } = {}
	local function sortFolk()
		beside = nil
		local best = TALK + 20
		for _, place in places do
			local id = place.person
			local one = folk[id]
			local seen = present[id] and math.abs((if one then one.x else place.x) - camera) < sight()
			if one and not seen then
				one:destroy()
				folk[id] = nil
			elseif not one and seen then
				one = Folk.new(world, place, Street.FLOOR, function()
					talkTo(place)
				end)
				one:setSign(signs[id])
				folk[id] = one
			end
			if one and seen then
				local x = one:signX()
				crowded[id] = place.up == 0 and not hasRoom(x)
				if place.up == 0 then
					table.insert(namedAt, x)
				end
				local far = math.abs(one.x - me.x)
				if far <= best then
					best, beside = far, one
				end
			end
		end
	end
	local function sortPeople()
		table.clear(near)
		table.clear(namedAt)
		namedAt[1] = me.x
		for person, walker in walkers do
			local seen = person == me or math.abs(person.x - camera) < sight()
			walker:setSeen(seen)
			if seen and person ~= me then
				table.insert(near, walker)
			end
		end
		sortFolk()
		table.sort(near, byDistance)
		local rich = 1
		for i, walker in near do
			local look = walker.person.look
			local dressed = (look.aura or look.trail or look.skin) ~= nil
			local named = i <= NAMES and hasRoom(walker.person.x)
			walker:setNamed(named)
			if named then
				table.insert(namedAt, walker.person.x)
			end
			walker:setRich(dressed and rich < RICH)
			rich += if dressed then 1 else 0
		end
		for _, refresh in podiums do
			refresh()
		end
		local closest: Street.Spot? = nil
		for _, spot in spots do
			if math.abs(spot.x - me.x) <= REACH then
				closest = spot
			end
		end
		if beside and closest and math.abs(closest.x - me.x) < math.abs(beside.x - me.x) then
			beside = nil
		elseif beside then
			closest = nil
		end
		if closest ~= nearest then
			if nearest then
				nearest.near(false)
			end
			if closest then
				closest.near(true)
			end
			nearest = closest
		end
	end

	-- Signs keep clear of the buttons, but never slide over the sign of the next person:
	-- then the outer one stays with its owner.
	local row: { Folk.Folk } = {}
	local function placeSigns()
		local left, right = camera - HALF - Screen.side(), camera + HALF + Screen.side()
		table.clear(row)
		for _, one in folk do
			if one.place.up > 0 then
				one:setView(left + GOAL, right - CORNER)
			else
				one:setView(left + BUTTONS, right - EDGE)
				table.insert(row, one)
			end
		end
		table.sort(row, function(a: Folk.Folk, b: Folk.Folk): boolean
			return if a.x == b.x then a.id < b.id else a.x < b.x
		end)
		for i = #row - 1, 1, -1 do
			row[i]:setView(math.min(row[i].from, row[i + 1]:signX() - NAME_ROOM), row[i].to)
		end
		for i = 2, #row do
			row[i]:setView(row[i].from, math.max(row[i].to, row[i - 1]:signX() + NAME_ROOM))
		end
		-- Whoever is that far out is leaving the screen, so nobody misses the sign.
		for _, one in row do
			one.over.Visible = one:signX() >= left + COVERED
		end
	end

	local function placeCamera()
		world.Position = UDim2.fromOffset(HALF - camera, 0)
		for _, it in layers do
			it.root.Position = UDim2.fromOffset(-(camera - HALF) * it.speed, 0)
		end
	end

	local function step(t: number)
		local seconds = math.min(t - time, 0.1)
		time = t
		frame += 1
		if finger then
			follow(lastPointer or finger)
		end
		steer()
		Plaza.step(seconds)
		if plan and me.x == me.toX and me.lane == me.toLane then
			local arrived = plan.act
			plan = nil
			task.spawn(arrived)
		end
		if t >= spawnAt and #waiting > 0 then
			spawnAt = t + SPAWN_EVERY
			draw(table.remove(waiting, 1) :: Plaza.Person)
			sortAt = 0
		end
		if t >= sortAt then
			sortAt = t + SORT_EVERY
			sortPeople()
		end

		local goal = math.clamp(me.x, HALF, PlazaData.WIDTH - HALF)
		if math.abs(goal - camera) > 0.5 then
			camera += (goal - camera) * math.min(1, seconds * FOLLOW)
			placeCamera()
		end

		walkers[me]:update(t, Street.FLOOR, true)
		for i, walker in near do
			walker:update(t, Street.FLOOR, i <= SMOOTH or (frame + i) % 3 == 0)
		end
		placeSigns()
		for id, one in folk do
			one:update(t, me.x, one == beside or Overlay.top() ~= nil, crowded[id], (frame + #id) % 2 == 0)
		end
		dummy:update(t)
		for _, bubble in bubbles do
			local over = bubble.over
			if over then
				if t > bubble.until_ or not over.root.Parent then
					bubble.over = nil
					bubble.root.Visible = false
				else
					bubble.root.Position = UDim2.fromOffset(over.x + 44, over.y - 118)
				end
			end
		end
	end
	placeCamera()
	Kit.Motion.loop(root, step, true)

	return { sky = sky, emote = Plaza.emote }
end

return View
