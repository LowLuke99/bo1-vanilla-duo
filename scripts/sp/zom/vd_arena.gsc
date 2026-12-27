// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_arena.gsc : SMALL ARENA (Kino only), perk shuffle, final boss
//
//  SMALL ARENA: the game plays in the theater, the stage and the dressing room
//  only. The host picks it before the class picker (vd_arena ask), power is on,
//  and the other rooms are shut off:
//    * the lobby doors never open, the two side doors cannot be bought
//    * zombies of the closed rooms never spawn
//    * all perk machines, the Pack-a-Punch and the box stand inside
//  FINAL BOSS: arena only, round vd_final_round (20). Beating it pays 10000
//  points each and a Max Ammo; the game then goes on.
//  PERK SHUFFLE: every game the perk machines trade places (whole map too).
//
//  Dvars:
//    vd_arena ask|1|0     ask the host / always / never
//    vd_shuffle 1|0       perk machines trade places
//    vd_final_round 20    round of the final boss
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_ar_boot();
}

init()
{
	level thread vd_ar_boot();
}

vd_ar_boot()
{
	if ( is_true( level.vd_ar_booted ) )
	{
		return;
	}
	level.vd_ar_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_ar_dvar( "vd_arena", "ask" );
	vd_ar_dvar( "vd_shuffle", "1" );
	vd_ar_dvar( "vd_final_round", "20" );
	level.vd_arena_on = false;
	level.vd_boss_final = false;

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.1;
	}
	flag_wait( "begin_spawning" );
	wait 0.5;
	mode = GetDvar( "vd_arena" );
	if ( vd_ar_kino() && mode == "1" )
	{
		vd_ar_start();
	}
	else if ( !vd_ar_kino() || mode != "ask" )
	{
		vd_ar_shuffle_map();
	}
	// "ask": vd_classes.gsc calls vd_ar_ask() for the host.
}

vd_ar_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_ar_kino()
{
	return GetDvar( "mapname" ) == "zombie_theater";
}

// self = a player whose class picker is about to open. Only the host is asked.
vd_ar_ask()
{
	self endon( "disconnect" );
	if ( !vd_ar_kino() || GetDvar( "vd_arena" ) != "ask" || is_true( level.vd_ar_asked ) || self != get_players()[0] )
	{
		return;
	}
	level.vd_ar_asked = true;
	huds = [];
	huds["bg"] = self scripts\sp\zom\vd_classes::vd_cls_box( 0, 620, 190 );
	huds["head"] = self scripts\sp\zom\vd_classes::vd_cls_text( -70, 1.5, ( 0.8, 0.8, 0.8 ) );
	huds["head"] SetText( "WHERE DO YOU WANT TO PLAY?" );
	huds["name"] = self scripts\sp\zom\vd_classes::vd_cls_text( -34, 2.4, ( 1, 0.8, 0.2 ) );
	huds["text"] = self scripts\sp\zom\vd_classes::vd_cls_text( 0, 1.35, ( 1, 1, 1 ) );
	huds["help"] = self scripts\sp\zom\vd_classes::vd_cls_text( 40, 1.4, ( 1, 1, 1 ) );
	huds["help"] SetText( "[FIRE] switch   [USE] pick" );
	huds["time"] = self scripts\sp\zom\vd_classes::vd_cls_text( 66, 1.3, ( 1, 0.8, 0.2 ) );
	huds["time"].label = "seconds left: ";
	self scripts\sp\zom\vd_classes::vd_cls_menu_enter();
	arena = true;
	dirty = true;
	for ( left = 20; left > 0; left -= 0.05 )
	{
		if ( dirty )
		{
			dirty = false;
			if ( arena )
			{
				huds["name"] SetText( "SMALL ARENA" );
				huds["text"] SetText( "Theater, stage and dressing room. Everything inside, final boss at round 20" );
			}
			else
			{
				huds["name"] SetText( "FULL MAP" );
				huds["text"] SetText( "All of Kino der Toten, perk machines in new places" );
			}
		}
		huds["time"] SetValue( int( left + 0.99 ) );
		if ( self scripts\sp\zom\vd_classes::vd_cls_pressed( "use" ) )
		{
			break;
		}
		if ( self scripts\sp\zom\vd_classes::vd_cls_pressed( "fire" ) || self scripts\sp\zom\vd_classes::vd_cls_pressed( "ads" ) )
		{
			arena = !arena;
			dirty = true;
		}
		wait 0.05;
	}
	self scripts\sp\zom\vd_classes::vd_cls_menu_leave( huds );
	if ( arena )
	{
		level thread vd_ar_start();
	}
	else
	{
		level thread vd_ar_shuffle_map();
	}
	wait 0.3;
}

