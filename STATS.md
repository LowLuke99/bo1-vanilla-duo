# Vanilla+ Duo v0.8 - stats sheet

> **v1.4:** new bosses, classes, Gun Buddy, Wild Drops, Fiends and Blood Moon: see the README.
>
> **v1.1:** the kit, kit XP, prestige and points-shop sections below are replaced by the 8 classes
> and round-break upgrade shop. Current numbers: README, "Classes and the upgrade shop (v1.1)".

Updated after the v0.8.1 full balance check (ultimates cut, points shop, elite fixes). Every number below is read from the v0.8 scripts (defaults; each has a dvar). "Stock" numbers come
from the T5 `_zombiemode.gsc`. Untested in game: pacing estimates come from a simple model (duo,
kills split 50/50, start round 5, no dog rounds removed), so treat them as rough.

## Stock baseline (what the mod scales)

| Round | 10 | 15 | 20 | 25 | 30 | 35 | 40 | 50 |
|-------|----|----|----|----|----|----|----|----|
| Zombie health (stock) | 1045 | 1679 | 2701 | 4348 | 7000 | 11272 | 18151 | 47073 |
| Zombies per round (duo) | 42 | 64 | 96 | 136 | 186 | 244 | 312 | 474 |

Zombie hit: 60 damage. Player health 100, Juggernog 250. Kill: 50 points (+ hit points).
Zombie health is rebuilt from scratch each round, so the mod's % bonuses never stack round over round.

## Kits (`vd_classes.gsc`)

| Kit | Base | Kit upgrades (3 ranks each) | Mastery (prestige, 5 ranks) | Fully maxed |
|-----|------|-----------------------------|-----------------------------|-------------|
| Tank | 150 hp, 0.90 speed | Plating +15 hp, Iron Hide -5% dmg taken, Brawler +50% knife | Bulwark +10 hp | 245 hp (395 with Jugg), -15% dmg taken, +150% knife |
| Speedy | 1.15 speed, +10% dmg taken | Sprinter +4% speed, Dodge 8%, Adrenaline 1.5/2.5/3.5 s x1.25 burst when hit | Slipstream +2% speed | 1.37 speed, 24% dodge |
| Medic | Quick Revive + 500 pts, -10% dmg dealt | Aura +4 hp/s teammate (+2 self) in 350u, Rescuer +150 pts and 1.5 s ignored per rank on revive, Second Wind self-revive every 9/6/3 rounds | Triage +50 range, +1 hp/s at ranks 2 and 4 | Teammate 14 hp/s (Tank 21), self 8 hp/s, 600u |
| Banker | +1000 pts, +20% pts, -10% pts when downed | Interest +10%, Payday 10 x round per rank at round start, Share 10% to teammate per rank | Compound +5% | +75% points, Payday 30 x round, Share 30% |
| Gunner | +10% bullet dmg, 80 hp | Firepower +8%, Deadeye +15% headshot, Bandolier 4%/rank reserve every 15 s | Overkill +4% bullet | Body x1.54, head x2.23 (x2.34 near a Tank) |
| Berserker | +50% knife, kills heal 5, 75 hp | Bloodlust +6 heal, Rage +15% dmg under half hp, Rampage +40 pts and x1.2 burst (2+rank s) on knife kill | Frenzy +10% knife, +2 heal | Knife x2.0, heal 33 per kill, +45% dmg under half hp |

### Levels and prestige

| | XP (total) |
|--|------------|
| Levels 2-10 | 20, 50, 100, 170, 260, 380, 530, 720, 950 |
| P1-P5 (after the 950) | +200, 475, 825, 1250, 1750 (step +75 each) |

XP sources: 1 per kill (x1.2 / 1.4 / 1.6 with `vd_hard` 1-3), 8 per round skipped at the start
(32 at round 5), boss kill +25 each, elite kill +5 (killer), challenge 30 + round + 10 x streak (each),
shop TRAINING 10 + round (2 per round).

**Model pacing:** level 10 at round 24-28, P1 at 26-30, P5 (max) at 36-42.

### Points shop (kit menu, [MELEE]+[USE])

| Item | Gives | Price | Round 30, first buy |
|------|-------|-------|---------------------|
| AMMO | held gun reserve to max (not wonder / limited) | 1000 + 50 x round + 250 per buy | 2500 |
| TRAINING | 10 + round kit XP, 2 per round | 1000 + 50 x round + 500 per buy | 2500 for 40 XP |
| MYSTERY PERK | random perk you lack (power on) | 2500 + 50 x round + 1500 per buy | 4000 |
| INSURANCE | next bleed-out costs no XP | 1500 + 50 x round | 3000 |

### Prestige costs

- Prestige counts as kit level for every scale. Average level L (level + prestige, both players):
  zombies +1.5% x (L - 1). On top, +2% x average prestige.
