# Hero Stories

> **Status:** Built · **Parent:** [story-bible.md](../01-gameplay/story-bible.md) · **Rules and rewards:** [modes-and-social.md §3.7](../01-gameplay/modes-and-social.md) · **How it was built:** [build-log/herostories.md](../build-log/herostories.md)

A small story of three episodes for every playable hero, in `src/shared/Data/HeroStories/<unit id>.luau`. They play on the side, in the harbor and the village of chapters 1 and 2, and nothing in the chapters depends on them. Each one takes a hero's one big trait, lets it go wrong, and ends with friends around a table.

## Who knows whom
- **Old friends:** Gale Ronin, Iron Monk, Venom Shade and Lotus Sage. They met because they were all out looking for Gale. Lotus cooks, Iron Monk guards the soup, Venom whispers, Gale is late.
- **Pairs:** Lightning Avenger and Orange Fox Ninja (he pretends to mind). Cherry Blossom Medic and Tidebreaker (both too strong for doors). Jade Empress and Shrine Tyrant (one has a throne, one wants it). Yellow Flash and Iron Monk (fastest and slowest). Crimson Crow and Venom Shade (always at dinner, never noticed). Black Wolf and Pip (says he isn't fond of anyone).
- **Limitless Frost** stands a little outside of every group until someone throws a snowball.
- **From the crews:** Kip, Vale, Rosa, Doc Brine, Cinder and Nettle of the Redwake; Pip, Old Cleaver, Boulder, Bramble, Haze, Echo, Inka and Lord Umbra of the Duskveil. They are opponents, never enemies: after the fight someone gets soup.

## The fourteen stories
| Hero, story, title | 1 | 2 | 3 | How it ends |
|---|---|---|---|---|
| **Gale Ronin** · Which Way the Wind Blows · *Never Lost* | The wind leads the picnic onto a pirate ship | A pirate has the wind in a jar. Chains stop after 2 | Gale asks for directions, for the first time ever | Three hours late, found on the first try |
| **Iron Monk** · A Vow Is a Vow · *Rock Solid* | Has held Kip's rope since yesterday | Guards soup and quiet, with cannons around | Boulder promised to let no one in, he promised to go in | He moves the gate. The letter was for Boulder |
| **Venom Shade** · Ten Words a Day · *Few Words* | A pirate stands on Gerald, a flower | Nettle wants to argue about poison and gets help with her ivy | Hides from a speech where no one may talk | "You are my favorite people. That's all." |
| **Lotus Sage** · Soup Solves It · *Second Helping?* | Two healers, one patient | One leaf from Bramble's garden, for one scarf | Gale is honest about the soup, so nobody gets breakfast | It tastes like a lawn, and like home |
| **Yellow Flash** · Much Too Early · *Already Here* | Wins a race before "go" | Has to walk beside a very tall cake | Echo must keep him busy for exactly one hour | A birthday party that was there before him |
| **Lightning Avenger** · The List · *Who's Next?* | Kip is on it | Under the table in a thunderstorm, on purpose | The last name is smudged | It is a list of people to thank |
| **Orange Fox Ninja** · One Too Many · *The Real One* | Eleven hands go up | One clone stays, and can cook | A flower against fading, behind Boulder's gate | Two of him, for good. One goes traveling |
| **Crimson Crow** · Never There · *Flock of One* | Rosa's spoons are gone | Finds Haze in the fog, every time | Umbra's shadows won't come home | Lotus always sets a plate |
| **Limitless Frost** · Hands Off · *Untouchable* | Can't be hit, can't be high-fived | The Medic takes his pulse. He wanted the lollipop | Snowballs are no fun with him | Switches it off and gets one in the face |
| **Shrine Tyrant** · Know Your Place · *Row One, Seat One* | Conquers a stool, upside down | Is wonderful at seating plans | Umbra gives his throne away. Boulder first! | Quiet up there. He sits at the little table |
| **Tidebreaker** · Boat Nineteen · *Harbor Hugger* | One little nail too many | Carries one egg through a whole fight | Breaks a giant wave and not the pier | Everyone hammered a nail into boat 21 |
| **Jade Empress** · Somebody Say No · *Your Majesty* | In disguise, with a ribbon on the fish | Wants to lose one game | Black Wolf says her hat is silly | Loses nine times, and he says no |
| **Cherry Blossom Medic** · Two Fingers · *Gentle, Mostly* | Quiet hours, loudly | Crimson Crow is a coat rack | Pip's bird needs steady hands | The bird flies. Her name is Boom |
| **Black Wolf** · The Night Watch · *Still Standing* | Pip follows him around | Black hair on every pillow | Three nights without sleep | The little ones take over the watch |

## Write one for a new hero
A story of a unit that isn't in `Units.roster` yet may already be there: it stays hidden and shows up with the unit. A unit without a story just isn't in the gallery.

1. Copy a file in `Data/HeroStories`. The fields are explained in `Types.luau` there.
2. Read the hero's moves and passive first. The joke has to fit their names, and the fight has to show the kit: friends who can chase after this hero, enemies who fall for the trick.
3. Scenes: 2 to 5 lines each, rules and voices as in the story bible, "Writing a scene". The hero stands on the left by itself. Episode 3 has an `epilogue`.
4. Fights: only `redwake_` and `duskveil_` mobs. A `field` or a `passive` with phases where it is part of the story ([enemy-toolbox.md](../01-gameplay/enemy-toolbox.md)), its id starting with `tale_`.
5. Add its one line to `FILES` in `init.luau`. The title makes itself; a pattern and emblem for its plate go in `UI/CosmeticLooks.luau` if you want them.
6. `lune run tools/story_check tune <unit id>` suggests numbers for `hp` and `atk`, `lune run tools/story_check <unit id>` checks them.
7. Every story pays 20 Gems more. Update the 280 in [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md) and, if you like, the last step of the achievement `hero_stories` in `Data/Quests.luau`.
