// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_fiends.gsc : FIENDS - three zombies you have to treat differently
//
//  From round vd_fiend_round (6), some normal zombies turn into one. At most
//  vd_fiend_max (2) are alive at once.
//    BOMBER   red light, sprints at you. Close to you, or when it dies, its
//             fuse burns for 1 second and it blows up: 45 damage to players
//             (never puts you down), and it kills zombies. Shoot it in a crowd.
//    SHOCKER  electric. Blinks towards you every few seconds. Its death zaps
//             every zombie close to it.
//    THIEF    glowing, sprints. Every hit steals 500 points. Kill it to get
//             everything back plus 750.
//
//  Dvars: vd_fiends 1|0, vd_fiend_round, vd_fiend_max, vd_fiend_every (14)
//  Test shortcut: vd_fiend_spawn bomber|shocker|thief (host console)
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_fd_boot();
}

init()
{
	level thread vd_fd_boot();
}

vd_fd_boot()
{
	if ( is_true( level.vd_fd_booted ) )
	{
		return;
	}
	level.vd_fd_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_fd_dvar( "vd_fiends", "1" );
	vd_fd_dvar( "vd_fiend_round", "6" );
	vd_fd_dvar( "vd_fiend_max", "2" );
	vd_fd_dvar( "vd_fiend_every", "14" );
	SetDvar( "vd_fiend_spawn", "" );
	if ( GetDvarInt( "vd_fiends" ) != 1 )
	{
		return;
	}
	level.vd_fd_seen = [];
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );
	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_fd_on_death );
	level thread vd_fd_watch();
}

vd_fd_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_fd_watch()
{
	level endon( "end_game" );
	next = GetTime() + 15000;
	for ( ;; )
	{
		wait 0.5;
		want = GetDvar( "vd_fiend_spawn" );
		if ( want == "" )
		{
			if ( level.round_number < GetDvarInt( "vd_fiend_round" ) || GetTime() < next || vd_fd_alive() >= GetDvarInt( "vd_fiend_max" ) )
			{
				continue;
			}
			if ( IsDefined( level.flag["dog_round"] ) && flag( "dog_round" ) )
			{
				continue;
			}
			kinds = array( "bomber", "shocker", "thief" );
			want = kinds[ RandomInt( kinds.size ) ];
		}
		z = vd_fd_pick();
		if ( !IsDefined( z ) )
		{
			continue;
		}
		SetDvar( "vd_fiend_spawn", "" );
		every = GetDvarInt( "vd_fiend_every" );
		next = GetTime() + int( RandomFloatRange( 0.7, 1.4 ) * every * 1000 );
		z vd_fd_make( want );
	}
}

vd_fd_alive()
{
	n = 0;
	zombies = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < zombies.size; i++ )
	{
		if ( IsAlive( zombies[i] ) && IsDefined( zombies[i].vd_fiend ) )
		{
			n++;
		}
	}
	return n;
}

// A plain walking zombie: not a boss, bounty, elite or the golden one.
vd_fd_pick()
{
	zombies = GetAiSpeciesArray( "axis", "all" );
	ok = [];
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsAlive( z ) || !IsDefined( z.animname ) || z.animname != "zombie" || !is_true( z.has_legs ) )
		{
			continue;
		}
		if ( IsDefined( z.vd_fiend ) || IsDefined( z.overrideActorDamage ) || is_true( z.vd_wd_frozen ) || !is_true( z.completed_emerging_into_playable_area ) || scripts\sp\zom\vd_classes::vd_cls_special( z ) )
		{
			continue;
		}
		ok[ ok.size ] = z;
	}
	if ( ok.size == 0 )
	{
		return undefined;
	}
	return ok[ RandomInt( ok.size ) ];
}

vd_fd_make( id )
{
	self.vd_fiend = id;
	self.vd_fd_loot = 0;
	self.health = int( self.health * 1.5 );
	if ( self.health > self.maxhealth )
	{
		self.maxhealth = self.health;
	}
	self maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
	switch ( id )
	{
		case "bomber":
			self vd_fd_glow( "zapper_light_notready", "powerup_on_caution", "j_head" );
			self vd_fd_glow( "zapper_light_notready", "powerup_on_caution", "j_spine4" );
			self thread vd_fd_bomber();
			vd_fd_first( id, "^1BOMBER^7 - red light. It blows up: kill it in a crowd" );
			break;
		case "shocker":
			self vd_fd_glow( "elec_torso", "tesla_head_light", "j_spinelower" );
			self thread vd_fd_shocker();
			vd_fd_first( id, "^5SHOCKER^7 - it blinks towards you. Its death zaps the others" );
			break;
		case "thief":
			self vd_fd_glow( "powerup_on_solo", "powerup_on", "j_spine4" );
			vd_fd_first( id, "^3THIEF^7 - its hits steal 500 points. Kill it to get them back" );
			break;
	}
}

vd_fd_glow( fx, other, tag )
{
	if ( !IsDefined( level._effect[ fx ] ) )
	{
		fx = other;
	}
	if ( IsDefined( level._effect[ fx ] ) )
	{
		PlayFXOnTag( level._effect[ fx ], self, tag );
	}
}

