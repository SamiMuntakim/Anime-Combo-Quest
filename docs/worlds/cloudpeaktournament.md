# Cloudpeak Tournament (Chapter 8)

> **Status:** Built · **Story:** [story-bible.md](../01-gameplay/story-bible.md) · **Tricks:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **How it was built:** [world8.md](../build-log/world8.md)

## Place
A fighting ring on a mountain top above the clouds, at golden hour. A giant gong, islands with small houses in the air, food stalls, a commentator's desk with a very large horn, friends at the edge of the ring. The Editor hosts the tournament: only the winner's world stays.

## Feel in battle
Power that is announced first. Fighters charge up where everybody can see it, then let go. The answers are always the same four: Stun or chain them out of it, put up Shields, or win before it comes. Bump's pushes and the wind are the "ring out".

## Crew
Ids are `cloudpeak_<key>`. Looks are borrowed ([Battle/Worlds/CloudpeakTournament.luau](../../src/client/Battle/Worlds/CloudpeakTournament.luau)).

| Key | Name | Element | Trick | Answer | Borrows |
|---|---|---|---|---|---|
| `charger` | Hum, Very Long Charger | Wind | Weak Attack; on every 3rd turn a shout that hits everyone | Win before round 3; Stun delays it | Thump, green vest |
| `pusher` | Bump, Ring Pusher | Water | Pushes the weakest hero, +60% damage under 40% HP | Keep everybody over 40% | Boulder, blue |
| `ping`, `pong` | Ping and Pong, Tag-Team Twins | Fire, Water | Each gets the other up once, at 40% HP | Beat both close together | Kip, red and blue |
| `granny` | Granny Plum, Retired Champion | Dark | Every 2nd turn, puts someone to sleep; her spoon also hits the neighbours | Be quick, Cleanse | Inka, grey |
| `mascot` | Fluffo, Tournament Mascot | Light | No move takes more than a tenth of its HP | Chains, many small hits | Dredge, red and gold |
| `caller` | Lou, Loud Commentator | Wind | Can't be hurt while a fighter stands; Attack Up for all of them | Last | Mistral, purple |
| `flick` | Flick, Nearly Golden | Fire | At half HP: heals 15% and gets a stronger Attack | Take the second half in one go | Echo, crimson |
| `comet` | **Comet**, boss at 5 | Fire | Speech, then a huge punch | See below | Lord Umbra, red and gold |
| `master` | **Master Zenith**, boss at 10 | Light | Silly warm-up, then a blast; three sizes | See below | Doc Brine, white and orange |

## Stages

| # | Name | Enemies | Teaches |
|---|---|---|---|
| 1 | Round One: Hum | Bump, Hum, Bump | Count to three |
| 2 | Mind The Edge | Bump, Flick, Bump | Battlefield **Ring's Edge**: every 2nd round the weakest on each side loses 6% |
| 3 | Ping And Pong | Ping, Pong | Spread damage, finish together |
| 4 | Granny Plum | Granny Plum, alone | One old lady against four heroes, and she isn't easy |
| 5 | **Comet** | Comet, Bump | Break a charge with a chase |
| 6 | Snack Break | Fluffo, Hum | The breather. **Snack Break**: everyone heals 6% every 2nd round |
| 7 | Don't Hit The Host | Flick, Lou, Flick | The weird one: an enemy who can't be hit yet |
| 8 | Family Day | Ping, Granny Plum, Pong | Stages 3 and 4 at once |
| 9 | Semi-Final | Fluffo, Hum, Flick, Hum | **Golden Gong**: everyone may chase twice a round |
| 10 | **Master Zenith** | Zenith, alone | The same gong, for the chain that spoils his blast |

### How both bosses charge
They repeat three turns: warm-up (Skill, Attack Up 60% on themselves), blast (Ult), Attack. The blast is weak without the warm-up, and the Attack Up lasts only until the next turn. A Stun in between uses that turn up, so the blast comes later and small. Dispel works too; Silence stops the blast itself.

**Comet:** any chain that ends on him Stuns him. From half HP there are no more speeches: he hits everyone instead, and his punch stays small. His Chase follows Bump's pushes.

**Master Zenith:** needs a chain of 2.

| From | Warm-up | Blast on everyone |
|---|---|---|
| start | Slurps Some Noodles | Noodle Beam, 0.6 × ATK |
| 55% | Stretches One Toe | Big Toe Beam, 0.75, Defense Down |
| 27%, HP stops at the line | Wobbly Chicken Dance | The Actually Big One, 0.95 |

**Plan:** he acts once a round. Keep the best chain for right after the warm-up, and a Shield for when it doesn't land.

## Scenes

| Where | What happens |
|---|---|
| Intro | Crease's umbrella in the wind. The Editor welcomes everybody and explains the prize. Everyone is fighting for their home |
| 1, before | Hum asks for three more turns |
| 4, after | Granny Plum hands out cookies. All her grandchildren live in her world |
| 5, before and after | Comet can't stop talking, loses, and asks for one thing. A friend in the front row |
| 7, before and after | Lou. The Editor corrects the sign. The host only ever looks at the clouds, with an old pencil stub |
| 9, before | Rosa, Umbra, Number One and Comet in the stands. None of them wants the prize |
| 10, before | Zenith asks "old friend" whether the soup is quiet enough |
| 10, after | "All of them stay." The Editor's hand shakes. Zenith: the Editor used to come here to draw. Crease's oldest fold itches at the word "draw". Next: Eclipse Keep, under a black sun |

## When real sprites come
1. **Master Zenith** first: tiny, bowl and chopsticks, three warm-ups and a real beam. The borrowed sheet has one clip for everything and only a healing effect, which is hidden for his attacks, so his blasts are drawn by a beam template that grows from Ult to Ult.
2. **Comet**: bare fists. The borrowed art has a sword.
3. **Hum**: a charging pose that grows, and the shout. **Flick**: hair that really goes up (the phase changes only the moves). **Lou**: a horn. **Fluffo**: a padded suit.
