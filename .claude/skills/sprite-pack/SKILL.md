---
name: sprite-pack
description: Create or continue a character sprite pack for Anime Combo Quest (reference, 50 body frames, effects, atlases, game data). Use when asked to make a new character's sprites, animate a move, run a batch of characters, or check on pack progress.
---

# Sprite pack

**New sprites are always 200 px tall**, in 448 × 448 cells, as `assets/sprites/README.md` describes. `packkit` checks this.
Never resize art to make it fit: generate it again.

Read `docs/02-visuals-and-audio/sprite-pack-workflow.md` first. It is the standard, and this file only says how an
agent should run it.

1. Run `python tools/sprites/packkit.py status` and continue from the stage shown. For a new character, use `new <id>`.
2. Design originals only: own name, silhouette, colours, props and moves. If asked for a known character, or one with
   small changes, keep the gameplay role and propose an original design instead.
3. Do one stage at a time. Run `check <id>` after every import and fix errors before moving on.
4. Stop at each gate, show the lineup, contact sheet or build, and ask the user to sign it. Never fill in `gates` yourself.
5. Before generating, check that SpriteCook is connected, read the credit balance and tell the user the expected cost.
   Follow the skills in `.agents/skills/`. If it is not connected, say so and offer `prompt <id>` output instead.
6. For a batch, finish one pilot through stage 4 before generating the others.
7. Look at the frames themselves, not just the check result, and report anything still untested in Studio.
