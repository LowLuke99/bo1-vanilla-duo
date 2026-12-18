// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 6 starter kits with kit levels and upgrades
//
//  Each player picks a kit when they first spawn. Every kit has a strength,
//  a drawback and 3 upgrades. Kills earn kit XP; every kit level (2..10)
//  gives 1 upgrade point. Each upgrade has 3 ranks, so 9 points max out a kit.
//
//      TANK       150 health, 10% slower
//                   Plating +15 health | Iron Hide -5% damage taken |
//                   Brawler +50% knife damage
//      SPEEDY     15% faster, takes 10% more damage
//                   Sprinter +4% speed | Dodge 8% chance to dodge a hit |
//                   Adrenaline speed burst when hit
//      MEDIC      Quick Revive + 500 points, deals 10% less damage
//                   Healing Aura heals teammates near you |
//                   Rescuer points + zombies ignore you both after a revive |
//                   Second Wind self-revive charge, refills every 9/6/3 rounds
//      BANKER     +1000 points, +20% points, loses 10% points when downed
//                   Interest +10% points | Payday 10 x round at round start |
//                   Share teammate gets 10% of what you earn
//      GUNNER     +10% bullet damage, 80 health
//                   Firepower +8% bullet damage | Deadeye +20% headshot damage |
//                   Bandolier refills reserve ammo over time
//      BERSERKER  +50% knife damage, kills heal 5 health, 75 health
//                   Bloodlust kills heal +6 | Rage +15% damage below half health |
//                   Rampage knife kills give points + a speed burst
//
//  PRESTIGE (after level 10): kill XP keeps going into prestige levels P1-P10.
//  Each prestige gives 1 prestige point for two more upgrades (5 ranks each):
//      MASTERY    the kit's 4th upgrade (Bulwark, Slipstream, Triage,
//                 Compound, Overkill, Frenzy)
//      OVERDRIVE  ultimate charges 10% faster and lasts 15% longer per rank
//  P1 unlocks the kit ULTIMATE: charged by kills, fired by holding
//  [AIM] + [MELEE] standing (crouching is the bounty board):
//      TANK IRON WALL 5 s no damage     SPEEDY GHOST 4 s zombies ignore you
//      MEDIC LIFELINE revive teammate from anywhere (or heal everyone)
//      BANKER JACKPOT 10 s double kit points   GUNNER LOCK AND LOAD 8 s no reload
//      BERSERKER BLOODBATH 8 s knife kills anything (boss caps still apply)
//    Costs: one ultimate per round, charge is lost when you go down, half
//    charge speed while a boss or bounty is alive.
//
//  DUO SYNERGY (both players within vd_synergy_range):
//      TANK + MEDIC       aura heals the Tank 50% more
//      SPEEDY + BERSERKER a knife kill by either gives both a speed burst
//      GUNNER + BANKER    Payday also refills 10% of the Gunner's reserve
//      TANK + GUNNER      Gunner +5% bullet damage
//
//  Balance: stronger kits make the game harder.
//    * every zombie gets vd_kit_zhp % more health per average kit level
//      above 1 (prestige levels count as levels: P3 at level 10 = 13), and
//      vd_prestige_zhp % more per average prestige on top
//    * the boss (vd_boss.gsc) and bounty (vd_bounty.gsc) scale with the same
//      average level
//    * each prestige makes zombie hits on YOU vd_prestige_dmg % harder
//    * bleeding out (not revived) loses vd_bleed_penalty % of the XP toward
//      your next level or prestige
//    * vd_hard 0-3 (vd_elites.gsc): +20% kill XP per step, with tougher
//      zombies, boss and bounty
//
//  Kit picker (first spawn):  [FIRE] next   [AIM] back   [USE] pick
//  Upgrade menu: opens by itself at the end of a round when you have points,
//  or any time with [MELEE] + [USE] together.
//                [MELEE] next upgrade   [USE] buy
//
//  Dvars:
//    vd_classes 1|0        on / off (read at map start)
//    vd_class_time 15      picker time in seconds
//    vd_kit_levels 1|0     kit XP + upgrades on / off
//    vd_kit_xp_scale 1     XP needed per level x this (2 = levels twice as slow)
//    vd_kit_menu_time 8    upgrade menu closes after this many idle seconds
//    vd_kit_zhp 1.5        % zombie health per average kit level above 1
//    vd_tank_speed 0.90    Tank move speed scale
//    vd_speedy_speed 1.15  Speedy move speed scale
//    vd_prestige 1|0       prestige after level 10 on / off
//    vd_prestige_xp 200    XP for P1 (after level 10)
//    vd_prestige_step 25   each next prestige needs this much more XP
//    vd_prestige_zhp 2     extra % zombie health per average prestige
//    vd_prestige_dmg 3     % more damage zombies do to you per prestige
//    vd_ult 1|0            ultimates on / off
//    vd_ult_kills 40       kills to charge an ultimate (Overdrive lowers it)
//    vd_bleed_penalty 25   % of progress lost when you bleed out (0 = off)
//    vd_synergy 1|0        duo synergy on / off
//    vd_synergy_range 600  units between players for synergy
//  Test shortcuts (host console):
//    vd_kit_xp 100         give every player 100 kit XP
//    vd_kit_status 1       print every player's kit, level and upgrades
//    vd_ult_fill 1         fill every player's ultimate charge
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_cls_boot();
}

init()
{
	level thread vd_cls_boot();
}

vd_cls_boot()
{
	// Plutonium may call both main() and init(); run once.
	if ( is_true( level.vd_cls_booted ) )
	{
		return;
	}
	level.vd_cls_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_cls_dvar_default( "vd_classes", "1" );
	vd_cls_dvar_default( "vd_class_time", "15" );
	vd_cls_dvar_default( "vd_kit_levels", "1" );
	vd_cls_dvar_default( "vd_kit_xp_scale", "1" );
	vd_cls_dvar_default( "vd_kit_menu_time", "8" );
	vd_cls_dvar_default( "vd_kit_zhp", "1.5" );
	vd_cls_dvar_default( "vd_tank_speed", "0.90" );
	vd_cls_dvar_default( "vd_speedy_speed", "1.15" );
	vd_cls_dvar_default( "vd_prestige", "1" );
	vd_cls_dvar_default( "vd_prestige_xp", "200" );
	vd_cls_dvar_default( "vd_prestige_step", "25" );
	vd_cls_dvar_default( "vd_prestige_zhp", "2" );
	vd_cls_dvar_default( "vd_prestige_dmg", "3" );
	vd_cls_dvar_default( "vd_ult", "1" );
	vd_cls_dvar_default( "vd_ult_kills", "40" );
	vd_cls_dvar_default( "vd_bleed_penalty", "25" );
	vd_cls_dvar_default( "vd_synergy", "1" );
	vd_cls_dvar_default( "vd_synergy_range", "600" );
	vd_cls_dvar_default( "vd_hard", "0" );
	SetDvar( "vd_kit_xp", "" );
	SetDvar( "vd_kit_status", "" );
	SetDvar( "vd_ult_fill", "" );

	if ( GetDvarInt( "vd_classes" ) != 1 )
	{
		return;
	}

	level.vd_classes = vd_cls_build();
	level.vd_kit_max_level = 10;
	level.vd_kit_avg_level = 1;	// level + prestige, averaged over players
	level.vd_kit_avg_prestige = 0;
	level.vd_prestige_max = 10;
	level.vd_syn_announced = [];

	// Total XP (kills) needed to reach level index+1.
	level.vd_kit_xp_table = [];
	steps = array( 0, 20, 50, 100, 170, 260, 380, 530, 720, 950 );
	scale = GetDvarFloat( "vd_kit_xp_scale" );
	if ( scale < 0.1 )
	{
		scale = 0.1;
	}
	for ( i = 0; i < steps.size; i++ )
	{
		level.vd_kit_xp_table[i] = int( steps[i] * scale );
	}

	// Total XP past level 10 needed to reach prestige i.
	level.vd_prestige_table = [];
	level.vd_prestige_table[0] = 0;
	first = GetDvarInt( "vd_prestige_xp" );
	if ( first < 10 )
	{
		first = 10;
	}
	step = GetDvarInt( "vd_prestige_step" );
	if ( step < 0 )
	{
		step = 0;
	}
	for ( i = 1; i <= level.vd_prestige_max; i++ )
	{
		level.vd_prestige_table[i] = level.vd_prestige_table[ i - 1 ] + int( ( first + step * ( i - 1 ) ) * scale );
	}

	level thread vd_cls_on_connect();
	level thread vd_cls_damage_hook();
	level thread vd_cls_round_watch();
	level thread vd_cls_boss_watch();
	level thread vd_cls_shortcut_watch();

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_cls_player_init();
	}
}

vd_cls_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_cls_levels_on()
{
	return GetDvarInt( "vd_kit_levels" ) == 1;
}

vd_cls_prestige_on()
{
	return vd_cls_levels_on() && GetDvarInt( "vd_prestige" ) == 1;
}

