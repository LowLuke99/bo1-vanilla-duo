// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_mutators.gsc : round mutators
//
//  From round vd_mut_start (6), every vd_mut_every (2) rounds rolls a twist
//  for that one round. It shows at the top under the challenge line.
//  Never in dog rounds. Never the same one twice in a row.
//
//      LOW GRAVITY      everyone jumps higher and falls slower (not on Moon)
//      SPRINTERS        every zombie runs; kills pay +10 points
//      HEADHUNTER       bullet headshot kills pay +50 points
//      OVERCHARGED      your guns do +50% damage
//      VAMPIRE          every kill heals you 10 health
//      CHAIN REACTION   zombies can explode when they die (hurts zombies only)
//      TOUGH CROWD      zombies take 30% less damage; kills pay +30 points
//
//  Dvars:
//    vd_mutators 1|0   on / off (read at map start)
//    vd_mut_start 6    first round that can have a mutator
//    vd_mut_every 2    a mutator every N rounds
//  Test shortcut (host console):
//    vd_mut_next <id>  the next round gets this mutator (any round):
//                      lowgrav sprint headhunter overcharged vampire chain tough
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_mu_precache();
	level thread vd_mu_boot();
}

init()
{
	vd_mu_precache();
	level thread vd_mu_boot();
}

// HUD text must be precached &"..." strings or BO1 draws nothing.
vd_mu_precache()
{
	if ( is_true( level.vd_mu_precached ) )
	{
		return;
	}
	level.vd_mu_precached = true;
	ui = [];
	ui["lowgrav"] = &"MUTATOR: LOW GRAVITY - jump higher, fall slower";
	ui["sprint"] = &"MUTATOR: SPRINTERS - every zombie runs, kills +10 points";
	ui["headhunter"] = &"MUTATOR: HEADHUNTER - headshot kills +50 points";
	ui["overcharged"] = &"MUTATOR: OVERCHARGED - your guns do 1.5x damage";
	ui["vampire"] = &"MUTATOR: VAMPIRE - every kill heals you";
	ui["chain"] = &"MUTATOR: CHAIN REACTION - zombies can explode when they die";
	ui["tough"] = &"MUTATOR: TOUGH CROWD - zombies take less damage, kills +30 points";
	level.vd_mu_ui = ui;
	keys = GetArrayKeys( ui );
	for ( i = 0; i < keys.size; i++ )
	{
		PrecacheString( ui[ keys[i] ] );
	}
}

vd_mu_boot()
{
	if ( is_true( level.vd_mu_booted ) )
	{
		return;
	}
	level.vd_mu_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_mu_dvar_default( "vd_mutators", "1" );
	vd_mu_dvar_default( "vd_mut_start", "6" );
	vd_mu_dvar_default( "vd_mut_every", "2" );
	SetDvar( "vd_mut_next", "" );

	if ( GetDvarInt( "vd_mutators" ) != 1 )
	{
		return;
	}

	level.vd_mu_id = "";
	level.vd_mu_last = "";
	level.vd_mu_force = "";
	level.vd_mu_boom_time = 0;
	level.vd_mu_ids = array( "lowgrav", "sprint", "headhunter", "overcharged", "vampire", "chain", "tough" );

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_mu_on_death );
	level thread vd_mu_damage_hook();
	level thread vd_mu_hud();
	level thread vd_mu_round_watch();
	level thread vd_mu_shortcut_watch();
}

vd_mu_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_mu_dog_round()
{
	return IsDefined( level.flag["dog_round"] ) && flag( "dog_round" );
}

vd_mu_name( id )
{
	switch ( id )
	{
		case "lowgrav":     return "LOW GRAVITY - jump higher, fall slower";
		case "sprint":      return "SPRINTERS - every zombie runs, kills +10 points";
		case "headhunter":  return "HEADHUNTER - headshot kills +50 points";
		case "overcharged": return "OVERCHARGED - your guns do +50% damage";
		case "vampire":     return "VAMPIRE - every kill heals you";
		case "chain":       return "CHAIN REACTION - zombies can explode when they die";
		case "tough":       return "TOUGH CROWD - zombies take less damage, kills +30 points";
	}
	return "";
}

