--!strict
-- Words and numbers shown to players. Pure, so tests can load it anywhere.

local Text = {}

-- Error codes the server or Net can answer with. Short, kind, and says what to
-- do. tests/client checks that every code in Meta and the server is here.
local ERRORS: { [string]: string } = {
	-- Connection and requests
	TIMEOUT = "The server took too long. Please try again.",
	NOT_READY = "Your save is still loading. Try again in a moment.",
	BUSY = "Still working on the last one. One moment!",
	RATE_LIMITED = "That was fast! Wait a second and try again.",
	TRY_AGAIN = "That didn't go through. Please try again.",
	BAD_ARGS = "That didn't work. Please try again.",
	BAD_VALUE = "That didn't work. Please try again.",
	BAD_COUNT = "Pick how many you want first.",
	INTERNAL = "Something went wrong. Nothing was used up.",
	UNKNOWN_ACTION = "That isn't in the game yet.",
	FEATURE_OFF = "That isn't open right now.",
	-- Not enough of something
	NOT_ENOUGH_GOLD = "You need more Gold.",
	NOT_ENOUGH_FREE_GEMS = "You need more Gems.",
	NOT_ENOUGH_PAID_GEMS = "You need more Paid Gems.",
	NOT_ENOUGH_SUMMON_POINTS = "You need more Summon Points.",
	NOT_ENOUGH_UNIT_XP = "You need more Training XP.",
	NOT_ENOUGH_AWAKEN_MAT = "You need more Awakening Shards.",
	NOT_ENOUGH_GEAR_ORE = "You need more Forge Ore.",
	NOT_ENOUGH_TOKENS = "You need more Event Tokens.",
	NOT_ENOUGH_STARS = "You need more stars from this chapter.",
	PAID_SUMMON_RESTRICTED = "Paid summons aren't open for your account. You can still summon with Gems!",
	-- Rewards and quests
	ALREADY_CLAIMED = "You already collected that.",
	ALREADY_DONE = "You already did that.",
	NOT_FINISHED = "Not finished yet. Keep going!",
	NOT_REACHED = "You haven't reached that yet. Keep going!",
	NOT_OFFERED = "That one isn't here right now. Pick one of those shown.",
	NOTHING_TO_CLAIM = "Nothing to collect right now.",
	NOT_FOUND = "That isn't here anymore.",
	PREMIUM_REQUIRED = "That one comes with the Season Pass.",
	NO_EVENT = "There is no event right now.",
	NO_SEASON = "There is no season right now.",
	SEASON_LOCKED = "Beat Stage 3-2 to open the Season first.",
	OUT_OF_STOCK = "You already got all of those.",
	WRONG_STEP = "You already did that.",
	PROLOGUE_FIRST = "Win your first battle, then try again.",
	-- Units and teams
	UNIT_NOT_OWNED = "You don't have that unit yet.",
	MAX_LEVEL = "This is already at the top level!",
	AWAKEN_LEVEL = "This unit needs a higher level first.",
	MAX_PLUS = "This unit is already +5!",
	ENOUGH_COPIES = "This unit has all the copies it can use.",
	TICKETS_FULL = "Your Arena tickets are full. Use one first!",
	NO_CREST = "Pick a crest first.",
	NO_COPY = "You need an extra copy of this unit.",
	MAX_AWAKENING = "This unit is already fully awakened!",
	BAD_INPUTS = "That didn't work. Please try again.",
	BAD_NAME = "Pick a name from the list.",
	DUPLICATE_UNIT = "Each unit can only be on the team once.",
	EMPTY_TEAM = "Put at least one unit on your team.",
	PRESET_LOCKED = "You don't have that team slot yet.",
	-- Gear
	GEAR_NOT_FOUND = "You don't have that gear anymore.",
	GEAR_BAG_FULL = "Your gear bag is full. Salvage some gear first.",
	GEAR_EQUIPPED = "A unit is wearing that. Take it off first.",
	GEAR_FAVORITE = "That's a favorite. Remove the heart first.",
	GEAR_UPGRADED = "You upgraded one of those. Salvage upgraded gear one piece at a time.",
	BAD_STAT = "This gear can't have that stat.",
	SAME_STAT = "It already has that stat.",
	-- Pets
	PET_NOT_FOUND = "You don't have that pet anymore.",
	PET_HELPING = "This pet is helping your team. Pick another helper first.",
	PET_FAVORITE = "That's a favorite. Remove the heart first.",
	PET_GROWN = "This pet has grown. Fuse it instead, so nothing is lost!",
	PET_ROOM_FULL = "Your pet home is full. Fuse or release some pets first.",
	ALREADY_HATCHED = "You already hatched this one. New pets come next week!",
	NOT_ENOUGH_TRACKS = "You need more tracks. Win battles to find them!",
	-- Looks
	NOT_OWNED = "You don't have that yet.",
	NOT_EQUIPPED = "You aren't using that.",
	IS_A_SKIN = "That's a skin. Put it on from the unit's page.",
	WRONG_UNIT = "That skin is for a different unit.",
	-- Codes
	UNKNOWN_CODE = "That code doesn't work. Check the spelling.",
	CODE_USED = "You already used that code.",
	CODE_EXPIRED = "That code has ended.",
	CODE_GEM_LIMIT = "You've had lots of gems from codes. This code will work again later.",
	-- Battles
	STAGE_LOCKED = "Clear the stage before this one first.",
	BATTLE_NOT_FOUND = "That battle has ended. Start a new one.",
	TOO_FAST = "That battle ended too fast to count. Please try again.",
	REPLAY_FAILED = "We couldn't check that battle, so it didn't count. Please try again.",
	MISSING_INPUT = "We couldn't check that battle, so it didn't count. Please try again.",
	ILLEGAL_INPUT = "We couldn't check that battle, so it didn't count. Please try again.",
	EXTRA_INPUT = "We couldn't check that battle, so it didn't count. Please try again.",
	-- Arena
	ARENA_LOCKED = "Beat Stage 3-4 to enter the Arena.",
	NO_TICKETS = "No Arena tickets left today. You get 5 new ones tomorrow!",
	NO_REVENGE = "You already answered that one.",
	RIVAL_GONE = "That team isn't there anymore. Pick another one.",
	RIVALS_OLD = "Your team got stronger, so we found you new rivals!",
	BATTLE_SPENT = "That battle broke off too often, so it counts as a loss.",
	PLAYER_NOT_HERE = "That player isn't in this server anymore.",
	WAVE_SPENT = "That wave broke off too often, so the run is over.",
	NO_RUN_TO_REVIVE = "There is no run to go on with.",
	REVIVE_NOT_NEEDED = "You can start from that wave for free.",
	REVIVE_LIMIT = "You already used 3 revives in this run.",
	NO_REVIVE = "You don't have a revive.",
	-- Hero Stories, Combo Trials
	STORIES_LOCKED = "Hero Stories open after Stage 2-6.",
	CODEX_LOCKED = "The Codex opens after Stage 3-1.",
	EPISODE_LOCKED = "Win the episode before this one first.",
	EPISODE_NEEDS_HERO = "The first episode is for everyone. For the rest, this hero has to be on your team.",
	TRIAL_LOCKED = "This set of trials opens a little later in the story.",
	-- The Margins
	MARGIN_LOCKED = "The Margins open after Stage 4-2.",
	MARGIN_RUNNING = "You are already on a run. Finish that one first.",
	MARGIN_STEP = "The run has moved on. Take another look!",
	MARGIN_SPENT = "That fight broke off too often, so it counts as lost.",
	-- Raids
	RAID_LOCKED = "Beat Stage 3-8 to join raids.",
	RAID_FULL = "That party is full. Join another one or start your own!",
	RAID_GONE = "That raid isn't open anymore. Pick another one!",
	RAID_OVER = "This raid is over. No new battles can start.",
	IN_A_RAID = "You're already in a raid. Leave it first.",
	NOT_HOST = "Only the player who opened this raid can do that.",
	NOT_ALL_READY = "Wait until everyone is ready.",
	NO_UNITS_LEFT = "All your units have fought in this raid. Cheer for your friends!",
	-- Guilds
	GUILD_LOCKED = "Beat Stage 2-10 to join a guild.",
	IN_A_GUILD = "You're already in a guild. Leave it first.",
	NO_GUILD = "You aren't in a guild right now.",
	GUILD_COOLDOWN = "You just left a guild. You can join another one after 24 hours.",
	GUILD_GONE = "That guild doesn't exist anymore.",
	GUILD_FULL = "That guild is full.",
	GUILD_BUSY = "Too many players are asking this guild right now. Try another!",
	GUILD_OFFLINE = "We can't reach the guilds right now. Try again in a minute.",
	GUILD_ATTACKED = "You attacked today. Come back tomorrow for the next one!",
	GUILD_SPENT = "That battle broke off too often. You can attack again tomorrow.",
	NOT_ALLOWED = "Only the leader or an officer can do that.",
	REQUEST_GONE = "That player isn't asking anymore.",
	MEMBER_GONE = "That player isn't in the guild anymore.",
	OFFICERS_FULL = "A guild has up to 3 officers.",
	EMBLEM_LOCKED = "Your guild needs a higher level for that emblem.",
	NAME_BAD = "Use 3 to 18 letters, numbers and spaces.",
	NAME_REFUSED = "Roblox doesn't allow that name. Try another!",
	NAME_UNCHECKED = "We couldn't check that name. Try again in a minute.",
	NAME_TAKEN = "Another guild has that name. Try a different one!",
	-- Auction house
	AUCTION_LOCKED = "Beat Stage 4-4 to open the auction house.",
	MARKET_CLOSED = "The market is taking a break. You can still collect your Gold and items.",
	MARKET_BUSY = "The market is very busy. Try again in a minute.",
	TRADER_TOO_NEW = "Check in on a few more days, then you can trade here.",
	TRADE_RESTRICTED = "Roblox doesn't let your account trade that one.",
	ITEM_NOT_FOUND = "You don't have that anymore.",
	ITEM_BOUND = "That one is yours to keep. Gear from Infinite Waves can be sold.",
	COPY_NOT_SOLD = "Only Legendary and Mythic copies can be sold.",
	BAD_PRICE = "Pick a price inside the range.",
	LISTINGS_FULL = "All your stalls are full. Collect or take something back first.",
	SELL_LIMIT = "You listed a lot today. You can sell more tomorrow!",
	BUY_LIMIT = "You bought a lot today. You can buy more tomorrow!",
	SELLER_LIMIT = "You already bought 2 things from this player today. Try another seller!",
	OWN_LISTING = "That's your own listing.",
	ORDER_PENDING = "Your last purchase is still on its way. One moment!",
	LISTING_GONE = "Someone was faster! That one is gone. You still have your Gold.",
	JUST_SOLD = "It just sold! Collect your Gold.",
	-- Shop and gifts
	PAID_GEMS_RESTRICTED = "Gems from Robux aren't open for your account. You can still earn Gems by playing!",
	NEEDS_PASS = "You need a pass for that.",
	ALREADY_OWNED = "You already have that.",
	PART_OWNED = "You already have part of this, so you can't buy the set.",
	NOT_AVAILABLE = "That isn't in the shop right now.",
	NOT_FOR_SALE = "That isn't for sale.",
	IS_A_PASS = "That's a pass. You can get it in the shop.",
	NO_VOUCHER = "You don't have a voucher for that.",
	CELEBRATION_FULL = "Lots of parties are already lined up! Try again later.",
	CONFIRM_SPEND = "You've bought a few things already. Tap again if you're sure.",
	FRIEND_NOT_HERE = "Your friend has to be in this server.",
	FRIEND_NEEDS_UNIT = "Your friend doesn't have that unit yet.",
	FRIEND_OWNS_IT = "Your friend already has that, or part of it.",
	GIFTS_REFUSED = "This player isn't taking gifts.",
	FRIEND_NO_SEASON = "Your friend can't open the Season yet. It comes a little later in the story.",
	GIFT_NEEDS_FRIEND = "Pick who gets this gift first.",
	GIFT_PENDING = "Finish your other gift first.",
	GIFT_REGION = "You can't send this gift to that player.",
	WRONG_PLAYER = "That belongs to a different player.",
}

