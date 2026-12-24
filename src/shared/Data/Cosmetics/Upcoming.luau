--!strict
-- Shop skins of the upcoming units (Data/Units), so that releasing one needs no work
-- here: Shop.luau takes in a unit's skins once it is out. Shifts and texts follow the
-- colours in docs/02-visuals-and-audio/upcoming-units.md. When the art is in, look at
-- both skins and correct a text that promises something else. Until then none of this
-- reaches the game.

type Rgb = { number }
type Look = { id: string, name: string, text: string, shift: { number }, glow: Rgb?, finisher: Rgb? }

-- For each unit a plain recolor and an edition (with a glow and a finisher colour).
local LOOKS: { { unit: string, recolor: Look, edition: Look } } = {
	{
		unit = "spiky_gold_warrior",
		recolor = {
			id = "tide",
			name = "Tide Warrior",
			text = "Deep blue hair and a rust-orange jacket.",
			shift = { 180, 1, 1 },
		},
		edition = {
			id = "rose",
			name = "Rose Warrior",
			text = "Bright pink hair and a leaf-green jacket. Pink glow, rose finishing hits.",
			shift = { -80, 1, 1.05 },
			glow = { 255, 105, 180 },
			finisher = { 255, 190, 220 },
		},
	},
	{
		unit = "azure_slime_king",
		recolor = {
			id = "strawberry",
			name = "Strawberry King",
			text = "Pink hair and a cherry-red coat.",
			shift = { 130, 1, 1 },
		},
		edition = {
			id = "lime",
			name = "Lime King",
			text = "Lime-green hair and a pine-green coat. Lime glow, mint finishing hits.",
			shift = { -80, 1, 1.1 },
			glow = { 130, 240, 90 },
			finisher = { 200, 255, 190 },
		},
	},
	{
		unit = "sand_gourd_guardian",
		recolor = {
			id = "moonlit",
			name = "Moonlit Guardian",
			text = "Blue hair, a teal coat and night-blue sand.",
			shift = { -160, 1, 1 },
		},
		edition = {
			id = "dusk",
			name = "Dusk Guardian",
			text = "Violet hair and sand the colour of dusk. Purple glow, lilac finishing hits.",
			shift = { -90, 1, 1.1 },
			glow = { 175, 95, 255 },
			finisher = { 220, 180, 255 },
		},
	},
	{
		unit = "shield_only_hero",
		recolor = {
			id = "ember",
			name = "Ember Shield",
			text = "A rust-red cloak and an amber gem on the shield.",
			shift = { -120, 1, 1.05 },
		},
		edition = {
			id = "sapphire",
			name = "Sapphire Shield",
			text = "A royal blue cloak and a sapphire on the shield. Blue glow, icy finishing hits.",
			shift = { 90, 1.1, 1.1 },
			glow = { 75, 120, 255 },
			finisher = { 180, 215, 255 },
		},
	},
	{
		unit = "drowsy_elf_mage",
		recolor = {
			id = "sky",
			name = "Sky Elf",
			text = "Sky-blue trim and pink ribbons.",
			shift = { 150, 1, 1 },
		},
		edition = {
			id = "meadow",
			name = "Meadow Elf",
			text = "Pink trim and grass-green ribbons. Green glow, blossom finishing hits.",
			shift = { -90, 1.2, 1 },
			glow = { 120, 235, 120 },
			finisher = { 255, 190, 225 },
		},
	},
	{
		unit = "bargain_day_hero",
		recolor = {
			id = "bluelight",
			name = "Blue Light Special",
			text = "A blue tracksuit and teal oven mitts.",
			shift = { 180, 1, 1 },
		},
		edition = {
			id = "final_sale",
			name = "Final Sale",
			text = "A purple tracksuit and blue oven mitts. Violet glow, golden finishing hits.",
			shift = { -110, 1, 1 },
			glow = { 200, 90, 255 },
			finisher = { 255, 215, 90 },
		},
	},
	{
		unit = "butterfly_physician",
		recolor = {
			id = "monarch",
			name = "Monarch Physician",
			text = "Orange wings with a purple lining.",
			shift = { 120, 1, 1.05 },
		},
		edition = {
			id = "lagoon",
			name = "Lagoon Physician",
			text = "Teal wings with a golden lining. Teal glow, sunny finishing hits.",
			shift = { -100, 1.1, 1.1 },
			glow = { 70, 225, 215 },
			finisher = { 255, 235, 130 },
		},
	},
	{
		unit = "copy_eye_sensei",
		recolor = {
			id = "wine",
			name = "Wine Sensei",
			text = "A wine-red vest, and a teal book.",
			shift = { 140, 1, 1 },
		},
		edition = {
			id = "forest",
			name = "Forest Sensei",
			text = "A forest-green vest, and a violet book. Green glow, mint finishing hits.",
			shift = { -100, 1.1, 1.05 },
			glow = { 90, 220, 110 },
			finisher = { 190, 255, 205 },
		},
	},
	{
		unit = "one_boom_wizard",
		recolor = {
			id = "lagoon",
			name = "Lagoon Wizard",
			text = "A teal dress and blue hair.",
			shift = { -160, 1, 1.05 },
		},
		edition = {
			id = "midnight",
			name = "Midnight Wizard",
			text = "A purple dress and pink hair. Violet glow, pink finishing hits.",
			shift = { -70, 1.1, 1.05 },
			glow = { 170, 80, 255 },
			finisher = { 255, 160, 225 },
		},
	},
	{
		unit = "gentle_tin_giant",
		recolor = {
			id = "copper",
			name = "Copper Giant",
			text = "Warm copper armor and blue eyes.",
			shift = { 160, 3, 1 },
		},
		edition = {
			id = "golden",
			name = "Golden Giant",
			text = "Shiny gold armor and deep blue eyes. Golden glow, warm finishing hits.",
			shift = { -170, 4, 1.15 },
			glow = { 255, 205, 80 },
			finisher = { 255, 235, 170 },
		},
	},
	{
		unit = "bamboo_muzzle_demon",
		recolor = {
			id = "snowy",
			name = "Snowy Bamboo",
			text = "A sky-blue jacket and indigo hair tips.",
			shift = { -140, 1, 1.1 },
		},
		edition = {
			id = "spring",
			name = "Spring Bamboo",
			text = "A leaf-green jacket and a blue bamboo stick. Green glow, lime finishing hits.",
			shift = { 120, 1, 1.05 },
			glow = { 110, 230, 100 },
			finisher = { 215, 255, 150 },
		},
	},
	{
		unit = "hairpin_healer",
		recolor = {
			id = "ocean",
			name = "Ocean Hairpins",
			text = "Blue hair and golden hairpins.",
			shift = { -170, 1, 1 },
		},
		edition = {
			id = "twilight",
			name = "Twilight Hairpins",
			text = "Violet hair and green hairpins. Violet glow, mint finishing hits.",
			shift = { -100, 1.1, 1.1 },
			glow = { 165, 100, 255 },
			finisher = { 180, 255, 210 },
		},
	},
}

return table.freeze(LOOKS)