vd_cls_ult_on()
{
	return vd_cls_prestige_on() && GetDvarInt( "vd_ult" ) == 1;
}

vd_cls_synergy_on()
{
	return GetDvarInt( "vd_synergy" ) == 1;
}

// Difficulty dial (vd_elites.gsc), 0 to 3.
vd_cls_hard()
{
	return vd_cls_clamp( GetDvarInt( "vd_hard" ), 0, 3 );
}

// ---------------------------------------------------------------------------
//  Kit table
// ---------------------------------------------------------------------------

// Arrays are copied when passed, so the caller appends the returned struct.
vd_cls_add( list, id, name, desc, ups )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.desc = desc;
	c.ups = ups;
	c.stats = [];
	return c;
}

// Kit upgrade: 3 ranks, paid with kit points (levels 2-10).
vd_cls_stat( c, id, name, desc )
{
	s = SpawnStruct();
	s.id = id;
	s.name = name;
	s.desc = desc;
	s.max = 3;
	s.prestige = false;
	c.stats[ c.stats.size ] = s;
}

// Prestige upgrade: 5 ranks, paid with prestige points, shown from P1.
vd_cls_stat_p( c, id, name, desc )
{
	vd_cls_stat( c, id, name, desc );
	s = c.stats[ c.stats.size - 1 ];
	s.max = 5;
	s.prestige = true;
}

// Mastery + Overdrive + the kit ultimate (unlocked at P1).
vd_cls_prestige_kit( c, id, name, desc, ult, ult_desc )
{
	vd_cls_stat_p( c, id, name, desc );
	vd_cls_stat_p( c, "overdrive", "OVERDRIVE", "Ultimate: -10% kills to charge, +15% longer per rank" );
	c.ult = ult;
	c.ult_desc = ult_desc;
}

vd_cls_build()
{
	list = [];

	c = vd_cls_add( list, "tank", "TANK", "150 health, 10% slower", "Plating / Iron Hide / Brawler" );
	list[ list.size ] = c;
	vd_cls_stat( c, "plating", "PLATING", "+15 max health per rank" );
	vd_cls_stat( c, "ironhide", "IRON HIDE", "-5% damage taken per rank" );
	vd_cls_stat( c, "brawler", "BRAWLER", "+50% knife damage per rank" );
	vd_cls_prestige_kit( c, "bulwark", "BULWARK", "Mastery: +10 max health per rank", "IRON WALL", "Prestige ultimate: IRON WALL - no damage for 5 s" );

	c = vd_cls_add( list, "speedy", "SPEEDY", "15% faster, takes 10% more damage", "Sprinter / Dodge / Adrenaline" );
	list[ list.size ] = c;
	vd_cls_stat( c, "sprinter", "SPRINTER", "+4% move speed per rank" );
	vd_cls_stat( c, "dodge", "DODGE", "8% chance per rank to dodge a zombie hit" );
	vd_cls_stat( c, "adrenaline", "ADRENALINE", "Speed burst when hit, longer per rank" );
	vd_cls_prestige_kit( c, "slipstream", "SLIPSTREAM", "Mastery: +2% speed and +2% dodge per rank", "GHOST", "Prestige ultimate: GHOST - zombies ignore you for 4 s" );

	c = vd_cls_add( list, "medic", "MEDIC", "Quick Revive + 500 points, 10% less damage", "Healing Aura / Rescuer / Second Wind" );
	list[ list.size ] = c;
	vd_cls_stat( c, "aura", "HEALING AURA", "Heals teammates near you, more per rank" );
	vd_cls_stat( c, "rescuer", "RESCUER", "Revive: +150 pts per rank, zombies ignore you both" );
	vd_cls_stat( c, "secondwind", "SECOND WIND", "Self-revive charge, refills every 9 / 6 / 3 rounds" );
	vd_cls_prestige_kit( c, "triage", "TRIAGE", "Mastery: aura +1 hp/s and +40 range per rank", "LIFELINE", "Prestige ultimate: LIFELINE - revive your teammate from anywhere" );

	c = vd_cls_add( list, "banker", "BANKER", "+1000 points, +20% points, -10% when downed", "Interest / Payday / Share" );
	list[ list.size ] = c;
	vd_cls_stat( c, "interest", "INTEREST", "+10% points per rank" );
	vd_cls_stat( c, "payday", "PAYDAY", "Round start: +10 x round number per rank" );
	vd_cls_stat( c, "share", "SHARE", "Teammates get 10% per rank of what you earn" );
	vd_cls_prestige_kit( c, "compound", "COMPOUND", "Mastery: +5% points per rank", "JACKPOT", "Prestige ultimate: JACKPOT - +100% points for 10 s" );

	c = vd_cls_add( list, "gunner", "GUNNER", "+10% bullet damage, 80 health", "Firepower / Deadeye / Bandolier" );
	list[ list.size ] = c;
	vd_cls_stat( c, "firepower", "FIREPOWER", "+8% bullet damage per rank" );
	vd_cls_stat( c, "deadeye", "DEADEYE", "+20% headshot damage per rank" );
	vd_cls_stat( c, "bandolier", "BANDOLIER", "Refills reserve ammo over time, more per rank" );
	vd_cls_prestige_kit( c, "overkill", "OVERKILL", "Mastery: +4% bullet damage per rank", "LOCK AND LOAD", "Prestige ultimate: LOCK AND LOAD - no reloading for 8 s" );

	c = vd_cls_add( list, "berserker", "BERSERKER", "+50% knife damage, kills heal, 75 health", "Bloodlust / Rage / Rampage" );
	list[ list.size ] = c;
	vd_cls_stat( c, "bloodlust", "BLOODLUST", "Kills heal +6 health per rank" );
	vd_cls_stat( c, "rage", "RAGE", "+15% damage per rank below half health" );
	vd_cls_stat( c, "rampage", "RAMPAGE", "Knife kills: +40 pts per rank and a speed burst" );
	vd_cls_prestige_kit( c, "frenzy", "FRENZY", "Mastery: +10% knife damage, kills heal +2 per rank", "BLOODBATH", "Prestige ultimate: BLOODBATH - knife kills anything for 8 s" );

	return list;
}

vd_cls_rank( id )
{
	if ( !IsDefined( self.vd_rank ) || !IsDefined( self.vd_rank[ id ] ) )
	{
		return 0;
	}
	return self.vd_rank[ id ];
}

vd_cls_is( id )
{
	return IsDefined( self.vd_class ) && self.vd_class == id;
}

// ---------------------------------------------------------------------------
//  Per player
// ---------------------------------------------------------------------------

vd_cls_on_connect()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_cls_player_init();
	}
}

vd_cls_player_init()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_cls_started ) )
	{
		return;
	}
	self.vd_cls_started = true;

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	// Mid-game joiners spectate until the next round.
	while ( self.sessionstate != "playing" )
	{
		wait 0.5;
	}
	wait 1;

	index = self vd_cls_menu();
	self vd_cls_apply( level.vd_classes[ index ] );
}

vd_cls_apply( c )
{
	self endon( "disconnect" );

	// Downed while picking: wait until revived (or respawned next round).
	while ( self.sessionstate != "playing" || self maps\_laststand::player_is_in_laststand() )
	{
		wait 0.5;
	}

	self.vd_kit = c;
	self.vd_class = c.id;
	self.vd_rank = [];
	for ( i = 0; i < c.stats.size; i++ )
	{
		self.vd_rank[ c.stats[i].id ] = 0;
	}
	self.vd_level = 1;
	self.vd_xp = 0;
	self.vd_kit_points = 0;
	self.vd_prestige = 0;
	self.vd_pres_points = 0;
	self.vd_xp_carry = 0;
	self.vd_ult_charge = 0;
	self.vd_ult_round = -1;
	self.vd_ult_until = 0;
	self.vd_burst_until = 0;
	self.vd_burst_mult = 1;
	self.vd_sw_charges = 0;
	self.vd_sw_rounds = 0;
	self.vd_score_last = self.score;

	// Rounds skipped by vd_rounds.gsc count as kills already made.
	if ( IsDefined( level.vd_skipped_rounds ) && level.vd_skipped_rounds > 0 )
	{
		self.vd_xp = level.vd_skipped_rounds * 8;
	}

	switch ( c.id )
	{
		case "medic":
			if ( self vd_cls_give_revive() )
			{
				self vd_cls_give_points( 500 );
			}
			else
			{
				self vd_cls_give_points( 1000 );
				self iPrintLnBold( "^3MEDIC^7 - no Quick Revive on this map, +1000 points instead" );
			}
			self thread vd_cls_aura_watch();
			self thread vd_cls_second_wind_watch();
			break;

		case "banker":
			self vd_cls_give_points( 1000 );
			self thread vd_cls_banker_watch();
			self thread vd_cls_banker_tax_watch();
			break;

		case "gunner":
			self thread vd_cls_bandolier_watch();
			break;

		case "berserker":
			self thread vd_cls_rampage_watch();
			break;
	}

	self.overridePlayerDamage = ::vd_cls_player_damage;
	self thread vd_cls_health_watch();
	self thread vd_cls_speed_watch();
	self thread vd_cls_kill_watch();
	self thread vd_cls_revive_watch();
	self thread vd_cls_hud();

	if ( vd_cls_levels_on() )
	{
		self vd_cls_add_xp( 0 );
		self thread vd_cls_menu_hotkey();
		self thread vd_cls_bonus_xp_watch();
		self thread vd_cls_bleed_watch();
	}
	if ( vd_cls_ult_on() )
	{
		self thread vd_cls_ult_watch();
		self thread vd_cls_ult_down_watch();
	}
	if ( vd_cls_synergy_on() )
	{
		self thread vd_cls_syn_knife_watch();
		level thread vd_cls_syn_announce();
	}

	self iPrintLnBold( "^3" + c.name + "^7 - " + c.desc );
}

