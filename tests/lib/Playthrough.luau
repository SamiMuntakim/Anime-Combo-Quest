--!strict
-- A bot that plays the real client against the real server (PlaythroughLink) the
-- way a person does: it only taps what is on screen. Its verbs are here; the order
-- of a whole game is in tests/client/playthrough.spec (the short one) and
-- tools/playthrough (the long one).
--
-- After every verb it looks for what must never be true, see `check`.

local FakeServer = require("./FakeServer")
local Instances = require("../../tools/ui/preview/Instances")
local Layout = require("../../tools/ui/preview/Layout")
local Link = require("./PlaythroughLink")
local StageData = require("../../src/shared/Data/Stages")
local StageRules = require("../../src/shared/Meta/Domains/Stages")
local Table = require("../../src/shared/Meta/Table")
local TrialSolutions = require("./TrialSolutions")
local Trials = require("../../src/shared/Meta/Domains/Trials")

local Playthrough = {}
Playthrough.__index = Playthrough

export type Options = {
	studio: boolean?, -- false: a public server, only the `live` flags
	now: number,
	cloud: any?,
	device: string?,
	log: ((string) -> ())?,
	userId: number?,
	fast: boolean?, -- bigger frames during battles
}

local BATTLE_FRAME = 0.1 -- seconds; nothing in a battle needs smooth frames here

-- A refusal the game answers for: the player raced themselves, and the client asks again.
local ASKS_AGAIN = { BUSY = true, RATE_LIMITED = true, TOO_FAST = true }
-- These have loops of their own that try again (Unlocks.visit, Story.report, Battle).
local RETRIES = {
	["Ftue.visit"] = true,
	["Story.saw"] = true,
	["Battle.begin"] = true,
	["Battle.finish"] = true,
	["Auction.sync"] = true, -- asked each time the screen opens; the next visit is soon enough
}

function Playthrough.new(options: Options)
	local link = Link.new({
		studio = options.studio,
		now = options.now,
		cloud = options.cloud,
		log = options.log,
	})
	return setmetatable({
		options = options,
		link = link,
		id = options.userId or 1,
		client = nil :: any,
		page = nil :: any,
		judged = 0, -- requests looked at
		allowed = {} :: { [string]: boolean }, -- "Name:ERR" that may happen now
		where = "start",
		stats = { battles = 0, wins = 0, taps = 0, visits = 0, joins = 0, requests = 0, scenes = 0 },
		said = {} :: { [string]: boolean }, -- problems told once
		module = {} :: { [string]: any },
		listening = { count = 0 }, -- handlers on the client's own signals
	}, Playthrough)
end

-- Saves with one player in them, who has left. For starting later in the game.
function Playthrough.cloudOf(profile: any, studio: boolean, userId: number?): any
	local cloud = FakeServer.cloud()
	cloud.stores[if studio then "StudioProfiles" else "Profiles"] = {
		[tostring(userId or 1)] = {
			Data = profile,
			MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} },
			RobloxMetaData = {},
			UserIds = {},
			GlobalUpdates = { 0, {} },
		},
	}
	return cloud
end

export type Bot = typeof(Playthrough.new(nil :: any))

function Playthrough.say(self: Bot, text: string)
	if self.options.log then
		self.options.log(text)
	end
end

function Playthrough.problem(self: Bot, text: string)
	local key = string.gsub(text, "%d+", "#")
	if not self.said[key] then
		self.said[key] = true
		self.link:problem(`[{self.where}] {text}`)
	end
end

function Playthrough.problems(self: Bot): { string }
	return self.link.problems
end

---------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------

function Playthrough.app(self: Bot, path: string): any
	if self.module[path] == nil then
		self.module[path] = self.page:module(path)
	end
	return self.module[path]
end

function Playthrough.join(self: Bot)
	self.client = self.link:join(self.id, self.options.device)
	self.page = self.client.page
	self.module, self.judged, self.listening = {}, 0, { count = 0 }
	self.stats.joins += 1
	-- Counts from here on; only growth matters.
	local Signal, listening = self:app("App/Signal"), self.listening
	local connect = Signal.connect
	function Signal.connect(signal: any, fn: any): () -> ()
		local stop, on = connect(signal, fn), true
		listening.count += 1
		return function()
			listening.count -= if on then 1 else 0
			on = false
			stop()
		end
	end
	if not self:screen() then
		self:problem(`no screen came up after joining. On it: {table.concat(self.page:texts(), " / ")}`)
	end
end

function Playthrough.leave(self: Bot)
	self:judge()
	self.link:leave(self.client)
	self.link:saved(self.id)
end

-- Closes the game right now and comes back. `away` seconds pass meanwhile, on a
-- new server if it is long.
function Playthrough.rejoin(self: Bot, why: string, away: number?)
	self:say(`  leaves: {why}`)
	self:leave()
	if away and away > 600 then
		self.link:boot(self.link:now() + away)
	end
	self:join()
	self:check()
end

-- What grinding would have given: straight into the save, while the player is away.
-- Everything it buys is bought with the real buttons.
function Playthrough.gift(self: Bot, resources: { [string]: number })
	self:leave()
	local save = self.link:save(self.id)
	for id, amount in resources do
		save.wallet[id] = math.max(save.wallet[id] or 0, amount)
	end
	self:join()
end

---------------------------------------------------------------------------
-- Looking
---------------------------------------------------------------------------

function Playthrough.screen(self: Bot): string?
	return (self:app("App/Router").current())
end

function Playthrough.profile(self: Bot): any
	return self:app("App/Store").profile
end

function Playthrough.saved(self: Bot): any
	return self.link.sessions.get(self.client.player).profile
end

