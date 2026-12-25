--!strict
-- Cosmetics of the events and seasons after the first few (those are in
-- Earned.luau). Each event has a recolor, a frame, a title, and an aura or a
-- trail. Each season has a free frame and recolor; the rest is its premium
-- track.

local make = require("./Builder")()
local add, skin = make.add, make.skin

---------------------------------------------------------------------------
-- The Great Kite Race
---------------------------------------------------------------------------

local KITES = "The Great Kite Race"

skin(
	"tidebreaker",
	"kite",
	"Kite Breaker",
	"A sky-blue hat and sash, a green vest and brick-red shorts. Holds on tight.",
	KITES,
	{ 150, 1, 1.1 }
)
add(
	"TRAIL",
	"trail_kite_ribbon",
	"Kite Ribbon",
	"A long tail in red, white and yellow, like a kite's.",
	KITES,
	{ 235, 70, 80 },
	{ 245, 245, 255 }
)
add(
	"FRAME",
	"frame_kite_tail",
	"Kite Tail",
	"A sky-blue frame with white stripes and a kite caught on top.",
	KITES,
	{ 60, 150, 235 },
	{ 250, 250, 255 }
)
add(
	"TITLE",
	"title_kite_captain",
	"Kite Captain",
	"A sky-blue striped nameplate with a kite. Please don't let go.",
	KITES,
	{ 110, 195, 255 }
)

---------------------------------------------------------------------------
-- The Pillow Fort Siege
---------------------------------------------------------------------------

local PILLOWS = "The Pillow Fort Siege"

skin(
	"shrine_tyrant",
	"pajama",
	"Pajama Tyrant",
	"A lavender sash and pale blue pajama trousers. Bedtime is when he says so.",
	PILLOWS,
	{ -60, 0.45, 1.65 }
)
add(
	"AURA",
	"aura_counting_sheep",
	"Counting Sheep",
	"A sleepy lilac glow, with small sheep hopping past. One, two, zzz...",
	PILLOWS,
	{ 185, 160, 240 },
	{ 245, 235, 255 }
)
add(
	"FRAME",
	"frame_pillow_fort",
	"Pillow Fort",
	"A quilted lilac frame with a pillow in every corner.",
	PILLOWS,
	{ 150, 125, 215 },
	{ 255, 225, 240 }
)
add(
	"TITLE",
	"title_pillow_general",
	"Pillow General",
	"A quilted pink nameplate. Leads from the couch.",
	PILLOWS,
	{ 250, 170, 205 }
)

---------------------------------------------------------------------------
-- Splash Summit
---------------------------------------------------------------------------

local SPLASH = "Splash Summit"

skin(
	"black_wolf",
	"surf",
	"Surf Wolf",
	"Sea-green armor and a teal cape. That sword is a perfectly good surfboard.",
	SPLASH,
	{ -59, 2.1, 1.36 }
)
add(
	"AURA",
	"aura_bubble_bath",
	"Bubble Bath",
	"A watery blue glow with round bubbles floating up.",
	SPLASH,
	{ 95, 200, 250 },
	{ 225, 250, 255 }
)
add(
	"FRAME",
	"frame_big_splash",
	"Big Splash",
	"A sea-blue frame with a curling wave on top and bubbles in the corners.",
	SPLASH,
	{ 25, 135, 195 },
	{ 180, 240, 250 }
)
add(
	"TITLE",
	"title_cannonball",
	"Cannonball!",
	"A wavy pool-blue nameplate. Everyone nearby is wet now.",
	SPLASH,
	{ 80, 210, 240 }
)

---------------------------------------------------------------------------
-- Campfire Tales
---------------------------------------------------------------------------

local CAMP = "Campfire Tales"

skin(
	"jade_empress",
	"campfire",
	"Campfire Empress",
	"A glowing orange dress with green vines, warm enough to toast bread on.",
	CAMP,
	{ 30, 1, 1.2 }
)
add(
	"TRAIL",
	"trail_campfire_sparks",
	"Campfire Sparks",
	"Little orange flames tumble along behind your unit.",
	CAMP,
	{ 255, 135, 45 },
	{ 255, 220, 110 }
)
add(
	"FRAME",
	"frame_campfire",
	"Campfire",
	"A frame of logs with a flame on top.",
	CAMP,
	{ 120, 70, 45 },
	{ 255, 170, 70 }
)
add(
	"TITLE",
	"title_marshmallow_expert",
	"Marshmallow Expert",
	"A toasty orange nameplate with a flame. Golden outside, gooey inside.",
	CAMP,
	{ 255, 175, 105 }
)