// ---------------------------------------------------------------------------
//  Rounds
// ---------------------------------------------------------------------------

vd_mu_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		if ( vd_mu_dog_round() )
		{
			continue;
		}
		id = level.vd_mu_force;
		level.vd_mu_force = "";
		if ( id == "" )
		{
			every = GetDvarInt( "vd_mut_every" );
			if ( every < 1 )
			{
				every = 1;
			}
			if ( level.round_number < GetDvarInt( "vd_mut_start" ) || level.round_number % every != 0 )
			{
				continue;
			}
			id = vd_mu_pick();
		}
		if ( id == "" )
		{
			continue;
		}

		vd_mu_start( id );
		level waittill( "end_of_round" );
		vd_mu_stop();
	}
}

vd_mu_pick()
{
	list = [];
	for ( i = 0; i < level.vd_mu_ids.size; i++ )
	{
		id = level.vd_mu_ids[i];
		if ( id == level.vd_mu_last )
		{
			continue;
		}
		if ( id == "lowgrav" && IsDefined( level.script ) && level.script == "zombie_moon" )
		{
			continue;
		}
		list[ list.size ] = id;
	}
	if ( !list.size )
	{
		return "";
	}
	return list[ RandomInt( list.size ) ];
}

vd_mu_start( id )
{
	level.vd_mu_id = id;
	level.vd_mu_last = id;
	level notify( "vd_mu_hud" );

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] IPrintLnBold( "MUTATOR: " + vd_mu_name( id ) );
	}

	if ( id == "lowgrav" )
	{
		level thread vd_mu_gravity_loop();
	}
	else if ( id == "sprint" )
	{
		level thread vd_mu_sprint_loop();
	}
}

vd_mu_stop()
{
	id = level.vd_mu_id;
	level.vd_mu_id = "";
	level notify( "vd_mu_stop" );
	level notify( "vd_mu_hud" );

	if ( id == "lowgrav" )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			players[i] ClearPlayerGravity();
			players[i].vd_mu_grav = false;
		}
	}
}

// Low gravity for everyone, also players who join or respawn mid-round.
vd_mu_gravity_loop()
{
	level endon( "vd_mu_stop" );
	level endon( "end_game" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !is_true( players[i].vd_mu_grav ) )
			{
				players[i] SetPlayerGravity( 350 );
				players[i].vd_mu_grav = true;
			}
		}
		wait 1;
	}
}

// Every zombie that has climbed into the map starts to sprint.
vd_mu_sprint_loop()
{
	level endon( "vd_mu_stop" );
	level endon( "end_game" );
	for ( ;; )
	{
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( !IsDefined( z ) || !IsAlive( z ) || is_true( z.vd_mu_sprint ) )
			{
				continue;
			}
			if ( !IsDefined( z.animname ) || z.animname != "zombie" )
			{
				continue;
			}
			if ( IsDefined( level.vd_boss ) && z == level.vd_boss )
			{
				continue;
			}
			if ( !is_true( z.completed_emerging_into_playable_area ) )
			{
				continue;
			}
			z.vd_mu_sprint = true;
			z maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
		}
		wait 1;
	}
}

// ---------------------------------------------------------------------------
//  Damage (one level.overrideActorDamage wrapper)
// ---------------------------------------------------------------------------

vd_mu_damage_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	wait 1;
	level.vd_mu_prev_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_mu_actor_damage;
}

vd_mu_actor_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_mu_prev_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );

	id = level.vd_mu_id;
	if ( id == "" || !IsDefined( damage ) || damage <= 0 || !IsDefined( attacker ) || !IsPlayer( attacker ) )
	{
		return damage;
	}

	mult = 1;
	if ( id == "overcharged" && meansofdeath != "MOD_MELEE" && !is_true( attacker.vd_blasting ) )
	{
		mult = 1.5;
	}
	else if ( id == "tough" )
	{
		mult = 0.7;
	}
	if ( mult != 1 )
	{
		damage = int( damage * mult );
		if ( damage < 1 )
		{
			damage = 1;
		}
	}
	return damage;
}

// ---------------------------------------------------------------------------
//  Kills
// ---------------------------------------------------------------------------

