--!strict
-- Cosmetics sold for Robux (Data/Products). Skins are palette work on the
-- unit's own sprites. An edition or showpiece also has `color`, the glow around
-- the unit, and `color2`, the color of its finishing hits; a plain recolor has
-- neither. `text` may only promise what the client really draws.

local Units = require("../Units")
local Upcoming = require("./Upcoming")

local STARTER, VIP = "Starter Bundle", "VIP pass"
local HERO, LEGEND = "Hero Bundle", "Legend Bundle"

type Rgb = { number }

local list: { any } = {}

local function add(def: any)
	table.insert(list, def)
end

local function skin(
	unitId: string,
	look: string,
	name: string,
	text: string,
	tier: string,
	shift: { number }, -- hue, saturation, value
	glow: Rgb?,
	finisher: Rgb?,
	source: string?
)
	add({
		id = `skin_{unitId}_{look}`,
		kind = "SKIN",
		name = name,
		text = text,
		tier = tier,
		unitId = unitId,
		recolor = { hue = shift[1], saturation = shift[2], value = shift[3], keepSkin = true },
		color = glow,
		color2 = finisher,
		source = source or "Shop",
	})
end

-- Yellow Flash
skin(
	"yellow_flash",
	"midnight",
	"Midnight Flash",
	"Deep blue hair, a violet vest and a blue-tipped coat.",
	"RECOLOR",
	{ -150, 0.8, 0.95 },
	nil,
	nil,
	STARTER
)
skin(
	"yellow_flash",
	"silver",
	"Silver Flash",
	"Frosty silver hair and a calm gray outfit.",
	"RECOLOR",
	{ 160, 0.35, 1.15 }
)
skin(
	"yellow_flash",
	"jade",
	"Jade Comet",
	"Sea-green hair and wine-red pants. Jade glow, jade finishing hits.",
	"EDITION",
	{ 110, 0.9, 1 },
	{ 70, 235, 180 },
	{ 170, 255, 220 }
)
skin(
	"yellow_flash",
	"lantern",
	"Lantern Flash",
	"Festival red hair and teal pants. Warm lantern glow, golden finishing hits.",
	"EDITION",
	{ -50, 0.88, 0.95 },
	{ 255, 120, 70 },
	{ 255, 205, 90 }
)

-- Lightning Avenger
skin("lightning_avenger", "violet", "Violet Volt", "Purple hair and a plum outfit.", "RECOLOR", { 60, 1.2, 1 })
skin(
	"lightning_avenger",
	"scarlet",
	"Scarlet Thunder",
	"Dark red hair and a rose shirt. Scarlet glow, red finishing hits.",
	"EDITION",
	{ 120, 1.25, 1.1 },
	{ 235, 60, 90 },
	{ 255, 140, 150 }
)
skin(
	"lightning_avenger",
	"tempest",
	"Emerald Tempest",
	"Storm-green hair and a mint blade. Bright emerald glow, green finishing hits.",
	"SHOWPIECE",
	{ -90, 1.3, 1.2 },
	{ 60, 240, 120 },
	{ 190, 255, 170 }
)
skin(
	"lightning_avenger",
	"lantern",
	"Lantern Thunder",
	"Bronze hair and a sandy shirt. Warm lantern glow, golden finishing hits.",
	"EDITION",
	{ 175, 1.3, 1.15 },
	{ 255, 150, 60 },
	{ 255, 215, 100 }
)

-- Orange Fox Ninja
skin("orange_fox_ninja", "tidal", "Tidal Fox", "Ocean-blue hair and a sky-blue outfit.", "RECOLOR", { 178, 0.82, 1 })
skin(
	"orange_fox_ninja",
	"twilight",
	"Twilight Fox",
	"Bright violet hair and pants. Purple glow, pink finishing hits.",
	"EDITION",
	{ -110, 0.85, 1 },
	{ 170, 100, 255 },
	{ 255, 160, 240 }
)
skin(
	"orange_fox_ninja",
	"lantern",
	"Lantern Fox",
	"Festival red from head to toe. Warm lantern glow, golden finishing hits.",
	"EDITION",
	{ -30, 0.9, 0.95 },
	{ 255, 95, 60 },
	{ 255, 200, 80 }
)

