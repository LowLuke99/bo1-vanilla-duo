# Ideas backlog

Not built yet. Rule for every idea: if it makes us stronger, it ships with a cost that pushes back.
GSC-only (no new models, sounds or menus) unless marked.

## Kits

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Kit ultimates | Each kit charges one ability from kills (about 40 kills), fired with [MELEE]+[USE] held. Tank: 5 s no damage. Speedy: 3 s zombies ignore you. Medic: revive the teammate from anywhere. Banker: next box spin half price. Gunner: 10 s no reload (refill clip). Berserker: 8 s knife one-shots (not the boss). | Charge resets if you go down; one use per round; boss rounds charge half speed. |
| Mastery (after level 10) | Extra XP fills a "mastery" bar; each fill gives +1% of the kit's main stat, up to +10%. | Each mastery also adds +0.5% zombie health on top of `vd_kit_zhp`. |
| Kit swap | Swap kit once per game at the box for 2500 points; upgrades reset, level kept. | Costs points and resets your ranks, so it's a comeback tool, not a free respec. |
| Duo synergy | Bonus when the two kits fit: Tank + Medic (aura heals Tank 50% more), Gunner + Banker (Share also pays ammo), Speedy + Berserker (both get the speed burst on a knife kill). | Synergy only while within 600 units of each other, so splitting up to train loses it. |
| Bleed-out penalty | Bleeding out (not revived) loses 25% of the XP toward your next level. | It's the cost; makes Medic more valuable. |

## Boss

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Boss types | Pick one per dog round: **Brute** (slow, 1.5x health, only takes 50% from the body: aim for the head), **Stalker** (fast, 0.7x health, goes invisible-ish: no glow until hit), **Splitter** (on death spawns 4 crawlers before the Max Ammo drops). | Each type is a different skill check; Max Ammo stays the reward. |
| Boss streak | Each boss killed this game: +1x health on the next, but it also drops one extra power-up (Double Points / Insta-Kill / Carpenter at random). | Harder fight, better loot. Keeps the "ammo after dogs" challenge growing. |
| Boss kit point | First boss kill of the game gives each player +1 upgrade point. | Only the first one, and the boss already scales with kit level. |
| Boss timer | If the boss lives longer than 90 s it enrages (+25% speed). | Stops kiting it forever to farm the round. |

## Rounds and pacing

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Ready-up skip | During the round break, both players hold [USE] to start the next round right away. | None needed; it only saves time. |
| Round skip vote (mid game) | Both players stand still holding [USE] for 3 s between rounds to jump +2 rounds for 600 points each. | Zombies jump 2 rounds of health; points are lower than playing them out. |
| Round challenges | Some rounds roll a challenge: "headshots only", "no box", "knife the last zombie". Finishing gives +30 kit XP. | Optional; failing costs nothing but the bonus. |
| Elite zombies (round 15+) | 1 in 20 zombies is armored: glow, 3x health, slower. | This is itself a balance cost for kit levels; could replace part of `vd_kit_zhp`. |
| Difficulty dial | One dvar `vd_hard 0-3` scales zombie health, boss health and kit XP together. | Lets us tune the whole mod in one place. |

## Weapons

| Idea | What it does | Balance cost |
|------|--------------|--------------|
| Goal 3: stronger PaP | Pack-a-Punched M16, AK-74u, MP5K do 2x damage. | Already planned. Gunner's Firepower stacks on it, so maybe cap Gunner at 2 ranks of Firepower with PaP'd guns. |
| Wall-buy ammo discount | Banker pays 25% less for wall ammo. | Banker loses Share rank 3 (or this replaces Payday). |
