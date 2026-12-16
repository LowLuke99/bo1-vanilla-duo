// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 4 starter classes, picked by each player at game start
//
//      RIFLEMAN    starts with an M14
//      SHOTGUNNER  starts with an Olympia (Stakeout if the map has no Olympia)
//      MEDIC       starts with Quick Revive (lost on down, like a bought perk)
//      BANKER      starts with +1000 points
//
//  If the map lacks the class item (no Quick Revive machine, no M14...), the
//  class gives +500 points instead, so nobody starts empty-handed.
//
//  Picker: shows when you first spawn.
//      [FIRE] next   [AIM] back   [USE] pick
//  After vd_class_time seconds it picks whatever is on screen.
//  A player who joins mid-game gets the picker when they first spawn.
//
//  Dvars:
//    vd_classes 1|0      on / off (read at map start)
//    vd_class_time 15    picker time in seconds
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_cls_boot();
}

init()
{
	level thread vd_cls_boot();
}

vd_cls_boot()
{
	// Plutonium may call both main() and init(); run once.
	if ( is_true( level.vd_cls_booted ) )
	{
		return;
	}
	level.vd_cls_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_cls_dvar_default( "vd_classes", "1" );
	vd_cls_dvar_default( "vd_class_time", "15" );

	if ( GetDvarInt( "vd_classes" ) != 1 )
	{
		return;
	}

	level.vd_classes = vd_cls_build();
	level thread vd_cls_on_connect();

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_cls_player_init();
	}
}

vd_cls_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

// ---------------------------------------------------------------------------
//  Class table
// ---------------------------------------------------------------------------

vd_cls_add( list, id, name, desc, weapons )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.desc = desc;
	c.weapons = weapons;
	list[ list.size ] = c;
	return list;
}

vd_cls_build()
{
	list = [];

	w = [];
	w[0] = "m14_zm";
	list = vd_cls_add( list, "rifleman", "RIFLEMAN", "Starts with an M14", w );

	w = [];
	w[0] = "rottweil72_zm";
	w[1] = "ithaca_zm";
	list = vd_cls_add( list, "shotgunner", "SHOTGUNNER", "Starts with an Olympia", w );

	w = [];
	list = vd_cls_add( list, "medic", "MEDIC", "Starts with Quick Revive", w );

	w = [];
	list = vd_cls_add( list, "banker", "BANKER", "Starts with +1000 points", w );

	return list;
}

// ---------------------------------------------------------------------------
//  Per player
// ---------------------------------------------------------------------------

vd_cls_on_connect()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_cls_player_init();
	}
}

vd_cls_player_init()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_cls_started ) )
	{
		return;
	}
	self.vd_cls_started = true;

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	// Mid-game joiners spectate until the next round.
	while ( self.sessionstate != "playing" )
	{
		wait 0.5;
	}
	wait 1;

	index = self vd_cls_menu();
	self vd_cls_apply( level.vd_classes[ index ] );
}

vd_cls_apply( c )
{
	self.vd_class = c.id;

	// Downed while picking: wait until revived (or respawned next round).
	while ( self.sessionstate != "playing" || self maps\_laststand::player_is_in_laststand() )
	{
		wait 0.5;
	}

	given = false;
	switch ( c.id )
	{
		case "rifleman":
		case "shotgunner":
			given = self vd_cls_give_weapon( c );
			break;

		case "medic":
			given = self vd_cls_give_revive();
			break;

		case "banker":
			self maps\_zombiemode_score::add_to_player_score( 1000 );
			given = true;
			break;
	}

	if ( given )
	{
		self iPrintLnBold( "^3" + c.name + "^7 - " + c.desc );
	}
	else
	{
		self maps\_zombiemode_score::add_to_player_score( 500 );
		self iPrintLnBold( "^3" + c.name + "^7 - not on this map, +500 points instead" );
	}
}

