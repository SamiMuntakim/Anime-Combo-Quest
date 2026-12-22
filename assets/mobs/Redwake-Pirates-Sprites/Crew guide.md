# Redwake Pirates

The first row of the preview runs from Kip to Mistral. The second runs from Doc Brine to Captain Rosa. The last two have a second action.

## Crew and proposed combat values

Basic actions have no cooldown. Damage scales with the acting pirate’s Attack. Positions are examples. The combat system selects live targets and resolves status, immunity, movement, damage and healing.

Enemy | Role | Action | Result
---|---|---|---
Kip | Clubhand | Deck Check | 70% ATK to one front target.
Vale | Duelist | Crosswind | 95% ATK to one target. Cause Low Float.
Nettle | Assassin | Green Fang | 65% ATK to the lowest HP enemy. Poison for 15% ATK each turn for 2 turns.
Penny | Gunner | Long Shot | 90% ATK to one back-row enemy.
Mistral | Storm witch | Squall | 80% ATK to one enemy. Lower Speed 15% for 2 turns.
Doc Brine | Healer | Sea Tonic | Heal the wounded ally with lowest HP percentage for 15% of their max HP. No damage.
Knuckles | Bruiser | Iron Fist | 105% ATK to one target. Cause Knockback.
Dredge | Tank | Hull Bash | 60% ATK to one target. Taunt that target for one turn.
Cinder | Elite executioner | Keel Splitter | 110% ATK to one target.
Captain Rosa | Elite leader | Royal Writ | 95% ATK to one target. Lower Defense 15% for 2 turns.

## Elite actions

- Cinder’s **Breakwater** deals 150% ATK to the primary enemy, knocks them down and deals 65% ATK to adjacent targets. Cooldown 3 turns.
- Rosa’s **All Hands** grants the crew +20% Attack and shields each recipient for 12% of their maximum HP for two turns. Cooldown 4 turns.

## Import

Start at roster.json. Each folder has a manifest, reference, body atlas and numbered frames. Reference repeats the first idle for selection screens. Eight normals have 12 poses each. The two elites have 20 each. The shared fx.png and fx folder at the root supply eight four-frame clips. Use nearest sampling and binary alpha.

Read atlas entries as [texture, zero-based row, count]. Cells are 128 × 128 without gutters. Clip frames begin at 1. Position the support pivot (64,116) at ground level. All face right. Mirror the entire composite and its anchors for left-facing enemies.

Play ticks at 50 ms in listed order, back to front. Each layer is [role, clip, frame, dx, dy, scale]. Offset the cell centre (64,64) by dx right and dy down. Scale around that centre and allow overscan. Body clips use the local atlas and effect clips use the shared atlas. Loop idle, dash and airborne. Hold KO until reset.

The compact enemy manifest uses one event per action. Trigger on event_frame plus delay_ms if specified. Source and contact are local pixel coordinates. Substitute actual collision for the ranged delay. Renew shows a sample heal at the caster’s feet. Retarget it to the lowest-HP ally. The three shield positions illustrate the captain’s single crew-wide buff. Apply it once per living ally.

## Blender reel

The first pass shows both ranks, then the elites perform their skills at double scale. All travel, recoil and jump height in the reel are demonstration offsets. The game supplies those transforms.
