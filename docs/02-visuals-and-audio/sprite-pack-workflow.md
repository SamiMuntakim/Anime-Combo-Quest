# Sprite-Pack Workflow

> **New sprites are 200 px tall.** The size, cells, colours and manifest are in [the 200 px standard](../../assets/sprites/README.md#the-200-px-standard). To put a finished pack in the game, follow [adding-a-character.md](./adding-a-character.md).
>
> `packkit` works in that format. It keeps everything in `assets/sprites/Heroes/<Name>-200px/Normal/`, the folder the game importer reads, so there is only ever one copy of the art. It makes heroes; enemies have fewer clips and follow the standard by hand.

How we take a character from an idea to a finished pack in the game, the same way every time.
The tool is `tools/sprites/packkit.py` (needs Python and `pip install pillow`).

**Every character made here is an original:** our own name, silhouette, colours, props and moves. Start from a
role, an element and a chase link, never from an existing character. Put no character, series or artist names
in a card or a prompt.

## What a finished pack contains

| Part | Standard |
|---|---|
| Reference | 1 standing pose, exactly 200 px tall, up to 24 colours |
| Body | 50 frames: 38 unique move frames and 12 shared-pose frames. A move may have more: list them in the card |
| Effects | About 8 (6–10), each 4–6 frames, drawn separately from the body, in 428×428 cells |
| Canvas | 448×448, facing right, feet centred on x = 224, lowest pixel on y = 344 |
| Pixels | Hard edges, alpha 0 or 255, every body colour taken from the reference |

| Clip | Frames | Length | Must show |
|---|---:|---|---|
| idle | 4 | loop | Breathing in a fighting stance |
| chase | 8 | 650–1000 ms | Reach the target in its current state, finish toward the next state |
| attack | 6 | 400–650 ms | 1–3 quick contacts |
| skill | 10 | 800–1200 ms | Charge, one signature hit, recover |
| ult | 14 | 1900–2600 ms | Charge, hold, release, biggest hit, end pose |
| dash / airborne | 2 each | loop | Low sprint / limp tumble |
| hurt, knockdown, knockback, ko | 1 each | hold | One clear pose |

## Setup, once

1. `pip install pillow`
2. Unzip the SpriteCook skills into the repo so `.agents/skills/` exists, and connect the SpriteCook MCP server.
   The files alone do not connect it. Any other art source works too, including drawing by hand:
   `import` only needs PNGs or an animated WebP.

Below, `packkit` means `python tools/sprites/packkit.py`.

## The seven stages

`packkit status` shows the stage of every pack. A gate is signed by a person, by writing a name and date under
`gates` in `card.json`. An agent never signs one.

### 1. Brief
`packkit new <id>` makes the folder (`lantern_diver` becomes `Lantern-Diver-200px`). Then fill in `card.json`: design, moves, one line per frame (`beat`), and effects.

- Give each character one shape nobody else has: a hat, a tool, a coat outline.
- Write the chase first. `starts_on` decides the opening frames and `causes` decides the finisher.

| State | Chase that starts on it | Finisher that causes it |
|---|---|---|
| HIGH_FLOAT | Leap or blink into the air | Strong upward launch |
| LOW_FLOAT | Meet them just off the ground | Short upward pop |
| KNOCKDOWN | Strike the grounded body | Downward slam |
| KNOCKBACK | Run them down or appear behind | Strong sideways blast |

**Gate `originality`:** a person who knows the genre reads the card and answers no to all three. Does the design
remind you of an existing character? Is any name, symbol or technique borrowed? Would swapping the colours turn it
into someone else's character? Any yes means redesign the silhouette, not just the palette.

### 2. Reference
`packkit prompt <id> reference` → generate → `packkit import <id> reference file.png` → `packkit lineup`.

In SpriteCook, use `generate_character` with `workflow="guided"`, `perspective="platformer"`, `target_height=200`.
Generate one, look at it, then do the rest of the batch.

The reference is saved as `design.png` and must be exactly 200 px tall. If it isn't, generate it again: never resize it.
The lineup shows every 200 px hero in the game beside it.

**Gate `design`:** in the lineup, the black silhouette is recognisable without its colours, sits at the right scale
beside the others, and still passes the three originality questions now that it is drawn.
The palette locks here. Changing the reference later means re-importing every frame.

### 3. Idle
`packkit prompt <id> idle` → animate → `packkit import <id> idle strip.png`. Fix design problems now, at 4 frames.

### 4. Chase, tested in the game
Make the chase and its effects, then `packkit build <id> --wip` and play a chain in Studio.
The idle and at least one effect are needed; clips that aren't drawn yet stand still. It writes only the game data, so the
unit must already be in `Units.luau` (see [adding-a-character.md](./adding-a-character.md)), and it has no portrait yet.

**Gate `chase_in_game`:** on a phone-sized screen you can tell who hits, when, and which way the target goes.

### 5. Attack, skill, ult
One move at a time: prompt, animate, import, `packkit check <id>`. Never reuse another character's frames.

### 6. Shared poses
Dash, hurt, airborne, knockdown, knockback, ko. For single poses, edit the reference still instead of animating.

### 7. Final build
`packkit build <id>` refuses to run until everything is present, signed and clean. It writes `manifest.json` and runs the
game importer, which makes `src/client/Battle/SpriteData/<id>/`. Look over `contact.png`: pins are drawn on it (hand yellow,
offhand blue, tip red) and hit frames are labelled. Then follow [adding-a-character.md](./adding-a-character.md) from step 3.

Change timings in `card.json` and build again. If somebody changed `manifest.json` by hand, `build` stops instead of
overwriting it; `--force` overwrites it anyway.

## Producing in batches

Work in batches of 4–6, and move the whole batch through each gate together.

| Step | Done for | Why |
|---|---|---|
| Stages 1–2 | Whole batch at once | Clashing silhouettes only show up side by side |
| Stages 3–4 | One pilot first, then the rest | A bad scale or stance costs 12 frames, not 300 |
| Stages 5–6 | In parallel, one owner per character | Nothing is shared between characters any more |
| Stage 7 | Whole batch at once | One review, one in-game session |

- Mix roles, elements and body shapes in each batch, and pick chase links that connect to each other.
- Do not start a new batch while the current one has unsigned gates.
- Record the pilot's SpriteCook credits before and after. Pilot cost × remaining characters is the batch budget;
  get that number approved before generating the rest.

## Animating with SpriteCook

- Start from the right pose. If a move opens in a crouch, edit the reference into that crouch and animate the edit.
- Use `animate_game_art` with `pixel=true`, `colors=24`, `output_format="spritesheet"` and `output_frames` equal to the
  clip's count. Every multi-frame count here is even, which `pixel-engine-v1.1` requires.
- Download `spritesheet_url`, not `sprite_url`, for the PNG strip.
- Too many or too few frames came back? Generate extra and keep the best: `--frames 12 --pick 1,3,4,6,8,9,11,12`.
- Save each `asset_id` in `spritecook-assets.json`, so later moves start from the same character.

`import` then does the cleanup: hard alpha, colours snapped to the reference, feet placed on the ground line. It never
resizes, because that breaks pixels. For a move that leaves the ground, pass `--no-snap` and mark those frames
`"air": true`. If frames slide sideways or clip, use `--dx` / `--dy` or regenerate.

## Filling in moves and pins

After importing a move, open its frames and record pins in pixels of the 448×448 frame. `build` converts them to the game's grid. Every move frame needs `hand`;
add `offhand` or `tip` when an effect follows them. Mark contacts with `"hit": true` and hold the biggest one longest.

```json
{"ms": 160, "beat": "Hook bites and the chain snaps taut", "hand": [294, 234], "tip": [374, 231], "hit": true}
```

Effects are listed on the clip. `pin` is a pin name, (`hand`, `offhand`, `tip`, `blade`, `orb`) or a fixed `[x, y]`:

```json
"effects": [{"effect": "chain_spray", "first": 4, "last": 6, "pin": "tip"}]
```

An effect can also have `flight` (ms it flies to the target), `delay` (ms), `scale`, `angle` and `stages`. They mean the same as
in `src/client/Battle/MoveClip.luau`.

Each is described once under the card's `effects`:

```json
"chain_spray": {"look": "short burst of teal water droplets", "frames": 4, "ms": 50, "loop": false}
```

## Example brief

**Lantern Diver** · Water · Tank

- **Concept:** salvage diver who hauls wrecks up from a flooded city
- **Silhouette:** wide brass collar ring, with a round lamp swinging from a pole over one shoulder
- **Colours:** burnt orange suit, brass, deep teal
- **Prop:** weighted hook on a short chain
- **Chase, Dredge Haul:** KNOCKDOWN → LOW_FLOAT. Drops the hook on the grounded target, braces, heaves it upward
- **Attack:** two chain whips and a collar shove
- **Skill:** plants the lamp, winds the chain, swings the weight once
- **Ult:** kneels, lamp dims, then a tide column rises under the target

## What is checked for you, and what is not

`check` covers frame counts, canvas, alpha, palette, ground line, cell edges, height, timing, hit frames, pins, effect links,
and frames copied from another character. It cannot judge originality, readable motion, wandering faces or bent
elbows. Watch every clip at native size before calling it done.

## Limits

- One form for each hero. A second form needs its own frames and manifest by hand.
- Tracks and clones, which some imported packs use, can't be written in the card.
