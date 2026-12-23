--!strict
-- How Capeline City looks in battle: borrowed art for its enemies, where their moves
-- play, and what its stages teach.

local Look = require("./Look")

local function borrow(sheet: string, hue: number, saturation: number, value: number): Look.Borrowed
	return { sheet = sheet, hue = hue, saturation = saturation, value = value }
end

return {
	standIns = {
		capeline_tagalong = borrow("redwake_guard", 175, 1.1, 1.25),
		capeline_zip = borrow("redwake_corsair", 0, 1.6, 1.6),
		capeline_doover = borrow("redwake_tempest", 170, 1.3, 1.6),
		capeline_pinpoint = borrow("redwake_marksman", 200, 0.9, 1.3),
		capeline_coach = borrow("redwake_surgeon", 220, 1.2, 1),
		capeline_boing = borrow("duskveil_twin", -150, 1.1, 1.3),
		capeline_kettle = borrow("redwake_brute", 22, 1.3, 1.4),
		capeline_wallflower = borrow("duskveil_smoke", 0, 0.6, 1.8),
		capeline_headline = borrow("redwake_captain", 285, 0.6, 1.25),
		capeline_first = borrow("duskveil_umbra", -55, 1.3, 2),
	},
	-- What isn't here is staged like the moves of the art's owner.
	staging = {
		capeline_coach_attack = {
			effects = { renew = { at = "AFFECTED", by = "ATTACK_UP" } },
		},
		-- The captain's art would raise a Shield here, so the page prints itself instead.
		capeline_headline_skill = { template = "AOE_DOMAIN_BURST" },
		capeline_headline_skill2 = { template = "AOE_DOMAIN_BURST" },
		capeline_headline_skill3 = { template = "AOE_DOMAIN_BURST" },
		capeline_first_skill = { dim = 0.35 },
		capeline_first_skill2 = { dim = 0.35 },
	},
	styles = {
		capeline_headline = { main = { 255, 110, 170 }, dark = { 90, 20, 60 } },
		capeline_first = { main = { 255, 215, 80 }, dark = { 40, 90, 200 } },
	},
	tips = {
		["s7-01"] = "Tagalong takes hits for his friends. Beat him first!",
		["s7-02"] = "Do-Over gets one friend back up. Beat her first!",
		["s7-03"] = "Pinpoint Marks you, then Zip hits hard. Split them up!",
		["s7-04"] = "The crowd cheers in rounds 2, 4 and 6. Save big moves for then!",
		["s7-05"] = "Boing throws you up and Headline hits you there. Beat Boing first!",
		["s7-06"] = "Kettle gets stronger when friends fall. Beat him first!",
		["s7-07"] = "A wet cape stops Skills and Ults for a turn. Use yours before!",
		["s7-08"] = "You can't hurt Wallflower yet. Beat the others first.",
		["s7-09"] = "Do-Over, Coach Pep, Tagalong, Kettle: who goes first?",
		["s7-10"] = "Shield up when the crowd cheers. Hit back when the smile slips!",
	},
} :: Look.Look