-- Crimson Crow
skin("crimson_crow", "sapphire", "Sapphire Crow", "A dark coat lined with bright blue.", "RECOLOR", { -140, 1, 1.15 })
skin(
	"crimson_crow",
	"phantom",
	"Phantom Crow",
	"A slate coat lined with violet. Ghostly purple glow, violet finishing hits.",
	"EDITION",
	{ -80, 1.1, 1.3 },
	{ 150, 80, 255 },
	{ 205, 170, 255 }
)
skin(
	"crimson_crow",
	"lantern",
	"Lantern Crow",
	"A plum coat lined with gold. Warm lantern glow, golden finishing hits.",
	"EDITION",
	{ 42, 1.2, 1.3 },
	{ 255, 165, 50 },
	{ 255, 220, 110 }
)

-- Limitless Frost
skin(
	"limitless_frost",
	"deep_sea",
	"Deep Sea Frost",
	"Pale aqua hair and an ocean-blue uniform.",
	"RECOLOR",
	{ -60, 1.3, 1.1 }
)
skin(
	"limitless_frost",
	"aurora",
	"Aurora Frost",
	"Mint hair and a forest-green uniform. Green glow, icy finishing hits.",
	"EDITION",
	{ -120, 1.4, 1.2 },
	{ 90, 240, 150 },
	{ 180, 255, 240 }
)
skin(
	"limitless_frost",
	"cosmic",
	"Cosmic Frost",
	"Lilac hair and a bright magenta uniform. Starry pink glow, violet finishing hits.",
	"SHOWPIECE",
	{ 30, 1.4, 1.6 },
	{ 255, 90, 230 },
	{ 190, 150, 255 }
)
skin(
	"limitless_frost",
	"lantern",
	"Lantern Frost",
	"Blush hair and an amber uniform. Warm lantern glow, golden finishing hits.",
	"EDITION",
	{ 110, 1.3, 1.2 },
	{ 255, 135, 65 },
	{ 255, 210, 95 }
)

-- Shrine Tyrant
skin("shrine_tyrant", "lagoon", "Lagoon Tyrant", "A sea-green sash and olive trousers.", "RECOLOR", { 180, 1, 1.1 })
skin(
	"shrine_tyrant",
	"midnight_rite",
	"Midnight Rite",
	"A bright violet sash and slate-blue trousers. Purple glow, violet finishing hits.",
	"EDITION",
	{ -60, 1.15, 1.2 },
	{ 165, 80, 255 },
	{ 225, 170, 255 }
)
skin(
	"shrine_tyrant",
	"ash",
	"Ash Tyrant",
	"A white sash and pale gray trousers. Calm. Very calm.",
	"RECOLOR",
	{ 0, 0.1, 1.76 }
)
skin(
	"shrine_tyrant",
	"golden_rite",
	"Golden Rite",
	"A mustard-gold sash and dark plum trousers. Golden glow, pale gold finishing hits.",
	"EDITION",
	{ 60, 1, 1.25 },
	{ 255, 195, 70 },
	{ 255, 240, 175 }
)

-- Tidebreaker
skin(
	"tidebreaker",
	"lagoon",
	"Lagoon Breaker",
	"A teal vest, sandy shorts and a blue ribbon on the hat.",
	"RECOLOR",
	{ 180, 0.95, 1.05 }
)
skin(
	"tidebreaker",
	"sunset",
	"Sunset Breaker",
	"A purple vest, sea-green shorts and a pink ribbon on the hat. Pink glow, coral finishing hits.",
	"EDITION",
	{ -60, 1, 1.15 },
	{ 255, 85, 130 },
	{ 255, 175, 140 }
)
skin(
	"tidebreaker",
	"sherbet",
	"Sherbet Breaker",
	"A mint hat and vest and candy-pink shorts. Best served cold.",
	"RECOLOR",
	{ 120, 0.45, 1.65 }
)
skin(
	"tidebreaker",
	"sunflower",
	"Sunflower Breaker",
	"A bright yellow hat and sash, an amber vest and indigo shorts. Sunny glow, yellow finishing hits.",
	"EDITION",
	{ 30, 1, 1.1 },
	{ 255, 215, 60 },
	{ 255, 245, 160 }
)