vd_cls_clamp( value, low, high )
{
	if ( value < low )
	{
		return low;
	}
	if ( value > high )
	{
		return high;
	}
	return value;
}

// Only on maps with a Quick Revive machine: the perk icon is precached there.
vd_cls_give_revive()
{
	perk = "specialty_quickrevive";
	if ( self HasPerk( perk ) )
	{
		return true;
	}

	machines = GetEntArray( "zombie_vending", "targetname" );
	for ( i = 0; i < machines.size; i++ )
	{
		if ( IsDefined( machines[i].script_noteworthy ) && machines[i].script_noteworthy == perk )
		{
			self maps\_zombiemode_perks::give_perk( perk, false );
			return true;
		}
	}
	return false;
}

// Points paid by this script. Rounded down to 10 like stock points, and kept
// out of the Banker's "earned" count so bonuses never pay bonuses.
vd_cls_give_points( amount )
{
	amount = int( amount / 10 ) * 10;
	if ( amount <= 0 )
	{
		return;
	}
	self maps\_zombiemode_score::add_to_player_score( amount );
	if ( IsDefined( self.vd_score_last ) )
	{
		self.vd_score_last += amount;
	}
}

vd_cls_playing()
{
	return self.sessionstate == "playing" && !self maps\_laststand::player_is_in_laststand();
}

vd_cls_heal( amount )
{
	if ( amount <= 0 || !self vd_cls_playing() )
	{
		return;
	}
	hp = self.health + amount;
	if ( hp > self.maxhealth )
	{
		hp = self.maxhealth;
	}
	if ( hp > self.health )
	{
		self.health = hp;
	}
}

// ---------------------------------------------------------------------------
//  Kit XP and levels
// ---------------------------------------------------------------------------

vd_cls_add_xp( amount )
{
	if ( !vd_cls_levels_on() || !IsDefined( self.vd_kit ) )
	{
		return;
	}
	self.vd_xp += amount;

	gained = 0;
	while ( self.vd_level < level.vd_kit_max_level && self.vd_xp >= level.vd_kit_xp_table[ self.vd_level ] )
	{
		self.vd_level++;
		self.vd_kit_points++;
		gained++;
	}

	pres_gained = 0;
	if ( vd_cls_prestige_on() && self.vd_level >= level.vd_kit_max_level )
	{
		over = self.vd_xp - level.vd_kit_xp_table[ level.vd_kit_max_level - 1 ];
		while ( self.vd_prestige < level.vd_prestige_max && over >= level.vd_prestige_table[ self.vd_prestige + 1 ] )
		{
			self.vd_prestige++;
			self.vd_pres_points++;
			pres_gained++;
		}
	}

	if ( gained > 0 )
	{
		self playlocalsound( "zmb_cha_ching" );
		self iPrintLnBold( "^3KIT LEVEL " + self.vd_level + "^7 - upgrade ready: [MELEE] + [USE]" );
	}
	if ( pres_gained > 0 )
	{
		self playlocalsound( "zmb_cha_ching" );
		self iPrintLnBold( "^5PRESTIGE " + self.vd_prestige + "^7 - prestige point ready: [MELEE] + [USE]" );
		self iPrintLn( "^5PRESTIGE^7 zombies now hit you " + ( GetDvarInt( "vd_prestige_dmg" ) * self.vd_prestige ) + "% harder" );
		if ( self.vd_prestige == pres_gained && vd_cls_ult_on() && IsDefined( self.vd_kit.ult ) )
		{
			self iPrintLnBold( "^1ULTIMATE UNLOCKED^7 - " + self.vd_kit.ult + ": hold [AIM] + [MELEE] when charged" );
		}
	}
	if ( gained > 0 || pres_gained > 0 )
	{
		vd_cls_update_avg_level();
	}
	self notify( "vd_kit_hud" );
}

// XP at the start of the current level or prestige step. Bleeding out never
// drops you below it.
vd_cls_xp_floor()
{
	if ( self.vd_level < level.vd_kit_max_level )
	{
		return level.vd_kit_xp_table[ self.vd_level - 1 ];
	}
	return level.vd_kit_xp_table[ level.vd_kit_max_level - 1 ] + level.vd_prestige_table[ self.vd_prestige ];
}

vd_cls_total_points()
{
	return self.vd_kit_points + self.vd_pres_points;
}

// Bonus XP from other scripts: elites, challenges (vd_elites, vd_challenges).
vd_cls_bonus_xp_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "vd_bonus_xp", amount );
		if ( IsDefined( amount ) && amount > 0 )
		{
			self vd_cls_add_xp( amount );
		}
	}
}

// Bled out (not revived): lose part of the progress toward the next level.
vd_cls_bleed_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "bled_out" );
		pct = vd_cls_clamp( GetDvarInt( "vd_bleed_penalty" ), 0, 100 );
		if ( pct <= 0 )
		{
			continue;
		}
		progress = self.vd_xp - self vd_cls_xp_floor();
		lose = int( progress * pct / 100 );
		if ( lose > 0 )
		{
			self.vd_xp -= lose;
			self iPrintLnBold( "^1BLED OUT^7 - lost " + lose + " kit XP" );
			self notify( "vd_kit_hud" );
		}
	}
}

vd_cls_update_avg_level()
{
	total = 0;
	pres = 0;
	count = 0;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( IsDefined( players[i].vd_level ) )
		{
			total += players[i].vd_level + players[i].vd_prestige;
			pres += players[i].vd_prestige;
			count++;
		}
	}
	if ( count > 0 )
	{
		level.vd_kit_avg_level = total / count;
		level.vd_kit_avg_prestige = pres / count;
	}
}

vd_cls_xp_to_next()
{
	if ( self.vd_level < level.vd_kit_max_level )
	{
		target = level.vd_kit_xp_table[ self.vd_level ];
	}
	else if ( vd_cls_prestige_on() && self.vd_prestige < level.vd_prestige_max )
	{
		target = level.vd_kit_xp_table[ level.vd_kit_max_level - 1 ] + level.vd_prestige_table[ self.vd_prestige + 1 ];
	}
	else
	{
		return 0;
	}
	left = target - self.vd_xp;
	if ( left < 0 )
	{
		left = 0;
	}
	return left;
}

// Kills come from the stock kill counter (kill_tracker, +1 per zombie kill).
vd_cls_kill_watch()
{
	self endon( "disconnect" );
	last = 0;
	if ( IsDefined( self.kill_tracker ) )
	{
		last = self.kill_tracker;
	}
	for ( ;; )
	{
		wait 0.2;
		kills = 0;
		if ( IsDefined( self.kill_tracker ) )
		{
			kills = self.kill_tracker;
		}
		delta = kills - last;
		last = kills;
		if ( delta <= 0 )
		{
			continue;
		}

		if ( self vd_cls_is( "berserker" ) )
		{
			self vd_cls_heal( delta * ( 5 + 6 * self vd_cls_rank( "bloodlust" ) + 2 * self vd_cls_rank( "frenzy" ) ) );
		}

		// Difficulty dial: +20% kill XP per step.
		self.vd_xp_carry += delta * ( 1 + 0.2 * vd_cls_hard() );
		gain = int( self.vd_xp_carry );
		self.vd_xp_carry -= gain;
		self vd_cls_add_xp( gain );
		self vd_cls_ult_charge( delta );
	}
}

// Boss kill: +25 kit XP for everyone.
vd_cls_boss_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "vd_boss_killed" );
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( IsDefined( players[i].vd_kit ) )
			{
				players[i] vd_cls_add_xp( 25 );
			}
		}
	}
}

// ---------------------------------------------------------------------------
//  Round hooks: zombie health scaling, Payday, Second Wind refill, menu prompt
// ---------------------------------------------------------------------------

