// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_remix.gsc : MAP REMIX - the map changes as you play (any stock map)
//
//  A brand-new map needs the BO1 Mod Tools. This remixes the stock map with
//  script only, so it works on every map and costs the PC almost nothing.
//
//  How it finds places: while you play, it remembers spots where a player
//  stood on the ground (at least 450 units apart). Those spots are always
//  reachable floor, so everything below is placed on them.
//
//      RIFT PADS     from round vd_rift_round (6): two linked pads (green
//                    glow) far apart. Stand on one for half a second to warp
//                    to the other. vd_rift_cd (25) s recharge per player.
//                    The pads move every vd_rift_move (4) rounds.
//      HOT ZONE      from round vd_hot_round (8): a red glow spot that moves
//                    every round. Kills you make while standing in it pay
//                    vd_hot_pts (20) + the round number, up to vd_hot_cap (40)
//                    kills per player per round.
//      SUPPLY DROP   from round vd_drop_round (10), every vd_drop_every (3)
//                    rounds: a beacon far from the team. Reach it within 60 s
//                    for Double Points / Insta-Kill / Carpenter / Nuke (never
//                    Max Ammo: that stays the boss's drop).
//
//  The bottom of the screen shows where the drop (or the hot zone) is:
//  distance in metres and AHEAD / LEFT / RIGHT / BEHIND.
//
//  Dvars:
//    vd_remix 1|0          on / off (read at map start)
//    vd_rift_round 6       vd_rift_move 4      vd_rift_cd 25
//    vd_hot_round 8        vd_hot_pts 20       vd_hot_cap 40
//    vd_drop_round 10      vd_drop_every 3
//  Test shortcut (host console):
//    vd_remix_status 1     print learned spots and what is open
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_rx_strings();
	level thread vd_rx_boot();
}

init()
{
	vd_rx_strings();
	level thread vd_rx_boot();
}

// HUD text must be plain "..." strings: the game draws nothing for custom &"..." text.
vd_rx_strings()
{
	if ( is_true( level.vd_rx_strings_ready ) )
	{
		return;
	}
	level.vd_rx_strings_ready = true;
	ui = [];
	ui["inzone"] = "IN THE HOT ZONE - kills pay extra";
	ui["rift"] = "RIFT PAD - stand on the glow to warp";
	ui["rift_wait"] = "RIFT PAD recharging - seconds: ";
	ui["drop"] = "SUPPLY DROP - metres: ";
	ui["hot"] = "HOT ZONE - metres: ";
	ui["AHEAD"] = "AHEAD";
	ui["AHEAD ABOVE"] = "AHEAD ABOVE";
	ui["AHEAD BELOW"] = "AHEAD BELOW";
	ui["LEFT"] = "LEFT";
	ui["LEFT ABOVE"] = "LEFT ABOVE";
	ui["LEFT BELOW"] = "LEFT BELOW";
	ui["RIGHT"] = "RIGHT";
	ui["RIGHT ABOVE"] = "RIGHT ABOVE";
	ui["RIGHT BELOW"] = "RIGHT BELOW";
	ui["BEHIND"] = "BEHIND";
	ui["BEHIND ABOVE"] = "BEHIND ABOVE";
	ui["BEHIND BELOW"] = "BEHIND BELOW";
	level.vd_rx_ui = ui;
}

vd_rx_boot()
{
	if ( is_true( level.vd_rx_booted ) )
	{
		return;
	}
	level.vd_rx_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_rx_dvar_default( "vd_remix", "1" );
	vd_rx_dvar_default( "vd_rift_round", "6" );
	vd_rx_dvar_default( "vd_rift_move", "4" );
	vd_rx_dvar_default( "vd_rift_cd", "25" );
	vd_rx_dvar_default( "vd_hot_round", "8" );
	vd_rx_dvar_default( "vd_hot_pts", "20" );
	vd_rx_dvar_default( "vd_hot_cap", "40" );
	vd_rx_dvar_default( "vd_drop_round", "10" );
	vd_rx_dvar_default( "vd_drop_every", "3" );
	SetDvar( "vd_remix_status", "" );

	if ( GetDvarInt( "vd_remix" ) != 1 )
	{
		return;
	}

	level.vd_rx_anchors = [];
	level.vd_rx_pads = [];
	level.vd_rx_pad_fx = [];
	level.vd_rx_hot = undefined;
	level.vd_rx_hot_fx = undefined;
	level.vd_rx_drop = undefined;
	level.vd_rx_drop_fx = undefined;

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_rx_on_death );
	level thread vd_rx_learn();
	level thread vd_rx_round_watch();
	level thread vd_rx_rift_watch();
	level thread vd_rx_hud_watch();
	level thread vd_rx_shortcut_watch();
}

