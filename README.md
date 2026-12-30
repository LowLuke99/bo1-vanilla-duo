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
| 23 | Rebuild: 8 playstyle classes, round-break upgrade shop, single-button controls | `vd_classes.gsc` + every HUD file | v1.1; its menus were still blank, see goal 24 |
| 24 | Menu text fix: every HUD string is a plain `"..."` string | every HUD file | v1.1.2, class picker and class HUD seen on screen (solo, Kino) |
| 25 | Shop fits on screen: 8 HUD elements instead of 17, class HUD steps aside, AMMO works with the starting pistol | `vd_classes.gsc`, `vd_rounds.gsc` | v1.1.2, tested with bots, new layout not seen on screen yet |
| 26 | 7 new bosses by round, boss health bar, bosses without dog rounds late | `vd_bosspower.gsc`, `vd_boss.gsc` | v1.4, tested with bots |
| 27 | 4 new classes: Engineer, Pyromancer, Gambler, Timekeeper | `vd_classes2.gsc` | v1.4, tested with bots |
| 28 | Gun Buddy, Wild Drops, Fiends, Blood Moon | `vd_buddy.gsc`, `vd_wild.gsc`, `vd_fiends.gsc`, `vd_bloodmoon.gsc` | v1.4, tested with bots |

**v0.8 was played to round 28 (2026-12-18): bosses felt hard but fair; menu text was invisible. The v0.9 font change and the v1.1 precaching did not fix it. v1.1.2 uses plain strings, which the game does draw.**

**Not tested in game yet (v0.8):** everything in goals 11-15, plus the new kit picker. It passes the
static checker (`tools/check_gsc.py`, 0 errors, now also checking argument counts) against the
stock T5 scripts, but no one has loaded it in Plutonium. See "Testing v0.8" below for a 15-minute
check. Exact numbers: [`STATS.md`](STATS.md).

## Get the newest build on your PC

The release zip is still v0.7.1, from before the classes and the shop. For the newest build use the
`main` branch:

- **With git:** `git pull` on `main`.
- **Without git:** on GitHub press **Code > Download ZIP** and unzip it.

Then double-click `Install Vanilla+ Duo.bat` in that folder. In game the top-left message says
**Vanilla+ Duo v1.4 loaded**.

**Just play: no console commands needed.** The mod starts on its standard balance (`vd_hard 0`,
everything on), aimed at a duo that reached round 37: elites from round 20, and it gets hard from
round 30 on. Only the host installs it; your friend joins as normal. Test commands
(`vd_points`, `vd_tg_solotest`, ...) last until the game is closed, so restart Plutonium after testing.

## Install (host PC)

Download: https://github.com/LowLuke99/bo1-vanilla-duo/releases/latest/download/VanillaPlusDuo.zip
(`package.ps1` builds it into `dist/`).

