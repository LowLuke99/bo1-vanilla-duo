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
| 11 | Kit prestige P1-P5 after level 10 (Mastery upgrade) + points shop in the kit menu | `vd_classes.gsc` | v0.8, untested in game |
| 12 | Duo synergy between kit pairs + bleed-out XP penalty | `vd_classes.gsc` | v0.8, untested in game |
| 13 | Boss types (Brute / Stalker / Splitter), boss streak, enrage timer | `vd_boss.gsc` | v0.8, untested in game |
| 14 | Elite zombies from round 20 (armored, burning head and chest) + `vd_hard` difficulty dial | `vd_elites.gsc` | v0.8, untested in game |
| 15 | Round challenges with a streak bonus from round 10 | `vd_challenges.gsc` | v0.8, untested in game |
| 16 | Menu text fix: HUD text used the `objective` font, which BO1 Zombies doesn't draw (dark box, no words); now `default` and bigger | all | v0.9, untested in game |
| 17 | 6 gun kits (Marksman, Breacher, Heavy, Operator, Demolition, Gunslinger), 45 s picker with countdown, zombies ignore you while picking | `vd_classes.gsc`, `vd_guns.gsc` | v0.9, untested in game |
| 18 | Repack at Pack-a-Punch (PaP II-V), late-round buff for normal guns | `vd_guns.gsc` | v0.9, untested in game |
| 19 | 3rd gun slot when your kit reaches level 10 | `vd_guns.gsc` | v0.9, untested in game |
| 20 | Map Remix on any stock map: rift pads, hot zone, supply drops | `vd_remix.gsc` | v1.0, untested in game |
| 21 | Round mutators (7 one-round twists) from round 6 | `vd_mutators.gsc` | v1.0, untested in game |
| 22 | Kill streaks (30/60/100 kills untouched) + golden zombie from round 8 | `vd_fun.gsc` | v1.0, untested in game |

**v0.8 was played to round 28 (2026-12-18): bosses felt hard but fair; menu text was invisible, fixed in v0.9.**

**Not tested in game yet (v0.8):** everything in goals 11-15, plus the new kit picker. It passes the
static checker (`tools/check_gsc.py`, 0 errors, now also checking argument counts) against the
stock T5 scripts, but no one has loaded it in Plutonium. See "Testing v0.8" below for a 15-minute
check. Exact numbers: [`STATS.md`](STATS.md).

## Get the newest build on your PC

The release zip is still v0.7.1. To play v0.8 now, take the branch `lp/nifty-rubin-xtjat4`:

- **With git:** `git fetch origin` then `git checkout lp/nifty-rubin-xtjat4` and `git pull`.
- **Without git:** on GitHub switch the branch dropdown to `lp/nifty-rubin-xtjat4`, then
  **Code > Download ZIP** and unzip it.

Then double-click `Install Vanilla+ Duo.bat` in that folder. In game the top-left message says
**Vanilla+ Duo v0.8 loaded**.

**Just play: no console commands needed.** The mod starts on its standard balance (`vd_hard 0`,
everything on), aimed at a duo that reached round 37: elites from round 20, and it gets hard from
round 30 on. Only the host installs it; your friend joins as normal. Test commands
(`vd_points`, `vd_tg_solotest`, ...) last until the game is closed, so restart Plutonium after testing.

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

`vd_classes.gsc`. Each player picks a kit when they first spawn. The picker shows one kit at a time
("2 / 12"): its name, a green line for what's good, a red line for what's bad, a blue line with the
guns it likes, and what it upgrades. [FIRE] next, [AIM] back, [USE] pick. Zombies ignore you while
the picker is open. After `vd_class_time` seconds (default 45, countdown on screen) the kit on screen
is used.

