// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 12 starter kits with kit levels and upgrades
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
//                   Firepower +8% bullet damage | Deadeye +15% headshot damage |
//                   Bandolier refills reserve ammo over time
//      BERSERKER  +50% knife damage, kills heal 5 health, 75 health
//                   Bloodlust kills heal +6 | Rage +15% damage below half health |
//                   Rampage knife kills give points + a speed burst
//
//  GUN KITS (v0.9): MARKSMAN, BREACHER, HEAVY, OPERATOR, DEMOLITION,
//  GUNSLINGER. Their gun bonuses and kill abilities live in vd_guns.gsc;
//  this file has their picker text, health, speed and damage taken.
//  Kit level 10 also unlocks a 3rd gun slot (vd_guns.gsc).
//
//  PRESTIGE (after level 10): kill XP keeps going into prestige levels P1-P5.
//  Each prestige gives 1 point for the kit's MASTERY upgrade (5 ranks):
//      Bulwark, Slipstream, Triage, Compound, Overkill, Frenzy
//
//  SHOP (in the same menu, any time): spend points on
//      AMMO      refill the gun in your hands (not wonder weapons)
//      TRAINING  kit XP (10 + round number)
//      PERK      a random perk you don't have from this map's machines
//      INSURANCE your next bleed-out costs no kit XP
//    Prices go up with the round, and AMMO / TRAINING / PERK also with
//    every one you already bought.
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
//      your next level or prestige (and the challenge streak)
//    * vd_hard 0-3 (vd_elites.gsc): +20% kill XP per step, with tougher
//      zombies, boss and bounty
//
//  Kit picker (first spawn):  [FIRE] next   [AIM] back   [USE] pick
//  Kit menu: opens by itself at the end of a round when you have points,
//  or any time with [MELEE] + [USE] together: upgrades, then the shop.
//                [MELEE] next   [USE] buy
//
//  Dvars:
//    vd_classes 1|0        on / off (read at map start)
//    vd_class_time 45      picker time in seconds (zombies ignore you while picking)
//    vd_kit_levels 1|0     kit XP + upgrades on / off
//    vd_kit_xp_scale 1     XP needed per level x this (2 = levels twice as slow)
//    vd_kit_menu_time 20   upgrade menu closes after this many idle seconds
//    vd_kit_zhp 1.5        % zombie health per average kit level above 1
//    vd_tank_speed 0.90    Tank move speed scale
//    vd_speedy_speed 1.15  Speedy move speed scale
//    vd_prestige 1|0       prestige after level 10 on / off
//    vd_prestige_xp 200    XP for P1 (after level 10)
//    vd_prestige_step 75   each next prestige needs this much more XP
//    vd_prestige_zhp 2     extra % zombie health per average prestige
//    vd_prestige_dmg 3     % more damage zombies do to you per prestige
//    vd_bleed_penalty 50   % of progress lost when you bleed out (0 = off)
//    vd_shop 1|0           shop in the kit menu on / off
//    vd_synergy 1|0        duo synergy on / off
//    vd_synergy_range 600  units between players for synergy
//  Test shortcuts (host console):
//    vd_kit_xp 100         give every player 100 kit XP
//    vd_kit_status 1       print every player's kit, level and upgrades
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
	vd_cls_dvar_default( "vd_class_time", "45" );
	vd_cls_dvar_default( "vd_kit_levels", "1" );
	vd_cls_dvar_default( "vd_kit_xp_scale", "1" );
	vd_cls_dvar_default( "vd_kit_menu_time", "20" );
	vd_cls_dvar_default( "vd_kit_zhp", "1.5" );
	vd_cls_dvar_default( "vd_tank_speed", "0.90" );
	vd_cls_dvar_default( "vd_speedy_speed", "1.15" );
	vd_cls_dvar_default( "vd_prestige", "1" );
	vd_cls_dvar_default( "vd_prestige_xp", "200" );
	vd_cls_dvar_default( "vd_prestige_step", "75" );
	vd_cls_dvar_default( "vd_prestige_zhp", "2" );
	vd_cls_dvar_default( "vd_prestige_dmg", "3" );
	vd_cls_dvar_default( "vd_bleed_penalty", "50" );
	vd_cls_dvar_default( "vd_shop", "1" );
	vd_cls_dvar_default( "vd_synergy", "1" );
	vd_cls_dvar_default( "vd_synergy_range", "600" );
	vd_cls_dvar_default( "vd_hard", "0" );
	SetDvar( "vd_kit_xp", "" );
	SetDvar( "vd_kit_status", "" );

	if ( GetDvarInt( "vd_classes" ) != 1 )
	{
		return;
	}

	level.vd_classes = vd_cls_build();
	level.vd_shop_items = vd_cls_shop_build();
	level.vd_kit_max_level = 10;
	level.vd_kit_avg_level = 1;	// level + prestige, averaged over players
	level.vd_kit_avg_prestige = 0;
	level.vd_prestige_max = 5;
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