1. Double-click `Install Vanilla+ Duo.bat`. It copies `vd_*.gsc` into
   `%LOCALAPPDATA%\Plutonium\storage\t5\scripts\sp\zom\`. It moves my other
   mods, OVERDRIVE (`od_*.gsc`) and FINAL NOTICE (`fn_*.gsc`), to `storage\t5\scripts_disabled\`,
   because two mods at once would fight. FINAL NOTICE's installer does the same the other way, so
   the last installer you ran decides which mod you play.
2. Start Plutonium, then Black Ops (T5), then Zombies, then a map.
3. About 5 seconds after spawning you see `Vanilla+ Duo loaded` top-left.

To remove: `Uninstall Vanilla+ Duo.bat`. To also bring OVERDRIVE back, run
`powershell -ExecutionPolicy Bypass -File uninstall.ps1 -RestoreOverdrive`.

## New in v1.4: bosses, classes, Gun Buddy, Wild Drops, Fiends, Blood Moon

Every part is tested with bots on a hidden server. Not seen on a real screen yet.

**10 bosses.** Which one comes depends on the round, never the same one twice in a row. A health bar
at the top shows its name. From round 15 a boss also comes when the last one was 3 rounds ago, even
without dogs, and has 5% more health per round (at most 2x). Boss powers never down you by
themselves; only its hits do.

| Boss | Rounds | Power | What to do |
|---|---|---|---|
| BRUTE | 1-22 | body shots do half | aim for the head |
| STALKER | 1-22 | hidden until it is hurt | listen, shoot first |
| SPLITTER | 1-27 | 4 more come when it dies | kill it with room around you |
| LEAPER | 8+ | jumps onto the red mark under you | move off the mark |
| PYRO | 8+ | the ground burns behind it | do not run in circles |
| TEMPEST | 12+ | calls lightning on red marks | stay off the marks |
| NECROMANCER | 14+ | raises zombies; with 3 alive it takes half damage | kill those first |
| WARDEN | 20+ | shield for 9 s (blue bar) | knife it or blow it up |
| LEECH LORD | 20+ | drains players close to it and heals | keep your distance |
| OVERLORD | 28+ | 3 phases with 3 random powers from this list | also the final boss of the arena |

**4 new classes** (12 in total), each with tracks, a capstone and an ability on double-tap [JUMP].

| Class | Strength | Drawback | Ability | Capstone |
|---|---|---|---|---|
| ENGINEER | starts with a Gun Buddy, buddies do 1.5x | own guns 0.8x | SENTRY: a fast gun that holds a spot | TWIN BUDDY: a second one |
| PYROMANCER | bullets set zombies on fire | bullets 0.8x | INFERNO: a ring of fire around you | HELLWALKER: zombies near you catch fire |
| GAMBLER | every hit rolls up to 2x | bad rolls do 0.5x | ROLL THE DICE: a wild drop, points, Max Ammo or bad luck | ALL IN: 5 in 100 hits do 10x |
| TIMEKEEPER | a hit on you slows the zombies around you | guns 0.9x | TIME STOP: zombies freeze for 6 s | PARADOX: once a round a killing hit is undone |

**Gun Buddy.** A gun that floats next to you and shoots by itself. 4 levels in the upgrade shop: 2500,
5000, 9000, 14000 points from round 3, 8, 14, 20. Level 4 also fires rockets. Bleeding out costs one level.

**Wild Drops.** 2.5 in 100 kills, at most 2 a round, for both players: GUN ROULETTE (a new packed gun
every few seconds), TIME FREEZE (one hit shatters a zombie), GROUND SLAM (jump to send a shockwave),
GUN SWARM (4 guns circle you).

**Fiends.** From round 6, at most 2 at once: BOMBER (blows up next to you), SHOCKER (teleports), THIEF
(steals 500 points; kill it to get them back with extra).

**Blood Moon.** Round 10 and every 8th after it: red screen, sprinting zombies with 25% more health,
lightning on red marks. Nobody bleeds out: 1500 points each and a Max Ammo.

LOW GRAVITY is no longer in the random mutators.

| Setting | Default | |
|---|---|---|
| `vd_boss_bar` | 1 | boss health bar |
| `vd_boss_late` / `vd_boss_every` | 15 / 3 | extra bosses without dogs: from this round, every so many rounds |
| `vd_buddy` / `vd_buddy_power` | 1 / 1 | Gun Buddy on, damage scale |
| `vd_wild_chance` | 2.5 | Wild Drops per 100 kills (0 = off) |
| `vd_fiend_round` | 6 | first round with Fiends (99 = off) |
| `vd_bloodmoon`, `vd_bm_start`, `vd_bm_every` | 1, 10, 8 | Blood Moon |

Try one now, in the host console: `vd_boss_kind warden`, `vd_wild_give swarm`, `vd_fiend_spawn thief`,
`vd_buddy_give 4`, `vd_bm_next 1`.

## Small arena, relic guns, Pack-a-Punch effects (v1.3)

Tested with bots on a hidden server. Not seen on a real screen yet.

**Small arena (Kino).** The host is asked at the start: SMALL ARENA or FULL MAP ([FIRE] switches,
[USE] picks, no pick in 20 seconds = arena). The arena is the theater, the stage and the dressing
room. Power is on, all five perk machines, the box and the Pack-a-Punch are inside, and the other
doors stay shut. At round 20 the **final boss** comes, an OVERLORD with 2.5x the health of a normal boss. Beating it
pays 10000 points each, and the game goes on.

**Perk shuffle.** The perk machines trade places every game, on the full map too.

**Relic guns.** 4 in 100 box spins, or buy one at its glowing spinning stand from round 8.

| Relic | Gun | Price | Power | Stand |
|---|---|---|---|---|
| STORMCALLER | Commando | 9000 | hits jump to 4 zombies close by | theater, lobby end |
| WIDOWMAKER | L96A1 | 8000 | one shot goes through the whole line | stage, left side |
| DRAGON | SPAS-12 | 8000 | burns everything in front of you | dressing room |
| SINGULARITY | China Lake | 12000 | lures the horde to one spot, then blows it up | dressing room |

Pack-a-Punch keeps the power. If you lose the gun, the relic is gone. Bosses keep their damage caps.

**Pack-a-Punch effects.** Every packed gun except wonder weapons rolls FIRE (burns a group), FROST
(slows a group for 4 seconds) or SHOCK (jumps to 3 more). A repack rolls it again.

| Setting | Default | |
|---|---|---|
| `vd_arena` | ask | `1` always arena, `0` never |
| `vd_shuffle` | 1 | `0` = perk machines stay put |
| `vd_final_round` | 20 | round of the final boss |
| `vd_relics` | 1 | `0` = no relics |
| `vd_relic_chance` | 4 | relics per 100 box spins |
| `vd_relic_round` | 8 | first round the stands sell |
| `vd_relic_power` | 1 | strength of all relic powers |
| `vd_papfx_chance` | 20 | effect chance per 100 hits (0 = off) |

Quick look, in the host console: `vd_relic_give storm` (or `widow`, `dragon`, `singularity`).

## Classes and the upgrade shop (v1.1)

`vd_classes.gsc`. v1.1 replaces the old kits, kit XP, prestige and gun kits with **playstyle
classes** (8 here, 4 more in v1.4). Each one has a strength, a drawback, 3 upgrade tracks (3 tiers each) and a late
**capstone**. You buy upgrades with normal points.

**Controls: single buttons only, nothing held together.**

| Menu | When | Buttons |
|---|---|---|
| Class picker | first spawn, 60 s | [FIRE] next, [AIM] back, [USE] pick |
| Upgrade shop | opens by itself at **every round break**, 20 s | [FIRE] down, [AIM] up, [USE] buy, [MELEE] close |

The shop is a scrolling list: your points at the top, then the selected row, big and yellow, between
the one above and the one below. Your 3 class tracks (with the tier you own) come first, then the
capstone, then supplies. White rows you can buy now, red rows cost more than you have, grey rows are
locked or done. Under the list: what the selected item does and its price (or the round it unlocks).

While a menu is open your weapons are put away (no accidental shots) and zombies ignore you. The
top right shows your class, each track with its tier (dim = not bought) and the capstone once owned;
it disappears while a menu is open.
`vd_text_feed 1` (default) also prints the menu text in the kill feed as a backup.

| Class | Strength | Drawback | Tracks (3 tiers each) | Capstone (round 20) |
|---|---|---|---|---|
| VANGUARD | 175 HP; each zombie within ~5 m cuts damage taken 6% (max 30%) | 0.9x speed, guns 0.75x past 25 m | PLATING +25 HP; BRUISER +1x knife, knife kills heal 10; RETALIATE hits blast nearby zombies (20% of zombie HP per tier) | UNBREAKABLE: once a round a killing hit leaves you at 1 HP |
| MARKSMAN | headshots 1.5x, headshot kills +20 points | body shots 0.75x | DEADEYE +0.25x headshots; BOUNTY +20 points; COLLATERAL headshot kills blast neighbours | EXECUTIONER: 15% headshot one-hit kill (normal zombies only) |
| BERSERKER | knife kills a normal zombie in 5 hits on any round, knife kills heal 15 | guns 0.8x | BUTCHER 4/3/2 hits; BLOODLUST +10 heal + speed burst; FRENZY +30 points | CLEAVE: knife hits strike every zombie next to you |
| GUNNER | automatic guns 1.3x, 3% reserve back every 10 s | pistols, shotguns, snipers, semi-autos 0.75x | FIREPOWER +0.15x; BANDOLIER +4% reserve per tier; PIERCING +0.2x vs bosses/elites | BOTTOMLESS: every 15th kill refills the magazine |
| DEMOLITION | explosives 1.5x, no self damage, +1 grenade a round | bullets 0.8x | BLAST +0.25x; SUPPLY +1 grenade (max 4) + 15% launcher ammo a round; CHAIN 15% per tier explosive kills explode again | OVERPRESSURE: explosives +0.03x per round (max +0.9x) |
| MEDIC | free Quick Revive (+500; +1000 if the map has none), heal aura for your partner | guns 0.85x | AURA stronger + wider; RESCUER revive = points + safe time for both; SECOND WIND self-revive every 9/6/3 rounds | LAZARUS: once a round your downed partner gets up after 6 s |
| BANKER | +1000 start, earn 1.2x points | going down costs 10% of your points, guns 0.9x | INTEREST +0.1x; PAYDAY 15 x round per tier at round start; SALVAGE kills can drop power-ups (2 a round) | DIVIDENDS: partner gets 0.2x of what you earn |
| SKIRMISHER | 1.15x speed | 90 HP, takes 1.15x damage | STRIDE +0.05x speed; DODGE 8% per tier; ADRENALINE 1.3x speed for 2/3/4 s when hit | AFTERIMAGE: under 30% HP zombies lose you for 3 s (45 s cooldown) |

**Abilities (v1.1.1).** Every class has one active ability: **double-tap [JUMP]** (two presses
within 0.35 s). Free, but on a long cooldown; the class HUD shows it green when ready and counts
the seconds down when not. `vd_ab_cd` scales every cooldown, `set vd_ab_ready 1` recharges them.

| Class | Ability | Cooldown |
|---|---|---|
| VANGUARD | BULWARK: take only 0.3x damage for 10 s | 90 s |
| MARKSMAN | DEAD SHOT: every bullet counts as a headshot for 10 s | 90 s |
| BERSERKER | RAMPAGE: knife one-hits normal zombies + 1.3x speed for 10 s | 90 s |
| GUNNER | LOCKDOWN: endless magazine + 1.25x damage for 12 s | 90 s |
| DEMOLITION | BARRAGE: 6 explosions (1.5x zombie health each) where you aim | 100 s |
| MEDIC | SANCTUARY: revive your partner anywhere, full heal, 3 s ignored | 150 s |
| BANKER | BUYOUT: a random power-up drops in front of you | 120 s |
| SKIRMISHER | VANISH: zombies lose you + 1.5x speed for 5 s | 75 s |

Buffs in v1.1.1: DODGE 10/20/30 in 100, CHAIN 20/40/60 in 100, EXECUTIONER 20 in 100, SALVAGE
1.5/3/4.5 in 100 (max 3 a round), RETALIATE every 1 s, ADRENALINE 2/3/4 s.

**Prices (v1.2).** Tiers open at round 1 / 8 / 15. Damage and survival tracks (PLATING, DEADEYE,
COLLATERAL, BUTCHER, FIREPOWER, BLAST, CHAIN, SECOND WIND, INTEREST, DODGE) cost 1250 / 3000 / 6500,
all others 750 / 2000 / 4500. Capstone 9000 at round 20. `vd_up_cost` scales every upgrade price.
Each break one random item is the **deal of the round**, 30% off. The shop only opens when you can
afford something. It also sells:

| Item | Price | Opens |
|---|---|---|
| AMMO (gun in your hands, not wonder weapons) | 750 + 50 x round | any round |
| PERK (random perk you don't have) | 4000, +1500 per one bought | round 10 |
| 3RD GUN SLOT (rest of the game) | 8000 | round 15 |
| PERK SLOT (the machines sell you one more than 4; one slot on Kino) | 3000, +2000 per one bought | round 5 |
| BONUS PERK (Stamin-Up, then PHD Flopper; no icon, kept for the rest of the game) | 5000, then 8000 | round 10 |

**Balance.** Every tier you own counts: zombie health goes up `vd_kit_zhp`% (1.5) per average
upgrade level above 1 at each round start, and the boss and bounty scale the same way. Challenge and
elite rewards now pay points (10 per old XP point).

| Dvar | Default | What |
|---|---|---|
| `vd_classes` | 1 | Classes on/off, read at map start |
| `vd_class_time` | 60 | Picker seconds |
| `vd_shop_time` | 20 | Shop seconds |
| `vd_up_cost` | 1 | Upgrade price scale |
| `vd_kit_zhp` | 1.5 | Zombie health % per average upgrade level above 1 |
| `vd_text_feed` | 1 | Also print menu text in the kill feed |
| `vd_kit_pts` | | Shortcut: give every player N points |
| `vd_kit_status` | | Shortcut: print every class and its tiers |

**Why the menus were empty before v1.1.2:** `&"..."` looks a name up in the game's own text files. For
custom text there is nothing to find, and the game draws nothing, precached or not. Plain `"..."`
strings draw fine in `SetText` and in `.label`, so all menu text uses those. Only the game's own
references, such as `&"ZOMBIE_ROUND"`, may use `&`. `tools/check_gsc.py` fails on anything else.

**HUD limit:** the game draws 31 HUD elements per player and silently drops the rest. The stock HUD
uses 12, each perk 1. Elements with `alpha = 0` count as well, so destroy what is not shown. The
`archived` trick from multiplayer (a second list of 31) does not exist in the zombies exe.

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

`vd_bounty.gsc`. From round `vd_bounty_round` (25), stand next to the Mystery Box, **hold [MELEE]** for
1.5 s to pay `vd_bounty_cost` (3000) for one bounty zombie. [USE] is not used (it would spin the box). A hint with the price shows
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
| LOW GRAVITY | jump higher, fall slower. Only with `vd_mut_next lowgrav` since v1.4 |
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

## Guns (v0.9, class bonuses moved to vd_classes in v1.1)

`vd_guns.gsc`.

- **Repack.** At the Pack-a-Punch machine, hold [USE] with a Pack-a-Punched gun (not a wonder weapon)
  to pack it again. PaP II / III / IV / V: +50% damage per tier and a full refill. Tiers open at round
  15 / 20 / 25 / 30 and cost 4000 / 6000 / 8000 / 10000. A "PaP III" badge shows above your ammo. The
  tier belongs to that gun: swap or lose the gun and the tier is gone.
- **Late-game gun buff.** From round 15 every normal gun (not wonder weapons) does +2% damage per
  round, up to +50% at round 40.
- **3rd gun slot.** Bought in the round-break shop (8000, round 15+): you carry 3 guns for the rest
  of the game (the Mule Kick flag, no machine needed). Going down keeps the 3rd gun: it comes back on revive.
  Bleeding out loses it like every gun.
- Bosses, the bounty and elites still cap or halve damage after these bonuses.

## Testing v1.1 (host, solo is fine)

1. Top-left: **Vanilla+ Duo v1.4 loaded**. Picker shows **words**: class name, green strength, red
   drawback, 3 blue tracks, pink capstone, countdown. [FIRE]/[AIM] flip classes, [USE] picks.
   If the box is still empty, read the kill feed (bottom left): it prints the same text. Tell Claude.
2. Top right: your class name and 3 track lines ending in TIER 0 (dim).
3. `set vd_kit_pts 20000`, finish round 1: the UPGRADE SHOP opens by itself. Buy tier 1 of a track:
   BOUGHT!, then LOCKED UNTIL ROUND 8. [MELEE] closes it; top right now says TIER 1 (bright).
4. `set vd_kit_status 1` prints your class and tiers.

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

**Boss types** (v0.8, `vd_boss_types`; 7 more since v1.4, see the top).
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

It also fails on custom `&"..."` text, which the game never draws.

```
python tools/tour.py <output folder> --hidden
python tools/tour.py <output folder>
```

Both play through the class picker and the round-break shop by themselves, on a private copy of the
Plutonium folder, so the installed scripts stay as they are. `--hidden` opens no window. Two bots play,
and it checks for script errors and that both get a class and the shop. It passes even when the menus
are blank. The second one opens the real game in a small
muted window and saves a screenshot of every menu page. Do not use the PC while it runs; it closes the
game if you touch the mouse or keyboard.