vd_mu_on_death()
{
	id = level.vd_mu_id;
	if ( id == "" )
	{
		return;
	}
	killer = self.attacker;
	if ( !IsDefined( killer ) || !IsPlayer( killer ) )
	{
		return;
	}

	if ( id == "sprint" )
	{
		killer maps\_zombiemode_score::add_to_player_score( 10 );
	}
	else if ( id == "tough" )
	{
		killer maps\_zombiemode_score::add_to_player_score( 30 );
	}
	else if ( id == "headhunter" )
	{
		loc = self.damagelocation;
		mod = self.damagemod;
		head = IsDefined( loc ) && ( loc == "head" || loc == "helmet" );
		bullet = IsDefined( mod ) && ( mod == "MOD_PISTOL_BULLET" || mod == "MOD_RIFLE_BULLET" );
		if ( head && bullet )
		{
			killer maps\_zombiemode_score::add_to_player_score( 50 );
		}
	}
	else if ( id == "vampire" )
	{
		if ( killer.sessionstate == "playing" && !killer maps\_laststand::player_is_in_laststand() && killer.health < killer.maxhealth )
		{
			hp = killer.health + 10;
			if ( hp > killer.maxhealth )
			{
				hp = killer.maxhealth;
			}
			killer.health = hp;
		}
	}
	else if ( id == "chain" )
	{
		// 20% chance; at most one blast every 0.15 s so a crowd can't chain
		// into a frame-killing storm.
		if ( RandomInt( 100 ) < 20 && GetTime() - level.vd_mu_boom_time > 150 )
		{
			level.vd_mu_boom_time = GetTime();
			killer thread vd_mu_blast( self.origin );
		}
	}
}

// Same trick as the gun kits: vd_blasting makes the player-damage hook
// ignore our own blast, so it only hurts zombies.
vd_mu_blast( origin )
{
	self endon( "disconnect" );
	wait 0.05;
	damage = int( level.zombie_health * 0.5 );
	if ( damage < 50 )
	{
		damage = 50;
	}
	if ( IsDefined( level._effect["def_explosion"] ) )
	{
		PlayFX( level._effect["def_explosion"], origin );
	}
	self.vd_blasting = true;
	RadiusDamage( origin + ( 0, 0, 30 ), 120, damage, int( damage * 0.5 ), self, "MOD_GRENADE_SPLASH" );
	self.vd_blasting = false;
}

// ---------------------------------------------------------------------------
//  HUD (top centre, under the challenge line). One fixed string per mutator.
// ---------------------------------------------------------------------------

// One HUD line, made only while a mutator round runs. BO1 shows about 31
// HUD elements per player in total, so nothing is kept around hidden.
vd_mu_hud()
{
	level endon( "end_game" );
	hud = undefined;
	for ( ;; )
	{
		id = level.vd_mu_id;
		if ( id != "" && IsDefined( level.vd_mu_ui[ id ] ) )
		{
			if ( !IsDefined( hud ) )
			{
				hud = NewHudElem();
				hud.alignX = "center";
				hud.alignY = "top";
				hud.horzAlign = "center";
				hud.vertAlign = "top";
				hud.x = 0;
				hud.y = 86;
				hud.font = "default";
				hud.fontScale = 1.4;
				hud.color = ( 1, 0.65, 0.2 );
				hud.alpha = 1;
				hud.foreground = true;
				hud.hidewheninmenu = true;
				hud.sort = 5;
			}
			hud SetText( level.vd_mu_ui[ id ] );
		}
		else if ( IsDefined( hud ) )
		{
			hud Destroy();
			hud = undefined;
		}
		level waittill( "vd_mu_hud" );
	}
}

// ---------------------------------------------------------------------------
//  Console shortcut
// ---------------------------------------------------------------------------

vd_mu_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;
		want = GetDvar( "vd_mut_next" );
		if ( want == "" )
		{
			continue;
		}
		SetDvar( "vd_mut_next", "" );
		if ( vd_mu_name( want ) == "" )
		{
			IPrintLn( "Unknown mutator: " + want );
			continue;
		}
		level.vd_mu_force = want;
		IPrintLn( "Next round mutator: " + want );
	}
}
