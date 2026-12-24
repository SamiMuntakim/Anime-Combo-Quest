--!strict
-- "The story so far" of each world, for its page in the Codex: three parts, in chapter
-- order. `arrive` opens with the chapter, `middle` with the win against the boss of
-- stage 5, `ending` with stage 10. They tell what the scenes in Data/Story told, so
-- change them together; the facts are in docs/01-gameplay/story-bible.md.

export type Tale = { arrive: string, middle: string, ending: string }

local tales: { Tale } = {
	{ -- Redwake Harbor
		arrive = "I crashed right into you, beak first. Every world hangs on one great Chain, and somebody is cutting it. The pirates have the first Link!",
		middle = "Cinder needed a second swing for the first time ever. The stars went out over the captain's sea. That's no weather. That's a broken Link.",
		ending = "Rosa wasn't mean. She was scared. Her sea just stopped, like a torn page. We joined her Link up, and there were waves again.",
	},
	{ -- Duskveil Village
		arrive = "A village where everybody wears a mask. I heard a snip in the dark. Did you hear a snip?",
		middle = "Old Cleaver was told to let nobody in. A neat white letter came, he says, and Umbra locked his door that night.",
		ending = "Umbra opened his door again, and it's so loud now! He gave us the letter. No name on it, only a stamp: Palebell Court.",
	},
	{ -- Palebell Court
		arrive = "A court in the clouds that files everything that ends. The clouds are in alphabetical order. I checked.",
		middle = "Clerk Moth had files that say whole worlds have ended. Rosa's, too! But Rosa shouted at us only on Tuesday.",
		ending = "Vesper read the small print: unless somebody objects. We objected! We got the Link, and a ticket for a midnight train. It goes nowhere.",
	},
	{ -- Midnight Railway
		arrive = "The night train is late, the night is long, and there is no last stop on the map.",
		middle = "Soot shovels coal so that the train never has to arrive. Nobody on board knows where it's going.",
		ending = "Dawn! The train's last page was cut out. With scissors. We found a suitcase, and the name on its tag is crossed out.",
	},
	{ -- Cursebound Academy
		arrive = "A school full of curses, and every curse is somebody's crossed-out name. Please don't press button E4.",
		middle = "Prefect Nix made a new rule: no winning. We broke it. Nix says the curses were people in a story once.",
		ending = "The Editor spoke to us. So polite! They corrected my grammar. They want one clean blank page. Blot gave all the names back.",
	},
	{ -- The Last Rampart
		arrive = "A wall as high as the clouds. Behind it there are giants. Behind the giants there is supposed to be nothing.",
		middle = "Doorstep only wanted to come in. Nobody had ever asked the giants what they want.",
		ending = "The gate opened, and there was only white. Snip. Holdfast's Link turned to dust. I don't want to write more today.",
	},
	{ -- Capeline City
		arrive = "Peeka saw a light with a cape, so here we are. Everybody in this city is a hero. Even the donut man has a license.",
		middle = "Headline prints what comes true. We asked her to print something nice for a change.",
		ending = "All our friends answered over the chain! We made the lost Link again, by hand and by wing. And Number One finally sat down.",
	},
	{ -- Cloudpeak Tournament
		arrive = "The Editor invited us to a tournament. The world of the winner may stay. That's a terrible prize. We're going anyway.",
		middle = "Comet talks a lot, but listen: everybody here fights for a home. Comet has a whole street. We said nobody loses a street.",
		ending = "We won, and we said: all of them stay. The Editor's hand was shaking. Zenith says we should ask why the drawing stopped.",
	},
	{ -- Eclipse Keep
		arrive = "Half a sun, a lot of knights and nobody who knows how the story goes on. I itch. Why do I itch?",
		middle = "Sir Rust guarded a door for so long that he forgot what's behind it. It's books! A whole library!",
		ending = "The Editor drew us all, and I was their letter once. I read it, and flew away for a while. You gave the King a next page without me.",
	},
	{ -- The Blank Page
		arrive = "I wasn't here for this part, so your friends wrote it down: a white door, a white page, and all of you went in.",
		middle = "Red Pen crossed everything out. You drew it again. Umbra came. Vesper objected. Then more and more people came.",
		ending = "I asked in every world, and the answer is yes. They picked up the old pencil. We're holding the corners of page eleven.",
	},
}

return table.freeze(tales)