- Zombie hits on you: +3% per prestige **you** have (P5: 60 -> 69).
- Bleed-out: lose 50% of the XP between your last level/prestige and the next, and the challenge
  streak. Shop INSURANCE skips the XP loss once.

| Both players at | Zombie health bonus |
|-----------------|---------------------|
| Level 10, P0 | +13.5% |
| P3 (L = 13) | +18% x 1.06 = +25% |
| P5 (L = 15, max) | +21% x 1.10 = +33% |

### Duo synergy (within 600 units)

Tank + Medic: aura x1.5 on the Tank. Speedy + Berserker: knife kill gives both x1.2 speed for 2 s.
Gunner + Banker: each Payday refills 10% of the Gunner's held-gun reserve. Tank + Gunner: Gunner
x1.05 bullet damage.

## Boss (`vd_boss.gsc`), after every dog round

Health = round health (already kit-scaled) x multiplier:

`(10 + 0.5 x (L - 1) + 1 x bosses killed, at most +5) x type x (1 + 0.25 x vd_hard)`

| Type | Health | Other |
|------|--------|-------|
| Brute | x1.5 | runs (no sprint); player body hits x0.5 (head and knife full) |
| Stalker | x0.9 | sprints; no glow until it has lost 25% of its health |
| Splitter | x1.0 | on death 4 sprinting zombies with 2x round health; Max Ammo after they die (max 120 s) |

Caps: one player hit <= 20% max health, Thunder Gun <= 15%, trap <= 8% once per 2 s. Immune to
Insta-Kill and Nuke. Enrage after 90 s: hits 120 (x2), takes x0.75 damage. Loot: Max Ammo; from the
2nd kill also Double Points / Insta-Kill / Carpenter. +25 kit XP each.

Example, round 40, both at P5 (L = 15), 7th boss: (10 + 7 + 5) = 22x. Brute: 33x of round-40
health x kit scaling (x1.33) = about 800k hp, and body shots count half.

## Bounty (`vd_bounty.gsc`), round 25+

3000 points. Health 20x + 1x per (L - 1), x1.25 per `vd_hard`. Caps: hit 10%, Thunder Gun 8%,
trap 4% / 2 s. Reward: random PaP weapon, 33% free perk, 33% 800 points each.

## Elite hellhounds (`vd_dogs.gsc`), round 25+

First 2 dogs of each dog round: fire dog, 3x dog health, Thunder Gun takes 40%, drop a Carpenter.

## Elite zombies (`vd_elites.gsc`), round 20+

| | Value |
|--|-------|
| Health | 3x round health (after kit/prestige/hard scaling) |
| Look | head and chest on fire the whole time (boss = green glow, bounty = red, last zombie = yellow) |
| Armor | gun/explosive body hits x0.5; head and knife full (so body-shot-only = 6x health). Insta-Kill: headshot or knife only |
| Speed | never sprints (run) |
| Reward | 100 points + 5 kit XP to the killer |
| Chance | 4% at round 20, +1% per 5 rounds, max 15% (+2% each per `vd_hard`) |

| Round | 20 | 25 | 30 | 35 | 40 | 50 | 75+ |
|-------|----|----|----|----|----|----|-----|
| Chance | 4% | 5% | 6% | 7% | 8% | 10% | 15% |
| Elites per round (duo, about) | 4 | 7 | 11 | 17 | 25 | 47 | - |

## Round challenges (`vd_challenges.gsc`), round 10+, every 3rd round

| Challenge | Fails when |
|-----------|-----------|
| Headshots only | a player kill isn't a bullet headshot (traps fine) |
| Knife the last zombie | the round's last death isn't a player knife kill |
| No Mystery Box | the box is used |
| Nobody goes down | anyone goes down |
| Beat the clock | the round lasts past 1.2 s x zombies + 30 s (round 30: 253 s) |

Reward (each player): 30 + round + 10 x streak kit XP. Round 30 at streak 5 = 110 XP. The streak
resets on a failed challenge or when a player bleeds out.

## Difficulty dial `vd_hard`

| Step | Zombie health | Boss / bounty health | Elite chance | Kill XP |
|------|---------------|----------------------|--------------|---------|
| 0 | +0% | +0% | +0 | x1.0 |
| 1 | +15% | +25% | +2% | x1.2 |
| 2 | +30% | +50% | +4% | x1.4 |
| 3 | +45% | +75% | +6% | x1.6 |

## Balance flags (my read, untested)

**Fixed in this pass**