// ---------------------------------------------------------------------------
//  Arena
// ---------------------------------------------------------------------------

vd_ar_start()
{
	level.vd_arena_on = true;
	level.vd_rx_anchors = [];	// forget the lobby (vd_remix.gsc)
	who = get_players()[0];
	vd_ar_machines();
	vd_ar_seal_doors( who );

	switches = GetEntArray( "use_elec_switch", "targetname" );
	for ( i = 0; i < switches.size; i++ )
	{
		switches[i] notify( "trigger", who );
	}
	wait 0.5;
	if ( !flag( "power_on" ) )
	{
		flag_set( "power_on" );
	}
	wait 0.5;	// the zone manager connects the rooms
	vd_ar_close_zones();
	vd_ar_box();
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] vd_ar_bring_in( i );
	}
	level thread vd_ar_guard();
	level thread vd_ar_final_watch();
	iprintlnbold( "^3SMALL ARENA^7 - survive to the final boss at round " + GetDvarInt( "vd_final_round" ) );
}

// Lobby doors would open with the power; the side doors could be bought.
vd_ar_seal_doors( who )
{
	doors = GetEntArray( "zombie_door", "targetname" );
	for ( i = 0; i < doors.size; i++ )
	{
		target = doors[i].target;
		if ( !IsDefined( target ) )
		{
			continue;
		}
		if ( target == "dress_door" )
		{
			doors[i] notify( "trigger", who, true );
			continue;
		}
		if ( target == "theater_to_foyer_door" || target == "backstage_door" || target == "dining_room_door" )
		{
			doors[i] notify( "kill_door_think" );
			doors[i] trigger_off();
		}
	}
}

vd_ar_inside_zone( name )
{
	return name == "theater_zone" || name == "stage_zone" || name == "dressing_zone";
}

vd_ar_close_zones()
{
	keys = GetArrayKeys( level.zones );
	for ( i = 0; i < keys.size; i++ )
	{
		if ( vd_ar_inside_zone( keys[i] ) )
		{
			continue;
		}
		zone = level.zones[ keys[i] ];
		zone.is_enabled = false;
		// The zone manager falls back to the lobby when it sees nobody: leave
		// it nothing to spawn there.
		if ( IsDefined( zone.volumes[0].target ) )
		{
			spawners = GetEntArray( zone.volumes[0].target, "targetname" );
			for ( j = 0; j < spawners.size; j++ )
			{
				spawners[j].is_enabled = false;
			}
		}
		if ( IsDefined( zone.dog_locations ) )
		{
			for ( j = 0; j < zone.dog_locations.size; j++ )
			{
				zone.dog_locations[j].is_enabled = false;
			}
		}
	}
	points = GetStructArray( "player_respawn_point", "targetname" );
	for ( i = 0; i < points.size; i++ )
	{
		points[i].locked = !vd_ar_inside_zone( points[i].script_noteworthy );
	}
}

vd_ar_bring_in( slot )
{
	spots = GetStructArray( "player_respawn_point_theater", "targetname" );
	if ( spots.size == 0 )
	{
		self SetOrigin( ( 13 + 60 * slot, 589, -40 ) );
		return;
	}
	spot = spots[ slot % spots.size ];
	self SetOrigin( spot.origin );
	self SetPlayerAngles( ( 0, 90, 0 ) );
}

// y -505 is the sealed door to the lobby.
vd_ar_outside( ent )
{
	return ent.origin[1] < -505;
}

vd_ar_guard()
{
	level endon( "end_game" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( players[i].sessionstate == "playing" && vd_ar_outside( players[i] ) )
			{
				players[i] vd_ar_bring_in( i );
			}
		}
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( IsAlive( z ) && vd_ar_outside( z ) && !is_true( z.vd_is_boss ) && !is_true( z.vd_ar_gone ) )
			{
				z.vd_ar_gone = true;
				level.zombie_total++;	// comes back through an arena window
				z DoDamage( z.health + 1000, z.origin );
			}
		}
		wait 1;
	}
}

// ---------------------------------------------------------------------------
//  Machines and box
// ---------------------------------------------------------------------------

vd_ar_floor( at )
{
	trace = BulletTrace( at + ( 0, 0, 10 ), at - ( 0, 0, 120 ), false, undefined );
	return ( at[0], at[1], trace["position"][2] );
}

// From an open floor spot, back against the wall in direction `back`.
vd_ar_spot( x, y, z, back )
{
	s = SpawnStruct();
	start = vd_ar_floor( ( x, y, z ) ) + ( 0, 0, 20 );
	dir = AnglesToForward( ( 0, back, 0 ) );
	stop = PlayerPhysicsTrace( start, start + dir * 110 );
	s.origin = vd_ar_floor( ( stop[0], stop[1], start[2] ) - dir * 8 );
	s.front = back + 180;
	return s;
}

