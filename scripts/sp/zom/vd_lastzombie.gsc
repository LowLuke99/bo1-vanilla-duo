// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_lastzombie.gsc : find the last zombie
//
//  When every zombie of the round has spawned and only one is left, a timer
//  starts. If that same zombie is still alive after vd_lastping_time seconds:
//    * it gets the yellow "caution" powerup glow (the boss is green)
//    * each player sees "LAST ZOMBIE  <metres>m  <direction>" under the
//      ZOMBIES LEFT counter, updated 4 times a second
//  Direction is from where the player is looking: AHEAD, LEFT, RIGHT or
//  BEHIND, with ABOVE / BELOW when it is on another floor.
//  Everything clears when the zombie dies or the round ends.
//
//  Dvars:
//    vd_lastping 1|0        on / off (read at map start)
//    vd_lastping_time 30    seconds the last zombie must hide first (min 5)
//
//  HUD note: changing numbers use SetValue and the direction text comes from
//  a fixed set of strings, so the game's localized string limit is never hit.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_lz_precache();
	level thread vd_lz_boot();
}

init()
{
	vd_lz_precache();
	level thread vd_lz_boot();
}

// HUD text must be precached &"..." strings or BO1 draws nothing.
vd_lz_precache()
{
	if ( is_true( level.vd_lz_precached ) )
	{
		return;
	}
	level.vd_lz_precached = true;
	ui = [];
	ui["label"] = &"LAST ZOMBIE";
	ui["unit"] = &"m";
	ui["AHEAD"] = &"AHEAD";
	ui["AHEAD ABOVE"] = &"AHEAD ABOVE";
	ui["AHEAD BELOW"] = &"AHEAD BELOW";
	ui["LEFT"] = &"LEFT";
	ui["LEFT ABOVE"] = &"LEFT ABOVE";
	ui["LEFT BELOW"] = &"LEFT BELOW";
	ui["RIGHT"] = &"RIGHT";
	ui["RIGHT ABOVE"] = &"RIGHT ABOVE";
	ui["RIGHT BELOW"] = &"RIGHT BELOW";
	ui["BEHIND"] = &"BEHIND";
	ui["BEHIND ABOVE"] = &"BEHIND ABOVE";
	ui["BEHIND BELOW"] = &"BEHIND BELOW";
	level.vd_lz_ui = ui;
	keys = GetArrayKeys( ui );
	for ( i = 0; i < keys.size; i++ )
	{
		PrecacheString( ui[ keys[i] ] );
	}
}

vd_lz_boot()
{
	if ( is_true( level.vd_lz_booted ) )
	{
		return;
	}
	level.vd_lz_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_lz_dvar_default( "vd_lastping", "1" );
	vd_lz_dvar_default( "vd_lastping_time", "30" );

	if ( GetDvarInt( "vd_lastping" ) != 1 )
	{
		return;
	}

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	level thread vd_lz_watch();
}

vd_lz_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

// ---------------------------------------------------------------------------
//  Watch for one zombie hiding
// ---------------------------------------------------------------------------

vd_lz_watch()
{
	level endon( "end_game" );

	last = undefined;
	alone_for = 0;

	for ( ;; )
	{
		wait 1;

		z = vd_lz_only_zombie();
		if ( !IsDefined( z ) )
		{
			last = undefined;
			alone_for = 0;
			continue;
		}

		if ( !IsDefined( last ) || last != z )
		{
			last = z;
			alone_for = 0;
			continue;
		}

		alone_for++;
		limit = GetDvarInt( "vd_lastping_time" );
		if ( limit < 5 )
		{
			limit = 5;
		}
		if ( alone_for < limit || is_true( z.vd_lz_pinged ) )
		{
			continue;
		}

		z.vd_lz_pinged = true;
		vd_lz_ping( z );

		// Wait until it dies or the round moves on, then look again.
		last = undefined;
		alone_for = 0;
	}
}

