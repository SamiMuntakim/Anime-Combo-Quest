--!strict
-- Which small drawing goes with each cosmetic. The data only names colours; the
-- stamps, borders, nameplate patterns and movements that go with them are picked
-- here and drawn by CosmeticArt (still) and CosmeticFx (moving). A cosmetic
-- without a line here gets the plain look of its kind.

local CosmeticLooks = {}

-- Small stamps: c main colour, l second colour, w white, k outline.
CosmeticLooks.STAMPS = {
	crown = [[
k...k...k
kk.klk.kk
klkklkklk
kllklkllk
klllllllk
kccccccck
kkkkkkkkk]],
	moon = [[
..kkkk.
.kllk..
kllk...
kllk..k
kllkkkk
.kllllk
..kkkk.]],
	bolt = [[
...kkkk
..kllk.
.kllk..
kllllk.
.kkllk.
..klk..
..kk...]],
	star = [[
...k...
..klk..
.kklkk.
klllllk
.kklkk.
..klk..
...k...]],
	lantern = [[
..kkk..
.kccck.
kclllck
kclwlck
kclllck
.kccck.
..klk..]],
	ring = [[
.kkk.
klllk
klklk
klklk
kcccc]],
	stud = [[
.kkk.
kwllk
klllk
kllck
.kkk.]],
	knob = [[
.kkk.
klllk
kcllk
kccck
.kkk.]],
	bowl = [[
.k.k.k.
..k.k..
kkkkkkk
klllllk
kcccccK
.kccck.
..kkk..]],
	lamp = [[
kkkkk
klclk
kclck
klclk
kkkkk]],
	wood = [[
kkkkk
kcclk
kckck
klcck
kkkkk]],
	kite = [[
....k....
...klk...
..kclck..
.kcclcck.
kllllllk.
.kcclcck.
..kclck..
...klk...
....k....
....l....
.....l...]],
	pillow = [[
k.....k
.kkkkk.
.klwlk.
.kllck.
.klcck.
.kkkkk.
k.....k]],
	wave = [[
...kkkk....
..kllllk...
.klwkkllk..
.klk..klk..
klk...kk.k.
kck.....klk
kcckkkkkcck
kcccccccccck]],
	bubble = [[
.kkk.
kwllk
kl.lk
klllk
.kkk.]],
	flame = [[
...k...
..klk..
..kllk.
.kllllk
kllwllk
kclwwlk
kcclllk
.kcccck
..kkkk.]],
	invader = [[
.....k...
....kk...
..kkkkk..
.klllllk.
klkklkklk
klllllllk
.kkkkkkk.
..k...k..]],
	crane = [[
k.........k
kk..k....kk
klk.kk..klk
klkkklkkllk
.klllwlllk.
..klllllk..
...klllkkk.
....kkk..kk]],
	fold = [[
kkkkk
kwwlk
kwlk.
klk..
kk...]],
	pumpkin = [[
....kk...
...kck...
.kkkkkkk.
kllclllk.
klkllkllk
klllllllk
klkkkkllk
.klllllk.
..kkkkk..]],
	gear = [[
..kkk..
kkklkkk
kllllk.
klk.klk
.kllllk
kkklkkk
..kkk..]],
	flower = [[
..kkk..
.klllk.
kllwllk
klwcwlk
kllwllk
.klllk.
..kkk..]],
	cloud = [[
...kkk.....
.kkwwwkkk..
kwwwwwwwlk.
kwwwwwllllk
.kkkkkkkkk.]],
	comet = [[
......kkk
....kkllk
..kkllwlk
kkcclwwlk
.kkcclllk
...kkkkk.]],
	knot = [[
.kkk.kkk.
klllklllk
klkklkklk
klllklllk
.kkkckkk.
..kckck..
.kck.kck.
.kk...kk.]],
	drum = [[
.kkkkkkk.
klllwlllk
kkkkkkkkk
kclcclclk
klcllclck
kclcclclk
.kkkkkkk.]],
	leaf = [[
....k....
.k.klk.k.
klkklkklk
.klllllk.
kllllcllk
.kkllckk.
...klk...
....k....]],
	train = [[
..kkkkk..
.kccccck.
.klwkwlk.
.kccccck.
.kclllck.
kkkkkkkkk
.k.k.k.k.]],
	book = [[
.kkk.kkk.
klwwkwwlk
klllkwllk
klwwkwwlk
klllklllk
kcckkkcck
.kk...kk.]],
	ghost = [[
..kkkk..
.kwwwwk.
kwkwwkwk
kwwwwwwk
kwwkkwwk
kwwwwllk
klkwklkk
.k.k.k..]],
	flake = [[
.k.l.k.
..klk..
kkllkk.
lllwlll
.kkllkk
..klk..
.k.l.k.]],
	bell = [[
....k....
...klk...
..klllk..
..klwlk..
..klllk..
.klllllk.
kccccccck
kkkkwkkkk
...kkk...]],
	wheel = [[
..kkkkk..
.klkckkk.
klk.c.klk
kk..c..kk
kcccwccck
kk..c..kk
klk.c.klk
.kkkckkk.
..kkkkk..]],
	scroll = [[
kkkkkkkkk
kclllllck
kkwwwwwkk
.kwkkkwk.
.kwwwwwk.
.kwkkwwk.
kkwwwwwkk
kclllllck
kkkkkkkkk]],
	tower = [[
kkk.k.kkk
klkkkkklk
klllllllk
.kclclck.
.kllkllk.
.kclkclk.
.kllkllk.
kkkkkkkkk]],
	mask = [[
kk.....kk
klkkkkklk
klllllllk
klkklkklk
klkwlwklk
.kllklllk
..kkkkkk.]],
	peak = [[
.....k.....
....kwk....
...kwwwk...
..klwlwlk..
.kcllclllk.
kccclcccllk
kkkkkkkkkkk]],
	eclipse = [[
..lllll..
.lkkkkkl.
lkkkkkkkw
lkkkkkkkl
lkkkkkkkl
lkkkkkkkl
lkkkkkkkl
.lkkkkkl.
..lllll..]],
	pencil = [[
......kk.
.....kcck
....kllck
...kllkk.
..kllk...
.kllk....
kwlk.....
kkk......]],
	laurel = [[
.kk...kk.
klk...klk
kkl...lkk
klk...klk
kkl...lkk
.klk.klk.
..kkwkk..
...kkk...]],
	cup = [[
.k.k.k...
..k.k.k..
kkkkkkkk.
kllllllkk
kllllllkk
.kcccck..
kkkkkkkk.]],
} :: { [string]: string }

