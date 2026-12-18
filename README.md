# Vanilla+ Duo

**Setup guide (friend + host): https://lowluke99.github.io/bo1-vanilla-duo/**

Small Black Ops 1 Zombies tweaks for a 2-player co-op night on Plutonium T5. GSC scripts only: no
mod.ff, no Mod Tools, no new assets. Private Plutonium games only.

Every feature has its own on/off dvar. With all of them at 0 (or the scripts removed) the game is
stock.

## Status

| Goal | Feature | File | State |
|------|---------|------|-------|
| 1 | Thunder Gun 2x box odds + pity on hit 15 (2 players only) | `vd_thundergun.gsc` | built, untested in game |
| 2 | Friend can join | none | pending test |
| 3 | Stronger PaP for M16 / AK-74u / MP5K | | not started |
| 4 | Boss zombie after dog rounds (no Max Ammo from dogs; boss drops it) | `vd_boss.gsc` | built, untested in game |
| 5 | Starter kits (now 6, see goal 6) + one Thunder Gun per player | `vd_classes.gsc`, `vd_thundergun.gsc` | built, untested in game |
| 6 | 6 kits with kit levels + upgrades (balanced by tougher zombies/boss) | `vd_classes.gsc` | built, untested in game |
| 7 | Faster games: zombies-left counter, start round 5, fast early rounds | `vd_rounds.gsc` | built, untested in game |
| 8 | Last zombie revealed: glow + distance/direction after it hides 30 s | `vd_lastzombie.gsc` | built, untested in game |
| 9 | Bounty board: buy a 20x bounty zombie at the box from round 25, PaP weapon reward | `vd_bounty.gsc` | built, untested in game |
| 10 | Elite hellhounds: 2 fire dogs per dog round from round 25, 3x health, drop a Carpenter | `vd_dogs.gsc` | built, untested in game |

## Install (host PC)

Download: https://github.com/LowLuke99/bo1-vanilla-duo/releases/latest/download/VanillaPlusDuo.zip
(`package.ps1` builds it into `dist/`).

1. Double-click `Install Vanilla+ Duo.bat`. It copies `vd_*.gsc` into
   `%LOCALAPPDATA%\Plutonium\storage\t5\scripts\sp\zom\`. It moves any OVERDRIVE `od_*.gsc`
   scripts to `storage\t5\scripts_disabled\overdrive\`, so the game stays vanilla.
2. Start Plutonium, then Black Ops (T5), then Zombies, then a map.
3. About 5 seconds after spawning you see `Vanilla+ Duo loaded` top-left.

To remove: `Uninstall Vanilla+ Duo.bat`. To also bring OVERDRIVE back, run
`powershell -ExecutionPolicy Bypass -File uninstall.ps1 -RestoreOverdrive`.

## Kits

`vd_classes.gsc`. Each player picks a kit when they first spawn: [FIRE] next, [AIM] back, [USE]
pick. After `vd_class_time` seconds (default 15) the kit on screen is used.

| Kit | Strength | Drawback | Upgrades (3 ranks each) |
|-----|----------|----------|-------------------------|
| Tank | 150 max health (Juggernog adds +50 on top) | 10% slower | Plating +15 health, Iron Hide -5% damage taken, Brawler +50% knife damage |
| Speedy | 15% faster | Takes 10% more damage | Sprinter +4% speed, Dodge 8% chance to ignore a zombie hit, Adrenaline speed burst when hit (1.5/2.5/3.5 s) |
| Medic | Quick Revive + 500 points (no QR machine: +1000 points) | Deals 10% less damage | Healing Aura (teammates within 350 units +4 hp/s per rank, Medic +2), Rescuer (+150 pts per rank on a revive, zombies ignore both players 1.5 s per rank), Second Wind (self-revive 4 s after going down, refills every 9/6/3 rounds) |
| Banker | +1000 points, +20% on every point earned | Loses 10% of points when downed | Interest +10% points, Payday +10 x round number at each round start, Share teammates get 10% of what the Banker earns |
| Gunner | +10% bullet damage | 80 max health | Firepower +8% bullet damage, Deadeye +20% headshot damage, Bandolier every 15 s refills 4% of the held gun's reserve (not wonder/limited weapons) |
| Berserker | +50% knife damage, every kill heals 5 hp | 75 max health | Bloodlust kills heal +6, Rage +15% damage while under half health, Rampage knife kills give +40 pts and a speed burst |

**Kit levels.** Kills give kit XP (1 per kill, +25 for everyone when the boss dies, 8 per round
skipped by `vd_rounds`). Levels 2 to 10 need 20, 50, 100, 170, 260, 380, 530, 720, 950 XP in total
(about round 25-28 in a duo game). Each level gives one upgrade point; 9 points max a kit. The
upgrade menu opens by itself in the round break when you have points, or press [MELEE] and [USE]
together: [MELEE] next upgrade, [USE] buy. Top right shows your kit, level, kills to the next level,
and "UPGRADE READY".

**Balance.** Stronger kits make the game harder: at each round start, zombie health goes up
`vd_kit_zhp`% (1.5) per average kit level above 1 (+13.5% at level 10), and the boss gets
`vd_boss_lvl_hp` (0.5) extra health multiplier per average level (10x becomes 14.5x at level 10).

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_classes` | 1 | Kits on/off, read at map start |
| `vd_class_time` | 15 | Seconds to pick |
| `vd_kit_levels` | 1 | Kit XP + upgrades on/off |
| `vd_kit_xp_scale` | 1 | XP needed per level x this |
| `vd_kit_menu_time` | 8 | Upgrade menu closes after this many idle seconds |
| `vd_kit_zhp` | 1.5 | Zombie health % per average kit level above 1 |
| `vd_tank_speed` | 0.90 | Tank move speed scale |
| `vd_speedy_speed` | 1.15 | Speedy move speed scale |
| `vd_kit_xp` | | Shortcut: give every player N kit XP |
| `vd_kit_status` | | Shortcut: print kits, levels and upgrades |

