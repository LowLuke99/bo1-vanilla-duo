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
| 5 | Starting class per player: Medic, Gunner, Tank, Scavenger | `vd_class.gsc` | built, untested in game |
| 6 | Random round twist every 5 rounds | `vd_twist.gsc` | built, untested in game |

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
spawn point with its remaining health. It drops a Max Ammo on death. Ascension's monkey rounds are
not hooked: the Max Ammo drop lives in the map-only monkey script.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_boss` | 1 | Goal 4 on/off. 0 before the map loads = stock dog rounds. |
| `vd_boss_hp` | 10 | Boss health multiplier |
| `vd_boss_tgcap` | 0.15 | Max share of max health per Thunder Gun blast |
| `vd_boss_dogs` | | Shortcut: next round is dogs, current round ends now |
| `vd_boss_spawn` | | Shortcut: spawn a boss now |
| `vd_boss_status` | | Shortcut: print state |

## Goal 5 - Starting class

A few seconds after a player first spawns, a menu shows four classes. AIM (ADS) moves to the next
class, JUMP locks it in. When the `vd_class_time` countdown ends the highlighted class is locked
in. Works with any player count; the friend needs nothing installed (GSC runs on the host).

- **Medic**: revives take `vd_class_medic` x the time (default 0.5, stacks with Quick Revive).
  Hook: `replacefunc` on `maps\_laststand::revive_do_revive`, stock body with the time scaled.
- **Gunner**: gets an SMG next to the M1911: the first of AK-74u, MP5K, MP40, M14 that the map
  includes. Given again after a bleed-out respawn. Never pushes a player past two guns.
- **Tank**: `vd_class_tank_hp` extra max health (default +100: 200 base, 260 with Juggernog). A
  watcher re-applies it after Juggernog, losing Juggernog and last stand.
- **Scavenger**: `vd_class_scav_start` points once at pick (default 500), and
  `vd_class_scav_mult` x the points from `player_add_points` (hits, kills, repairs, powerups;
  default 1.25, rounded up to 5). Refunds and other direct score changes are not boosted. Hook:
  `replacefunc` on `maps\_zombiemode_score::player_add_points`, stock body plus the bonus.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_class` | 1 | Goal 5 on/off. 0 before the map loads = stock. |
| `vd_class_time` | 30 | Seconds to pick |
| `vd_class_medic` | 0.5 | Medic revive time multiplier |
| `vd_class_tank_hp` | 100 | Tank extra max health |
| `vd_class_scav_start` | 500 | Scavenger one-time bonus points |
| `vd_class_scav_mult` | 1.25 | Scavenger earned points multiplier |
| `vd_class_pick` | | Shortcut: open the menu again for every player |
| `vd_class_status` | | Shortcut: print every player's class and health |

## Goal 6 - Round twist every 5 rounds

Rounds 5, 10, 15 ... get one random twist for that round (never the same one twice in a row). If
the round is a dog round, the twist moves to the next round. Only plain zombies (`animname`
`zombie`) are changed: dogs, the boss and map special enemies are not. When the round ends
everything is put back; a Double Points or Insta-Kill powerup that is still running keeps running.
No `replacefunc`.

| Twist | Effect |
|-------|--------|
| `sprint` | Every zombie sprints (crawlers keep crawling) |
| `glass` | Zombies have half health |
| `iron` | Zombies have 1.5x health; every player standing at round end gets `vd_twist_payday` points |
| `double` | Double points all round |
| `insta` | Insta-kill all round (the boss stays immune) |
| `supply` | A Max Ammo drops at a random player |

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_twist` | 1 | Goal 6 on/off |
| `vd_twist_every` | 5 | A twist every N rounds |
| `vd_twist_payday` | 1000 | Iron Zombies points per surviving player |
| `vd_twist_now` | | Shortcut: start a twist now (a name above, or `random`) |
| `vd_twist_status` | | Shortcut: print state |

## Development

The stock scripts come from `plutoniummod/t5-scripts`. They are not committed here. Static check:

```
python tools/check_gsc.py <flat folder of stock .gsc> scripts/sp/zom/*.gsc
```

`replacefunc` is reported as unknown because it is a Plutonium built-in that the stock code does not
use. This is expected.
