// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_class.gsc : Goal 5 - starting class, picked by each player at match start
//
//  When a player first spawns, a small menu shows four classes:
//    Medic      revives take vd_class_medic x the normal time (default half;
//               stacks with Quick Revive)
//    Gunner     starts with an SMG next to the M1911 (AK-74u, MP5K, MP40 or
//               M14, whichever the map has), and gets it again after a respawn
//    Tank       vd_class_tank_hp extra max health (default +100, on top of
//               Juggernog as well)
//    Scavenger  vd_class_scav_start extra points at pick (default 500) and
//               vd_class_scav_mult x points for kills and hits (default 1.25)
//  Controls: AIM (ADS) = next class, JUMP = lock in. When the vd_class_time
//  countdown (default 30 s) runs out, the highlighted class is locked in.
//  Host only: GSC runs on the host, the friend sees the menu without
//  installing anything.
//
//  Dvars:
//    vd_class 1|0            on / off (0 before the map loads = stock)
//    vd_class_time 30        seconds to pick
//    vd_class_medic 0.5      revive time multiplier for the Medic
//    vd_class_tank_hp 100    extra max health for the Tank
//    vd_class_scav_start 500 one-time bonus points for the Scavenger
//    vd_class_scav_mult 1.25 earned points multiplier for the Scavenger
//  Test shortcuts (host console):
//    vd_class_pick 1         open the menu again for every player
//    vd_class_status 1       print every player's class
//
//  Hooks: replacefunc on maps\_laststand::revive_do_revive (stock body, revive
//  time scaled for the Medic) and maps\_zombiemode_score::player_add_points
//  (stock body, Scavenger bonus after the multiplier). Refunds and other
//  direct score changes are not boosted.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;
#include maps\_hud_util;

main()
{
	level thread vd_class_boot();
}

init()
{
	level thread vd_class_boot();
}

vd_class_boot()
{
	if ( is_true( level.vd_class_booted ) )
	{
		return;
	}
	level.vd_class_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_class_dvar_default( "vd_class", "1" );
	vd_class_dvar_default( "vd_class_time", "30" );
	vd_class_dvar_default( "vd_class_medic", "0.5" );
	vd_class_dvar_default( "vd_class_tank_hp", "100" );
	vd_class_dvar_default( "vd_class_scav_start", "500" );
	vd_class_dvar_default( "vd_class_scav_mult", "1.25" );
	vd_class_dvar_default( "vd_debug", "0" );
	SetDvar( "vd_class_pick", "" );
	SetDvar( "vd_class_status", "" );

	if ( GetDvarInt( "vd_class" ) != 1 )
	{
		return;
	}

	level.vd_class_ids = [];
	level.vd_class_ids[0] = "medic";
	level.vd_class_ids[1] = "gunner";
	level.vd_class_ids[2] = "tank";
	level.vd_class_ids[3] = "scavenger";

	level.vd_class_names = [];
	level.vd_class_names[0] = "MEDIC - revive twice as fast";
	level.vd_class_names[1] = "GUNNER - start with an SMG";
	level.vd_class_names[2] = "TANK - more health";
	level.vd_class_names[3] = "SCAVENGER - extra points";

	replacefunc( maps\_laststand::revive_do_revive, ::vd_class_revive_do_revive );
	replacefunc( maps\_zombiemode_score::player_add_points, ::vd_class_player_add_points );

	level thread vd_class_player_watch();
	level thread vd_class_shortcut_watch();
}

vd_class_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_class_debug( msg )
{
	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		iprintln( "^2VD class^7 " + msg );
	}
}

vd_class_is( id )
{
	return IsDefined( self.vd_class ) && self.vd_class == id;
}

vd_class_label( id )
{
	for ( i = 0; i < level.vd_class_ids.size; i++ )
	{
		if ( level.vd_class_ids[i] == id )
		{
			return level.vd_class_names[i];
		}
	}
	return "none";
}

// ---------------------------------------------------------------------------
//  Players: start a picker for everyone who is (or later becomes) a player.
// ---------------------------------------------------------------------------

vd_class_player_watch()
{
	level endon( "end_game" );
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["all_players_connected"] ) )
	{
		wait 0.5;
	}
	flag_wait( "all_players_connected" );

	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !is_true( players[i].vd_class_started ) )
			{
				players[i].vd_class_started = true;
				players[i] thread vd_class_player_init();
			}
		}
		wait 1;
	}
}

vd_class_player_init()
{
	self endon( "disconnect" );

	// Wait until the player is really in the game (not a spectator).
	while ( !IsDefined( self.sessionstate ) || self.sessionstate != "playing" )
	{
		wait 0.5;
	}
	wait 2;

	self thread vd_class_tank_watch();
	self thread vd_class_respawn_watch();
	self vd_class_pick_menu();
}