vd_cls_shop_on()
{
	return GetDvarInt( "vd_shop" ) == 1;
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
// good / bad are the two lines the picker shows.
vd_cls_add( list, id, name, good, bad, ups )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.good = good;
	c.bad = bad;
	c.ups = ups;
	c.gun = "";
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
	s.pool = "kit";
	c.stats[ c.stats.size ] = s;
}

// Mastery: 5 ranks, paid with prestige points, shown from P1.
vd_cls_mastery( c, id, name, desc )
{
	vd_cls_stat( c, id, name, desc );
	s = c.stats[ c.stats.size - 1 ];
	s.max = 5;
	s.pool = "pres";
}

vd_cls_build()
{
	list = [];

	c = vd_cls_add( list, "tank", "TANK", "Tough: 150 health", "Moves 10% slower", "Upgrades: more health, take less damage, harder knife" );
	list[ list.size ] = c;
	vd_cls_stat( c, "plating", "PLATING", "+15 max health per rank" );
	vd_cls_stat( c, "ironhide", "IRON HIDE", "-5% damage taken per rank" );
	vd_cls_stat( c, "brawler", "BRAWLER", "+50% knife damage per rank" );
	vd_cls_mastery( c, "bulwark", "BULWARK", "Mastery: +10 max health per rank" );

	c = vd_cls_add( list, "speedy", "SPEEDY", "Fast: moves 15% faster", "Takes 10% more damage", "Upgrades: even faster, dodge hits, speed burst when hit" );
	list[ list.size ] = c;
	vd_cls_stat( c, "sprinter", "SPRINTER", "+4% move speed per rank" );
	vd_cls_stat( c, "dodge", "DODGE", "8% chance per rank to dodge a zombie hit" );
	vd_cls_stat( c, "adrenaline", "ADRENALINE", "Speed burst when hit, longer per rank" );
	vd_cls_mastery( c, "slipstream", "SLIPSTREAM", "Mastery: +2% move speed per rank" );

	c = vd_cls_add( list, "medic", "MEDIC", "Free Quick Revive, heals your partner", "Does 10% less damage", "Upgrades: heal your partner, revive bonus, self-revive" );
	list[ list.size ] = c;
	vd_cls_stat( c, "aura", "HEALING AURA", "Heals teammates near you, more per rank" );
	vd_cls_stat( c, "rescuer", "RESCUER", "Revive: +150 pts per rank, zombies ignore you both" );
	vd_cls_stat( c, "secondwind", "SECOND WIND", "Self-revive charge, refills every 9 / 6 / 3 rounds" );
	vd_cls_mastery( c, "triage", "TRIAGE", "Mastery: aura +50 range per rank, +1 hp/s at ranks 2 and 4" );

	c = vd_cls_add( list, "banker", "BANKER", "Rich: +1000 points, +20% on all points", "Loses 10% of points when downed", "Upgrades: more points, pay each round, share with partner" );
	list[ list.size ] = c;
	vd_cls_stat( c, "interest", "INTEREST", "+10% points per rank" );
	vd_cls_stat( c, "payday", "PAYDAY", "Round start: +10 x round number per rank" );
	vd_cls_stat( c, "share", "SHARE", "Teammates get 10% per rank of what you earn" );
	vd_cls_mastery( c, "compound", "COMPOUND", "Mastery: +5% points per rank" );

	c = vd_cls_add( list, "gunner", "GUNNER", "Guns do 10% more damage", "Only 80 health", "Upgrades: more damage, headshot bonus, ammo refill" );
	list[ list.size ] = c;
	vd_cls_stat( c, "firepower", "FIREPOWER", "+8% bullet damage per rank" );
	vd_cls_stat( c, "deadeye", "DEADEYE", "+15% headshot damage per rank" );
	vd_cls_stat( c, "bandolier", "BANDOLIER", "Refills reserve ammo over time, more per rank" );
	vd_cls_mastery( c, "overkill", "OVERKILL", "Mastery: +4% bullet damage per rank" );

	c = vd_cls_add( list, "berserker", "BERSERKER", "Knife +50%, every kill heals you", "Only 75 health", "Upgrades: more healing, rage at low health, knife bonus" );
	list[ list.size ] = c;
	vd_cls_stat( c, "bloodlust", "BLOODLUST", "Kills heal +6 health per rank" );
	vd_cls_stat( c, "rage", "RAGE", "+15% damage per rank below half health" );
	vd_cls_stat( c, "rampage", "RAMPAGE", "Knife kills: +40 pts per rank and a speed burst" );
	vd_cls_mastery( c, "frenzy", "FRENZY", "Mastery: +10% knife damage, kills heal +2 per rank" );

	// Gun kits: bonuses and abilities in vd_guns.gsc.
	c = vd_cls_add( list, "marksman", "MARKSMAN", "Semi-auto rifles and snipers +40% damage", "Full-auto guns do 15% less damage", "Upgrades: more damage, headshot points, headshot blasts" );
	c.gun = "Best with: M14, FAL, Garand, Kar98k, L96A1, Dragunov";
	list[ list.size ] = c;
	vd_cls_stat( c, "steady", "STEADY", "+15% semi-auto and sniper damage per rank" );
	vd_cls_stat( c, "headhunter", "HEADHUNTER", "Semi-auto headshot kills: +30 points per rank" );
	vd_cls_stat( c, "concussion", "CONCUSSION", "Semi-auto headshot kills blast zombies nearby" );
	vd_cls_mastery( c, "deadly", "DEADLY", "Mastery: +8% semi-auto and sniper damage per rank" );

	c = vd_cls_add( list, "breacher", "BREACHER", "Shotguns +40% damage", "Other guns do 10% less damage", "Upgrades: more damage, kills reload shells, kills blast" );
	c.gun = "Best with: Olympia, Stakeout, SPAS-12, HS10, KS-23";
	list[ list.size ] = c;
	vd_cls_stat( c, "buckshot", "BUCKSHOT", "+15% shotgun damage per rank" );
	vd_cls_stat( c, "shellsaver", "SHELL SAVER", "Shotgun kills put 1 shell per rank back in the gun" );
	vd_cls_stat( c, "knockdown", "KNOCKDOWN", "Shotgun kills blast zombies nearby" );
	vd_cls_mastery( c, "pointblank", "POINT BLANK", "Mastery: +8% shotgun damage per rank" );

	c = vd_cls_add( list, "heavy", "HEAVY", "Machine guns +35%, take 10% less damage holding one", "Moves 5% slower", "Upgrades: more damage, ammo refill, take even less damage" );
	c.gun = "Best with: RPK, HK21, M60, Stoner63 (Mystery Box)";
	list[ list.size ] = c;
	vd_cls_stat( c, "suppression", "SUPPRESSION", "+12% machine gun damage per rank" );
	vd_cls_stat( c, "beltfed", "BELT FED", "Held machine gun refills 5% reserve per rank every 10 s" );
	vd_cls_stat( c, "standfirm", "STAND FIRM", "-6% damage taken per rank holding a machine gun" );
	vd_cls_mastery( c, "hailstorm", "HAILSTORM", "Mastery: +6% machine gun damage per rank" );

	c = vd_cls_add( list, "operator", "OPERATOR", "SMGs +30% damage, 8% faster holding one", "Only 90 health", "Upgrades: more damage, kills refill the clip, more speed" );
	c.gun = "Best with: MP5K, AK74u, MPL, PM63, Spectre";
	list[ list.size ] = c;
	vd_cls_stat( c, "rapid", "RAPID", "+10% SMG damage per rank" );
	vd_cls_stat( c, "scavenge", "SCAVENGE", "SMG kills: 8% chance per rank to refill the clip" );
	vd_cls_stat( c, "hustle", "HUSTLE", "+3% move speed per rank holding an SMG" );
	vd_cls_mastery( c, "tempo", "TEMPO", "Mastery: +6% SMG damage per rank" );

	c = vd_cls_add( list, "demolition", "DEMOLITION", "Explosives +40%, your own blasts never hurt you", "Bullets do 10% less damage", "Upgrades: bigger blasts, free grenades, chain explosions" );
	c.gun = "Best with: grenades, China Lake, M72 LAW, M1911 upgraded";
	list[ list.size ] = c;
	vd_cls_stat( c, "blast", "BLAST", "+15% explosive damage per rank" );
	vd_cls_stat( c, "supply", "SUPPLY", "Round start: grenades refilled, launchers +10% ammo per rank" );
	vd_cls_stat( c, "chain", "CHAIN REACTION", "Explosive kills: 10% chance per rank to explode again" );
	vd_cls_mastery( c, "shockwave", "SHOCKWAVE", "Mastery: +8% explosive damage per rank" );

	c = vd_cls_add( list, "gunslinger", "GUNSLINGER", "Pistols +60% damage", "Other guns do 10% less damage", "Upgrades: more damage, headshot ricochet, downed damage" );
	c.gun = "Best with: M1911, Python, CZ75, Mustang & Sally";
	list[ list.size ] = c;
	vd_cls_stat( c, "quickdraw", "QUICKDRAW", "+20% pistol damage per rank" );
	vd_cls_stat( c, "trickshot", "TRICK SHOT", "Pistol headshot kills hit the nearest zombie too" );
	vd_cls_stat( c, "laststand", "LAST STAND", "+40% damage per rank while you are downed" );
	vd_cls_mastery( c, "highnoon", "HIGH NOON", "Mastery: +10% pistol damage per rank" );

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
	self.vd_insured = false;
	if ( !IsDefined( self.vd_shop_buys ) )
	{
		self.vd_shop_buys = [];
	}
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
	if ( vd_cls_synergy_on() )
	{
		self thread vd_cls_syn_knife_watch();
		level thread vd_cls_syn_announce();
	}

	self iPrintLn( "^3" + c.name + "^7 - " + c.good );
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

	// The HUD shows UPGRADE READY; just a sound here.
	if ( gained > 0 || pres_gained > 0 )
	{
		self playlocalsound( "zmb_cha_ching" );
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
		if ( is_true( self.vd_insured ) )
		{
			self.vd_insured = false;
			self iPrintLn( "^3INSURANCE^7 used - no kit XP lost" );
			continue;
		}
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
			self iPrintLn( "^1BLED OUT^7 - lost " + lose + " kit XP" );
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

					// Synergy: Payday also restocks a Gunner nearby.
					gunner = p vd_cls_partner( "gunner" );
					if ( IsDefined( gunner ) )
					{
						gunner vd_cls_refill_reserve( 0.10 );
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
					mult *= 1 + 0.15 * self vd_cls_rank( "deadeye" );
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

	// Kit ability blasts (vd_guns.gsc) never hurt players.
	if ( IsDefined( eAttacker ) && IsPlayer( eAttacker ) && is_true( eAttacker.vd_blasting ) )
	{
		return 0;
	}
	// Demolition: your own explosives never hurt you.
	if ( self vd_cls_is( "demolition" ) && IsDefined( eAttacker ) && eAttacker == self && vd_cls_explosive_mod( sMeansOfDeath ) )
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
	else if ( self vd_cls_is( "heavy" ) && WeaponClass( self GetCurrentWeapon() ) == "mg" )
	{
		mult = 0.90 - 0.06 * self vd_cls_rank( "standfirm" );
	}

	// Prestige cost: zombies hit you harder.
	if ( zombie_hit && IsDefined( self.vd_prestige ) && self.vd_prestige > 0 )
	{
		mult *= 1 + GetDvarFloat( "vd_prestige_dmg" ) / 100.0 * self.vd_prestige;
	}

	if ( zombie_hit && self vd_cls_is( "speedy" ) )
	{
		dodge = 8 * self vd_cls_rank( "dodge" );
		if ( dodge > 0 && RandomInt( 100 ) < dodge )
		{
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

vd_cls_explosive_mod( mod )
{
	return mod == "MOD_GRENADE" || mod == "MOD_GRENADE_SPLASH" || mod == "MOD_PROJECTILE" || mod == "MOD_PROJECTILE_SPLASH" || mod == "MOD_EXPLOSIVE";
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
		case "operator":
			return 90;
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
		case "heavy":
			return 0.95;
		case "operator":
			if ( WeaponClass( self GetCurrentWeapon() ) == "smg" )
			{
				return 1.08 + 0.03 * self vd_cls_rank( "hustle" );
			}
			return 1.0;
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
// rank. Triage adds +50 range per rank and +1 hp/s for both at ranks 2 and 4.
// Synergy: a Tank teammate heals 50% more.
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
		range = 350 + 50 * triage;
		extra = int( triage / 2 );
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( p == self )
			{
				p vd_cls_heal( 2 * rank + extra );
			}
			else if ( DistanceSquared( p.origin, self.origin ) < range * range )
			{
				heal = 4 * rank + extra;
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
		self iPrintLn( "^2SECOND WIND^7 - up in 4 s" );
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
//  Kit menu: upgrades, then the shop. self = player.  [MELEE] next   [USE] buy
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
			if ( self vd_cls_total_points() > 0 || vd_cls_shop_on() )
			{
				self thread vd_cls_upgrade_menu();
			}
			else if ( self vd_cls_xp_to_next() > 0 )
			{
				self iPrintLn( "^3KIT^7 " + self vd_cls_xp_to_next() + " kills to next level" );
			}
			while ( self MeleeButtonPressed() || self UseButtonPressed() )
			{
				wait 0.1;
			}
		}
	}
}

// Shop items (pool "cash"), same struct shape as the kit upgrades.
vd_cls_shop_build()
{
	list = [];
	list[ list.size ] = vd_cls_shop_item( "ammo", "AMMO", "Refill the gun in your hands" );
	list[ list.size ] = vd_cls_shop_item( "training", "TRAINING", "Kit XP: 10 + the round number" );
	list[ list.size ] = vd_cls_shop_item( "perk", "MYSTERY PERK", "A random perk you don't have (power on)" );
	list[ list.size ] = vd_cls_shop_item( "insurance", "INSURANCE", "Your next bleed-out costs no kit XP" );
	return list;
}

vd_cls_shop_item( id, name, desc )
{
	s = SpawnStruct();
	s.id = id;
	s.name = name;
	s.desc = desc;
	s.max = 0;
	s.pool = "cash";
	return s;
}

// What this player sees: kit upgrades, Mastery from P1, then the shop.
vd_cls_menu_stats()
{
	list = [];
	stats = self.vd_kit.stats;
	for ( i = 0; i < stats.size; i++ )
	{
		if ( stats[i].pool == "kit" || ( vd_cls_prestige_on() && self.vd_prestige >= 1 ) )
		{
			list[ list.size ] = stats[i];
		}
	}
	if ( vd_cls_shop_on() )
	{
		for ( i = 0; i < level.vd_shop_items.size; i++ )
		{
			list[ list.size ] = level.vd_shop_items[i];
		}
	}
	return list;
}

vd_cls_points_for( s )
{
	if ( s.pool == "pres" )
	{
		return self.vd_pres_points;
	}
	return self.vd_kit_points;
}

vd_cls_shop_bought( id )
{
	if ( !IsDefined( self.vd_shop_buys[ id ] ) )
	{
		return 0;
	}
	return self.vd_shop_buys[ id ];
}

// Prices rise with the round, and with every one you bought this game.
vd_cls_shop_price( id )
{
	r = level.round_number;
	n = self vd_cls_shop_bought( id );
	switch ( id )
	{
		case "ammo":
			return 1000 + 50 * r + 250 * n;
		case "training":
			return 1000 + 50 * r + 500 * n;
		case "perk":
			return 2500 + 50 * r + 1500 * n;
		case "insurance":
			return 1500 + 50 * r;
	}
	return 0;
}

vd_cls_upgrade_menu()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_menu_open ) )
	{
		return;
	}
	stats = self vd_cls_menu_stats();
	if ( stats.size == 0 )
	{
		return;
	}
	self.vd_menu_open = true;

	timeout = GetDvarFloat( "vd_kit_menu_time" );
	if ( timeout < 3 )
	{
		timeout = 3;
	}

	// Start on the first upgrade you can buy, else on the shop.
	index = 0;
	for ( i = 0; i < stats.size; i++ )
	{
		if ( stats[i].pool != "cash" && self vd_cls_rank( stats[i].id ) < stats[i].max && self vd_cls_points_for( stats[i] ) > 0 )
		{
			index = i;
			break;
		}
		if ( stats[i].pool == "cash" )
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
	shown_pool = "";
	elapsed = 0;

	while ( elapsed < timeout && self vd_cls_playing() )
	{
		s = stats[ index ];
		if ( index != shown )
		{
			huds["name"] SetText( s.name );
			huds["desc"] SetText( s.desc );
			shown = index;
			if ( s.pool != shown_pool )
			{
				shown_pool = s.pool;
				self vd_cls_menu_pool_labels( huds, s.pool );
			}
		}
		if ( s.pool == "cash" )
		{
			huds["pts"] SetValue( self vd_cls_shop_price( s.id ) );
			huds["rank"] SetValue( self.score );
		}
		else
		{
			huds["pts"] SetValue( self vd_cls_points_for( s ) );
			huds["rank"] SetValue( self vd_cls_rank( s.id ) );
		}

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
			if ( s.pool == "cash" )
			{
				self vd_cls_shop_buy( s );
			}
			else
			{
				self vd_cls_buy( s );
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

// Only these fixed strings go through SetText.
vd_cls_menu_pool_labels( huds, pool )
{
	if ( pool == "cash" )
	{
		huds["title"] SetText( "SHOP - price:" );
		huds["ranklbl"] SetText( "your points:" );
		huds["name"].color = ( 0.4, 1, 0.4 );
	}
	else if ( pool == "pres" )
	{
		huds["title"] SetText( "MASTERY - points:" );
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
		self playlocalsound( "zmb_no_cha_ching" );
		return false;
	}
	if ( s.pool == "pres" )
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
	self notify( "vd_kit_hud" );
	return true;
}

vd_cls_shop_buy( s )
{
	price = self vd_cls_shop_price( s.id );
	if ( self.score < price )
	{
		self playlocalsound( "zmb_no_cha_ching" );
		return false;
	}

	// Check first, so nothing is charged for an item that can't be used.
	weapon = undefined;
	perk = undefined;
	switch ( s.id )
	{
		case "ammo":
			weapon = self GetCurrentWeapon();
			if ( !IsDefined( weapon ) || weapon == "none" || !self vd_cls_bandolier_ok( weapon ) )
			{
				self iPrintLn( "^3AMMO^7 - not for this weapon" );
				return false;
			}
			if ( self GetWeaponAmmoStock( weapon ) >= WeaponMaxAmmo( weapon ) )
			{
				self iPrintLn( "^3AMMO^7 - already full" );
				return false;
			}
			break;

		case "training":
			if ( self vd_cls_xp_to_next() <= 0 )
			{
				self iPrintLn( "^3TRAINING^7 - kit is maxed" );
				return false;
			}
			if ( self vd_cls_training_left() <= 0 )
			{
				self iPrintLn( "^3TRAINING^7 - 2 per round, wait for the next round" );
				return false;
			}
			break;

		case "perk":
			if ( IsDefined( level.flag["power_on"] ) && !flag( "power_on" ) )
			{
				self iPrintLn( "^3PERK^7 - turn the power on first" );
				return false;
			}
			if ( self is_drinking() )
			{
				return false;
			}
			perk = self vd_cls_pick_perk();
			if ( !IsDefined( perk ) )
			{
				self iPrintLn( "^3PERK^7 - you have every perk here" );
				return false;
			}
			break;

		case "insurance":
			if ( is_true( self.vd_insured ) )
			{
				self iPrintLn( "^3INSURANCE^7 - already insured" );
				return false;
			}
			break;
	}

	self maps\_zombiemode_score::minus_to_player_score( price );
	self.vd_score_last = self.score;
	self.vd_shop_buys[ s.id ] = self vd_cls_shop_bought( s.id ) + 1;
	self playlocalsound( "zmb_cha_ching" );

	switch ( s.id )
	{
		case "ammo":
			self SetWeaponAmmoStock( weapon, WeaponMaxAmmo( weapon ) );
			break;
		case "training":
			self vd_cls_training_left();
			self.vd_train_count++;
			self vd_cls_add_xp( 10 + level.round_number );
			break;
		case "perk":
			self maps\_zombiemode_perks::give_perk( perk );
			break;
		case "insurance":
			self.vd_insured = true;
			break;
	}
	return true;
}

// TRAINING buys left this round (2 per round).
vd_cls_training_left()
{
	if ( !IsDefined( self.vd_train_round ) || self.vd_train_round != level.round_number )
	{
		self.vd_train_round = level.round_number;
		self.vd_train_count = 0;
	}
	return 2 - self.vd_train_count;
}

// A perk from this map's machines that this player does not have.
vd_cls_pick_perk()
{
	machines = GetEntArray( "zombie_vending", "targetname" );
	perks = [];
	for ( i = 0; i < machines.size; i++ )
	{
		perk = machines[i].script_noteworthy;
		if ( !IsDefined( perk ) || self HasPerk( perk ) )
		{
			continue;
		}
		if ( IsDefined( self.perk_purchased ) && self.perk_purchased == perk )
		{
			continue;
		}
		perks[ perks.size ] = perk;
	}
	if ( perks.size == 0 )
	{
		return undefined;
	}
	return perks[ RandomInt( perks.size ) ];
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
	huds["bg"].y = 100;
	huds["bg"] SetShader( "black", 500, 160 );
	huds["bg"].alpha = 0.75;
	huds["bg"].sort = 10;
	huds["bg"].foreground = true;

	// Label right-aligned just left of centre, number left-aligned just right.
	huds["title"] = self vd_cls_text( 38, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["title"].alignX = "right";
	huds["title"].x = -4;
	huds["pts"] = self vd_cls_text( 38, 1.5, ( 1, 0.8, 0.2 ) );
	huds["pts"].alignX = "left";
	huds["pts"].x = 4;
	huds["name"] = self vd_cls_text( 66, 2.2, ( 1, 0.8, 0.2 ) );
	huds["desc"] = self vd_cls_text( 96, 1.5, ( 0.9, 0.9, 0.9 ) );
	huds["ranklbl"] = self vd_cls_text( 122, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["ranklbl"].alignX = "right";
	huds["ranklbl"].x = -4;
	huds["rank"] = self vd_cls_text( 122, 1.5, ( 0.4, 1, 0.4 ) );
	huds["rank"].alignX = "left";
	huds["rank"].x = 4;
	huds["help"] = self vd_cls_text( 152, 1.4, ( 1, 1, 1 ) );
	huds["help"] SetText( "[MELEE] next   [USE] buy" );
	return huds;
}

// ---------------------------------------------------------------------------
//  Kit HUD (top right): kit name + level, prestige, kills to next, upgrade ready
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
	hud.font = "default";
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

	self.vd_hud["name"] = self vd_cls_hud_text( -44, 12, 1.7, ( 1, 0.8, 0.2 ) );
	if ( !vd_cls_levels_on() )
	{
		self.vd_hud["name"].x = -12;
		self.vd_hud["name"] SetText( self.vd_kit.name );
		return;
	}

	self.vd_hud["name"] SetText( self.vd_kit.name + "  LV" );
	self.vd_hud["lv"] = self vd_cls_hud_text( -12, 12, 1.7, ( 1, 1, 1 ) );
	self.vd_hud["nextlbl"] = self vd_cls_hud_text( -50, 34, 1.3, ( 0.7, 0.7, 0.7 ) );
	self.vd_hud["nextlbl"] SetText( "next level" );
	self.vd_hud["next"] = self vd_cls_hud_text( -12, 34, 1.3, ( 1, 1, 1 ) );
	self.vd_hud["pres"] = self vd_cls_hud_text( -12, 52, 1.3, ( 0.5, 0.8, 1 ) );
	self.vd_hud["presname"] = self vd_cls_hud_text( -34, 52, 1.3, ( 0.5, 0.8, 1 ) );
	self.vd_hud["presname"] SetText( "PRESTIGE" );
	self.vd_hud["ready"] = self vd_cls_hud_text( -12, 70, 1.3, ( 0.4, 1, 0.4 ) );
	self.vd_hud["ready"] SetText( "UPGRADE READY  [MELEE]+[USE]" );

	label_prestige = false;
	for ( ;; )
	{
		self.vd_hud["lv"] SetValue( self.vd_level );

		left = self vd_cls_xp_to_next();
		if ( left <= 0 )
		{
			self.vd_hud["nextlbl"].alpha = 0;
			self.vd_hud["next"].alpha = 0;
		}
		else
		{
			if ( self.vd_level >= level.vd_kit_max_level && !label_prestige )
			{
				label_prestige = true;
				self.vd_hud["nextlbl"] SetText( "next prestige" );
			}
			self.vd_hud["nextlbl"].alpha = 1;
			self.vd_hud["next"].alpha = 1;
			self.vd_hud["next"] SetValue( left );
		}

		if ( self.vd_prestige > 0 )
		{
			self.vd_hud["presname"].alpha = 1;
			self.vd_hud["pres"].alpha = 1;
			self.vd_hud["pres"] SetValue( self.vd_prestige );
		}
		else
		{
			self.vd_hud["presname"].alpha = 0;
			self.vd_hud["pres"].alpha = 0;
		}

		if ( self vd_cls_total_points() > 0 && !is_true( self.vd_menu_open ) )
		{
			self.vd_hud["ready"].alpha = 1;
		}
		else
		{
			self.vd_hud["ready"].alpha = 0;
		}
		self waittill( "vd_kit_hud" );
	}
}

// ---------------------------------------------------------------------------
//  Kit picker. self = player. Returns an index into level.vd_classes.
//  One kit on screen: name, what's good, what's bad, what it upgrades.
// ---------------------------------------------------------------------------

vd_cls_menu()
{
	timeout = GetDvarFloat( "vd_class_time" );
	if ( timeout < 5 )
	{
		timeout = 5;
	}

	count = level.vd_classes.size;
	index = self GetEntityNumber() % count;
	huds = self vd_cls_menu_create( count );

	// Zombies leave you alone while you read.
	self.ignoreme = true;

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
			huds["good"] SetText( "+ " + c.good );
			huds["bad"] SetText( "- " + c.bad );
			huds["gun"] SetText( c.gun );
			huds["ups"] SetText( c.ups );
			huds["num"] SetValue( index + 1 );
			shown = index;
		}
		huds["time"] SetValue( int( timeout - elapsed + 0.99 ) );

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
	if ( !self maps\_laststand::player_is_in_laststand() )
	{
		self.ignoreme = false;
	}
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
	hud.font = "default";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = false;
	hud.sort = 20;
	return hud;
}

vd_cls_menu_create( count )
{
	huds = [];
	huds["bg"] = NewClientHudElem( self );
	huds["bg"].alignX = "center";
	huds["bg"].alignY = "middle";
	huds["bg"].horzAlign = "center";
	huds["bg"].vertAlign = "middle";
	huds["bg"].x = 0;
	huds["bg"].y = 60;
	huds["bg"] SetShader( "black", 600, 230 );
	huds["bg"].alpha = 0.75;
	huds["bg"].sort = 10;
	huds["bg"].foreground = true;

	huds["title"] = self vd_cls_text( -38, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["title"].alignX = "right";
	huds["title"].x = 4;
	huds["title"] SetText( "PICK YOUR KIT" );
	huds["num"] = self vd_cls_text( -38, 1.5, ( 1, 1, 1 ) );
	huds["num"].alignX = "left";
	huds["num"].x = 14;
	huds["of"] = self vd_cls_text( -38, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["of"].alignX = "left";
	huds["of"].x = 34;
	huds["of"] SetText( "/ " + count );
	huds["name"] = self vd_cls_text( -8, 2.6, ( 1, 0.8, 0.2 ) );
	huds["good"] = self vd_cls_text( 26, 1.6, ( 0.4, 1, 0.4 ) );
	huds["bad"] = self vd_cls_text( 50, 1.6, ( 1, 0.45, 0.45 ) );
	huds["gun"] = self vd_cls_text( 74, 1.4, ( 0.5, 0.8, 1 ) );
	huds["ups"] = self vd_cls_text( 98, 1.4, ( 0.9, 0.9, 0.9 ) );
	huds["help"] = self vd_cls_text( 128, 1.5, ( 1, 1, 1 ) );
	huds["help"] SetText( "[FIRE] next   [AIM] back   [USE] pick this kit" );
	huds["timelbl"] = self vd_cls_text( 154, 1.3, ( 0.7, 0.7, 0.7 ) );
	huds["timelbl"].alignX = "right";
	huds["timelbl"].x = -2;
	huds["timelbl"] SetText( "zombies ignore you - seconds left:" );
	huds["time"] = self vd_cls_text( 154, 1.3, ( 1, 0.8, 0.2 ) );
	huds["time"].alignX = "left";
	huds["time"].x = 4;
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
				line = p.playername + ": " + p.vd_kit.name + " lv " + p.vd_level + " P" + p.vd_prestige + " xp " + p.vd_xp + " pts " + p.vd_kit_points + "/" + p.vd_pres_points + " |";
				for ( j = 0; j < p.vd_kit.stats.size; j++ )
				{
					line = line + " " + p.vd_kit.stats[j].name + " " + p vd_cls_rank( p.vd_kit.stats[j].id );
				}
				iprintln( "^3VD kit^7 " + line );
			}
			iprintln( "^3VD kit^7 avg level " + level.vd_kit_avg_level + "  avg prestige " + level.vd_kit_avg_prestige + "  zombie hp " + level.zombie_health + "  hard " + vd_cls_hard() );
		}
	}
}
