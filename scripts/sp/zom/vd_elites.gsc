// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_elites.gsc : elite zombies + difficulty dial
//
//  ELITE ZOMBIES (from round vd_elite_zstart, default 15)
//    Some normal zombies spawn as elites. You can tell: their head and chest
//    are on fire the whole time and they never sprint (the boss glows green,
//    the bounty red).
//      * vd_elite_zhp x (3) the round's zombie health
//      * armored: bullets and explosives to the body do vd_elite_body (50%)
//        damage; headshots and the knife do full damage. Insta-Kill only
//        works with a headshot or the knife.
//      * kill one: +vd_elite_points (100) points and +vd_elite_xp (5) kit XP
//        for the killer
//    Chance per zombie: vd_elite_chance (4%) at the start round, then +1% every
//    5 rounds, up to vd_elite_max (15%). Never in dog rounds, never the boss
//    or a bounty.
//
//  DIFFICULTY DIAL  vd_hard 0-3 (default 0)
//    One switch for the whole mod. Per step:
//      * zombies +15% health        * boss and bounty +25% health
//      * elite chance +2%           * kit XP from kills +20% (vd_classes)
//    0 = the mod as tuned. 3 = +45% zombie health, +75% boss health, +60% XP.
//
//  Dvars:
//    vd_elites 1|0         elite zombies on / off (read at map start)
//    vd_elite_zstart 15    first round with elites
//    vd_elite_chance 4     % chance per zombie at the start round
//    vd_elite_max 15       % chance cap
//    vd_elite_zhp 3        health multiplier
//    vd_elite_body 0.5     share of body damage that gets through the armor
//    vd_elite_points 100   points for the killer
//    vd_elite_xp 5         kit XP for the killer
//    vd_hard 0             difficulty dial 0-3 (works with vd_elites 0 too)
//  Test shortcuts (host console):
//    vd_elite_spawn 1      turn the next zombie that spawns into an elite
//    vd_elite_status 1     print state
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_el_boot();
}

init()
{
	level thread vd_el_boot();
}

vd_el_boot()
{
	if ( is_true( level.vd_el_booted ) )
	{
		return;
	}
	level.vd_el_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_el_dvar_default( "vd_elites", "1" );
	vd_el_dvar_default( "vd_elite_zstart", "15" );
	vd_el_dvar_default( "vd_elite_chance", "4" );
	vd_el_dvar_default( "vd_elite_max", "15" );
	vd_el_dvar_default( "vd_elite_zhp", "3" );
	vd_el_dvar_default( "vd_elite_body", "0.5" );
	vd_el_dvar_default( "vd_elite_points", "100" );
	vd_el_dvar_default( "vd_elite_xp", "5" );
	vd_el_dvar_default( "vd_hard", "0" );
	SetDvar( "vd_elite_spawn", "" );
	SetDvar( "vd_elite_status", "" );

	level.vd_el_count = 0;
	level.vd_el_force = false;

	level thread vd_el_hard_watch();

	if ( GetDvarInt( "vd_elites" ) != 1 )
	{
		return;
	}

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_el_on_death );
	level thread vd_el_watch();
	level thread vd_el_shortcut_watch();
}

vd_el_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_el_hard()
{
	hard = GetDvarInt( "vd_hard" );
	if ( hard < 0 )
	{
		return 0;
	}
	if ( hard > 3 )
	{
		return 3;
	}
	return hard;
}

vd_el_dog_round()
{
	return IsDefined( level.flag ) && IsDefined( level.flag["dog_round"] ) && flag( "dog_round" );
}

// ---------------------------------------------------------------------------
//  Difficulty dial: zombie health. round_spawning has just set
//  level.zombie_health for this round (it is rebuilt from scratch every round,
//  so this never stacks round over round).
// ---------------------------------------------------------------------------

