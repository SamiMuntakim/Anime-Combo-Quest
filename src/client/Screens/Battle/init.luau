--!strict
-- A battle from start to pay-out: ask the server for a ticket, play it here,
-- send the moves back, show what it paid and what to do next. AGAIN, NEXT and
-- runs start the next battle without leaving the screen: a repeat run stays on its
-- stage, an Auto Next run goes on to the next one until a defeat. Battles that
-- aren't stages (Arena) go through Modes. A story stage may have a scene before
-- its first fight and one after its first win (App/Story), and so may a mode's battle.
-- Params: stageId, repeating (start a repeat run), autoNext (start an Auto Next run).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bar = require("@self/Bar")
local BattleStats = require("../Battle/BattleStats")
local Beaten = require("@self/Beaten")
local ChapterDone = require("@self/ChapterDone")
local Credits = require("./Stages/Credits")
local Drop = require("@self/Drop")
local Goals = require("@self/Goals")
local Guide = require("./Codex/Guide")
local Hint = require("@self/Hint")
local Info = require("./Stages/Info")
local Kit = require("../UI")
local Modes = require("@self/Modes")
local Net = require("../App/Net")
local Prices = require("../App/Prices")
local QuestNews = require("@self/QuestNews")
local Recorder = require("@self/Recorder")
local Rematch = require("../App/Rematch")
local Results = require("@self/Results")
local ReviveButton = require("@self/ReviveButton")
local Rig = require("@self/Rig")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Sprites = require("../Battle/Sprites")
local Store = require("../App/Store")
local Story = require("../App/Story")
local Text = require("../App/Text")
local Tips = require("@self/Tips")
local Unlocks = require("../App/Unlocks")

local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)
local StageData = require(ReplicatedStorage.Shared.Data.Stages)
local Stages = require(ReplicatedStorage.Shared.Meta.Domains.Stages)
local StoryRules = require(ReplicatedStorage.Shared.Meta.Domains.Story)
local Teams = require(ReplicatedStorage.Shared.Meta.Domains.Teams)

local SLACK = 0.4 -- seconds on top of the server's shortest battle
local RETRIES = 5
-- Answers that sort themselves out if we ask again a moment later.
local WAIT_FOR: { [string]: number } = { TOO_FAST = 1.5, RATE_LIMITED = 1.2, BUSY = 0.6 }
-- The battle itself is fine; only the answer got lost.
local LOST = { TIMEOUT = true, NOT_READY = true, TRY_AGAIN = true, INTERNAL = true }
local SEND_TRIES = 3 -- for a finished battle whose answer got lost, before the player is asked
local SEND_PAUSE = 2 -- seconds between them
local RUN_PAUSE = 3 -- seconds to look at the rewards
local DECIDED_PAUSE = 0.7 -- seconds to take in the hit that decided a mode's battle

local PLATE_SECONDS = 1.2 -- the name of the stage stays
local PLATE_FAST = 0.8 -- at 2x and 3x
local PLATE_OUT = 0.2

-- "1-5 THUNDER PASS" sweeps in while the fighters take their places. `note` is
-- a line below it. Yields until it is gone, so that it never covers a move.
local function announce(parent: Frame, title: string, tone: string, note: string?)
	local root = Kit.group(parent, {
		Name = "Announce",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(480, 200),
		Size = UDim2.fromOffset(620, 84),
		ZIndex = 6,
	})
	Kit.slant(root, {
		tone = tone,
		width = 620,
		height = 84,
		lip = 2,
	}, { Name = "Plate", ZIndex = 0 })
	Kit.heading(root, string.upper(title), {
		Position = UDim2.fromOffset(50, if note then 6 else 0),
		Size = UDim2.new(1, -100, 0, if note then 46 else 80),
		TextSize = Kit.Theme.HEADING,
		fit = true,
	})
	if note then
		Kit.heading(root, note, {
			Name = "Note",
			Position = UDim2.fromOffset(40, 50),
			Size = UDim2.new(1, -80, 0, 22),
			TextSize = Kit.Theme.SMALL,
			TextColor3 = Kit.Theme.GOLD,
		})
	end
	Kit.Motion.slide(root, -700, 0, 0.25)
	task.wait(if Rig.speed > 1 then PLATE_FAST else PLATE_SECONDS)
	if root.Parent then
		Kit.Motion.slide(root, 0, 0, 0)
		Kit.Motion.run(root, "position", PLATE_OUT, "inQuad", function(a)
			root.Position = UDim2.fromOffset(480 + 900 * a, 200)
		end, function()
			root:Destroy()
		end)
		task.wait(PLATE_OUT)
	end