---------------------------------------------------------------------------
-- Insert Coin
---------------------------------------------------------------------------

local ARCADE = "Insert Coin"

skin(
	"limitless_frost",
	"arcade",
	"High Score Frost",
	"Peach-white hair and a mustard-gold uniform. First place looks like this.",
	ARCADE,
	{ 150, 1.5, 1.6 }
)
add(
	"AURA",
	"aura_insert_coin",
	"Insert Coin",
	"A green screen glow with coins that blink on and off.",
	ARCADE,
	{ 90, 230, 120 },
	{ 255, 215, 80 }
)
add(
	"FRAME",
	"frame_high_score",
	"High Score",
	"A black and green checkered frame with a small invader on top.",
	ARCADE,
	{ 30, 45, 50 },
	{ 95, 245, 130 }
)
add(
	"TITLE",
	"title_one_more_try",
	"One More Try",
	"A checkered screen-green nameplate with an invader. The last one, promise.",
	ARCADE,
	{ 120, 240, 140 }
)

---------------------------------------------------------------------------
-- The Paper Parade
---------------------------------------------------------------------------

local PAPER = "The Paper Parade"

skin(
	"tidebreaker",
	"paper",
	"Paper Breaker",
	"White from hat to shorts, with neat brown folds. Keep away from puddles.",
	PAPER,
	{ 0, 0.1, 1.76 }
)
add(
	"TRAIL",
	"trail_paper_planes",
	"Paper Planes",
	"Small red and white paper planes follow your unit.",
	PAPER,
	{ 250, 248, 240 },
	{ 240, 110, 100 }
)
add(
	"FRAME",
	"frame_folded_paper",
	"Folded Paper",
	"A red paper frame with a zigzag fold and a crane on top.",
	PAPER,
	{ 205, 65, 70 },
	{ 250, 240, 225 }
)
add(
	"TITLE",
	"title_origami_ninja",
	"Origami Ninja",
	"A striped paper-red nameplate with a crane. Folds under pressure.",
	PAPER,
	{ 245, 130, 120 }
)

---------------------------------------------------------------------------
-- Midnight Masquerade
---------------------------------------------------------------------------

local MASKS = "Midnight Masquerade"

skin(
	"black_wolf",
	"pumpkin",
	"Pumpkin Wolf",
	"Rusty orange armor with leaf-green trim. Scary from the front, tasty from the side.",
	MASKS,
	{ 147, 3, 1.44 }
)
add(
	"AURA",
	"aura_bat_parade",
	"Bat Parade",
	"A violet glow with little bats fluttering through it.",
	MASKS,
	{ 145, 80, 215 },
	{ 255, 150, 60 }
)
add(
	"FRAME",
	"frame_pumpkin_patch",
	"Pumpkin Patch",
	"A viny green frame with a grinning pumpkin on top.",
	MASKS,
	{ 65, 100, 55 },
	{ 255, 150, 50 }
)
add(
	"TITLE",
	"title_boo_crew",
	"Boo Crew",
	"A pumpkin-orange nameplate. Boo. There, you've been scared.",
	MASKS,
	{ 255, 150, 60 }
)

---------------------------------------------------------------------------
-- The Clockwork Relay
---------------------------------------------------------------------------

local CLOCK = "The Clockwork Relay"

