# Midnight Regent · V2
DARK / SUPPORT • Crowd control and turn timing

Standing master — Midnight-Regent-Unmasked.png. Keep both eyes visible. The violet eye stays steady while the crimson eye contracts into a bright diamond before each command. Both hands stay free throughout. Use the gloved fingers to frame the crimson eye. All chess imagery is visual only.

## Opening Move · Basic
Deal 0.7× ATK to one enemy and apply Attack Down for two turns. Point at the target and flick a black chess piece through their shadow.

## Royal Fork · Skill
Four-turn cooldown. Choose one enemy. Apply Charm to the center target for one skipped action. Apply Silence to only their immediate neighbors for one action each. Use SPLASH_ENEMY with PRIMARY and OTHERS. No damage. The chosen piece kneels while two thin red diagonals close over the neighboring pieces. Silence still allows basic attacks. Use normal status resistance, cleanse, expiry and non-stacking rules.

Choosing the middle can disrupt three units. Choosing an edge can be worth losing a Silence if it stops the enemy healer. Avoid spending Charm on someone already Charmed.

## Pin · Chase
Low Float → Knockdown. A black knight lands on the target square. Remove one dispellable buff and deal one hit at 0.5× ATK. Tide Surgeon can start this chain and Lightning Avenger can follow it.

## Checkmate · Ultimate
The intended version uses the future turn bar. Target one enemy and steal up to 50 percentage points of their current bar. Give the stolen amount to the other living ally closest to acting, then pass any overflow to the next closest. Break ties by roster slot. Never drain more than the recipients can accept. If alone, credit the Regent after his own bar resets. Respect turn manipulation immunity. This is an immediate transfer with no lingering status.

Example — an enemy at 90% drops to 40%. An ally at 85% reaches 100% and the remaining 35 points lift a second ally from 40% to 75%. The first ally can now act before the enemy.

Until turn bars exist, use this alternate version only. Apply Charm to one enemy and reduce every living ally’s skill cooldown by one turn using SKILL_CHARGE with ALLIES scope. This readies skills without changing the round order. Replace this version when the transfer ships. Never combine both versions.

Animation — He draws a gloved hand over one eye. A close-up of the crimson iris fills a diagonal strip above him. He parts his fingers and sweeps his arm outward. He tips a black king over with one finger. Red diamonds stream from the enemy to his allies, turning gold as they arrive. In the turn-bar version, the number of lit segments follows the amount actually transferred.

## Contingency · Passive
Once per round, when an enemy cleanses Charm or Silence applied by the Regent, reduce his ultimate cooldown by one turn. Ignore expiry, resistance, and a skipped action consuming Charm. A mass cleanse triggers once. This uses ULT_CHARGE and needs a cleanse-event hook. It adds no status.

Gameplay proposal. No new status IDs, Pawn mark, friendly fire or chase lockout. Values are provisional. The turn bar and battle integration have not been implemented.