vd_cls_round_watch()
{
	level endon( "end_game" );
	level thread vd_cls_round_end_watch();
	for ( ;; )
	{
		level waittill( "start_of_round" );

		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			players[i] notify( "vd_round_hud" );
		}

		// Stronger kits, tougher zombies. round_spawning has just set
		// level.zombie_health for this round.
		if ( vd_cls_levels_on() && level.vd_kit_avg_level > 1 && !flag( "dog_round" ) )
		{
			pct = GetDvarFloat( "vd_kit_zhp" );
			if ( pct > 0 )
			{
				level.zombie_health = int( level.zombie_health * ( 1 + pct / 100.0 * ( level.vd_kit_avg_level - 1 ) ) );
			}
			// Prestige costs extra on top.
			ppct = GetDvarFloat( "vd_prestige_zhp" );
			if ( ppct > 0 && level.vd_kit_avg_prestige > 0 )
			{
				level.zombie_health = int( level.zombie_health * ( 1 + ppct / 100.0 * level.vd_kit_avg_prestige ) );
			}
		}

		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( !IsDefined( p.vd_kit ) )
			{
				continue;
			}

			if ( p vd_cls_is( "banker" ) )
			{
				rank = p vd_cls_rank( "payday" );
				if ( rank > 0 )
				{
					pay = 10 * level.round_number * rank;
					p vd_cls_give_points( pay );
					p iPrintLn( "^3PAYDAY^7 +" + ( int( pay / 10 ) * 10 ) );

					// Synergy: Payday also restocks a Gunner nearby.
					gunner = p vd_cls_partner( "gunner" );
					if ( IsDefined( gunner ) )
					{
						gunner vd_cls_refill_reserve( 0.10 );
						gunner iPrintLn( "^2SYNERGY^7 Payday ammo" );
					}
				}
			}

			if ( p vd_cls_is( "medic" ) )
			{
				rank = p vd_cls_rank( "secondwind" );
				if ( rank > 0 && p.vd_sw_charges <= 0 )
				{
					p.vd_sw_rounds++;
					if ( p.vd_sw_rounds >= 12 - 3 * rank )
					{
						p.vd_sw_charges = 1;
						p.vd_sw_rounds = 0;
						p iPrintLn( "^2SECOND WIND^7 charge ready" );
					}
				}
			}
		}
	}
}

// Round break: players with unspent points get the upgrade menu.
vd_cls_round_end_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "end_of_round" );
		if ( !vd_cls_levels_on() )
		{
			continue;
		}
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( IsDefined( players[i].vd_kit ) && players[i] vd_cls_total_points() > 0 && players[i] vd_cls_playing() )
			{
				players[i] thread vd_cls_upgrade_menu();
			}
		}
	}
}

// ---------------------------------------------------------------------------
//  Damage dealt: wraps the stock actor damage override for every zombie
// ---------------------------------------------------------------------------

vd_cls_damage_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	if ( is_true( level.vd_cls_damage_hooked ) )
	{
		return;
	}
	level.vd_cls_damage_hooked = true;
	level.vd_cls_prev_actor_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_cls_actor_damage;
}

vd_cls_actor_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_cls_prev_actor_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );

	if ( !IsDefined( damage ) || damage <= 0 || !IsDefined( attacker ) || !IsPlayer( attacker ) || !IsDefined( attacker.vd_class ) )
	{
		return damage;
	}

	mult = attacker vd_cls_damage_mult( meansofdeath, sHitLoc );
	if ( mult != 1 )
	{
		damage = int( damage * mult );
		if ( damage < 1 )
		{
			damage = 1;
		}
	}

	// BLOODBATH: knife kills anything. A boss or bounty caps this hit after
	// (their own override runs this one first, then applies the cap).
	if ( meansofdeath == "MOD_MELEE" && attacker vd_cls_is( "berserker" ) && attacker vd_cls_ult_active() )
	{
		if ( damage < self.health + 1 )
		{
			damage = self.health + 1;
		}
	}

	if ( meansofdeath == "MOD_MELEE" && damage >= self.health )
	{
		attacker notify( "vd_melee_kill" );
	}
	return damage;
}

// self = attacking player
vd_cls_damage_mult( mod, hitloc )
{
	mult = 1.0;
	bullet = ( mod == "MOD_PISTOL_BULLET" || mod == "MOD_RIFLE_BULLET" );
	melee = ( mod == "MOD_MELEE" );
	head = IsDefined( hitloc ) && ( hitloc == "head" || hitloc == "helmet" );

	switch ( self.vd_class )
	{
		case "tank":
			if ( melee )
			{
				mult *= 1 + 0.5 * self vd_cls_rank( "brawler" );
			}
			break;

		case "medic":
			mult *= 0.9;
			break;

		case "gunner":
			if ( bullet )
			{
				mult *= 1.10 + 0.08 * self vd_cls_rank( "firepower" ) + 0.04 * self vd_cls_rank( "overkill" );
				// Synergy: covering a Tank.
				if ( IsDefined( self vd_cls_partner( "tank" ) ) )
				{
					mult *= 1.05;
				}
				if ( head )
				{
					mult *= 1 + 0.20 * self vd_cls_rank( "deadeye" );
				}
			}
			break;

		case "berserker":
			if ( melee )
			{
				mult *= 1.5 + 0.1 * self vd_cls_rank( "frenzy" );
			}
			if ( self.maxhealth > 0 && self.health * 2 < self.maxhealth )
			{
				mult *= 1 + 0.15 * self vd_cls_rank( "rage" );
			}
			break;
	}
	return mult;
}

// ---------------------------------------------------------------------------
//  Damage taken: per-player override in front of the stock one
// ---------------------------------------------------------------------------

vd_cls_player_damage( eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, modelIndex, psOffsetTime )
{
	zombie_hit = IsDefined( eAttacker ) && is_true( eAttacker.is_zombie );

	// IRON WALL: nothing gets through.
	if ( self vd_cls_is( "tank" ) && self vd_cls_ult_active() )
	{
		return 0;
	}

	mult = 1.0;
	if ( self vd_cls_is( "tank" ) )
	{
		mult = 1 - 0.05 * self vd_cls_rank( "ironhide" );
	}
	else if ( self vd_cls_is( "speedy" ) )
	{
		mult = 1.10;
	}

	// Prestige cost: zombies hit you harder.
	if ( zombie_hit && IsDefined( self.vd_prestige ) && self.vd_prestige > 0 )
	{
		mult *= 1 + GetDvarFloat( "vd_prestige_dmg" ) / 100.0 * self.vd_prestige;
	}

	if ( zombie_hit && self vd_cls_is( "speedy" ) )
	{
		dodge = 8 * self vd_cls_rank( "dodge" ) + 2 * self vd_cls_rank( "slipstream" );
		if ( dodge > 0 && RandomInt( 100 ) < dodge )
		{
			self iPrintLn( "^2DODGE" );
			return 0;
		}
	}

	// Stock replaces a zombie hit with the zombie's meleeDamage, so scale that
	// for this one call and put it back.
	scaled_melee = false;
	old_melee = undefined;
	if ( zombie_hit && mult != 1 && !IsDefined( eAttacker.custom_damage_func ) )
	{
		old_melee = eAttacker.meleeDamage;
		base = 50;
		if ( IsDefined( old_melee ) )
		{
			base = old_melee;
		}
		eAttacker.meleeDamage = vd_cls_scale_damage( base, mult );
		scaled_melee = true;
	}
	else if ( !zombie_hit && mult != 1 )
	{
		iDamage = vd_cls_scale_damage( iDamage, mult );
	}

	result = self maps\_zombiemode::player_damage_override( eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, modelIndex, psOffsetTime );

	if ( scaled_melee && IsDefined( eAttacker ) )
	{
		eAttacker.meleeDamage = old_melee;
	}

	if ( zombie_hit && IsDefined( result ) && result > 0 )
	{
		self thread vd_cls_on_hit();
	}
	return result;
}

vd_cls_scale_damage( damage, mult )
{
	damage = int( damage * mult + 0.5 );
	if ( damage < 1 )
	{
		damage = 1;
	}
	return damage;
}

vd_cls_on_hit()
{
	self endon( "disconnect" );
	if ( self vd_cls_is( "speedy" ) )
	{
		rank = self vd_cls_rank( "adrenaline" );
		if ( rank > 0 )
		{
			self vd_cls_burst( 1.25, 0.5 + rank );
		}
	}
}

// Short move-speed boost on top of the kit speed.
vd_cls_burst( mult, seconds )
{
	until = GetTime() + int( seconds * 1000 );
	if ( until > self.vd_burst_until )
	{
		self.vd_burst_until = until;
	}
	if ( mult > self.vd_burst_mult || GetTime() >= self.vd_burst_until )
	{
		self.vd_burst_mult = mult;
	}
}

// ---------------------------------------------------------------------------
//  Health and speed
// ---------------------------------------------------------------------------

vd_cls_base_health()
{
	switch ( self.vd_class )
	{
		case "tank":
			return 150 + 15 * self vd_cls_rank( "plating" ) + 10 * self vd_cls_rank( "bulwark" );
		case "gunner":
			return 80;
		case "berserker":
			return 75;
	}
	return 100;
}

// Stock code resets max health on respawn, revive and when Juggernog is lost,
// so keep putting it back. With Juggernog: Juggernog health + the kit bonus.
vd_cls_health_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		bonus = self vd_cls_base_health() - 100;
		if ( bonus != 0 && self vd_cls_playing() )
		{
			target = 100 + bonus;
			if ( self HasPerk( "specialty_armorvest" ) )
			{
				target = level.zombie_vars["zombie_perk_juggernaut_health"] + bonus;
			}
			if ( self.maxhealth != target )
			{
				self SetMaxHealth( target );
				if ( self.health > target )
				{
					self.health = target;
				}
			}
		}
		wait 1;
	}
}