vd_ar_move_machine( trig, spot )
{
	parts = GetEntArray( trig.target, "targetname" );
	for ( i = 0; i < parts.size; i++ )
	{
		if ( parts[i].classname == "script_model" )
		{
			parts[i].origin = spot.origin;
			parts[i].angles = ( 0, spot.front + 90, 0 );
		}
		else
		{
			parts[i] NotSolid();	// its old invisible wall
		}
	}
	trig.origin = spot.origin + AnglesToForward( ( 0, spot.front, 0 ) ) * 14 + ( 0, 0, 44 );
}

vd_ar_machines()
{
	spots = [];
	spots[0] = SpawnStruct();
	spots[0].origin = ( -328, -492, 5 );	// Juggernog's own place
	spots[0].front = 90;
	spots[1] = vd_ar_spot( 400, 840, -30, 90 );
	spots[2] = vd_ar_spot( -500, -200, 30, 270 );
	spots[3] = vd_ar_spot( 500, 1660, 10, 0 );
	spots[4] = vd_ar_spot( -620, 1850, 10, 90 );
	spots[5] = vd_ar_spot( 1230, 950, 10, 270 );
	spots[6] = vd_ar_spot( -560, 860, -30, 90 );
	if ( GetDvarInt( "vd_shuffle" ) == 1 )
	{
		spots = array_randomize( spots );
	}
	perks = GetEntArray( "zombie_vending", "targetname" );
	for ( i = 0; i < perks.size && i < spots.size; i++ )
	{
		vd_ar_move_machine( perks[i], spots[i] );
	}
	paps = GetEntArray( "zombie_vending_upgrade", "targetname" );
	if ( paps.size > 0 )
	{
		vd_ar_move_machine( paps[0], vd_ar_spot( 300, 1780, 10, 90 ) );
	}
}

// Whole map: the machines trade places with each other.
vd_ar_shuffle_map()
{
	if ( GetDvarInt( "vd_shuffle" ) != 1 )
	{
		return;
	}
	perks = GetEntArray( "zombie_vending", "targetname" );
	spots = [];
	movable = [];
	for ( i = 0; i < perks.size; i++ )
	{
		if ( !IsDefined( perks[i].target ) )
		{
			continue;
		}
		parts = GetEntArray( perks[i].target, "targetname" );
		for ( j = 0; j < parts.size; j++ )
		{
			if ( parts[j].classname == "script_model" )
			{
				s = SpawnStruct();
				s.origin = parts[j].origin;
				s.front = parts[j].angles[1] - 90;
				spots[ spots.size ] = s;
				movable[ movable.size ] = perks[i];
				break;
			}
		}
	}
	spots = array_randomize( spots );
	for ( i = 0; i < movable.size; i++ )
	{
		vd_ar_move_machine( movable[i], spots[i] );
	}
}

vd_ar_box()
{
	inside = [];
	for ( i = 0; i < level.chests.size; i++ )
	{
		name = level.chests[i].script_noteworthy;
		if ( name == "theater_chest" || name == "stage_chest" || name == "dressing_chest" )
		{
			inside[ inside.size ] = level.chests[i];
		}
	}
	if ( inside.size == 0 )
	{
		return;
	}
	old = level.chests[ level.chest_index ];
	inside = array_randomize( inside );
	level.chests = inside;
	level.chest_index = 0;
	for ( i = 0; i < inside.size; i++ )
	{
		if ( inside[i] == old )
		{
			level.chest_index = i;
			return;
		}
	}
	old maps\_zombiemode_weapons::hide_chest();
	inside[0] maps\_zombiemode_weapons::hide_rubble();
	inside[0] maps\_zombiemode_weapons::show_chest();
}

// ---------------------------------------------------------------------------
//  Final boss
// ---------------------------------------------------------------------------

vd_ar_final_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		if ( level.round_number >= GetDvarInt( "vd_final_round" ) && !flag( "dog_round" ) )
		{
			break;
		}
	}
	wait 6;
	while ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) )
	{
		wait 1;
	}
	level.vd_boss_final = true;	// vd_boss.gsc: more health, own message
	level thread scripts\sp\zom\vd_boss::vd_boss_spawn( undefined );
	level waittill( "vd_boss_killed" );
	level.vd_boss_final = false;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] scripts\sp\zom\vd_classes::vd_cls_give_points( 10000 );
	}
	level notify( "vd_arena_won" );
	iprintlnbold( "^2ARENA CLEARED!^7 +10000 points each" );
	wait 4;
	iprintlnbold( "How long can you last now?" );
}