vd_rx_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_rx_valid( player )
{
	return IsDefined( player ) && player.sessionstate == "playing" && !player maps\_laststand::player_is_in_laststand();
}

vd_rx_dog_round()
{
	return IsDefined( level.flag["dog_round"] ) && flag( "dog_round" );
}

// ---------------------------------------------------------------------------
//  Learning reachable spots
// ---------------------------------------------------------------------------

vd_rx_learn()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 1.5;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( !vd_rx_valid( p ) || !p IsOnGround() || is_true( p.ignoreme ) )
			{
				continue;
			}
			vd_rx_add_anchor( p.origin );
		}
	}
}

vd_rx_add_anchor( origin )
{
	// Small arena: nothing may land in the closed lobby (vd_arena.gsc).
	if ( is_true( level.vd_arena_on ) && origin[1] < -505 )
	{
		return;
	}
	for ( i = 0; i < level.vd_rx_anchors.size; i++ )
	{
		if ( DistanceSquared( level.vd_rx_anchors[i], origin ) < 450 * 450 )
		{
			return;
		}
	}
	if ( level.vd_rx_anchors.size < 48 )
	{
		level.vd_rx_anchors[ level.vd_rx_anchors.size ] = origin;
	}
}

// A random spot at least min_dist from every point in avoid.
vd_rx_pick_anchor( avoid, min_dist )
{
	ok = [];
	for ( i = 0; i < level.vd_rx_anchors.size; i++ )
	{
		a = level.vd_rx_anchors[i];
		good = true;
		for ( j = 0; j < avoid.size; j++ )
		{
			if ( DistanceSquared( a, avoid[j] ) < min_dist * min_dist )
			{
				good = false;
				break;
			}
		}
		if ( good )
		{
			ok[ ok.size ] = a;
		}
	}
	if ( !ok.size )
	{
		return undefined;
	}
	return ok[ RandomInt( ok.size ) ];
}

// A glowing marker: a tag_origin model with a looping effect on it.
// Deleting the model ends the effect.
vd_rx_marker( origin, fx_name, fallback )
{
	m = Spawn( "script_model", origin + ( 0, 0, 4 ) );
	m SetModel( "tag_origin" );
	m.angles = ( 0, 0, 0 );
	name = fx_name;
	if ( !IsDefined( level._effect[ name ] ) )
	{
		name = fallback;
	}
	if ( IsDefined( level._effect[ name ] ) )
	{
		wait 0.05;
		if ( IsDefined( m ) )
		{
			PlayFxOnTag( level._effect[ name ], m, "tag_origin" );
		}
	}
	return m;
}

vd_rx_clear_marker( m )
{
	if ( IsDefined( m ) )
	{
		m Delete();
	}
}

vd_rx_flash( origin )
{
	if ( IsDefined( level._effect["lightning_dog_spawn"] ) )
	{
		PlayFX( level._effect["lightning_dog_spawn"], origin );
	}
	else if ( IsDefined( level._effect["powerup_grabbed"] ) )
	{
		PlayFX( level._effect["powerup_grabbed"], origin );
	}
}

// ---------------------------------------------------------------------------
//  Rounds
// ---------------------------------------------------------------------------

vd_rx_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		r = level.round_number;

		// Rift pads: open, then move every few rounds.
		move = GetDvarInt( "vd_rift_move" );
		if ( move < 1 )
		{
			move = 1;
		}
		if ( r >= GetDvarInt( "vd_rift_round" ) && ( !level.vd_rx_pads.size || ( r - GetDvarInt( "vd_rift_round" ) ) % move == 0 ) )
		{
			vd_rx_place_rifts();
		}

		// Hot zone: a new spot every round (not in dog rounds).
		vd_rx_clear_hot();
		if ( r >= GetDvarInt( "vd_hot_round" ) && !vd_rx_dog_round() )
		{
			vd_rx_place_hot();
		}

		every = GetDvarInt( "vd_drop_every" );
		if ( every < 1 )
		{
			every = 1;
		}
		if ( r >= GetDvarInt( "vd_drop_round" ) && ( r - GetDvarInt( "vd_drop_round" ) ) % every == 0 && !vd_rx_dog_round() )
		{
			level thread vd_rx_supply_drop();
		}
	}
}

// ---------------------------------------------------------------------------
//  Rift pads
// ---------------------------------------------------------------------------

