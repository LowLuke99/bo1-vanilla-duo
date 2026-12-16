// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_twist.gsc : Goal 6 - a random round twist every 5 rounds
//
//  Round 5, 10, 15 ... gets one random twist for that round only (never the
//  same twist twice in a row). If that round is a dog round, the twist moves
//  to the next normal round. Only plain zombies are touched: dogs, the boss
//  and map special enemies are left alone.
//
//    sprint   SPRINT ROUND      every zombie sprints
//    glass    GLASS ZOMBIES     zombies have half health
//    iron     IRON ZOMBIES      zombies have 1.5x health, every player still
//                               standing at the end gets vd_twist_payday points
//    double   DOUBLE POINTS     double points all round
//    insta    INSTA-KILL ROUND  insta-kill all round (boss still immune)
//    supply   SUPPLY DROP       a Max Ammo drops at a random player
//
//  When the round ends everything goes back to stock. A Double Points or
//  Insta-Kill powerup that is still running keeps running.
//
//  Dvars:
//    vd_twist 1|0           on / off
//    vd_twist_every 5       a twist every N rounds
//    vd_twist_payday 1000   Iron Zombies end-of-round points per player
//  Test shortcuts (host console):
//    vd_twist_now sprint    start that twist now, for this round
//                           (any name above, or "random")
//    vd_twist_status 1      print the current state once
//
//  No replacefunc: it only reads the stock round notifies and changes
//  per-zombie fields and level.zombie_vars while the twist runs.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_twist_boot();
}

init()
{
	level thread vd_twist_boot();
}

vd_twist_boot()
{
	if ( is_true( level.vd_twist_booted ) )
	{
		return;
	}
	level.vd_twist_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_twist_dvar_default( "vd_twist", "1" );
	vd_twist_dvar_default( "vd_twist_every", "5" );
	vd_twist_dvar_default( "vd_twist_payday", "1000" );
	vd_twist_dvar_default( "vd_debug", "0" );
	SetDvar( "vd_twist_now", "" );
	SetDvar( "vd_twist_status", "" );

	level.vd_twist = "";
	level.vd_twist_last = "";
	level.vd_twist_pending = false;

	level.vd_twist_ids = [];
	level.vd_twist_ids[0] = "sprint";
	level.vd_twist_ids[1] = "glass";
	level.vd_twist_ids[2] = "iron";
	level.vd_twist_ids[3] = "double";
	level.vd_twist_ids[4] = "insta";
	level.vd_twist_ids[5] = "supply";

	if ( GetDvarInt( "vd_twist" ) != 1 )
	{
		return;
	}

	level thread vd_twist_round_watch();
	level thread vd_twist_shortcut_watch();
}

vd_twist_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_twist_debug( msg )
{
	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		iprintln( "^5VD twist^7 " + msg );
	}
}

vd_twist_title( id )
{
	switch ( id )
	{
		case "sprint":	return "^5ROUND TWIST:^7 SPRINT ROUND - every zombie sprints";
		case "glass":	return "^5ROUND TWIST:^7 GLASS ZOMBIES - half health";
		case "iron":	return "^5ROUND TWIST:^7 IRON ZOMBIES - tougher, survive for a payday";
		case "double":	return "^5ROUND TWIST:^7 DOUBLE POINTS ROUND";
		case "insta":	return "^5ROUND TWIST:^7 INSTA-KILL ROUND";
		case "supply":	return "^5ROUND TWIST:^7 SUPPLY DROP - Max Ammo incoming";
	}
	return "";
}

vd_twist_is_valid( id )
{
	for ( i = 0; i < level.vd_twist_ids.size; i++ )
	{
		if ( level.vd_twist_ids[i] == id )
		{
			return true;
		}
	}
	return false;
}

vd_twist_pick_random()
{
	choices = [];
	for ( i = 0; i < level.vd_twist_ids.size; i++ )
	{
		if ( level.vd_twist_ids[i] != level.vd_twist_last )
		{
			choices[choices.size] = level.vd_twist_ids[i];
		}
	}
	return choices[RandomInt( choices.size )];
}

// ---------------------------------------------------------------------------
//  Round flow
// ---------------------------------------------------------------------------

vd_twist_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );

		every = GetDvarInt( "vd_twist_every" );
		if ( every > 0 && level.round_number > 0 && level.round_number % every == 0 )
		{
			level.vd_twist_pending = true;
		}

		if ( !level.vd_twist_pending || GetDvarInt( "vd_twist" ) != 1 )
		{
			continue;
		}
		if ( flag( "dog_round" ) )
		{
			vd_twist_debug( "dog round - twist moves to the next round" );
			continue;
		}
		level.vd_twist_pending = false;

		level thread vd_twist_start( vd_twist_pick_random() );
	}
}

vd_twist_start( id )
{
	level endon( "end_game" );

	if ( level.vd_twist != "" )
	{
		vd_twist_debug( "a twist is already running: " + level.vd_twist );
		return;
	}

	level.vd_twist = id;
	level.vd_twist_last = id;
	level.vd_twist_round = level.round_number;

	wait 2;
	iprintlnbold( vd_twist_title( id ) );
	vd_twist_debug( "round " + level.round_number + " twist " + id );

	if ( id == "supply" )
	{
		level thread vd_twist_supply_drop();
	}

	level thread vd_twist_zombie_loop( id );
	level thread vd_twist_vars_loop( id );

	level waittill( "end_of_round" );
	vd_twist_end( id );
}

