// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_challenges.gsc : round challenges
//
//  From round vd_chal_start (10), every vd_chal_every (3) rounds rolls a
//  challenge for the whole team. It shows under the ZOMBIES LEFT counter.
//
//      HEADSHOTS ONLY       every zombie a player kills dies to a headshot
//                           (traps are fine; knife, explosives, wonder
//                           weapons and body shots fail it)
//      KNIFE THE LAST ONE   the last zombie of the round dies to a knife
//      NO MYSTERY BOX       nobody uses the box
//      NOBODY GOES DOWN     no player goes down
//      BEAT THE CLOCK       finish the round before the timer runs out
//                           (1.2 s per zombie + 30 s)
//
//  Finish it: every player gets 10 points per reward unit: vd_chal_xp (30) + the round number,
//  +vd_chal_streak_xp (10) more for every challenge in a row you finished
//  before it. Fail it: nothing lost but the streak. A player bleeding out
//  also ends the streak.
//  Never in dog rounds.
//
//  Dvars:
//    vd_challenges 1|0     on / off (read at map start)
//    vd_chal_start 10      first round that can have a challenge
//    vd_chal_every 3       a challenge every N rounds
//    vd_chal_xp 30         base reward (x10 points)
//    vd_chal_streak_xp 10  extra reward per challenge in the streak (x10 points)
//  Test shortcuts (host console):
//    vd_chal_next 1        the next round gets a challenge (any round)
//    vd_chal_status 1      print state
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_ch_precache();
	level thread vd_ch_boot();
}

init()
{
	vd_ch_precache();
	level thread vd_ch_boot();
}

// HUD text must be precached &"..." strings or BO1 draws nothing.
vd_ch_precache()
{
	if ( is_true( level.vd_ch_precached ) )
	{
		return;
	}
	level.vd_ch_precached = true;
	ui = [];
	ui["headshots"] = &"CHALLENGE: HEADSHOTS ONLY";
	ui["knife_last"] = &"CHALLENGE: KNIFE THE LAST ZOMBIE";
	ui["no_box"] = &"CHALLENGE: NO MYSTERY BOX";
	ui["no_down"] = &"CHALLENGE: NOBODY GOES DOWN";
	ui["clock"] = &"CHALLENGE: BEAT THE CLOCK";
	ui["failed"] = &"FAILED";
	level.vd_ch_ui = ui;
	keys = GetArrayKeys( ui );
	for ( i = 0; i < keys.size; i++ )
	{
		PrecacheString( ui[ keys[i] ] );
	}
}

vd_ch_boot()
{
	if ( is_true( level.vd_ch_booted ) )
	{
		return;
	}
	level.vd_ch_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_ch_dvar_default( "vd_challenges", "1" );
	vd_ch_dvar_default( "vd_chal_start", "10" );
	vd_ch_dvar_default( "vd_chal_every", "3" );
	vd_ch_dvar_default( "vd_chal_xp", "30" );
	vd_ch_dvar_default( "vd_chal_streak_xp", "10" );
	SetDvar( "vd_chal_next", "" );
	SetDvar( "vd_chal_status", "" );

	if ( GetDvarInt( "vd_challenges" ) != 1 )
	{
		return;
	}

	level.vd_ch_id = "";
	level.vd_ch_failed = false;
	level.vd_ch_streak = 0;
	level.vd_ch_done = 0;
	level.vd_ch_force = false;
	level.vd_ch_last = "";

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_ch_on_death );
	level thread vd_ch_hud();
	level thread vd_ch_round_watch();
	level thread vd_ch_down_watch();
	level thread vd_ch_shortcut_watch();
}

vd_ch_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_ch_dog_round()
{
	return IsDefined( level.flag["dog_round"] ) && flag( "dog_round" );
}

// ---------------------------------------------------------------------------
//  Rounds
// ---------------------------------------------------------------------------

vd_ch_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		level.vd_ch_id = "";
		level.vd_ch_failed = false;

		if ( vd_ch_dog_round() )
		{
			continue;
		}
		if ( !level.vd_ch_force )
		{
			every = GetDvarInt( "vd_chal_every" );
			if ( every < 1 )
			{
				every = 1;
			}
			if ( level.round_number < GetDvarInt( "vd_chal_start" ) || level.round_number % every != 0 )
			{
				continue;
			}
		}
		level.vd_ch_force = false;

		// Let round_spawning set zombie_total first.
		wait 0.5;
		vd_ch_start( vd_ch_pick() );
		level waittill( "end_of_round" );
		vd_ch_finish();
	}
}