skin(
	"shrine_tyrant",
	"clockwork",
	"Clockwork Tyrant",
	"A copper-orange sash and plum trousers. Wind him up and stand back.",
	CLOCK,
	{ 30, 1.2, 1.3 }
)
add(
	"TRAIL",
	"trail_loose_gears",
	"Loose Gears",
	"Brass and copper gears roll away behind your unit. Probably not important.",
	CLOCK,
	{ 225, 170, 75 },
	{ 190, 105, 65 }
)
add(
	"FRAME",
	"frame_clockwork",
	"Clockwork",
	"A brass frame with a gear on top and one in every corner.",
	CLOCK,
	{ 165, 115, 50 },
	{ 250, 215, 130 }
)
add(
	"TITLE",
	"title_wound_up",
	"All Wound Up",
	"A brass nameplate with a gear. Tick, tick, tick, tick...",
	CLOCK,
	{ 230, 185, 100 }
)

---------------------------------------------------------------------------
-- Season 3: Cloud Garden
---------------------------------------------------------------------------

local S3_FREE, S3_PAID = "Cloud Garden season", "Cloud Garden premium track"

add(
	"FRAME",
	"frame_garden_gate",
	"Garden Gate",
	"A leafy frame with a flower in every corner.",
	S3_FREE,
	{ 85, 160, 90 },
	{ 255, 180, 210 }
)
skin(
	"jade_empress",
	"cloud_garden",
	"Garden Empress",
	"A spring-green dress with rosy vines. Bees approve.",
	S3_FREE,
	{ 120, 0.45, 1.65 }
)
add(
	"TITLE",
	"title_cloud_gardener",
	"Cloud Gardener",
	"A rose nameplate with a flower. Waters everything twice.",
	S3_PAID,
	{ 255, 165, 200 }
)
add(
	"FRAME",
	"frame_cloud_ring",
	"Cloud Ring",
	"A pale blue frame with a soft wave and a cloud on top.",
	S3_PAID,
	{ 135, 190, 240 },
	{ 255, 255, 255 }
)
add(
	"TRAIL",
	"trail_flower_path",
	"Flower Path",
	"Pink and yellow flowers grow where your unit walked.",
	S3_PAID,
	{ 255, 145, 190 },
	{ 255, 230, 120 }
)
skin(
	"shrine_tyrant",
	"blossom",
	"Blossom Tyrant",
	"A hot pink sash and midnight-blue trousers. He likes flowers. Don't mention it.",
	S3_PAID,
	{ -30, 1, 1.25 }
)
add(
	"VICTORY_POSE",
	"pose_garden_party",
	"Garden Party",
	"Your team stands in pink light while petals rain down.",
	S3_PAID,
	{ 255, 150, 195 },
	{ 255, 235, 240 }
)
add(
	"TITLE",
	"title_head_in_the_clouds",
	"Head in the Clouds",
	"A cloudy blue nameplate. Sorry, what was the question?",
	S3_PAID,
	{ 165, 210, 250 }
)
add(
	"AURA",
	"aura_garden_breeze",
	"Garden Breeze",
	"A fresh green glow with flowers drifting past.",
	S3_PAID,
	{ 140, 225, 140 },
	{ 255, 190, 215 }
)
skin(
	"black_wolf",
	"moss",
	"Mossy Wolf",
	"Pale sage armor and a gray-green cape. He sat still for too long.",
	S3_PAID,
	{ -149, 0.83, 1.91 }
)
add(
	"AURA",
	"aura_flower_crown",
	"Flower Crown",
	"A rosy glow and a ring of flowers above your unit's head.",
	S3_PAID,
	{ 255, 155, 180 },
	{ 255, 240, 160 }
)
skin(
	"tidebreaker",
	"petal",
	"Petal Breaker",
	"A blush hat, a lilac vest and mint shorts, with a petal-pink glow and white finishing hits.",
	S3_PAID,
	{ -60, 0.45, 1.65 },
	"SHOWPIECE",
	{ 255, 165, 205 },
	{ 255, 245, 250 }
)
add(
	"TRAIL",
	"trail_petal_wind",
	"Petal Wind",
	"Pink petals blow along behind your unit. Matches Petal Breaker.",
	S3_PAID,
	{ 255, 165, 205 },
	{ 255, 245, 250 }
)

---------------------------------------------------------------------------
-- Season 4: Desert Comets
---------------------------------------------------------------------------

local S4_FREE, S4_PAID = "Desert Comets season", "Desert Comets premium track"