vd_rx_place_rifts()
{
	a = level.vd_rx_anchors;
	if ( a.size < 2 )
	{
		return;
	}

	// The farthest pair, then any pair at least 60% as far, picked at random.
	best = 0;
	for ( i = 0; i < a.size; i++ )
	{
		for ( j = i + 1; j < a.size; j++ )
		{
			d = DistanceSquared( a[i], a[j] );
			if ( d > best )
			{
				best = d;
			}
		}
	}
	if ( best < 900 * 900 )
	{
		return;
	}
	pairs_i = [];
	pairs_j = [];
	for ( i = 0; i < a.size; i++ )
	{
		for ( j = i + 1; j < a.size; j++ )
		{
			if ( DistanceSquared( a[i], a[j] ) >= best * 0.36 )
			{
				pairs_i[ pairs_i.size ] = i;
				pairs_j[ pairs_j.size ] = j;
			}
		}
	}
	k = RandomInt( pairs_i.size );

	for ( n = 0; n < level.vd_rx_pad_fx.size; n++ )
	{
		vd_rx_clear_marker( level.vd_rx_pad_fx[n] );
	}
	moved = level.vd_rx_pads.size > 0;
	level.vd_rx_pads = array( a[ pairs_i[k] ], a[ pairs_j[k] ] );
	level.vd_rx_pad_fx = [];
	level.vd_rx_pad_fx[0] = vd_rx_marker( level.vd_rx_pads[0], "powerup_on", "powerup_on" );
	level.vd_rx_pad_fx[1] = vd_rx_marker( level.vd_rx_pads[1], "powerup_on", "powerup_on" );

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( moved )
		{
			players[i] IPrintLnBold( "The RIFT PADS moved - find the green glow" );
		}
		else
		{
			players[i] IPrintLnBold( "RIFT PADS opened - stand on a green glow to warp" );
		}
	}
}

vd_rx_rift_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.1;
		if ( level.vd_rx_pads.size < 2 )
		{
			continue;
		}
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			players[i] vd_rx_rift_check();
		}
	}
}

vd_rx_rift_check()
{
	self.vd_rx_near_pad = false;
	if ( !vd_rx_valid( self ) )
	{
		self.vd_rx_hold = 0;
		return;
	}
	on = -1;
	for ( n = 0; n < 2; n++ )
	{
		pad = level.vd_rx_pads[n];
		d = Distance2D( self.origin, pad );
		if ( d < 160 && abs( self.origin[2] - pad[2] ) < 80 )
		{
			self.vd_rx_near_pad = true;
		}
		if ( d < 48 && abs( self.origin[2] - pad[2] ) < 60 )
		{
			on = n;
		}
	}
	if ( on < 0 || !self IsOnGround() || vd_rx_rift_wait( self ) > 0 )
	{
		self.vd_rx_hold = 0;
		return;
	}
	if ( !IsDefined( self.vd_rx_hold ) )
	{
		self.vd_rx_hold = 0;
	}
	self.vd_rx_hold++;
	if ( self.vd_rx_hold < 5 )
	{
		return;
	}

	self.vd_rx_hold = 0;
	dest = level.vd_rx_pads[ 1 - on ];
	vd_rx_flash( self.origin );
	self SetOrigin( dest );
	self SetVelocity( ( 0, 0, 0 ) );
	vd_rx_flash( dest );
	self PlaySound( "zmb_cha_ching" );
	self.vd_rx_rift_ready = GetTime() + GetDvarInt( "vd_rift_cd" ) * 1000;
}

// Seconds until this player's rift is ready.
vd_rx_rift_wait( player )
{
	if ( !IsDefined( player.vd_rx_rift_ready ) )
	{
		return 0;
	}
	left = int( ( player.vd_rx_rift_ready - GetTime() ) / 1000 ) + 1;
	if ( player.vd_rx_rift_ready <= GetTime() )
	{
		return 0;
	}
	return left;
}

// ---------------------------------------------------------------------------
//  Hot zone
// ---------------------------------------------------------------------------

vd_rx_place_hot()
{
	avoid = [];
	for ( i = 0; i < level.vd_rx_pads.size; i++ )
	{
		avoid[ avoid.size ] = level.vd_rx_pads[i];
	}
	spot = vd_rx_pick_anchor( avoid, 400 );
	if ( !IsDefined( spot ) )
	{
		none = [];
		spot = vd_rx_pick_anchor( none, 0 );
	}
	if ( !IsDefined( spot ) )
	{
		return;
	}
	level.vd_rx_hot = spot;
	level.vd_rx_hot_fx = vd_rx_marker( spot, "powerup_on_red", "powerup_on" );

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i].vd_rx_hot_kills = 0;
	}
}