| Kit | Strength | Drawback | Upgrades (3 ranks each) |
|-----|----------|----------|-------------------------|
| Tank | 150 max health (Juggernog adds +50 on top) | 10% slower | Plating +15 health, Iron Hide -5% damage taken, Brawler +50% knife damage |
| Speedy | 15% faster | Takes 10% more damage | Sprinter +4% speed, Dodge 8% chance to ignore a zombie hit, Adrenaline speed burst when hit (1.5/2.5/3.5 s) |
| Medic | Quick Revive + 500 points (no QR machine: +1000 points) | Deals 10% less damage | Healing Aura (teammates within 350 units +4 hp/s per rank, Medic +2), Rescuer (+150 pts per rank on a revive, zombies ignore both players 1.5 s per rank), Second Wind (self-revive 4 s after going down, refills every 9/6/3 rounds) |
| Banker | +1000 points, +20% on every point earned | Loses 10% of points when downed | Interest +10% points, Payday +10 x round number at each round start, Share teammates get 10% of what the Banker earns |
| Gunner | +10% bullet damage | 80 max health | Firepower +8% bullet damage, Deadeye +15% headshot damage, Bandolier every 15 s refills 4% of the held gun's reserve (not wonder/limited weapons) |
| Berserker | +50% knife damage, every kill heals 5 hp | 75 max health | Bloodlust kills heal +6, Rage +15% damage while under half health, Rampage knife kills give +40 pts and a speed burst |
| Marksman | Semi-auto rifles and snipers +40% | Full-auto guns -15% | Steady +15%, Headhunter semi-auto headshot kills +30 pts, Concussion headshot kills blast nearby zombies (140 units, 25% of round health per rank) |
| Breacher | Shotguns +40% | Other guns -10% | Buckshot +15%, Shell Saver kills put 1 shell per rank back, Knockdown kills blast nearby zombies (110 units, 20% per rank) |
| Heavy | Machine guns +35%, -10% damage taken holding one | 5% slower | Suppression +12%, Belt Fed held MG refills 5% reserve per rank every 10 s, Stand Firm -6% damage taken per rank holding an MG |
| Operator | SMGs +30%, 8% faster holding one | 90 max health | Rapid +10%, Scavenge SMG kills 8% per rank to refill the clip, Hustle +3% speed per rank holding an SMG |
| Demolition | Explosives +40%, your own blasts never hurt you | Bullets -10% | Blast +15%, Supply round start refills grenades and +10% launcher ammo per rank, Chain Reaction explosive kills 10% per rank to explode again |
| Gunslinger | Pistols +60% | Other guns -10% | Quickdraw +20%, Trick Shot pistol headshot kills hit the nearest zombie (30% of round health per rank), Last Stand +40% damage per rank while downed |

Gun-kit bonuses and abilities live in `vd_guns.gsc`. Ability blasts never hurt players. Mastery (P1-P5):
Deadly +8%, Point Blank +8%, Hailstorm +6%, Tempo +6%, Shockwave +8%, High Noon +10%.

**Kit levels.** Kills give kit XP (1 per kill, +25 for everyone when the boss dies, 8 per round
skipped by `vd_rounds`). Levels 2 to 10 need 20, 50, 100, 170, 260, 380, 530, 720, 950 XP in total
(about round 25-28 in a duo game). Each level gives one upgrade point; 9 points max a kit. The
menu opens by itself in the round break when you have points, or press [MELEE] and [USE]
together: [MELEE] next, [USE] buy. Top right shows your kit, level, kills to the next level,
prestige, and "UPGRADE READY".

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
| `vd_prestige` | 1 | Prestige after level 10 on/off |
| `vd_prestige_xp` | 200 | XP for P1 |
| `vd_prestige_step` | 75 | Each next prestige needs this much more |
| `vd_prestige_zhp` | 2 | Extra % zombie health per average prestige |
| `vd_prestige_dmg` | 3 | % more damage zombies do to you per prestige |
| `vd_bleed_penalty` | 50 | % of progress lost on bleed-out (0 = off) |
| `vd_shop` | 1 | Shop in the kit menu on/off |
| `vd_synergy` | 1 | Duo synergy on/off |
| `vd_synergy_range` | 600 | Units between players for synergy |
| `vd_kit_xp` | | Shortcut: give every player N kit XP (1200 = P1) |
| `vd_kit_status` | | Shortcut: print kits, levels, prestige and upgrades |

**Prestige (after level 10).** Kill XP keeps going: P1 needs `vd_prestige_xp` (200) more XP, each
next prestige 75 more (200, 275, 350, 425, 500; 1750 XP for P5, about round 36-42 in a duo game).
Each prestige gives one point for the kit's **Mastery** upgrade (blue in the menu, 5 ranks):