vd_cls_base_speed()
{
	switch ( self.vd_class )
	{
		case "tank":
			return vd_cls_clamp( GetDvarFloat( "vd_tank_speed" ), 0.5, 1.5 );
		case "speedy":
			return vd_cls_clamp( GetDvarFloat( "vd_speedy_speed" ), 0.5, 1.5 ) + 0.04 * self vd_cls_rank( "sprinter" ) + 0.02 * self vd_cls_rank( "slipstream" );
	}
	return 1.0;
}

// Only touches move speed when this kit changes it, so map effects (like
// Shangri-La water) keep working for the other kits. moveSpeedScale is the
// value Shangri-La's water puts back when you leave it.
vd_cls_speed_watch()
{
	self endon( "disconnect" );
	self thread vd_cls_speed_respawn();
	applied = 1.0;
	for ( ;; )
	{
		want = self vd_cls_base_speed();
		if ( GetTime() < self.vd_burst_until )
		{
			want *= self.vd_burst_mult;
		}
		else
		{
			self.vd_burst_mult = 1;
		}

		if ( want != applied || is_true( self.vd_speed_dirty ) )
		{
			self.vd_speed_dirty = false;
			self.moveSpeedScale = want;
			self SetMoveSpeedScale( want );
			applied = want;
		}
		wait 0.25;
	}
}

vd_cls_speed_respawn()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "spawned_player" );
		wait 0.5;
		if ( self vd_cls_base_speed() != 1.0 )
		{
			self.vd_speed_dirty = true;
		}
	}
}

// ---------------------------------------------------------------------------
//  Medic
// ---------------------------------------------------------------------------

// Every second: teammates within 350 units heal 4 per rank, the Medic 2 per
// rank. Triage adds +1 hp/s for both and +40 range per rank. Synergy: a Tank
// teammate heals 50% more.
vd_cls_aura_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 1;
		rank = self vd_cls_rank( "aura" );
		triage = self vd_cls_rank( "triage" );
		if ( ( rank <= 0 && triage <= 0 ) || !self vd_cls_playing() )
		{
			continue;
		}
		range = 350 + 40 * triage;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( p == self )
			{
				p vd_cls_heal( 2 * rank + triage );
			}
			else if ( DistanceSquared( p.origin, self.origin ) < range * range )
			{
				heal = 4 * rank + triage;
				if ( vd_cls_synergy_on() && p vd_cls_is( "tank" ) )
				{
					heal = int( heal * 1.5 );
				}
				p vd_cls_heal( heal );
			}
		}
	}
}

// Every player listens for their own revive. A Medic reviver with Rescuer
// gets points, and zombies ignore both players for a moment.
vd_cls_revive_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_revived", reviver );
		if ( !IsDefined( reviver ) || !IsPlayer( reviver ) || reviver == self || !reviver vd_cls_is( "medic" ) )
		{
			continue;
		}
		rank = reviver vd_cls_rank( "rescuer" );
		if ( rank <= 0 )
		{
			continue;
		}
		reviver vd_cls_give_points( 150 * rank );
		self thread vd_cls_ignore_for( 1.5 * rank );
		reviver thread vd_cls_ignore_for( 1.5 * rank );
		reviver iPrintLn( "^2RESCUER^7 +" + ( 150 * rank ) );
	}
}

vd_cls_ignore_for( seconds )
{
	self endon( "disconnect" );
	self notify( "vd_ignore_for" );
	self endon( "vd_ignore_for" );
	self.ignoreme = true;
	wait seconds;
	if ( !self maps\_laststand::player_is_in_laststand() )
	{
		self.ignoreme = false;
	}
}

// Downed with a charge: back up after 4 seconds.
vd_cls_second_wind_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		if ( is_true( self.vd_sw_busy ) || self.vd_sw_charges <= 0 )
		{
			continue;
		}
		self.vd_sw_busy = true;
		self iPrintLnBold( "^2SECOND WIND^7 - getting up in 4 seconds" );
		wait 4;
		if ( self maps\_laststand::player_is_in_laststand() && self.vd_sw_charges > 0 )
		{
			self.vd_sw_charges--;
			self.vd_sw_rounds = 0;
			self maps\_laststand::auto_revive( self );
		}
		self.vd_sw_busy = false;
	}
}

// ---------------------------------------------------------------------------
//  Banker
// ---------------------------------------------------------------------------

// Every point the Banker earns pays 20% + 10% per Interest rank extra, and
// teammates get 10% per Share rank. Spending (score going down) is ignored.
vd_cls_banker_watch()
{
	self endon( "disconnect" );
	carry = 0;
	share_carry = 0;
	for ( ;; )
	{
		wait 0.1;
		delta = self.score - self.vd_score_last;
		self.vd_score_last = self.score;
		if ( delta <= 0 )
		{
			continue;
		}

		pct = 20 + 10 * self vd_cls_rank( "interest" ) + 5 * self vd_cls_rank( "compound" );
		if ( self vd_cls_ult_active() )
		{
			pct += 100;	// JACKPOT
		}
		carry += delta * pct / 100.0;
		bonus = int( carry / 10 ) * 10;
		if ( bonus > 0 )
		{
			carry -= bonus;
			self vd_cls_give_points( bonus );
		}

		share = self vd_cls_rank( "share" );
		if ( share > 0 )
		{
			share_carry += delta * share * 10 / 100.0;
			gift = int( share_carry / 10 ) * 10;
			if ( gift > 0 )
			{
				share_carry -= gift;
				players = get_players();
				for ( i = 0; i < players.size; i++ )
				{
					if ( players[i] != self )
					{
						players[i] vd_cls_give_points( gift );
					}
				}
			}
		}
	}
}

vd_cls_banker_tax_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		if ( is_true( self.vd_taxed ) )
		{
			continue;
		}
		self.vd_taxed = true;
		tax = int( self.score / 100 ) * 10;
		if ( tax > 0 )
		{
			self maps\_zombiemode_score::minus_to_player_score( tax );
			self.vd_score_last = self.score;
			self iPrintLn( "^3BANKER^7 tax -" + tax );
		}
		self waittill_any( "player_revived", "spawned_player" );
		self.vd_taxed = false;
	}
}

// ---------------------------------------------------------------------------
//  Gunner
// ---------------------------------------------------------------------------

// Every 15 s: refill 4% per rank of the held weapon's max reserve ammo.
vd_cls_bandolier_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 15;
		rank = self vd_cls_rank( "bandolier" );
		if ( rank <= 0 || !self vd_cls_playing() )
		{
			continue;
		}
		self vd_cls_refill_reserve( 0.04 * rank );
	}
}

// Adds frac of the held weapon's max reserve (not wonder / limited weapons).
vd_cls_refill_reserve( frac )
{
	weapon = self GetCurrentWeapon();
	if ( !IsDefined( weapon ) || weapon == "none" || !self vd_cls_bandolier_ok( weapon ) )
	{
		return;
	}
	max = WeaponMaxAmmo( weapon );
	if ( max <= 0 )
	{
		return;
	}
	stock = self GetWeaponAmmoStock( weapon );
	add = int( max * frac );
	if ( add < 1 )
	{
		add = 1;
	}
	if ( stock < max )
	{
		stock += add;
		if ( stock > max )
		{
			stock = max;
		}
		self SetWeaponAmmoStock( weapon, stock );
	}
}

// Wonder weapons and box-limited weapons are left alone.
vd_cls_bandolier_ok( weapon )
{
	if ( IsDefined( level.limited_weapons ) )
	{
		keys = GetArrayKeys( level.limited_weapons );
		for ( i = 0; i < keys.size; i++ )
		{
			if ( IsSubStr( weapon, keys[i] ) )
			{
				return false;
			}
		}
	}
	if ( IsSubStr( weapon, "ray_gun" ) || IsSubStr( weapon, "thundergun" ) || IsSubStr( weapon, "tesla" ) || IsSubStr( weapon, "freezegun" ) )
	{
		return false;
	}
	return true;
}

// ---------------------------------------------------------------------------
//  Berserker
// ---------------------------------------------------------------------------

vd_cls_rampage_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "vd_melee_kill" );
		rank = self vd_cls_rank( "rampage" );
		if ( rank <= 0 )
		{
			continue;
		}
		self vd_cls_give_points( 40 * rank );
		self vd_cls_burst( 1.2, 2 + rank );
	}
}

// ---------------------------------------------------------------------------
//  Ultimates (prestige 1+). self = player.
// ---------------------------------------------------------------------------

vd_cls_ult_unlocked()
{
	return vd_cls_ult_on() && IsDefined( self.vd_kit ) && IsDefined( self.vd_prestige ) && self.vd_prestige >= 1;
}

vd_cls_ult_active()
{
	return IsDefined( self.vd_ult_until ) && GetTime() < self.vd_ult_until;
}