-- Bits that fly in auras, trails and poses: a main, b second, w white, d darker.
CosmeticLooks.BITS = {
	blot = [[
.aa..
awaa.
aaaa.
.aa.a
..b..]],
	petal = [[
.bb..
bbaa.
.aaaa
..aa.]],
	leaf = [[
..a..
a.a.a
aaaaa
.aba.
..b..]],
	bubble = [[
.aaa.
aw..a
a...a
a..ba
.aaa.]],
	star = [[
..a..
..a..
aawaa
.aba.
.a.a.]],
	flake = [[
a.b.a
.aba.
bbwbb
.aba.
a.b.a]],
	page = [[
aaaaa.
abbba.
aaaaaa
.abbba
.aaaaa]],
	plane = [[
.....aa
..aaaa.
aaaaab.
..abb..
...b...]],
	sheep = [[
..www...
.wwwwwdd
wwwwwwdd
wwwwwww.
.d...d..]],
	bat = [[
a.....a
aa.a.aa
aaaaaaa
.aawaa.
...a...]],
	gear = [[
.a.a.
aabaa
.b.b.
aabaa
.a.a.]],
	flower = [[
.aa.aa.
.aabaa.
..bwb..
.aabaa.
.aa.aa.]],
	comet = [[
....bba
.bbbaaw
....bba]],
	wisp = [[
..a..
.aaa.
aawaa
awwwa
.aaa.]],
	coin = [[
.aaa.
abwba
abwba
abwba
.aaa.]],
	sock = [[
aaa..
bbb..
aaa..
aaaaa
.aaaa]],
} :: { [string]: string }