| Flag | Change |
|------|--------|
| Ultimates free every round late | Ultimates cut |
| Prestige every ~2 rounds late | Step 25 -> 75 and max P10 -> P5 (P5 around round 36-42) |
| Speedy 34% dodge + 1.37 speed | Slipstream gives +2% speed only: 24% dodge, 1.37 speed |
| Medic aura 17 hp/s | Triage +50 range, +1 hp/s only at ranks 2 and 4: 14 hp/s |
| Elite reward too low | 50 -> 100 points, 3 -> 5 XP |
| Stalker just a weaker boss | 0.7x -> 0.9x, hidden until it loses 25% health |
| Bleed-out barely hurts | 25% -> 50% of progress, also ends the challenge streak |
| Late Brute too long | Boss streak bonus capped at +5x |
| Gunner headshots x2.46 | Deadeye +20% -> +15% a rank: x2.23 |
| Shop TRAINING could turn a Banker's points into prestige | 2 buys per round |
| Insta-Kill one-shot elites anywhere (docs said head only) | Now head or knife only, as documented |
| Last zombie glowed green like the boss | Now yellow |

| Wunderwaffe paid kill points on elites it didn't kill | Points only when the elite dies |

**Full check, system by system (v0.8.1)**

| System | Verdict |
|--------|---------|
| Faster rounds (start 5, 500 pts/skip, fast spawns to r10, 6 s break) | Fine. Only touches the easy rounds. |
| Thunder Gun odds + pity | Strong on purpose. Boss (15%), bounty (8%), elite dogs (40%) cap it, and elite zombies take half a blast, so it needs 2 on them. |
| Kits | Close now. Tank and Medic are the safest picks, Gunner hits hardest, Speedy and Berserker take the most risk. |
| Prestige P1-P5 | P5 around round 36-42; each prestige adds zombie health and damage, so it pays for itself. |
| Shop | Prices go up per buy; Training 2 per round. Mystery Perk is the best value; watch it. |
| Boss | Brute is the hardest. Stalker and Splitter are tricks, not walls. Enrage stops stalling. |
| Bounty | About 2x a boss, paid with a PaP gun; fair for 3000. |
| Elites | The main late wall: 10% of zombies at round 50 with armor. Headshots are the answer, which suits Gunner. |
| Elite dogs, challenges, last zombie | Small and fair. |
| `vd_hard` | Fine up to 2. At 3, the +60% XP speeds up prestige, and prestige scaling stacks on top. |

**Still watching**

- **MYSTERY PERK** at 2500 is the same price as stock Jugg and skips walking to the machine. +1500
  per buy keeps the 3rd and 4th perk expensive.
- **Gunner headshots x2.23** is still the biggest damage number; fine while elites reward headshots.
- **Medic** still has Quick Revive and Second Wind; fine in duo, but the strongest safety kit.
- `vd_hard 3` gives +60% XP, which speeds up prestige and with it the prestige scaling.

## v0.9 additions (`vd_guns.gsc`, untested in game)

### Gun kits (bonus on top of everything else, multiplies)

| Kit | Base | Maxed (3 ranks + Mastery 5) | Other guns |
|-----|------|------------------------------|------------|
| Marksman (semi-auto rifles, snipers) | x1.40 | x2.25 | full-auto x0.85 |
| Breacher (shotguns) | x1.40 | x2.25 | x0.90 |
| Heavy (machine guns) | x1.35 | x2.01, -28% damage taken holding one | x1.00 |
| Operator (SMGs) | x1.30 | x1.90, 1.17 speed holding one | x1.00 |
| Demolition (explosives) | x1.40 | x2.25, no self damage | bullets x0.90 |
| Gunslinger (pistols) | x1.60 | x2.70 (x4.86 downed at Last Stand 3) | x0.90 |

### Repack (PaP II-V)

| Tier | Damage vs PaP | Cost | Opens at round |
|------|---------------|------|----------------|
| PaP II | x1.5 | 4000 | 15 |
| PaP III | x2.0 | 6000 | 20 |
| PaP IV | x2.5 | 8000 | 25 |
| PaP V | x3.0 | 10000 | 30 |

Wonder weapons can't be repacked. Full PaP V on one gun costs 28000 points.

### Late-game gun buff (normal guns only)

| Round | 15 | 20 | 25 | 30 | 35 | 40+ |
|-------|----|----|----|----|----|-----|
| Bonus | 0% | +10% | +20% | +30% | +40% | +50% |

**Balance flag:** a Gunslinger with a PaP V Python at round 40 stacks x2.7 x3.0 x1.5 = x12 damage.
That is the point (normal guns should compete with the Ray Gun late), but watch it. Bosses still
cap each hit at 20% of their health, the bounty at 10%, and elites halve body shots.

## v1.0 additions (`vd_remix.gsc`, `vd_mutators.gsc`, untested in game)

| Source | Points per player per round, round 30 |
|---|---|
| Hot zone | up to 40 kills x (20 + 30) = 2000, only while standing on one spot |
| SPRINTERS / TOUGH CROWD | +10 / +30 per kill, one round in two at most |
| HEADHUNTER | +50 per bullet headshot kill |

Balance flag: the hot zone cap is the biggest new income. If money comes too fast, lower `vd_hot_cap` or `vd_hot_pts`.
OVERCHARGED stacks with gun kits and Repack (x1.5 on top), but only for one round.