// ---------------------------------------------------------------------------
//  Picker menu. Only fixed strings are used, so the HUD never runs out of
//  config strings: the highlight is a colour / alpha change.
// ---------------------------------------------------------------------------

vd_class_hud_line( y, text, scale )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = 0;
	hud.y = y;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.font = "objective";
	hud.fontScale = scale;
	hud.alpha = 1;
	hud.color = ( 1, 1, 1 );
	if ( IsDefined( text ) )
	{
		hud SetText( text );
	}
	return hud;
}

vd_class_pick_menu()
{
	self endon( "disconnect" );
	self notify( "vd_class_menu" );
	self endon( "vd_class_menu" );

	if ( !IsDefined( self.vd_class_index ) )
	{
		self.vd_class_index = 0;
	}

	huds = [];
	huds[huds.size] = self vd_class_hud_line( -110, "CHOOSE YOUR CLASS", 2 );
	huds[0].color = ( 1, 0.8, 0.2 );
	lines = [];
	for ( i = 0; i < level.vd_class_names.size; i++ )
	{
		lines[i] = self vd_class_hud_line( -70 + i * 22, level.vd_class_names[i], 1.5 );
		huds[huds.size] = lines[i];
	}
	help = self vd_class_hud_line( 25, "AIM = next      JUMP = pick", 1.3 );
	huds[huds.size] = help;

	time = GetDvarInt( "vd_class_time" );
	if ( time < 5 )
	{
		time = 5;
	}
	timer = self vd_class_hud_line( 50, undefined, 1.5 );
	timer SetTimer( time );
	huds[huds.size] = timer;

	self thread vd_class_menu_cleanup( huds );

	ads_was = true;	// ignore a button already held when the menu opens
	jump_was = true;
	end_time = GetTime() + time * 1000;

	while ( GetTime() < end_time )
	{
		for ( i = 0; i < lines.size; i++ )
		{
			if ( i == self.vd_class_index )
			{
				lines[i].color = ( 1, 0.8, 0.2 );
				lines[i].alpha = 1;
			}
			else
			{
				lines[i].color = ( 1, 1, 1 );
				lines[i].alpha = 0.5;
			}
		}

		ads = self AdsButtonPressed();
		jump = self JumpButtonPressed();
		if ( ads && !ads_was )
		{
			self.vd_class_index = ( self.vd_class_index + 1 ) % level.vd_class_ids.size;
		}
		if ( jump && !jump_was )
		{
			break;
		}
		ads_was = ads;
		jump_was = jump;
		wait 0.05;
	}

	self notify( "vd_class_menu_done" );
	self vd_class_set( level.vd_class_ids[self.vd_class_index] );
}

vd_class_menu_cleanup( huds )
{
	self waittill_any( "vd_class_menu_done", "vd_class_menu", "disconnect" );
	for ( i = 0; i < huds.size; i++ )
	{
		if ( IsDefined( huds[i] ) )
		{
			huds[i] Destroy();
		}
	}
}

// ---------------------------------------------------------------------------
//  Applying a class
// ---------------------------------------------------------------------------

vd_class_set( id )
{
	self.vd_class = id;
	self iprintlnbold( "Class: ^3" + vd_class_label( id ) );
	vd_class_debug( self.playername + " picked " + id );

	if ( id == "gunner" )
	{
		self vd_class_give_gun();
	}
	else if ( id == "scavenger" && !is_true( self.vd_class_scav_paid ) )
	{
		self.vd_class_scav_paid = true;
		bonus = GetDvarInt( "vd_class_scav_start" );
		if ( bonus > 0 )
		{
			self maps\_zombiemode_score::add_to_player_score( bonus );
		}
	}
	// Tank is applied by vd_class_tank_watch, Medic and Scavenger points by
	// the replaced stock functions.
}

vd_class_gun_name()
{
	options = [];
	options[0] = "ak74u_zm";
	options[1] = "mp5k_zm";
	options[2] = "mp40_zm";
	options[3] = "m14_zm";
	for ( i = 0; i < options.size; i++ )
	{
		if ( IsDefined( level.zombie_weapons ) && IsDefined( level.zombie_weapons[options[i]] ) )
		{
			return options[i];
		}
	}
	return undefined;
}

vd_class_give_gun()
{
	if ( self maps\_laststand::player_is_in_laststand() || self.sessionstate != "playing" )
	{
		return;
	}
	gun = vd_class_gun_name();
	if ( !IsDefined( gun ) )
	{
		vd_class_debug( "no starting SMG on this map" );
		return;
	}
	if ( self HasWeapon( gun ) )
	{
		return;
	}
	// Never push the player over the two-gun limit (the stock game would
	// take every gun away).
	if ( self GetWeaponsListPrimaries().size >= 2 )
	{
		return;
	}
	self GiveWeapon( gun );
	self GiveMaxAmmo( gun );
	self SwitchToWeapon( gun );
}

