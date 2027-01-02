--!strict
-- Cosmetics won by playing: check-in, stages, achievements, Arena, raids, codes,
-- the first three events and the first two seasons. Later ones are in
-- Festivals.luau, the story's own in Chapters.luau.

local make = require("./Builder")()
local list, add, skin = make.list, make.add, make.skin

local function sound(id: string, name: string, text: string, source: string, key: string)
	table.insert(list, {
		id = id,
		kind = "FINISHER_SOUND",
		name = name,
		text = `{text} when your combo reaches 16 hits. Only you hear it.`,
		sound = key,
		source = source,
	})
end

---------------------------------------------------------------------------
-- Check-in
---------------------------------------------------------------------------

local CHECK_IN = "Check-in"

add(
	"FRAME",
	"frame_first_step",
	"First Step",
	"A plain wooden frame for the start of the road.",
	CHECK_IN,
	{ 160, 110, 70 },
	{ 225, 185, 130 }
)
add(
	"TITLE",
	"title_regular",
	"Regular",
	"A sea-green nameplate. Everyone knows your face.",
	CHECK_IN,
	{ 120, 215, 180 }
)
add(
	"FRAME",
	"frame_calendar_keeper",
	"Calendar Keeper",
	"A cream and red frame, like a page from a wall calendar.",
	CHECK_IN,
	{ 215, 70, 70 },
	{ 250, 240, 215 }
)
add(
	"TRAIL",
	"trail_morning_glow",
	"Morning Glow",
	"A soft pink and gold streak, like the sky at sunrise.",
	CHECK_IN,
	{ 255, 170, 150 },
	{ 255, 225, 150 }
)
skin("crimson_crow", "silver", "Silver Crow", "A pale gray coat lined with white.", CHECK_IN, { 0, 0.15, 1.9 })

add(
	"TITLE",
	"title_second_helping",
	"Second Helping",
	"A honey-yellow nameplate. Back for more, as usual.",
	CHECK_IN,
	{ 250, 200, 100 }
)
add(
	"FRAME",
	"frame_tea_house",
	"Tea House",
	"A dark tea-green frame with a steaming cup on top.",
	CHECK_IN,
	{ 85, 120, 80 },
	{ 240, 225, 180 }
)
add(
	"AURA",
	"aura_warm_tea",
	"Warm Tea",
	"A cozy green-gold glow with steam curling up.",
	CHECK_IN,
	{ 190, 205, 120 },
	{ 255, 245, 215 }
)
skin(
	"orange_fox_ninja",
	"silver",
	"Silver Fox",
	"Silver hair and off-white pants. Very distinguished.",
	CHECK_IN,
	{ 0, 0.08, 1.2 }
)
add("TITLE", "title_part_of_the_furniture", "Part of the Furniture", "A walnut nameplate. Please dust it.", CHECK_IN, {
	190,
	140,
	100,
})
add(
	"TRAIL",
	"trail_lost_socks",
	"Lost Socks",
	"Striped socks drop behind your unit. So that's where they went.",
	CHECK_IN,
	{ 235, 95, 95 },
	{ 245, 240, 230 }
)
skin(
	"jade_empress",
	"charcoal",
	"Charcoal Empress",
	"A smoky gray dress, like a pencil sketch.",
	CHECK_IN,
	{ 0, 0.15, 0.7 }
)

---------------------------------------------------------------------------
-- Story and achievements
---------------------------------------------------------------------------

local ACHIEVEMENT = "Achievements"

