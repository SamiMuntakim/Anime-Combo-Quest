--!strict
-- What Crease wrote about everybody: one page for each enemy, by id, in Crease's own
-- voice. `text` is there from the first meeting. `secret` opens after beating them a
-- few times (Data/Codex, `needs`). Only jokes and stories here: moves, numbers and how
-- to win are read from the enemy itself (client Screens/Codex/Explain), so they can't go
-- stale. Who is "he", "she" or neither is in docs/01-gameplay/story-bible.md.

export type Page = { text: string, secret: string }

local function page(text: string, secret: string): Page
	return { text = text, secret = secret }
end

local pages: { [string]: Page } = {
	-- 1 Redwake Harbor
	redwake_deckhand = page(
		"New in the crew. Still says sorry before every punch.",
		"Kip practices the pirate laugh at night. It sounds like a hiccup."
	),
	redwake_corsair = page(
		"Waited all night on the pier for a good duel. Forgot to bring a snack.",
		"Vale bows to everyone before a fight. Even to seagulls."
	),
	redwake_viper = page(
		"She smells like poison. Nettle says it's perfume. It is not perfume.",
		"Her green water started as soup. She won't say who was asked to taste it."
	),
	redwake_marksman = page(
		"Penny can hit a coin from the far end of the harbor.",
		"Penny has hit so many coins that the crew can't pay for lunch anymore."
	),
	redwake_tempest = page(
		"Brings bad weather everywhere. Yes, indoors too.",
		"Mistral does the crew's laundry. One storm, and it's all dry. Somewhere in town."
	),
	redwake_surgeon = page(
		"Patches everybody up. Even the people who just beat the crew.",
		"Doc Brine says to drink more water. I'm paper, Doctor. Please stop."
	),
	redwake_brute = page(
		"Punches with a whole barrel. The barrel didn't agree to this.",
		"Thump names every barrel. The one in this drawing is called Susan."
	),
	redwake_guard = page(
		"A very big diving helmet with somebody very calm inside.",
		"A small fish lives in the helmet. Dredge asks the fish before every fight."
	),
	redwake_headsman = page(
		"One swing. That's all Cinder ever needs. Well, it was.",
		"Cinder practices the second swing now. And yawns after it, every time."
	),
	redwake_captain = page(
		"The captain of the harbor. She lost her sea and got very loud about it.",
		"Rosa sings when she thinks nobody hears. Everybody hears. Nobody tells her."
	),

	-- 2 Duskveil Village
	duskveil_trainee = page(
		"Guards the gate and asks for papers. I AM papers. It got confusing.",
		"Pip wears the mask backwards half of the time. The other half is worse."
	),
	duskveil_smoke = page(
		"Now you see Haze. Now you don't. Now I'm coughing.",
		"The smoke used to be scary. Then Haze burned some toast in it once."
	),
	duskveil_twin = page(
		"One of them is real, the rest are folded. I think we may be cousins.",
		"Echo loses count, too. Once a paper one went home for dinner instead."
	),
	duskveil_sealer = page(
		"One drop of that ink and you can't say your best words anymore.",
		"Inka writes long poems. They are very quiet poems."
	),
	duskveil_medic = page(
		"She cleans up everything you do to her friends. Very neatly.",
		"Salve once put a bandage on my wing. I kept it. Don't tell anyone."
	),
	duskveil_thorn = page(
		"Careful with the roses. Bramble gives everything back.",
		"Umbra planted those roses. Bramble waters them and pretends not to."
	),
	duskveil_boulder = page(
		"He stands in the gate. He is bigger than the gate.",
		"Boulder can't fit through his own front door. He sleeps in the garden."
	),
	duskveil_cleaver = page(
		"An old teacher with a sword as wide as he is.",
		"I thought it was half of a pair of scissors. I still check, now and then."
	),
	duskveil_umbra = page(
		"He locked his door one night, and a whole village went quiet.",
		"Dinner is at six. If he forgets, Old Cleaver shouts it over the roofs."
	),

	-- 3 Palebell Court
	palebell_spirit = page(
		"Number forty-three in the queue. The number on the board says four.",
		"The number came up at last. Forty-Three took another ticket. For the company."
	),
	palebell_stamper = page(
		"Stamps everything that moves. I moved. Now I'm RECEIVED.",
		"Tamp stamped the lunch menu once. The court had soup for nine years."
	),
	palebell_inspector = page(
		"Checks every stamp. And then checks whoever was stamped.",
		"Rook's own desk has a stamp on it. It says TOO TIDY."
	),
	palebell_officer = page(
		"Walks the evening round with a sword that has a name.",
		"The sword is for opening letters. There are a lot of letters."
	),
	palebell_ringer = page(
		"Every bell in the court listens to Toll. So does my headache.",
		"Toll wears earplugs. That explains the shouting."
	),
	palebell_porter = page(
		"Looks after a thousand drawers and hides behind the biggest one.",
		"One drawer is full of single socks. Hutch is still looking for the feet."
	),
	palebell_archivist = page(
		"Never throws anything away. Not even friends you already beat.",
		"Folio found my file. It says: Bird, small, wrinkled. How rude!"
	),
	palebell_lamplighter = page(
		"Turns the lights down so softly that heroes start to snore.",
		"Glim sleeps with the light on. Don't laugh. So do I."
	),
	palebell_clerk = page(
		"A giant behind a tiny desk, and a stamp as big as a door.",
		"Under the paper there is a window. Moth looks out of it on Fridays now."
	),
	palebell_judge = page(
		"Never shouts. Never smiles. Once almost did, about a bird. Me!",
		"Vesper reads every small print twice. The very smallest said: be kind."
	),

	-- 4 Midnight Railway
	railway_passenger = page(
		"Brought a pillow on the night train and knows how to use it.",
		"Dozy slept past the last stop. There isn't one, so that's fine."
	),
	railway_waiter = page(
		"Serves warm soup at any hour, also in the middle of a fight.",
		"Crumpet has never spilled a drop. Not even when the train was upside down."
	),
	railway_hunter = page(
		"Fights best when he is asleep? No. Fights best when somebody wakes him.",
		"Snooze has set forty alarm clocks. He hits them all without looking."
	),
	railway_frost = page(
		"Paints ice flowers on the windows. And on heroes.",
		"Rime breathes on the glass and draws a tiny crane. It's me! It melted."
	),
	railway_trunk = page(
		"Carries all the luggage at once and stands in front of it, too.",
		"The heaviest suitcase is Portly's own. It's full of handkerchiefs."
	),
	railway_lamp = page(
		"Lights the way with a lamp that drips. Fire. It drips fire.",
		"Flint is afraid of the dark. That's why the lamp is so big."
	),
	railway_bat = page(
		"Small, fluffy and always hungry. Leave no fingers lying about.",
		"Nibs tried a corner of my wing and said I need salt."
	),
	railway_lullaby = page(
		"Sings one song. Nobody knows how it ends. Everybody is asleep by then.",
		"Hushabel doesn't know the ending either."
	),
	railway_stoker = page(
		"Feeds the engine day and night. He gets hotter, too. Literally.",
		"Soot takes one bath a year. The river was a different color that day."
	),
	railway_conductor = page(
		"She runs the train. I had no ticket. She gave me the look.",
		"Madam Midnight punches little stars into tickets of people she likes."
	),

	-- 5 Cursebound Academy
	cursebound_pupil = page(
		"Fell asleep in every class. Yawns so well that you fall asleep, too.",
		"Nodd once got top marks for sleeping. It was a very strange exam."
	),
	cursebound_smudge = page(
		"Somebody crossed out a word so hard that it got up and walked away.",
		"Smudge was a nice word once. I think it was 'marmalade'."
	),
	cursebound_locker = page(
		"Lives in a locker and says nobody is home. In a loud voice.",
		"The locker is very cozy inside. There's a curtain and a tiny lamp."
	),
	cursebound_note = page(
		"Passes notes in class. This one says: HIT THAT ONE NEXT.",
		"One of the notes said: do you want to be friends? Yes [ ] No [ ]. I ticked yes."
	),
	cursebound_copycat = page(
		"Does everything you do. Does everything you do.",
		"Carbon copied my homework. I don't go to school. It was still wrong."
	),
	cursebound_vending = page(
		"A machine with a stuck snack and strong feelings about it.",
		"It fell out at last, after all that shaking. Clunk shared it with the class."
	),
	cursebound_janitor = page(
		"Cleans up at night. Also cleans up friends, good as new.",
		"Mop signs every floor in the corner, very small, like a painter."
	),
	cursebound_coach = page(
		"Ten push-ups! For everyone! For the furniture, too!",
		"Coach Huff gets out of breath on the stairs and takes the elevator. Shh."
	),
	cursebound_prefect = page(
		"Knows ninety-nine school rules by heart. Number 99 is new.",
		"Rule 100 is in Nix's own notebook. It says: have some fun on Sundays."
	),
	cursebound_headmaster = page(
		"Crossed out everybody's name to keep it safe. It was not a good plan.",
		"Blot knows all the names again and says one every morning. Mine was on Monday."
	),

	-- 6 The Last Rampart
	rampart_scout = page(
		"Swings around the wall on a rope, faster than I can fly.",
		"Swoop has never used the stairs. Swoop didn't know there were stairs."
	),
	rampart_gunner = page(
		"Little cannoneer, big cannon, enormous bang.",
		"Fuse says 'whoops' after every shot. Even after the good ones."
	),
	rampart_drummer = page(
		"His drum makes the whole wall shake. And hit harder.",
		"Tumtum's lullaby is also a drum solo. His family moved two towers away."
	),
	rampart_cook = page(
		"His soup smells so good that beaten people get up for it.",
		"The secret spice is a second carrot. He made me promise not to tell. Oops."
	),
	rampart_brick = page(
		"A piece of the wall that went for a walk. Still thinks like a wall.",
		"Wally misses his spot. There's a hole there, just his size."
	),
	rampart_kettle = page(
		"Runs the steam bath. One warm puff, and you're snoring.",
		"I can't go in. Steam makes me floppy. Puff put a little stool outside for me."
	),
	rampart_stomper = page(
		"The smallest giant there is. Still a giant. Sorry about your foot!",
		"Tiny carries a ladder. He's hoping somebody will climb up and talk to him."
	),
	rampart_peeper = page(
		"She looks over the wall to see what's going on. You are what's going on.",
		"Peeka can see a light with a cape from up there. She waves. It waves back."
	),
	rampart_breaker = page(
		"He knocks. He's very polite. The door is flat now.",
		"All he wanted was to come in and say hello. They built him a bigger door."
	),
	rampart_commander = page(
		"Not one step back, he says. I took nine steps back, just to be safe.",
		"Holdfast lost his soup bowl. It's a long story. A giant and a noodle master are in it."
	),

	-- 7 Capeline City
	capeline_tagalong = page(
		"Not the hero yet. Stands in front of every hero, just in case.",
		"He has a cape at home. He wears it when he brushes his teeth."
	),
	capeline_zip = page(
		"Saves the day in one minute, or your next rescue is free.",
		"Zip was late once. Nobody in the city will believe you."
	),
	capeline_doover = page(
		"Everything gets a second try with her. Even beaten friends.",
		"She has done this very fight three times already. Don't ask her who won."
	),
	capeline_pinpoint = page(
		"The power to point at things. It's better than it sounds. A bit.",
		"Pinpoint always finds the lost remote control. That's a real hero."
	),
	capeline_coach = page(
		"Doesn't fight at all. Just shouts GO TEAM until the team goes.",
		"Coach Pep clapped for me when I landed. It was a crash. Still nice."
	),
	capeline_boing = page(
		"Half hero, half trampoline. You go up. That's it. That's the power.",
		"Boing sleeps on a normal mattress. 'You don't take work home.'"
	),
	capeline_kettle = page(
		"Shakes your hand and it whistles. Steam comes out of his ears.",
		"The other heroes make their tea on him. He pretends to mind."
	),
	capeline_wallflower = page(
		"There's somebody in this picture. I promise. Look at the shoes.",
		"Wallflower is in every class photo. Nobody ever noticed. Now you will."
	),
	capeline_headline = page(
		"Whatever she prints comes true. So please be nice in the interview.",
		"She keeps one old page on her wall: LOCAL GIRL LEARNS TO READ."
	),
	capeline_first = page(
		"The best hero of all, with the best smile of all. All day. Every day.",
		"Number One can sit down now. It took a whole team to find a chair."
	),

	-- 8 Cloudpeak Tournament
	cloudpeak_charger = page(
		"Has been getting ready for one big shout since Tuesday.",
		"Hum once charged for a whole weekend. The shout was 'Good morning'."
	),
	cloudpeak_pusher = page(
		"One belly, one ring, one way out. Mind the edge!",
		"Bump says sorry on the way down. You can hear it getting quieter."
	),
	cloudpeak_ping = page(
		"One half of the Tag-Team Twins. The loud half.",
		"Ping is older. By one second. It comes up at every birthday."
	),
	cloudpeak_pong = page(
		"One half of the Tag-Team Twins. The other loud half.",
		"Pong lets Ping win at cards. Every time. Ping doesn't know that."
	),
	cloudpeak_granny = page(
		"Won this tournament before your grandpa was born. Brought a spoon.",
		"The story never ends the same way. Once there was a bear in it. Once she was the bear."
	),
	cloudpeak_mascot = page(
		"All foam, no worries. Hugs cost nothing.",
		"Nobody knows who is inside. I looked. It's more foam."
	),
	cloudpeak_caller = page(
		"Talks through the whole fight. WHAT A FIGHT! Yes, we know, Lou.",
		"Lou commentates breakfast at home. 'AND THE EGG IS DOWN!'"
	),
	cloudpeak_flick = page(
		"The hair will turn gold any second now. Any second. Wait for it.",
		"It worked once, in the bathroom. There were no witnesses."
	),
	cloudpeak_comet = page(
		"First a very long speech. Then the punch. Then a speech about the punch.",
		"The speech has nine pages. Page six is about eyebrows."
	),
	cloudpeak_master = page(
		"The greatest master of all is having lunch. Please don't bump the table.",
		"Zenith's bowl says HOLDFAST on the bottom. Borrowed, he says. Hm."
	),

	-- 9 Eclipse Keep
	eclipse_squire = page(
		"Very small armor, very big sigh.",
		"Gloam laughed once, by accident. Everybody clapped. That was too much."
	),
	eclipse_bones = page(
		"It's cold in the keep when the wind goes right through you.",
		"He puts himself back together from memory. One foot is on the wrong side."
	),
	eclipse_armor = page(
		"I knocked. It went CLANG. Nobody's in there.",
		"Clank keeps finding spare plates. We don't know whose plates they are."
	),
	eclipse_crow = page(
		"Keeps a hundred crows. They like shiny things. Like your best buffs.",
		"The crows gave Mope a present: my shiny button. I'd like it back."
	),
	eclipse_archer = page(
		"Shoots candles instead of arrows. Romantic, until it's your sleeve.",
		"Smolder keeps the shortest candles for birthdays. It's nobody's birthday. Yet."
	),
	eclipse_knight = page(
		"He's not sulking! He just wants to stand in this corner. Alone. Loudly.",
		"I sat down beside him for an hour. He said it was 'fine'. That's a lot."
	),
	eclipse_candle = page(
		"One little match against a whole lot of dark.",
		"Taper has saved one match for the day the sun comes back."
	),
	eclipse_minstrel = page(
		"Knows four hundred songs. All of them are slow.",
		"Song 401 is a happy one. It's about soup. Dirge hides it."
	),
	eclipse_rust = page(
		"He has guarded this door for so long that he squeaks more than it does.",
		"The door was never locked. Nobody had the heart to tell him."
	),
	eclipse_king = page(
		"The last king in a story that stopped in the middle of a sentence.",
		"He has a black crayon in his pocket. Kings can draw suns, too."
	),

	-- 10 The Blank Page
	blank_sketch = page(
		"Only pencil lines. Doesn't know what it's going to be yet. Me neither.",
		"I drew a smile on one of them. It kept it."
	),
	blank_eraser = page(
		"Pink, soft, and it rubs things out. I stayed behind you for this one.",
		"It leaves crumbs. If you look closely, they are tiny, tiny words."
	),
	blank_border = page(
		"The line around a picture, tired of being only a line.",
		"It once left a gap by accident. That's how I got in."
	),
	blank_bubble = page(
		"A speech bubble with no words in it. So quiet that you nod off.",
		"I whispered a word into it. It's still in there, floating around."
	),
	blank_ruler = page(
		"Everything has to be straight. My tail is not straight. I heard about it.",
		"It measured me: one bird and a half. It was very proud of the half."
	),
	blank_extra = page(
		"He's in the background of every page. Look back. He really is.",
		"His name is Bob. He was so happy when somebody asked."
	),
	blank_tracer = page(
		"Draws over what was there before. Also over friends you just beat.",
		"Tracy traced me, too. For a moment there were two of us. We both screamed."
	),
	blank_blot = page(
		"Somebody spilled the ink, and the ink has opinions.",
		"It wants to be a sea when it grows up. I said I'd wave from far away."
	),
	blank_redpen = page(
		"Strikes through everything. Spelled my name write. I mean right.",
		"It gave this book a mark. Three out of ten. It added: 'Go on, please.'"
	),
	blank_editor = page(
		"The one who drew all this, and then wanted it tidy again.",
		"They asked if I needed ironing. I said no. We both laughed. That was new."
	),

	-- Raids
	raid_basalt = page(
		"A mountain that stood up, had a look around and didn't sit down again.",
		"Goats live on his back. He moves slowly so that nobody falls off."
	),
	raid_wildroot = page(
		"A whole forest in a dress. Please keep off the grass.",
		"She knows every tree by its first name. They are all called Greg."
	),
	raid_redmoon = page(
		"Very calm until the moon comes up. Bring an umbrella. And run.",
		"He sets the moon for five more minutes. It never listens."
	),
	raid_brrr = page(
		"An iceberg with a cold. When he sneezes, it's winter.",
		"His scarf is as long as a street. He knitted it himself. It's still going."
	),
	raid_fairshare = page(
		"One hit each! No pushing! He brought his own whistle.",
		"He showed himself the red card once. He argued, but he left."
	),
	raid_lullaby = page(
		"The star of a show that never ends. There's an encore. There's always an encore.",
		"She is asleep by nine. That's why the show starts at eight fifty-five."
	),
	raid_lullaby_echo = page(
		"Sings the second voice and stands in front of the first one.",
		"Harmony knows all the songs better than the star. That's our little secret."
	),
	raid_boomerang = page(
		"Throw anything at the Baron. It comes back. So does the Baron.",
		"The Baron can't throw away the trash. It's a real problem at home."
	),
}

return table.freeze(pages)