end

-- After a replay there is nothing to count: who won, and where to go.
local function curtain(parent: Frame, text: string, choices: { Results.Choice })
	local shade = Kit.panel(parent, {
		Name = "Curtain",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(500, 210),
		title = "THE END",
	})
	Kit.body(shade, text, {
		Name = "Winner",
		Position = UDim2.fromOffset(20, 46),
		Size = UDim2.new(1, -40, 0, 60),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		fit = true,
	})
	local row = Kit.stack(shade, {
		Position = UDim2.fromOffset(16, 128),
		Size = UDim2.new(1, -32, 0, 60),
		across = true,
		alignX = "Center",
		gap = 10,
	})
	for i, choice in choices do
		Kit.button(row, {
			Name = choice.name,
			Size = UDim2.fromOffset(if choice.main then 220 else 108, 60),
			LayoutOrder = i,
			text = choice.text,
			textSize = if choice.main then Kit.Theme.LABEL else Kit.Theme.SMALL,
			kind = if choice.main then "primary" else "secondary",
			onPress = choice.onPress,
		})
	end
	Kit.Motion.pop(shade, 0.8)
end

local function newRun(onward: boolean): Results.Run
	return { onward = onward, auto = true, wins = 0, resources = {}, gear = 0, tokens = 0 }
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Battle", Size = UDim2.fromScale(1, 1) })
	local rig = Rig.mount(root)
	local over = Kit.group(root, { Name = "Over", Size = UDim2.fromScale(1, 1), ZIndex = 5 })

	local open = true
	local generation = 0 -- goes up when a battle starts or is left; older threads stop
	local live: Recorder.Recorder? = nil -- not settled yet
	local ticket: Protocol.BattleTicket? = nil -- what `live` was started from
	local mode: Modes.Mode? = nil -- nil for stages
	local watching = false -- a replay
	local results: Results.Results? = nil
	local fought = false -- to the end
	local run: Results.Run? = nil
	local stars: Goals.Goals? = nil -- of the story stage being fought
	local stopCountdown: (() -> ())? = nil
	local bar: Bar.Bar
	local fight: (stageId: string) -> ()

	if ctx.params.repeating or ctx.params.autoNext then
		run = newRun(ctx.params.autoNext == true)
	end

	-- Asks again when the server only needs a moment.
	local function ask(name: string, args: { [string]: any }): any
		local mine = generation
		local result
		for _ = 1, RETRIES do
			result = Net.request(name, args)
			local pause = if result.ok then nil else WAIT_FOR[result.err]
			if not pause or generation ~= mine then
				break
			end
			task.wait(pause)
		end
		return result
	end

	local function start(stageId: string)
		task.spawn(fight, stageId)
	end

	local function endRun()
		if stopCountdown then
			stopCountdown()
			stopCountdown = nil
		end
		run = nil
		bar.setRepeat(nil)
	end

	---------------------------------------------------------------------------
	-- Pause
	---------------------------------------------------------------------------

	local pauseMenu: () -> ()
	local guard: Kit.Window? = nil

	-- Going back (Backspace, or B on a gamepad) closes the top window. An unseen
	-- one waits here during a battle, so back pauses instead of leaving.
	local function setGuard(on: boolean)
		local old = guard
		guard = nil
		if old then
			old.close()
		end
		if on then
			local window: Kit.Window
			window = Kit.window({
				size = Vector2.new(100, 100),
				onClose = function()
					if guard == window then
						guard = nil
						task.defer(pauseMenu) -- everything closes at once when the screen changes
					end
				end,
			})
			window.root.Visible = false
			guard = window
		end
	end

	local function resume()
		if open and live and not results then
			rig.clock.timeScale = Rig.speed
			setGuard(true)
		end
	end

	-- Settings over the waiting battle, from the pause menu and back to it.
	local function settings()
		if not open or not live or results then
			return
		end
		rig.clock.timeScale = 0
		setGuard(false)
		Router.modal("Settings", {
			inBattle = true,
			onClosed = function()
				if open then
					Rig.applySettings(rig)
				end
				task.defer(pauseMenu)
			end,
		}, Vector2.new(920, 480))
	end

	function pauseMenu()
		if not open or not live or results then
			return
		end
		rig.clock.timeScale = 0
		setGuard(false)
		local stage = Info.find(ctx.params.stageId)
		local first = stage ~= nil and stage.kind == "PROLOGUE"
		local wave = stage ~= nil and stage.kind == "WAVE" and stage.index :: number > 1
		local special = mode
		local cost = if special
			then special.leaveCost(ticket :: Protocol.BattleTicket)
			elseif wave then "This ends your run. You can start again from your last checkpoint."
			else nil
		local chosen: (() -> ())? = nil
		local wide = if stars then 300 else 0 -- room for the star goals beside the buttons
		local window = Kit.window({
			title = "PAUSED",
			size = Vector2.new(380 + wide, if first or wave or (special and not special.restart) then 360 else 432),
			onClose = function()
				task.defer(chosen or resume)
			end,
		})
		if stars then
			stars:panel(window.body, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromOffset(wide - 16, 250),
			})
		end
		local y = 0
		local function add(name: string, text: string, kind: string, onPress: () -> ())
			Kit.button(window.body, {
				Name = name,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, -wide, 0, 60),
				text = text,
				kind = kind,
				onPress = onPress,
			})
			y += 70
		end
		add("Resume", if watching then "KEEP WATCHING" else "KEEP FIGHTING", "primary", function()
			window.close()
		end)
		add("Guide", "HOW FIGHTS WORK", "secondary", function()
			chosen = function()
				Guide.window(nil, function()
					task.defer(pauseMenu)
				end)
			end
			window.close()
		end)
		add("Settings", "SETTINGS", "secondary", function()
			chosen = settings
			window.close()
		end)
		if not wave and (not special or special.restart) then
			add("Restart", "START OVER", "secondary", function()
				chosen = function()
					if open then
						start(ctx.params.stageId)
					end
				end
				window.close()
			end)
		end
		if not first then
			add("Leave", "LEAVE", "quiet", function()
				chosen = function()
					if not open then
						return
					end
					local leave = (special and not cost)
						or Kit.confirm({
							title = "LEAVE BATTLE?",
							text = cost or "This fight won't count. You can start it again any time.",
							yes = "LEAVE",
							no = "KEEP FIGHTING",
							danger = true,
						})
					if leave and open then
						Router.back()
					else
						resume()
					end
				end
				window.close()
			end)
		end
	end

	---------------------------------------------------------------------------
	-- After the battle
	---------------------------------------------------------------------------

	local function go(id: string, params: { [string]: any }?)
		endRun()
		if not Rematch.leave(id, params) then
			Router.home()
		end
	end
	local function toTeam()
		go("Team")
	end

	local HOME: Results.Choice = { name = "Home", text = "HOME", width = 92, onPress = Router.home }
	local TEAM: Results.Choice = { name = "Team", text = "TEAM", width = 92, onPress = toTeam }

	-- `first`: this stage was won for the first time.
	local function choices(stage: StageData.StageDef, won: boolean, first: boolean?): { Results.Choice }
		local function again(main: boolean): Results.Choice
			return {
				name = "Again",
				text = "AGAIN",
				main = main,
				width = if main then nil else 98, -- so that the longest row fits
				icon = if main then "PLAY" else nil,
				onPress = function()
					start(stage.id)
				end,
			}
		end
		if stage.kind == "PROLOGUE" then
			if not won then
				return { again(true) }
			end
			return {
				{ name = "Go", text = "LET'S GO!", main = true, note = "To the town", onPress = Router.home },
			}
		elseif stage.kind == "DUMMY" then
			return {
				{ name = "Team", text = "MY TEAM", main = true, icon = "TEAM", onPress = toTeam },
				again(false),
				HOME,
			}
		end

		local out: { Results.Choice } = {}
		local stays = run ~= nil and not run.onward
		local nextId = if won and not stays then Info.after(stage) else nil
		local nextStage = if nextId then Info.find(nextId) else nil
		if nextId and nextStage then
			local waves, story = nextStage.kind == "WAVE", stage.kind == "STORY"
			local leaves = story and nextStage.chapter ~= stage.chapter -- to look around first
			table.insert(out, {
				name = "Next",
				text = if leaves and waves
					then "THE WAVES"
					elseif leaves then "NEXT WORLD"
					elseif waves then "NEXT WAVE"
					else "NEXT STAGE",
				note = if leaves and not waves then StageData.chapterOf(nextStage).name else Info.title(nextStage),
				main = true,
				onPress = function()
					if leaves and not run then
						go("Stages", { stageId = nextId })
					else
						start(nextId)
					end
				end,
			})
		end
		if Stages.unlocked(Store.profile, stage) then
			table.insert(out, again(#out == 0))
		elseif stage.kind == "WAVE" and not won then
			-- A loss ends the run: back to the last checkpoint.
			local from = Info.find(Info.wave()) :: StageData.StageDef
			table.insert(out, {
				name = "Restart",
				text = "TRY AGAIN",
				note = `From wave {from.index}`,
				main = true,
				icon = "PLAY",
				onPress = function()
					start(from.id)
				end,
			})
		end
		if stage.kind == "WAVE" and not won then
			local mine = generation
			local revive = ReviveButton.choice(function()
				return open and generation == mine
			end, function(wave)
				start(`wave-{wave}`)
			end)
			if revive then
				table.insert(out, revive)
			end
		end
		if won and run then
			table.insert(out, {
				name = "StopRun",
				text = "STOP",
				note = if run.onward then "Auto Next is on" else "Repeat is on",
				width = 132,
				onPress = function()
					endRun()
					ctx.params.repeating, ctx.params.autoNext = nil, nil
					(results :: Results.Results).setChoices(choices(stage, true, first))
				end,
			})
		elseif won then
			-- One kind of run at a time, so that there is less to read: on from a new stage, the
			-- same one again after a replay. Neither after the very first stage.
			local wave = stage.kind == "WAVE"
			local onwardId = if (first or wave) and stage.id ~= StageData.chapters[1].stages[1]
				then Info.onward(stage)
				else nil
			if onwardId then
				table.insert(out, {
					name = "AutoNext",
					text = "AUTO NEXT",
					note = "Until you lose",
					width = 120,
					onPress = function()
						run = newRun(true)
						start(onwardId)
					end,
				})
			end
			if not wave and not first and Info.cleared(stage) then
				table.insert(out, {
					name = "Repeat",
					text = "REPEAT",
					note = "Until I stop",
					width = 116,
					onPress = function()
						run = newRun(false)
						start(stage.id)
					end,
				})
			end
		end
		table.insert(out, TEAM)
		if won and stage.kind == "STORY" then
			-- On this chapter's map, at the next stage if it is on there. Home is one step back.
			local here = nextStage and nextStage.kind == "STORY" and nextStage.chapter == stage.chapter
			table.insert(out, {
				name = "Map",
				text = "MAP",
				width = 92,
				onPress = function()
					go("Stages", { stageId = if here then nextId else stage.id })
				end,
			})
		else
			table.insert(out, HOME)
		end
		return out
	end

	-- The server counted the run's next wave as lost before it began: the same
	-- ways on as after any lost wave.
	local function runLost(stage: StageData.StageDef, mine: number)
		local shade: Frame? = nil
		local function draw()
			if shade then
				shade:Destroy()
			end
			local panel = Kit.panel(over, {
				Name = "RunLost",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(460, 260),
			})
			shade = panel
			Kit.empty(
				panel,
				{ icon = "WAVES", title = "RUN OVER", text = Text.error("WAVE_SPENT"), Size = UDim2.new(1, 0, 1, -76) }
			)
			local row = Kit.stack(panel, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -16),
				Size = UDim2.new(1, -32, 0, 60),
				across = true,
				alignX = "Center",
				gap = 10,
			})
			for i, choice in choices(stage, false) do
				if choice.name == "Restart" or choice.name == "Revive" then
					Kit.button(row, {
						Name = choice.name,
						Size = UDim2.fromOffset(if choice.main then 220 else 132, 60),
						LayoutOrder = i,
						text = choice.text,
						note = choice.note,
						kind = if choice.main then "primary" else "secondary",
						onPress = choice.onPress,
					})
				end
			end
		end
		draw()
		Kit.iconButton(over, "ARROW_LEFT", {
			Name = "Back",
			Position = UDim2.fromOffset(62, 8),
			onPress = Router.back,
		})
		local stop: () -> ()
		stop = Prices.changed:connect(function()
			if open and generation == mine then
				draw()
			else
				stop()
			end
		end)
		ReviveButton.load()
	end

	-- Tells the server how it went, not sooner than it could have. It remembers what it
	-- answered and pays once, so a lost answer can be asked for again.
	local function send(battle: Recorder.Recorder, startedAt: number): any
		local early = battle:minSeconds() + SLACK - (os.clock() - startedAt)
		if early > 0 then
			task.wait(early)
		end
		local mine = generation
		local result
		for try = 1, SEND_TRIES do
			result = ask("Battle.finish", { battleId = battle.battleId, inputs = battle.inputs })
			if generation ~= mine or result.ok or not LOST[result.err] or try == SEND_TRIES then
				break
			end
			local page = results
			if page and live then
				page.setChoices({ HOME }) -- nobody is stuck here meanwhile
			end
			task.wait(SEND_PAUSE)
			if generation ~= mine then
				break
			end
		end
		return result
	end

	-- `stage` is nil in a mode's battle. `sent` is the answer to come, if it was
	-- asked for already.
	local function payOut(
		battle: Recorder.Recorder,
		stage: StageData.StageDef?,
		startedAt: number,
		mine: number,
		sent: { answer: any }?
	)
		local page = results :: Results.Results
		if sent then
			while sent.answer == nil and generation == mine do
				task.wait(0.1)
			end
		end
		local result = if sent then sent.answer else send(battle, startedAt)
		if generation ~= mine then
			return
		end
		if not result.ok then
			local lost = LOST[result.err] == true
			if not lost then
				endRun() -- TRY AGAIN goes on with it otherwise
				live = nil
			end
			page.trouble(
				if lost
					then "We lost the connection to the server. Your battle is safe: try sending it again."
					else Text.error(result.err),
				{
					{
						name = "Retry",
						text = if lost or stage then "TRY AGAIN" else "BACK",
						main = true,
						onPress = function()
							if lost then
								page.wait()
								task.spawn(payOut, battle, stage, startedAt, mine, nil)
							elseif stage then
								start(stage.id)
							else
								Router.back()
							end
						end,
					},
					HOME,
				}
			)
			return
		end
		live = nil
		local data = result.data
		if not stage then
			page.fill(data, (mode :: Modes.Mode).choices(ticket :: Protocol.BattleTicket, data, start))
			return
		end
		Rematch.ended(stage, data.won, Info.after(stage))
		local held = run
		if held and data.won then
			held.wins += 1
			local got = data.granted or {}
			for id, amount in got.resources or {} do
				held.resources[id] = (held.resources[id] or 0) + amount
			end
			held.gear += #(got.gear or {})
			held.tokens += got.eventTokens or 0
		elseif held then
			endRun() -- runs on until a defeat
		end
		-- An Auto Next run goes on whatever the stages pay. A repeat run stops by itself
		-- once its stage pays nothing more today.
		local nextId = if not held or not data.won
			then nil
			elseif held.onward then Info.onward(stage)
			elseif data.share ~= 0 then stage.id
			else nil
		if held and held.onward and not nextId then
			endRun() -- that was the last one
		end
		page.fill(data, choices(stage, data.won, data.firstClear), held)
		if data.firstClear and stage.kind == "STORY" then
			local last = stage.index == #StageData.chapterOf(stage).stages
			local item = Unlocks.at(stage.id)
			if last and stage.hard then
				Kit.Sound.play("chapter")
			elseif item and not last then -- a chapter's last boss had a page of its own
				page.news(item, function()
					go(item.screen, if item.params then item.params() else nil)
				end)
			end
		end
		-- Before the player walks into a stage that is too hard for the team.
		if data.won and not run and stage.kind == "STORY" and page.free() then
			local after = Info.after(stage)
			local ahead = if after then Info.find(after) else nil
			local tip = if ahead
					and ahead.kind == "STORY"
					and not Info.cleared(ahead)
				then Tips.beforeHardStage(Store.profile, Teams.active(Store.profile).slots, ahead)
				else nil
			if ahead and tip then
				page.offer({
					icon = "ARROW_UP",
					title = `{ahead.chapter}-{ahead.index} IS TOUGH. GET STRONGER!`,
					text = tip.text,
					button = tip.button or "SHOW ME",
				}, function()
					go(tip.screen or "Units", tip.params)
				end)
			end
		end
		if stage.kind == "WAVE" and not data.won then
			-- Its price may still be on the way.
			local stop: () -> ()
			stop = Prices.changed:connect(function()
				if open and generation == mine then
					page.setChoices(choices(stage, false))
				else
					stop()
				end
			end)
			ReviveButton.load()
		end
		-- Gear from this very fight that somebody on the team should wear.
		if data.won and not run and page.free() then
			Drop.offer(page, Teams.active(Store.profile).slots, data.granted)
		end
		if not data.won and stage.kind ~= "DUMMY" and stage.kind ~= "PROLOGUE" then
			local slots = Teams.active(Store.profile).slots
			local tip = Tips.afterDefeat(Store.profile, slots)
			page.tip(tip, function()
				go(tip.screen or "Stages", tip.params)
			end)
			local reason = Beaten.why(rig.player.stats, battle.state)
			if reason then
				page.reason(reason)
			end
		end
		-- Quests are finished in battles, so their rewards can be collected here.
		if data.won then
			QuestNews.show(page, run ~= nil)
		end
		if nextId then
			stopCountdown = page.countdown(RUN_PAUSE, function()
				start(nextId)
			end)
		end
	end

	---------------------------------------------------------------------------
	-- The battle
	---------------------------------------------------------------------------

	function fight(stageId: string)
		if stopCountdown then
			stopCountdown()
			stopCountdown = nil
		end
		generation += 1
		local mine = generation
		ctx.params.stageId = stageId
		over:ClearAllChildren()
		results, live, fought = nil, nil, false
		if stars then
			stars:destroy()
			stars = nil
		end
		local special = Modes.find(stageId)
		mode, ticket = special, nil
		setGuard(false)
		bar.root.Visible = false
		local stage = Info.find(stageId)
		local place: Modes.Place = if special and special.place
			then special.place(stageId)
			else {
				like = stageId,
				boss = stage ~= nil and stage.boss,
				tint = (if stage then stage.tint elseif special then special.tint else nil) :: any,
			}
		Kit.Music.battle(place.like, place.boss)
		local arrive = Rig.reset(rig, place.like, place.tint, stage ~= nil and stage.team == nil)
		rig.hud.root.Visible = false
		if special and special.before then
			special.before(stageId)
		elseif stage and not (run and not run.onward) then
			Story.tell(StoryRules.before(Store.profile, stage))
		end
		if generation ~= mine then
			return
		end
		local loading = Kit.group(over, { Name = "Waiting", Size = UDim2.fromScale(1, 1) })
		Kit.loading(loading, { text = "GET READY" })

		local tape = if special and special.tape then special.tape(stageId) else nil
		local answer = if tape then { ok = true, data = tape.ticket } else ask("Battle.begin", { stageId = stageId })
		if generation ~= mine then
			return -- the server drops a ticket when the next one is made
		end
		if answer.ok and (stage or special) then
			Rig.load(rig, answer.data, if special then answer.data.mode.skins else nil)
			if generation ~= mine then
				return
			end
		end
		loading:Destroy()
		watching = tape ~= nil
		rig.hud.autoButton.hit.Visible = not watching
		if not answer.ok or not (stage or special) then
			endRun()
			local code = if answer.ok then "UNKNOWN_STAGE" else answer.err
			if code == "WAVE_SPENT" and stage then
				runLost(stage, mine)
				return
			end
			local leave = special ~= nil and not LOST[code]
			local empty = code == "EMPTY_TEAM"
			local shade = Kit.panel(over, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(460, 260),
			})
			Kit.empty(shade, {
				icon = "INFO",
				title = "NOT YET",
				text = Text.error(code),
				button = if empty then "MY TEAM" elseif leave then "BACK" else "TRY AGAIN",
				onPress = function()
					if empty then
						go("Team")
					elseif leave then
						Router.back()
					else
						start(stageId)
					end
				end,
			})
			Kit.iconButton(over, "ARROW_LEFT", {
				Name = "Back",
				Position = UDim2.fromOffset(62, 8),
				onPress = Router.back,
			})
			return
		end

		local startedAt = os.clock()
		local battle = Recorder.new(answer.data)
		live, ticket = battle, answer.data
		if special then
			arrive = Rig.wear(rig, answer.data.mode.skins)
		end
		bar.root.Visible = true
		rig.hud.root.Visible = true
		bar.setRepeat(if run then run.wins else nil)
		setGuard(true)

		local title = if stage then Info.title(stage) else (special :: Modes.Mode).title(answer.data)
		local comboBefore = Store.profile.counters.life.values.MAX_COMBO_REACHED or 0
		local view: Results.View? = nil
		local following: Modes.Follow? = nil
		local stung: boolean? = nil -- which closing song played already
		local function look(won: boolean, stats: BattleStats.BattleStats)
			local team = {}
			local own = Teams.active(Store.profile).slots
			for i, snapshot in answer.data.teamA do
				local unit = if table.find(own, snapshot.defId) then Store.profile.roster[snapshot.defId] else nil
				local skin = if special then answer.data.mode.skins["A" .. i] elseif unit then unit.skin else nil
				team[i] = { id = "A" .. i, unitId = snapshot.defId, skin = skin }
			end
			view = {
				stage = stage,
				title = title,
				won = won,
				headline = if special and special.headline then special.headline(won) else nil,
				plain = special ~= nil and special.plain,
				stats = stats,
				comboBefore = comboBefore,
				team = team,
				extra = if special
					then function(parent, data, x, y, width)
						return (special :: Modes.Mode).result(parent, answer.data, data, x, y, width)
					end
					else nil,
			}
		end
		rig.hud.onResult = function(text: string, stats: BattleStats.BattleStats)
			stung = text == "VICTORY"
			look(stung == true, stats)
		end

		-- The units first, then the name of the stage, then whatever they open with.
		local opening = battle:step(nil)
		rig.player:play({ table.remove(opening, 1) :: any })
		arrive()
		rig.controls:setActors(rig.player.actors)
		rig.controls.state = battle.state -- so a fighter can be looked up before the first turn
		-- A run plays itself; in Auto Next, a player who turned Auto off keeps choosing. The very first fight waits for the player, who can still
		-- turn Auto on; the setting stays as it is for the battles after it.
		local first = stage ~= nil and stage.kind == "PROLOGUE"
		bar.setAuto(if run then run.auto else (Store.profile.settings.autoBattle and not first))
		if special and special.follow then
			following = special.follow(over, answer.data)
			-- It is about the player's own moves, or there are none to make.
			bar.setAuto(false)
			rig.hud.autoButton.hit.Visible = not (following :: Modes.Follow).alone
		end
		-- Not each time on the same stage or from wave to wave: the player knows where they are.
		if not (run and run.wins > 0 and (not run.onward or (stage and stage.kind == "WAVE"))) then
			if stage then
				local boss = stage.boss
				if boss then
					Kit.Sound.play("phase")
				end
				announce(over, title, if boss then "red" else "blue", if boss then "BOSS FIGHT" else nil)
			else
				announce(over, title, "violet", (special :: Modes.Mode).note(answer.data))
			end
			if generation ~= mine then
				return
			end
		end
		rig.player:play(opening)
		if generation ~= mine then
			return
		end
		local tipped = 0
		if stage and not Info.cleared(stage) and not Store.profile.ftue.skipped then
			tipped = Hint.tip(over, stage.id)
			Hint.arrow(over, rig, stage.id)
		end
		-- Nothing to go for once all three stars are won.
		if stage and stage.star and not (run and not run.onward) and Stages.stars(Store.profile, stage.id) < 3 then
			local mineStars = Goals.new(rig, stage.star, pauseMenu)
			stars = mineStars
			mineStars:count(opening, battle.state)
			task.delay(tipped, function() -- the tip is in the same place
				if stars == mineStars then
					mineStars:show()
				end
			end)
		end

		while not battle:over() do
			local input = nil
			if battle.awaiting then
				input = if tape
					then tape.inputs[#battle.inputs + 1]
					elseif following and following.alone then nil
					else rig.controls:request(battle.state, battle.awaiting)
			end
			if generation ~= mine then
				return
			end
			local events = battle:step(input)
			rig.player:play(events)
			if generation ~= mine then
				return
			end
			rig.controls:refresh()
			if stars then
				stars:count(events, battle.state)
			end
			if following and following.watch(events, battle.state) then
				task.wait(DECIDED_PAUSE)
				if generation ~= mine then
					return
				end
				while not battle:over() do
					battle:step(nil)
				end
			end
		end
		if following then
			local won = following.won()
			look(won, rig.player.stats)
			if stung ~= won then
				Kit.Music.sting(won)
			end
		end

		if run and run.onward then
			run.auto = rig.controls.auto
		end
		bar.root.Visible = false
		setGuard(false)
		over:ClearAllChildren()
		rig.hud.root.Visible = false
		rig.controls.dock.Visible = false
		if tape then
			live = nil
			curtain(over, tape.text, (special :: Modes.Mode).choices(answer.data, {}, start))
			return
		end
		fought = true
		local ending: (() -> ())? = nil
		if (view :: Results.View).won then
			local scene = if stage and not (run and not run.onward) then StoryRules.after(Store.profile, stage) else nil
			local told, chapterOver = Story.isNew(scene), stage ~= nil and ChapterDone.due(stage)
			if told or chapterOver then
				ending = function()
					Story.tell(scene)
					if told and stageId == Credits.STAGE and generation == mine then
						Credits.play()
					end
					if chapterOver and generation == mine then
						ChapterDone.play(over, stage :: StageData.StageDef)
					end
				end
			elseif special and special.after then
				ending = special.after(answer.data)
			end
		end
		local sent: { answer: any }? = nil
		if ending then
			-- The win is counted meanwhile, so leaving in the middle loses nothing.
			local box = { answer = nil :: any }
			sent = box
			task.spawn(function()
				box.answer = send(battle, startedAt)
			end)
			ending()
			if generation ~= mine then
				return
			end
		end
		local page = Results.open(over, view :: any)
		results = page
		local known = if following then following.known() else nil
		if known then
			live = nil
			task.spawn(send, battle, startedAt)
			page.fill(known, (special :: Modes.Mode).choices(answer.data, known, start))
			return
		end
		payOut(battle, stage, startedAt, mine, sent)
	end

	bar = Bar.new(rig, ctx.scope, pauseMenu, endRun)
	return {
		root = root,
		onOpen = function()
			fight(ctx.params.stageId or Info.default())
		end,
		destroy = function()
			open = false
			generation += 1
			endRun()
			if stars then
				stars:destroy()
				stars = nil
			end
			-- One that was fought to the end isn't given up, even if its answer got lost.
			if live and not fought and not watching then
				task.spawn(Net.request, "Battle.abandon", { battleId = live.battleId })
			end
			Rig.release(rig)
			root:Destroy()
			Sprites.releaseExtras()
		end,
	}
end

return {
	title = "BATTLE",
	backdrop = "NONE", -- the arena covers it
	header = false,
	build = build,
} :: Screens.Screen
