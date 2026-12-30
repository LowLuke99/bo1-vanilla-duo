// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_bosspower.gsc : the boss roster, their powers and the health bar
//
//  vd_boss.gsc spawns a boss and keeps it alive and fair (damage caps, traps,
//  stuck check). This file decides which boss comes and what it can do.
//
//      ROUND  BOSS          WHAT IT DOES
//      1-22   BRUTE         body shots do half
//      1-22   STALKER       hidden until it is hurt
//      1-27   SPLITTER      4 more come when it dies
//      8+     LEAPER        jumps onto the red mark under you
//      8+     PYRO          leaves burning ground behind it
//      12+    TEMPEST       calls lightning down on everybody
//      14+    NECROMANCER   raises zombies. 3 or more alive: it takes half damage
//      20+    WARDEN        shield: only the knife or explosives break it
//      20+    LEECH LORD    drains players close to it and heals from that
//      28+    OVERLORD      3 phases, each with another boss's power. Also the
//                           final boss of the small arena
//
//  Never the same boss twice in a row. From round 15 every boss has 5% more
//  health per round (at most 2x), on top of the normal zombie health.
//  No boss power can put a player down by itself: only its hits can.
//
//  Dvars: vd_boss_bar 1|0 (health bar)
//  Test shortcut: vd_boss_kind <name in small letters> (host console)
//  spawns that boss now: leaper pyro tempest necromancer warden leech overlord
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_bp_roster();
	level thread vd_bp_boot();
}

init()
{
	vd_bp_roster();
	level thread vd_bp_boot();
}

vd_bp_roster()
{
	if ( IsDefined( level.vd_bp_list ) )
	{
		return;
	}
	level.vd_bp_list = [];
	vd_bp_add( "brute", 1, 22, 1.5, "run", "BRUTE", "body shots do half: aim for the head" );
	vd_bp_add( "stalker", 1, 22, 0.9, "sprint", "STALKER", "hidden: it glows once it is hurt" );
	vd_bp_add( "splitter", 1, 27, 1, "sprint", "SPLITTER", "4 more come when it dies" );
	vd_bp_add( "leaper", 8, 999, 1, "sprint", "LEAPER", "it jumps on the red mark: move" );
	vd_bp_add( "pyro", 8, 999, 1.1, "sprint", "PYRO", "the ground burns behind it: do not run in circles" );
	vd_bp_add( "tempest", 12, 999, 1.1, "run", "TEMPEST", "stay off the red marks" );
	vd_bp_add( "necromancer", 14, 999, 1.1, "run", "NECROMANCER", "kill the zombies it raises, they protect it" );
	vd_bp_add( "warden", 20, 999, 1, "sprint", "WARDEN", "sparking shield: knife it or blow it up" );
	vd_bp_add( "leech", 20, 999, 1.2, "run", "LEECH LORD", "keep away from it: it drinks your health" );
	vd_bp_add( "overlord", 28, 999, 1.5, "sprint", "OVERLORD", "3 phases, 3 powers" );
}

vd_bp_add( id, first, last, health, speed, name, tip )
{
	b = SpawnStruct();
	b.id = id;
	b.first = first;
	b.last = last;
	b.health = health;
	b.speed = speed;
	b.name = name;
	b.tip = tip;
	level.vd_bp_list[ id ] = b;
}

vd_bp_boot()
{
	if ( is_true( level.vd_bp_booted ) )
	{
		return;
	}
	level.vd_bp_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	if ( GetDvar( "vd_boss_bar" ) == "" )
	{
		SetDvar( "vd_boss_bar", "1" );
	}
	SetDvar( "vd_boss_kind", "" );
	PrecacheShader( "white" );
	level.vd_bp_last = "";
	level.vd_bp_shield = false;
	for ( ;; )
	{
		wait 0.5;
		id = GetDvar( "vd_boss_kind" );
		if ( id == "" )
		{
			continue;
		}
		SetDvar( "vd_boss_kind", "" );
		if ( IsDefined( level.vd_bp_list[ id ] ) )
		{
			level.vd_bp_force = id;
			level thread scripts\sp\zom\vd_boss::vd_boss_spawn( undefined );
		}
	}
}

