// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 4 starter classes, picked by each player at game start
//
//      TANK    200 max health (Juggernog adds on top: 300), moves 10% slower
//      SPEEDY  moves 20% faster
//      MEDIC   Quick Revive (lost on down, like a bought perk) + 750 points
//      BANKER  +1500 points, and earns 25% more points all game
//
//  Medic on a map with no Quick Revive machine (Nacht) gets +1250 points.
//
//  Picker: shows when you first spawn.
//      [FIRE] next   [AIM] back   [USE] pick
//  After vd_class_time seconds it picks whatever is on screen.
//  A player who joins mid-game gets the picker when they first spawn.
//
//  Dvars:
//    vd_classes 1|0       on / off (read at map start)
//    vd_class_time 15     picker time in seconds
//    vd_tank_hp 200       Tank max health without Juggernog (stock 100)
//    vd_tank_speed 0.9    Tank move speed scale
//    vd_speedy_speed 1.2  Speedy move speed scale
//    vd_banker_bonus 25   Banker extra percent on every point earned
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
	vd_cls_dvar_default( "vd_tank_hp", "200" );
	vd_cls_dvar_default( "vd_tank_speed", "0.9" );
	vd_cls_dvar_default( "vd_speedy_speed", "1.2" );
	vd_cls_dvar_default( "vd_banker_bonus", "25" );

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

vd_cls_add( list, id, name, desc )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.desc = desc;
	list[ list.size ] = c;
	return list;
}

vd_cls_build()
{
	list = [];
	list = vd_cls_add( list, "tank", "TANK", "200 health, 10% slower" );
	list = vd_cls_add( list, "speedy", "SPEEDY", "Moves 20% faster" );
	list = vd_cls_add( list, "medic", "MEDIC", "Quick Revive + 750 points" );
	list = vd_cls_add( list, "banker", "BANKER", "+1500 points, +25% points all game" );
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
	self endon( "disconnect" );
	self.vd_class = c.id;

	// Downed while picking: wait until revived (or respawned next round).
	while ( self.sessionstate != "playing" || self maps\_laststand::player_is_in_laststand() )
	{
		wait 0.5;
	}

	switch ( c.id )
	{
		case "tank":
			self.vd_speed = vd_cls_clamp( GetDvarFloat( "vd_tank_speed" ), 0.5, 1.5 );
			self thread vd_cls_speed_watch();
			self thread vd_cls_tank_watch();
			break;

		case "speedy":
			self.vd_speed = vd_cls_clamp( GetDvarFloat( "vd_speedy_speed" ), 0.5, 1.5 );
			self thread vd_cls_speed_watch();
			break;

		case "medic":
			if ( self vd_cls_give_revive() )
			{
				self maps\_zombiemode_score::add_to_player_score( 750 );
			}
			else
			{
				self maps\_zombiemode_score::add_to_player_score( 1250 );
				self iPrintLnBold( "^3MEDIC^7 - no Quick Revive on this map, +1250 points instead" );
				return;
			}
			break;

		case "banker":
			self maps\_zombiemode_score::add_to_player_score( 1500 );
			self thread vd_cls_banker_watch();
			break;
	}

	self iPrintLnBold( "^3" + c.name + "^7 - " + c.desc );
}

vd_cls_clamp( value, low, high )
{
	if ( value < low )
	{
		return low;
	}
	if ( value > high )
	{
		return high;
	}
	return value;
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
//  Class effects
// ---------------------------------------------------------------------------

// Move speed. Set again after every respawn. moveSpeedScale is the value
// Shangri-La's water puts back when you leave it.
vd_cls_speed_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self.moveSpeedScale = self.vd_speed;
		self SetMoveSpeedScale( self.vd_speed );
		self waittill( "spawned_player" );
		wait 0.5;
	}
}

// Max health. Stock code resets it on respawn and when Juggernog is lost,
// so keep putting it back. With Juggernog: Juggernog health + the Tank bonus.
vd_cls_tank_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		if ( self.sessionstate == "playing" && !self maps\_laststand::player_is_in_laststand() )
		{
			bonus = GetDvarInt( "vd_tank_hp" ) - 100;
			if ( bonus < 0 )
			{
				bonus = 0;
			}
			target = 100 + bonus;
			if ( self HasPerk( "specialty_armorvest" ) )
			{
				target = level.zombie_vars["zombie_perk_juggernaut_health"] + bonus;
			}
			if ( self.maxhealth != target )
			{
				self SetMaxHealth( target );
			}
		}
		wait 1;
	}
}

// Every point the Banker earns pays vd_banker_bonus percent extra, paid out
// in steps of 10 like stock points. Spending (score going down) is ignored.
vd_cls_banker_watch()
{
	self endon( "disconnect" );
	last = self.score;
	carry = 0;
	for ( ;; )
	{
		wait 0.1;
		delta = self.score - last;
		if ( delta > 0 )
		{
			carry += delta * GetDvarInt( "vd_banker_bonus" ) / 100.0;
			bonus = int( carry / 10 ) * 10;
			if ( bonus > 0 )
			{
				carry -= bonus;
				self maps\_zombiemode_score::add_to_player_score( bonus );
			}
		}
		last = self.score;
	}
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
