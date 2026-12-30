// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_bloodmoon.gsc : BLOOD MOON rounds
//
//  First in round vd_bm_start (10), then every vd_bm_every (8) rounds. A dog
//  round pushes it to the next round. No mutator in the same round.
//    - the screen turns red, every zombie sprints and has +25% health
//    - red marks show where lightning will strike: get out, or lure zombies
//      in. A strike kills normal zombies and costs a player 40 health. It
//      never puts anyone down.
//    - wild drops (vd_wild.gsc) come 3 times as often
//    - if nobody bleeds out: 1500 points each and a Max Ammo
//
//  Dvars: vd_bloodmoon 1|0, vd_bm_start, vd_bm_every, vd_bm_hp (25)
//  Test shortcut: vd_bm_next 1 (host console) = the next round is one
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_bm_boot();
}

init()
{
	level thread vd_bm_boot();
}

vd_bm_boot()
{
	if ( is_true( level.vd_bm_booted ) )
	{
		return;
	}
	level.vd_bm_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_bm_dvar( "vd_bloodmoon", "1" );
	vd_bm_dvar( "vd_bm_start", "10" );
	vd_bm_dvar( "vd_bm_every", "8" );
	vd_bm_dvar( "vd_bm_hp", "25" );
	SetDvar( "vd_bm_next", "" );
	if ( GetDvarInt( "vd_bloodmoon" ) != 1 )
	{
		return;
	}
	PrecacheShader( "white" );
	level.vd_bm_round = GetDvarInt( "vd_bm_start" );
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );
	level thread vd_bm_watch();
}

vd_bm_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

// Asked by vd_mutators.gsc at the start of a round, before or after vd_bm_watch.
vd_bm_now()
{
	if ( !IsDefined( level.vd_bm_round ) )
	{
		return false;
	}
	return is_true( level.vd_bm_on ) || level.round_number >= level.vd_bm_round || GetDvarInt( "vd_bm_next" ) == 1;
}

vd_bm_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		if ( !vd_bm_now() || ( IsDefined( level.flag["dog_round"] ) && flag( "dog_round" ) ) )
		{
			continue;
		}
		level.vd_bm_on = true;
		SetDvar( "vd_bm_next", "" );
		every = GetDvarInt( "vd_bm_every" );
		if ( every < 1 )
		{
			every = 1;
		}
		level.vd_bm_round = level.round_number + every;
		vd_bm_begin();
		level waittill( "end_of_round" );
		vd_bm_end();
	}
}

vd_bm_begin()
{
	level.vd_bm_lost = false;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] PlayLocalSound( "zmb_dog_round_start" );
		players[i] iPrintLnBold( "^1BLOOD MOON^7 - they all run. Stay off the red marks." );
	}
	level thread vd_bm_look();
	level thread vd_bm_zombies();
	level thread vd_bm_strikes();
	level thread vd_bm_bleed_watch();
}

vd_bm_end()
{
	level.vd_bm_on = false;
	level notify( "vd_bm_stop" );
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		p VisionSetNaked( vd_bm_normal_look(), 3 );
		if ( level.vd_bm_lost )
		{
			p iPrintLnBold( "The Blood Moon sets - somebody bled out, no reward" );
			continue;
		}
		p maps\_zombiemode_score::add_to_player_score( 1500 );
		p iPrintLnBold( "^2BLOOD MOON SURVIVED^7 - 1500 points and a Max Ammo" );
	}
	if ( !level.vd_bm_lost )
	{
		for ( i = 0; i < players.size; i++ )
		{
			if ( scripts\sp\zom\vd_wild::vd_wd_up( players[i] ) )
			{
				at = players[i].origin + AnglesToForward( ( 0, players[i].angles[1], 0 ) ) * 60;
				level thread maps\_zombiemode_powerups::specific_powerup_drop( "full_ammo", at );
				break;
			}
		}
	}
}

// ---------------------------------------------------------------------------
//  Look: a red filter and one line of text, both shared by all players
// ---------------------------------------------------------------------------

vd_bm_normal_look()
{
	return GetDvar( "mapname" );
}

