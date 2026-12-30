// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes2.gsc : 4 more classes (v1.4). vd_classes.gsc calls into this file.
//
//      ENGINEER     starts with a GUN BUDDY, buddies do 1.5x; own guns 0.8x
//                   SENTRY: a gun that stays where you put it
//      PYROMANCER   bullets set zombies on fire; the bullets do 0.8x
//                   INFERNO: a ring of fire around you
//      GAMBLER      every hit rolls 0.5x to 2x damage
//                   ROLL THE DICE: something random happens
//      TIMEKEEPER   a hit on you slows the zombies around you; guns 0.9x
//                   TIME STOP: everything stands still for 6 s
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

vd_c2_build( list )
{
	list = scripts\sp\zom\vd_classes::vd_cls_new( list, "engineer", "ENGINEER", "ENGINEER - let the machines shoot",
		"HOW TO PLAY: your floating gun fights for you - stay alive and upgrade it in the shop",
		"+ start with a free GUN BUDDY, and your buddies do 1.5x damage",
		"- your own guns do 0.8x damage" );
	c = list[ list.size - 1 ];
	scripts\sp\zom\vd_classes::vd_cls_track( c, "overclock", "OVERCLOCK", "OVERCLOCK: your buddies and sentry do 1.75x / 2x / 2.25x damage", "OVERCLOCK  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "scrap", "SCRAP", "SCRAP: every kill by a buddy or sentry pays +20 / +40 / +60 points", "SCRAP  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "battery", "BATTERY", "BATTERY: your sentry lasts 26 / 32 / 38 s instead of 20", "BATTERY  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_set_cap( c, "twin", "TWIN BUDDY", "CAPSTONE - TWIN BUDDY: a second gun buddy at your other shoulder" );
	scripts\sp\zom\vd_classes::vd_cls_set_ab( c, "sentry", "SENTRY", 75, "SENTRY - double-tap [JUMP]", "ABILITY [JUMP x2] SENTRY: put down a fast gun that holds the spot for 20 s (every 75 s)" );

	list = scripts\sp\zom\vd_classes::vd_cls_new( list, "pyromancer", "PYROMANCER", "PYROMANCER - burn them all",
		"HOW TO PLAY: put one bullet in each zombie, then let the fire do the work",
		"+ your bullets set zombies on fire: they lose 0.12x of their health a second for 4 s",
		"- the bullets themselves do 0.8x damage" );
	c = list[ list.size - 1 ];
	scripts\sp\zom\vd_classes::vd_cls_track( c, "heat", "HEAT", "HEAT: fire burns 0.16x / 0.2x / 0.25x health a second", "HEAT  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "wildfire", "WILDFIRE", "WILDFIRE: a burning zombie that dies lights up 1 / 2 / 3 more", "WILDFIRE  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "warmth", "WARMTH", "WARMTH: each zombie that dies burning heals you 5 / 10 / 15 HP", "WARMTH  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_set_cap( c, "hellwalker", "HELLWALKER", "CAPSTONE - HELLWALKER: zombies that come close to you catch fire by themselves" );
	scripts\sp\zom\vd_classes::vd_cls_set_ab( c, "inferno", "INFERNO", 90, "INFERNO - double-tap [JUMP]", "ABILITY [JUMP x2] INFERNO: a ring of fire around you for 8 s (every 90 s)" );

	list = scripts\sp\zom\vd_classes::vd_cls_new( list, "gambler", "GAMBLER", "GAMBLER - trust your luck",
		"HOW TO PLAY: everything is a roll - buy LOADED DICE to make the bad rolls better",
		"+ every hit rolls its damage, up to 2x",
		"- a bad roll only does 0.5x" );
	c = list[ list.size - 1 ];
	scripts\sp\zom\vd_classes::vd_cls_track( c, "loaded", "LOADED DICE", "LOADED DICE: your worst roll is 0.7x / 0.9x / 1.1x", "LOADED DICE  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "jackpot", "JACKPOT", "JACKPOT: 2 / 3 / 4 out of 100 kills pay 500 points", "JACKPOT  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "lucky", "LUCKY", "LUCKY: your kills drop WILD DROPS 1.5x / 2x / 2.5x as often", "LUCKY  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_set_cap( c, "allin", "ALL IN", "CAPSTONE - ALL IN: 5 out of 100 hits do 10x damage" );
	scripts\sp\zom\vd_classes::vd_cls_set_ab( c, "dice", "ROLL THE DICE", 90, "ROLL THE DICE - double-tap [JUMP]", "ABILITY [JUMP x2] ROLL THE DICE: a wild drop, points, Max Ammo... or bad luck (every 90 s)" );

	list = scripts\sp\zom\vd_classes::vd_cls_new( list, "timekeeper", "TIMEKEEPER", "TIMEKEEPER - slow them down",
		"HOW TO PLAY: you control the crowd - slow it, stop it, and let your partner clean up",
		"+ when a zombie hits you, all zombies around you slow to a walk for 4 s",
		"- your guns do 0.9x damage" );
	c = list[ list.size - 1 ];
	scripts\sp\zom\vd_classes::vd_cls_track( c, "drag", "DRAG", "DRAG: your bullets slow a zombie to a walk 8 / 16 / 24 out of 100 times", "DRAG  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "rewind", "REWIND", "REWIND: 2 s after a hit you get 15 / 25 / 35 HP back", "REWIND  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_track( c, "haste", "HASTE", "HASTE: your ability is ready 1.2x / 1.4x / 1.6x sooner", "HASTE  TIER " );
	scripts\sp\zom\vd_classes::vd_cls_set_cap( c, "paradox", "PARADOX", "CAPSTONE - PARADOX: once a round, a hit that would down you is undone and time stops for 3 s" );
	scripts\sp\zom\vd_classes::vd_cls_set_ab( c, "timestop", "TIME STOP", 110, "TIME STOP - double-tap [JUMP]", "ABILITY [JUMP x2] TIME STOP: normal zombies freeze for 6 s, one hit shatters them (every 110 s)" );

	return list;
}

vd_c2_rank( id )
{
	return self scripts\sp\zom\vd_classes::vd_cls_rank( id );
}

vd_c2_is( id )
{
	return self scripts\sp\zom\vd_classes::vd_cls_is( id );
}

vd_c2_cap()
{
	return self scripts\sp\zom\vd_classes::vd_cls_has_cap();
}

vd_c2_up()
{
	return scripts\sp\zom\vd_wild::vd_wd_up( self );
}

// Once, when the class is picked.
vd_c2_apply()
{
	switch ( self.vd_class )
	{
		case "engineer":
			if ( is_true( level.vd_bd_ready ) && IsDefined( self.vd_bd_rank ) && self.vd_bd_rank < 1 )
			{
				self scripts\sp\zom\vd_buddy::vd_bd_upgrade();
			}
			break;
		case "pyromancer":
			self thread vd_c2_hellwalker();
			break;
	}
}

// Damage the player does with a normal hit.
vd_c2_out_mult( bullet, melee )
{
	switch ( self.vd_class )
	{
		case "engineer":
		case "pyromancer":
			if ( bullet )
			{
				return 0.8;
			}
			return 1;
		case "timekeeper":
			if ( melee )
			{
				return 1;
			}
			return 0.9;
		case "gambler":
			if ( self vd_c2_cap() && RandomInt( 100 ) < 5 )
			{
				return 10;
			}
			low = 0.5;
			rank = self vd_c2_rank( "loaded" );
			if ( rank > 0 )
			{
				low = 0.5 + 0.2 * rank;
			}
			return RandomFloatRange( low, 2 );
	}
	return 1;
}

// After every hit: self = attacker, z = the zombie. No waits in here.
vd_c2_on_hit( z, bullet )
{
	switch ( self.vd_class )
	{
		case "pyromancer":
			if ( bullet )
			{
				self thread vd_c2_burn( z );
			}
			break;
		case "timekeeper":
			if ( bullet && RandomInt( 100 ) < 8 * self vd_c2_rank( "drag" ) )
			{
				z thread scripts\sp\zom\vd_papfx::vd_pf_slow();
			}
			break;
	}
}

vd_c2_on_kill()
{
	if ( self.vd_class == "gambler" && RandomInt( 100 ) < vd_c2_jackpot_chance( self vd_c2_rank( "jackpot" ) ) )
	{
		self scripts\sp\zom\vd_classes::vd_cls_give_points( 500 );
		self iPrintLn( "^2JACKPOT +500" );
		self PlayLocalSound( "zmb_cha_ching" );
	}
}

vd_c2_jackpot_chance( rank )
{
	if ( rank == 0 )
	{
		return 0;
	}
	return 1 + rank;
}

vd_c2_wild_luck()
{
	if ( self vd_c2_is( "gambler" ) )
	{
		return 1 + 0.5 * self vd_c2_rank( "lucky" );
	}
	return 1;
}

// A zombie hit the player.
vd_c2_hurt()
{
	self endon( "disconnect" );
	if ( self.vd_class != "timekeeper" )
	{
		return;
	}
	if ( !IsDefined( self.vd_tk_next ) || GetTime() > self.vd_tk_next )
	{
		self.vd_tk_next = GetTime() + 5000;
		self vd_c2_slow_around( 220 );
	}
	rank = self vd_c2_rank( "rewind" );
	if ( rank > 0 && !is_true( self.vd_tk_rewind ) )
	{
		self.vd_tk_rewind = true;
		wait 2;
		self.vd_tk_rewind = false;
		if ( self vd_c2_up() )
		{
			self scripts\sp\zom\vd_classes::vd_cls_heal( 5 + 10 * rank );
		}
	}
}

vd_c2_slow_around( range )
{
	zombies = scripts\sp\zom\vd_relics::vd_rl_nearest( self.origin, range, 12, undefined );
	for ( i = 0; i < zombies.size; i++ )
	{
		zombies[i] thread scripts\sp\zom\vd_papfx::vd_pf_slow();
	}
}

// Timekeeper capstone. Returns the damage that is left of a hit.
vd_c2_paradox( result )
{
	if ( result < self.health || !self vd_c2_is( "timekeeper" ) || !self vd_c2_cap() )
	{
		return result;
	}
	if ( IsDefined( self.vd_paradox_round ) && self.vd_paradox_round == level.round_number )
	{
		return result;
	}
	self.vd_paradox_round = level.round_number;
	self.health = self.maxhealth;
	level thread scripts\sp\zom\vd_wild::vd_wd_freeze( 3 );
	self thread scripts\sp\zom\vd_classes::vd_cls_ignore_for( 3 );
	self iPrintLnBold( "^5PARADOX^7 - that never happened" );
	return 0;
}

// How much sooner the ability is ready.
vd_c2_cooldown()
{
	if ( self vd_c2_is( "timekeeper" ) )
	{
		return 1 / ( 1 + 0.2 * self vd_c2_rank( "haste" ) );
	}
	return 1;
}

vd_c2_ability()
{
	self endon( "disconnect" );
	switch ( self.vd_class )
	{
		case "engineer":
			self thread scripts\sp\zom\vd_buddy::vd_bd_sentry( 20 + 6 * self vd_c2_rank( "battery" ) );
			break;
		case "pyromancer":
			self vd_c2_inferno();
			break;
		case "gambler":
			self vd_c2_dice();
			break;
		case "timekeeper":
			level thread scripts\sp\zom\vd_wild::vd_wd_freeze( 6 );
			break;
	}
}

// ---------------------------------------------------------------------------
//  Engineer
// ---------------------------------------------------------------------------

vd_c2_buddy_power()
{
	if ( self vd_c2_is( "engineer" ) )
	{
		return 1.5 + 0.25 * self vd_c2_rank( "overclock" );
	}
	return 1;
}

vd_c2_buddy_kill()
{
	if ( self vd_c2_is( "engineer" ) )
	{
		self scripts\sp\zom\vd_classes::vd_cls_give_points( 20 * self vd_c2_rank( "scrap" ) );
	}
}

// ---------------------------------------------------------------------------
//  Pyromancer
// ---------------------------------------------------------------------------

vd_c2_heat()
{
	switch ( self vd_c2_rank( "heat" ) )
	{
		case 1:
			return 0.16;
		case 2:
			return 0.2;
		case 3:
			return 0.25;
	}
	return 0.12;
}

// One fire per zombie; a new hit only makes it last longer.
vd_c2_burn( z )
{
	self endon( "disconnect" );
	if ( !IsDefined( z ) || !IsAlive( z ) )
	{
		return;
	}
	z.vd_burn_until = GetTime() + 4000;
	if ( is_true( z.vd_burning ) )
	{
		return;
	}
	z.vd_burning = true;
	wait 0.05;
	if ( IsDefined( z ) && IsDefined( level._effect["character_fire_death_torso"] ) )
	{
		PlayFXOnTag( level._effect["character_fire_death_torso"], z, "j_spinelower" );
	}
	at = ( 0, 0, 0 );
	while ( IsDefined( z ) && IsAlive( z ) && GetTime() < z.vd_burn_until )
	{
		at = z.origin;
		z.no_damage_points = true;	// only the kill pays, not every second of fire
		self.vd_fire_tick = true;
		self scripts\sp\zom\vd_relics::vd_rl_hurt( z, int( level.zombie_health * self vd_c2_heat() / 2 ) + 1 );
		self.vd_fire_tick = false;
		wait 0.05;
		if ( IsDefined( z ) )
		{
			z.no_damage_points = undefined;
		}
		wait 0.45;
	}
	if ( IsDefined( z ) && IsAlive( z ) )
	{
		z.vd_burning = false;
		return;
	}
	self scripts\sp\zom\vd_classes::vd_cls_heal( 5 * self vd_c2_rank( "warmth" ) );
	more = self vd_c2_rank( "wildfire" );
	if ( more > 0 )
	{
		next = scripts\sp\zom\vd_relics::vd_rl_nearest( at, 200, more, undefined );
		for ( i = 0; i < next.size; i++ )
		{
			self thread vd_c2_burn( next[i] );
		}
	}
}

vd_c2_burn_near( range )
{
	list = scripts\sp\zom\vd_relics::vd_rl_nearest( self.origin, range, 24, undefined );
	for ( i = 0; i < list.size; i++ )
	{
		self thread vd_c2_burn( list[i] );
	}
}

vd_c2_hellwalker()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 0.5;
		if ( self vd_c2_cap() && self vd_c2_up() )
		{
			self vd_c2_burn_near( 110 );
		}
	}
}

vd_c2_inferno()
{
	for ( t = 0; t < 16 && self vd_c2_up(); t++ )
	{
		for ( i = 0; i < 8; i++ )
		{
			dir = AnglesToForward( ( 0, i * 45 + t * 11, 0 ) );
			scripts\sp\zom\vd_relics::vd_rl_fx( "character_fire_pain_sm", self.origin + dir * 170 + ( 0, 0, 6 ) );
		}
		self vd_c2_burn_near( 230 );
		if ( t % 2 == 0 )
		{
			self scripts\sp\zom\vd_classes::vd_cls_blast( self.origin, 230, level.zombie_health * 0.25 );
		}
		wait 0.5;
	}
}

// ---------------------------------------------------------------------------
//  Gambler
// ---------------------------------------------------------------------------

vd_c2_dice()
{
	roll = RandomInt( 100 );
	if ( roll < 60 )
	{
		scripts\sp\zom\vd_wild::vd_wd_start( scripts\sp\zom\vd_wild::vd_wd_pick() );
		return;
	}
	if ( roll < 75 )
	{
		self scripts\sp\zom\vd_classes::vd_cls_give_points( 1500 );
		self iPrintLnBold( "^2LUCKY ROLL^7 +1500" );
		return;
	}
	if ( roll < 85 )
	{
		at = self.origin + AnglesToForward( ( 0, self.angles[1], 0 ) ) * 80;
		level thread maps\_zombiemode_powerups::specific_powerup_drop( "full_ammo", at );
		self iPrintLnBold( "^2LUCKY ROLL^7 - Max Ammo" );
		return;
	}
	lost = 750;
	if ( self.score < lost )
	{
		lost = self.score;
	}
	if ( lost > 0 )
	{
		self maps\_zombiemode_score::minus_to_player_score( lost );
	}
	self iPrintLnBold( "^1SNAKE EYES^7 -" + lost + " points" );
}
