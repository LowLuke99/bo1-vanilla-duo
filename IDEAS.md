# Ideas backlog

Rule for every idea: if it makes us stronger, it ships with a cost that pushes back.
GSC-only (no new models, sounds or menus) unless marked.

## Built in v0.8 (untested in game)

| Idea | Where | Cost that shipped with it |
|------|-------|---------------------------|
| Mastery after level 10 (became **prestige P1-P10**: Mastery + Overdrive upgrades) | `vd_classes.gsc` | Prestige counts as kit levels for all scaling, +2% zombie health per avg prestige, zombies hit you +3% per prestige |
| Kit ultimates (fired with [AIM]+[MELEE], not [MELEE]+[USE], which is the upgrade menu) | `vd_classes.gsc` | Unlock at P1, one per round, charge lost when downed, half charge while boss/bounty alive |
| Duo synergy (Tank+Medic, Speedy+Berserker, Gunner+Banker, plus Tank+Gunner) | `vd_classes.gsc` | Only within 600 units |
| Bleed-out penalty (25% of progress) | `vd_classes.gsc` | It's the cost |
| Boss types: Brute, Stalker, Splitter | `vd_boss.gsc` | Each is its own skill check |
| Boss streak (+1x health, extra power-up from the 2nd kill) | `vd_boss.gsc` | Harder fight, better loot |
| Boss timer (became **enrage**: 2x hits, 25% less damage taken after 90 s; it can't sprint faster) | `vd_boss.gsc` | It's the cost |
| Elite zombies from round 15 (armored body, smoulder, run) | `vd_elites.gsc` | Itself a cost; pays 50 pts + 3 XP |
| Difficulty dial `vd_hard 0-3` | `vd_elites.gsc` (+ boss, bounty, kits) | Zombies +15%, boss/bounty +25% per step for +20% XP |
| Round challenges (5 kinds + streak bonus) | `vd_challenges.gsc` | Optional; failing loses the streak |

## Still open

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Kit swap | Swap kit once per game at the box for 2500 points; upgrades reset, level kept. | Costs points and resets your ranks. Needs the per-kit threads to stop cleanly first. |
| Boss kit point | First boss kill of the game gives each player +1 upgrade point. | Only the first one. Skipped for now: with prestige, points are no longer scarce at the end. |
| Ready-up skip | Both players hold [USE] in the round break to start the next round now. | None. Stock waits the break with a plain `wait`, so this needs a `replacefunc` on the round loop. |
| Round skip vote | Both stand still holding [USE] for 3 s between rounds to jump +2 rounds for 600 points each. | Zombies jump 2 rounds of health. |
| Goal 3: stronger PaP | Pack-a-Punched M16, AK-74u, MP5K do 2x damage. | Cap Gunner Firepower at 2 ranks with PaP'd guns. |
| Wall-buy ammo discount | Banker pays 25% less for wall ammo. | Banker loses Share rank 3. |

## New ideas (v0.8 brainstorm)

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Prestige titles | P5 and P10 add a word to the kit HUD ("VETERAN", "LEGEND") and print to both players. | Cosmetic. |
| Elite variants | Round 30+: **Shielded** (immune to explosives), **Leech** (heals 10% when it hits you), **Bomber** (fire burst on death, like a fire dog). | Each pays +XP; Bomber punishes knifing. |
| Bounty contracts | The board offers 3 bounties with different rules: "knife only", "under 60 s", "no Thunder Gun". | Harder rule = better reward (PaP + perk guaranteed). |
| Endless boss rush | After round 40 a boss spawns every 5 rounds even on maps without dogs (Five, Ascension, Call of the Dead, Shangri-La, Moon). | Uses the same streak scaling, so it snowballs. |
| Ultimate combo | Both players fire ultimates within 5 s of each other: both last 50% longer. | Both lose next round's ultimate too. |
| Perk tax | From round 35, each perk past 4 costs 2% more zombie damage on you. | Stops "every perk + max kit" from trivialising high rounds. |
| Challenge shop | Spend challenge streak at the box: streak 3 = free Max Ammo, 5 = free perk. | Spending resets the streak. |
| Kit XP for revives | Reviving your teammate gives +5 kit XP (Medic +10). | Encourages playing as a team; tiny. |
