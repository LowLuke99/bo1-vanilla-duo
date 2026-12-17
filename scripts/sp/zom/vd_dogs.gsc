// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_dogs.gsc : elite hellhounds
//
//  From round vd_elite_round (default 25), each dog round has vd_elite_count
//  (default 2) elite dogs:
//    * always a fire dog (fire trail, explodes on death)
//    * vd_elite_hp x (default 3) the round's dog health
//    * a Thunder Gun blast takes 40% of its health instead of killing it
//    * drops a Carpenter where it dies
//  The first dogs to spawn in the round become the elites.
//
//  Dvars:
//    vd_elite_dogs 1|0     on / off (read at map start)
//    vd_elite_round 25     first round that has elite dogs
//    vd_elite_count 2      elite dogs per dog round
//    vd_elite_hp 3         health multiplier
//
//  Stock notes (_zombiemode_ai_dogs.gsc): dog_init picks the fire/ash trail
//  and sets health; dog_run_think resets health to level.dog_health when the
//  dog becomes visible (dog_spawn_fx clears ignoreme right before that). So
//  the trail is set as soon as the dog exists, and health after it shows.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_ed_boot();
}

init()
{
	level thread vd_ed_boot();
}

vd_ed_boot()
{
	if ( is_true( level.vd_ed_booted ) )
	{
		return;
	}
	level.vd_ed_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_ed_dvar_default( "vd_elite_dogs", "1" );
	vd_ed_dvar_default( "vd_elite_round", "25" );
	vd_ed_dvar_default( "vd_elite_count", "2" );
	vd_ed_dvar_default( "vd_elite_hp", "3" );

	if ( GetDvarInt( "vd_elite_dogs" ) != 1 )
	{
		return;
	}

	level thread vd_ed_watch();
}

vd_ed_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_ed_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "dog_round_starting" );
		if ( level.round_number < GetDvarInt( "vd_elite_round" ) )
		{
			continue;
		}
		count = GetDvarInt( "vd_elite_count" );
		if ( count <= 0 )
		{
			continue;
		}
		level thread vd_ed_pick( count );
	}
}

// Mark the first `count` dogs of this dog round as elite.
vd_ed_pick( count )
{
	level endon( "end_game" );
	level endon( "dog_round_ending" );

	made = 0;
	announced = false;
	while ( made < count )
	{
		wait 0.05;
		enemies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < enemies.size && made < count; i++ )
		{
			dog = enemies[i];
			if ( !IsDefined( dog ) || !IsAlive( dog ) || !is_true( dog.isdog ) || is_true( dog.vd_ed_seen ) )
			{
				continue;
			}
			// dog_init must have finished (it picks the trail with no wait in
			// between), or it would overwrite the fire trail set below.
			if ( !IsDefined( dog.animname ) || dog.animname != "zombie_dog" || !IsDefined( dog.fx_dog_trail ) )
			{
				continue;
			}
			dog.vd_ed_seen = true;
			made++;
			vd_ed_make_elite( dog );
			level thread vd_ed_buff( dog );
			level thread vd_ed_drop_on_death( dog );

			if ( !announced )
			{
				announced = true;
				iprintlnbold( "^1Elite hellhounds incoming" );
			}
		}
	}
}

// Runs as soon as the dog exists, before its trail starts.
vd_ed_make_elite( dog )
{
	dog.vd_elite = true;
	if ( IsDefined( level._effect["dog_trail_fire"] ) )
	{
		dog.fx_dog_trail_type = level._effect["dog_trail_fire"];
		dog.fx_dog_trail_sound = "zmb_hellhound_loop_fire";
	}
	if ( IsDefined( dog.a ) )
	{
		dog.a.nodeath = true;
	}
	dog.thundergun_disintegrate_func = ::vd_ed_tg_disintegrate;
}

// Wait until stock has reset health on "visible", then raise it.
vd_ed_buff( dog )
{
	for ( t = 0; t < 100; t++ )
	{
		if ( !IsDefined( dog ) || !IsAlive( dog ) )
		{
			return;
		}
		if ( !is_true( dog.ignoreme ) )
		{
			break;
		}
		wait 0.1;
	}
	wait 0.2;
	if ( !IsDefined( dog ) || !IsAlive( dog ) )
	{
		return;
	}

	mult = GetDvarFloat( "vd_elite_hp" );
	if ( mult < 1 )
	{
		mult = 1;
	}
	hp = int( level.dog_health * mult );
	if ( hp > dog.health )
	{
		dog.maxhealth = hp;
		dog.health = hp;
	}
}

// Stock disintegrate does health + 666. Elite dogs take 40% of max health.
vd_ed_tg_disintegrate( player )
{
	self endon( "death" );
	self DoDamage( int( self.maxhealth * 0.4 ), player.origin, player );
}

// Fire dogs are deleted on death, so keep the last position from outside.
vd_ed_drop_on_death( dog )
{
	origin = dog.origin;
	while ( IsDefined( dog ) && IsAlive( dog ) )
	{
		origin = dog.origin;
		wait 0.1;
	}
	if ( IsDefined( level.zombie_powerups ) && IsDefined( level.zombie_powerups["carpenter"] ) )
	{
		level thread maps\_zombiemode_powerups::specific_powerup_drop( "carpenter", origin );
	}
}