add(
	"TITLE",
	"title_road_master",
	"Road Master",
	"An amber nameplate for finding your way through all of Redwake Harbor.",
	"Chapter 1 star chest",
	{ 240, 180, 90 }
)
add(
	"TITLE",
	"title_veil_lifter",
	"Veil Lifter",
	"A deep violet nameplate. No mask in the village fooled you.",
	"Chapter 2 star chest",
	{ 170, 130, 245 }
)
add(
	"TITLE",
	"title_seasoned_fighter",
	"Seasoned Fighter",
	"A copper nameplate, a little worn at the edges.",
	ACHIEVEMENT,
	{ 215, 140, 90 }
)
add(
	"FRAME",
	"frame_thousand_wins",
	"A Thousand Wins",
	"A heavy bronze frame with a bright red line.",
	ACHIEVEMENT,
	{ 175, 115, 55 },
	{ 230, 60, 50 }
)
add("TITLE", "title_chain_master", "Chain Master", "A hot orange nameplate for a 20-hit combo.", ACHIEVEMENT, {
	255,
	130,
	50,
})
add(
	"TRAIL",
	"trail_chase_sparks",
	"Chase Sparks",
	"A yellow and white streak, like sparks off the ground.",
	ACHIEVEMENT,
	{ 255, 215, 70 },
	{ 255, 255, 235 }
)
add("TITLE", "title_solo_act", "Solo Act", "A cool gray nameplate. No chain needed.", ACHIEVEMENT, { 175, 185, 200 })
add("TITLE", "title_head_coach", "Head Coach", "A leaf-green nameplate for a very patient trainer.", ACHIEVEMENT, {
	125,
	210,
	95,
})
add(
	"FRAME",
	"frame_starlight",
	"Starlight",
	"A night-blue frame with a pale gold line.",
	ACHIEVEMENT,
	{ 45, 55, 120 },
	{ 255, 235, 160 }
)
add("TITLE", "title_forge_friend", "Forge Friend", "A nameplate the color of hot iron.", ACHIEVEMENT, { 255, 105, 70 })
add(
	"AURA",
	"aura_deep_tide",
	"Deep Tide",
	"A dark blue glow with a green edge, from far down in the waves.",
	ACHIEVEMENT,
	{ 30, 90, 190 },
	{ 80, 220, 190 }
)
add(
	"TITLE",
	"title_constellation",
	"Star Collector",
	"A night-blue nameplate with little stars and a big one in front.",
	ACHIEVEMENT,
	{ 125, 150, 255 }
)
add(
	"FRAME",
	"frame_constellation",
	"Constellation",
	"A midnight frame with a crooked line of light from star to star.",
	ACHIEVEMENT,
	{ 30, 35, 95 },
	{ 190, 215, 255 }
)
add(
	"AURA",
	"aura_star_map",
	"Star Map",
	"A deep blue glow with a ring of stars above your unit's head.",
	ACHIEVEMENT,
	{ 60, 80, 210 },
	{ 255, 240, 170 }
)
skin(
	"yellow_flash",
	"starborn",
	"Starborn Flash",
	"Bright magenta hair and a violet-lined coat, with a pink glow and star-white finishing hits. For 600 stars.",
	ACHIEVEMENT,
	{ -90, 0.9, 1 },
	"SHOWPIECE",
	{ 255, 90, 215 },
	{ 245, 235, 255 }
)
add(
	"TITLE",
	"title_storybook_hero",
	"Storybook Hero",
	"A parchment-gold nameplate for a very long story.",
	ACHIEVEMENT,
	{
		225,
		190,
		120,
	}
)
add("TITLE", "title_not_a_scratch", "Not a Scratch", "A mint nameplate. Everybody got home safe.", ACHIEVEMENT, {
	140,
	240,
	190,
})
add("TITLE", "title_already_done", "Already Done?", "A fast yellow nameplate. Blink and it's over.", ACHIEVEMENT, {
	255,
	240,
	90,
})
add(
	"TITLE",
	"title_boss_tamer",
	"Boss Tamer",
	"A brick-red nameplate with a mask on it. They wave at you now.",
	ACHIEVEMENT,
	{ 225, 95, 80 }
)
add(
	"FRAME",
	"frame_boss_mask",
	"The Boss's Mask",
	"A dark red frame with sharp teeth and a mask on top.",
	ACHIEVEMENT,
	{ 120, 25, 40 },
	{ 255, 190, 120 }
)
add(
	"TRAIL",
	"trail_ten_thousand",
	"Ten Thousand Chases",
	"Two crackling orange lines behind your unit.",
	ACHIEVEMENT,
	{ 255, 120, 40 },
	{ 255, 240, 170 }
)
add(
	"TRAIL",
	"trail_star_steps",
	"Star Steps",
	"Your unit leaves small gold stars where it walked.",
	ACHIEVEMENT,
	{ 255, 215, 95 },
	{ 255, 250, 215 }
)
add(
	"TITLE",
	"title_surfs_up",
	"Wave Whisperer",
	"A teal nameplate for someone who doesn't fear wave 100.",
	ACHIEVEMENT,
	{
		70,
		210,
		205,
	}
)
add(
	"TITLE",
	"title_arena_legend",
	"Arena Regular",
	"A sky-blue striped nameplate with a laurel wreath, for 100 Arena wins.",
	ACHIEVEMENT,
	{ 120, 190, 255 }
)
add(
	"FRAME",
	"frame_laurel",
	"Laurel Wreath",
	"A leafy green frame with a wreath on top, for 300 Arena wins.",
	ACHIEVEMENT,
	{ 50, 130, 70 },
	{ 235, 215, 120 }
)
add(
	"VICTORY_POSE",
	"pose_raid_party",
	"Raid Party",
	"Your team stands in red beams while stars fly up. For 100 raid bosses.",
	ACHIEVEMENT,
	{ 240, 90, 80 },
	{ 255, 225, 130 }
)
add("TITLE", "title_old_friend", "Old Friend", "A warm rose nameplate. We saved you a seat.", ACHIEVEMENT, {
	240,
	140,
	160,
})

