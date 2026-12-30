--!strict
-- Settings: sound, motion and play. Everything works at once and is saved as
-- soon as you let go. Music has a slider once a song is uploaded (UI/SongIds).
-- A battle opens it as a window (`inBattle`; `onClosed` runs when it closes).
-- The hub's gear button leads here. The profile also keeps `vfxQuality`, for when effects can be turned down.

local Act = require("../App/Act")
local Guide = require("./Codex/Guide")
local Kit = require("../UI")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Theme = Kit.Theme

local GAP = 16 -- between the two panels

-- `flip`: the switch says the opposite of what is saved, so that On never means "not".
type Row = { key: string, text: string, note: string, icon: string, flip: boolean? }

local SOUND: { Row } = {
	{ key = "music", text = "Music", note = "In town and in battle", icon = "SOUND" },
	{ key = "sfx", text = "Sounds", note = "Taps, hits and cheers", icon = "SOUND" },
	{ key = "impact", text = "Big hits", note = "How loud they land", icon = "FIST" },
}

local MOTION: Row = { key = "reducedMotion", text = "Less motion", note = "Menus and shakes stay calm", icon = "WIND" }

local PLAY: { Row } = {
	{ key = "battleSpeed", text = "Battle speed", note = "How fast fights play", icon = "BOLT" },
	{ key = "teamCutscene", text = "Team combo scene", note = "Plays when all 4 heroes combo", icon = "TEAM" },
	{ key = "autoBattle", text = "Auto battle", note = "Your team picks its own moves", icon = "SWAP" },
	{ key = "storyScenes", text = "Story scenes", note = "Talks before and after a fight", icon = "STORY" },
	{ key = "skipSummonReveal", text = "Quick summons", note = "Go straight to who you got", icon = "SUMMON" },
	{ key = "refuseGifts", text = "Allow gifts", note = "Friends can send you gifts", icon = "GIFT", flip = true },
}

-- The two sliders you hear while moving them.
local function hear(key: string, volume: number)
	if key == "sfx" then
		Kit.Sound.setVolume(volume)
	elseif key == "music" then
		Kit.Music.setVolume(volume)
	end
end

-- Where row `i` of `count` goes, so the rows fill a panel this high.
local function rowY(i: number, count: number, height: number): number
	local pitch = (height - 56) // count
	return 46 + (i - 1) * pitch + math.max(0, pitch - 56) // 2
end

local function rowOf(parent: Frame, row: Row, y: number, wordWidth: number): Frame
	local line = Kit.group(parent, {
		Name = row.key,
		Position = UDim2.fromOffset(16, y),
		Size = UDim2.new(1, -32, 0, 56),
	})
	Kit.icon(line, row.icon, { Position = UDim2.fromOffset(0, 12) })
	Kit.body(line, row.text, {
		Name = "Text",
		Position = UDim2.fromOffset(44, 7),
		Size = UDim2.fromOffset(wordWidth, 24),
		TextSize = 20,
		fit = true,
	})
	Kit.body(line, row.note, {
		Name = "Note",
		Position = UDim2.fromOffset(44, 31),
		Size = UDim2.fromOffset(wordWidth, 20),
		TextSize = Theme.NOTE,
		TextColor3 = Theme.MUTED,
		fit = true,
	})
	return line
end