Damage hooks: the kit damage bonus wraps `level.overrideActorDamage`; damage taken uses each
player's `overridePlayerDamage` in front of the stock `player_damage_override` (a zombie hit is
scaled through that zombie's `meleeDamage` for the one call).

## Faster games

`vd_rounds.gsc`.

- **ZOMBIES LEFT** counter at the top centre (zombies still to spawn + alive), with **+ BOSS** while
  the boss is up. Hidden between rounds.
- **Start round.** The game starts at `vd_start_round` (5). Each player gets `vd_skip_points` (500)
  per skipped round, and kits get 8 XP per skipped round. Spawn delay and walk/run speed are set to
  what stock would have reached. If the first dog round would be skipped it moves to 2-3 rounds
  after the start.
- **Fast early rounds.** Below round `vd_fast_until` (10) zombies spawn at most `vd_fast_spawn`
  (0.75) seconds apart. The stock spawn delay is restored at the end of each round, so later rounds
  are stock.
- **Last zombies sprint.** When every zombie of the round has spawned and `vd_last_sprint` (3) or
  fewer are left, normal zombies with legs sprint.
- **Shorter break.** `vd_round_break` (6) seconds between rounds instead of 10.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_rounds` | 1 | Everything above on/off, read at map start |
| `vd_counter` | 1 | Zombies left counter |
| `vd_start_round` | 5 | First round (1 = stock) |
| `vd_skip_points` | 500 | Points per skipped round, per player |
| `vd_fast_until` | 10 | Fast spawning below this round (0 = off) |
| `vd_fast_spawn` | 0.75 | Max seconds between spawns in those rounds |
| `vd_last_sprint` | 3 | Last N zombies sprint (0 = off) |
| `vd_round_break` | 6 | Seconds between rounds |

## Last zombie

`vd_lastzombie.gsc`. Once every zombie of the round has spawned, if the same single zombie is still
alive after `vd_lastping_time` seconds, it gets the green powerup glow and each player sees
**LAST ZOMBIE 23m LEFT** under the counter (AHEAD / LEFT / RIGHT / BEHIND from where you are looking,
plus ABOVE / BELOW on another floor). It clears when the zombie dies or the round ends.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_lastping` | 1 | On/off, read at map start |
| `vd_lastping_time` | 30 | Seconds the last zombie must hide first (min 5) |

## Bounty board

`vd_bounty.gsc`. From round `vd_bounty_round` (25), stand next to the Mystery Box, **crouch and hold
[AIM] + [MELEE]** for 1.5 s to pay `vd_bounty_cost` (3000) for one bounty zombie. [USE] is not used
(it would spin the box) and neither is [MELEE] + [USE] (kit upgrade menu). A hint with the price shows
while you stand at the box and the board is open. Only during a round: not in the round break, not
in dog rounds, not while the boss is alive. One bounty alive at a time, `vd_bounty_per_round` (1)
per round. If no zombie spawn point works, the points are refunded.