add(
	"FRAME",
	"frame_sandstone",
	"Sandstone",
	"A frame of warm sandstone blocks with gold studs.",
	S4_FREE,
	{ 215, 160, 95 },
	{ 250, 220, 160 }
)
skin(
	"black_wolf",
	"dune",
	"Dune Wolf",
	"Cream armor and a sandy cape. There is sand in the armor too.",
	S4_FREE,
	{ 151, 1.05, 1.87 }
)
add(
	"TITLE",
	"title_sand_in_my_shoes",
	"Sand in My Shoes",
	"A dune-yellow nameplate with soft waves. It gets everywhere.",
	S4_PAID,
	{ 240, 205, 130 }
)
add(
	"FRAME",
	"frame_comet_tail",
	"Comet Tail",
	"A dusky violet frame with bright stripes and a comet on top.",
	S4_PAID,
	{ 90, 65, 160 },
	{ 255, 200, 120 }
)
add(
	"TRAIL",
	"trail_sand_wave",
	"Sand Wave",
	"Three bands in gold, cream and clay, like the side of a dune.",
	S4_PAID,
	{ 235, 175, 85 },
	{ 255, 235, 190 }
)
skin(
	"tidebreaker",
	"mirage",
	"Mirage Breaker",
	"A lime hat, an olive vest and purple shorts. You're not sure he's really there.",
	S4_PAID,
	{ 60, 1, 1.1 }
)
add(
	"VICTORY_POSE",
	"pose_make_a_wish",
	"Make a Wish",
	"Your team stands in golden light while comets shoot past.",
	S4_PAID,
	{ 255, 190, 95 },
	{ 215, 200, 255 }
)
add(
	"TITLE",
	"title_wish_maker",
	"Wish Maker",
	"A starry violet nameplate with a comet. Don't tell anyone the wish.",
	S4_PAID,
	{ 175, 145, 255 }
)
add(
	"AURA",
	"aura_warm_sand",
	"Warm Sand",
	"An orange glow with sand sparkling up from the ground.",
	S4_PAID,
	{ 250, 170, 80 },
	{ 255, 230, 165 }
)
skin(
	"crimson_crow",
	"comet",
	"Comet Crow",
	"A clay-brown coat lined with bright lime, easy to spot at night.",
	S4_PAID,
	{ 90, 1, 1.6 }
)
add(
	"AURA",
	"aura_shooting_stars",
	"Shooting Stars",
	"A night-violet glow with small comets flying across it.",
	S4_PAID,
	{ 120, 95, 225 },
	{ 255, 220, 140 }
)
skin(
	"jade_empress",
	"comet",
	"Comet Empress",
	"A bright violet dress with golden-green vines, a violet glow and gold finishing hits.",
	S4_PAID,
	{ -60, 1, 1.3 },
	"SHOWPIECE",
	{ 175, 90, 255 },
	{ 255, 225, 130 }
)
add(
	"TRAIL",
	"trail_comet",
	"Comet Swarm",
	"Violet and gold comets chase your unit. Matches Comet Empress.",
	S4_PAID,
	{ 175, 90, 255 },
	{ 255, 225, 130 }
)

---------------------------------------------------------------------------
-- Season 5: Thunder Peak
---------------------------------------------------------------------------

local S5_FREE, S5_PAID = "Thunder Peak season", "Thunder Peak premium track"