// Bleed-out respawns start with only the M1911: the Gunner gets the SMG back.
vd_class_respawn_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "spawned_player" );
		wait 1;
		if ( self vd_class_is( "gunner" ) )
		{
			self vd_class_give_gun();
		}
	}
}

// Juggernog, losing it, and last stand all call SetMaxHealth with fixed
// values. Put the Tank bonus back on top whenever it drifts.
vd_class_tank_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 0.5;

		is_tank = self vd_class_is( "tank" );
		if ( !is_tank && !is_true( self.vd_class_tank_on ) )
		{
			continue;
		}
		if ( self.sessionstate != "playing" || self maps\_laststand::player_is_in_laststand() )
		{
			continue;
		}

		base = 100;
		if ( self HasPerk( "specialty_armorvest" ) && IsDefined( level.zombie_vars["zombie_perk_juggernaut_health"] ) )
		{
			base = level.zombie_vars["zombie_perk_juggernaut_health"];
		}
		bonus = GetDvarInt( "vd_class_tank_hp" );
		if ( bonus < 0 || !is_tank )
		{
			bonus = 0;	// re-picked away from Tank: back to stock health once
		}
		self.vd_class_tank_on = is_tank;
		want = base + bonus;

		if ( self.maxhealth != want )
		{
			was_full = self.health >= self.maxhealth;
			self SetMaxHealth( want );
			if ( was_full || self.health > want )
			{
				self.health = want;
			}
			vd_class_debug( self.playername + " max health " + want );
		}
	}
}

// ---------------------------------------------------------------------------
//  Replacement for maps\_laststand::revive_do_revive: stock body, only the
//  revive time is scaled for the Medic.
// ---------------------------------------------------------------------------

vd_class_revive_do_revive( playerBeingRevived, reviverGun )
{
	assert( self maps\_laststand::is_reviving( playerBeingRevived ) );
	reviveTime = 3;

	if ( self HasPerk( "specialty_quickrevive" ) )
	{
		reviveTime = reviveTime / 2;
	}

	// VD: Medic
	if ( self vd_class_is( "medic" ) )
	{
		mult = GetDvarFloat( "vd_class_medic" );
		if ( mult < 0.1 )
		{
			mult = 0.1;
		}
		if ( mult > 1 )
		{
			mult = 1;
		}
		reviveTime = reviveTime * mult;
	}

	// ---- stock ----
	timer = 0;
	revived = false;

	playerBeingRevived.revivetrigger.beingRevived = 1;
	playerBeingRevived.revive_hud setText( &"GAME_PLAYER_IS_REVIVING_YOU", self );
	playerBeingRevived maps\_laststand::revive_hud_show_n_fade( 3.0 );

	playerBeingRevived.revivetrigger setHintString( "" );

	playerBeingRevived startrevive( self );

	if( !isdefined(self.reviveProgressBar) )
	{
		self.reviveProgressBar = self createPrimaryProgressBar();
	}

	if( !isdefined(self.reviveTextHud) )
	{
		self.reviveTextHud = newclientHudElem( self );
	}

	self thread maps\_laststand::laststand_clean_up_on_disconnect( playerBeingRevived, reviverGun );

	self.reviveProgressBar updateBar( 0.01, 1 / reviveTime );

	self.reviveTextHud.alignX = "center";
	self.reviveTextHud.alignY = "middle";
	self.reviveTextHud.horzAlign = "center";
	self.reviveTextHud.vertAlign = "bottom";
	self.reviveTextHud.y = -113;
	if ( IsSplitScreen() )
	{
		self.reviveTextHud.y = -107;
	}
	self.reviveTextHud.foreground = true;
	self.reviveTextHud.font = "default";
	self.reviveTextHud.fontScale = 1.8;
	self.reviveTextHud.alpha = 1;
	self.reviveTextHud.color = ( 1.0, 1.0, 1.0 );
	self.reviveTextHud setText( &"GAME_REVIVING" );

	while( self maps\_laststand::is_reviving( playerBeingRevived ) )
	{
		wait( 0.05 );
		timer += 0.05;

		if ( self maps\_laststand::player_is_in_laststand() )
		{
			break;
		}

		if( IsDefined( playerBeingRevived.revivetrigger.auto_revive ) && playerBeingRevived.revivetrigger.auto_revive == true )
		{
			break;
		}

		if( timer >= reviveTime)
		{
			revived = true;
			break;
		}
	}

	if( isdefined( self.reviveProgressBar ) )
	{
		self.reviveProgressBar destroyElem();
	}

	if( isdefined( self.reviveTextHud ) )
	{
		self.reviveTextHud destroy();
	}

	if( IsDefined( playerBeingRevived.revivetrigger.auto_revive ) && playerBeingRevived.revivetrigger.auto_revive == true )
	{
		// ww: just fall through this part, no stoprevive
	}
	else if( !revived )
	{
		playerBeingRevived stoprevive( self );
	}

	playerBeingRevived.revivetrigger setHintString( &"GAME_BUTTON_TO_REVIVE_PLAYER" );
	playerBeingRevived.revivetrigger.beingRevived = 0;

	return revived;
	// ---- end stock ----
}