vd_bp_pick()
{
	if ( IsDefined( level.vd_bp_force ) )
	{
		id = level.vd_bp_force;
		level.vd_bp_force = undefined;
		level.vd_bp_last = id;
		return id;
	}
	if ( is_true( level.vd_boss_final ) )
	{
		return "overlord";
	}
	ok = [];
	keys = GetArrayKeys( level.vd_bp_list );
	for ( i = 0; i < keys.size; i++ )
	{
		b = level.vd_bp_list[ keys[i] ];
		if ( level.round_number >= b.first && level.round_number <= b.last && b.id != level.vd_bp_last )
		{
			ok[ ok.size ] = b.id;
		}
	}
	level.vd_bp_last = ok[ RandomInt( ok.size ) ];
	return level.vd_bp_last;
}

vd_bp_health( id )
{
	mult = 1;
	if ( IsDefined( level.vd_bp_list[ id ] ) )
	{
		mult = level.vd_bp_list[ id ].health;
	}
	late = 1 + 0.05 * ( level.round_number - 15 );
	if ( late < 1 )
	{
		late = 1;
	}
	if ( late > 2 )
	{
		late = 2;
	}
	return mult * late;
}

vd_bp_speed( id )
{
	if ( IsDefined( level.vd_bp_list[ id ] ) )
	{
		return level.vd_bp_list[ id ].speed;
	}
	return "sprint";
}

vd_bp_announce( id )
{
	if ( IsDefined( level.vd_bp_list[ id ] ) )
	{
		b = level.vd_bp_list[ id ];
		iPrintLnBold( "^1BOSS: " + b.name + "^7 - " + b.tip );
		return;
	}
	iPrintLnBold( "^1BOSS ZOMBIE^7 - kill it for a Max Ammo" );
}

// self = boss, once it is set up. Also runs for the copy of a stuck boss.
vd_bp_start( id )
{
	level.vd_bp_shield = false;
	level thread vd_bp_bar( self, id );
	self thread vd_bp_body_fx( id );
	self vd_bp_power( id );
}

vd_bp_power( id )
{
	switch ( id )
	{
		case "leaper":
			self thread vd_bp_leaper();
			break;
		case "pyro":
			self thread vd_bp_pyro();
			break;
		case "tempest":
			self thread vd_bp_tempest();
			break;
		case "necromancer":
			self thread vd_bp_necromancer();
			break;
		case "warden":
			self thread vd_bp_warden();
			break;
		case "leech":
			self thread vd_bp_leech();
			break;
		case "overlord":
			self thread vd_bp_overlord();
			break;
	}
}

vd_bp_body_fx( id )
{
	self endon( "death" );
	fx = "";
	switch ( id )
	{
		case "pyro":
			fx = "character_fire_death_torso";
			break;
		case "tempest":
		case "warden":
		case "overlord":
			fx = "elec_torso";
			break;
	}
	while ( fx != "" && IsDefined( level._effect[ fx ] ) )
	{
		PlayFXOnTag( level._effect[ fx ], self, "j_spinelower" );
		wait 6;
	}
}

// Called for each player hit on the boss, before the damage caps.
vd_bp_filter( damage, attacker, mod )
{
	if ( is_true( attacker.vd_striking ) )
	{
		return 1;	// lightning never hurts a boss
	}
	if ( level.vd_bp_shield )
	{
		// Class and relic blasts count as explosives. Buddy bullets and fire do not.
		blast = is_true( attacker.vd_blasting ) && !IsDefined( attacker.vd_bd_amount ) && !is_true( attacker.vd_fire_tick );
		if ( mod == "MOD_MELEE" || scripts\sp\zom\vd_classes::vd_cls_explosive_mod( mod ) || blast )
		{
			level.vd_bp_shield = false;
			self notify( "vd_shield_broken" );
			return damage;
		}
		return 1;
	}
	if ( IsDefined( self.vd_minions ) && self.vd_minions >= 3 )
	{
		return int( damage * 0.5 ) + 1;
	}
	return damage;
}

