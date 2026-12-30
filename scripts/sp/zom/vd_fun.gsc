// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_fun.gsc : kill streaks + golden zombie
//
//      KILL STREAKS   kills in a row without getting hit:
//                     30 ON FIRE +250, 60 UNSTOPPABLE +500,
//                     100 UNTOUCHABLE +1000 (then every 100 more: +1000).
//                     Any damage or going down resets your streak.
//      GOLDEN ZOMBIE  from round vd_gold_round (8), once per round (not dog
//                     rounds), one normal zombie glows gold and sprints.
//                     Its killer gets 250 + 25 x round points, and half the
//                     time it drops Double Points or Insta-Kill.
//
//  Delete this file to remove both. Dvars:
//    vd_fun 1|0          on / off (read at map start)
//    vd_gold_round 8     first round with a golden zombie
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_fn_boot();
}

init()
{
	level thread vd_fn_boot();
}

vd_fn_boot()
{
	if ( is_true( level.vd_fn_booted ) )
	{
		return;
	}
	level.vd_fn_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	if ( GetDvar( "vd_fun" ) == "" )
	{
		SetDvar( "vd_fun", "1" );
	}
	if ( GetDvar( "vd_gold_round" ) == "" )
	{
		SetDvar( "vd_gold_round", "8" );
	}
	if ( GetDvarInt( "vd_fun" ) != 1 )
	{
		return;
	}

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_fn_on_death );
	level thread vd_fn_player_watch();
	level thread vd_fn_gold_watch();
}

vd_fn_tell_all( text )
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] IPrintLnBold( text );
	}
}

// ---------------------------------------------------------------------------
//  Kill streaks
// ---------------------------------------------------------------------------

vd_fn_player_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !is_true( players[i].vd_fn_on ) )
			{
				players[i].vd_fn_on = true;
				players[i].vd_fn_streak = 0;
				players[i] thread vd_fn_hit_watch();
			}
		}
		wait 1;
	}
}

// Health going down (a hit) or a down resets the streak. Healing is fine.
vd_fn_hit_watch()
{
	self endon( "disconnect" );
	level endon( "end_game" );
	last = self.health;
	for ( ;; )
	{
		wait 0.1;
		if ( self maps\_laststand::player_is_in_laststand() || self.sessionstate != "playing" )
		{
			self vd_fn_reset();
			last = self.health;
			continue;
		}
		if ( self.health < last )
		{
			self vd_fn_reset();
		}
		last = self.health;
	}
}

vd_fn_reset()
{
	if ( self.vd_fn_streak >= 30 )
	{
		self IPrintLnBold( "Streak over: " + self.vd_fn_streak + " kills" );
	}
	self.vd_fn_streak = 0;
}

vd_fn_streak_kill()
{
	if ( !IsDefined( self.vd_fn_streak ) )
	{
		self.vd_fn_streak = 0;
	}
	self.vd_fn_streak++;
	n = self.vd_fn_streak;

	name = "";
	pts = 0;
	if ( n == 30 )
	{
		name = "is ON FIRE";
		pts = 250;
	}
	else if ( n == 60 )
	{
		name = "is UNSTOPPABLE";
		pts = 500;
	}
	else if ( n >= 100 && n % 100 == 0 )
	{
		name = "is UNTOUCHABLE";
		pts = 1000;
	}
	if ( pts > 0 )
	{
		self maps\_zombiemode_score::add_to_player_score( pts );
		vd_fn_tell_all( self.playername + " " + name + " - " + n + " kills untouched (+" + pts + ")" );
		self PlaySound( "zmb_cha_ching" );
	}
}

// ---------------------------------------------------------------------------
//  Golden zombie
// ---------------------------------------------------------------------------

vd_fn_gold_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		if ( level.round_number < GetDvarInt( "vd_gold_round" ) )
		{
			continue;
		}
		if ( IsDefined( level.flag["dog_round"] ) && flag( "dog_round" ) )
		{
			continue;
		}
		level thread vd_fn_gold_round();
	}
}

vd_fn_gold_round()
{
	level endon( "end_of_round" );
	level endon( "end_game" );
	wait 8 + RandomInt( 20 );

	for ( tries = 0; tries < 30; tries++ )
	{
		z = vd_fn_gold_pick();
		if ( IsDefined( z ) )
		{
			z vd_fn_make_gold();
			return;
		}
		wait 2;
	}
}

// A plain zombie already in the map: not the boss, bounty or an elite
// (those all have their own damage override).
vd_fn_gold_pick()
{
	zombies = GetAiSpeciesArray( "axis", "all" );
	ok = [];
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsDefined( z ) || !IsAlive( z ) || !IsDefined( z.animname ) || z.animname != "zombie" )
		{
			continue;
		}
		if ( IsDefined( z.overrideActorDamage ) || is_true( z.vd_elite ) || is_true( z.vd_gold ) || IsDefined( z.vd_fiend ) )
		{
			continue;
		}
		if ( !is_true( z.completed_emerging_into_playable_area ) )
		{
			continue;
		}
		ok[ ok.size ] = z;
	}
	if ( !ok.size )
	{
		return undefined;
	}
	return ok[ RandomInt( ok.size ) ];
}

vd_fn_make_gold()
{
	self.vd_gold = true;
	fx = "powerup_on_caution";
	if ( !IsDefined( level._effect[ fx ] ) )
	{
		fx = "powerup_on";
	}
	if ( IsDefined( level._effect[ fx ] ) )
	{
		PlayFxOnTag( level._effect[ fx ], self, "j_spine4" );
		PlayFxOnTag( level._effect[ fx ], self, "j_head" );
	}
	self maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
	vd_fn_tell_all( "A GOLDEN ZOMBIE is loose - kill it for a big payout" );
}

// ---------------------------------------------------------------------------
//  Kills
// ---------------------------------------------------------------------------

vd_fn_on_death()
{
	killer = self.attacker;
	if ( !IsDefined( killer ) || !IsPlayer( killer ) )
	{
		return;
	}
	killer vd_fn_streak_kill();

	if ( !is_true( self.vd_gold ) )
	{
		return;
	}
	pts = 250 + 25 * level.round_number;
	killer maps\_zombiemode_score::add_to_player_score( pts );
	vd_fn_tell_all( killer.playername + " killed the GOLDEN ZOMBIE (+" + pts + ")" );
	if ( RandomInt( 2 ) == 0 )
	{
		drop = "double_points";
		if ( RandomInt( 2 ) == 0 )
		{
			drop = "insta_kill";
		}
		if ( IsDefined( level.zombie_include_powerups ) && IsDefined( level.zombie_include_powerups[ drop ] ) )
		{
			level thread maps\_zombiemode_powerups::specific_powerup_drop( drop, self.origin );
		}
	}
}