vd_ch_pick()
{
	list = [];
	list[ list.size ] = "headshots";
	list[ list.size ] = "knife_last";
	list[ list.size ] = "no_down";
	list[ list.size ] = "clock";
	if ( IsDefined( level.chest_accessed ) )
	{
		list[ list.size ] = "no_box";
	}
	for ( tries = 0; tries < 10; tries++ )
	{
		id = list[ RandomInt( list.size ) ];
		if ( id != level.vd_ch_last )
		{
			return id;
		}
	}
	return list[0];
}

vd_ch_name( id )
{
	switch ( id )
	{
		case "headshots":
			return "HEADSHOTS ONLY";
		case "knife_last":
			return "KNIFE THE LAST ZOMBIE";
		case "no_box":
			return "NO MYSTERY BOX";
		case "no_down":
			return "NOBODY GOES DOWN";
		case "clock":
			return "BEAT THE CLOCK";
	}
	return "";
}

vd_ch_start( id )
{
	level.vd_ch_id = id;
	level.vd_ch_last = id;
	level.vd_ch_failed = false;
	level.vd_ch_last_mod = undefined;
	level.vd_ch_last_player = false;

	if ( id == "no_box" )
	{
		level.vd_ch_box_start = level.chest_accessed;
		level thread vd_ch_box_watch();
	}
	if ( id == "clock" )
	{
		count = level.zombie_total + get_enemy_count();
		level.vd_ch_clock = int( count * 1.2 ) + 30;
		level thread vd_ch_clock_watch( level.vd_ch_clock );
	}

	level notify( "vd_ch_hud" );
	iprintln( "^5CHALLENGE^7 - " + vd_ch_name( id ) + "  (+" + vd_ch_reward() * 10 + " points)" );
}

vd_ch_reward()
{
	return GetDvarInt( "vd_chal_xp" ) + level.round_number + GetDvarInt( "vd_chal_streak_xp" ) * level.vd_ch_streak;
}

vd_ch_fail( reason )
{
	if ( level.vd_ch_id == "" || level.vd_ch_failed )
	{
		return;
	}
	level.vd_ch_failed = true;
	if ( level.vd_ch_streak > 0 )
	{
		iprintln( "^1CHALLENGE FAILED^7 - " + reason + "  (streak of " + level.vd_ch_streak + " lost)" );
	}
	else
	{
		iprintln( "^1CHALLENGE FAILED^7 - " + reason );
	}
	level.vd_ch_streak = 0;
	level notify( "vd_ch_hud" );
}

vd_ch_finish()
{
	id = level.vd_ch_id;
	if ( id == "" )
	{
		return;
	}

	if ( id == "knife_last" && !level.vd_ch_failed )
	{
		if ( !is_true( level.vd_ch_last_player ) || !IsDefined( level.vd_ch_last_mod ) || level.vd_ch_last_mod != "MOD_MELEE" )
		{
			vd_ch_fail( "the last zombie was not knifed" );
		}
	}

	if ( !level.vd_ch_failed )
	{
		xp = vd_ch_reward();
		level.vd_ch_streak++;
		level.vd_ch_done++;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			players[i] notify( "vd_bonus_xp", xp );
		}
		iprintln( "^5CHALLENGE COMPLETE^7 +" + xp * 10 + " points  (streak " + level.vd_ch_streak + ")" );
	}

	level.vd_ch_id = "";
	level notify( "vd_ch_end" );
	level notify( "vd_ch_hud" );
}

// ---------------------------------------------------------------------------
//  Checks
// ---------------------------------------------------------------------------

// Stock death callback: self = the dead zombie.
vd_ch_on_death()
{
	if ( level.vd_ch_id == "" )
	{
		return;
	}
	killer = self.attacker;
	by_player = IsDefined( killer ) && IsPlayer( killer );

	// Remembered for KNIFE THE LAST ZOMBIE; checked when the round ends.
	level.vd_ch_last_player = by_player;
	level.vd_ch_last_mod = self.damagemod;

	if ( level.vd_ch_id == "headshots" && by_player )
	{
		loc = self.damagelocation;
		head = IsDefined( loc ) && ( loc == "head" || loc == "helmet" );
		mod = self.damagemod;
		bullet = IsDefined( mod ) && ( mod == "MOD_PISTOL_BULLET" || mod == "MOD_RIFLE_BULLET" );
		if ( !head || !bullet )
		{
			vd_ch_fail( killer.playername + " got a kill that was not a headshot" );
		}
	}
}

