--!strict
-- The odd little things that happen between fights in The Margins. The server rolls
-- which one comes and how it ends; every option says beforehand what it may do, with
-- honest odds. How to add one: docs/01-gameplay/margins.md.

-- What a result does, in order:
--   HEAL / HURT      `share` of max HP, everyone. HURT leaves everybody at least a bit.
--   WEAKEST          heals the hero with the least HP by `share`
--   BOON             a random boon of this rarity (or the next one down) that suits the team
--   OFFER            pick one of three of this rarity or better
--   GROW             `count` random boons get better
--   DROP             loses a random boon. Its rarity is what SWAP goes by
--   SWAP             gives up a random boon for one a rarity better
--   STAIN            a stain; `id` for a certain one
--   CLEAN            takes the stains off, all of them
--   PAGES            `count` more pages, within what the week still pays
--   MARK             remembers `id` for a later event of the same run
--   FIGHT            a fight right now, as hard as an elite; it pays an offer from INK up
export type Do = {
	op: "HEAL"
		| "HURT"
		| "WEAKEST"
		| "BOON"
		| "OFFER"
		| "GROW"
		| "DROP"
		| "SWAP"
		| "STAIN"
		| "CLEAN"
		| "PAGES"
		| "MARK"
		| "FIGHT",
	share: number?,
	rarity: ("PENCIL" | "INK" | "GOLD")?,
	count: number?,
	id: string?,
}
export type Result = {
	odds: number?, -- share of the time; the results of an option add up to 1
	text: string, -- how it goes
	acts: { Do },
}
export type Option = {
	text: string, -- on the button
	note: string, -- what it may do, in plain words
	needs: { boons: number?, stain: boolean? }?, -- else it is shown, but can't be picked
	results: { Result },
}
export type EventDef = {
	id: string,
	name: string,
	who: string, -- a mob, for the picture
	text: string,
	options: { Option },
	after: string?, -- only if this was remembered (MARK) earlier in the run
	stained: boolean?, -- only with a stain on the team
}

local function one(text: string, ...: Do): { Result }
	return { { text = text, acts = { ... } } }
end

