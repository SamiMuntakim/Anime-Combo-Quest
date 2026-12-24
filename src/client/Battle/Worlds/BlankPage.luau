--!strict
-- How The Blank Page looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

return {
	-- What isn't finished yet, the frames and the Editor are only pencil and ink. The
	-- things from the pencil case have one strong colour each.
	standIns = {
		blank_sketch = { sheet = "redwake_deckhand", hue = 0, saturation = 0, value = 1.3, keepSkin = false },
		blank_eraser = { sheet = "duskveil_boulder", hue = 70, saturation = 0.8, value = 1.3 }, -- pink, white fists
		blank_border = { sheet = "redwake_guard", hue = 0, saturation = 0, value = 0.85, keepSkin = false },
		blank_bubble = { sheet = "redwake_tempest", hue = 25, saturation = 0.5, value = 1.7 },
		blank_ruler = { sheet = "duskveil_thorn", hue = -70, saturation = 0.9, value = 1.4 }, -- see-through green
		blank_extra = { sheet = "duskveil_trainee", hue = 190, saturation = 0.5, value = 1.45 }, -- background beige
		blank_tracer = { sheet = "redwake_surgeon", hue = 195, saturation = 0.8, value = 1.05 },
		blank_blot = { sheet = "duskveil_smoke", hue = 5, saturation = 2, value = 0.95 }, -- blue-black ink
		blank_redpen = { sheet = "duskveil_umbra", hue = 82, saturation = 2, value = 1.6 }, -- all red ink
		blank_editor = { sheet = "redwake_captain", hue = 0, saturation = 0, value = 1.05, keepSkin = false },
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		blank_redpen_skill = { dashIn = true, distance = 90, dim = 0.35 },
		-- Every draft of the Editor has its own way to draw. First a wave over the page...
		blank_editor_skill = { template = "AOE_DOMAIN_BURST" },
		-- ...then three strokes through one name...
		blank_editor_skill2 = { template = "SWORD_SLASHES" },
		-- ...then something steps over the wall...
		blank_editor_skill3 = { template = "GROUND_QUAKE" },
		-- ...and last a beam, under a black sun.
		blank_editor_skill4 = { template = "BEAM_WAVE_FINISHER", power = 1.6 },
	},
	styles = {
		blank_redpen = { main = { 255, 70, 70 }, dark = { 120, 10, 24 } },
		blank_editor = { main = { 235, 235, 245 }, dark = { 18, 16, 24 } },
	},
	tips = {
		["s10-01"] = "Sketches are weak until they get inked. Win before round 3 is over!",
		["s10-02"] = "Scrub wipes your Shields and boosts away. Beat Scrub first!",
		["s10-03"] = "Bob can't be hurt while a friend stands. Leave him for last.",
		["s10-04"] = "Chains stop after 2 chases here. Sleepers wake up when hit.",
		["s10-05"] = "Red Pen's friends are easier to chain. Finish them first!",
		["s10-06"] = "Tracy gets a fallen friend back up once. Beat Tracy first!",
		["s10-07"] = "Even rounds bump the back row. Put someone tough there!",
		["s10-08"] = "Ink waves hit both front rows. Heal up in the odd rounds.",
		["s10-09"] = "Everyone chases twice. Launch an enemy whenever you can!",
		["s10-10"] = "Beat Gutter first, and keep an Ult for the Final Draft!",
	},
} :: Look.Look