-- Like Page.find, but only by path end ("Results.Buttons.Home"), and quick: that one
-- writes out the path of every object there is.
function Playthrough.find(self: Bot, query: string): any
	local names = string.split(query, ".")
	local last = names[#names]
	local found = nil
	local function walk(node: any)
		for _, child: any in (Instances.state(node) :: any).children do
			if child:IsA("GuiObject") and not child.Visible then
				continue
			end
			if child.Name == last then
				local at, fits = child, true
				for i = #names - 1, 1, -1 do
					at = at.Parent
					if not at or at.Name ~= names[i] then
						fits = false
						break
					end
				end
				found = if fits then child else found
			end
			walk(child)
		end
	end
	walk(self.page.world.gui)
	return found
end

function Playthrough.has(self: Bot, query: string): boolean
	return self:find(query) ~= nil
end

local function shown(node: any): boolean
	local at = node
	while at and not at:IsA("ScreenGui") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

export type Spot = { node: any, path: string, text: string }

-- Whether a finger on the middle of it would reach it.
local function reachable(self: Bot, node: any): boolean
	local at, size = node.AbsolutePosition, node.AbsoluteSize
	local x, y = at.X + size.X / 2, at.Y + size.Y / 2
	local device = self.page.device
	return x >= 0 and y >= 0 and x < device.w and y < device.h and self.page:touch(x, y) == node
end

-- Every button a finger could press now: on screen and not covered. `want` picks by
-- path before the slow part.
function Playthrough.buttons(self: Bot, want: ((path: string) -> boolean)?, first: boolean?): { Spot }
	local out = {}
	local page = self.page
	page.world:relayout()
	for _, node in page.world.gui:GetDescendants() do
		if node:IsA("GuiButton") and shown(node) then
			local path = string.gsub(Instances.path(node), "^.*Canvas%.", "")
			if (not want or want(path)) and reachable(self, node) then
				local words = {}
				for _, inner in node:GetDescendants() do
					if Layout.TEXT[inner.ClassName] and shown(inner) and inner.Text ~= "" then
						table.insert(words, inner.Text)
					end
				end
				table.insert(out, { node = node, path = path, text = table.concat(words, " ") })
				if first then
					break
				end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------

-- Looks at the answers that came since the last time.
function Playthrough.judge(self: Bot)
	local requests = self.client.requests
	while requests[self.judged + 1] and requests[self.judged + 1].result ~= nil do
		self.judged += 1
		self.stats.requests += 1
		local asked = requests[self.judged]
		local code = asked.result.err
		if not asked.result.ok and not self.allowed[`{asked.name}:{code}`] then
			if not (ASKS_AGAIN[code] and RETRIES[asked.name]) then
				self:problem(`refused: {asked.name} {self:show(asked.args)} -> {code}`)
			end
		end
	end
end

function Playthrough.show(_self: Bot, value: any): string
	if type(value) ~= "table" then
		return tostring(value)
	end
	local parts = {}
	for _, key in Table.sortedKeys(value) do
		local item = value[key]
		table.insert(parts, `{key}={if type(item) == "table" then `<{#item}>` else item}`)
	end
	return `\{{table.concat(parts, ", ")}\}`
end

-- Waits until every answer is here. Reports that go out a second later may still come.
function Playthrough.settle(self: Bot, seconds: number?)
	self.link:step(seconds or 0.2)
	for _ = 1, 400 do
		if self.client.open == 0 and #self.client.post == 0 then
			break
		end
		self.link:step(0.1)
	end
	if self.client.open > 0 then
		self:problem(`{self.client.requests[self.judged + 1].name} was never answered`)
	end
	self:judge()
end

-- Words that belong to a feature. None may be on screen while it is switched off.
local WORDS: { [string]: { string } } = {
	EVENTS = { "event" },
	ARENA = { "arena" },
	RAIDS = { "raid" },
	PETS = { "pet", "pets", "den" },
	AUCTION = { "auction" },
	SEASON_PASS = { "season", "premium" },
	COMBO_TRIALS = { "trials", "trial" },
	HERO_STORIES = { "hero stories", "hero story" },
	GIFTS = { "send a gift", "gift it", "gifts" },
	MARGINS = { "margins" },
	CODEX = { "codex" },
	PAID_SUMMON = { "paid gems" },
	SHOP_EXPANDED = { "vip", "3x speed" },
}

function Playthrough.hidden(self: Bot)
	local flags = self:app("App/Store").session.flags
	for _, line in self.page:texts() do
		local text = " " .. string.gsub(string.lower(line), "[%p%s]+", " ") .. " "
		for flag, words in WORDS do
			if not flags[flag] then
				for _, word in words do
					if string.find(text, ` {word} `, 1, true) then
						self:problem(`{flag} is off, but the screen says "{line}"`)
					end
				end
			end
		end
	end
end

-- Client and server have to agree on everything they both know.
function Playthrough.agree(self: Bot)
	local mine, theirs = self:profile(), self:saved()
	for _, key in Table.sortedKeys(theirs) do
		if not Table.equal(mine[key], theirs[key]) then
			self:problem(`client and server disagree about "{key}"`)
		end
	end
	if not Table.equal(self:app("App/Store").session.flags, self.link.sessions.ctx(self.client.player).flags) then
		self:problem("client and server disagree about flags")
	end
	for id, amount in theirs.wallet do
		if amount < 0 or amount % 1 ~= 0 then
			self:problem(`{id} is {amount}`)
		end
	end
end

-- The arrow must point at something that is there, open and tappable.
function Playthrough.guided(self: Bot)
	if self:screen() ~= "Home" or self:app("UI/Overlay").top() then
		return
	end
	local step = self:app("App/Guide").step()
	if not step then
		if self:has("Guide.Ring") then
			self:problem("the guide points at something although it is over")
		end
		return
	end
	if step.target == "" then
		return
	end
	local screen = string.match(step.target, "^Home%.(%w+)$")
	if not screen or not self:app("Screens").canOpen(screen) then
		self:problem(`the guide's step {step.step} points at {step.target}, which can't be opened`)
	elseif not self:has("Guide.Ring") then
		self:problem(`the guide's step {step.step} shows no ring at {step.target}`)
	end
end

-- Everything that must hold when nothing is on its way.
function Playthrough.check(self: Bot, layout: boolean?)
	self:settle()
	self:agree()
	self:hidden()
	self:guided()
	if layout ~= false then
		for _, line in self.page:problems() do
			local logged = string.sub(line, 1, 7) == "error: " or string.sub(line, 1, 9) == "warning: "
			-- Three screens wide on purpose: a tap beside the canvas ends an Ult cutscene too.
			local cutscene = string.find(line, "button off the canvas: .*%.CutsceneTap at ") ~= nil
			if not logged and not cutscene then
				self:problem(`{self:screen()}: {line}`)
			end
		end
	end
end

-- What may not grow when the same thing is done again and again.
export type Weight = { [string]: number }
function Playthrough.weigh(self: Bot): Weight
	local world = self.page.world
	local out: Weight = { instances = #world.gui:GetDescendants(), timers = #world.timers, server = 0 }
	out.server = self.link.time.waiting()
	for _, service in { "RunService", "UserInputService", "MarketplaceService", "GuiService" } do
		local count = 0
		local node = world.services[service]
		for _, value in node :: any do
			if type(value) == "table" and rawget(value, "list") then
				count += #value.list
			end
		end
		for _, bucket in { "signals", "changed" } do
			for _, value in (Instances.state(node) :: any)[bucket] do
				count += #value.list
			end
		end
		out[service] = count
	end
	local connections = 0
	for _, node in world.gui:GetDescendants() do
		for _, bucket in { "signals", "changed" } do
			for _, value in (Instances.state(node) :: any)[bucket] do
				connections += #value.list
			end
		end
	end
	out.connections = connections
	out.listeners = self.listening.count
	local clock = self:app("UI/Motion").clock
	out.loops, out.anims = #clock.onStep, #clock.anims
	return out
end

---------------------------------------------------------------------------
-- Doing
---------------------------------------------------------------------------

function Playthrough.wait(self: Bot, what: string, seconds: number, done: () -> any): any
	local deadline = self.link.time.clock() + seconds
	while true do
		local value = done()
		if value then
			return value
		elseif self.link.time.clock() >= deadline then
			error(
				`[{self.where}] waited {seconds} seconds for {what}. On screen: {table.concat(self.page:texts(), " / ")}`
			)
		end
		self.link:step(0.1)
	end
end

function Playthrough.tap(self: Bot, query: string)
	self.stats.taps += 1
	local ok, err = pcall(self.page.click, self.page, query)
	if not ok then
		error(`[{self.where}] {err}. On {self:screen()}: {table.concat(self.page:texts(), " / ")}`, 2)
	end
end

-- One that is impatient: the second tap lands on the same spot a moment later, on
-- whatever is there by then.
function Playthrough.doubleTap(self: Bot, query: string)
	local node = self:find(query) or error(`[{self.where}] nothing on screen called "{query}"`)
	local at, size = node.AbsolutePosition, node.AbsoluteSize
	local x, y = at.X + size.X / 2, at.Y + size.Y / 2
	self.stats.taps += 2
	for _ = 1, 2 do
		local hit = self.page:touch(x, y)
		if hit then
			Instances.fire(hit, "Activated", {}, 1)
		end
		self.link:step(Link.FRAME)
	end
	self.link:step(0.6)
end

-- Backspace, or B on a gamepad.
function Playthrough.back(self: Bot)
	self.page.world.services.UserInputService.InputBegan:Fire({
		KeyCode = Instances.Enum.KeyCode.Backspace,
		UserInputType = Instances.Enum.UserInputType.Keyboard,
	}, false)
	self.link:step(0.4)
end

function Playthrough.home(self: Bot)
	for _ = 1, 12 do
		if self:has("Scene.Skip") then
			self:scene(false)
		elseif self:has("Reveal.Skip") then
			self:tap("Reveal.Skip")
		elseif self:screen() == "Battle" then
			self:walkOut()
		elseif self:screen() == "Home" and not self:app("UI/Overlay").top() then
			return
		else
			self:back()
		end
	end
	error(`[{self.where}] back doesn't lead home from {self:screen()}`)
end

-- A story scene that is on screen now: reads it tap by tap, or skips it.
function Playthrough.scene(self: Bot, read: boolean)
	if not self:has("Scene.Skip") then
		return
	end
	self.stats.scenes += 1
	if not read then
		self:tap("Scene.Skip")
		return
	end
	for _ = 1, 200 do
		if not self:has("Scene.Skip") then
			return
		end
		self:tap("Scene.Tap")
	end
	error("the scene never ends")
end

---------------------------------------------------------------------------
-- Battles
---------------------------------------------------------------------------

export type Fight = {
	read: boolean?, -- read the scenes instead of skipping them
	double: boolean?, -- tap FIGHT and the rest twice
	stopAfter: number?, -- seconds: come back in the middle of it
}

-- In capitals, whatever the screen makes of them.
function Playthrough.label(self: Bot, query: string): string
	local node = self:find(query)
	if not node then
		return ""
	elseif Layout.TEXT[node.ClassName] and node.Text ~= "" then
		return string.upper(node.Text)
	end
	for _, inner in node:GetDescendants() do
		if inner:IsA("TextLabel") and inner.Text ~= "" then
			return string.upper(inner.Text)
		end
	end
	return ""
end

-- Everything that shows with one of these names on such a parent, in one walk: `has` makes the path
-- of every object each time, far too slow for once a frame.
local function named(self: Bot, wanted: { [string]: string }): { [string]: any }
	local found = {}
	local function walk(node: any)
		for _, child: any in (Instances.state(node) :: any).children do
			if child:IsA("GuiObject") and not child.Visible then
				continue
			end
			local name = child.Name
			if wanted[name] == node.Name then
				found[name] = child
			end
			walk(child)
		end
	end
	walk(self.page.world.gui)
	return found
end

-- What can come up during a battle, and what it hangs on.
local MOMENTS = {
	Scene = "Window", -- a story scene
	Credits = "Window",
	ChapterDone = "Over",
	Results = "Over",
	Counting = "Column",
	Trouble = "Column",
	Middle = "HudRoot", -- the HUD's buttons
	RunLost = "Over",
	Back = "Over", -- only there if the battle didn't start
}

-- From the moment the Battle screen opens until its results can be tapped. True if won.
function Playthrough.fight(self: Bot, options: Fight?): boolean
	local opts: Fight = options or {}
	self.stats.battles += 1
	local began = self.link.time.clock()
	local set = false
	while true do
		local spent = self.link.time.clock() - began
		if opts.stopAfter and spent >= opts.stopAfter then
			return false
		elseif spent > 900 then
			error(`[{self.where}] the battle never ends. On screen: {table.concat(self.page:texts(), " / ")}`)
		elseif self:screen() ~= "Battle" then
			error(`[{self.where}] the battle closed by itself, now on {self:screen()}`)
		end
		local at = named(self, MOMENTS)
		if at.Scene then
			self:scene(opts.read == true)
		elseif at.Credits then
			self:say("  the credits roll")
			self:check(false)
			self.link:step(5)
			self:tap("Credits.Skip")
		elseif at.ChapterDone then
			self.link:step(1)
			self:check()
			self:tap("ChapterDone.Continue")
		elseif at.Results and not at.Counting then
			if at.Trouble then
				self:problem(`a battle couldn't be paid out: {table.concat(self.page:texts(), " / ")}`)
			end
			break
		elseif at.RunLost or at.Back then
			self:problem(`the battle didn't start: {table.concat(self.page:texts(), " / ")}`)
			return false
		elseif not set and at.Middle then
			set = true
			if self:has("HudRoot.Middle.Auto") and self:label("HudRoot.Middle.Auto") ~= "AUTO ON" then
				self:tap("HudRoot.Middle.Auto")
			end
			if self:label("HudRoot.Middle.Speed") == "1X" then
				self:tap("HudRoot.Middle.Speed")
			end
		else
			self.link:step(BATTLE_FRAME, BATTLE_FRAME)
		end
	end
	self:check()
	local last = self.client.requests
	for i = #last, 1, -1 do
		if last[i].name == "Battle.finish" and last[i].result and last[i].result.ok then
			local won = last[i].result.data.won == true
			self.stats.wins += if won then 1 else 0
			return won
		end
	end
	return false
end

-- Leaves a battle that is going on through the pause menu, as a player would.
function Playthrough.walkOut(self: Bot)
	for _ = 1, 30 do
		if self:screen() ~= "Battle" then
			return
		elseif self:has("Scene.Skip") then
			self:scene(false)
		elseif self:has("Credits.Skip") then
			self:tap("Credits.Skip")
		elseif self:has("ChapterDone.Continue") then
			self:tap("ChapterDone.Continue")
		elseif self:has("Box.Body.Yes") then
			self:tap("Box.Body.Yes")
		elseif self:has("Box.Body.Leave") then
			self:tap("Box.Body.Leave")
		elseif self:has("Results.Buttons.Home") then
			self:tap("Results.Buttons.Home")
		elseif self:has("Results.Buttons.Go") then
			self:tap("Results.Buttons.Go")
		else
			self:back()
		end
	end
	error(`[{self.where}] can't get out of the battle: {table.concat(self.page:texts(), " / ")}`)
end

---------------------------------------------------------------------------
-- What a player does between battles
---------------------------------------------------------------------------

-- The tab or tile whose name ends like this, if it can be tapped.
function Playthrough.reach(self: Bot, ending: string): Spot?
	return self:buttons(function(path)
		return string.sub(path, -#ending) == ending
	end, true)[1]
end

-- Taps it if it is there. False if it isn't.
function Playthrough.try(self: Bot, ending: string): boolean
	local spot = self:reach(ending)
	if spot then
		self.stats.taps += 1
		Instances.fire(spot.node, "Activated", {}, 1)
		self.link:step(0.6)
	end
	return spot ~= nil
end

-- At home, with the Menu open if the button is in there.
function Playthrough.hub(self: Bot, button: string)
	self:home()
	if string.sub(button, 1, 5) == "Menu." then
		self:tap("Corner.Menu")
		self:settle(0.3)
	end
end

function Playthrough.open(self: Bot, button: string)
	self:hub(button)
	self:tap(button)
	self.stats.visits += 1
	self:check()
end

-- Levels, awakens and equips the whole team as far as the wallet goes.
function Playthrough.grow(self: Bot)
	self:open("Main.Heroes")
	if self:screen() == "Team" then
		self:tap("HeroTabs.Units")
	end
	local team = table.clone(self:profile().teams.presets[self:profile().teams.active].slots)
	for _, unitId in team do
		if self:profile().roster[unitId] == nil or not self:try(`.Unit_{unitId}`) then
			continue -- far down in the list
		end
		self:try("Tabs.level")
		if self:has("Area.Amount") then
			for _ = 1, 2 do
				if not string.find(self:label("Area.Amount") or "", "MAX", 1, true) then
					self:tap("Area.Amount")
				end
			end
			if self:label("Area.LevelUp") == "LEVEL UP" then
				self:doubleTap("Area.LevelUp")
			end
		end
		if self:try("Tabs.awaken") then
			for _ = 1, 5 do
				self:settle()
				if self:label("Area.Awaken") ~= "AWAKEN" then
					break
				end
				self:tap("Area.Awaken")
			end
		end
		if self:try("Tabs.gear") and self:has("Area.EquipBest") then
			self:tap("Area.EquipBest")
		end
		self:check()
	end
	self:home()
end

-- One summon with what is in the wallet; false if it isn't enough.
function Playthrough.summon(self: Bot, quit: boolean?): boolean
	self:open("Main.Summon")
	local p = self:profile()
	if p.wallet.FREE_GEMS < 1000 then
		self:home()
		return false
	end
	self:doubleTap("Pull.Pull10")
	if quit then
		return true -- the caller pulls the plug right now
	end
	self:wait("the summon", 20, function()
		return self:has("Reveal.Skip") or self:has("Reveal.Buttons")
	end)
	if self:has("Reveal.Skip") then
		self:tap("Reveal.Skip")
	end
	-- A Mythic has a scene of its own first.
	self:wait("the end of the summon", 60, function()
		return self:has("Reveal.Buttons")
	end)
	self:check()
	self:tap("Buttons.Done")
	self:home()
	return true
end

-- Collects everything that waits: quests, check-in, inbox.
function Playthrough.collect(self: Bot)
	local errands = {
		{ "Small.Quests", { "Tabs.daily", "Tabs.weekly", "Tabs.achievements" }, "ClaimAll" },
		{ "Menu.CheckIn", {}, "Claim" },
		{ "Small.Inbox", {}, "Claim" },
	}
	for _, errand: any in errands do
		self:hub(errand[1])
		if not self:has(errand[1]) then
			continue
		end
		self:tap(errand[1])
		self.stats.visits += 1
		self:check()
		local tabs = if #errand[2] > 0 then errand[2] else { "" }
		for _, tab in tabs do
			if tab ~= "" then
				self:try(tab)
			end
			for _ = 1, 10 do
				local spot = self:buttons(function(path)
					local name = string.match(path, "[^%.]+$") :: string
					return string.sub(name, 1, 5) == "Claim" or name == "Collect" or name == "Open"
				end, true)[1]
				if not spot then
					break
				end
				Instances.fire(spot.node, "Activated", {}, 1)
				self:settle(1)
				self:check()
				while self:app("UI/Overlay").top() do
					self:back()
				end
			end
		end
	end
	self:home()
end

-- After a defeat: does what the tip on the results says, and nothing else.
function Playthrough.tip(self: Bot)
	local text = ""
	for _, line in self.page:texts() do
		if string.find(line, "%a.*%a") and self:has("Column.Tip") then
			local tip = self:find("Column.Tip")
			for _, inner in tip:GetDescendants() do
				if inner:IsA("TextLabel") and #inner.Text > #text then
					text = inner.Text
				end
			end
			break
		end
	end
	self:say(`  lost {self.where}, tip: {text}`)
	if not self:has("Tip.Go") then
		self:problem("a defeat without a tip that leads anywhere")
		self:home()
		return
	end
	self:tap("Tip.Go")
	self:check()
	local screen = self:screen()
	if screen == "Units" then
		local before = self:profile().roster
		if not self:try("Area.LevelUp") and not self:try("Area.EquipBest") then
			self:try("Area.Awaken")
		end
		self:settle()
		if self:profile().roster == before then
			self:problem(`the tip after a defeat ("{text}") leads to {screen}, but nothing can be done there`)
		end
		self:home()
		self:grow()
	elseif screen == "Team" then
		self:tap("Bar.BuildChain")
		self:settle(12) -- tries every order, a few each frame
		self:home()
	elseif screen == "Stages" then
		self:scene(false)
		self:tap(if self:has("Detail.Repeat") then "Detail.Repeat" else "Detail.AutoNext")
		self:repeats(5)
		self:home()
		self:grow()
	else
		self:problem(`the tip after a defeat leads to {screen}`)
	end
end

-- A repeat run that was just started: lets it win a few times and stops it.
function Playthrough.repeats(self: Bot, wins: number)
	local from = self:profile().counters.life.values.BATTLES_WON or 0
	for _ = 1, 3000 do
		if (self:profile().counters.life.values.BATTLES_WON or 0) - from >= wins then
			break
		end
		self.link:step(BATTLE_FRAME, BATTLE_FRAME)
	end
	self.stats.battles += wins
	self.stats.wins += wins
	self:settle()
	if self:has("Results.Buttons.StopRun") then
		self:tap("Results.Buttons.StopRun")
	elseif self:has("Corner.Stop") then
		self:tap("Corner.Stop")
	end
	self:walkOut()
end

-- Does what the guide says, and nothing else, until it has nothing more to say.
function Playthrough.tour(self: Bot, each: ((step: string) -> ())?)
	local tries, last = 0, ""
	while true do
		self:home()
		self:check()
		local step = self:app("App/Guide").step()
		if not step then
			return
		end
		self.where = `guide {step.step}`
		if step.step == last then
			tries += 1
			if tries > 12 then
				error(`[{self.where}] doing what the guide says doesn't get past "{step.text}"`)
			end
		else
			tries, last = 0, step.step
			if each then
				each(step.step)
			end
			self:home()
		end
		local screen = string.match(step.target, "^Home%.(%w+)$")
		if screen == "Stages" and not step.look then
			self:tap("Main.Play")
			self:tap("Modes.STORY")
			self:scene(false)
			self:tap("Detail.Fight")
			if not self:fight() then
				self:tip()
			end
		elseif screen == "Summon" then
			if not self:summon() then
				self:problem(`the guide says "{step.text}" without the gems for it`)
			end
		elseif screen == "Units" and not step.look then
			self:grow()
		else
			local main = if screen == "Stages"
				then "Main.Play"
				elseif screen == "Team" then "Main.Heroes"
				else `Main.{screen}`
			self:tap(if self:has(main) then main else `Small.{screen}`)
			if screen == "Stages" then
				self:tap("Modes.STORY")
			end
			self:scene(false)
			self:check()
		end
	end
end

-- Buys the first thing on a shelf of the shop for Robux, as Studio lets one do without
-- paying. `quit`: the game is closed before the thank-you.
function Playthrough.buy(self: Bot, shelf: string, quit: boolean?): boolean
	self:open("Main.Shop")
	if not self:try(`.Tab{shelf}`) and self:try(".TabMORE") and self:try("Content.Section") then
		if not self:try(`.Section_{shelf}`) then
			self:back()
		end
	end
	local card = self:buttons(function(path)
		return string.find(path, "Content%.Cards%.") ~= nil
	end, true)[1]
	if not card then
		self:home()
		return false
	end
	Instances.fire(card.node, "Activated", {}, 1)
	self.link:step(0.6)
	self:check()
	local owned = Table.clone(self:saved().commerce)
	if not self:try("Actions.Buy") then
		self:home()
		return false
	end
	self.link:step(1)
	if self:has("Box.Body.Yes") then
		self:tap("Box.Body.Yes") -- "are you sure?"
	end
	if quit then
		self:rejoin(`right after buying from {shelf}`)
	else
		self:settle(2)
		self:check()
		self:try("Buttons.Done")
	end
	self:say(`  bought "{card.text}"`)
	if Table.equal(owned, self:saved().commerce) then
		self:problem(`bought "{card.text}", but nothing came of it`)
	end
	self:home()
	return true
end

-- Opens and closes a screen again and again. What it leaves behind is a leak.
function Playthrough.revisit(self: Bot, button: string, times: number)
	local function round()
		self:hub(button)
		self:tap(button)
		self:scene(false)
		self:settle(0.5)
		self:back()
		self:home()
	end
	round()
	round()
	self.link:step(6) -- toasts and reports
	local before = self:weigh()
	for _ = 1, times do
		round()
	end
	self.link:step(6)
	local after = self:weigh()
	for id, amount in after do
		-- Townsfolk and sparks come and go; what leaks comes with every visit.
		if amount - before[id] >= times then
			self:problem(`{button}, {times} visits: {id} went from {before[id]} to {amount}`)
		end
	end
end

---------------------------------------------------------------------------
-- The story
---------------------------------------------------------------------------

-- Changes how stages are played so that a whole game meets everything: which scenes
-- are read, where the game is closed, where fingers are quick.
export type Story = {
	to: string?, -- the last stage to win; default all of them
	read: ((stageId: string) -> boolean)?, -- read this stage's scenes; default skip
	awkward: ((stageId: string) -> string?)?, -- "battle", "scene", "back" or "double"
	won: ((stageId: string) -> ())?, -- after each, on the results or wherever it leaves off
	lost: (() -> ())?, -- get stronger; the battle is tried again
}

function Playthrough.nextStage(self: Bot): string?
	return StageRules.nextStory(self:profile())
end

-- From wherever we are, to the battle of the next stage the way the hub offers it.
local function toFight(self: Bot, stageId: string, read: boolean, double: boolean)
	self:open("Main.Play")
	self:tap("Modes.STORY")
	self:scene(read)
	local chosen = self:app("App/Router").current()
	if chosen ~= "Stages" then
		self:problem(`PLAY led to {chosen}`)
	end
	local stage: any = StageData.get(stageId)
	local title = self:label("Card.Title")
	if not string.find(title, `{stage.chapter}-{stage.index} `, 1, true) then
		self:problem(`PLAY shows "{title}" and not {stageId}`)
	end
	if double then
		self:doubleTap("Detail.Fight")
	else
		self:tap("Detail.Fight")
	end
end

function Playthrough.story(self: Bot, options: Story)
	local lost = 0
	while true do
		local stageId = self:nextStage()
		if not stageId then
			return
		end
		self.where = stageId
		local read = options.read ~= nil and options.read(stageId)
		local how = if options.awkward and lost == 0 then options.awkward(stageId) else nil
		local stage: any = StageData.get(stageId)
		-- NEXT goes on inside the Battle screen; else by way of the hub.
		if self:has("Results.Buttons.Next") and stage.index > 1 then
			if how == "double" then
				self:doubleTap("Results.Buttons.Next")
			else
				self:tap("Results.Buttons.Next")
			end
		else
			toFight(self, stageId, read, how == "double")
		end
		if how == "scene" then
			self:rejoin(`{stageId}, a second in`)
			toFight(self, stageId, read, false)
		elseif how == "battle" then
			self:fight({ stopAfter = 3, read = read })
			self:rejoin(`{stageId}, in the middle of the battle`)
			toFight(self, stageId, read, false)
		elseif how == "back" then
			self:fight({ stopAfter = 3, read = read })
			self:walkOut()
			self:check()
			toFight(self, stageId, read, false)
		end
		if self:fight({ read = read }) then
			lost = 0
			if self:nextStage() == stageId then
				self:problem(`{stageId} was won, but is still next`)
			end
			if options.won then
				options.won(stageId)
			end
			if stageId == options.to then
				return
			end
		else
			lost += 1
			self:say(`  lost {stageId}, power {self:saved().teams.presets[1].slots[1]}`)
			if lost > 3 or not options.lost then
				error(`[{stageId}] lost {lost} times`)
			end
			options.lost()
		end
	end
end

---------------------------------------------------------------------------
-- Everything besides the story
---------------------------------------------------------------------------

-- Opens a mode from PLAY. Hard difficulty lives inside Story.
function Playthrough.mode(self: Bot, id: string): boolean
	self:home()
	if not self:has("Main.Play") then
		return false
	end
	self:tap("Main.Play")
	if id == "HARD_MODE" then
		if not self:app("App/Unlocks").isOpen(id) then
			self:home()
			return false
		end
		self:tap("Modes.STORY")
		self:scene(false)
		self:tap("Place.Hard")
		self:check()
		self.stats.visits += 1
		return true
	end
	local card = self:reach(`Modes.{id}`)
	if not card or string.find(card.text, "Opens after", 1, true) then
		self:home()
		return false
	end
	self:tap(`Modes.{id}`)
	self:check()
	self.stats.visits += 1
	return true
end

-- Picks every move by hand: "AB1SB2" is Attack on B1, then Skill on B2. "S--" has no target.
local SLOTS = { A = "ATTACK", S = "SKILL", U = "ULT" }
function Playthrough.byHand(self: Bot, line: string)
	for at = 1, #line, 3 do
		local slot, target = SLOTS[string.sub(line, at, at)], string.sub(line, at + 1, at + 2)
		self:wait(`the turn to choose move {(at + 2) // 3}`, 60, function()
			-- Before "TAP A TARGET" or "TAP AGAIN" shows, a tap on a move does nothing.
			return string.find(self:label("Dock.Info"), "TAP ", 1, true) ~= nil or self:has("Results.Buttons")
		end)
		if self:has("Results.Buttons") then
			return
		end
		self:tap(`Dock.{slot}`)
		if target ~= "--" then
			self:tap(`Targets.{target}`)
		end
	end
end

-- Solves a Combo Trial with taps of its own on moves and targets, no Auto. For one
-- whose units already stand in the right order.
function Playthrough.solve(self: Bot, trialId: string)
	self:mode("TRIALS")
	self:try(`.Trial_{trialId}`)
	self:tap("Back.Start")
	self:byHand((TrialSolutions :: any)[trialId].line)
	self:wait("the end of the trial", 60, function()
		return self:has("Results.Buttons")
	end)
	self:settle(1)
	self:check()
	if not Trials.isSolved(self:profile(), trialId) then
		self:problem(`{trialId} was played as in TrialSolutions, but isn't solved`)
	end
	self:home()
end

-- One of everything the modes have to offer. Says which it could reach.
function Playthrough.modes(self: Bot, fights: number?): { string }
	local reached = {}
	local count = fights or 1
	local function went(id: string)
		table.insert(reached, id)
		self.where = id
	end
	-- Fights, and goes on with the main button as long as it likes.
	local function battles(buttons: { string })
		for i = 1, count do
			self:fight({ read = i == 1 })
			if i == count then
				break
			end
			local on = false
			for _, name in buttons do
				if self:has(`Results.Buttons.{name}`) then
					self:tap(`Results.Buttons.{name}`)
					on = true
					break
				end
			end
			if not on or self:screen() ~= "Battle" then
				break
			end
		end
		self:home()
	end

	for _, id in { "WAVES", "HARD_MODE" } do
		if self:mode(id) then
			went(id)
			self:scene(true)
			self:tap("Detail.Fight")
			battles({ "Next", "Restart", "Again" })
		end
	end
	if self:mode("TRIALS") then
		went("TRIALS")
		self:tap("Back.Start")
		battles({ "Next", "Retry" })
		self:solve("t1-03")
	end
	if self:mode("HERO_STORIES") then
		went("HERO_STORIES")
		self:tap("PlayNext")
		battles({ "Next", "Retry" })
	end
	if self:mode("MARGINS") then
		went("MARGINS")
		self:margins(3)
	end
	if self:mode("ARENA") then
		went("ARENA")
		self:wait("rivals", 20, function()
			return self:has("Rival1.Fight")
		end)
		self:check()
		self:tap("Rival1.Fight")
		battles({})
	end
	if self:mode("RAIDS") then
		went("RAIDS")
		self:raid(count > 1)
	end
	self:home()
	if self:mode("EVENTS") then
		went("EVENTS")
		self:check()
		if self:try("Body.Fight") then
			self:fight()
			self:home()
		end
	end
	for _, tile in { "Season", "Pets", "Auction" } do
		local button = if tile == "Pets"
			then "HeroTabs.Pets"
			elseif tile == "Auction" then "Small.Auction"
			else `Menu.{tile}`
		if tile == "Pets" then
			self:open("Main.Heroes")
		else
			self:hub(button)
		end
		if self:has(button) then
			self:tap(button)
			went(string.upper(tile))
			self.link:step(1)
			self:check()
			for _, button in { ".ClaimAll", ".Hatch" } do
				if self:try(button) then
					self:settle(3)
					self:check()
				end
			end
		end
	end
	self:home()
	if self:has("Main.Play") then
		self:tap("Main.Play")
		if self:try(".Codex") or self:try(".CODEX") then
			went("CODEX")
			for _, tab in { "Tabs.people", "Tabs.worlds", "Tabs.guide", "Tabs.goals" } do
				self:try(tab)
				self:check()
			end
			self:try(".Collect")
			self:settle(1)
		end
	end
	self:home()
	return reached
end

-- A run through The Margins: the first thing on every page, and the game closed in the
-- middle of the `quitAt`th fight.
function Playthrough.margins(self: Bot, quitAt: number?)
	local fights = 0
	for _ = 1, 120 do
		self:settle()
		if self:screen() == "Battle" then
			fights += 1
			if fights == quitAt then
				self:fight({ stopAfter = 3 })
				self:rejoin("in the middle of a fight in The Margins")
				if not self:mode("MARGINS") then
					self:problem("the way to The Margins is gone after coming back")
					return
				elseif not self:profile().margins.run then
					self:problem("the run is gone after coming back")
				end
			else
				self:fight()
				if not self:try("Buttons.GoOn") then
					self:tap("Buttons.Retry")
				end
			end
			continue
		end
		self:check()
		if self:has("NewRun") then
			break
		end
		local on = false
		for _, name in { ".Take1", ".GoOn", ".Heal", ".Option1", ".Option2", ".Option3", ".Go", ".Start" } do
			if self:try(name) then
				on = true
				break
			end
		end
		if not on then
			break
		end
	end
	self:say(`  The Margins: {fights} fights`)
	if self:has("NewRun") then
		self:tap("NewRun")
		self:check()
	else
		self:problem(`The Margins end nowhere: {table.concat(self.page:texts(), " / ")}`)
	end
	self:home()
end

-- Opens a raid alone, throws every team at it and sees it end. `quit`: the game is
-- closed in the first battle, which has to wait for the player.
function Playthrough.raid(self: Bot, quit: boolean?)
	self:try(".Open") -- the first one: Normal
	self:settle()
	self:check()
	self:tap("Start")
	self:settle()
	local fights = 0
	for _ = 1, 8 do
		self:check()
		if not self:has("Right.Attack") then
			break
		end
		self:tap("Right.Attack")
		if self:screen() ~= "Battle" then
			break
		end
		if quit and fights == 0 then
			self:fight({ stopAfter = 3 })
			self:rejoin("in the middle of a raid battle")
			if not self:mode("RAIDS") or not self:has("Right.Attack") then
				self:problem(`the raid is gone after coming back: {table.concat(self.page:texts(), " / ")}`)
				return
			end
			self:tap("Right.Attack")
		end
		self:fight()
		fights += 1
		self:tap("Results.Buttons.Raid")
		self:settle()
	end
	if self:try("Right.Done") then
		self:try("Box.Body.Yes")
		self:settle(1)
	end
	self:check()
	local room = self:app("App/Store").raid.room
	self:say(`  a raid of {fights} fights, now {room and room.phase}`)
	if fights == 0 or (room and room.phase ~= "OVER") then
		self:problem("a raid that nobody can finish")
	end
	self:try("Bottom.Next")
	self:settle()
	self:home()
end

---------------------------------------------------------------------------
-- Tapping everything
---------------------------------------------------------------------------

export type Crawl = {
	depth: number?, -- how many windows and screens deep; default 3
	same: number?, -- how many of a row of similar buttons; default 2
	seen: { [string]: number }?, -- shared between crawls: what was tapped already
	skip: { [string]: boolean }?, -- names of buttons to leave alone
	most: number?, -- taps
}

-- Tiles of one list are the same button: "Unit_iron_monk" and "Unit_x", "Goal1" and "Goal2".
local function kindOf(path: string): string
	local name = string.match(path, "[^%.]+$") :: string
	local where = string.sub(path, 1, #path - #name)
	name = string.gsub(string.gsub(name, "_.*$", "_"), "%d+", "#")
	return string.gsub(where, "%d+", "#") .. name
end

-- Opens the place again with `enter` and taps every button there once; whatever
-- opens is searched too. Do this on a copy of the save: it buys, sells and skips.
function Playthrough.crawl(self: Bot, enter: () -> (), options: Crawl?)
	local opts: Crawl = options or {}
	local seen = opts.seen or {}
	local left = opts.most or 1000
	local same = opts.same or 2

	-- Where the crawl is: the screen, and the window on it. Being led back to a place
	-- it came through is no reason to go deeper.
	local stack: { string } = {}
	local function place(): string
		return `{self:screen()} {self:label("Box.TitlePlate")} {self:app("UI/Overlay").top() ~= nil}`
	end

	local function visit(reach: () -> (), depth: number)
		local here = place()
		table.insert(stack, here)
		while left > 0 and place() == here do
			local prefix = `{self:screen()} {self:label("Box.TitlePlate")}`
			local target = self:buttons(function(path)
				local name = string.match(path, "[^%.]+$") :: string
				return (seen[`{prefix} {kindOf(path)}`] or 0) < same
					and not (opts.skip and opts.skip[name])
					and not seen[`{prefix} {path}`]
			end, true)[1]
			if not target then
				break
			end
			left -= 1
			local kind = `{prefix} {kindOf(target.path)}`
			seen[kind], seen[`{prefix} {target.path}`] = (seen[kind] or 0) + 1, 1
			local before = self:screen()
			local Overlay = self:app("UI/Overlay")
			local window = Overlay.top()
			self.where = `{before} > {target.path}`
			self:say(`    tap {self.where} "{target.text}"`)
			local at = target.node.AbsolutePosition
			self.stats.taps += 1
			Instances.fire(target.node, "Activated", { Position = at, KeyCode = "Unknown" }, 1)
			self.link:step(0.7)
			self:check(self:screen() ~= "Battle")
			if self:screen() == "Battle" then
				self.link:step(3)
				self:walkOut()
				self:check()
				reach()
			elseif self:screen() ~= before or Overlay.top() ~= window then
				if depth > 1 and not table.find(stack, place()) then
					local path = target.path
					visit(function()
						reach()
						local again = self:buttons(function(other)
							return other == path
						end, true)[1]
						if again then
							Instances.fire(again.node, "Activated", { Position = at, KeyCode = "Unknown" }, 1)
							self.link:step(0.7)
						end
					end, depth - 1)
				end
				reach()
			end
		end
		table.remove(stack)
	end
	enter()
	visit(enter, opts.depth or 3)
end

return Playthrough