// Explained once per game, a short warning after that.
vd_fd_first( id, text )
{
	if ( !IsDefined( level.vd_fd_seen[ id ] ) )
	{
		level.vd_fd_seen[ id ] = true;
		scripts\sp\zom\vd_wild::vd_wd_tell( text );
	}
}

vd_fd_bomber()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 0.1;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( scripts\sp\zom\vd_wild::vd_wd_up( players[i] ) && Distance( players[i].origin, self.origin ) < 75 )
			{
				self.vd_fd_owner = players[i];
				self DoDamage( self.health + 100, self.origin );	// the death callback lights the fuse
				return;
			}
		}
	}
}

vd_fd_boom( at, owner )
{
	light = Spawn( "script_model", at + ( 0, 0, 20 ) );
	light SetModel( "tag_origin" );
	wait 0.05;
	light vd_fd_glow( "zapper_light_notready", "powerup_on_caution", "tag_origin" );
	PlaySoundAtPosition( "zmb_hellhound_prespawn", at );
	wait 1;
	light Delete();
	scripts\sp\zom\vd_relics::vd_rl_fx( "def_explosion", at + ( 0, 0, 10 ) );
	PlaySoundAtPosition( "zmb_phdflop_explo", at );
	Earthquake( 0.5, 0.7, at, 600 );
	if ( IsDefined( owner ) )
	{
		owner scripts\sp\zom\vd_classes::vd_cls_blast( at, 200, level.zombie_health * 1.5 );
	}
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( scripts\sp\zom\vd_wild::vd_wd_up( players[i] ) && Distance( players[i].origin, at ) < 130 && players[i].health > 50 )
		{
			players[i] DoDamage( 45, at );
		}
	}
}

vd_fd_shocker()
{
	self endon( "death" );
	for ( ;; )
	{
		wait RandomFloatRange( 2.5, 4.5 );
		if ( is_true( self.vd_wd_frozen ) || is_true( self.is_traversing ) || !is_true( self.has_legs ) )
		{
			continue;
		}
		p = get_closest_player( self.origin );
		if ( !scripts\sp\zom\vd_wild::vd_wd_up( p ) || Distance( p.origin, self.origin ) < 260 )
		{
			continue;
		}
		// Only straight over open floor it could have walked.
		start = self.origin + ( 0, 0, 20 );
		dir = VectorNormalize( p.origin + ( 0, 0, 20 ) - start );
		stop = PlayerPhysicsTrace( start, start + dir * 200 );
		if ( Distance( start, stop ) < 120 )
		{
			continue;
		}
		to = scripts\sp\zom\vd_arena::vd_ar_floor( stop );
		if ( abs( to[2] - self.origin[2] ) > 60 )
		{
			continue;
		}
		scripts\sp\zom\vd_relics::vd_rl_fx( "tesla_head_light", self.origin + ( 0, 0, 40 ) );
		self ForceTeleport( to, self.angles );
		scripts\sp\zom\vd_relics::vd_rl_fx( "switch_sparks", to + ( 0, 0, 40 ) );
		PlaySoundAtPosition( "zmb_hellhound_bolt", to );
	}
}

// From the player damage code in vd_classes.gsc: self = player that got hit.
vd_fd_steal( z )
{
	take = 500;
	if ( self.score < take )
	{
		take = self.score;
	}
	if ( take <= 0 )
	{
		return;
	}
	self maps\_zombiemode_score::minus_to_player_score( take );
	z.vd_fd_loot += take;
	self iPrintLn( "^1The THIEF took " + take + " points^7 - kill it to get them back" );
}

vd_fd_on_death()
{
	if ( !IsDefined( self.vd_fiend ) )
	{
		return;
	}
	killer = self.attacker;
	if ( !IsDefined( killer ) || !IsPlayer( killer ) )
	{
		killer = self.vd_fd_owner;
	}
	switch ( self.vd_fiend )
	{
		case "bomber":
			level thread vd_fd_boom( self.origin, killer );
			break;
		case "shocker":
			if ( IsDefined( killer ) )
			{
				killer thread vd_fd_zap( self.origin );
			}
			break;
		case "thief":
			if ( IsDefined( killer ) )
			{
				pay = self.vd_fd_loot + 750;
				killer maps\_zombiemode_score::add_to_player_score( pay );
				killer iPrintLnBold( "^2THIEF KILLED^7 +" + pay );
				killer PlayLocalSound( "zmb_cha_ching" );
			}
			break;
	}
}

vd_fd_zap( at )
{
	self endon( "disconnect" );
	wait 0.1;
	list = scripts\sp\zom\vd_relics::vd_rl_nearest( at, 280, 8, undefined );
	for ( i = 0; i < list.size; i++ )
	{
		if ( !IsDefined( list[i] ) )
		{
			continue;
		}
		scripts\sp\zom\vd_relics::vd_rl_fx( "tesla_head_light", list[i].origin + ( 0, 0, 50 ) );
		self scripts\sp\zom\vd_relics::vd_rl_hurt( list[i], int( level.zombie_health * 0.8 ) + 1 );
		wait 0.05;
	}
}