vd_el_hard_watch()
{
	level endon( "end_game" );
	announced = false;
	for ( ;; )
	{
		level waittill( "start_of_round" );
		hard = vd_el_hard();
		if ( hard <= 0 || vd_el_dog_round() )
		{
			continue;
		}
		level.zombie_health = int( level.zombie_health * ( 1 + 0.15 * hard ) );
		if ( !announced )
		{
			announced = true;
			iprintln( "^1HARD MODE " + hard + "^7 - tougher zombies, more kit XP" );
		}
	}
}

// ---------------------------------------------------------------------------
//  Picking elites
// ---------------------------------------------------------------------------

vd_el_chance()
{
	start = GetDvarInt( "vd_elite_zstart" );
	if ( level.round_number < start )
	{
		return 0;
	}
	chance = GetDvarFloat( "vd_elite_chance" ) + int( ( level.round_number - start ) / 5 ) + 2 * vd_el_hard();
	cap = GetDvarFloat( "vd_elite_max" ) + 2 * vd_el_hard();
	if ( chance > cap )
	{
		chance = cap;
	}
	return chance;
}

vd_el_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.25;
		if ( vd_el_dog_round() )
		{
			continue;
		}
		chance = vd_el_chance();
		if ( chance <= 0 && !level.vd_el_force )
		{
			continue;
		}

		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( !IsDefined( z ) || !IsAlive( z ) || is_true( z.vd_el_seen ) )
			{
				continue;
			}
			if ( !IsDefined( z.animname ) || z.animname != "zombie" || !is_true( z.zombie_init_done ) )
			{
				continue;
			}
			z.vd_el_seen = true;
			if ( is_true( z.vd_is_boss ) || is_true( z.vd_is_bounty ) || is_true( z.vd_split ) )
			{
				continue;
			}
			if ( level.vd_el_force || RandomFloat( 100 ) < chance )
			{
				level.vd_el_force = false;
				z vd_el_make();
			}
		}
	}
}

// self = zombie
vd_el_make()
{
	self.vd_elite = true;
	level.vd_el_count++;

	mult = GetDvarFloat( "vd_elite_zhp" );
	if ( mult < 1 )
	{
		mult = 1;
	}
	hp = int( level.zombie_health * mult );
	if ( hp > self.health )
	{
		self.maxhealth = hp;
		self.health = hp;
	}

	// Heavy: never sprints.
	if ( IsDefined( self.zombie_move_speed ) && self.zombie_move_speed == "sprint" )
	{
		self maps\_zombiemode_spawner::set_zombie_run_cycle( "run" );
	}

	// The boss and bounty use their own override; elites only get one here.
	if ( !IsDefined( self.overrideActorDamage ) )
	{
		self.overrideActorDamage = ::vd_el_damage;
	}

	// Stock Insta-Kill calls this instead of killing: only a headshot or
	// the knife kills an elite in one hit.
	if ( !IsDefined( self.instakill_func ) )
	{
		self.instakill_func = ::vd_el_instakill;
	}

	// Wunderwaffe: stock pays kill points even if the zap did not kill.
	if ( !IsDefined( self.tesla_damage_func ) )
	{
		self.tesla_damage_func = ::vd_el_tesla;
	}

	self thread vd_el_smoulder();
	self thread vd_el_keep_run();

	if ( level.vd_el_count == 1 )
	{
		iprintln( "^1ELITE ZOMBIES^7 - burning ones are armored: aim for the head" );
	}
}

// Armor: body hits from guns and explosives are reduced. Headshots and the
// knife do full damage.
vd_el_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	if ( IsDefined( level.overrideActorDamage ) )
	{
		damage = self [[ level.overrideActorDamage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );
	}
	if ( !IsDefined( damage ) || damage <= 0 || !IsDefined( attacker ) || !IsPlayer( attacker ) )
	{
		return damage;
	}
	// Remembered for Insta-Kill (stock checks it after this hit).
	self.vd_el_hitby = attacker;
	self.vd_el_hitloc = sHitLoc;
	self.vd_el_hitmod = meansofdeath;
	if ( meansofdeath == "MOD_MELEE" )
	{
		return damage;
	}
	if ( IsDefined( sHitLoc ) && ( sHitLoc == "head" || sHitLoc == "helmet" ) )
	{
		return damage;
	}
	share = GetDvarFloat( "vd_elite_body" );
	if ( share <= 0 || share > 1 )
	{
		share = 0.5;
	}
	damage = int( damage * share );
	if ( damage < 1 )
	{
		damage = 1;
	}
	return damage;
}