vd_rx_clear_hot()
{
	vd_rx_clear_marker( level.vd_rx_hot_fx );
	level.vd_rx_hot_fx = undefined;
	level.vd_rx_hot = undefined;
}

vd_rx_in_hot( player )
{
	if ( !IsDefined( level.vd_rx_hot ) || !vd_rx_valid( player ) )
	{
		return false;
	}
	return Distance2D( player.origin, level.vd_rx_hot ) < 180 && abs( player.origin[2] - level.vd_rx_hot[2] ) < 90;
}

vd_rx_on_death()
{
	killer = self.attacker;
	if ( !IsDefined( killer ) || !IsPlayer( killer ) || !vd_rx_in_hot( killer ) )
	{
		return;
	}
	if ( !IsDefined( killer.vd_rx_hot_kills ) )
	{
		killer.vd_rx_hot_kills = 0;
	}
	if ( killer.vd_rx_hot_kills >= GetDvarInt( "vd_hot_cap" ) )
	{
		return;
	}
	killer.vd_rx_hot_kills++;
	killer maps\_zombiemode_score::add_to_player_score( GetDvarInt( "vd_hot_pts" ) + level.round_number );
}

// ---------------------------------------------------------------------------
//  Supply drop
// ---------------------------------------------------------------------------

vd_rx_supply_drop()
{
	level endon( "end_game" );
	wait 15;
	if ( IsDefined( level.vd_rx_drop ) )
	{
		return;
	}

	// The spot farthest from the team (from a few random tries).
	players = get_players();
	team = [];
	for ( i = 0; i < players.size; i++ )
	{
		if ( vd_rx_valid( players[i] ) )
		{
			team[ team.size ] = players[i].origin;
		}
	}
	if ( !team.size || level.vd_rx_anchors.size < 3 )
	{
		return;
	}
	spot = undefined;
	best = -1;
	for ( i = 0; i < level.vd_rx_anchors.size; i++ )
	{
		a = level.vd_rx_anchors[i];
		near = 999999999;
		for ( j = 0; j < team.size; j++ )
		{
			d = DistanceSquared( a, team[j] );
			if ( d < near )
			{
				near = d;
			}
		}
		// A little randomness so it is not always the same corner.
		near = near * ( 0.7 + RandomFloat( 0.3 ) );
		if ( near > best )
		{
			best = near;
			spot = a;
		}
	}
	if ( !IsDefined( spot ) )
	{
		return;
	}

	level.vd_rx_drop = spot;
	level.vd_rx_drop_fx = vd_rx_marker( spot, "chest_light", "powerup_on" );
	for ( i = 0; i < players.size; i++ )
	{
		players[i] IPrintLnBold( "SUPPLY DROP - reach the beacon in 60 seconds" );
	}

	got = undefined;
	end = GetTime() + 60000;
	while ( GetTime() < end && !IsDefined( got ) )
	{
		wait 0.2;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( vd_rx_valid( p ) && Distance2D( p.origin, spot ) < 70 && abs( p.origin[2] - spot[2] ) < 80 )
			{
				got = p;
				break;
			}
		}
	}

	vd_rx_clear_marker( level.vd_rx_drop_fx );
	level.vd_rx_drop_fx = undefined;
	level.vd_rx_drop = undefined;

	players = get_players();
	if ( !IsDefined( got ) )
	{
		for ( i = 0; i < players.size; i++ )
		{
			players[i] IPrintLnBold( "The supply drop was lost" );
		}
		return;
	}
	vd_rx_flash( spot );
	level thread maps\_zombiemode_powerups::specific_powerup_drop( vd_rx_drop_pick(), spot );
	for ( i = 0; i < players.size; i++ )
	{
		players[i] IPrintLnBold( got.playername + " reached the supply drop" );
	}
}

vd_rx_drop_pick()
{
	want = array( "double_points", "insta_kill", "carpenter", "nuke" );
	ok = [];
	for ( i = 0; i < want.size; i++ )
	{
		if ( IsDefined( level.zombie_include_powerups ) && IsDefined( level.zombie_include_powerups[ want[i] ] ) )
		{
			ok[ ok.size ] = want[i];
		}
	}
	if ( !ok.size )
	{
		return "double_points";
	}
	return ok[ RandomInt( ok.size ) ];
}