// ---------------------------------------------------------------------------
//  Helpers
// ---------------------------------------------------------------------------

vd_bp_up( p )
{
	return scripts\sp\zom\vd_wild::vd_wd_up( p );
}

// Power damage never downs anyone.
vd_bp_hurt( p, amount, from )
{
	if ( p.health <= amount + 5 )
	{
		amount = p.health - 5;
	}
	if ( amount > 0 )
	{
		p DoDamage( amount, from );
	}
}

vd_bp_nearest( from, range )
{
	best = undefined;
	far = range;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		d = Distance( players[i].origin, from );
		if ( vd_bp_up( players[i] ) && d < far )
		{
			far = d;
			best = players[i];
		}
	}
	return best;
}

vd_bp_wait_inside()
{
	self endon( "death" );
	while ( !is_true( self.completed_emerging_into_playable_area ) )
	{
		wait 0.5;
	}
}

vd_bp_mark( at, seconds )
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
	wait seconds;
	mark Delete();
}

// ---------------------------------------------------------------------------
//  Powers. Each one stops with the boss, or when an Overlord changes phase.
// ---------------------------------------------------------------------------

vd_bp_leaper()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self vd_bp_wait_inside();
	next = 0;
	for ( ;; )
	{
		wait 0.3;
		if ( GetTime() < next )
		{
			continue;
		}
		p = vd_bp_nearest( self.origin, 1000 );
		if ( !IsDefined( p ) || Distance( p.origin, self.origin ) < 180 || is_true( self.is_traversing ) || !is_true( self.has_legs ) )
		{
			continue;
		}
		if ( !SightTracePassed( self.origin + ( 0, 0, 60 ), p.origin + ( 0, 0, 50 ), false, undefined ) )
		{
			continue;
		}
		at = scripts\sp\zom\vd_arena::vd_ar_floor( p.origin );
		level thread vd_bp_mark( at, 1.4 );
		wait 0.6;
		self vd_bp_leap( at );
		next = GetTime() + RandomIntRange( 4000, 6000 );
	}
}

// Carried through the air by an invisible object, then a slam.
vd_bp_leap( at )
{
	from = self.origin;
	carrier = Spawn( "script_origin", from );
	carrier.angles = self.angles;
	self thread vd_bp_leap_cleanup( carrier );
	self LinkTo( carrier );
	self PlaySound( "zmb_hellhound_vocals_close" );
	high = ( ( from[0] + at[0] ) / 2, ( from[1] + at[1] ) / 2, at[2] + 130 );
	if ( from[2] > at[2] )
	{
		high = ( high[0], high[1], from[2] + 130 );
	}
	carrier MoveTo( high, 0.4, 0, 0.2 );
	wait 0.4;
	carrier MoveTo( at, 0.35, 0.2, 0 );
	wait 0.4;
	self Unlink();
	carrier Delete();
	scripts\sp\zom\vd_relics::vd_rl_fx( "large_ceiling_dust", at + ( 0, 0, 10 ) );
	scripts\sp\zom\vd_relics::vd_rl_fx( "powerup_grabbed_wave_caution", at + ( 0, 0, 20 ) );
	PlaySoundAtPosition( "zmb_phdflop_explo", at );
	Earthquake( 0.6, 0.8, at, 900 );
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( vd_bp_up( players[i] ) && Distance( players[i].origin, at ) < 140 )
		{
			vd_bp_hurt( players[i], 50, at );
		}
	}
}

vd_bp_leap_cleanup( carrier )
{
	carrier endon( "death" );
	self waittill( "death" );
	carrier Delete();
}

vd_bp_pyro()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self vd_bp_wait_inside();
	last = self.origin;
	for ( ;; )
	{
		wait 0.4;
		if ( Distance( self.origin, last ) < 90 )
		{
			continue;
		}
		last = self.origin;
		level thread vd_bp_fire( scripts\sp\zom\vd_arena::vd_ar_floor( last ), 7 );
	}
}