local list: { EventDef } = {
	{
		id = "sandwich",
		name = "Half a Sandwich",
		who = "blank_extra",
		text = 'Bob sits on the page number, unwrapping a sandwich. "Nobody ever asks if I want to share," says Bob.',
		options = {
			{
				text = "Share it",
				note = "The team heals 20%.",
				results = one("It's cheese and pencil shavings. Weirdly good.", { op = "HEAL", share = 0.2 }),
			},
			{
				text = "Let Bob eat",
				note = "Bob will remember.",
				results = one(
					"Bob is so happy that he hums. You feel that this will matter.",
					{ op = "MARK", id = "bob" }
				),
			},
		},
	},
	{
		id = "bob_returns",
		name = "Bob Again",
		who = "blank_extra",
		after = "bob",
		text = '"You! You let me eat my sandwich!" Bob waves with something shiny. "I found this behind a speech bubble."',
		options = {
			{
				text = "Thank you, Bob!",
				note = "A golden boon to pick.",
				results = one("Best background character ever.", { op = "OFFER", rarity = "GOLD" }),
			},
			{
				text = "Keep it, Bob",
				note = "The team heals fully. Bob cries a little.",
				results = one("Bob hugs everybody. Twice.", { op = "HEAL", share = 1 }),
			},
		},
	},
	{
		id = "wet_ink",
		name = "Wet Ink",
		who = "blank_blot",
		text = "A puddle of ink bubbles on the path. Something is glowing at the bottom. Of course it is.",
		options = {
			{
				text = "Reach in",
				note = "An ink boon, but it leaves a stain.",
				results = one(
					"Got it! Your sleeve will never be the same.",
					{ op = "BOON", rarity = "INK" },
					{ op = "STAIN" }
				),
			},
			{
				text = "Fish with a pencil",
				note = "Half the time an ink boon. Half the time you fall in: lose 12% HP.",
				results = {
					{
						odds = 0.5,
						text = "A bite! You pull it out in style.",
						acts = { { op = "BOON", rarity = "INK" } },
					},
					{
						odds = 0.5,
						text = "Splash. The pencil floats. You don't.",
						acts = { { op = "HURT", share = 0.12 } },
					},
				},
			},
			{ text = "Walk around it", note = "Nothing happens.", results = one("Dry feet are nice, too.") },
		},
	},
	{
		id = "copy_shop",
		name = "The Copy Shop",
		who = "blank_tracer",
		text = 'Tracy holds a thin sheet over your boons. "I can trace over one. It comes out darker. Better? Probably!"',
		options = {
			{
				text = "Trace one",
				note = "One of your boons gets better.",
				needs = { boons = 1 },
				results = one("The line is thicker now. It looks proud.", { op = "GROW", count = 1 }),
			},
			{
				text = "Trace two, quickly",
				note = "Two boons get better, but the team loses 15% HP carrying the table.",
				needs = { boons = 2 },
				results = one("Heavy table. Great lines.", { op = "HURT", share = 0.15 }, { op = "GROW", count = 2 }),
			},
			{
				text = "No, thanks",
				note = "Tracy traces your hand instead. Heal 6%.",
				results = one("It tickles.", { op = "HEAL", share = 0.06 }),
			},
		},
	},
	{
		id = "eraser_deal",
		name = "A Clean Deal",
		who = "blank_eraser",
		text = '"Too much stuff in your picture," says Scrub. "Let me rub something out. I\'ll draw you a better one."',
		options = {
			{
				text = "Deal",
				note = "Trades a random boon for one that is a step rarer.",
				needs = { boons = 1 },
				results = one("Rub, rub, rub. Ooh, what's this?", { op = "SWAP" }),
			},
			{
				text = "Rub out the stains",
				note = "All your stains are gone.",
				needs = { stain = true },
				results = one("Spotless! Scrub looks very pleased.", { op = "CLEAN" }),
			},
			{ text = "Hands off", note = "Nothing happens.", results = one("Scrub shrugs and rubs out a cloud.") },
		},
	},
	{
		id = "napping_giant",
		name = "Shh!",
		who = "duskveil_boulder",
		text = "Boulder is asleep on the path. His snoring turns the pages. A boon is stuck under his elbow.",
		options = {
			{
				text = "Pull it out slowly",
				note = "60%: an ink boon. 40%: he wakes up, and you have to fight.",
				results = {
					{ odds = 0.6, text = "Slowly... slowly... yes!", acts = { { op = "BOON", rarity = "INK" } } },
					{ odds = 0.4, text = '"WHO IS TICKLING?" Oh no.', acts = { { op = "FIGHT" } } },
				},
			},
			{
				text = "Nap beside him",
				note = "The team heals 15%.",
				results = one("He makes a very good pillow.", { op = "HEAL", share = 0.15 }),
			},
		},
	},
	{
		id = "lost_kite",
		name = "Up a Tree",
		who = "duskveil_trainee",
		text = "Pip's paper star is stuck in a drawn tree. The tree has only two dimensions, which makes climbing hard.",
		options = {
			{
				text = "Climb up",
				note = "Lose 10% HP, get a boon to pick.",
				results = one(
					"You fall off the edge of the tree. With the star!",
					{ op = "HURT", share = 0.1 },
					{ op = "OFFER", rarity = "PENCIL" }
				),
			},
			{
				text = "Shake the page",
				note = "Half the time the star falls down, and a random boon too.",
				results = {
					{ odds = 0.5, text = "It rains stars. Pip cheers!", acts = { { op = "BOON", rarity = "PENCIL" } } },
					{ odds = 0.5, text = "Only a leaf. Pip says it's a nice leaf.", acts = {} },
				},
			},
		},
	},
	{
		id = "coffee_ring",
		name = "The Coffee Ring",
		who = "redwake_brute",
		text = "Somebody put a mug on this page once. The brown ring still smells wonderful. Thump is already licking it.",
		options = {
			{
				text = "Have a taste",
				note = "A random boon gets better, but you're jittery: lose 8% HP.",
				needs = { boons = 1 },
				results = one("WOW. You can hear colors.", { op = "HURT", share = 0.08 }, { op = "GROW", count = 1 }),
			},
			{
				text = "Rest inside the ring",
				note = "The team heals 14%.",
				results = one("Warm. Round. Cozy.", { op = "HEAL", share = 0.14 }),
			},
		},
	},
	{
		id = "two_doors",
		name = "Two Doors",
		who = "blank_border",
		text = 'Gutter drew two doors. "One is good, one is bad," it says. "I forgot which. I\'m a border, not a door person."',
		options = {
			{
				text = "The left door",
				note = "Half and half: a golden boon, or a stain.",
				results = {
					{ odds = 0.5, text = "Light! Music! Gold!", acts = { { op = "BOON", rarity = "GOLD" } } },
					{ odds = 0.5, text = "It's a broom closet. A messy one.", acts = { { op = "STAIN" } } },
				},
			},
			{
				text = "The right door",
				note = "Half and half: full HP, or 15% less.",
				results = {
					{ odds = 0.5, text = "A bed for everyone!", acts = { { op = "HEAL", share = 1 } } },
					{ odds = 0.5, text = "Stairs. Going down. Quickly.", acts = { { op = "HURT", share = 0.15 } } },
				},
			},
			{ text = "Climb over the wall", note = "Nothing happens.", results = one("Gutter looks impressed.") },
		},
	},
	{
		id = "umbrella",
		name = "Paper Rain",
		who = "redwake_tempest",
		text = "It's raining, and everybody here is made of paper. Mistral has no umbrella. You have one, a tiny one.",
		options = {
			{
				text = "Lend it to her",
				note = "The team gets wet: lose 8% HP. She won't forget it.",
				results = one(
					'"I\'ll bring it back! Probably!"',
					{ op = "HURT", share = 0.08 },
					{ op = "MARK", id = "umbrella" }
				),
			},
			{
				text = "Stay under it together",
				note = "The team heals 8%.",
				results = one("A whole team, one tiny umbrella. Very cozy.", { op = "HEAL", share = 0.08 }),
			},
		},
	},
	{
		id = "umbrella_back",
		name = "The Umbrella Comes Back",
		who = "redwake_tempest",
		after = "umbrella",
		text = '"I said probably, and here I am!" Mistral returns the umbrella. There is a storm folded up inside it.',
		options = {
			{
				text = "Open it",
				note = "An ink boon to pick, and another boon gets better.",
				results = one(
					"WHOOSH. Best umbrella ever.",
					{ op = "GROW", count = 1 },
					{ op = "OFFER", rarity = "INK" }
				),
			},
		},
	},
	{
		id = "bake_sale",
		name = "Bake Sale",
		who = "redwake_surgeon",
		text = "Doc Brine is selling cookies for a good cause. The cause is more cookies.",
		options = {
			{
				text = "Trade a boon",
				note = "Gives up a random boon. The team heals fully.",
				needs = { boons = 2 },
				results = one("Worth it. Chocolate chip!", { op = "DROP" }, { op = "HEAL", share = 1 }),
			},
			{
				text = "Try a free crumb",
				note = "Your weakest hero heals 25%.",
				results = one("One crumb. The big kind.", { op = "WEAKEST", share = 0.25 }),
			},
		},
	},
	{
		id = "wrong_number",
		name = "Speech Bubble",
		who = "blank_bubble",
		text = "Hush floats up, empty as always, and points at you. It wants you to fill it in. What do you write?",
		options = {
			{
				text = '"CHAAARGE!"',
				note = "Fight an elite team right now, for a rarer boon.",
				results = one("Hush reads it out loud. Everybody heard that.", { op = "FIGHT" }),
			},
			{
				text = '"Shhh."',
				note = "The team heals 12%.",
				results = one("Finally, some quiet.", { op = "HEAL", share = 0.12 }),
			},
			{
				text = '"What?"',
				note = "Lose 6% HP. A random pencil boon falls out.",
				results = one(
					"Plop. Right on your heads.",
					{ op = "HURT", share = 0.06 },
					{ op = "BOON", rarity = "PENCIL" }
				),
			},
		},
	},
	{
		id = "measuring",
		name = "Measured Up",
		who = "blank_ruler",
		text = 'Angle measures your team from head to toe. "Too short. Too wide. Too loud. I can fix two of these."',
		options = {
			{
				text = "Fix us",
				note = "A random pencil boon.",
				results = one("You are now 1 centimeter better.", { op = "BOON", rarity = "PENCIL" }),
			},
			{
				text = "Measure the ruler",
				note = "Half the time Angle is flattered: an ink boon. Half the time: lose 10% HP.",
				results = {
					{
						odds = 0.5,
						text = '"Thirty exactly! You noticed!"',
						acts = { { op = "BOON", rarity = "INK" } },
					},
					{ odds = 0.5, text = '"Thirty-ONE?" Whack.', acts = { { op = "HURT", share = 0.1 } } },
				},
			},
		},
	},
	{
		id = "half_drawn",
		name = "Half a Doodle",
		who = "blank_sketch",
		text = '"They stopped drawing me in the middle!" Doodle has one arm and a lot of opinions. "Can you finish me?"',
		options = {
			{
				text = "Draw the arm",
				note = "Costs 10% HP. Doodle will come back to help.",
				results = one(
					"It's a bit long. Doodle loves it.",
					{ op = "HURT", share = 0.1 },
					{ op = "MARK", id = "doodle" }
				),
			},
			{
				text = "Draw a cape",
				note = "A random pencil boon.",
				results = one("Doodle swooshes off and drops something.", { op = "BOON", rarity = "PENCIL" }),
			},
			{
				text = "Draw a mustache",
				note = "Very funny. Doodle fights you, with friends.",
				results = one("Doodle does not think it's funny.", { op = "FIGHT" }),
			},
		},
	},
	{
		id = "doodle_returns",
		name = "The Long Arm of Doodle",
		who = "blank_sketch",
		after = "doodle",
		text = '"Guess what this arm can reach!" Doodle stretches to the top shelf of the page and shakes it.',
		options = {
			{
				text = "The top shelf, please",
				note = "Two random ink boons.",
				results = one(
					"One for you, and one for you!",
					{ op = "BOON", rarity = "INK" },
					{ op = "BOON", rarity = "INK" }
				),
			},
			{
				text = "Just a high five",
				note = "Three boons get better.",
				needs = { boons = 1 },
				results = one("SMACK. You feel it in all your boons.", { op = "GROW", count = 3 }),
			},
		},
	},
	{
		id = "ghost_queue",
		name = "Please Take a Number",
		who = "palebell_spirit",
		text = 'Forty-Three is standing in line for nothing in particular. "It moves faster if you believe in it."',
		options = {
			{
				text = "Wait politely",
				note = "The team heals 10%, and a page is stamped for you.",
				results = one(
					"Your turn! You get a stamp. Nice stamp.",
					{ op = "HEAL", share = 0.1 },
					{ op = "PAGES", count = 1 }
				),
			},
			{
				text = "Cut in line",
				note = "A random ink boon, and a stain on your honor.",
				results = one(
					"Gasps from behind. Nobody speaks to you.",
					{ op = "BOON", rarity = "INK" },
					{ op = "STAIN" }
				),
			},
		},
	},
	{
		id = "paper_plane",
		name = "Boarding Now",
		who = "redwake_corsair",
		text = 'Vale folded a paper plane big enough for four. "Safe? It\'s a fold. Folds are never safe. Hop on!"',
		options = {
			{
				text = "Hop on",
				note = "70%: a boon to pick. 30%: it lands on its nose. Lose 18% HP.",
				results = {
					{
						odds = 0.7,
						text = "What a view! And what's that down there?",
						acts = { { op = "OFFER", rarity = "INK" } },
					},
					{
						odds = 0.3,
						text = '"The nose is the strongest part!" It isn\'t.',
						acts = { { op = "HURT", share = 0.18 } },
					},
				},
			},
			{
				text = "Unfold it",
				note = "It's a treasure map! A page more for the week.",
				results = one("Vale is a bit upset. You are a bit rich.", { op = "PAGES", count = 1 }),
			},
		},
	},
	{
		id = "stain_doctor",
		name = "Spot Remover",
		who = "duskveil_medic",
		stained = true,
		text = '"That stain looks nasty," says Salve and opens a bottle that smells of lemons. "Hold still."',
		options = {
			{
				text = "Hold still",
				note = "All stains are gone, and the team heals 8%.",
				results = one("Fresh as a new page!", { op = "CLEAN" }, { op = "HEAL", share = 0.08 }),
			},
			{
				text = "Keep it, it's art",
				note = "A random ink boon. The stain stays.",
				results = one("Salve sighs. The stain winks.", { op = "BOON", rarity = "INK" }),
			},
		},
	},
	{
		id = "old_comic",
		name = "Page One",
		who = "duskveil_sealer",
		text = "Inka found an old comic. On the cover there is a team that looks a lot like yours, only cooler.",
		options = {
			{
				text = "Study their moves",
				note = "A boon to pick.",
				results = one("So THAT is how you chase in a cape.", { op = "OFFER", rarity = "PENCIL" }),
			},
			{
				text = "Skip to the last page",
				note = "Half and half: two boons get better, or you spoil it: a stain.",
				needs = { boons = 1 },
				results = {
					{ odds = 0.5, text = "They win! And you know how!", acts = { { op = "GROW", count = 2 } } },
					{ odds = 0.5, text = "It was all a dream? Boo!", acts = { { op = "STAIN" } } },
				},
			},
		},
	},
	{
		id = "tug_of_war",
		name = "Tug of War",
		who = "redwake_guard",
		text = 'Dredge holds one end of a red thread. The other end leads under the page. "Pull with me!"',
		options = {
			{
				text = "Pull!",
				note = "65%: an ink boon to pick. 35%: whatever is on the other end pulls back. Fight!",
				results = {
					{
						odds = 0.65,
						text = "Out comes a whole knot of goodies.",
						acts = { { op = "OFFER", rarity = "INK" } },
					},
					{ odds = 0.35, text = 'The other end says: "HEY!"', acts = { { op = "FIGHT" } } },
				},
			},
			{
				text = "Let go",
				note = "Dredge falls over and laughs. Heal 10%.",
				results = one("Laughing is healthy.", { op = "HEAL", share = 0.1 }),
			},
		},
	},
	{
		id = "mirror_page",
		name = "Shiny Page",
		who = "duskveil_twin",
		text = "This page is so smooth that you can see yourself in it. Your reflection waves first. That's odd.",
		options = {
			{
				text = "Wave back",
				note = "Trades a random boon for one that is a step rarer, and heals 8%.",
				needs = { boons = 1 },
				results = one(
					"The reflection has better stuff. Now you do.",
					{ op = "SWAP" },
					{ op = "HEAL", share = 0.08 }
				),
			},
			{
				text = "Make a silly face",
				note = "Your weakest hero laughs and heals 35%.",
				results = one("The reflection's face was sillier.", { op = "WEAKEST", share = 0.35 }),
			},
		},
	},
	{
		id = "heavy_box",
		name = "Do Not Open",
		who = "palebell_porter",
		text = 'Hutch puts down a box that says DO NOT OPEN. "I only carry them," says Hutch, and looks away on purpose.',
		options = {
			{
				text = "Open it",
				note = "A golden boon. Something heavy comes with it: a stain.",
				results = one("It's beautiful! It's also very, very heavy.", { op = "BOON", rarity = "GOLD" }, {
					op = "STAIN",
					id = "stain_heavy",
				}),
			},
			{
				text = "Help carry it",
				note = "Lose 6% HP. A page more for the week, and a boon gets better.",
				results = one(
					'"You\'re strong!" You are now.',
					{ op = "HURT", share = 0.06 },
					{ op = "PAGES", count = 1 },
					{ op = "GROW", count = 1 }
				),
			},
		},
	},
	{
		id = "quiet_bench",
		name = "A Quiet Bench",
		who = "duskveil_smoke",
		text = "A bench, drawn by somebody who really liked benches. Haze moves over to make room.",
		options = {
			{
				text = "Sit down",
				note = "The team heals 18%.",
				results = one("Nobody says anything. It's perfect.", { op = "HEAL", share = 0.18 }),
			},
			{
				text = "Practice in front of it",
				note = "A random boon gets better.",
				needs = { boons = 1 },
				results = one("Haze gives you a slow thumbs up.", { op = "GROW", count = 1 }),
			},
		},
	},
}

local byId: { [string]: EventDef } = {}
local order: { string } = {}
for _, def in list do
	assert(not byId[def.id], `two events are called {def.id}`)
	byId[def.id] = def
	table.insert(order, def.id)
end

return table.freeze({ byId = table.freeze(byId), order = table.freeze(order) })