-- Jade Empress
skin("jade_empress", "evergreen", "Evergreen Empress", "A deep green dress.", "RECOLOR", { 150, 0.9, 1.05 })
skin(
	"jade_empress",
	"starlit",
	"Starlit Empress",
	"A royal blue dress with bronze embroidery, a cool blue glow and icy finishing hits.",
	"EDITION",
	{ -120, 1, 1.2 },
	{ 80, 130, 255 },
	{ 190, 220, 255 }
)
skin(
	"jade_empress",
	"snowdrop",
	"Snowdrop Empress",
	"A white dress with fine dark stitching.",
	"RECOLOR",
	{ 0, 0.1, 1.76 }
)
skin(
	"jade_empress",
	"amber",
	"Amber Empress",
	"A deep golden dress with green vines. Amber glow, honey-colored finishing hits.",
	"EDITION",
	{ 60, 1, 1.2 },
	{ 255, 180, 55 },
	{ 255, 230, 150 }
)

-- Black Wolf: the colors carry over to his wolf form.
skin("black_wolf", "midnight", "Midnight Wolf", "Navy armor and a deep blue cape.", "RECOLOR", { 1, 1.87, 1.27 })
skin(
	"black_wolf",
	"winter",
	"Winter Wolf",
	"White armor and an ash-gray cape. Icy blue glow, pale blue finishing hits.",
	"EDITION",
	{ 31, 0.3, 1.7 },
	{ 130, 200, 255 },
	{ 215, 240, 255 }
)
skin("black_wolf", "forest", "Forest Wolf", "Leaf-green armor and a pine-green cape.", "RECOLOR", { -119, 1.87, 1.27 })
skin(
	"black_wolf",
	"ember",
	"Ember Wolf",
	"Dark brown armor and a deep red cape. Glows like hot coals, with orange finishing hits.",
	"EDITION",
	{ 121, 2.81, 0.98 },
	{ 255, 85, 40 },
	{ 255, 170, 90 }
)

-- Light Hawk: the colors carry over to his helm.
skin(
	"light_hawk",
	"crimson",
	"Crimson Hawk",
	"Blush-silver armor and a crimson cape with mint trim.",
	"RECOLOR",
	{ 130, 1.2, 0.95 }
)
skin(
	"light_hawk",
	"midnight",
	"Midnight Hawk",
	"Gunmetal armor and a deep indigo cape. Violet glow, golden finishing hits.",
	"EDITION",
	{ 20, 1.8, 0.62 },
	{ 150, 110, 255 },
	{ 255, 214, 92 }
)

-- Tide Surgeon
skin(
	"tide_surgeon",
	"crimson_tide",
	"Crimson Surgeon",
	"A dark wine-red coat with gold trim.",
	"RECOLOR",
	{ 45, 2.6, 1.9 }
)
skin(
	"tide_surgeon",
	"deep_sea",
	"Deep Sea Surgeon",
	"A deep blue coat with gold trim. Aqua glow, foam-white finishing hits.",
	"EDITION",
	{ -80, 2.6, 1.9 },
	{ 60, 225, 215 },
	{ 215, 255, 250 }
)

-- Oath Keeper
skin(
	"oath_keeper",
	"crimson_oath",
	"Crimson Oath",
	"A red-shaded coat with teal buttons.",
	"RECOLOR",
	{ 130, 3.2, 0.92 }
)
skin(
	"oath_keeper",
	"midnight_vow",
	"Midnight Vow",
	"A dark navy coat with old gold buttons. Violet glow, golden finishing hits.",
	"EDITION",
	{ 0, 2.4, 0.5 },
	{ 165, 110, 255 },
	{ 255, 214, 92 }
)

