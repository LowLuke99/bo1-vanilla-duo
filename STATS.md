# Vanilla+ Duo v0.8 - stats sheet

Every number below is read from the v0.8 scripts (defaults; each has a dvar). "Stock" numbers come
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
| Speedy | 1.15 speed, +10% dmg taken | Sprinter +4% speed, Dodge 8%, Adrenaline 1.5/2.5/3.5 s x1.25 burst when hit | Slipstream +2% speed, +2% dodge | 1.37 speed, 34% dodge |
| Medic | Quick Revive + 500 pts, -10% dmg dealt | Aura +4 hp/s teammate (+2 self) in 350u, Rescuer +150 pts and 1.5 s ignored per rank on revive, Second Wind self-revive every 9/6/3 rounds | Triage +1 hp/s both, +40 range | Teammate 17 hp/s (Tank 25), self 11 hp/s, 550u |
| Banker | +1000 pts, +20% pts, -10% pts when downed | Interest +10%, Payday 10 x round per rank at round start, Share 10% to teammate per rank | Compound +5% | +75% points, Payday 30 x round, Share 30% |
| Gunner | +10% bullet dmg, 80 hp | Firepower +8%, Deadeye +20% headshot, Bandolier 4%/rank reserve every 15 s | Overkill +4% bullet | Body x1.54, head x2.46 (x2.59 near a Tank) |
| Berserker | +50% knife, kills heal 5, 75 hp | Bloodlust +6 heal, Rage +15% dmg under half hp, Rampage +40 pts and x1.2 burst (2+rank s) on knife kill | Frenzy +10% knife, +2 heal | Knife x2.0, heal 33 per kill, +45% dmg under half hp |

### Levels and prestige

| | XP (total) |
|--|------------|
| Levels 2-10 | 20, 50, 100, 170, 260, 380, 530, 720, 950 |
| P1-P10 (after the 950) | +200, 425, 675, 950, 1250, 1575, 1925, 2300, 2700, 3125 (step +25 each) |

XP sources: 1 per kill (x1.2 / 1.4 / 1.6 with `vd_hard` 1-3), 8 per round skipped at the start
(32 at round 5), boss kill +25 each, elite kill +3 (killer), challenge 30 + round + 10 x streak (each).

**Model pacing:** level 10 at round 24-28, P1 at 26-30, P5 at 34-39, P10 at 44-49. Late rounds give
about one prestige every 2 rounds.

### Ultimates (P1+)

Charge: 40 kills (Overdrive -10% per rank, 20 kills at rank 5). Half charge speed while a boss or
bounty is alive. One per round. Charge lost on going down. Duration x1.15 per Overdrive rank (x1.75
at rank 5).

| Ultimate | Base | Overdrive 5 |
|----------|------|-------------|
| Tank IRON WALL | 5 s no damage (all damage) | 8.75 s |
| Speedy GHOST | 4 s zombies ignore you | 7 s |
| Medic LIFELINE | revive a downed teammate anywhere; nobody down: full heal both + 2 s ignored | 3.5 s ignored |
| Banker JACKPOT | +100% points for 10 s (on top of the +75%) | 17.5 s |
| Gunner LOCK AND LOAD | clip refilled every 0.1 s for 8 s (not wonder/limited guns) | 14 s |
| Berserker BLOODBATH | every knife hit kills for 8 s (boss/bounty hit caps still apply) | 14 s |

### Prestige costs

- Prestige counts as kit level for every scale. Average level L (level + prestige, both players):
  zombies +1.5% x (L - 1). On top, +2% x average prestige.
- Zombie hits on you: +3% per prestige **you** have (P10: 60 -> 78).
- Bleed-out: lose 25% of the XP between your last level/prestige and the next.

| Both players at | Zombie health bonus |
|-----------------|---------------------|
| Level 10, P0 | +13.5% |
| P5 (L = 15) | +21% x 1.10 = +33% |
| P10 (L = 20) | +28.5% x 1.20 = +54% |

### Duo synergy (within 600 units)

Tank + Medic: aura x1.5 on the Tank. Speedy + Berserker: knife kill gives both x1.2 speed for 2 s.
Gunner + Banker: each Payday refills 10% of the Gunner's held-gun reserve. Tank + Gunner: Gunner
x1.05 bullet damage.

## Boss (`vd_boss.gsc`), after every dog round

Health = round health (already kit-scaled) x multiplier:

`(10 + 0.5 x (L - 1) + 1 x bosses killed) x type x (1 + 0.25 x vd_hard)`

| Type | Health | Other |
|------|--------|-------|
| Brute | x1.5 | runs (no sprint); player body hits x0.5 (head and knife full) |
| Stalker | x0.7 | sprints; no glow until a player hurts it |
| Splitter | x1.0 | on death 4 sprinting zombies with 2x round health; Max Ammo after they die (max 120 s) |