---------------------------------------------------------------------------
-- Arena, at the end of a season (Data/Arena)
---------------------------------------------------------------------------

local ARENA = "Arena season rewards"

add("TITLE", "title_arena_brawler", "Arena Brawler", "A steel-blue nameplate. You can take a punch.", ARENA, {
	110,
	165,
	235,
})
add(
	"FRAME",
	"frame_arena_rival",
	"Crossed Blades",
	"A teal frame with a bolt at the top, for a real rival.",
	ARENA,
	{ 30, 140, 150 },
	{ 170, 250, 230 }
)
add("TITLE", "title_arena_ace", "Arena Ace", "A bright violet nameplate. People know your team.", ARENA, {
	190,
	130,
	255,
})
add(
	"FRAME",
	"frame_arena_master",
	"Master's Ring",
	"A deep red frame with a gold line and a crown.",
	ARENA,
	{ 170, 35, 55 },
	{ 255, 210, 110 }
)
add("TITLE", "title_arena_champion", "Arena Champion", "A golden nameplate that took a whole season to win.", ARENA, {
	255,
	205,
	70,
})
add("TITLE", "title_skybreaker", "Skybreaker", "A blazing pink nameplate for the very top of the Arena.", ARENA, {
	255,
	100,
	140,
})
add(
	"FRAME",
	"frame_skybreaker",
	"Broken Sky",
	"A sunset-pink frame with a star on top and one in every corner.",
	ARENA,
	{ 220, 50, 100 },
	{ 255, 235, 170 }
)

---------------------------------------------------------------------------
-- Raids (Data/Raids)
---------------------------------------------------------------------------

add("TITLE", "title_giant_toppler", "Giant Toppler", "A magma-orange nameplate. They fell, you stood.", "Hard raids", {
	245,
	130,
	60,
})
add(
	"FRAME",
	"frame_molten_crown",
	"Molten Crown",
	"A black stone frame with a glowing crack and a crown.",
	"Extreme raids",
	{ 62, 50, 66 },
	{ 255, 140, 50 }
)
-- One for each boss, on Extreme.
for _, title in
	{
		{
			"limitless_frost",
			"Touched the Sky",
			"An ice-blue nameplate. Nobody could touch him. You did.",
			{ 120, 190, 255 },
		},
		{ "black_wolf", "Wolf Tamer", "A blood-red nameplate. Good boy.", { 230, 80, 80 } },
		{ "light_hawk", "Hawk Catcher", "A pale violet nameplate. He dropped a feather.", { 205, 185, 255 } },
	} :: { { any } }
do
	add("TITLE", `title_raid_{title[1]}`, title[2], title[3], "Extreme raids", title[4])