| Kit | Mastery (per rank) |
|-----|--------------------|
| Tank | Bulwark +10 max health |
| Speedy | Slipstream +2% move speed |
| Medic | Triage aura +50 range; +1 hp/s at ranks 2 and 4 |
| Banker | Compound +5% points |
| Gunner | Overkill +4% bullet damage |
| Berserker | Frenzy +10% knife damage, kills heal +2 |

There are no ultimates (cut in v0.8: they made the late game too easy).

**Shop.** The same menu ([MELEE]+[USE], any time) lists the shop after your upgrades:

| Item | What you get | Price |
|------|--------------|-------|
| AMMO | refills the held gun's reserve (not wonder / box-limited guns) | 1000 + 50 x round, +250 per one bought |
| TRAINING | 10 + round number kit XP (2 per round, not when fully maxed) | 1000 + 50 x round, +500 per one bought |
| MYSTERY PERK | a random perk from this map's machines you don't have (power on) | 2500 + 50 x round, +1500 per one bought |
| INSURANCE | your next bleed-out costs no kit XP (one at a time) | 1500 + 50 x round |

Nothing is charged if the item can't be used (full ammo, every perk owned, and so on).

**Prestige costs.** Prestige levels count as kit levels for every balance rule (P3 at level 10
counts as 13), so zombies, the boss and the bounty keep scaling. On top of that, zombie health
gets `vd_prestige_zhp` (2%) per average prestige, and every prestige you have makes zombie hits
on **you** `vd_prestige_dmg` (3%) harder (P5 = +15%).

**Bleed-out penalty.** Bleeding out (not revived) loses `vd_bleed_penalty` (50%) of the XP you have
toward your next level or prestige, and ends the challenge streak. You never lose a level.
INSURANCE from the shop skips the XP loss once.

**Duo synergy** (both players within `vd_synergy_range`, 600 units; announced once when both pick):

| Pair | Bonus |
|------|-------|
| Tank + Medic | the Medic's aura heals the Tank 50% more |
| Speedy + Berserker | a knife kill by either gives both a 2 s speed burst |
| Gunner + Banker | each Payday also refills 10% of the Gunner's held gun reserve |
| Tank + Gunner | the Gunner does 5% more bullet damage near the Tank |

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
alive after `vd_lastping_time` seconds, it gets a yellow powerup glow (the boss is green) and each player sees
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

## Elite zombies and the difficulty dial

`vd_elites.gsc`. From round `vd_elite_zstart` (20) some normal zombies spawn as **elites**: they
have a **burning head and chest** the whole time they live (the boss glows green, a bounty red, the
revealed last zombie yellow), never sprint, have `vd_elite_zhp` (3) x the round's health and
are armored: gun and explosive hits to the body do `vd_elite_body` (50%). Headshots and the knife do
full damage, and Insta-Kill only one-shots them with a headshot or the knife. Killing one gives the killer
`vd_elite_points` (100) points and `vd_elite_xp` (5) kit XP. Chance per zombie: 4% at round 20,
+1% every 5 rounds, max 15%. Never in dog rounds, never the boss, a bounty or Splitter spawns.

**`vd_hard` 0-3** is one switch for the whole mod. Each step: zombies +15% health, boss and bounty
+25% health, elite chance +2%, kit XP from kills +20%. It works even with `vd_elites 0`.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_elites` | 1 | Elites on/off, read at map start |
| `vd_elite_zstart` | 20 | First round with elites |
| `vd_elite_chance` | 4 | % per zombie at the start round |
| `vd_elite_max` | 15 | % cap |
| `vd_elite_zhp` | 3 | Health multiplier |
| `vd_elite_body` | 0.5 | Share of body damage that gets through |
| `vd_elite_points` | 100 | Points for the killer |
| `vd_elite_xp` | 5 | Kit XP for the killer |
| `vd_hard` | 0 | Difficulty dial 0-3 |
| `vd_elite_spawn` | | Shortcut: next zombie to spawn is an elite |
| `vd_elite_status` | | Shortcut: print state |

## Round challenges

`vd_challenges.gsc`. From round `vd_chal_start` (10), every `vd_chal_every` (3) rounds the team
gets a challenge, shown under the ZOMBIES LEFT counter:

- **HEADSHOTS ONLY**: every zombie a player kills dies to a bullet headshot (trap kills are fine).
- **KNIFE THE LAST ZOMBIE**: the round's last kill is a knife kill.
- **NO MYSTERY BOX**: nobody spins the box.
- **NOBODY GOES DOWN**.
- **BEAT THE CLOCK**: finish the round within 1.2 s per zombie + 30 s (timer on screen).

Finish it: every player gets `vd_chal_xp` (30) + the round number in kit XP, plus
`vd_chal_streak_xp` (10) per challenge finished in a row before it. Fail it, or let a player bleed
out: the streak resets.
Never in dog rounds.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_challenges` | 1 | On/off, read at map start |
| `vd_chal_start` | 10 | First round that can have one |
| `vd_chal_every` | 3 | One every N rounds |
| `vd_chal_xp` | 30 | Base kit XP reward |
| `vd_chal_streak_xp` | 10 | Extra XP per challenge in the streak |
| `vd_chal_next` | | Shortcut: next round gets a challenge |
| `vd_chal_status` | | Shortcut: print state |