add(
	"FRAME",
	"frame_dojo_rope",
	"Dojo Rope",
	"A frame of twisted straw rope with a big knot on top.",
	S5_FREE,
	{ 200, 165, 100 },
	{ 245, 235, 205 }
)
skin(
	"lightning_avenger",
	"storm_cloud",
	"Storm Cloud Avenger",
	"Deep teal hair and trousers and a violet belt. He forgot his umbrella.",
	S5_FREE,
	{ -30, 1.3, 1.3 }
)
add(
	"TITLE",
	"title_rain_or_shine",
	"Rain or Shine",
	"A rainy slate-blue nameplate with a bolt. Training is never canceled.",
	S5_PAID,
	{ 130, 160, 215 }
)
add(
	"FRAME",
	"frame_thunder_drum",
	"Thunder Drum",
	"A storm-gray frame with a jagged yellow edge and a drum on top.",
	S5_PAID,
	{ 70, 75, 110 },
	{ 255, 230, 90 }
)
add(
	"TRAIL",
	"trail_static",
	"Static",
	"Two crackling blue lines behind your unit. Don't touch the door handle.",
	S5_PAID,
	{ 90, 170, 255 },
	{ 240, 250, 255 }
)
skin(
	"black_wolf",
	"thunderhead",
	"Thunderhead Wolf",
	"Deep violet armor and a dark purple cape, like the sky before it pours.",
	S5_PAID,
	{ 31, 3, 1.02 }
)
add(
	"VICTORY_POSE",
	"pose_final_drumbeat",
	"Final Drumbeat",
	"Lightning strikes around your team as sparks fly up. Boom.",
	S5_PAID,
	{ 95, 130, 255 },
	{ 255, 240, 130 }
)
add(
	"TITLE",
	"title_master_of_naps",
	"Master of Naps",
	"A straw-colored nameplate with a rope knot. Sleeping is also training.",
	S5_PAID,
	{ 235, 215, 155 }
)
add(
	"AURA",
	"aura_rain_dance",
	"Rain Dance",
	"A stormy blue glow with rain falling through it.",
	S5_PAID,
	{ 80, 120, 190 },
	{ 175, 215, 255 }
)
skin(
	"tidebreaker",
	"squall",
	"Squall Breaker",
	"A purple hat, a navy vest and grass-green shorts. The hat has never blown off.",
	S5_PAID,
	{ -120, 1, 1.1 }
)
add(
	"AURA",
	"aura_thunderhead",
	"Thunderhead",
	"A dark blue glow with lightning, and a ring of lights above your unit's head.",
	S5_PAID,
	{ 65, 85, 200 },
	{ 255, 235, 110 }
)
skin(
	"shrine_tyrant",
	"thunder",
	"Thunder Tyrant",
	"An electric blue sash and forest-green trousers, a blue glow and yellow finishing hits.",
	S5_PAID,
	{ -120, 1.25, 1.35 },
	"SHOWPIECE",
	{ 70, 120, 255 },
	{ 255, 240, 110 }
)
add(
	"TRAIL",
	"trail_thunderclap",
	"Thunderclap",
	"Three bands in blue, yellow and night. Matches Thunder Tyrant.",
	S5_PAID,
	{ 70, 120, 255 },
	{ 255, 240, 110 }
)

---------------------------------------------------------------------------
-- Season 6: Maple Express
---------------------------------------------------------------------------

local S6_FREE, S6_PAID = "Maple Express season", "Maple Express premium track"

add(
	"FRAME",
	"frame_maple_crown",
	"Maple Crown",
	"A brown frame with red maple leaves on top and in the corners.",
	S6_FREE,
	{ 150, 60, 40 },
	{ 255, 145, 60 }
)
skin(
	"orange_fox_ninja",
	"maple",
	"Maple Fox",
	"Yellow-green hair and golden pants, like the first leaf to turn.",
	S6_FREE,
	{ 30, 0.9, 0.95 }
)
add(
	"TITLE",
	"title_ticket_please",
	"Ticket, Please",
	"A brick-red nameplate with a train. You do have a ticket?",
	S6_PAID,
	{ 235, 120, 95 }
)
add(
	"FRAME",
	"frame_train_window",
	"Window Seat",
	"A dark green frame with a row of lit windows and a train on top.",
	S6_PAID,
	{ 45, 90, 75 },
	{ 255, 215, 130 }
)
add(
	"TRAIL",
	"trail_leaf_pile",
	"Leaf Pile",
	"Orange and red leaves tumble behind your unit.",
	S6_PAID,
	{ 245, 130, 50 },
	{ 210, 60, 50 }
)
skin(
	"crimson_crow",
	"maple",
	"Maple Crow",
	"A plum-gray coat lined with bright orange-red. Rustles when he walks.",
	S6_PAID,
	{ 20, 1.1, 1.5 }
)
add(
	"VICTORY_POSE",
	"pose_leaf_shower",
	"Leaf Shower",
	"Your team stands in amber light while leaves come down.",
	S6_PAID,
	{ 250, 150, 60 },
	{ 215, 70, 55 }
)
add(
	"TITLE",
	"title_leaf_jumper",
	"Leaf Pile Jumper",
	"A maple-orange nameplate with a leaf. Someone just raked those!",
	S6_PAID,
	{ 255, 155, 75 }
)
add(
	"AURA",
	"aura_station_steam",
	"Station Steam",
	"A warm lamp glow with puffs of white steam.",
	S6_PAID,
	{ 240, 200, 150 },
	{ 255, 255, 255 }
)
skin(
	"tidebreaker",
	"express",
	"Express Breaker",
	"A deep green hat and vest and wine-red shorts. Always two minutes early.",
	S6_PAID,
	{ 90, 1.5, 0.8 }
)
add(
	"AURA",
	"aura_falling_leaves",
	"Falling Leaves",
	"An orange glow with red and yellow leaves coming down.",
	S6_PAID,
	{ 235, 110, 50 },
	{ 255, 205, 90 }
)
skin(
	"black_wolf",
	"conductor",
	"Conductor Wolf",
	"Rose-tinted armor and a burgundy cape, with a red glow and golden finishing hits.",
	S6_PAID,
	{ 91, 2.25, 1.27 },
	"SHOWPIECE",
	{ 220, 70, 85 },
	{ 255, 210, 110 }
)
add(
	"TRAIL",
	"trail_night_rails",
	"Night Rails",
	"A railway track runs out behind your unit. Matches Conductor Wolf.",
	S6_PAID,
	{ 150, 75, 70 },
	{ 255, 210, 110 }
)

