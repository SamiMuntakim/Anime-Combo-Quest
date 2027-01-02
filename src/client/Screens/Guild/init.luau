--!strict
-- Guilds. Without one: a list to join and a way to make one. With one: this week's chest
-- and boss, the members, and the best guilds of the week. Params: tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Act = require("../App/Act")
local Emblem = require("@self/Emblem")
local Find = require("@self/Find")
local Header = require("../App/Header")
local Kit = require("../UI")
local List = require("@self/List")
local Members = require("@self/Members")
local Net = require("../App/Net")
local Router = require("../App/Router")
local Screens = require("../Screens")
local Store = require("../App/Store")
local Text = require("../App/Text")
local Week = require("@self/Week")

local Guild = require(ReplicatedStorage.Shared.Meta.Domains.Guild)
local Guilds = require(ReplicatedStorage.Shared.Data.Guilds)
local Protocol = require(ReplicatedStorage.Shared.Net.Protocol)

local LEFT, TOP, WIDE, TALL = 12, 72, 936, 456
local BAR = 52 -- the row with the tabs
local TABS = { week = true, members = true, top = true }

-- The guild's level, and the button for what is waiting.
local function status(root: Frame, guild: Protocol.GuildView)
	local total = guild.progress.total
	local level = Guilds.level(total)
	local from, to = Guilds.LEVELS[level], Guilds.LEVELS[level + 1]
	local ready = Guild.ready(Store.profile, Store.now(), guild.progress)
	local x = 474
	Emblem.new(root, guild.emblem, 44, { Position = UDim2.fromOffset(x, 0) })
	Kit.bar(root, {
		Name = "Level",
		Position = UDim2.fromOffset(x + 52, 8),
		Size = UDim2.fromOffset(if ready then 190 else WIDE - x - 52, 28),
		value = if to then total - from else 1,
		max = if to then to - from else 1,
		tone = "blue",
		text = if not to
			then `LEVEL {level}`
			elseif ready then `LEVEL {level}`
			else `LEVEL {level}: {Text.short(total - from)} / {Text.short(to - from)} TO THE NEXT`,
	})
	if ready then
		Kit.focus(Kit.button(root, {
			Name = "Collect",
			Position = UDim2.fromOffset(WIDE - 210, -2),
			Size = UDim2.fromOffset(210, 48),
			text = "COLLECT",
			icon = "CHEST",
			kind = "good",
			ready = true,
			onPress = function(button)
				Act.claim(button, "Guild.collect", nil, "FROM YOUR GUILD")
			end,
		}).root)
	end
end

local function build(ctx: Screens.Ctx): Screens.Built
	local root = Kit.group(nil :: any, { Name = "Guild", Size = UDim2.fromScale(1, 1) })
	local params = ctx.params
	if not TABS[params.tab] then
		params.tab = "week"
	end
	local page: Frame? = nil
	local pageScope = Kit.Scope.new()
	ctx.scope:add(function()
		pageScope:clean()
	end)

	-- What a list of guilds depends on: it isn't loaded again for anything else.
	local shown = ""
	local function key(): string
		local mine, guild = Store.profile.guild, Store.guild.guild
		local ready = guild ~= nil and Guild.ready(Store.profile, Store.now(), guild.progress)
		local parts = { mine.id, mine.asked, tostring(mine.leftAt), tostring(ready), params.tab }
		return table.concat(parts, " ") .. (if guild then `{guild.emblem} {#guild.requests}` else "")
	end

	local draw: () -> ()
	function draw()
		local lists = Store.profile.guild.id == "" or params.tab == "top"
		if lists and key() == shown then
			return
		end
		shown = key()
		if page then
			page:Destroy()
		end
		pageScope:clean()
		pageScope = Kit.Scope.new()
		local fresh = Kit.group(root, { Name = "Page", Size = UDim2.fromScale(1, 1) })
		page = fresh
		local guild = Store.guild.guild
		local inside = Store.profile.guild.id ~= ""
		Header.new(
			fresh,
			{ title = if inside and guild then guild.name else "GUILD", wallet = { "GOLD" } },
			pageScope,
			Router.back
		)
		local body = Kit.group(fresh, {
			Name = "Body",
			Position = UDim2.fromOffset(LEFT, TOP),
			Size = UDim2.fromOffset(WIDE, TALL),
		})
		if not inside then
			Find.new(body, Vector2.new(WIDE, TALL))
			return
		elseif not guild then
			Kit.loading(body, { text = "CALLING YOUR GUILD" })
			return
		end
		Kit.tabs(body, {
			Name = "Tabs",
			tabs = {
				{ id = "week", text = "THIS WEEK" },
				{ id = "members", text = "MEMBERS", ready = #guild.requests > 0 },
				{ id = "top", text = "TOP 50" },
			},
			tabWidth = 158,
			selected = params.tab,
			onSelect = function(id)
				params.tab = id
				draw()
			end,
		})
		status(body, guild)
		local size = Vector2.new(WIDE, TALL - BAR)
		local spot = Kit.group(body, {
			Name = "Tab",
			Position = UDim2.fromOffset(0, BAR),
			Size = UDim2.fromOffset(size.X, size.Y),
		})
		if params.tab == "members" then
			Members.new(spot, size, guild)
		elseif params.tab == "top" then
			List.new(spot, size)(nil)
		else
			Week.new(spot, size, guild)
		end
	end
	ctx.scope:add(Store.watch({ "guild", "guildLive", "session" }, draw))
	task.spawn(Net.request, "Guild.sync", {}) -- what others did since the last look
	return {
		root = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return {
	title = "GUILD",
	backdrop = "FESTIVAL",
	header = false, -- it wears the guild's name
	build = build,
} :: Screens.Screen