## Map Remix (v1.0)

A brand-new map needs the BO1 Mod Tools (not installed). Instead `vd_remix.gsc` remixes whatever stock map
you load, script only, so it is light on the PC. While you play it remembers spots where a player stood on
the ground (450+ units apart) and builds on those, so everything sits on floor you can reach.

| Thing | When | What it does |
|---|---|---|
| Rift pads | from round 6, move every 4 rounds | two green glows far apart; stand on one for half a second to warp to the other; 25 s recharge per player |
| Hot zone | from round 8, new spot every round | red glow; kills you make standing in it pay 20 + round points (40 kills per player per round) |
| Supply drop | from round 10, every 3 rounds | a beacon far from the team; reach it in 60 s for Double Points / Insta-Kill / Carpenter / Nuke (never Max Ammo) |

The bottom of the screen shows the drop or hot zone: metres and AHEAD / LEFT / RIGHT / BEHIND.
Dvars: `vd_remix`, `vd_rift_round`, `vd_rift_move`, `vd_rift_cd`, `vd_hot_round`, `vd_hot_pts`, `vd_hot_cap`,
`vd_drop_round`, `vd_drop_every`; `vd_remix_status 1` prints what it learned.

## Round mutators (v1.0)

From round 6, every 2nd round (not dog rounds, never the same twice in a row), shown at the top in orange.

| Mutator | Effect |
|---|---|
| LOW GRAVITY | jump higher, fall slower (skipped on Moon) |
| SPRINTERS | every zombie runs; kills +10 points |
| HEADHUNTER | bullet headshot kills +50 points |
| OVERCHARGED | your guns +50% damage |
| VAMPIRE | every kill heals 10 health |
| CHAIN REACTION | 20% of deaths explode (hurts zombies only) |
| TOUGH CROWD | zombies take 30% less damage; kills +30 points |

Dvars: `vd_mutators`, `vd_mut_start`, `vd_mut_every`; `vd_mut_next sprint` forces the next round.

## Kill streaks and golden zombie (v1.0)

Kills in a row without getting hit: 30 ON FIRE +250, 60 UNSTOPPABLE +500, 100 UNTOUCHABLE +1000 (every 100 more:
+1000). Any hit or going down resets it. From round 8, once per round, one plain zombie glows gold and sprints:
its killer gets 250 + 25 x round points, and half the time it drops Double Points or Insta-Kill.
Dvars: `vd_fun`, `vd_gold_round`. Delete `vd_fun.gsc` to remove both.

## Guns (v0.9)

`vd_guns.gsc`.

- **Repack.** At the Pack-a-Punch machine, hold [USE] with a Pack-a-Punched gun (not a wonder weapon)
  to pack it again. PaP II / III / IV / V: +50% damage per tier and a full refill. Tiers open at round
  15 / 20 / 25 / 30 and cost 4000 / 6000 / 8000 / 10000. A "PaP III" badge shows above your ammo. The
  tier belongs to that gun: swap or lose the gun and the tier is gone.
- **Late-game gun buff.** From round 15 every normal gun (not wonder weapons) does +2% damage per
  round, up to +50% at round 40.
- **3rd gun slot.** When your kit reaches level 10 you carry 3 guns for the rest of the game (the
  Mule Kick flag, no machine needed). Going down keeps the 3rd gun: it comes back on revive.
  Bleeding out loses it like every gun.
- Bosses, the bounty and elites still cap or halve damage after these bonuses.

## Testing v1.0 (host, solo is fine)