-- Midnight Regent
skin(
	"midnight_regent",
	"sapphire",
	"Sapphire Regent",
	"A deep blue suit with gold trim and a violet-lined cape.",
	"RECOLOR",
	{ -60, 1.35, 1.15 }
)
skin(
	"midnight_regent",
	"scarlet",
	"Scarlet Regent",
	"A dark red suit and a gold-lined cape. Crimson glow, golden finishing hits.",
	"EDITION",
	{ 65, 1.5, 1.2 },
	{ 255, 60, 80 },
	{ 255, 214, 92 }
)

-- Blazing Fist: the flames change with the coat.
skin(
	"blazing_fist",
	"blue_flame",
	"Blue Flame Fist",
	"A coat trimmed in blue, and fire to match.",
	"RECOLOR",
	{ 216, 1, 1.15 }
)
skin(
	"blazing_fist",
	"violet_flame",
	"Violet Flame Fist",
	"A coat trimmed in violet and burning with it. Violet glow, golden finishing hits.",
	"EDITION",
	{ 275, 0.95, 1.1 },
	{ 190, 90, 255 },
	{ 255, 214, 92 }
)

-- Venom Sage
skin(
	"venom_sage",
	"jade_scale",
	"Jade Scale Sage",
	"Robes trimmed and sashed in deep green.",
	"RECOLOR",
	{ -150, 1.3, 1.1 }
)
skin(
	"venom_sage",
	"blood_moon",
	"Blood Moon Sage",
	"Robes trimmed and sashed in dark red. Crimson glow, bone-white finishing hits.",
	"EDITION",
	{ 65, 1.6, 1.15 },
	{ 235, 50, 70 },
	{ 245, 235, 215 }
)

-- Units that were released since. Their skins wait in Upcoming.luau until then.
for _, looks in Upcoming do
	if not Units.byId[looks.unit].upcoming then
		local plain, edition = looks.recolor, looks.edition
		skin(looks.unit, plain.id, plain.name, plain.text, "RECOLOR", plain.shift)
		skin(
			looks.unit,
			edition.id,
			edition.name,
			edition.text,
			"EDITION",
			edition.shift,
			edition.glow,
			edition.finisher
		)
	end
end

-- Come with a showpiece skin.
add({
	id = "aura_emerald_tempest",
	kind = "AURA",
	name = "Emerald Tempest Aura",
	text = "A bright green glow with lightning around your unit.",
	color = { 60, 240, 120 },
	color2 = { 190, 255, 170 },
	source = "Comes with Emerald Tempest",
})
add({
	id = "frame_emerald_tempest",
	kind = "FRAME",
	name = "Emerald Tempest Frame",
	text = "A green and mint frame for your portrait, with lightning bolts.",
	color = { 40, 190, 95 },
	color2 = { 190, 255, 170 },
	source = "Comes with Emerald Tempest",
})
add({
	id = "aura_cosmic_frost",
	kind = "AURA",
	name = "Cosmic Frost Aura",
	text = "A pink and violet glow around your unit.",
	color = { 255, 90, 230 },
	color2 = { 190, 150, 255 },
	source = "Comes with Cosmic Frost",
})
add({
	id = "frame_cosmic_frost",
	kind = "FRAME",
	name = "Cosmic Frost Frame",
	text = "A pink and violet frame for your portrait, with stars.",
	color = { 200, 60, 190 },
	color2 = { 190, 150, 255 },
	source = "Comes with Cosmic Frost",
})