// ---------------------------------------------------------------------------
//  Replacement for maps\_zombiemode_score::player_add_points: stock body, plus
//  the Scavenger bonus after the multiplier (rounded up to 5 points).
// ---------------------------------------------------------------------------

vd_class_player_add_points( event, mod, hit_location, is_dog )
{
	// ---- stock ----
	if( level.intermission )
	{
		return;
	}

	if( !is_player_valid( self ) )
	{
		return;
	}

	player_points = 0;
	team_points = 0;
	multiplier = maps\_zombiemode_score::get_points_multiplier();

	switch( event )
	{
		case "death":
			player_points	= maps\_zombiemode_score::get_zombie_death_player_points();
			team_points		= maps\_zombiemode_score::get_zombie_death_team_points();
			points = self maps\_zombiemode_score::player_add_points_kill_bonus( mod, hit_location );
			if( level.zombie_vars["zombie_powerup_insta_kill_on"] == 1 && mod == "MOD_UNKNOWN" )
			{
				points = points * 2;
			}

			player_points	= player_points + points;
			if ( team_points > 0 )
			{
				team_points		= team_points + points;
			}

			if(IsDefined(self.kill_tracker))
			{
				self.kill_tracker++;
			}
			else
			{
				self.kill_tracker = 1;
			}
			self.stats["kills"] = self.kill_tracker;

			break;

		case "ballistic_knife_death":
			player_points = maps\_zombiemode_score::get_zombie_death_player_points() + level.zombie_vars["zombie_score_bonus_melee"];

			if(IsDefined(self.kill_tracker))
			{
				self.kill_tracker++;
			}
			else
			{
				self.kill_tracker = 1;
			}
			self.stats["kills"] = self.kill_tracker;

			break;

		case "damage_light":
			player_points = level.zombie_vars["zombie_score_damage_light"];
			break;

		case "damage":
			player_points = level.zombie_vars["zombie_score_damage_normal"];
			break;

		case "damage_ads":
			player_points = Int( level.zombie_vars["zombie_score_damage_normal"] * 1.25 );
			break;

		case "rebuild_board":
		case "carpenter_powerup":
			player_points	= mod;
			break;

		case "bonus_points_powerup":
			player_points	= mod;
			break;

		case "nuke_powerup":
			player_points	= mod;
			team_points		= mod;
			break;

		case "thundergun_fling":
			player_points = mod;
			break;

		case "hacker_transfer":
			player_points = mod;
			break;

		case "reviver":
			player_points = mod;
			break;

		default:
			break;
	}

	player_points = multiplier * round_up_score( player_points, 5 );
	team_points = multiplier * round_up_score( team_points, 5 );
	// ---- end stock (the rest below is stock too, after the VD lines) ----

	// VD: Scavenger
	if ( self vd_class_is( "scavenger" ) && player_points > 0 )
	{
		mult = GetDvarFloat( "vd_class_scav_mult" );
		if ( mult > 1 )
		{
			player_points = round_up_score( player_points * mult, 5 );
		}
	}

	if ( isdefined( self.point_split_receiver ) && (event == "death" || event == "ballistic_knife_death") )
	{
		split_player_points = player_points - round_up_score( (player_points * self.point_split_keep_percent), 10 );
		self.point_split_receiver maps\_zombiemode_score::add_to_player_score( split_player_points );
		player_points = player_points - split_player_points;
	}

	self maps\_zombiemode_score::add_to_player_score( player_points );
	players = get_players();
	if ( players.size > 1 )
	{
		self maps\_zombiemode_score::add_to_team_score( team_points );
	}

	self.stats["score"] = self.score_total;
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_class_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_class_pick" ) != "" )
		{
			SetDvar( "vd_class_pick", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				if ( players[i].sessionstate == "playing" )
				{
					players[i] thread vd_class_pick_menu();
				}
			}
			iprintln( "^2VD class^7 menu opened for everyone" );
		}

		if ( GetDvar( "vd_class_status" ) != "" )
		{
			SetDvar( "vd_class_status", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				id = "picking";
				if ( IsDefined( players[i].vd_class ) )
				{
					id = players[i].vd_class;
				}
				iprintln( "^2VD class^7 " + players[i].playername + ": " + id + "  hp " + players[i].health + "/" + players[i].maxhealth );
			}
		}
	}
}
