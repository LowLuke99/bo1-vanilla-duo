# Ideas backlog

Rule for every idea: if it makes us stronger, it ships with a cost that pushes back.
GSC-only (no new models, sounds or menus) unless marked.

## Built in v0.8 (untested in game)

| Idea | Where | Cost that shipped with it |
|------|-------|---------------------------|
| Mastery after level 10 (became **prestige P1-P5**, one Mastery upgrade per kit) | `vd_classes.gsc` | Prestige counts as kit levels for all scaling, +2% zombie health per avg prestige, zombies hit you +3% per prestige |
| **Points shop** in the kit menu: Ammo, Training (kit XP), Mystery Perk, Insurance | `vd_classes.gsc` | Prices rise with the round and with each one you buy |
| Duo synergy (Tank+Medic, Speedy+Berserker, Gunner+Banker, plus Tank+Gunner) | `vd_classes.gsc` | Only within 600 units |
| Bleed-out penalty (50% of progress + challenge streak) | `vd_classes.gsc`, `vd_challenges.gsc` | It's the cost (Insurance skips the XP part once) |
| Boss types: Brute, Stalker, Splitter | `vd_boss.gsc` | Each is its own skill check |
| Boss streak (+1x health, extra power-up from the 2nd kill) | `vd_boss.gsc` | Harder fight, better loot |
| Boss timer (became **enrage**: 2x hits, 25% less damage taken after 90 s; it can't sprint faster) | `vd_boss.gsc` | It's the cost |
| Elite zombies from round 20 (armored body, burning head and chest, run) | `vd_elites.gsc` | Itself a cost; pays 100 pts + 5 XP |
| Difficulty dial `vd_hard 0-3` | `vd_elites.gsc` (+ boss, bounty, kits) | Zombies +15%, boss/bounty +25% per step for +20% XP |
| Round challenges (5 kinds + streak bonus) | `vd_challenges.gsc` | Optional; failing loses the streak |

## Cut

| Idea | Why |
|------|-----|
| Kit ultimates (Iron Wall, Ghost, Lifeline, Jackpot, Lock and Load, Bloodbath) | Built in v0.8, removed before release: Luke didn't want them, and late game they were free every round (40 kills to charge). |

## Built in v1.4: Blood Moon (first plan below; what was built is in the README)

Every 10th round from round 30 (30, 40, 50 ...) is a **Blood Moon**, not on dog rounds:

| | Proposed |
|--|----------|
| Zombies | all sprint from spawn, +25% health |
| Elites | chance x2 for the round |
| Power-ups | drop chance x2 |
| Reward | kit XP x2 for the round; surviving it with nobody bleeding out gives each player 1000 points |
| Look | one line at round start ("BLOOD MOON"), no extra HUD |
| Dvars | `vd_bloodmoon 1`, `vd_bloodmoon_start 30`, `vd_bloodmoon_every 10`, `vd_bloodmoon_hp 25` |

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
| Prestige titles | P3 and P5 add a word to the kit HUD ("VETERAN", "LEGEND") and print to both players. | Cosmetic. |
| Elite variants | Round 30+: **Shielded** (immune to explosives), **Leech** (heals 10% when it hits you), **Bomber** (fire burst on death, like a fire dog). | Each pays +XP; Bomber punishes knifing. |
| Bounty contracts | The board offers 3 bounties with different rules: "knife only", "under 60 s", "no Thunder Gun". | Harder rule = better reward (PaP + perk guaranteed). |
| Endless boss rush | After round 40 a boss spawns every 5 rounds even on maps without dogs (Five, Ascension, Call of the Dead, Shangri-La, Moon). | Uses the same streak scaling, so it snowballs. |
| Perk tax | From round 35, each perk past 4 costs 2% more zombie damage on you. | Stops "every perk + max kit" from trivialising high rounds. |
| Challenge shop | Spend challenge streak at the box: streak 3 = free Max Ammo, 5 = free perk. | Spending resets the streak. |
| Kit XP for revives | Reviving your teammate gives +5 kit XP (Medic +10). | Encourages playing as a team; tiny. |
| Champion zombie | Round 35+: one per round, 8x health, red glow, 15% hit cap; 10% free perk, else 500 points each. | Round can't end until it dies. |
| Weapon mastery | 300 kills with one gun: +10% damage with it (3 tiers, +30% max). | Each tier anyone earns: +1% zombie health. |
| Hunted | Round 40+: staying within 400 units of one spot for 60 s sends 2 sprinting elites at you; moving 800+ units clears it. | It's the cost (anti-camping). |
| Boss relics | Boss streak 3+: the boss drops a relic for 5 rounds: Iron (-10% damage taken), Fury (+10% damage) or Greed (+25% points). | Zombies +5% health while it lasts. |
| Power-up gamble | Crouch on a power-up 1 s to reroll it: 50% better (Max Ammo, Death Machine, Fire Sale), 50% stock Lose Points. | The 50%. |
| Alpha hellhound | Round 40+ dog rounds: one dog with 10x dog health that calls 2 more dogs every 25% health lost; drops the only dog-round Max Ammo. | It's the cost. |
| More shop items | Carpenter drop (1500), "Barricade" rebuild all windows near you (500 + 25 x round), "Second Wind" charge for non-Medics (5000, one per game). | Prices. |

## New ideas (v0.8.1, after the full balance check)

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Round modifiers | From round 25, every 5th non-dog round rolls one: **Swarm** (+25% zombies, -20% health), **Armored** (+15% health, +25% points), **Blitz** (everyone sprints, 1.5 s spawn gap gone). One small line at round start. | Each has a built-in drawback; no new HUD. |
| Kit contracts | Each kit gets one goal per game: Tank takes 3000 damage, Speedy dodges 50 hits, Medic heals 2000 hp, Banker earns 100k, Gunner 500 headshots, Berserker 300 knife kills. Done = +150 kit XP once. | XP only; long goals. |
| Elite streak drop | Kill 5 elites in one round without anyone going down: a free Max Ammo (50%) or Double Points (50%). | Only works if elites are up, which is the cost. |
| Overcharge (shop) | +15% damage on the Pack-a-Punched gun in your hands, once per gun. 7500 + 100 x round. | Zombies +2% health per overcharged gun in the game. |
| Revive call (shop) | Revive your downed teammate from anywhere. 4000 + 100 x round, once per round. | Price; the teammate comes back with 50 hp. |
| Round-break bet | In the break, bet 1000-5000 points that nobody goes down next round. Win: x2. Lose: gone. | Pure risk. |
| Boss phase 2 | From the 4th boss, at 50% health it calls 4 elites and enrages for 10 s. | Makes late bosses harder; elites pay as normal. |

## More ideas (for a duo that reaches round 37)

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| High-round milestones | First time past round 30 / 40 / 50: each player +250 kit XP and a free perk. | Only once each; you must survive to get it. |
| Elite jugg | Round 40+: 1 in 10 elites has double armor (body shots 25%), drops a Max Ammo. | It's the cost. |
| Kit duo combo | Matching kit pairs (Tank + Medic, ...) both start with +1 upgrade point. | You give up free kit choice. |
| Comeback buff | After a teammate bleeds out, the survivor takes 20% less damage until the next round. | None; saves runs. |
| Wall-buy upgrade (shop) | 3000 points: your wall gun +20% damage until you go down. | Price; lost on down. |
| Boss trophy | After a boss kill, the next 2 rounds give +10% points. | Bosses already grow each kill. |
| End-of-game line | One small line: highest round, elites and bosses killed, best kit. | Cosmetic. |
