// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_papfx.gsc : Pack-a-Punch effects - FIRE, FROST or SHOCK
//
//  Every Pack-a-Punched gun (not wonder weapons) rolls one effect. A Repack
//  rolls it again. A hit sets it off vd_papfx_chance (20) in 100 times, at most
//  once a second:
//    FIRE   burns the target and zombies next to it
//    FROST  slows zombies near the target to a walk for 4 seconds
//    SHOCK  hits 3 more zombies close by
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

vd_pf_name( id )
{
	switch ( id )
	{
		case "fire":
			return "^1FIRE^7 - hits can burn zombies";
		case "frost":
			return "^5FROST^7 - hits can slow zombies";
	}
	return "^3SHOCK^7 - hits can jump to more zombies";
}

vd_pf_roll( weapon )
{
	old = self.vd_pf[ weapon ];
	options = [];
	all = array( "fire", "frost", "shock" );
	for ( i = 0; i < all.size; i++ )
	{
		if ( !IsDefined( old ) || all[i] != old )
		{
			options[ options.size ] = all[i];
		}
	}
	self.vd_pf[ weapon ] = options[ RandomInt( options.size ) ];
	self iPrintLn( "^6Pack-a-Punch effect: " + vd_pf_name( self.vd_pf[ weapon ] ) );
}

// Started for each player by vd_guns.gsc.
vd_pf_watch()
{
	self endon( "disconnect" );
	self.vd_pf = [];
	self.vd_pf_next = 0;
	if ( GetDvar( "vd_papfx_chance" ) == "" )
	{
		SetDvar( "vd_papfx_chance", "20" );
	}
	miss = [];
	for ( ;; )
	{
		wait 0.5;
		if ( !self scripts\sp\zom\vd_guns::vd_gun_playing() )
		{
			continue;
		}
		guns = self GetWeaponsListPrimaries();
		for ( i = 0; i < guns.size; i++ )
		{
			if ( IsDefined( self.vd_wd_gun ) && self.vd_wd_gun == guns[i] )
			{
				continue;	// a GUN ROULETTE gun, gone in 5 seconds
			}
			if ( !IsDefined( self.vd_pf[ guns[i] ] ) && maps\_zombiemode_weapons::is_weapon_upgraded( guns[i] ) && scripts\sp\zom\vd_guns::vd_gun_type( guns[i] ) != "wonder" )
			{
				self vd_pf_roll( guns[i] );
			}
		}
		keys = GetArrayKeys( self.vd_pf );
		for ( i = 0; i < keys.size; i++ )
		{
			k = keys[i];
			if ( self HasWeapon( k ) || !IsDefined( miss[k] ) )
			{
				miss[k] = 0;
				continue;
			}
			miss[k]++;
			if ( miss[k] >= 6 )
			{
				self.vd_pf[k] = undefined;
				miss[k] = undefined;
			}
		}
	}
}

vd_pf_on_hit( target, weapon )
{
	if ( !IsDefined( self.vd_pf ) || !IsDefined( weapon ) || !IsDefined( self.vd_pf[ weapon ] ) || GetTime() < self.vd_pf_next )
	{
		return;
	}
	if ( RandomFloat( 100 ) >= GetDvarFloat( "vd_papfx_chance" ) )
	{
		return;
	}
	self.vd_pf_next = GetTime() + 1000;
	self thread vd_pf_go( self.vd_pf[ weapon ], target, target.origin );
}

vd_pf_go( id, target, at )
{
	self endon( "disconnect" );
	wait 0.05;
	switch ( id )
	{
		case "fire":
			scripts\sp\zom\vd_relics::vd_rl_fx( "character_fire_death_sm", at + ( 0, 0, 30 ) );
			self scripts\sp\zom\vd_classes::vd_cls_blast( at, 130, level.zombie_health * 0.4 );
			break;
		case "frost":
			list = scripts\sp\zom\vd_relics::vd_rl_nearest( at, 180, 8, undefined );
			for ( i = 0; i < list.size; i++ )
			{
				list[i] thread vd_pf_slow();
			}
			break;
		case "shock":
			list = scripts\sp\zom\vd_relics::vd_rl_nearest( at, 280, 3, target );
			for ( i = 0; i < list.size; i++ )
			{
				if ( IsDefined( list[i] ) )
				{
					scripts\sp\zom\vd_relics::vd_rl_fx( "tesla_head_light", list[i].origin + ( 0, 0, 55 ) );
					self scripts\sp\zom\vd_relics::vd_rl_hurt( list[i], int( level.zombie_health * 0.35 ) + 1 );
				}
			}
			break;
	}
}

// Dogs, crawlers and special zombies keep their speed.
vd_pf_slow()
{
	self endon( "death" );
	if ( is_true( self.vd_pf_slowed ) || is_true( self.isdog ) || !is_true( self.has_legs ) || !is_true( self.completed_emerging_into_playable_area ) || scripts\sp\zom\vd_classes::vd_cls_special( self ) || self.animname != "zombie" )
	{
		return;
	}
	self.vd_pf_slowed = true;
	speed = self.zombie_move_speed;
	self maps\_zombiemode_spawner::set_zombie_run_cycle( "walk" );
	wait 4;
	self.vd_pf_slowed = undefined;
	if ( IsDefined( speed ) && is_true( self.has_legs ) )
	{
		self maps\_zombiemode_spawner::set_zombie_run_cycle( speed );
	}
}
