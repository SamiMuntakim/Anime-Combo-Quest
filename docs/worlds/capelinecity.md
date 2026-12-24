# Capeline City (Chapter 7)

> **Status:** Built · **Story:** [story-bible.md](../01-gameplay/story-bible.md) · **Tricks:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **How it was built:** [world7.md](../build-log/world7.md)

## Place
A modern city at noon where every second person has a hero license. Hero rankings hang on the walls, capes dry over the street, the hero school stands on its hill and a pink donut truck feeds everybody. It is the first chapter in full daylight, right after the white emptiness behind the Last Rampart.

Hope is the beat. Number One, the top hero, tried to save everybody alone and is close to breaking. The player shows that nobody has to.

## Feel in battle
Everyone here has a small, odd power that is only good next to somebody else's. Every stage asks the same question: **whom do you beat first?**

## Crew
Ids are `capeline_<key>`. Looks are borrowed and recoloured ([Battle/Worlds/CapelineCity.luau](../../src/client/Battle/Worlds/CapelineCity.luau)).

| Key | Name | Element | Trick | Answer | Borrows |
|---|---|---|---|---|---|
| `tagalong` | Tagalong, Sidekick | Water | Takes a third of the damage aimed at friends | First, or let him tire himself out | Dredge, blue |
| `zip` | Zip, Express Hero | Wind | Runs to whoever is Marked and hits them 50% harder | Beat Pinpoint, or cleanse the Mark | Vale, bright |
| `doover` | Do-Over, Second-Chance Hero | Water | Once, gets a fallen friend back up at 40% HP | First | Mistral, pink |
| `pinpoint` | Pinpoint, Pointing Hero | Fire | Marks someone in the back row | Split from Zip | Penny, blue hair |
| `coach` | Coach Pep, Cheer Coach | Light | Attack Up and a small heal for the whole team; never hits | First, or last once nobody is left to cheer for | Doc Brine, blue |
| `boing` | Boing, Springboard Hero | Wind | Throws you up (High Float), and bosses chase it | First in boss fights | Echo, green |
| `kettle` | Kettle, Steam Hero | Fire | Attack Up each time a friend falls | First; last is the hard way | Thump, orange |
| `wallflower` | Wallflower, Invisible Hero | Dark | Can't be hurt while a friend stands | Last, there is no other way | Haze, pale |
| `headline` | **Headline**, boss at 5 | Dark | What she prints comes true: a new Skill in each phase. Chases High Float | See below | Captain Rosa, violet |
| `first` | **Number One**, boss at 10 | Light | Stronger every 2nd turn while the crowd cheers. Chases High Float | See below | Lord Umbra, light blue |

Do-Over is a "she", Tagalong a "he"; Number One is written without a pronoun.

## Stages

| # | Name | Enemies | Teaches |
|---|---|---|---|
| 1 | License, Please | Tagalong, 2 Zip | A sidekick takes the hits |
| 2 | The Donut Truck | Zip, Do-Over, Tagalong | A friend gets back up |
| 3 | Rooftop Relay | 2 Zip, Pinpoint | Mark, then hit: break the pair |
| 4 | Fan Club | Zip, Coach Pep, Tagalong, Do-Over | Battlefield **Loud Crowd**: every 2nd round everyone hits 20% harder for a turn |
| 5 | **Headline** | Boing, Headline, Do-Over | A boss who chases a friend's launch |
| 6 | Hero School | Kettle, Pinpoint, Zip | Anger at falling friends. The breather: nobody falls on the way |
| 7 | Washing Day | Kettle, Boing, 2 Coach Pep | The weird one. **Washing Day**: every 2nd round a wet cape Silences one fighter on each side |
| 8 | Class Photo | Boing, Wallflower, Tagalong, Pinpoint | Who has to be last |
| 9 | The Top Five | Kettle, Do-Over, Tagalong, Coach Pep | Four who all want to be beaten first |
| 10 | **Number One** | Boing, Number One, Tagalong, Coach Pep | Loud Crowd again, now with someone who lives off it |

### Headline
Three front pages: *Heroes Lose Punch!* (Attack Down for all), from 65% HP *City Takes A Nap!* (Sleep), from 30% *Villains Win! (Maybe)* (two hard hits on everyone, and a heal for her side as she turns the page). The first comes on her 2nd turn. Her Attack goes for the front row.
**Plan:** Boing first, because without him she never chases. Keep somebody who cleanses or hits all for the nap page; don't stop at 35%, her comeback heals.

### Number One
Cheers come in rounds 2, 4 and 6, for both sides, and give Number One a Shield on top. At 60% the team gets Shields. At 30% the smile slips: HP stops at the line, Defense drops by 30%, and *One More Save* hits one hero very hard but leaves Number One open again.
**Plan:** Boing first. Heal or shield before a cheer, use your own big moves in it, and save a chain for the moment the smile slips.

## Scenes

| Where | What happens |
|---|---|
| Intro | The cape in the sky from the end of chapter 6 was a real one. Crease still feels the lost Link |
| 1, before | Zip asks for a hero license |
| 5, before and after | Headline prints the result in advance. Someone neat has been mailing her: "Number One needs no help, thank you." |
| 8, after | Wallflower: when the lights go out, we hold hands |
| 9, after | The team holds hands and calls: Captain Rosa (she is singing again), Lord Umbra and Judge Vesper answer |
| 10, before | Number One can't stop. Madam Midnight and Headmaster Blot talk to them over the open Link |
| 10, after | Number One sits down. Commander Holdfast sees a **new Link, made by hand**, in the place of the one lost in chapter 6. With Number One's own that makes seven. Then a letter in perfect handwriting invites everyone to the Cloudpeak Tournament: "The winner's world may stay. Kind regards." |

## Places drawn
- Battle backdrop [capelinecity.py](../../tools/ui/arenas/capelinecity.py): square, rankings, Number One's poster, school, kiosk, truck. The capes and the flag move; soap bubbles rise.
- Map [CapelineCity.luau](../../src/client/Screens/Stages/Worlds/CapelineCity.luau): plaza, shopping street, school hill.

## When real sprites come
- **Number One:** a cape, a mask and a smile, as on the poster (white hair, dark blue suit, red cape). No sword: the borrowed sheet has one. Best with two faces, the smile and the tired one from 30% HP on.
- **Headline:** press hat, notebook, a pen instead of a sabre. Her Skill should throw a newspaper page; a CHASE clip is missing in the borrowed sheet (a camera flash).
- **Coach Pep** needs a whistle, **Tagalong** a cape that is too long, **Do-Over** a big clock, **Kettle** steam that grows with each friend who falls, **Wallflower** a see-through look while untouchable, **Boing** springs on the shoes, **Zip** parcels, **Pinpoint** one enormous pointing glove.