export type FrameLook = {
	top: string?, -- a stamp
	corner: string?,
	line: ("solid" | "check" | "dash" | "tube" | "wave" | "brick" | "zigzag" | "candy" | "holes" | "vine")?,
}
CosmeticLooks.FRAMES = {
	frame_midnight = { top = "moon", corner = "star" },
	frame_vip = { top = "crown", corner = "stud" },
	frame_hero = { top = "bolt", corner = "stud" },
	frame_legend = { top = "crown", corner = "star" },
	frame_emerald_tempest = { top = "bolt", corner = "bolt" },
	frame_cosmic_frost = { top = "star", corner = "star" },
	frame_first_step = { corner = "wood", line = "dash" },
	frame_calendar_keeper = { top = "ring", corner = "stud" },
	frame_thousand_wins = { top = "stud", corner = "stud" },
	frame_starlight = { top = "star", corner = "star" },
	frame_paper_lantern = { top = "lantern", corner = "stud" },
	frame_hot_bowl = { top = "bowl", line = "dash" },
	frame_wrong_way_up = { corner = "lamp", line = "check" },
	frame_city_skyline = { corner = "lamp", line = "dash" },
	frame_neon_sign = { corner = "stud", line = "tube" },
	frame_full_moon = { top = "moon", corner = "stud" },
	frame_ships_wheel = { top = "knob", corner = "knob" },
	frame_arena_rival = { top = "bolt", corner = "stud" },
	frame_arena_master = { top = "crown", corner = "stud" },
	frame_skybreaker = { top = "star", corner = "star", line = "dash" },
	frame_molten_crown = { top = "crown", corner = "bolt", line = "dash" },
	frame_guild_banner = { top = "crown", corner = "stud", line = "dash" },
	-- Events
	frame_kite_tail = { top = "kite", line = "candy" },
	frame_pillow_fort = { corner = "pillow", line = "check" },
	frame_big_splash = { top = "wave", corner = "bubble", line = "wave" },
	frame_campfire = { top = "flame", corner = "wood", line = "brick" },
	frame_high_score = { top = "invader", line = "check" },
	frame_folded_paper = { top = "crane", corner = "fold", line = "zigzag" },
	frame_pumpkin_patch = { top = "pumpkin", line = "vine" },
	frame_clockwork = { top = "gear", corner = "gear", line = "holes" },
	-- Seasons
	frame_garden_gate = { corner = "flower", line = "vine" },
	frame_cloud_ring = { top = "cloud", line = "wave" },
	frame_sandstone = { corner = "stud", line = "brick" },
	frame_comet_tail = { top = "comet", line = "candy" },
	frame_dojo_rope = { top = "knot", line = "candy" },
	frame_thunder_drum = { top = "drum", corner = "bolt", line = "zigzag" },
	frame_maple_crown = { top = "leaf", corner = "leaf" },
	frame_train_window = { top = "train", line = "holes" },
	frame_old_book = { top = "book", line = "dash" },
	frame_friendly_ghost = { top = "ghost", line = "wave" },
	frame_snow_globe = { top = "flake", corner = "stud" },
	frame_northern_lights = { corner = "star", line = "wave" },
	-- Check-in, achievements
	frame_tea_house = { top = "cup", corner = "wood" },
	frame_constellation = { top = "star", corner = "star", line = "zigzag" },
	frame_blackboard = { corner = "wood", line = "dash" },
	frame_torn_page = { top = "pencil", corner = "fold", line = "dash" },
	frame_open_book = { top = "book", corner = "fold" },
	frame_boss_mask = { top = "mask", corner = "stud", line = "zigzag" },
	frame_laurel = { top = "laurel", line = "vine" },
	-- Story
	frame_palebell_court = { top = "bell", corner = "knob" },
	frame_midnight_railway = { top = "wheel", line = "holes" },
	frame_cursebound_academy = { top = "scroll", line = "zigzag" },
	frame_last_rampart = { top = "tower", line = "brick" },
	frame_capeline_city = { top = "mask", corner = "bolt", line = "candy" },
	frame_cloudpeak_tournament = { top = "peak", corner = "stud", line = "wave" },
	frame_eclipse_keep = { top = "eclipse", corner = "bolt" },
	frame_blank_page = { top = "pencil", corner = "fold", line = "dash" },
} :: { [string]: FrameLook }

