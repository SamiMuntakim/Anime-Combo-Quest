# Midnight Regent
Dark support • 200 px standing sprite • 20 fps

Start with Midnight-Regent.gif. Checkmate-Future.gif shows the turn bar proposal. Contingency.gif is a standalone reaction for a qualifying cleanse. All three scenes are editable in Midnight-Regent.blend. The camera starts in the main scene. The other fighters appear in the demonstration only. Midnight-Regent.png is the full-resolution design. The game reference matches idle 01.

## Base and optional layers

Use Midnight-Regent-200px/Normal for the standard 86-file import. It has 50 poses, eight four-frame FX rows, both atlases, the reference and the motion manifest. The base never references the extra files. Encore includes a four-frame passive strip and four additional FX rows. Use its manifest for Contingency and cues.json for the showcase overlays. Supply the four optional rows to the renderer separately. They use the same 428 px cells as the base. All sheet indices start at zero. Individual PNG numbers and displayed timeline frames start at one.

At runtime, anchor the pieces and locks to the actual targets. Do not spawn locks for absent neighbors. The preview illustrates fully occupied slots. Place the eye above the caster, tilting the king on the target square. Keep the board behind all actors. The board and pawn are visual effects. Use the existing statuses in Kit.md.

## Integration boundaries

This archive contains art and optional helpers. It does not register the fighter, install Roblox resources or change the battle simulator. The current version of Checkmate uses Charm plus team SKILL_CHARGE. The showcase for the future version replaces both effects with a transfer of at most 50 percentage points. Never run both versions in one action.

For the passive, give each caster a separate memory table per battle. At cleanse resolution, before throwing away the removed status, pass its original source ID to RegentRules.onCleanse along with the current round and whether the enemy actively cleansed it. Apply the returned ULT_CHARGE only if positive. Do not call it on expiry. Trigger the reaction once per credit.

For a future meter system, call RegentRules.planTransfer after resetting the caster. Use unique living unit IDs, stable slots and bar values in [0,100]. Subtract the returned amount from the enemy and apply the returned grants together before advancing the queue. Yellow meters show Tide Surgeon receiving 15 and Limitless Frost 35. Shrine Tyrant loses 50. The demo uses illustrative timing and no live battle data.

No new status IDs are required. The supplied rules were tested in isolation. No Studio integration, balance simulation or live chase review was performed.