---------------------------------------------------------------------------
-- Season 7: Ghost Library
---------------------------------------------------------------------------

local S7_FREE, S7_PAID = "Ghost Library season", "Ghost Library premium track"

add(
	"FRAME",
	"frame_old_book",
	"Old Book",
	"A leather-brown frame with stitches and an open book on top.",
	S7_FREE,
	{ 110, 70, 55 },
	{ 240, 225, 185 }
)
skin(
	"shrine_tyrant",
	"inkstain",
	"Inkstain Tyrant",
	"A gray sash and near-black trousers. He knocked over the ink again.",
	S7_FREE,
	{ 0, 0.15, 0.66 }
)
add(
	"TITLE",
	"title_overdue",
	"Overdue",
	"A leather nameplate with a book. Only four hundred years late.",
	S7_PAID,
	{ 215, 160, 110 }
)
add(
	"FRAME",
	"frame_friendly_ghost",
	"Friendly Ghost",
	"A misty teal frame with a wavy edge and a small ghost on top.",
	S7_PAID,
	{ 65, 125, 135 },
	{ 215, 250, 240 }
)
add(
	"TRAIL",
	"trail_ink_ribbon",
	"Spilled Ink",
	"A dark ink-blue streak with a violet edge flows behind your unit.",
	S7_PAID,
	{ 45, 45, 110 },
	{ 150, 125, 230 }
)
skin(
	"limitless_frost",
	"bookworm",
	"Bookworm Frost",
	"Snow-white hair and a light gray uniform. Reads three books at once.",
	S7_PAID,
	{ 0, 0.1, 1.9 }
)
add(
	"VICTORY_POSE",
	"pose_story_time",
	"Story Time",
	"Your team stands in pale green light while pages fly past.",
	S7_PAID,
	{ 150, 225, 200 },
	{ 250, 245, 225 }
)
add(
	"TITLE",
	"title_shush",
	"Shhh!",
	"A misty teal nameplate with a ghost. This is a library.",
	S7_PAID,
	{ 155, 225, 215 }
)
add(
	"AURA",
	"aura_flying_pages",
	"Flying Pages",
	"A candle-yellow glow with loose pages circling up.",
	S7_PAID,
	{ 235, 205, 140 },
	{ 255, 250, 230 }
)
skin(
	"jade_empress",
	"ghost",
	"Ghostly Empress",
	"A pale aqua dress with pink vines. She has haunted the poetry shelf for ages.",
	S7_PAID,
	{ 180, 0.45, 1.65 }
)
add(
	"AURA",
	"aura_ghost_lights",
	"Ghost Lights",
	"A sea-green glow with little spirit lights that follow your unit about.",
	S7_PAID,
	{ 85, 205, 180 },
	{ 215, 255, 235 }
)
skin(
	"crimson_crow",
	"spectre",
	"Spectre Crow",
	"A gray-green coat lined with bright mint, a ghostly mint glow and pale finishing hits.",
	S7_PAID,
	{ 175, 0.8, 2 },
	"SHOWPIECE",
	{ 95, 245, 205 },
	{ 230, 255, 245 }
)
add(
	"TRAIL",
	"trail_flying_pages",
	"Flying Pages Trail",
	"Mint and white pages flutter behind your unit. Matches Spectre Crow.",
	S7_PAID,
	{ 95, 245, 205 },
	{ 230, 255, 245 }
)