return {
	title = "SETTINGS",
	tone = "violet",
	backdrop = "QUIET",
	wallet = {},
	build = function(ctx: Screens.Ctx): Screens.Built
		local root = Kit.group(nil :: any, { Name = "Settings", Size = UDim2.fromScale(1, 1) })
		local settings = Store.profile.settings
		local inBattle = ctx.params.inBattle == true
		local margin = if inBattle then 0 else 24
		local width = (ctx.size.X - margin * 2 - GAP) // 2
		local height = if inBattle then 368 else 384
		-- Puts a control back to what is saved: after an error, or when the
		-- server says something else.
		local restore: { [string]: () -> () } = {}
		local held: string? = nil -- the slider being moved

		local function save(key: string, args: { [string]: any })
			args.key = key
			if not Act.run(nil, "Loadout.setSetting", args).ok and restore[key] then
				restore[key]()
			end
		end

		local sound = Kit.panel(root, {
			Name = "Sound",
			title = "SOUND AND MOTION",
			Position = UDim2.fromOffset(margin, 8),
			Size = UDim2.fromOffset(width, height),
		})
		local sliders = {}
		for _, row in SOUND do
			if row.key ~= "music" or Kit.Music.exists() then
				table.insert(sliders, row)
			end
		end
		for i, row in sliders do
			local line = rowOf(sound, row, rowY(i, #sliders + 1, height), width - 280)
			local percent: TextLabel
			local function show(value: number)
				percent.Text = if value == 0 then "OFF" else `{math.round(value * 100)}`
			end
			local slider = Kit.slider(line, {
				Name = "Slider",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -52, 0.5, 0),
				Size = UDim2.fromOffset(148, 44),
				value = settings[row.key],
				onChange = function(value: number)
					held = row.key
					show(value)
					hear(row.key, value)
				end,
				onDone = function(value: number)
					held = nil
					if value == Store.profile.settings[row.key] then
						return
					end
					if row.key == "sfx" then
						Kit.Sound.confirm() -- so you hear how loud it is
					end
					save(row.key, { level = value })
				end,
			})
			percent = Kit.heading(line, "", {
				Name = "Percent",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 44, 1, 0),
				TextSize = Theme.SMALL,
				TextColor3 = Theme.GOLD,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			show(settings[row.key])
			restore[row.key] = function()
				if held ~= row.key then
					local saved = Store.profile.settings[row.key]
					slider.set(saved)
					show(saved)
					hear(row.key, saved)
				end
			end
		end

		local function switch(parent: Frame, row: Row, y: number)
			local line = rowOf(parent, row, y, width - 184)
			local function shown(saved: boolean): boolean
				return saved ~= (row.flip == true)
			end
			local toggle = Kit.toggle(line, {
				Name = "Switch",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				on = shown(settings[row.key]),
				onChange = function(on: boolean)
					if row.key == "reducedMotion" then
						Kit.Motion.reduced = on
					end
					save(row.key, { on = shown(on) })
				end,
			})
			restore[row.key] = function()
				local saved = Store.profile.settings[row.key]
				toggle.set(shown(saved))
				if row.key == "reducedMotion" then
					Kit.Motion.reduced = saved
				end
			end
		end
		switch(sound, MOTION, rowY(#sliders + 1, #sliders + 1, height))

		-- 3X needs its pass; one that was saved with a pass that ended counts as 2X.
		local function speeds(parent: Frame, row: Row, y: number)
			local line = rowOf(parent, row, y, width - 260)
			local list = { { id = "1", text = "1X" }, { id = "2", text = "2X" } }
			if Store.session.passes.PASS_SPEED_3X then
				table.insert(list, { id = "3", text = "3X" })
			end
			local function saved(): string
				local choice = Store.profile.settings.battleSpeed
				return if choice == "3" and #list < 3 then "2" else choice
			end
			local tabs = Kit.tabs(line, {
				Name = "Speeds",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				tabs = list,
				tabWidth = 76,
				height = 40,
				selected = saved(),
				onSelect = function(choice: string)
					save(row.key, { choice = choice })
				end,
			})
			restore[row.key] = function()
				tabs.select(saved())
			end
		end

		local shown = {}
		local has = {
			-- The battle has its own buttons for these two.
			autoBattle = not inBattle,
			battleSpeed = not inBattle,
			refuseGifts = Store.flag("GIFTS"),
			skipSummonReveal = Store.session.passes.PASS_SKIP_SUMMON == true,
		}
		for _, row in PLAY do
			if has[row.key] ~= false then
				table.insert(shown, row)
			end
		end
		local play = Kit.panel(root, {
			Name = "Play",
			title = "PLAY",
			Position = UDim2.fromOffset(margin + width + GAP, 8),
			Size = UDim2.fromOffset(width, height),
		})
		for i, row in shown do
			local put = if row.key == "battleSpeed" then speeds else switch
			put(play, row, rowY(i, #shown, height))
		end

		-- Help. In a battle the pause menu has the first, and the guide isn't on screen.
		local help = Kit.group(root, {
			Name = "Help",
			Position = UDim2.fromOffset(margin, 404),
			Size = UDim2.fromOffset(width * 2 + GAP, 60),
		})
		local function drawHelp()
			help:ClearAllChildren()
			local skipped = Store.profile.ftue.skipped
			Kit.button(help, {
				Name = "HowFights",
				Size = UDim2.fromOffset(if skipped then width else width * 2 + GAP, 60),
				kind = "quiet",
				icon = "INFO",
				text = "HOW FIGHTS WORK",
				onPress = function()
					Guide.window()
				end,
			})
			if skipped then
				Kit.button(help, {
					Name = "ShowTips",
					Position = UDim2.fromOffset(width + GAP, 0),
					Size = UDim2.fromOffset(width, 60),
					kind = "quiet",
					icon = "STORY",
					text = "SHOW TIPS AGAIN",
					onPress = function(button)
						Act.run(button, "Ftue.resume", {}, { good = "Tips are back on!" })
					end,
				})
			end
		end
		if not inBattle then
			ctx.scope:add(Store.watch({ "ftue" }, drawHelp))
		end

		ctx.scope:add(Store.on({ "settings" }, function()
			for _, undo in restore do
				undo()
			end
		end))
		return {
			root = root,
			-- Closed in the middle of a drag: the saved volume counts.
			onClose = function()
				hear("sfx", Store.profile.settings.sfx)
				hear("music", Store.profile.settings.music)
				local onClosed = ctx.params.onClosed :: (() -> ())?
				if onClosed then
					onClosed()
				end
			end,
			destroy = function()
				root:Destroy()
			end,
		}
	end,
} :: Screens.Screen