// A burning spot on the floor.
vd_bp_fire( at, seconds )
{
	for ( t = 0; t < seconds * 2; t++ )
	{
		if ( t % 2 == 0 )
		{
			scripts\sp\zom\vd_relics::vd_rl_fx( "character_fire_pain_sm", at + ( 0, 0, 4 ) );
		}
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( vd_bp_up( players[i] ) && Distance( players[i].origin, at ) < 50 )
			{
				vd_bp_hurt( players[i], 12, at );
			}
		}
		wait 0.5;
	}
}

vd_bp_tempest()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self vd_bp_wait_inside();
	for ( ;; )
	{
		wait 6;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( !vd_bp_up( players[i] ) )
			{
				continue;
			}
			// One right under you, two where you could run to.
			level thread scripts\sp\zom\vd_bloodmoon::vd_bm_strike( scripts\sp\zom\vd_arena::vd_ar_floor( players[i].origin ), players[i] );
			level thread scripts\sp\zom\vd_bloodmoon::vd_bm_strike( scripts\sp\zom\vd_bloodmoon::vd_bm_spot( players[i] ), players[i] );
			level thread scripts\sp\zom\vd_bloodmoon::vd_bm_strike( scripts\sp\zom\vd_bloodmoon::vd_bm_spot( players[i] ), players[i] );
		}
	}
}

vd_bp_necromancer()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self vd_bp_wait_inside();
	minions = [];
	next = GetTime() + 3000;
	self.vd_minions = 0;
	for ( ;; )
	{
		wait 0.5;
		left = [];
		for ( i = 0; i < minions.size; i++ )
		{
			if ( IsDefined( minions[i] ) && IsAlive( minions[i] ) )
			{
				left[ left.size ] = minions[i];
			}
		}
		minions = left;
		self.vd_minions = minions.size;
		if ( GetTime() < next || minions.size >= 4 || !IsDefined( level.enemy_spawns ) || level.enemy_spawns.size == 0 )
		{
			continue;
		}
		next = GetTime() + 11000;
		PlaySoundAtPosition( "zmb_hellhound_prespawn", self.origin );
		scripts\sp\zom\vd_relics::vd_rl_fx( "powerup_grabbed_wave_solo", self.origin + ( 0, 0, 30 ) );
		for ( n = 0; n < 3; n++ )
		{
			z = spawn_zombie( level.enemy_spawns[ RandomInt( level.enemy_spawns.size ) ] );
			if ( IsDefined( z ) )
			{
				minions[ minions.size ] = z;
				z thread vd_bp_minion();
			}
			wait 0.3;
		}
	}
}

vd_bp_minion()
{
	self endon( "death" );
	self.vd_split = true;	// no elite, no fiend
	if ( !is_true( self.zombie_init_done ) )
	{
		self waittill( "zombie_init_done" );
	}
	self maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
	if ( IsDefined( level._effect["powerup_on_solo"] ) )
	{
		PlayFXOnTag( level._effect["powerup_on_solo"], self, "j_spine4" );
	}
}

vd_bp_warden()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self thread vd_bp_shield_off();
	self vd_bp_wait_inside();
	for ( ;; )
	{
		wait 7;
		level.vd_bp_shield = true;
		iPrintLn( "^5SHIELD UP^7 - knife it or blow it up" );
		self thread vd_bp_shield_fx();
		vd_bp_shield_wait( 9 );
		if ( !level.vd_bp_shield )
		{
			iPrintLn( "^2SHIELD BROKEN" );
			scripts\sp\zom\vd_relics::vd_rl_fx( "switch_sparks", self.origin + ( 0, 0, 40 ) );
			self PlaySound( "zmb_hellhound_bolt" );
			wait 5;
		}
		level.vd_bp_shield = false;
	}
}

vd_bp_shield_wait( seconds )
{
	for ( t = 0; t < seconds && level.vd_bp_shield; t += 0.1 )
	{
		wait 0.1;
	}
}

vd_bp_shield_off()
{
	self waittill_any( "death", "vd_new_phase" );
	level.vd_bp_shield = false;
}