vd_twist_end( id )
{
	level notify( "vd_twist_end" );

	if ( id == "double" && !is_true( level.zombie_vars["zombie_powerup_point_doubler_on"] ) )
	{
		level.zombie_vars["zombie_point_scalar"] = 1;
	}
	if ( id == "insta" && !is_true( level.zombie_vars["zombie_powerup_insta_kill_on"] ) )
	{
		level.zombie_vars["zombie_insta_kill"] = 0;
	}
	if ( id == "iron" )
	{
		vd_twist_payday();
	}

	vd_twist_debug( "twist " + id + " over" );
	level.vd_twist = "";
}

// Re-applies the round-wide values: the stock powerups reset them when their
// own 30 s timer ends.
vd_twist_vars_loop( id )
{
	level endon( "vd_twist_end" );
	level endon( "end_game" );
	for ( ;; )
	{
		if ( id == "double" )
		{
			level.zombie_vars["zombie_point_scalar"] = 2;
		}
		else if ( id == "insta" )
		{
			level.zombie_vars["zombie_insta_kill"] = 1;
		}
		wait 0.25;
	}
}

// ---------------------------------------------------------------------------
//  Per-zombie changes
// ---------------------------------------------------------------------------

vd_twist_zombie_loop( id )
{
	level endon( "vd_twist_end" );
	level endon( "end_game" );

	if ( id != "sprint" && id != "glass" && id != "iron" )
	{
		return;
	}

	for ( ;; )
	{
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( !IsDefined( z ) || !IsAlive( z ) || is_true( z.vd_is_boss ) )
			{
				continue;
			}
			if ( !IsDefined( z.animname ) || z.animname != "zombie" || !is_true( z.zombie_init_done ) )
			{
				continue;
			}

			if ( id == "sprint" )
			{
				// Stock code can reset the speed; keep putting the sprint back.
				// Crawlers keep their crawl.
				if ( is_true( z.has_legs ) && IsDefined( z.zombie_move_speed ) && z.zombie_move_speed != "sprint" )
				{
					z maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
				}
				continue;
			}

			if ( IsDefined( z.vd_twist_round ) && z.vd_twist_round == level.round_number )
			{
				continue;
			}
			z.vd_twist_round = level.round_number;

			scale = 0.5;
			if ( id == "iron" )
			{
				scale = 1.5;
			}
			z.maxhealth = int( z.maxhealth * scale );
			z.health = int( z.health * scale );
			if ( z.maxhealth < 1 )
			{
				z.maxhealth = 1;
			}
			if ( z.health < 1 )
			{
				z.health = 1;
			}
		}
		wait 0.25;
	}
}

// ---------------------------------------------------------------------------
//  One-shot twists
// ---------------------------------------------------------------------------

vd_twist_alive_players()
{
	alive = [];
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( is_player_valid( players[i] ) )
		{
			alive[alive.size] = players[i];
		}
	}
	return alive;
}

vd_twist_supply_drop()
{
	level endon( "end_game" );
	wait 2;
	alive = vd_twist_alive_players();
	if ( alive.size == 0 )
	{
		return;
	}
	target = alive[RandomInt( alive.size )];
	level thread maps\_zombiemode_powerups::specific_powerup_drop( "full_ammo", target.origin );
}

vd_twist_payday()
{
	points = GetDvarInt( "vd_twist_payday" );
	if ( points <= 0 )
	{
		return;
	}
	alive = vd_twist_alive_players();
	for ( i = 0; i < alive.size; i++ )
	{
		alive[i] maps\_zombiemode_score::add_to_player_score( points );
	}
	if ( alive.size > 0 )
	{
		iprintlnbold( "^5IRON ZOMBIES^7 survived: +" + points + " points" );
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_twist_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_twist_now" ) != "" )
		{
			id = GetDvar( "vd_twist_now" );
			SetDvar( "vd_twist_now", "" );
			if ( id == "random" || id == "1" )
			{
				id = vd_twist_pick_random();
			}
			if ( !vd_twist_is_valid( id ) )
			{
				iprintln( "^5VD twist^7 unknown twist: sprint glass iron double insta supply random" );
			}
			else if ( level.vd_twist != "" )
			{
				iprintln( "^5VD twist^7 already running: " + level.vd_twist );
			}
			else
			{
				level thread vd_twist_start( id );
			}
		}

		if ( GetDvar( "vd_twist_status" ) != "" )
		{
			SetDvar( "vd_twist_status", "" );
			current = "none";
			if ( level.vd_twist != "" )
			{
				current = level.vd_twist;
			}
			every = GetDvarInt( "vd_twist_every" );
			next = "off";
			if ( every > 0 )
			{
				next = "round " + ( ( int( level.round_number / every ) + 1 ) * every );
			}
			iprintln( "^5VD twist^7 round " + level.round_number + "  now " + current + "  pending " + level.vd_twist_pending + "  next " + next );
		}
	}
}