1. Top-left: **Vanilla+ Duo v1.0 loaded**.
2. Walk around the map in round 5. `set vd_remix_status 1`: spots learned should climb.
3. Round 6: "RIFT PADS opened" and two green glows. Stand on one: you warp, then "RIFT PAD recharging".
4. `set vd_mut_next lowgrav`: next round shows the orange MUTATOR line and you jump high.
5. `set vd_hot_round 1; set vd_drop_round 1`: next round a red hot zone and a SUPPLY DROP compass at the bottom.

## Testing v0.9 (host, solo is fine, Kino der Toten)

1. Top-left: **Vanilla+ Duo v0.9 loaded**. The picker must show words now: "PICK YOUR KIT 1 / 12",
   the kit name, green / red / blue lines and a countdown. If it is still a dark box, tell Luke.
2. Pick MARKSMAN. Buy the M14: it should feel much stronger than the MP40.
3. `set vd_kit_xp 950`: "3RD GUN SLOT UNLOCKED". Buy a 3rd gun; go down and get revived: still 3.
4. `set vd_points 50000`, turn the power on, link PaP, upgrade a gun. `set vd_repack_round 1`, hold
   [USE] at the machine: "REPACKED to PaP II" and a badge above the ammo.

## Testing v0.8 (host, solo is fine, Kino der Toten)

1. `set vd_tg_solotest 1; set vd_debug 1` and start the map. Top-left: **Vanilla+ Duo v0.8 loaded**.
2. Check the picker: one kit at a time with "1 / 6", a green good line and a red bad line.
3. Pick a kit. `set vd_kit_xp 1200` gives level 10 + P1: the HUD shows PRESTIGE 1 and UPGRADE READY.
   [MELEE]+[USE]: gold kit upgrades, the blue Mastery, then the shop (green). `set vd_points 50000`
   and buy each shop item; buy AMMO with a full gun and check nothing is charged.
4. `set vd_elite_spawn 1`: the next zombie has a burning head and chest; body shots take longer than headshots, and Insta-Kill only kills it with a headshot or the knife.
   `set vd_elite_status 1` prints the chance.
5. `set vd_chal_next 1`: the next round shows a CHALLENGE line; finish or fail it.
6. `set vd_boss_dogs 1`, kill the dogs: the boss announces its type (BRUTE / STALKER / SPLITTER).
   Kill it; `set vd_boss_status 1` shows `kills 1`. A second boss should say BOSS STREAK 1 and drop an
   extra power-up. Leave one alive 90 s for ENRAGED.
7. `set vd_hard 2` then `set vd_kit_status 1` next round: zombie hp is higher than before.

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

**Boss types** (v0.8, `vd_boss_types`): each boss rolls one.
**Brute**: 1.5x health, runs instead of sprinting, body shots do 50% (headshots and the knife full).
**Stalker**: 0.9x health, no glow until it has lost 25% of its health. **Splitter**: when it dies, 4 sprinting
zombies with 2x the round's health spawn; the Max Ammo drops once they are dead (or after 120 s).
**Boss streak**: each boss killed this game adds `vd_boss_streak_hp` (1x) health to the next (at
most +5x), and
from the second kill on every boss also drops a random Double Points, Insta-Kill or Carpenter.
**Enrage**: alive longer than `vd_boss_enrage` (90 s), it hits twice as hard and takes 25% less
damage. `vd_hard` adds 25% health per step.

| Dvar | Default | Meaning |
|------|---------|---------|
| `vd_boss` | 1 | Goal 4 on/off. 0 before the map loads = stock dog rounds. |
| `vd_boss_hp` | 10 | Boss health multiplier |
| `vd_boss_tgcap` | 0.15 | Max share of max health per Thunder Gun blast |
| `vd_boss_hitcap` | 0.2 | Max share of max health per hit from a player |
| `vd_boss_trapcap` | 0.08 | Max share of max health per trap hit (one per 2 s) |
| `vd_boss_lvl_hp` | 0.5 | Extra health multiplier per average kit level above 1 |
| `vd_boss_types` | 1 | Brute / Stalker / Splitter (0 = plain boss) |
| `vd_boss_streak_hp` | 1 | Extra health multiplier per boss already killed this game |
| `vd_boss_enrage` | 90 | Seconds before it enrages (0 = never) |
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