// Returns the single enemy left in the round, or undefined.
vd_lz_only_zombie()
{
	if ( level.intermission || level.zombie_total > 0 )
	{
		return undefined;
	}
	zombies = GetAiSpeciesArray( "axis", "all" );
	if ( zombies.size != 1 )
	{
		return undefined;
	}
	z = zombies[0];
	if ( !IsDefined( z ) || !IsAlive( z ) )
	{
		return undefined;
	}
	return z;
}

// ---------------------------------------------------------------------------
//  Reveal
// ---------------------------------------------------------------------------

vd_lz_ping( z )
{
	// The boss and the bounty (vd_bounty.gsc) already glow.
	is_boss = ( IsDefined( level.vd_boss ) && level.vd_boss == z ) || is_true( z.vd_is_bounty );
	// Caution (yellow) glow, so it is not mistaken for the green boss.
	fx = level._effect["powerup_on_caution"];
	if ( !IsDefined( fx ) )
	{
		fx = level._effect["powerup_on"];
	}
	if ( !is_boss && IsDefined( fx ) )
	{
		PlayFxOnTag( fx, z, "j_spine4" );
	}

	iprintln( "^3Last zombie revealed" );

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_lz_player_hud( z );
	}

	vd_lz_wait_gone( z );
	level notify( "vd_lz_clear" );
}

vd_lz_wait_gone( z )
{
	level endon( "end_game" );
	while ( IsDefined( z ) && IsAlive( z ) && !level.intermission )
	{
		wait 0.25;
	}
}

// ---------------------------------------------------------------------------
//  Per-player HUD. self = player
// ---------------------------------------------------------------------------

vd_lz_text( x, align, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = align;
	hud.alignY = "top";
	hud.horzAlign = "center";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = 28;
	hud.font = "default";
	hud.fontScale = 1.4;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_lz_player_hud( z )
{
	self endon( "disconnect" );

	label = self vd_lz_text( -30, "right", ( 0.4, 1, 0.4 ) );
	label SetText( level.vd_lz_ui["label"] );
	dist = self vd_lz_text( -24, "left", ( 1, 0.8, 0.2 ) );
	unit = self vd_lz_text( 18, "left", ( 1, 0.8, 0.2 ) );
	unit SetText( level.vd_lz_ui["unit"] );
	dir = self vd_lz_text( 40, "left", ( 0.9, 0.9, 0.9 ) );

	self thread vd_lz_hud_loop( z, dist, dir );

	level waittill_any( "vd_lz_clear", "end_game" );

	self notify( "vd_lz_hud_done" );
	label Destroy();
	dist Destroy();
	unit Destroy();
	dir Destroy();
}

vd_lz_hud_loop( z, dist, dir )
{
	self endon( "disconnect" );
	self endon( "vd_lz_hud_done" );
	level endon( "vd_lz_clear" );

	last_m = -1;
	last_dir = "";

	while ( IsDefined( z ) && IsAlive( z ) )
	{
		m = int( Distance( self.origin, z.origin ) / 39.37 );
		if ( m != last_m )
		{
			dist SetValue( m );
			last_m = m;
		}

		d = self vd_lz_direction( z.origin );
		if ( d != last_dir )
		{
			dir SetText( level.vd_lz_ui[ d ] );
			last_dir = d;
		}

		wait 0.25;
	}
}

// One of 12 fixed strings, from where the player is looking.
vd_lz_direction( target )
{
	delta = target - self.origin;

	yaw = VectorToAngles( ( delta[0], delta[1], 0 ) )[1] - self GetPlayerAngles()[1];
	while ( yaw > 180 )
	{
		yaw -= 360;
	}
	while ( yaw < -180 )
	{
		yaw += 360;
	}

	// Positive yaw is to the player's left.
	if ( yaw > -45 && yaw < 45 )
	{
		d = "AHEAD";
	}
	else if ( yaw >= 45 && yaw <= 135 )
	{
		d = "LEFT";
	}
	else if ( yaw <= -45 && yaw >= -135 )
	{
		d = "RIGHT";
	}
	else
	{
		d = "BEHIND";
	}

	if ( delta[2] > 120 )
	{
		d = d + " ABOVE";
	}
	else if ( delta[2] < -120 )
	{
		d = d + " BELOW";
	}
	return d;
}