-- Nameplates: a pattern across the plate and a stamp in front of the name.
export type PlateLook = { pattern: ("stripes" | "waves" | "stars" | "bricks" | "rain" | "check")?, emblem: string? }
CosmeticLooks.PLATES = {
	title_kite_captain = { pattern = "stripes", emblem = "kite" },
	title_pillow_general = { pattern = "check", emblem = "pillow" },
	title_cannonball = { pattern = "waves", emblem = "bubble" },
	title_marshmallow_expert = { pattern = "stars", emblem = "flame" },
	title_one_more_try = { pattern = "check", emblem = "invader" },
	title_origami_ninja = { pattern = "stripes", emblem = "crane" },
	title_boo_crew = { pattern = "stars", emblem = "pumpkin" },
	title_wound_up = { pattern = "bricks", emblem = "gear" },
	title_cloud_gardener = { pattern = "waves", emblem = "flower" },
	title_head_in_the_clouds = { pattern = "waves", emblem = "cloud" },
	title_sand_in_my_shoes = { pattern = "waves" },
	title_wish_maker = { pattern = "stars", emblem = "comet" },
	title_rain_or_shine = { pattern = "rain", emblem = "bolt" },
	title_master_of_naps = { pattern = "stripes", emblem = "knot" },
	title_ticket_please = { pattern = "bricks", emblem = "train" },
	title_leaf_jumper = { pattern = "stars", emblem = "leaf" },
	title_overdue = { pattern = "bricks", emblem = "book" },
	title_shush = { pattern = "waves", emblem = "ghost" },
	title_penguin_friend = { pattern = "rain", emblem = "flake" },
	title_light_chaser = { pattern = "waves", emblem = "star" },
	title_constellation = { pattern = "stars", emblem = "star" },
	title_line_leader = { pattern = "stripes" },
	title_puzzle_master = { pattern = "check", emblem = "star" },
	title_page_turner = { pattern = "stripes", emblem = "book" },
	title_nosy_reader = { pattern = "check", emblem = "crane" },
	title_no_blank_pages = { pattern = "stars", emblem = "pencil" },
	title_giant_spotter = { pattern = "bricks", emblem = "peak" },
	title_margin_doodler = { pattern = "stripes", emblem = "pencil" },
	title_smudge_proof = { pattern = "rain", emblem = "pencil" },
	title_off_the_page = { pattern = "stars", emblem = "pencil" },
	title_boss_tamer = { pattern = "bricks", emblem = "mask" },
	title_arena_legend = { pattern = "stripes", emblem = "laurel" },
	title_palebell_court = { pattern = "waves", emblem = "bell" },
	title_midnight_railway = { pattern = "bricks", emblem = "wheel" },
	title_cursebound_academy = { pattern = "stripes", emblem = "scroll" },
	title_last_rampart = { pattern = "bricks", emblem = "tower" },
	title_capeline_city = { pattern = "stripes", emblem = "mask" },
	title_cloudpeak_tournament = { pattern = "waves", emblem = "peak" },
	title_eclipse_keep = { pattern = "stars", emblem = "eclipse" },
	title_blank_page = { pattern = "stripes", emblem = "pencil" },
	-- Hero Stories. One without a line here has a plain plate.
	title_story_gale_ronin = { pattern = "waves", emblem = "leaf" },
	title_story_iron_monk = { pattern = "bricks", emblem = "knot" },
	title_story_venom_shade = { pattern = "waves", emblem = "flower" },
	title_story_lotus_sage = { pattern = "check", emblem = "bowl" },
	title_story_yellow_flash = { pattern = "stripes", emblem = "bolt" },
	title_story_lightning_avenger = { pattern = "rain", emblem = "scroll" },
	title_story_orange_fox_ninja = { pattern = "check", emblem = "mask" },
	title_story_crimson_crow = { pattern = "stripes", emblem = "moon" },
	title_story_limitless_frost = { pattern = "stars", emblem = "flake" },
	title_story_shrine_tyrant = { pattern = "bricks", emblem = "crown" },
	title_story_tidebreaker = { pattern = "waves", emblem = "wave" },
	title_story_jade_empress = { pattern = "stripes", emblem = "crown" },
	title_story_cherry_blossom_medic = { pattern = "stars", emblem = "flower" },
	title_story_black_wolf = { pattern = "rain", emblem = "moon" },
} :: { [string]: PlateLook }