end
add(
	"TITLE",
	"title_raid_captain",
	"Raid Captain",
	"A sky-blue nameplate for the one who brings friends.",
	ACHIEVEMENT,
	{
		95,
		190,
		250,
	}
)

---------------------------------------------------------------------------
-- Guilds (Data/Guilds)
---------------------------------------------------------------------------

add(
	"TITLE",
	"title_guild_breaker",
	"Bar Breaker",
	"A lantern-red nameplate. Your guild emptied all five bars.",
	"Guild boss",
	{ 235, 95, 75 }
)
add(
	"FRAME",
	"frame_guild_banner",
	"Guild Banner",
	"A navy frame with a crown on top, for a guild that has been through a lot.",
	"Guild level 5",
	{ 36, 72, 128 },
	{ 207, 232, 244 }
)

---------------------------------------------------------------------------
-- Combo Trials, one for each set from the second on (Data/Trials)
---------------------------------------------------------------------------

local TRIALS = "Combo Trials"

add("TITLE", "title_line_leader", "Line Leader", "A chalk-green nameplate. Everyone behind you, please.", TRIALS, {
	130,
	205,
	140,
})
add(
	"TRAIL",
	"trail_chalk_dust",
	"Chalk Dust",
	"Puffs of white and pink chalk behind your unit. Don't tell the teacher.",
	TRIALS,
	{ 240, 240, 232 },
	{ 255, 175, 195 }
)
add(
	"FRAME",
	"frame_blackboard",
	"Blackboard",
	"A dark green board in a wooden frame, with chalk marks that almost add up.",
	TRIALS,
	{ 38, 82, 66 },
	{ 206, 158, 100 }
)
add(
	"TITLE",
	"title_puzzle_master",
	"Puzzle Master",
	"A bright violet nameplate. You counted every single hit.",
	TRIALS,
	{ 200, 150, 255 }
)

---------------------------------------------------------------------------
-- Codes
---------------------------------------------------------------------------

add("TITLE", "title_sixteen_hit_club", "Sixteen-Hit Club", "A lime nameplate for people who count hits.", "Code", {
	190,
	240,
	80,
})
add("TITLE", "title_snowball_champion", "Snowball Champion", "A snow-white nameplate. Good aim!", "Code", {
	235,
	245,
	255,
})

add("TITLE", "title_day_one", "Day One", "A copper-pink nameplate. You were here before it was cool.", "Code", {
	255,
	150,
	130,
})
add("TITLE", "title_extra_noodles", "Extra Noodles", "A buttery nameplate. No, really, more noodles.", "Code", {
	250,
	225,
	150,
})
add("TITLE", "title_secret_handshake", "Secret Handshake", "A dark plum nameplate. We can't tell you more.", "Code", {
	185,
	115,
	205,
})

---------------------------------------------------------------------------
-- Snow Lantern Festival
---------------------------------------------------------------------------

local SNOW = "Snow Lantern Festival"

skin(
	"yellow_flash",
	"frostlight",
	"Frostlight Flash",
	"Ice-blue hair, a frosty vest and a pine-green coat tip.",
	SNOW,
	{ 150, 0.55, 1.15 }
)
add(
	"AURA",
	"aura_falling_snow",
	"Falling Snow",
	"A quiet white glow with snowflakes falling through it.",
	SNOW,
	{ 200, 225, 255 },
	{ 255, 255, 255 }
)
add(
	"FRAME",
	"frame_paper_lantern",
	"Paper Lantern",
	"A red frame with a lit paper lantern on top.",
	SNOW,
	{ 205, 60, 50 },
	{ 255, 215, 120 }
)
add("TITLE", "title_lantern_lighter", "Lantern Lighter", "A candle-yellow nameplate.", SNOW, { 255, 210, 110 })

---------------------------------------------------------------------------
-- The Great Noodle War
---------------------------------------------------------------------------

local NOODLE = "The Great Noodle War"

