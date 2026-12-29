--!strict
-- Settings: sound, motion and play. Everything works at once and is saved as
-- soon as you let go. Music has a slider once a song is uploaded (UI/SongIds).
-- A battle opens it as a window (`inBattle`; `onClosed` runs when it closes).
-- The profile also keeps `vfxQuality`, for when effects can be turned down.

local Act = require("../App/Act")
local Kit = require("../UI")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")

local Theme = Kit.Theme

local GAP = 16 -- between the two panels

type Row = { key: string, text: string, note: string, icon: string }

local SOUND: { Row } = {
	{ key = "music", text = "Music", note = "In town and in battle", icon = "SOUND" },
	{ key = "sfx", text = "Sounds", note = "Taps, hits and cheers", icon = "SOUND" },
	{ key = "impact", text = "Big hits", note = "How loud they land", icon = "FIST" },
}

local MOTION: Row = { key = "reducedMotion", text = "Less motion", note = "Menus and shakes stay calm", icon = "WIND" }

local PLAY: { Row } = {
	{ key = "teamCutscene", text = "Team combo scene", note = "Plays when all 4 heroes combo", icon = "TEAM" },
	{ key = "autoBattle", text = "Auto battle", note = "Your team picks its own moves", icon = "SWAP" },
	{ key = "storyScenes", text = "Story scenes", note = "Talks before and after a fight", icon = "STORY" },
	{ key = "skipSummonReveal", text = "Quick summons", note = "Go straight to who you got", icon = "SUMMON" },
	{ key = "refuseGifts", text = "No gifts", note = "Friends can't send you gifts", icon = "GIFT" },
}

-- The two sliders you hear while moving them.
local function hear(key: string, volume: number)
	if key == "sfx" then
		Kit.Sound.setVolume(volume)
	elseif key == "music" then
		Kit.Music.setVolume(volume)
	end
end

-- Where row `i` of `count` goes, so the rows fill their panel.
local function rowY(i: number, count: number): number
	local pitch = 304 // count
	return 48 + (i - 1) * pitch + math.max(0, pitch - 76) // 2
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
			Size = UDim2.fromOffset(width, 368),
		})
		local sliders = {}
		for _, row in SOUND do
			if row.key ~= "music" or Kit.Music.exists() then
				table.insert(sliders, row)
			end
		end
		for i, row in sliders do
			local line = rowOf(sound, row, rowY(i, #sliders + 1), width - 280)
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
			local toggle = Kit.toggle(line, {
				Name = "Switch",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				on = settings[row.key],
				onChange = function(on: boolean)
					if row.key == "reducedMotion" then
						Kit.Motion.reduced = on
					end
					save(row.key, { on = on })
				end,
			})
			restore[row.key] = function()
				local saved = Store.profile.settings[row.key]
				toggle.set(saved)
				if row.key == "reducedMotion" then
					Kit.Motion.reduced = saved
				end
			end
		end
		switch(sound, MOTION, rowY(#sliders + 1, #sliders + 1))

		local shown = {}
		local has = {
			autoBattle = not inBattle, -- the battle has its own button for that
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
			Size = UDim2.fromOffset(width, 368),
		})
		for i, row in shown do
			switch(play, row, rowY(i, #shown))
		end

		if not inBattle and Screens.canOpen("Codes") then
			local codes = Kit.button(root, {
				Name = "Codes",
				Position = UDim2.fromOffset(margin, 390),
				Size = UDim2.fromOffset(width * 2 + GAP, 70),
				kind = "primary",
				onPress = function()
					Router.open("Codes")
				end,
			})
			Kit.icon(codes.face, "CODES", { Position = UDim2.fromOffset(18, 7), Size = UDim2.fromOffset(48, 48) })
			Kit.heading(codes.face, "GOT A CODE?", {
				Position = UDim2.fromOffset(84, 6),
				Size = UDim2.fromOffset(400, 32),
				TextSize = Theme.HEADING,
				TextXAlignment = Enum.TextXAlignment.Left,
				outline = 3,
			})
			Kit.body(codes.face, "Type it in and get a gift.", {
				Position = UDim2.fromOffset(84, 36),
				Size = UDim2.fromOffset(400, 22),
				TextColor3 = Theme.tone("gold").deep:Lerp(Theme.INK, 0.6),
			})
			Kit.icon(codes.face, "ARROW_RIGHT", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -20, 0.5, 0),
			})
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