local FALLBACK = "That didn't work. Please try again."
local MISSING = "That isn't in the game right now." -- UNKNOWN_STAGE, UNKNOWN_SKU, ...

-- A sentence for an error code.
function Text.error(code: string?): string
	local known = ERRORS[code or ""]
	if known then
		return known
	end
	return if string.sub(code or "", 1, 8) == "UNKNOWN_" then MISSING else FALLBACK
end

function Text.hasError(code: string): boolean
	return ERRORS[code] ~= nil or string.sub(code, 1, 8) == "UNKNOWN_"
end

-- 1234567 -> "1,234,567"
function Text.number(value: number): string
	local digits = string.format("%d", math.abs(math.floor(value)))
	local grouped = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")))
	if string.sub(grouped, 1, 1) == "," then
		grouped = string.sub(grouped, 2)
	end
	return if value < 0 then "-" .. grouped else grouped
end

-- For tight places: 9,999 stays whole, then 12.3K, 4.5M. Never rounds up, so
-- it can't look like more than the player has.
function Text.short(value: number, whole: number?): string
	if math.abs(value) < (whole or 10000) then
		return Text.number(value)
	end
	local size, suffix = 1000, "K"
	if math.abs(value) >= 1e9 then
		size, suffix = 1e9, "B"
	elseif math.abs(value) >= 1e6 then
		size, suffix = 1e6, "M"
	end
	local tenths = math.floor(value / size * 10) / 10
	return if tenths >= 100 or tenths == math.floor(tenths)
		then `{math.floor(tenths)}{suffix}`
		else string.format("%.1f%s", tenths, suffix)