vd_cls_give_weapon( c )
{
	for ( i = 0; i < c.weapons.size; i++ )
	{
		weapon = c.weapons[i];
		if ( !maps\_zombiemode_weapons::is_weapon_included( weapon ) )
		{
			continue;
		}
		if ( !self HasWeapon( weapon ) )
		{
			self maps\_zombiemode_weapons::weapon_give( weapon );
		}
		self SwitchToWeapon( weapon );
		return true;
	}
	return false;
}

// Only on maps with a Quick Revive machine: the perk icon is precached there.
vd_cls_give_revive()
{
	perk = "specialty_quickrevive";
	if ( self HasPerk( perk ) )
	{
		return true;
	}

	machines = GetEntArray( "zombie_vending", "targetname" );
	for ( i = 0; i < machines.size; i++ )
	{
		if ( IsDefined( machines[i].script_noteworthy ) && machines[i].script_noteworthy == perk )
		{
			self maps\_zombiemode_perks::give_perk( perk, false );
			return true;
		}
	}
	return false;
}

// ---------------------------------------------------------------------------
//  Picker. self = player. Returns an index into level.vd_classes.
// ---------------------------------------------------------------------------

vd_cls_menu()
{
	timeout = GetDvarFloat( "vd_class_time" );
	if ( timeout < 3 )
	{
		timeout = 3;
	}

	count = level.vd_classes.size;
	index = self GetEntityNumber() % count;
	huds = self vd_cls_menu_create();

	fire_was = self AttackButtonPressed();
	ads_was = self AdsButtonPressed();
	use_was = self UseButtonPressed();
	shown = -1;
	elapsed = 0;

	while ( elapsed < timeout )
	{
		if ( index != shown )
		{
			c = level.vd_classes[ index ];
			huds["name"] SetText( c.name );
			huds["desc"] SetText( c.desc );
			shown = index;
		}

		use_now = self UseButtonPressed();
		if ( use_now && !use_was )
		{
			break;
		}
		use_was = use_now;

		fire_now = self AttackButtonPressed();
		if ( fire_now && !fire_was )
		{
			index = ( index + 1 ) % count;
		}
		fire_was = fire_now;

		ads_now = self AdsButtonPressed();
		if ( ads_now && !ads_was )
		{
			index = ( index + count - 1 ) % count;
		}
		ads_was = ads_now;

		wait 0.05;
		elapsed += 0.05;
	}

	vd_cls_menu_destroy( huds );
	return index;
}

vd_cls_text( y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = 0;
	hud.y = y;
	hud.font = "objective";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = false;
	hud.sort = 20;
	return hud;
}

vd_cls_menu_create()
{
	huds = [];
	huds["bg"] = NewClientHudElem( self );
	huds["bg"].alignX = "center";
	huds["bg"].alignY = "middle";
	huds["bg"].horzAlign = "center";
	huds["bg"].vertAlign = "middle";
	huds["bg"].x = 0;
	huds["bg"].y = 40;
	huds["bg"] SetShader( "black", 320, 120 );
	huds["bg"].alpha = 0.6;
	huds["bg"].sort = 10;
	huds["bg"].foreground = true;

	huds["title"] = self vd_cls_text( 0, 1.1, ( 0.7, 0.7, 0.7 ) );
	huds["title"] SetText( "PICK YOUR CLASS" );
	huds["name"] = self vd_cls_text( 25, 2.2, ( 1, 0.8, 0.2 ) );
	huds["desc"] = self vd_cls_text( 52, 1.2, ( 0.9, 0.9, 0.9 ) );
	huds["help"] = self vd_cls_text( 88, 1.0, ( 0.7, 0.7, 0.7 ) );
	huds["help"] SetText( "[FIRE] next   [AIM] back   [USE] pick" );
	return huds;
}

vd_cls_menu_destroy( huds )
{
	keys = GetArrayKeys( huds );
	for ( i = 0; i < keys.size; i++ )
	{
		if ( IsDefined( huds[ keys[i] ] ) )
		{
			huds[ keys[i] ] Destroy();
		}
	}
}
