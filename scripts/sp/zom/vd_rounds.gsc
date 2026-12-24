// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_rounds.gsc : faster games
//
//    * ZOMBIES LEFT counter at the top of the screen (+ BOSS when one is up)
//    * Start at round vd_start_round (default 5). Each player gets
//      vd_skip_points per skipped round, and kits get 8 XP per skipped round.
//      If the first dog round would be skipped, it is moved to 2-3 rounds
//      after the start.
//    * Early rounds (below vd_fast_until) spawn zombies at most
//      vd_fast_spawn seconds apart instead of the slow stock trickle.
//    * Last few zombies of a round (vd_last_sprint) sprint to you.
//    * Shorter break between rounds (vd_round_break seconds, stock 10).
//
//  Dvars:
//    vd_rounds 1|0         everything in this file on / off (read at map start)
//    vd_counter 1|0        zombies left counter
//    vd_start_round 5      first round (1 = stock)
//    vd_skip_points 500    points per skipped round, per player
//    vd_fast_until 10      fast spawning in rounds below this (0 = off)
//    vd_fast_spawn 0.75    max seconds between spawns in those rounds
//    vd_last_sprint 3      the last N zombies sprint (0 = off)
//    vd_round_break 6      seconds between rounds (stock 10)
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_rnd_strings();
	level thread vd_rnd_boot();
}

init()
{
	vd_rnd_strings();
	level thread vd_rnd_boot();
}

// HUD text must be plain "..." strings: the game draws nothing for custom &"..." text.
vd_rnd_strings()
{
	if ( is_true( level.vd_rnd_strings_ready ) )
	{
		return;
	}
	level.vd_rnd_strings_ready = true;
	level.vd_rnd_ui = [];
	level.vd_rnd_ui["left"] = "ZOMBIES LEFT";
	level.vd_rnd_ui["boss"] = "+ BOSS";
}

vd_rnd_boot()
{
	if ( is_true( level.vd_rnd_booted ) )
	{
		return;
	}
	level.vd_rnd_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_rnd_dvar_default( "vd_rounds", "1" );
	vd_rnd_dvar_default( "vd_counter", "1" );
	vd_rnd_dvar_default( "vd_start_round", "5" );
	vd_rnd_dvar_default( "vd_skip_points", "500" );
	vd_rnd_dvar_default( "vd_fast_until", "10" );
	vd_rnd_dvar_default( "vd_fast_spawn", "0.75" );
	vd_rnd_dvar_default( "vd_last_sprint", "3" );
	vd_rnd_dvar_default( "vd_round_break", "6" );

	if ( GetDvarInt( "vd_rounds" ) != 1 )
	{
		return;
	}

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["all_players_connected"] ) )
	{
		wait 0.5;
	}
	flag_wait( "all_players_connected" );

	// difficulty_init has run by now (same frame as the flag); round_start
	// waits at least 2 s before it reads the round number.
	wait 0.05;
	vd_rnd_skip_start();
	vd_rnd_set_break();

	level thread vd_rnd_fast_spawn_watch();
	level thread vd_rnd_last_sprint_watch();
	if ( GetDvarInt( "vd_counter" ) == 1 )
	{
		level thread vd_rnd_counter();
	}
}

vd_rnd_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

// ---------------------------------------------------------------------------
//  Start round
// ---------------------------------------------------------------------------

vd_rnd_skip_start()
{
	start = GetDvarInt( "vd_start_round" );
	if ( start > 50 )
	{
		start = 50;
	}
	if ( start <= 1 || level.round_number != 1 )
	{
		return;
	}

	skipped = start - 1;
	level.round_number = start;
	level.first_round = false;
	level.vd_skipped_rounds = skipped;

	// Same speed and spawn rate stock would have reached by this round.
	if ( IsDefined( level.zombie_vars["zombie_move_speed_multiplier"] ) )
	{
		level.zombie_move_speed = start * level.zombie_vars["zombie_move_speed_multiplier"];
	}
	delay = level.zombie_vars["zombie_spawn_delay"];
	for ( i = 0; i < skipped; i++ )
	{
		delay = delay * 0.95;
	}
	if ( delay < 0.08 )
	{
		delay = 0.08;
	}
	level.zombie_vars["zombie_spawn_delay"] = delay;

	level thread vd_rnd_fix_dogs( start );
	level thread vd_rnd_skip_points( skipped );
}

// Stock checks "round == next_dog_round" after each round, so a first dog
// round at or before the start round would never happen.
vd_rnd_fix_dogs( start )
{
	for ( i = 0; i < 20 && !IsDefined( level.next_dog_round ); i++ )
	{
		wait 0.5;
	}
	if ( !is_true( level.dog_rounds_enabled ) || !IsDefined( level.next_dog_round ) )
	{
		return;
	}
	if ( level.next_dog_round <= start )
	{
		level.next_dog_round = start + RandomIntRange( 2, 4 );
	}
}