vd_bm_look()
{
	red = NewHudElem();
	red.x = 0;
	red.y = 0;
	red.horzAlign = "fullscreen";
	red.vertAlign = "fullscreen";
	red.sort = -10;
	red.foreground = false;
	red.color = ( 0.7, 0, 0 );
	red.alpha = 0;
	red SetShader( "white", 640, 480 );
	red FadeOverTime( 3 );
	red.alpha = 0.2;

	text = NewHudElem();
	text.alignX = "center";
	text.alignY = "top";
	text.horzAlign = "center";
	text.vertAlign = "top";
	text.y = 86;	// the mutator line, which is empty in this round
	text.font = "default";
	text.fontScale = 1.5;
	text.color = ( 1, 0.25, 0.2 );
	text.foreground = true;
	text.hidewheninmenu = true;
	text.sort = 5;
	text SetText( "BLOOD MOON - red marks are lightning strikes" );

	level waittill_any( "vd_bm_stop", "end_game" );
	text Destroy();
	red FadeOverTime( 3 );
	red.alpha = 0;
	wait 3;
	red Destroy();
}

// ---------------------------------------------------------------------------
//  Zombies
// ---------------------------------------------------------------------------

vd_bm_zombies()
{
	level endon( "vd_bm_stop" );
	level endon( "end_game" );
	for ( ;; )
	{
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			z = zombies[i];
			if ( !IsAlive( z ) || is_true( z.vd_bm_done ) || !IsDefined( z.animname ) || z.animname != "zombie" )
			{
				continue;
			}
			if ( !is_true( z.completed_emerging_into_playable_area ) || is_true( z.vd_is_boss ) || is_true( z.vd_is_bounty ) )
			{
				continue;
			}
			z.vd_bm_done = true;
			z.health = int( z.health * ( 1 + GetDvarFloat( "vd_bm_hp" ) / 100 ) );
			if ( z.health > z.maxhealth )
			{
				z.maxhealth = z.health;
			}
			if ( !is_true( z.vd_elite ) && is_true( z.has_legs ) )
			{
				z maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
			}
		}
		wait 0.5;
	}
}

vd_bm_bleed_watch()
{
	level endon( "vd_bm_stop" );
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "bleed_out" );
		level.vd_bm_lost = true;
	}
}

// ---------------------------------------------------------------------------
//  Lightning
// ---------------------------------------------------------------------------

vd_bm_strikes()
{
	level endon( "vd_bm_stop" );
	level endon( "end_game" );
	wait 8;
	for ( ;; )
	{
		players = get_players();
		p = players[ RandomInt( players.size ) ];
		if ( scripts\sp\zom\vd_wild::vd_wd_up( p ) )
		{
			level thread vd_bm_strike( vd_bm_spot( p ), p );
		}
		wait RandomFloatRange( 3.5, 6.5 );
	}
}

// A floor spot close to the player, in the same room.
vd_bm_spot( p )
{
	start = p.origin + ( 0, 0, 20 );
	dir = AnglesToForward( ( 0, RandomInt( 360 ), 0 ) );
	stop = PlayerPhysicsTrace( start, start + dir * RandomIntRange( 40, 260 ) );
	return scripts\sp\zom\vd_arena::vd_ar_floor( stop );
}

vd_bm_strike( at, p )
{
	mark = Spawn( "script_model", at + ( 0, 0, 6 ) );
	mark SetModel( "tag_origin" );
	mark.angles = ( -90, 0, 0 );
	wait 0.05;
	fx = "lght_marker";
	if ( !IsDefined( level._effect[ fx ] ) )
	{
		fx = "powerup_on_caution";
	}
	PlayFXOnTag( level._effect[ fx ], mark, "tag_origin" );
	PlaySoundAtPosition( "zmb_hellhound_prespawn", at );
	wait 1.8;
	mark Delete();

	scripts\sp\zom\vd_relics::vd_rl_fx( "def_explosion", at );
	scripts\sp\zom\vd_relics::vd_rl_fx( "switch_sparks", at + ( 0, 0, 30 ) );
	PlaySoundAtPosition( "zmb_hellhound_bolt", at );
	Earthquake( 0.45, 0.8, at, 900 );
	if ( IsDefined( p ) )
	{
		p.vd_striking = true;	// see vd_bosspower.gsc
		p scripts\sp\zom\vd_classes::vd_cls_blast( at, 190, level.zombie_health * 1.3 );
		p.vd_striking = false;
	}
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( scripts\sp\zom\vd_wild::vd_wd_up( players[i] ) && Distance( players[i].origin, at ) < 110 && players[i].health > 45 )
		{
			players[i] DoDamage( 40, at );
		}
	}
}
