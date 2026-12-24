# The Last Rampart (chapter 6)

> **Parent:** [story-bible.md](../01-gameplay/story-bible.md) · **Build log:** [world6.md](../build-log/world6.md) · **Tools used:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md)

A town of red roofs inside an enormous wall, with ropes, cannons and a gate barred from the inside. Giants look over the top. They are big, clumsy and sorry. They don't want to hurt anyone; they want to come in, because the land outside is turning white.

**In battle:** few and big. Three stages have one giant alone, drawn 2.3 times as large as everyone else.

## Crew

| Id | Name | Element | Trick | Answer |
|---|---|---|---|---|
| `rampart_scout` | Swoop, Rope Scout | WIND | Can't be launched into the air. Attacks the back row | Knockdown, Knockback |
| `rampart_gunner` | Fuse, Cannoneer | FIRE | Cannonball also hits the target's neighbours | Little HP: beat him early |
| `rampart_drummer` | Tumtum, Wall Drummer | FIRE | Every 2nd turn his team gets +15% Attack | Focus or stun him |
| `rampart_cook` | Grandpa Ladle, Wall Cook | LIGHT | Soup is a Shield. Once, a fallen friend gets back up with 35% HP | Beat him first |
| `rampart_brick` | Wally, Piece of the Wall | DARK | Takes 30% of the damage aimed at friends | Hit Wally, or everyone at once |
| `rampart_kettle` | Puff, Steam Keeper | WATER | Steam: 50% Sleep | Any hit wakes you; Cleanse |
| `rampart_stomper` | Tiny, Smallest Giant | WIND | One hit takes at most 10% of his HP | Many hits: chains |
| `rampart_peeper` | Peeka, Giant Who Peeks | LIGHT | Marks whoever ends a chain of 2 on her and hits the marked one 50% harder | Let a tough unit finish |
| `rampart_breaker` | **Doorstep**, Elite Giant Visitor | WATER | See below | |
| `rampart_commander` | **Commander Holdfast**, Elite Gatekeeper | LIGHT | See below | |

The giants are immune to Poison. It takes a share of max HP, so it alone would beat them.

## Bosses
- **Doorstep (6-5).** A chain of 2 chases makes his knees wobble: he loses his next turn. After that he is immune to it for a turn, as always. One hit takes at most 8% of his HP. At 60% ("Is Nobody Home?") he shields himself, and his Skill becomes KNOCK KNOCK KNOCK against everybody. At 30% ("Oh! It's A Pull Door!") he hits harder but has less Defense. *Plan:* time the chain for just before his turn, keep the team healthy for the knocking, then rush him.
- **Commander Holdfast (6-10).** Takes 30% of his friends' damage. Shields everybody with his Skill and at 60% HP. At 30% ("Nobody Leaves!") he stops shielding and swings. The first deadly blow leaves him at 1 HP with a Shield. *Plan:* stop the drum, beat the cook before anybody else falls, and keep one chain for his second wind.

## Stages

| # | Name | Enemies | Teaches |
|---|---|---|---|
| 1 | Under The Wall | 3 Swoop | Not every launch works on everyone |
| 2 | Cannon Street | Fuse, Tumtum, Fuse | Stop the drum |
| 3 | Tiny | Tiny alone | Damage cap: chain |
| 4 | Soup O'Clock | Fuse (60% HP), Wally (80%), Ladle (190%) | Protector and second life |
| 5 | Doorstep | Boss alone | Chains cost him turns |
| 6 | Steam Bath | Puff, Ladle, Puff | Breather. Field: everyone heals 5% every 2nd round |
| 7 | Peeka | Peeka alone | Who finishes a chain matters |
| 8 | Just A Wall | 4 Wally | The odd one. Field: everyone chases twice a round |
| 9 | Giant Crossing | Swoop, Puff, Tumtum, Swoop | Field: every 2nd round a foot takes 6% from both front rows |
| 10 | Commander Holdfast | Fuse, Holdfast, Tumtum, Ladle | All of it |

## Scenes
- **Intro, 1:** the Editor said there is nothing beyond the wall. Crease thinks that's silly. The guards let nobody out.
- **3:** Tiny stood on a bakery by accident, and says it is getting empty outside.
- **5:** Swoop has the giant on a rope, or the other way round. Doorstep only knocked. His hills and lake "went white".
- **6:** Ladle feeds everybody and sends a bowl of soup along for Holdfast. (In 6-10 he gives the soup back to the team and asks for the bowl; chapter 10 picks it up.)
- **7:** Peeka sees everything, but doesn't like to look out.
- **10:** The low point. Behind the gate is only white paper. Holdfast knew, and shut it so that nobody would lose heart. A snip, and Holdfast's Link turns to dust: the only one ever lost. He gives them his soup. Crease says nothing. Peeka looks out after all, for Crease, and sees a light with a cape.

## When real sprites come
Take the mob's line out of `standIns` in [LastRampart.luau](../../src/client/Battle/Worlds/LastRampart.luau).

| Mob | Wears now | Should become |
|---|---|---|
| Swoop | Penny, green | A scout with a cloak and two rope hooks |
| Fuse | Masked trainee, sand and yellow | A sooty gunner with a ramrod |
| Tumtum | Boulder, red and gold | A broad drummer with a barrel drum |
| Ladle | Doc Brine, blue trim | An old cook with apron and ladle |
| Wally | Dredge, grey, skin too | A man made of bricks, or very good at pretending |
| Puff | Mistral, sea green | A steam keeper with a kettle on her back |
| Tiny | Lord Redmoon, pink and steel | A round young giant without horns or axe |
| Peeka | Lady Wildroot, violet | The red-haired giant girl of the backdrop |
| Doorstep | King Basalt, light blue | A shy giant with a hat in his hands |
| Holdfast | Old Cleaver, blue | A straight-backed commander with a bar from the gate |

Giants need a `bodyHeight` over 180 to get a giant's place on the stage, and have to stay alone: behind one in slot 1 nobody can be seen, in slot 2 its HP bar leaves the screen, in slot 3 PAUSE covers it.