The bounty is a stock zombie: sprinting, red powerup glow (green on a map without the red effect),
`vd_bounty_hp` (20) x that round's zombie health, plus `vd_bounty_lvl_hp` (1) x per average kit level
above 1. That is twice the boss (10x + 0.5x per level) at every kit level.

Nothing cheeses it. Its own `overrideActorDamage` runs in front of the normal damage override for
every hit:

- One hit from a player does at most `vd_bounty_hitcap` (10%) of its max health. A Thunder Gun blast
  does at most `vd_bounty_tgcap` (8%) and never flings it (`thundergun_fling_func` /
  `thundergun_knockdown_func`). Insta-Kill and Nuke skip it (`instakill_func`, `nuke_damage_func`).
- A trap or any other non-player kill does at most `vd_bounty_trapcap` (4%), once every 2 s, and a
  hit that was meant to kill it throws it back to a zombie spawn point with the health it has left.
  So one trap = one 4% hit, then it runs back. This covers the common electric/fire traps (Kino, Five)
  through `fire_damage_func`, the spinning traps and Ascension's centrifuge through
  `trap_reaction_func` (the ragdoll never runs), Der Riese / Verruckt / Shi No Numa electric traps,
  Shi No Numa's flogger (`.flung`, it skips the bounty), the teleporters on Der Riese, Kino and Five,
  Call of the Dead's flinger, Shangri-La's spike and waterfall traps and Moon's excavators.
- Call of the Dead freezing water (`ignore_water_damage`), the humangun (`humangun_hit_response`), the
  Shrink Ray and Shangri-La minecart (`.shrinked`) skip it.