vd_cls_ult_need()
{
	need = GetDvarInt( "vd_ult_kills" );
	if ( need < 5 )
	{
		need = 5;
	}
	need = int( need * ( 1 - 0.1 * self vd_cls_rank( "overdrive" ) ) );
	if ( need < 3 )
	{
		need = 3;
	}
	return need;
}

vd_cls_ult_ready()
{
	return self vd_cls_ult_unlocked() && self.vd_ult_charge >= self vd_cls_ult_need() && self.vd_ult_round != level.round_number;
}

// Seconds the ultimate lasts: base x Overdrive.
vd_cls_ult_time( base )
{
	return base * ( 1 + 0.15 * self vd_cls_rank( "overdrive" ) );
}

vd_cls_big_enemy_alive()
{
	if ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) )
	{
		return true;
	}
	return IsDefined( level.vd_bty ) && IsAlive( level.vd_bty );
}

// Kills charge it. Half speed while a boss or bounty is alive, no charge
// while it is running.
vd_cls_ult_charge( kills )
{
	if ( !self vd_cls_ult_unlocked() || self vd_cls_ult_active() )
	{
		return;
	}
	need = self vd_cls_ult_need();
	if ( self.vd_ult_charge >= need )
	{
		return;
	}
	amount = kills;
	if ( vd_cls_big_enemy_alive() )
	{
		amount = kills * 0.5;
	}
	self.vd_ult_charge += amount;
	if ( self.vd_ult_charge >= need )
	{
		self.vd_ult_charge = need;
		if ( self.vd_ult_round != level.round_number )
		{
			self playlocalsound( "zmb_cha_ching" );
			self iPrintLn( "^1" + self.vd_kit.ult + "^7 ready - hold [AIM] + [MELEE]" );
		}
	}
	self notify( "vd_kit_hud" );
}

// Hold [AIM] + [MELEE] for 0.3 s, standing or prone (crouch is the bounty board).
vd_cls_ult_watch()
{
	self endon( "disconnect" );
	held = 0;
	for ( ;; )
	{
		wait 0.1;
		if ( self AdsButtonPressed() && self MeleeButtonPressed() && self GetStance() != "crouch" && self vd_cls_playing() )
		{
			held += 0.1;
		}
		else
		{
			held = 0;
		}
		if ( held < 0.3 )
		{
			continue;
		}
		held = 0;
		self vd_cls_ult_try();
		while ( self AdsButtonPressed() && self MeleeButtonPressed() )
		{
			wait 0.1;
		}
	}
}

vd_cls_ult_try()
{
	if ( !self vd_cls_ult_unlocked() || self vd_cls_ult_active() )
	{
		return;
	}
	if ( self.vd_ult_charge < self vd_cls_ult_need() )
	{
		left = int( self vd_cls_ult_need() - self.vd_ult_charge + 0.99 );
		self iPrintLn( "^1" + self.vd_kit.ult + "^7 not charged - " + left + " kills" );
		return;
	}
	if ( self.vd_ult_round == level.round_number )
	{
		self iPrintLn( "^1" + self.vd_kit.ult + "^7 already used this round" );
		return;
	}

	self.vd_ult_charge = 0;
	self.vd_ult_round = level.round_number;
	self playlocalsound( "zmb_cha_ching" );

	switch ( self.vd_class )
	{
		case "tank":
			t = self vd_cls_ult_time( 5 );
			self.vd_ult_until = GetTime() + int( t * 1000 );
			self iPrintLnBold( "^1IRON WALL^7 - no damage" );
			break;

		case "speedy":
			t = self vd_cls_ult_time( 4 );
			self.vd_ult_until = GetTime() + int( t * 1000 );
			self thread vd_cls_ignore_for( t );
			self iPrintLnBold( "^1GHOST^7 - zombies ignore you" );
			break;

		case "medic":
			self vd_cls_lifeline();
			break;

		case "banker":
			t = self vd_cls_ult_time( 10 );
			self.vd_ult_until = GetTime() + int( t * 1000 );
			self iPrintLnBold( "^1JACKPOT^7 - +100% points" );
			break;

		case "gunner":
			t = self vd_cls_ult_time( 8 );
			self.vd_ult_until = GetTime() + int( t * 1000 );
			self thread vd_cls_lock_and_load();
			self iPrintLnBold( "^1LOCK AND LOAD^7 - no reloading" );
			break;

		case "berserker":
			t = self vd_cls_ult_time( 8 );
			self.vd_ult_until = GetTime() + int( t * 1000 );
			self iPrintLnBold( "^1BLOODBATH^7 - knife kills anything" );
			break;
	}
	self notify( "vd_kit_hud" );
	self thread vd_cls_ult_end_hud();
}

vd_cls_ult_end_hud()
{
	self endon( "disconnect" );
	while ( self vd_cls_ult_active() )
	{
		wait 0.25;
	}
	self notify( "vd_kit_hud" );
}

// Going down loses the charge and ends a running ultimate.
vd_cls_ult_down_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		if ( self.vd_ult_charge > 0 && self vd_cls_ult_unlocked() )
		{
			self iPrintLn( "^1ULTIMATE^7 charge lost" );
		}
		self.vd_ult_charge = 0;
		self.vd_ult_until = 0;
		self notify( "vd_kit_hud" );
	}
}

// MEDIC: revive a downed teammate from anywhere. Nobody down: everyone heals
// to full and zombies ignore you both for a moment.
vd_cls_lifeline()
{
	revived = false;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( p != self && p.sessionstate == "playing" && p maps\_laststand::player_is_in_laststand() )
		{
			p thread maps\_laststand::auto_revive( self );
			p iPrintLnBold( "^1LIFELINE^7 - the Medic brought you back" );
			revived = true;
		}
	}
	if ( revived )
	{
		self iPrintLnBold( "^1LIFELINE^7 - teammate revived" );
		return;
	}

	t = self vd_cls_ult_time( 2 );
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( p vd_cls_playing() )
		{
			p.health = p.maxhealth;
			p thread vd_cls_ignore_for( t );
		}
	}
	self iPrintLnBold( "^1LIFELINE^7 - nobody down: full heal" );
}

// GUNNER: keep the held gun's clip full while it runs.
vd_cls_lock_and_load()
{
	self endon( "disconnect" );
	while ( self vd_cls_ult_active() )
	{
		if ( self vd_cls_playing() )
		{
			weapon = self GetCurrentWeapon();
			if ( IsDefined( weapon ) && weapon != "none" && self vd_cls_bandolier_ok( weapon ) )
			{
				clip = WeaponClipSize( weapon );
				if ( clip > 0 && self GetWeaponAmmoClip( weapon ) < clip )
				{
					self SetWeaponAmmoClip( weapon, clip );
				}
			}
		}
		wait 0.1;
	}
}

// ---------------------------------------------------------------------------
//  Duo synergy
// ---------------------------------------------------------------------------

// Another playing player with kit `id` within range of self, or undefined.
vd_cls_partner( id )
{
	if ( !vd_cls_synergy_on() || !self vd_cls_playing() )
	{
		return undefined;
	}
	range = GetDvarInt( "vd_synergy_range" );
	if ( range < 100 )
	{
		range = 100;
	}
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( p != self && p vd_cls_is( id ) && p vd_cls_playing() && DistanceSquared( p.origin, self.origin ) < range * range )
		{
			return p;
		}
	}
	return undefined;
}

// SPEEDY + BERSERKER: a knife kill by either gives both a 2 s speed burst.
vd_cls_syn_knife_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "vd_melee_kill" );
		other = undefined;
		if ( self vd_cls_is( "speedy" ) )
		{
			other = self vd_cls_partner( "berserker" );
		}
		else if ( self vd_cls_is( "berserker" ) )
		{
			other = self vd_cls_partner( "speedy" );
		}
		if ( IsDefined( other ) )
		{
			self vd_cls_burst( 1.2, 2 );
			other vd_cls_burst( 1.2, 2 );
		}
	}
}

// Tell both players once per game which synergy their kits have.
vd_cls_syn_announce()
{
	wait 1;
	vd_cls_syn_pair( "tank", "medic", "TANK + MEDIC: the Medic's aura heals the Tank 50% more" );
	vd_cls_syn_pair( "speedy", "berserker", "SPEEDY + BERSERKER: knife kills give you both a speed burst" );
	vd_cls_syn_pair( "gunner", "banker", "GUNNER + BANKER: Payday also restocks the Gunner's ammo" );
	vd_cls_syn_pair( "tank", "gunner", "TANK + GUNNER: the Gunner does 5% more damage near the Tank" );
}

vd_cls_syn_pair( a, b, text )
{
	key = a + b;
	if ( is_true( level.vd_syn_announced[ key ] ) )
	{
		return;
	}
	has_a = false;
	has_b = false;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] vd_cls_is( a ) )
		{
			has_a = true;
		}
		if ( players[i] vd_cls_is( b ) )
		{
			has_b = true;
		}
	}
	if ( has_a && has_b )
	{
		level.vd_syn_announced[ key ] = true;
		iprintln( "^2DUO SYNERGY^7 " + text + " (stay close)" );
	}
}