-- `mote` is how the lights move (CosmeticFx), `bit` what they are.
export type AuraLook = {
	mote: string,
	bit: string?,
	count: number?, -- default 10
	bolts: boolean?,
	flicker: boolean?,
	tall: boolean?,
	curtain: boolean?, -- northern lights behind the unit
	extra: Color3?,
}
CosmeticLooks.AURAS = {
	aura_vip = { mote = "rise" },
	aura_legend = { mote = "orbit", bolts = true },
	aura_firefly = { mote = "firefly" },
	aura_storm = { mote = "orbit", bolts = true },
	aura_emerald_tempest = { mote = "rise", bolts = true },
	aura_cosmic_frost = { mote = "orbit" },
	aura_deep_tide = { mote = "orbit" },
	aura_falling_snow = { mote = "snow" },
	aura_rising_confetti = { mote = "rise", tall = true, extra = Color3.fromRGB(255, 226, 90) },
	aura_flickering_sign = { mote = "firefly", flicker = true },
	aura_city_glow = { mote = "rise" },
	aura_harbor_lamps = { mote = "firefly" },
	aura_moon_path = { mote = "orbit" },
	aura_blossom_rain = { mote = "drift", bit = "petal" },
	aura_counting_sheep = { mote = "hop", bit = "sheep", count = 3 },
	aura_bubble_bath = { mote = "wobble", bit = "bubble", count = 8 },
	aura_insert_coin = { mote = "blink", bit = "coin", count = 8 },
	aura_bat_parade = { mote = "flutter", bit = "bat", count = 5 },
	aura_flower_crown = { mote = "halo", bit = "flower", count = 6 },
	aura_garden_breeze = { mote = "drift", bit = "flower", count = 7 },
	aura_shooting_stars = { mote = "streak", bit = "comet", count = 5 },
	aura_warm_sand = { mote = "ember" },
	aura_rain_dance = { mote = "rain", tall = true },
	aura_thunderhead = { mote = "halo", bolts = true, count = 8 },
	aura_falling_leaves = { mote = "drift", bit = "leaf", count = 8 },
	aura_station_steam = { mote = "wobble", count = 9 },
	aura_flying_pages = { mote = "swirl", bit = "page", count = 7 },
	aura_ghost_lights = { mote = "flutter", bit = "wisp", count = 5 },
	aura_northern_lights = { mote = "firefly", curtain = true, count = 5 },
	aura_shaken_globe = { mote = "swirl", bit = "flake", count = 9 },
	aura_warm_tea = { mote = "wobble", count = 6 },
	aura_star_map = { mote = "halo", bit = "star", count = 7 },
} :: { [string]: AuraLook }

-- "ribbon" is two flowing bands, "bits" small things tumbling back, "zigzag" a
-- crackling line, "rails" a track on the ground, "bands" three stripes, "steps"
-- prints that stay where they fell.
export type TrailLook = {
	style: "ribbon" | "bits" | "zigzag" | "rails" | "bands" | "steps",
	bit: string?,
	extra: Color3?, -- the third colour of "bands"
}
CosmeticLooks.TRAILS = {
	trail_bubbles = { style = "bits", bit = "bubble" },
	trail_kite_ribbon = { style = "bands", extra = Color3.fromRGB(255, 214, 90) },
	trail_campfire_sparks = { style = "bits", bit = "wisp" },
	trail_paper_planes = { style = "bits", bit = "plane" },
	trail_loose_gears = { style = "bits", bit = "gear" },
	trail_flower_path = { style = "steps", bit = "flower" },
	trail_petal_wind = { style = "bits", bit = "petal" },
	trail_sand_wave = { style = "bands", extra = Color3.fromRGB(190, 120, 70) },
	trail_comet = { style = "bits", bit = "comet" },
	trail_static = { style = "zigzag" },
	trail_thunderclap = { style = "bands", extra = Color3.fromRGB(60, 70, 160) },
	trail_leaf_pile = { style = "bits", bit = "leaf" },
	trail_night_rails = { style = "rails" },
	trail_lost_socks = { style = "steps", bit = "sock" },
	trail_flying_pages = { style = "bits", bit = "page" },
	trail_sled_tracks = { style = "rails" },
	trail_aurora = { style = "bands", extra = Color3.fromRGB(180, 110, 240) },
	trail_ten_thousand = { style = "zigzag" },
	trail_chalk_dust = { style = "bits", bit = "wisp" },
	trail_ink_drops = { style = "steps", bit = "blot" },
	trail_star_steps = { style = "steps", bit = "star" },
} :: { [string]: TrailLook }

-- Victory light: which way its bits go, and what they are.
export type PoseLook = { bit: string?, move: "up" | "down" | "across", curtain: boolean?, bolts: boolean? }
CosmeticLooks.POSES = {
	pose_garden_party = { bit = "petal", move = "down" },
	pose_make_a_wish = { bit = "comet", move = "across" },
	pose_final_drumbeat = { move = "up", bolts = true },
	pose_leaf_shower = { bit = "leaf", move = "down" },
	pose_story_time = { bit = "page", move = "across" },
	pose_curtain_of_light = { bit = "flake", move = "down", curtain = true },
	pose_raid_party = { bit = "star", move = "up" },
} :: { [string]: PoseLook }

return CosmeticLooks