skin(
	"orange_fox_ninja",
	"chili",
	"Chili Fox",
	"Pepper-pink hair and deep berry pants. Extra spicy.",
	NOODLE,
	{ -55, 0.95, 0.9 }
)
add(
	"TRAIL",
	"trail_noodle_ribbon",
	"Noodle Ribbon",
	"A long noodle-yellow streak that flows behind your unit.",
	NOODLE,
	{ 250, 220, 140 },
	{ 255, 245, 210 }
)
add(
	"FRAME",
	"frame_hot_bowl",
	"Hot Bowl",
	"A frame in soup-bowl red with a hot bowl on top.",
	NOODLE,
	{ 190, 45, 35 },
	{ 255, 235, 200 }
)
add("TITLE", "title_soup_boss", "Soup Boss", "A broth-orange nameplate. The kitchen listens to you.", NOODLE, {
	255,
	160,
	80,
})

---------------------------------------------------------------------------
-- Upside-Down Carnival
---------------------------------------------------------------------------

local CARNIVAL = "Upside-Down Carnival"

skin(
	"lightning_avenger",
	"opposite",
	"Opposite Avenger",
	"Golden-brown hair, a sunny shirt and a lime belt: every color flipped.",
	CARNIVAL,
	{ 180, 1.3, 1.35 }
)
add(
	"AURA",
	"aura_rising_confetti",
	"Rising Confetti",
	"A party-pink glow with confetti flying up.",
	CARNIVAL,
	{ 255, 120, 200 },
	{ 140, 255, 210 }
)
add(
	"FRAME",
	"frame_wrong_way_up",
	"Wrong Way Up",
	"A purple and yellow frame that clashes on purpose.",
	CARNIVAL,
	{ 140, 60, 200 },
	{ 255, 230, 70 }
)
add(
	"TITLE",
	"title_professional_clown",
	"Professional Clown",
	"A bubblegum nameplate, worn with pride.",
	CARNIVAL,
	{ 255, 125, 175 }
)

---------------------------------------------------------------------------
-- Season 1: Rooftop Neon
---------------------------------------------------------------------------

local S1_FREE, S1_PAID = "Rooftop Neon season", "Rooftop Neon premium track"

add(
	"FRAME",
	"frame_city_skyline",
	"City Skyline",
	"A dusk-purple frame with a line of window light.",
	S1_FREE,
	{ 75, 60, 130 },
	{ 255, 200, 110 }
)
skin(
	"lightning_avenger",
	"city_pulse",
	"City Pulse Avenger",
	"Hot violet hair, a pink shirt and a red belt.",
	S1_FREE,
	{ 75, 1.4, 1.25 }
)
add("TITLE", "title_night_runner", "Night Runner", "An electric violet nameplate.", S1_PAID, { 165, 120, 255 })
add(
	"FRAME",
	"frame_neon_sign",
	"Neon Sign",
	"A hot pink frame with a bright cyan tube around it.",
	S1_PAID,
	{ 255, 60, 160 },
	{ 90, 245, 255 }
)
add(
	"TRAIL",
	"trail_tail_lights",
	"Tail Lights",
	"A red streak with an orange edge, like cars far below.",
	S1_PAID,
	{ 255, 50, 50 },
	{ 255, 150, 60 }
)
skin(
	"yellow_flash",
	"signal",
	"Signal Flash",
	"Go-light green hair, a teal vest and plum pants.",
	S1_PAID,
	{ 90, 0.78, 0.95 }
)
sound("sound_power_on", "Power On Finish", "A rising power-up sound plays", S1_PAID, "finisher_power")
add("TITLE", "title_never_sleeps", "Never Sleeps", "A cyan nameplate, bright at any hour.", S1_PAID, { 90, 235, 255 })
add(
	"AURA",
	"aura_flickering_sign",
	"Flickering Sign",
	"A pink glow with a blue edge. It flickers a little.",
	S1_PAID,
	{ 255, 90, 180 },
	{ 110, 160, 255 }
)
skin(
	"limitless_frost",
	"red_sign",
	"Red Sign Frost",
	"Pink-white hair and a brick-red uniform.",
	S1_PAID,
	{ 95, 1.2, 1.25 }
)
add(
	"AURA",
	"aura_city_glow",
	"City Glow",
	"A warm orange glow with a violet edge, like the sky over downtown.",
	S1_PAID,
	{ 255, 165, 90 },
	{ 150, 100, 240 }
)
skin(
	"crimson_crow",
	"neon",
	"Neon Crow",
	"A dark green coat with bright cyan lines, a cyan glow and pink finishing hits.",
	S1_PAID,
	{ -170, 1, 1.35 },
	"SHOWPIECE",
	{ 60, 235, 255 },
	{ 255, 110, 200 }
)
add(
	"TRAIL",
	"trail_neon_feathers",
	"Neon Feathers",
	"A cyan and pink streak that matches Neon Crow.",
	S1_PAID,
	{ 60, 235, 255 },
	{ 255, 110, 200 }
)