Caps: one player hit <= 20% max health, Thunder Gun <= 15%, trap <= 8% once per 2 s. Immune to
Insta-Kill and Nuke. Enrage after 90 s: hits 120 (x2), takes x0.75 damage. Loot: Max Ammo; from the
2nd kill also Double Points / Insta-Kill / Carpenter. +25 kit XP each.

Example, round 40, both at P8 (L = 18), 7th boss: (10 + 8.5 + 6) = 24.5x. Brute: 36.75x of
round-40 health x kit scaling = about 1.0M hp, and body shots count half.

## Bounty (`vd_bounty.gsc`), round 25+

3000 points. Health 20x + 1x per (L - 1), x1.25 per `vd_hard`. Caps: hit 10%, Thunder Gun 8%,
trap 4% / 2 s. Reward: random PaP weapon, 33% free perk, 33% 800 points each.

## Elite hellhounds (`vd_dogs.gsc`), round 25+

First 2 dogs of each dog round: fire dog, 3x dog health, Thunder Gun takes 40%, drop a Carpenter.

## Elite zombies (`vd_elites.gsc`), round 15+

| | Value |
|--|-------|
| Health | 3x round health (after kit/prestige/hard scaling) |
| Armor | gun/explosive body hits x0.5; head and knife full (so body-shot-only = 6x health) |
| Speed | never sprints (run) |
| Reward | 50 points + 3 kit XP to the killer |
| Chance | 4% at round 15, +1% per 5 rounds, max 15% (+2% each per `vd_hard`) |

| Round | 15 | 20 | 25 | 30 | 40 | 50 | 70+ |
|-------|----|----|----|----|----|----|-----|
| Chance | 4% | 5% | 6% | 7% | 9% | 11% | 15% |
| Elites per round (duo, about) | 3 | 5 | 8 | 13 | 28 | 52 | - |

## Round challenges (`vd_challenges.gsc`), round 10+, every 3rd round

| Challenge | Fails when |
|-----------|-----------|
| Headshots only | a player kill isn't a bullet headshot (traps fine) |
| Knife the last zombie | the round's last death isn't a player knife kill |
| No Mystery Box | the box is used |
| Nobody goes down | anyone goes down |
| Beat the clock | the round lasts past 1.2 s x zombies + 30 s (round 30: 253 s) |

Reward (each player): 30 + round + 10 x streak kit XP. Round 30 at streak 5 = 110 XP.

## Difficulty dial `vd_hard`

| Step | Zombie health | Boss / bounty health | Elite chance | Kill XP |
|------|---------------|----------------------|--------------|---------|
| 0 | +0% | +0% | +0 | x1.0 |
| 1 | +15% | +25% | +2% | x1.2 |
| 2 | +30% | +50% | +4% | x1.4 |
| 3 | +45% | +75% | +6% | x1.6 |

## Balance flags (my read, untested)

**Too strong**
1. **Ultimate charge is free late.** 40 kills is about 1/4 of one player's kills at round 25 and
   1/8 at round 40, so "one per round" is the only limit and Overdrive's charge half is useless.
   Fix: need = 40 + 3 x round (round 30: 130).
2. **LIFELINE** is a free revive every round on top of Second Wind. Fix: the revived player gets
   back up at 50% health and Lifeline needs 1.5x charge.
3. **BLOODBATH** makes knifing the best weapon at round 40+ for 8-14 s. Fix: elites take 50% of
   the one-shot, or 3 knife kills then it ends.
4. **Speedy at max: 34% dodge + 1.37 speed.** Fix: Slipstream gives speed only, or cap dodge at 25%.
5. **Medic Triage aura at 17 hp/s** out-heals most late hits. Fix: Triage +0.5 hp/s per rank.
6. **Prestige comes every ~2 rounds late** because zombie counts grow. Fix: step 25 -> 75
   (P10 at 5375 XP instead of 3125).

**Too weak**
1. **Elite reward** (50 pts, 3 XP) for 3x health with armor. Fix: 100 pts, 5 XP.
2. **Stalker** is just a 0.7x boss. Fix: 0.9x and it drops its glow again every 15 s.
3. **Bleed-out penalty** at 25% of one step is a small loss. Fix: 50%, or lose your ultimate charge
   and your challenge streak too.
4. **JACKPOT** +100% points for 10 s is small next to the other ultimates. Fix: +200%, or also
   refill both players' held-gun reserve by 25%.

**Watch**
- A late Brute (about 1M hp with half damage to the body) could drag. The 90 s enrage helps the boss,
  not you. Consider capping the streak bonus at +5x.
- `vd_hard 3` gives +60% XP, which speeds up prestige and with it the prestige scaling.