---------------------------------------------------------------------------
-- Season 8: Aurora Station
---------------------------------------------------------------------------

local S8_FREE, S8_PAID = "Aurora Station season", "Aurora Station premium track"

add(
	"FRAME",
	"frame_snow_globe",
	"Snow Globe",
	"An icy frame with silver studs and a snowflake on top.",
	S8_FREE,
	{ 120, 175, 220 },
	{ 245, 252, 255 }
)
skin(
	"tidebreaker",
	"polar",
	"Polar Breaker",
	"A pale blue hat, an ice-blue vest and cream shorts. Yes, shorts.",
	S8_FREE,
	{ 180, 0.45, 1.65 }
)
add(
	"TITLE",
	"title_penguin_friend",
	"Penguin's Friend",
	"A snowy ice-blue nameplate with a snowflake. They told you their names.",
	S8_PAID,
	{ 180, 225, 255 }
)
add(
	"FRAME",
	"frame_northern_lights",
	"Northern Lights",
	"A deep green frame with a bright green wave and stars in the corners.",
	S8_PAID,
	{ 25, 85, 95 },
	{ 120, 255, 190 }
)
add(
	"TRAIL",
	"trail_sled_tracks",
	"Sled Tracks",
	"Two icy blue sled tracks behind your unit.",
	S8_PAID,
	{ 130, 180, 225 },
	{ 235, 248, 255 }
)
skin(
	"lightning_avenger",
	"polar",
	"Polar Avenger",
	"Frosted sea-green hair and trousers and a silvery blue belt.",
	S8_PAID,
	{ -60, 0.5, 1.7 }
)
add(
	"VICTORY_POSE",
	"pose_curtain_of_light",
	"Curtain of Light",
	"Northern lights rise behind your team while snow comes down.",
	S8_PAID,
	{ 95, 240, 170 },
	{ 185, 130, 250 }
)
add(
	"TITLE",
	"title_light_chaser",
	"Light Chaser",
	"A wavy aurora-green nameplate with a star. Worth staying up for.",
	S8_PAID,
	{ 130, 250, 180 }
)
add(
	"AURA",
	"aura_shaken_globe",
	"Shaken Globe",
	"An icy glow with snowflakes swirling up around your unit.",
	S8_PAID,
	{ 150, 205, 250 },
	{ 250, 253, 255 }
)
skin(
	"black_wolf",
	"dawn",
	"Polar Dawn Wolf",
	"White-pink armor and a dusty rose cape, like the first sunrise in months.",
	S8_PAID,
	{ 91, 0.83, 1.91 }
)
add(
	"AURA",
	"aura_northern_lights",
	"Northern Lights Aura",
	"Curtains of green and violet light wave behind your unit.",
	S8_PAID,
	{ 90, 245, 165 },
	{ 175, 110, 250 }
)
skin(
	"jade_empress",
	"aurora",
	"Aurora Empress",
	"A bright teal dress with violet vines, a green glow and violet finishing hits.",
	S8_PAID,
	{ 180, 1, 1.2 },
	"SHOWPIECE",
	{ 80, 245, 185 },
	{ 200, 150, 255 }
)
add(
	"TRAIL",
	"trail_aurora",
	"Aurora Ribbon",
	"Three bands in green, lilac and violet. Matches Aurora Empress.",
	S8_PAID,
	{ 80, 245, 185 },
	{ 200, 150, 255 }
)

return make.list