end

-- 0.125 -> "12.5%"
function Text.percent(share: number): string
	local tenths = math.floor(share * 1000 + 0.5) / 10
	return if tenths == math.floor(tenths) then string.format("%d%%", tenths) else string.format("%.1f%%", tenths)
end

-- Time left, two parts at most: "2d 4h", "3h 20m", "4m 05s", "12s".
function Text.countdown(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	local days, hours, minutes = s // 86400, s % 86400 // 3600, s % 3600 // 60
	if days > 0 then
		return if hours > 0 then `{days}d {hours}h` else `{days}d`
	elseif hours > 0 then
		return if minutes > 0 then `{hours}h {minutes}m` else `{hours}h`
	elseif minutes > 0 then
		return string.format("%dm %02ds", minutes, s % 60)
	end
	return `{s}s`
end

-- plural(1, "pull") -> "1 pull"; plural(3, "pull") -> "3 pulls"
function Text.plural(count: number, word: string, many: string?): string
	return `{Text.number(count)} {if count == 1 then word else many or word .. "s"}`
end

local RESOURCES: { [string]: string } = {
	GOLD = "Gold",
	FREE_GEMS = "Gems",
	PAID_GEMS = "Paid Gems",
	SUMMON_POINTS = "Summon Points",
	UNIT_XP = "Training XP",
	AWAKEN_MAT = "Awakening Shards",
	GEAR_ORE = "Forge Ore",
	EVENT_TOKENS = "Event Tokens",
	SEASON_XP = "Season XP",
}

function Text.resource(id: string): string
	return RESOURCES[id] or id
end

-- Where to get more of something: by playing, except for Paid Gems.
-- A way to earn something, and the screen where it is done, if that is one place.
export type Way = { text: string, screen: string?, params: { [string]: any }?, waves: boolean?, hard: boolean? }

local function story(text: string): Way
	return { text = text, screen = "Stages" }
end
local function waves(text: string): Way
	return { text = text, screen = "Stages", params = { tab = "waves" }, waves = true }
end
-- Leads to the furthest open Hard chapter; not in the list before Hard Mode opens.
local function hard(text: string): Way
	return { text = text, screen = "Stages", hard = true }
end
local function quests(text: string, tab: string?): Way
	return { text = text, screen = "Quests", params = { tab = tab } }
end

local EARN: { [string]: { Way } } = {
	GOLD = {
		story("Win Story stages. You can replay them any time."),
		waves("Clear Infinite Waves. Boss waves pay the most."),
		quests("Finish daily and weekly quests."),
	},
	FREE_GEMS = {
		story("Beat Story bosses for the first time."),
		quests("Finish daily and weekly quests."),
		{ text = "Check in on any day you play.", screen = "CheckIn" },
		waves("Reach new best waves in Infinite Waves."),
	},
	SUMMON_POINTS = {
		{ text = "Every summon with Gems gives you 1 point.", screen = "Summon" },
	},
	PAID_GEMS = {
		{ text = "The shop sells them for Robux." }, -- never leads there
		{ text = "They only work for the Paid Summon." },
	},
	UNIT_XP = {
		story("Win the furthest Story stage you can. Later ones pay more."),
		quests("Finish daily and weekly quests."),
		waves("Clear Infinite Waves. Boss waves pay the most."),
		{ text = "Your team also learns by fighting. That is free!" },
	},
	AWAKEN_MAT = {
		hard("Win Hard Mode stages. Replays pay too."),
		quests("Finish weekly quests. The weekly track pays the most.", "weekly"),
		waves("Reach new best waves in Infinite Waves."),
		story("Beat chapter bosses and collect stars."),
	},
	GEAR_ORE = {
		story("Win new Story stages, or replay Hard Mode."),
		waves("Beat boss waves in Infinite Waves."),
		{ text = "Break gear you don't need in your gear bag.", screen = "Units" },
	},
	EVENT_TOKENS = {
		{ text = "Win event stages. You can replay them any time.", screen = "Event", params = { tab = "stages" } },
		{ text = "Beat an event stage for the first time.", screen = "Event", params = { tab = "stages" } },
		{ text = "Finish the event's quests.", screen = "Event", params = { tab = "quests" } },
	},
}

function Text.earn(id: string): { Way }
	return EARN[id] or { story("Play Story stages and finish quests.") }
end

-- What an extra one of a unit the player has turned into, short enough for a badge.
-- `added` is Ledger's Added. nil for a new unit.
function Text.duplicate(added: any): string?
	if added.new then
		return nil
	elseif added.gold then
		return `+{added.gold} GOLD`
	end
	return "COPY"
end

return Text