-- Come with a pass or a bundle.
add({
	id = "frame_midnight",
	kind = "FRAME",
	name = "Midnight Frame",
	text = "A deep blue frame for your portrait, with a moon on top.",
	color = { 50, 70, 200 },
	color2 = { 150, 190, 255 },
	source = STARTER,
})
add({
	id = "trail_midnight",
	kind = "TRAIL",
	name = "Midnight Trail",
	text = "A blue streak flows behind your unit.",
	color = { 80, 110, 255 },
	color2 = { 190, 215, 255 },
	source = STARTER,
})
add({
	id = "frame_hero",
	kind = "FRAME",
	name = "Hero Frame",
	text = "A bright red frame for your portrait, with a golden bolt on top.",
	color = { 215, 50, 50 },
	color2 = { 255, 215, 90 },
	source = HERO,
})
add({
	id = "trail_hero",
	kind = "TRAIL",
	name = "Hero Trail",
	text = "A red and gold streak flows behind your unit.",
	color = { 235, 60, 50 },
	color2 = { 255, 220, 100 },
	source = HERO,
})
add({
	id = "title_legend",
	kind = "TITLE",
	name = "Living Legend",
	text = "A royal purple nameplate under your name.",
	color = { 190, 110, 255 },
	source = LEGEND,
})
add({
	id = "frame_legend",
	kind = "FRAME",
	name = "Legend Frame",
	text = "A royal purple and gold frame for your portrait, with a crown on top.",
	color = { 125, 55, 205 },
	color2 = { 255, 220, 120 },
	source = LEGEND,
})
add({
	id = "aura_legend",
	kind = "AURA",
	name = "Legend Aura",
	text = "A purple and gold glow with lightning around your unit.",
	color = { 150, 70, 240 },
	color2 = { 255, 215, 110 },
	source = LEGEND,
})
add({
	id = "sound_fanfare",
	kind = "FINISHER_SOUND",
	name = "Fanfare Finish",
	text = "A little fanfare plays when your combo reaches 16 hits. Only you hear it.",
	sound = "finisher_fanfare",
	source = "Fanfare Finish pass",
})
add({
	id = "title_vip",
	kind = "TITLE",
	name = "VIP",
	text = "A shiny gold VIP nameplate under your name.",
	color = { 255, 205, 70 },
	source = VIP,
})
add({
	id = "frame_vip",
	kind = "FRAME",
	name = "Golden Frame",
	text = "A shiny gold frame for your portrait, with a crown on top.",
	color = { 230, 170, 40 },
	color2 = { 255, 235, 150 },
	source = VIP,
})
add({
	id = "aura_vip",
	kind = "AURA",
	name = "Golden Aura",
	text = "A soft gold glow with rising sparks around your unit.",
	color = { 255, 205, 70 },
	color2 = { 255, 245, 190 },
	source = VIP,
})
add({
	id = "pose_vip",
	kind = "VICTORY_POSE",
	name = "Golden Victory",
	text = "Your team stands in beams of gold light when you win.",
	color = { 255, 205, 70 },
	source = VIP,
})

-- Sold on their own.
add({
	id = "sound_deep_boom",
	kind = "FINISHER_SOUND",
	name = "Deep Boom Finish",
	text = "A deep boom plays when your combo reaches 16 hits. Only you hear it.",
	sound = "finisher_boom",
	source = "Shop",
})
add({
	id = "aura_firefly",
	kind = "AURA",
	name = "Firefly Aura",
	text = "A gentle yellow-green glow, with fireflies around your unit.",
	color = { 200, 240, 90 },
	color2 = { 255, 255, 190 },
	source = "Shop",
})
add({
	id = "aura_storm",
	kind = "AURA",
	name = "Storm Aura",
	text = "A blue glow with lightning around your unit.",
	color = { 90, 150, 255 },
	color2 = { 215, 235, 255 },
	source = "Shop",
})

add({
	id = "aura_blossom_rain",
	kind = "AURA",
	name = "Blossom Rain",
	text = "A soft pink glow, with petals drifting down around your unit.",
	color = { 255, 170, 200 },
	color2 = { 255, 225, 235 },
	source = "Shop",
})
add({
	id = "trail_bubbles",
	kind = "TRAIL",
	name = "Bubble Trail",
	text = "Round blue bubbles float along behind your unit.",
	color = { 110, 205, 250 },
	color2 = { 215, 245, 255 },
	source = "Shop",
})

return list