vd_ch_down_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !is_true( players[i].vd_ch_listening ) )
			{
				players[i].vd_ch_listening = true;
				players[i] thread vd_ch_player_down();
			}
		}
		wait 2;
	}
}

vd_ch_player_down()
{
	self endon( "disconnect" );
	self thread vd_ch_player_bleed();
	for ( ;; )
	{
		self waittill( "player_downed" );
		if ( level.vd_ch_id == "no_down" )
		{
			vd_ch_fail( self.playername + " went down" );
		}
	}
}

// Bleeding out (not revived) ends the challenge streak.
vd_ch_player_bleed()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "bled_out" );
		if ( level.vd_ch_streak > 0 )
		{
			level.vd_ch_streak = 0;
			iprintln( "^1CHALLENGE STREAK^7 lost - " + self.playername + " bled out" );
		}
	}
}

vd_ch_box_watch()
{
	level endon( "end_game" );
	level endon( "vd_ch_end" );
	while ( level.vd_ch_id == "no_box" )
	{
		if ( level.chest_accessed != level.vd_ch_box_start )
		{
			vd_ch_fail( "someone used the box" );
			return;
		}
		wait 0.25;
	}
}

vd_ch_clock_watch( seconds )
{
	level endon( "end_game" );
	level endon( "vd_ch_end" );
	level.vd_ch_clock_end = GetTime() + seconds * 1000;
	wait seconds;
	if ( level.vd_ch_id == "clock" )
	{
		vd_ch_fail( "out of time" );
	}
}

// ---------------------------------------------------------------------------
//  HUD (under the ZOMBIES LEFT counter)
// ---------------------------------------------------------------------------

vd_ch_text( y, color )
{
	hud = NewHudElem();
	hud.alignX = "center";
	hud.alignY = "top";
	hud.horzAlign = "center";
	hud.vertAlign = "top";
	hud.x = 0;
	hud.y = y;
	hud.font = "default";
	hud.fontScale = 1.4;
	hud.color = color;
	hud.alpha = 0;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

// Made only while a challenge runs (BO1 shows about 31 HUD elements per
// player in total, so nothing is kept around hidden).
vd_ch_hud()
{
	level endon( "end_game" );
	line = undefined;
	status = undefined;
	for ( ;; )
	{
		id = level.vd_ch_id;
		if ( id == "" )
		{
			if ( IsDefined( line ) )
			{
				line Destroy();
				status Destroy();
				line = undefined;
				status = undefined;
			}
			level waittill( "vd_ch_hud" );
			continue;
		}
		if ( !IsDefined( line ) )
		{
			line = vd_ch_text( 50, ( 0.5, 0.8, 1 ) );
			status = vd_ch_text( 68, ( 1, 1, 1 ) );
		}
		line SetText( level.vd_ch_ui[ id ] );
		line.alpha = 1;
		status.alpha = 0;
		if ( level.vd_ch_failed )
		{
			line.alpha = 0.4;
			status.color = ( 1, 0.3, 0.3 );
			status SetText( level.vd_ch_ui["failed"] );
			status.alpha = 1;
		}
		else if ( id == "clock" && IsDefined( level.vd_ch_clock_end ) )
		{
			left = ( level.vd_ch_clock_end - GetTime() ) / 1000;
			if ( left > 0 )
			{
				status.color = ( 1, 1, 1 );
				status SetTimer( left );
				status.alpha = 1;
			}
		}
		level waittill( "vd_ch_hud" );
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_ch_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_chal_next" ) != "" )
		{
			SetDvar( "vd_chal_next", "" );
			level.vd_ch_force = true;
			iprintln( "^5VD challenge^7 next round has a challenge" );
		}

		if ( GetDvar( "vd_chal_status" ) != "" )
		{
			SetDvar( "vd_chal_status", "" );
			state = "none";
			if ( level.vd_ch_id != "" )
			{
				state = vd_ch_name( level.vd_ch_id );
				if ( level.vd_ch_failed )
				{
					state = state + " (failed)";
				}
			}
			iprintln( "^5VD challenge^7 round " + level.round_number + "  now " + state + "  streak " + level.vd_ch_streak + "  done " + level.vd_ch_done );
		}
	}
}