// ---------------------------------------------------------------------------
//  Upgrade menu. self = player.  [MELEE] next   [USE] buy
// ---------------------------------------------------------------------------

// [MELEE] + [USE] together opens the menu.
vd_cls_menu_hotkey()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 0.1;
		if ( self MeleeButtonPressed() && self UseButtonPressed() && self vd_cls_playing() )
		{
			if ( self vd_cls_total_points() > 0 )
			{
				self thread vd_cls_upgrade_menu();
			}
			else if ( self vd_cls_xp_to_next() > 0 )
			{
				self iPrintLn( "^3KIT^7 no upgrade points - " + self vd_cls_xp_to_next() + " kills to next level" );
			}
			else
			{
				self iPrintLn( "^3KIT^7 fully maxed" );
			}
			while ( self MeleeButtonPressed() || self UseButtonPressed() )
			{
				wait 0.1;
			}
		}
	}
}

// Upgrades this player can see: kit upgrades always, prestige ones from P1.
vd_cls_menu_stats()
{
	list = [];
	stats = self.vd_kit.stats;
	for ( i = 0; i < stats.size; i++ )
	{
		if ( !stats[i].prestige || ( vd_cls_prestige_on() && self.vd_prestige >= 1 ) )
		{
			list[ list.size ] = stats[i];
		}
	}
	return list;
}

vd_cls_points_for( s )
{
	if ( s.prestige )
	{
		return self.vd_pres_points;
	}
	return self.vd_kit_points;
}

vd_cls_upgrade_menu()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_menu_open ) )
	{
		return;
	}
	self.vd_menu_open = true;

	timeout = GetDvarFloat( "vd_kit_menu_time" );
	if ( timeout < 3 )
	{
		timeout = 3;
	}

	stats = self vd_cls_menu_stats();
	index = 0;
	for ( i = 0; i < stats.size; i++ )
	{
		if ( self vd_cls_rank( stats[i].id ) < stats[i].max && self vd_cls_points_for( stats[i] ) > 0 )
		{
			index = i;
			break;
		}
	}

	huds = self vd_cls_upgrade_create();

	// Buttons held when the menu opens do not count as presses.
	melee_was = true;
	use_was = true;
	shown = -1;
	shown_pool = -1;
	elapsed = 0;

	while ( elapsed < timeout && self vd_cls_total_points() > 0 && self.sessionstate == "playing" )
	{
		s = stats[ index ];
		if ( index != shown )
		{
			huds["name"] SetText( s.name );
			huds["desc"] SetText( s.desc );
			huds["rank"] SetValue( self vd_cls_rank( s.id ) );
			shown = index;

			pool = 0;
			if ( s.prestige )
			{
				pool = 1;
			}
			if ( pool != shown_pool )
			{
				shown_pool = pool;
				if ( s.prestige )
				{
					huds["title"] SetText( "PRESTIGE UPGRADE - points:" );
					huds["ranklbl"] SetText( "rank (max 5):" );
					huds["name"].color = ( 0.5, 0.8, 1 );
				}
				else
				{
					huds["title"] SetText( "KIT UPGRADE - points:" );
					huds["ranklbl"] SetText( "rank (max 3):" );
					huds["name"].color = ( 1, 0.8, 0.2 );
				}
			}
		}
		huds["pts"] SetValue( self vd_cls_points_for( s ) );

		melee_now = self MeleeButtonPressed();
		if ( melee_now && !melee_was )
		{
			index = ( index + 1 ) % stats.size;
			elapsed = 0;
		}
		melee_was = melee_now;

		use_now = self UseButtonPressed();
		if ( use_now && !use_was )
		{
			if ( self vd_cls_buy( s ) )
			{
				huds["rank"] SetValue( self vd_cls_rank( s.id ) );
			}
			elapsed = 0;
		}
		use_was = use_now;

		wait 0.05;
		elapsed += 0.05;
	}

	vd_cls_menu_destroy( huds );
	self.vd_menu_open = false;
	self notify( "vd_kit_hud" );
}

vd_cls_buy( s )
{
	rank = self vd_cls_rank( s.id );
	if ( rank >= s.max )
	{
		self iPrintLn( "^3" + s.name + "^7 is maxed" );
		return false;
	}
	if ( self vd_cls_points_for( s ) <= 0 )
	{
		if ( s.prestige )
		{
			self iPrintLn( "^5PRESTIGE^7 no prestige points - next one: " + self vd_cls_xp_to_next() + " kills" );
		}
		else
		{
			self iPrintLn( "^3KIT^7 no kit points for this one" );
		}
		return false;
	}
	if ( s.prestige )
	{
		self.vd_pres_points--;
	}
	else
	{
		self.vd_kit_points--;
	}
	self.vd_rank[ s.id ] = rank + 1;
	self playlocalsound( "zmb_cha_ching" );

	if ( s.id == "secondwind" && rank == 0 )
	{
		self.vd_sw_charges = 1;
		self.vd_sw_rounds = 0;
	}
	self iPrintLn( "^3" + s.name + "^7 rank " + ( rank + 1 ) );
	self notify( "vd_kit_hud" );
	return true;
}

vd_cls_upgrade_create()
{
	huds = [];
	huds["bg"] = NewClientHudElem( self );
	huds["bg"].alignX = "center";
	huds["bg"].alignY = "middle";
	huds["bg"].horzAlign = "center";
	huds["bg"].vertAlign = "middle";
	huds["bg"].x = 0;
	huds["bg"].y = 90;
	huds["bg"] SetShader( "black", 340, 110 );
	huds["bg"].alpha = 0.6;
	huds["bg"].sort = 10;
	huds["bg"].foreground = true;

	// Label right-aligned just left of centre, number left-aligned just right.
	huds["title"] = self vd_cls_text( 50, 1.1, ( 0.7, 0.7, 0.7 ) );
	huds["title"].alignX = "right";
	huds["title"].x = -4;
	huds["title"] SetText( "KIT UPGRADE - points:" );
	huds["pts"] = self vd_cls_text( 50, 1.1, ( 1, 0.8, 0.2 ) );
	huds["pts"].alignX = "left";
	huds["pts"].x = 4;
	huds["name"] = self vd_cls_text( 72, 1.8, ( 1, 0.8, 0.2 ) );
	huds["desc"] = self vd_cls_text( 95, 1.1, ( 0.9, 0.9, 0.9 ) );
	huds["ranklbl"] = self vd_cls_text( 113, 1.1, ( 0.7, 0.7, 0.7 ) );
	huds["ranklbl"].alignX = "right";
	huds["ranklbl"].x = -4;
	huds["ranklbl"] SetText( "rank (max 3):" );
	huds["rank"] = self vd_cls_text( 113, 1.1, ( 0.4, 1, 0.4 ) );
	huds["rank"].alignX = "left";
	huds["rank"].x = 4;
	huds["help"] = self vd_cls_text( 133, 1.0, ( 0.7, 0.7, 0.7 ) );
	huds["help"] SetText( "[MELEE] next   [USE] buy" );
	return huds;
}

// ---------------------------------------------------------------------------
//  Kit HUD (top right): kit name, level, kills to next level, upgrade ready
// ---------------------------------------------------------------------------