// Burning head and chest, the whole time it lives. The boss glows green and
// the bounty red, so fire always means elite.
vd_el_smoulder()
{
	self endon( "death" );
	fx = level._effect["character_fire_pain_sm"];
	if ( !IsDefined( fx ) )
	{
		return;
	}
	for ( ;; )
	{
		PlayFxOnTag( fx, self, "j_spine4" );
		if ( is_true( self.head_gibbed ) )
		{
			PlayFxOnTag( fx, self, "j_neck" );
		}
		else
		{
			PlayFxOnTag( fx, self, "j_head" );
		}
		wait 1;
	}
}

// self = elite hit by a Wunderwaffe bolt. The armor halves it, so an elite
// usually lives; kill points only when it dies.
vd_el_tesla( origin, player )
{
	self DoDamage( self.health + 666, origin, player );
	if ( IsDefined( self ) && IsAlive( self ) )
	{
		return;
	}
	if ( IsDefined( player ) && IsPlayer( player ) )
	{
		player maps\_zombiemode_score::player_add_points( "death", "", "" );
	}
}

// self = elite, threaded by stock check_for_instakill while Insta-Kill is on.
vd_el_instakill()
{
	if ( !IsDefined( self ) || !IsAlive( self ) )
	{
		return;
	}
	attacker = self.vd_el_hitby;
	if ( !IsDefined( attacker ) || !IsPlayer( attacker ) )
	{
		return;
	}
	if ( IsDefined( self.vd_el_hitmod ) && self.vd_el_hitmod == "MOD_MELEE" )
	{
		self DoDamage( self.health * 10, self.origin, attacker, undefined, "MOD_MELEE", "torso_upper" );
		return;
	}
	if ( IsDefined( self.vd_el_hitloc ) && ( self.vd_el_hitloc == "head" || self.vd_el_hitloc == "helmet" ) )
	{
		self DoDamage( self.health * 10, self.origin, attacker, undefined, "MOD_HEAD_SHOT", "head" );
	}
}

// Stock code can speed zombies up (last zombies, vd_last_sprint): an elite
// stays at a run.
vd_el_keep_run()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 2;
		if ( is_true( self.has_legs ) && IsDefined( self.zombie_move_speed ) && self.zombie_move_speed == "sprint" )
		{
			self maps\_zombiemode_spawner::set_zombie_run_cycle( "run" );
		}
	}
}

// Stock death callback: self = the dead zombie.
vd_el_on_death()
{
	if ( !is_true( self.vd_elite ) )
	{
		return;
	}
	killer = self.attacker;
	if ( !IsDefined( killer ) || !IsPlayer( killer ) )
	{
		return;
	}
	points = int( GetDvarInt( "vd_elite_points" ) / 10 ) * 10;
	if ( points > 0 )
	{
		killer maps\_zombiemode_score::add_to_player_score( points );
	}
	xp = GetDvarInt( "vd_elite_xp" );
	if ( xp > 0 )
	{
		killer notify( "vd_bonus_xp", xp );
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_el_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_elite_spawn" ) != "" )
		{
			SetDvar( "vd_elite_spawn", "" );
			level.vd_el_force = true;
			iprintln( "^1VD elite^7 the next zombie to spawn is an elite" );
		}

		if ( GetDvar( "vd_elite_status" ) != "" )
		{
			SetDvar( "vd_elite_status", "" );
			iprintln( "^1VD elite^7 round " + level.round_number + "  chance " + vd_el_chance() + "%  made " + level.vd_el_count + "  hard " + vd_el_hard() + "  zombie hp " + level.zombie_health );
		}
	}
}