// ---------------------------------------------------------------------------
//  HUD (bottom centre). Fixed plain strings only: SetText / SetValue.
// ---------------------------------------------------------------------------

vd_rx_hud_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !is_true( players[i].vd_rx_hud_on ) )
			{
				players[i].vd_rx_hud_on = true;
				players[i] thread vd_rx_player_hud();
			}
		}
		wait 1;
	}
}

vd_rx_text( y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "bottom";
	hud.x = 0;
	hud.y = y;
	hud.font = "default";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 0;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

// At most 3 elements, made only while there is something to show (BO1
// shows about 31 HUD elements per player in total).
vd_rx_player_hud()
{
	self endon( "disconnect" );
	level endon( "end_game" );
	huds = undefined;
	last_top = "";
	last_label = "";
	last_dir = "";
	last_num = -1;

	for ( ;; )
	{
		wait 0.25;

		top = "";
		label = "";
		num = 0;
		dir = "";
		if ( is_true( self.vd_rx_near_pad ) )
		{
			w = vd_rx_rift_wait( self );
			if ( w > 0 )
			{
				label = "rift_wait";
				num = w;
			}
			else
			{
				top = "rift";
			}
		}
		else
		{
			if ( vd_rx_in_hot( self ) )
			{
				top = "inzone";
			}
			target = undefined;
			if ( IsDefined( level.vd_rx_drop ) )
			{
				target = level.vd_rx_drop;
				label = "drop";
			}
			else if ( IsDefined( level.vd_rx_hot ) && !vd_rx_in_hot( self ) )
			{
				target = level.vd_rx_hot;
				label = "hot";
			}
			if ( IsDefined( target ) && vd_rx_valid( self ) )
			{
				num = int( Distance( self.origin, target ) / 39.37 );
				dir = self vd_rx_direction( target );
			}
			else
			{
				label = "";
			}
		}

		if ( top == "" && label == "" )
		{
			if ( IsDefined( huds ) )
			{
				vd_rx_hud_destroy( huds );
				huds = undefined;
			}
			continue;
		}
		if ( !IsDefined( huds ) )
		{
			huds = [];
			huds["top"] = self vd_rx_text( -136, 1.5, ( 1, 1, 1 ) );
			huds["num"] = self vd_rx_text( -116, 1.4, ( 1, 1, 1 ) );
			huds["dir"] = self vd_rx_text( -98, 1.3, ( 0.9, 0.9, 0.9 ) );
			last_top = "";
			last_label = "";
			last_dir = "";
			last_num = -1;
		}

		huds["top"].alpha = 0;
		if ( top != "" )
		{
			if ( top != last_top )
			{
				huds["top"] SetText( level.vd_rx_ui[ top ] );
				if ( top == "inzone" )
				{
					huds["top"].color = ( 1, 0.4, 0.3 );
				}
				else
				{
					huds["top"].color = ( 0.4, 1, 0.5 );
				}
			}
			huds["top"].alpha = 1;
		}
		last_top = top;

		huds["num"].alpha = 0;
		if ( label != "" )
		{
			if ( label != last_label )
			{
				huds["num"].label = level.vd_rx_ui[ label ];
				last_num = -1;
			}
			if ( num != last_num )
			{
				huds["num"] SetValue( num );
				last_num = num;
			}
			huds["num"].alpha = 1;
		}
		last_label = label;

		huds["dir"].alpha = 0;
		if ( dir != "" )
		{
			if ( dir != last_dir )
			{
				huds["dir"] SetText( level.vd_rx_ui[ dir ] );
			}
			huds["dir"].alpha = 1;
		}
		last_dir = dir;
	}
}

vd_rx_hud_destroy( huds )
{
	keys = GetArrayKeys( huds );
	for ( i = 0; i < keys.size; i++ )
	{
		huds[ keys[i] ] Destroy();
	}
}

// One of 12 fixed strings, from where the player is looking.
vd_rx_direction( target )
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

// ---------------------------------------------------------------------------
//  Console shortcut
// ---------------------------------------------------------------------------

vd_rx_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;
		if ( GetDvar( "vd_remix_status" ) == "" )
		{
			continue;
		}
		SetDvar( "vd_remix_status", "" );
		IPrintLn( "Remix: " + level.vd_rx_anchors.size + " spots learned, " + level.vd_rx_pads.size + " rift pads" );
		IPrintLn( "Hot zone: " + IsDefined( level.vd_rx_hot ) + "  supply drop: " + IsDefined( level.vd_rx_drop ) );
	}
}