vd_bp_shield_fx()
{
	self endon( "death" );
	while ( level.vd_bp_shield )
	{
		scripts\sp\zom\vd_relics::vd_rl_fx( "tesla_head_light", self.origin + ( 0, 0, 55 ) );
		scripts\sp\zom\vd_relics::vd_rl_fx( "switch_sparks", self.origin + ( 0, 0, 30 ) );
		wait 0.4;
	}
}

vd_bp_leech()
{
	self endon( "death" );
	self endon( "vd_new_phase" );
	self vd_bp_wait_inside();
	for ( ;; )
	{
		wait 1;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( !vd_bp_up( p ) || Distance( p.origin, self.origin ) > 260 || !SightTracePassed( self.origin + ( 0, 0, 50 ), p GetEye(), false, undefined ) )
			{
				continue;
			}
			vd_bp_hurt( p, 12, self.origin );
			scripts\sp\zom\vd_relics::vd_rl_fx( "bloodspurt", self.origin + ( 0, 0, 50 ) );
			// Writing health also changes maxhealth, and the damage caps use that.
			full = self.maxhealth;
			hp = self.health + int( full * 0.01 );
			if ( hp > full )
			{
				hp = full;
			}
			self.health = hp;
			self.maxhealth = full;
		}
	}
}

vd_bp_overlord()
{
	self endon( "death" );
	powers = array_randomize( array( "leaper", "pyro", "tempest", "necromancer", "warden", "leech" ) );
	self vd_bp_wait_inside();
	for ( phase = 0; phase < 3; phase++ )
	{
		while ( self.health > self.maxhealth * ( 3 - phase ) / 3 )
		{
			wait 0.2;
		}
		self notify( "vd_new_phase" );
		wait 0.1;
		self.vd_minions = undefined;
		b = level.vd_bp_list[ powers[ phase ] ];
		iPrintLnBold( "^1OVERLORD, PHASE " + ( phase + 1 ) + ": " + b.name + "^7 - " + b.tip );
		Earthquake( 0.5, 1, self.origin, 1200 );
		self vd_bp_power( powers[ phase ] );
	}
}

// ---------------------------------------------------------------------------
//  Health bar: 2 elements shared by both players, only while a boss lives
// ---------------------------------------------------------------------------

vd_bp_bar( boss, id )
{
	if ( GetDvarInt( "vd_boss_bar" ) != 1 )
	{
		return;
	}
	level notify( "vd_bp_bar" );
	level endon( "vd_bp_bar" );
	name = "BOSS";
	if ( IsDefined( level.vd_bp_list[ id ] ) )
	{
		name = level.vd_bp_list[ id ].name;
	}
	text = vd_bp_bar_piece( 106 );
	text.font = "default";
	text.fontScale = 1.5;
	text.color = ( 1, 0.5, 0.4 );
	text SetText( name );
	bar = vd_bp_bar_piece( 126 );
	level thread vd_bp_bar_cleanup( text, bar );
	shown = -1;
	while ( IsDefined( boss ) && IsAlive( boss ) )
	{
		width = int( 260 * boss.health / boss.maxhealth );
		if ( width < 2 )
		{
			width = 2;
		}
		if ( width != shown )
		{
			shown = width;
			bar SetShader( "white", width, 6 );
		}
		if ( level.vd_bp_shield )
		{
			bar.color = ( 0.3, 0.7, 1 );
		}
		else
		{
			bar.color = ( 0.85, 0.1, 0.08 );
		}
		wait 0.1;
	}
	level notify( "vd_bp_bar" );
}

vd_bp_bar_piece( y )
{
	h = NewHudElem();
	h.alignX = "center";
	h.alignY = "top";
	h.horzAlign = "center";
	h.vertAlign = "top";
	h.y = y;
	h.foreground = true;
	h.hidewheninmenu = true;
	h.sort = 4;
	return h;
}

vd_bp_bar_cleanup( text, bar )
{
	level waittill( "vd_bp_bar" );
	text Destroy();
	bar Destroy();
}