---------------------------------------------------------------------------
-- Season 2: Moonlit Harbor
---------------------------------------------------------------------------

local S2_FREE, S2_PAID = "Moonlit Harbor season", "Moonlit Harbor premium track"

add(
	"FRAME",
	"frame_full_moon",
	"Full Moon",
	"A pale silver frame with a deep blue moon on top.",
	S2_FREE,
	{ 215, 220, 235 },
	{ 45, 75, 140 }
)
skin("orange_fox_ninja", "harbor", "Harbor Fox", "Seaweed-green hair and sea-glass pants.", S2_FREE, { 125, 0.7, 0.85 })
add("TITLE", "title_deckhand", "Deckhand", "A sailcloth-white nameplate.", S2_PAID, { 235, 225, 200 })
add(
	"FRAME",
	"frame_ships_wheel",
	"Ship's Wheel",
	"A dark wood frame with a brass line.",
	S2_PAID,
	{ 110, 65, 40 },
	{ 230, 185, 90 }
)
add(
	"TRAIL",
	"trail_wake",
	"Wake",
	"A teal streak with a foam-white edge, like water behind a boat.",
	S2_PAID,
	{ 50, 170, 190 },
	{ 235, 255, 255 }
)
skin("limitless_frost", "tide", "Tide Frost", "Sea-mint hair and a teal uniform.", S2_PAID, { -90, 1.1, 1.25 })
sound("sound_harbor_chimes", "Harbor Chimes Finish", "Three soft chimes play", S2_PAID, "finisher_chimes")
add("TITLE", "title_captain_of_the_night", "Captain of the Night", "A midnight-blue nameplate.", S2_PAID, {
	110,
	145,
	235,
})
add(
	"AURA",
	"aura_harbor_lamps",
	"Harbor Lamps",
	"A lamp-yellow glow with a sea-green edge.",
	S2_PAID,
	{ 255, 205, 105 },
	{ 70, 190, 165 }
)
skin(
	"crimson_crow",
	"sea_glass",
	"Sea Glass Crow",
	"A dark olive coat lined with bright sea-green.",
	S2_PAID,
	{ 145, 1.1, 1.5 }
)
add(
	"AURA",
	"aura_moon_path",
	"Moon Path",
	"A silver glow with a blue edge, like moonlight on water.",
	S2_PAID,
	{ 225, 235, 250 },
	{ 90, 130, 220 }
)
skin(
	"yellow_flash",
	"moonlit",
	"Moonlit Flash",
	"Harbor-blue hair and olive pants, with a silver glow and moon-white finishing hits.",
	S2_PAID,
	{ 180, 0.75, 0.95 },
	"SHOWPIECE",
	{ 215, 225, 250 },
	{ 245, 250, 255 }
)
add(
	"TRAIL",
	"trail_silver_fish",
	"Silver Fish",
	"A silver and blue streak that matches Moonlit Flash.",
	S2_PAID,
	{ 205, 220, 240 },
	{ 110, 160, 230 }
)

---------------------------------------------------------------------------
-- Infinite Waves (Data/Stages)
---------------------------------------------------------------------------

add("TITLE", "title_wave_hundred", "Triple Digits", "A sea-green nameplate. A hundred waves, still dry.", "Wave 100", {
	90,
	210,
	190,
})
add("TITLE", "title_wave_two_hundred", "Is It Over Yet?", "A sunset nameplate. It is not over yet.", "Wave 200", {
	255,
	150,
	110,
})

return list