- If it falls out of the map, stands still for 20 s with no player near, or a map script deletes it
  (Ascension lander, Five's zombie clean-up), it respawns with the health it had left.

**Reward** to the killer (the nearest living player if no player killed it), given once that player
is up and not drinking a perk:

- Always a random Pack-a-Punched weapon: the base weapon is in this map's box, its upgraded version
  is loaded on this map, and the player holds neither. Limited weapons follow the stock count and
  `vd_thundergun.gsc` (one Thunder Gun per player with `vd_tg_multi`). Given with the stock PaP give
  path (`weapon_give`): with a full hand it replaces the gun you are holding, like the PaP machine.
- `vd_bounty_perk_chance` (33%): a random perk the killer does not have, from the perk machines on
  this map (stock `give_perk`). Nothing if they have them all.
- `vd_bounty_pay_chance` (33%), rolled separately: every player gets `vd_bounty_pay` (800) points.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_bounty` | 1 | On/off, read at map start |
| `vd_bounty_round` | 25 | First round the board is open |
| `vd_bounty_cost` | 3000 | Price |
| `vd_bounty_per_round` | 1 | Purchases per round |
| `vd_bounty_hold` | 1.5 | Seconds to hold the buttons (min 0.5) |
| `vd_bounty_hp` | 20 | Health multiplier |
| `vd_bounty_lvl_hp` | 1 | Extra health multiplier per average kit level above 1 |
| `vd_bounty_hitcap` | 0.1 | Max share of max health per hit from a player |
| `vd_bounty_tgcap` | 0.08 | Max share of max health per Thunder Gun blast |
| `vd_bounty_trapcap` | 0.04 | Max share of max health per trap hit (one per 2 s) |
| `vd_bounty_perk_chance` | 33 | % chance of a free perk for the killer |
| `vd_bounty_pay_chance` | 33 | % chance every player gets `vd_bounty_pay` |
| `vd_bounty_pay` | 800 | Points per player for that roll |
| `vd_bounty_spawn` | | Shortcut: spawn a bounty now (free, ignores the rules) |
| `vd_bounty_status` | | Shortcut: print state |

## Elite hellhounds

`vd_dogs.gsc`. From round `vd_elite_round`, the first `vd_elite_count` dogs of each dog round are
elite: always fire dogs (fire trail, explode on death), `vd_elite_hp` x the round's dog health, a
Thunder Gun blast takes 40% of their health instead of killing them, and each drops a Carpenter.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_elite_dogs` | 1 | On/off, read at map start |
| `vd_elite_round` | 25 | First round with elite dogs |
| `vd_elite_count` | 2 | Elite dogs per dog round |
| `vd_elite_hp` | 3 | Health multiplier |

## Goal 1 - Thunder Gun

Active only when `vd_tg` is 1, the map already has the Thunder Gun in the box (Kino der Toten,
Ascension, Nacht der Untoten), and exactly 2 players are in the game.

- The Thunder Gun gets `vd_tg_mult` times its stock box weight. Stock weight is 1 entry out of
  about 30, so x2 is about 6.5% a spin instead of 3.3%.
- Pity: box hit `vd_tg_pity` (default 15), counted across both players, gives the Thunder Gun if
  nobody has held it yet this game. It happens once per game. The teddy bear cannot appear on that
  spin. If it is blocked on hit 15 (for example it sits in another box during a fire sale), the
  pity fires on the next spin that can give it. Once anyone has held the Thunder Gun, the pity is
  cancelled.
- Hook: `replacefunc` on `maps\_zombiemode_weapons::treasure_chest_ChooseWeightedRandomWeapon`. The
  replacement is the stock body plus the weight line and the pity check.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_tg` | 1 | Goal 1 on/off. Set to 0 before the map loads for the stock box function. |
| `vd_tg_mult` | 2 | Thunder Gun weight multiplier |
| `vd_tg_pity` | 15 | Pity box hit. 0 = no pity. |
| `vd_tg_multi` | 1 | 1 = each player can own a Thunder Gun (stock limit is 1 per game). Any player count. |
| `vd_debug` | 0 | 1 = print odds + pity counter on every spin |
| `vd_tg_solotest` | 0 | 1 = treat a solo game as 2 players (testing) |
| `vd_tg_hits` | | Console shortcut: set the hit counter, e.g. `14` |
| `vd_tg_reset` | | Console shortcut: re-arm the pity |
| `vd_tg_status` | | Console shortcut: print the current state |
| `vd_points` | | Console shortcut: give every player N points |

## Goal 4 - Boss after dog rounds

When a dog round ends the stock Max Ammo drop is skipped (`replacefunc` on
`maps\_zombiemode_ai_dogs::dog_round_aftermath`). At the start of the next round one stock zombie
spawns as the boss: sprinting, green `powerup_on` glow, `vd_boss_hp` x that round's zombie health.
Thunder Gun blasts take at most `vd_boss_tgcap` of its max health and never fling it (stock
`thundergun_fling_func` / `thundergun_knockdown_func` overrides). Insta-Kill and Nuke skip it. A boss
that falls below the world or stands still for 20 s with no player near is respawned at a zombie
spawn point with its remaining health. It drops a Max Ammo on death.

Nothing one-shots the boss. Its own `overrideActorDamage` runs in front of the normal damage
override for every hit: one hit from a player does at most `vd_boss_hitcap` (20%) of its max health,
and a trap or any other non-player kill (electric/fire traps, Der Riese and Shi No Numa traps, Kino's
teleporter) does at most `vd_boss_trapcap` (8%), once every 2 seconds. The trap's "marked for death"
flag is cleared after 2 s so the boss keeps attacking and can be trapped again. Spinning traps and Shi
No Numa's flogger never ragdoll it (`trap_reaction_func`, `.flung`), so the flogger does nothing to
it. Ascension's monkey rounds are
not hooked: the Max Ammo drop lives in the map-only monkey script.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_boss` | 1 | Goal 4 on/off. 0 before the map loads = stock dog rounds. |
| `vd_boss_hp` | 10 | Boss health multiplier |
| `vd_boss_tgcap` | 0.15 | Max share of max health per Thunder Gun blast |
| `vd_boss_hitcap` | 0.2 | Max share of max health per hit from a player |
| `vd_boss_trapcap` | 0.08 | Max share of max health per trap hit (one per 2 s) |
| `vd_boss_lvl_hp` | 0.5 | Extra health multiplier per average kit level above 1 |
| `vd_boss_dogs` | | Shortcut: next round is dogs, current round ends now |
| `vd_boss_spawn` | | Shortcut: spawn a boss now |
| `vd_boss_status` | | Shortcut: print state |

## Ideas

See [`IDEAS.md`](IDEAS.md) for the backlog, each with the balance cost it would need.

## Development

The stock scripts come from `plutoniummod/t5-scripts`. They are not committed here. Static check:

```
python tools/check_gsc.py <flat folder of stock .gsc> scripts/sp/zom/*.gsc
```

`replacefunc` is reported as unknown because it is a Plutonium built-in that the stock code does not
use. This is expected.
