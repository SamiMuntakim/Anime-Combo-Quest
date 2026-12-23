# Midnight Railway (Chapter 4)

> **Status:** Built · **Story:** [story-bible.md](../01-gameplay/story-bible.md) · **Tricks:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **How it was built:** [world4.md](../build-log/world4.md)

## Place
An old steam train that crosses snowy mountains at night: dining car, sleeper, roof, engine. Lamplight, frost flowers on the windows, a big moon. Night creatures ride along, and so do hunters who came to catch them and fell asleep.

The train has no last stop, because its last page was cut out. It goes round for ever, and Madam Midnight sings the passengers to sleep so that nobody notices. The reason is kind, the way is wrong. The player brings the dawn.

## Feel in battle
Sleep, and who should be woken. Sleeping enemies are best left alone; sleeping heroes need a Cleanse, a hit, or the dawn.

## Crew
Ids are `railway_<key>`. Looks are borrowed and recoloured ([Battle/Worlds/MidnightRailway.luau](../../src/client/Battle/Worlds/MidnightRailway.luau)).

| Key | Name | Element | Trick | Answer | Borrows |
|---|---|---|---|---|---|
| `passenger` | Dozy, Sleepy Passenger | Wind | Attack Up 20% for 2 turns when a friend falls | Weaken them evenly, finish them together | Kip, blue |
| `waiter` | Crumpet, Dining Car Waiter | Light | Heals 10%; once, gets a fallen friend up at 35% HP | First | Doc Brine, teal |
| `hunter` | Snooze, Sleeping Hunter | Wind | Asleep for 3 turns or until hit; hits very hard when awake | Last | Vale, blue coat |
| `frost` | Rime, Window Froster | Water | 40% chance to Freeze | Early, or Cleanse | Mistral, pale |
| `trunk` | Portly, Luggage Guard | Water | Takes a third of the damage aimed at friends | First, or Stun, Freeze or Sleep | Dredge, teal |
| `lamp` | Flint, Lamp Carrier | Fire | Burns the back row | Early | Penny, blonde |
| `bat` | Nibs, Night Nibbler | Dark | Every bite heals 12% of max HP | Burn or Poison stops all healing | Nettle, plum |
| `lullaby` | Hushabel, Lullaby Singer | Light | 50% chance of Sleep | First | Inka, pink |
| `stoker` | **Soot**, boss at 5 | Fire | Heats up every turn | See below | Old Cleaver, ash grey |
| `conductor` | **Madam Midnight**, boss at 10 | Dark | One carriage per phase, each with its own Skill | See below | Captain Rosa, night blue |

Two tricks were seen in chapters 1 and 2: Burn, and healing a friend. Soot and Snooze are written as "he", Madam Midnight as "she", the others without a pronoun.

## Stages
| # | Name | Enemies | Teaches | Battlefield |
|---|---|---|---|---|
| 1 | All Aboard | Dozy ×4 | Friends get grumpy when one falls | |
| 2 | The Dining Car | Dozy, Crumpet, Dozy, Crumpet | Beat the helper first. The breather in the story | |
| 3 | Let Them Sleep | Nibs, Snooze ×2 | Leave sleepers alone | |
| 4 | Frost Flowers | Portly, Rime ×2 | Freeze, and a bodyguard in front | |
| 5 | **Soot** | Soot, Flint, Dozy | Cool the boiler | |
| 6 | Midnight Snack | Nibs, Flint, Nibs | Burn or Poison against healing | |
| 7 | The Quiet Car | Snooze, Hushabel, Snooze ×2 | The weird one: three sleepers. Single hits, no moves on everyone | Long Tunnel: every 3rd round one on each side falls asleep for a turn |
| 8 | On the Roof | Portly, Nibs, Rime, Flint | Tough units belong in the back too | Low Bridges: every 2nd round 6% of max HP to both back rows |
| 9 | The Darkest Hour | Nibs, Hushabel, Snooze, Crumpet | Hold on until the morning | Dawn Is Near |
| 10 | **Madam Midnight** | Portly, Madam Midnight, Hushabel, Nibs | Everything | Dawn Is Near |

**Dawn Is Near** (`railway_dawn`): enemies have 10% more ATK. As round 5 starts, they get Attack Down 30% for good, and the player's team loses up to 3 debuffs each, Sleep included.

## Bosses
**Soot** feeds the engine. Each of his turns gives him Attack Up 20% and 5% more Shield. A chain with 2 chases on him, or Freeze, takes both away. At 50% HP ("Full Steam") his Skill hits and burns everyone. Plan: always finish a chain on him, or beat him before he boils.

**Madam Midnight** walks through her train.

| Carriage | From | Skill |
|---|---|---|
| Dining car | Start | Dinner Is Served: Shield and Defense Up for her crew |
| Sleeper | 60% HP; cleans herself and gets a Shield | Lights Out, Everyone: hits all, 40% chance of Sleep for a turn |
| Engine | 30% HP (`holds`); Shield for her crew | The Last Whistle: a heavy blow with splash and Knockback |

Her Attack Marks somebody, and her Chase follows Portly's Knockdown and Knockback. Plan: clear the trunk so nothing launches you, and keep the big burst for the engine, after dawn.

## Scenes
| When | What happens |
|---|---|
| Intro | Judge Vesper's ticket from chapter 3 has no destination |
| 1, before | Nobody ever asks a passenger for the next stop |
| 3, after | A hunter wakes up next to a very old sandwich |
| 5, before and after | Soot dares not let the fire go out. The last page was cut out with scissors |
| 7, after | Hushabel learned the song from Madam Midnight, who cried |
| 10, before and after | She lets them sleep so they won't be afraid. Morning comes, they want pancakes |

**Hook to chapter 5:** the only suitcase left belongs to a pupil of the Cursebound Academy. The name on its tag is crossed out.

## When real sprites come
Draw all ten and take their lines out of `standIns`. What the borrowed art gets wrong:
- Dozy should carry a pillow (now a club) and wear pyjamas.
- Crumpet needs a coffee pot, Portly a trunk instead of a diving helmet and shield, Flint a lamp on a pole instead of a pistol.
- Snooze should sleep on his feet: an own IDLE for Sleep would sell the trick.
- Nibs should be a small night creature with fluffy ears; the hood shows a skull now.
- Soot needs a coal shovel instead of an axe, Madam Midnight a conductor's cap, a lantern and a ticket punch.
- Soot's two Skills and Madam Midnight's three share one animation each.