vd_cls_hud_text( x, y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "right";
	hud.alignY = "top";
	hud.horzAlign = "right";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = y;
	hud.font = "objective";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_cls_hud()
{
	self endon( "disconnect" );
	if ( IsDefined( self.vd_hud ) )
	{
		return;
	}
	self.vd_hud = [];

	levels = vd_cls_levels_on();

	self.vd_hud["name"] = self vd_cls_hud_text( -34, 12, 1.4, ( 1, 0.8, 0.2 ) );
	if ( levels )
	{
		self.vd_hud["name"] SetText( self.vd_kit.name + "  LV" );
		self.vd_hud["lv"] = self vd_cls_hud_text( -12, 12, 1.4, ( 1, 1, 1 ) );
		self.vd_hud["nextlbl"] = self vd_cls_hud_text( -34, 30, 1.0, ( 0.7, 0.7, 0.7 ) );
		self.vd_hud["nextlbl"] SetText( "kills to next level" );
		self.vd_hud["next"] = self vd_cls_hud_text( -12, 30, 1.0, ( 1, 1, 1 ) );
		self.vd_hud["ready"] = self vd_cls_hud_text( -12, 44, 1.0, ( 0.4, 1, 0.4 ) );
		self.vd_hud["ready"] SetText( "UPGRADE READY  [MELEE]+[USE]" );
		self.vd_hud["preslbl"] = self vd_cls_hud_text( -34, 58, 1.1, ( 0.5, 0.8, 1 ) );
		self.vd_hud["preslbl"] SetText( "PRESTIGE" );
		self.vd_hud["pres"] = self vd_cls_hud_text( -12, 58, 1.1, ( 0.5, 0.8, 1 ) );
		self.vd_hud["ultlbl"] = self vd_cls_hud_text( -34, 74, 1.0, ( 1, 0.4, 0.4 ) );
		self.vd_hud["ultlbl"] SetText( "kills to " + self.vd_kit.ult );
		self.vd_hud["ult"] = self vd_cls_hud_text( -12, 74, 1.0, ( 1, 1, 1 ) );
		self.vd_hud["ultready"] = self vd_cls_hud_text( -12, 74, 1.0, ( 1, 0.3, 0.3 ) );
		self.vd_hud["ultready"] SetText( self.vd_kit.ult + " READY  [AIM]+[MELEE]" );
		self.vd_hud["ultstate"] = self vd_cls_hud_text( -12, 74, 1.0, ( 0.7, 0.7, 0.7 ) );
		self.vd_hud["ultstate"] SetText( self.vd_kit.ult + " used - next round" );
		self.vd_hud["ulton"] = self vd_cls_hud_text( -12, 74, 1.0, ( 1, 0.3, 0.3 ) );
		self.vd_hud["ulton"] SetText( self.vd_kit.ult + " ACTIVE" );
	}
	else
	{
		self.vd_hud["name"].x = -12;
		self.vd_hud["name"] SetText( self.vd_kit.name );
		return;
	}

	label_prestige = false;
	for ( ;; )
	{
		self.vd_hud["lv"] SetValue( self.vd_level );
		left = self vd_cls_xp_to_next();
		if ( left <= 0 && self.vd_level >= level.vd_kit_max_level )
		{
			self.vd_hud["nextlbl"].alpha = 0;
			self.vd_hud["next"].alpha = 0;
		}
		else
		{
			if ( self.vd_level >= level.vd_kit_max_level && !label_prestige )
			{
				label_prestige = true;
				self.vd_hud["nextlbl"] SetText( "kills to next prestige" );
			}
			self.vd_hud["nextlbl"].alpha = 1;
			self.vd_hud["next"].alpha = 1;
			self.vd_hud["next"] SetValue( left );
		}
		if ( self vd_cls_total_points() > 0 && !is_true( self.vd_menu_open ) )
		{
			self.vd_hud["ready"].alpha = 1;
		}
		else
		{
			self.vd_hud["ready"].alpha = 0;
		}

		if ( self.vd_prestige > 0 )
		{
			self.vd_hud["preslbl"].alpha = 1;
			self.vd_hud["pres"].alpha = 1;
			self.vd_hud["pres"] SetValue( self.vd_prestige );
		}
		else
		{
			self.vd_hud["preslbl"].alpha = 0;
			self.vd_hud["pres"].alpha = 0;
		}

		// One ultimate line: kills left / READY / ACTIVE / used.
		self.vd_hud["ultlbl"].alpha = 0;
		self.vd_hud["ult"].alpha = 0;
		self.vd_hud["ultready"].alpha = 0;
		self.vd_hud["ultstate"].alpha = 0;
		self.vd_hud["ulton"].alpha = 0;
		if ( self vd_cls_ult_unlocked() )
		{
			if ( self vd_cls_ult_active() )
			{
				self.vd_hud["ulton"].alpha = 1;
			}
			else if ( self.vd_ult_round == level.round_number )
			{
				self.vd_hud["ultstate"].alpha = 1;
			}
			else if ( self vd_cls_ult_ready() )
			{
				self.vd_hud["ultready"].alpha = 1;
			}
			else
			{
				self.vd_hud["ultlbl"].alpha = 1;
				self.vd_hud["ult"].alpha = 1;
				self.vd_hud["ult"] SetValue( int( self vd_cls_ult_need() - self.vd_ult_charge + 0.99 ) );
			}
		}
		self waittill_any( "vd_kit_hud", "vd_round_hud" );
	}
}

// ---------------------------------------------------------------------------
//  Kit picker. self = player. Returns an index into level.vd_classes.
// ---------------------------------------------------------------------------

vd_cls_menu()
{
	timeout = GetDvarFloat( "vd_class_time" );
	if ( timeout < 3 )
	{
		timeout = 3;
	}

	count = level.vd_classes.size;
	index = self GetEntityNumber() % count;
	huds = self vd_cls_menu_create();

	fire_was = self AttackButtonPressed();
	ads_was = self AdsButtonPressed();
	use_was = self UseButtonPressed();
	shown = -1;
	elapsed = 0;

	while ( elapsed < timeout )
	{
		if ( index != shown )
		{
			c = level.vd_classes[ index ];
			huds["name"] SetText( c.name );
			huds["desc"] SetText( c.desc );
			huds["ups"] SetText( c.ups );
			if ( vd_cls_ult_on() && IsDefined( c.ult_desc ) )
			{
				huds["ult"] SetText( c.ult_desc );
			}
			shown = index;
		}

		use_now = self UseButtonPressed();
		if ( use_now && !use_was )
		{
			break;
		}
		use_was = use_now;

		fire_now = self AttackButtonPressed();
		if ( fire_now && !fire_was )
		{
			index = ( index + 1 ) % count;
		}
		fire_was = fire_now;

		ads_now = self AdsButtonPressed();
		if ( ads_now && !ads_was )
		{
			index = ( index + count - 1 ) % count;
		}
		ads_was = ads_now;

		wait 0.05;
		elapsed += 0.05;
	}

	vd_cls_menu_destroy( huds );
	return index;
}

vd_cls_text( y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = 0;
	hud.y = y;
	hud.font = "objective";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = false;
	hud.sort = 20;
	return hud;
}

vd_cls_menu_create()
{
	huds = [];
	huds["bg"] = NewClientHudElem( self );
	huds["bg"].alignX = "center";
	huds["bg"].alignY = "middle";
	huds["bg"].horzAlign = "center";
	huds["bg"].vertAlign = "middle";
	huds["bg"].x = 0;
	huds["bg"].y = 52;
	huds["bg"] SetShader( "black", 380, 150 );
	huds["bg"].alpha = 0.6;
	huds["bg"].sort = 10;
	huds["bg"].foreground = true;

	huds["title"] = self vd_cls_text( 0, 1.1, ( 0.7, 0.7, 0.7 ) );
	huds["title"] SetText( "PICK YOUR KIT" );
	huds["name"] = self vd_cls_text( 25, 2.2, ( 1, 0.8, 0.2 ) );
	huds["desc"] = self vd_cls_text( 52, 1.2, ( 0.9, 0.9, 0.9 ) );
	huds["ups"] = self vd_cls_text( 72, 1.0, ( 0.4, 1, 0.4 ) );
	huds["ult"] = self vd_cls_text( 88, 1.0, ( 1, 0.4, 0.4 ) );
	huds["help"] = self vd_cls_text( 110, 1.0, ( 0.7, 0.7, 0.7 ) );
	huds["help"] SetText( "[FIRE] next   [AIM] back   [USE] pick" );
	return huds;
}

vd_cls_menu_destroy( huds )
{
	keys = GetArrayKeys( huds );
	for ( i = 0; i < keys.size; i++ )
	{
		if ( IsDefined( huds[ keys[i] ] ) )
		{
			huds[ keys[i] ] Destroy();
		}
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_cls_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_kit_xp" ) != "" )
		{
			xp = GetDvarInt( "vd_kit_xp" );
			SetDvar( "vd_kit_xp", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				players[i] vd_cls_add_xp( xp );
			}
			iprintln( "^3VD kit^7 +" + xp + " XP each" );
		}

		if ( GetDvar( "vd_kit_status" ) != "" )
		{
			SetDvar( "vd_kit_status", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				p = players[i];
				if ( !IsDefined( p.vd_kit ) )
				{
					iprintln( "^3VD kit^7 " + p.playername + ": no kit yet" );
					continue;
				}
				line = p.playername + ": " + p.vd_kit.name + " lv " + p.vd_level + " P" + p.vd_prestige + " xp " + p.vd_xp + " pts " + p.vd_kit_points + "/" + p.vd_pres_points + " ult " + p.vd_ult_charge + " |";
				for ( j = 0; j < p.vd_kit.stats.size; j++ )
				{
					line = line + " " + p.vd_kit.stats[j].name + " " + p vd_cls_rank( p.vd_kit.stats[j].id );
				}
				iprintln( "^3VD kit^7 " + line );
			}
			iprintln( "^3VD kit^7 avg level " + level.vd_kit_avg_level + "  avg prestige " + level.vd_kit_avg_prestige + "  zombie hp " + level.zombie_health + "  hard " + vd_cls_hard() );
		}

		if ( GetDvar( "vd_ult_fill" ) != "" )
		{
			SetDvar( "vd_ult_fill", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				p = players[i];
				if ( !IsDefined( p.vd_kit ) )
				{
					continue;
				}
				if ( !p vd_cls_ult_unlocked() )
				{
					iprintln( "^3VD kit^7 " + p.playername + ": ultimate needs prestige 1 (try vd_kit_xp 1200)" );
					continue;
				}
				p.vd_ult_charge = p vd_cls_ult_need();
				p.vd_ult_round = -1;
				p notify( "vd_kit_hud" );
			}
			iprintln( "^3VD kit^7 ultimates charged" );
		}
	}
}