vd_rnd_skip_points( skipped )
{
	while ( !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );
	wait 1;

	points = GetDvarInt( "vd_skip_points" ) * skipped;
	points = int( points / 10 ) * 10;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( points > 0 )
		{
			players[i] maps\_zombiemode_score::add_to_player_score( points );
		}
	}
	if ( points > 0 )
	{
		iprintlnbold( "^3Early rounds skipped^7 - starting at round " + level.round_number + ", +" + points + " points each" );
	}
	else
	{
		iprintlnbold( "^3Early rounds skipped^7 - starting at round " + level.round_number );
	}
}

vd_rnd_set_break()
{
	seconds = GetDvarFloat( "vd_round_break" );
	if ( seconds <= 0 )
	{
		return;
	}
	if ( seconds < 4 )
	{
		seconds = 4;
	}
	if ( seconds > 30 )
	{
		seconds = 30;
	}
	level.zombie_vars["zombie_between_round_time"] = seconds;
}

// ---------------------------------------------------------------------------
//  Fast early rounds
// ---------------------------------------------------------------------------

// Lower the spawn delay for the round, then put the stock value back before
// stock lowers it by 5% at the end of the round.
vd_rnd_fast_spawn_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );

		limit = GetDvarFloat( "vd_fast_spawn" );
		if ( level.round_number >= GetDvarInt( "vd_fast_until" ) || limit <= 0 || flag( "dog_round" ) )
		{
			continue;
		}
		if ( limit < 0.1 )
		{
			limit = 0.1;
		}

		stock = level.zombie_vars["zombie_spawn_delay"];
		if ( stock > limit )
		{
			level.zombie_vars["zombie_spawn_delay"] = limit;
			level waittill( "end_of_round" );
			level.zombie_vars["zombie_spawn_delay"] = stock;
		}
	}
}

// When every zombie of the round has spawned and only a few are left, they
// sprint. Only normal zombies with legs; dogs and special enemies are left alone.
vd_rnd_last_sprint_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 1;
		n = GetDvarInt( "vd_last_sprint" );
		if ( n <= 0 || level.zombie_total > 0 || flag( "dog_round" ) || level.intermission )
		{
			continue;
		}
		zombies = GetAiSpeciesArray( "axis", "all" );
		if ( zombies.size == 0 || zombies.size > n )
		{
			continue;
		}
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( !IsDefined( z ) || !IsAlive( z ) || !IsDefined( z.animname ) || z.animname != "zombie" )
			{
				continue;
			}
			if ( !is_true( z.has_legs ) || !is_true( z.zombie_init_done ) )
			{
				continue;
			}
			if ( IsDefined( z.zombie_move_speed ) && z.zombie_move_speed != "sprint" )
			{
				z maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
			}
		}
	}
}

// ---------------------------------------------------------------------------
//  ZOMBIES LEFT counter (one HUD for everyone, numbers only via SetValue)
// ---------------------------------------------------------------------------

vd_rnd_hud( x, align, scale, color )
{
	hud = NewHudElem();
	hud.alignX = align;
	hud.alignY = "top";
	hud.horzAlign = "center";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = 8;
	hud.font = "default";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 0;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_rnd_counter()
{
	level endon( "end_game" );

	label = vd_rnd_hud( -4, "right", 1.5, ( 0.8, 0.8, 0.8 ) );
	label SetText( level.vd_rnd_ui["left"] );
	value = vd_rnd_hud( 4, "left", 1.5, ( 1, 0.8, 0.2 ) );
	boss = undefined;	// made only while the boss lives (31 elements is the limit)

	while ( !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	last = -1;
	for ( ;; )
	{
		wait 0.25;

		left = level.zombie_total + get_enemy_count();
		in_round = !level.intermission && left > 0;

		if ( !in_round )
		{
			label.alpha = 0;
			value.alpha = 0;
			if ( IsDefined( boss ) )
			{
				boss Destroy();
				boss = undefined;
			}
			continue;
		}

		label.alpha = 1;
		value.alpha = 1;
		if ( left != last )
		{
			value SetValue( left );
			last = left;
		}

		alive = IsDefined( level.vd_boss ) && IsAlive( level.vd_boss );
		if ( alive && !IsDefined( boss ) )
		{
			boss = vd_rnd_hud( 48, "left", 1.5, ( 1, 0.2, 0.2 ) );
			boss SetText( level.vd_rnd_ui["boss"] );
			boss.alpha = 1;
		}
		else if ( !alive && IsDefined( boss ) )
		{
			boss Destroy();
			boss = undefined;
		}
	}
}
