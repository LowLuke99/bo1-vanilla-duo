// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_wild.gsc : WILD DROPS - short, crazy effects for the whole team
//
//  From round vd_wild_round (2), each kill has a vd_wild_chance (2.5) in 100
//  chance to drop one, at most vd_wild_max (2) per round (6 in a Blood Moon).
//    GUN ROULETTE   25 s: a new Pack-a-Punched gun every 5 s, endless ammo.
//                   Your own guns are untouched.
//    TIME FREEZE    8 s: normal zombies stand still, one hit shatters them
//    GROUND SLAM    20 s: every jump you land throws the zombies around you
//    GUN SWARM      25 s: 4 floating guns circle you and shoot
//
//  Test shortcut: vd_wild_give roulette|freeze|slam|swarm (host console)
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_wd_boot();
}

init()
{
	level thread vd_wd_boot();
}

vd_wd_boot()
{
	if ( is_true( level.vd_wd_booted ) )
	{
		return;
	}
	level.vd_wd_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_wd_dvar( "vd_wild", "1" );
	vd_wd_dvar( "vd_wild_round", "2" );
	vd_wd_dvar( "vd_wild_chance", "2.5" );
	vd_wd_dvar( "vd_wild_max", "2" );
	SetDvar( "vd_wild_give", "" );
	if ( GetDvarInt( "vd_wild" ) != 1 )
	{
		return;
	}
	list = [];
	list["roulette"] = vd_wd_new( "GUN ROULETTE", "a new packed gun every 5 seconds, endless ammo", 25, "thundergun_zm" );
	list["freeze"] = vd_wd_new( "TIME FREEZE", "zombies stand still, one hit shatters them", 8, "ray_gun_zm" );
	list["slam"] = vd_wd_new( "GROUND SLAM", "jump, and the landing throws them all", 20, "china_lake_zm" );
	list["swarm"] = vd_wd_new( "GUN SWARM", "4 guns circle you and shoot", 25, "mp5k_zm" );
	level.vd_wd_kinds = list;
	level.vd_wd_dropped = 0;
	level.vd_wd_last = "";
	level thread vd_wd_hook();

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );
	maps\_zombiemode_spawner::register_zombie_death_event_callback( ::vd_wd_on_death );
	level thread vd_wd_rounds();
	level thread vd_wd_shortcut();
}

vd_wd_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_wd_new( name, text, seconds, gun )
{
	k = SpawnStruct();
	k.name = name;
	k.text = text;
	k.seconds = seconds;
	k.gun = gun;	// the model that spins on the floor
	k.hud = name + "  ";
	return k;
}

vd_wd_up( p )
{
	return IsDefined( p ) && p.sessionstate == "playing" && !p maps\_laststand::player_is_in_laststand();
}

vd_wd_tell( text )
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] iPrintLnBold( text );
	}
}

// ---------------------------------------------------------------------------
//  Dropping and picking up
// ---------------------------------------------------------------------------

vd_wd_rounds()
{
	for ( ;; )
	{
		level waittill( "start_of_round" );
		level.vd_wd_dropped = 0;
	}
}

vd_wd_on_death()
{
	if ( !IsDefined( self.attacker ) || !IsPlayer( self.attacker ) || level.round_number < GetDvarInt( "vd_wild_round" ) )
	{
		return;
	}
	if ( !is_true( self.completed_emerging_into_playable_area ) )
	{
		return;
	}
	chance = GetDvarFloat( "vd_wild_chance" ) * self.attacker scripts\sp\zom\vd_classes2::vd_c2_wild_luck();
	most = GetDvarInt( "vd_wild_max" );
	if ( is_true( level.vd_bm_on ) )
	{
		chance *= 3;
		most *= 3;
	}
	if ( level.vd_wd_dropped >= most || is_true( level.vd_wd_waiting ) || RandomFloat( 100 ) >= chance )
	{
		return;
	}
	level.vd_wd_dropped++;
	level thread vd_wd_drop( vd_wd_pick(), self.origin );
}

vd_wd_pick()
{
	keys = GetArrayKeys( level.vd_wd_kinds );
	id = keys[ RandomInt( keys.size ) ];
	while ( id == level.vd_wd_last )
	{
		id = keys[ RandomInt( keys.size ) ];
	}
	level.vd_wd_last = id;
	return id;
}

vd_wd_drop( id, at )
{
	k = level.vd_wd_kinds[ id ];
	level.vd_wd_waiting = true;
	m = Spawn( "script_model", at + ( 0, 0, 44 ) );
	m SetModel( GetWeaponModel( k.gun ) );
	m useweaponhidetags( k.gun );
	wait 0.05;
	PlayFXOnTag( level._effect["powerup_on_caution"], m, "tag_origin" );
	PlaySoundAtPosition( "zmb_spawn_powerup", at );
	iPrintLn( "^3WILD DROP: ^7" + k.name );
	m thread vd_wd_spin();

	got = false;
	end = GetTime() + 25000;
	while ( !got && GetTime() < end )
	{
		wait 0.1;
		left = end - GetTime();
		if ( left < 6000 )
		{
			if ( int( left / 250 ) % 2 == 0 )
			{
				m Hide();
			}
			else
			{
				m Show();
			}
		}
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( vd_wd_up( players[i] ) && DistanceSquared( players[i].origin, at ) < 70 * 70 )
			{
				got = true;
			}
		}
	}
	m Delete();
	level.vd_wd_waiting = false;
	if ( got )
	{
		PlayFX( level._effect["powerup_grabbed_caution"], at + ( 0, 0, 40 ) );
		PlaySoundAtPosition( "zmb_powerup_grabbed", at );
		vd_wd_start( id );
	}
}

vd_wd_spin()
{
	self endon( "death" );
	for ( ;; )
	{
		self RotateYaw( 360, 2.5 );
		wait 2.5;
	}
}

vd_wd_start( id )
{
	k = level.vd_wd_kinds[ id ];
	vd_wd_tell( "^3" + k.name + "^7 - " + k.text );
	if ( id == "freeze" )
	{
		level thread vd_wd_freeze( k.seconds );
	}
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( !vd_wd_up( p ) )
		{
			continue;
		}
		p thread vd_wd_timer( k );
		switch ( id )
		{
			case "roulette":
				p thread vd_wd_roulette( k.seconds );
				break;
			case "slam":
				p thread vd_wd_slam( k.seconds );
				break;
			case "swarm":
				p notify( "vd_wd_swarm" );
				for ( s = 0; s < 4; s++ )
				{
					p thread scripts\sp\zom\vd_buddy::vd_bd_fly( 3, s * 90, k.seconds, "orbit" );
				}
				break;
		}
	}
}

// One countdown line. A newer drop takes the line over.
vd_wd_timer( k )
{
	self endon( "disconnect" );
	self notify( "vd_wd_timer" );
	if ( IsDefined( self.vd_wd_hud ) )
	{
		self.vd_wd_hud Destroy();
	}
	hud = NewClientHudElem( self );
	self.vd_wd_hud = hud;
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "bottom";
	hud.y = -160;
	hud.font = "default";
	hud.fontScale = 1.8;
	hud.color = ( 1, 0.85, 0.3 );
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	hud.label = k.hud;
	self endon( "vd_wd_timer" );
	for ( left = k.seconds; left > 0 && vd_wd_up( self ); left-- )
	{
		hud SetValue( left );
		wait 1;
	}
	hud Destroy();
	self.vd_wd_hud = undefined;
}

// ---------------------------------------------------------------------------
//  GUN ROULETTE. Works like the stock Death Machine: the gun comes on top of
//  the player's own guns, and the "drinking" flag blocks box, walls and
//  machines, so no own gun can be swapped away.
// ---------------------------------------------------------------------------

vd_wd_guns()
{
	all = array( "thundergun_upgraded_zm", "ray_gun_upgraded_zm", "crossbow_explosive_upgraded_zm", "hk21_upgraded_zm", "rpk_upgraded_zm", "commando_upgraded_zm", "spas_upgraded_zm", "hs10_upgraded_zm", "china_lake_upgraded_zm", "m72_law_upgraded_zm", "galil_upgraded_zm", "python_upgraded_zm", "l96a1_upgraded_zm", "fnfal_upgraded_zm", "spectre_upgraded_zm" );
	out = [];
	for ( i = 0; i < all.size; i++ )
	{
		base = scripts\sp\zom\vd_relics::vd_rl_base_name( all[i] );
		if ( base != all[i] && IsDefined( level.zombie_include_weapons[ base ] ) && !self maps\_zombiemode_weapons::has_weapon_or_upgrade( base ) )
		{
			out[ out.size ] = all[i];
		}
	}
	return array_randomize( out );
}

vd_wd_roulette( seconds )
{
	self endon( "disconnect" );
	self.vd_wd_roulette_end = GetTime() + seconds * 1000;
	if ( is_true( self.vd_wd_spinning ) )
	{
		return;	// already on: only the time is refilled
	}
	// Not in the middle of a perk bottle, the Pack-a-Punch or a Death Machine.
	while ( self is_drinking() || self has_powerup_weapon() )
	{
		wait 0.1;
		if ( !vd_wd_up( self ) || GetTime() > self.vd_wd_roulette_end )
		{
			return;
		}
	}
	guns = self vd_wd_guns();
	if ( guns.size == 0 )
	{
		return;
	}
	self.vd_wd_spinning = true;
	self.has_powerup_weapon = true;
	self increment_is_drinking();
	own = self GetCurrentWeapon();
	n = 0;
	next = 0;
	gun = undefined;
	while ( vd_wd_up( self ) && GetTime() < self.vd_wd_roulette_end )
	{
		if ( GetTime() >= next )
		{
			next = GetTime() + 5000;
			old = gun;
			gun = guns[ n % guns.size ];
			n++;
			self.vd_wd_gun = gun;
			self GiveWeapon( gun, 0, self maps\_zombiemode_weapons::get_pack_a_punch_weapon_options( gun ) );
			self SwitchToWeapon( gun );
			self PlayLocalSound( "zmb_cha_ching" );
			if ( IsDefined( old ) && old != gun )
			{
				self TakeWeapon( old );
			}
		}
		self SetWeaponAmmoClip( gun, WeaponClipSize( gun ) );
		self GiveMaxAmmo( gun );
		wait 0.1;
	}
	self TakeWeapon( gun );
	self.has_powerup_weapon = false;
	if ( vd_wd_up( self ) )
	{
		self decrement_is_drinking();
		if ( IsDefined( own ) && self HasWeapon( own ) )
		{
			self SwitchToWeapon( own );
		}
		else
		{
			left = self GetWeaponsListPrimaries();
			if ( left.size > 0 )
			{
				self SwitchToWeapon( left[0] );
			}
		}
	}
	else
	{
		// Going down: stock code has a list of the guns to hand back on a
		// revive, and this one may be on it.
		while ( self.sessionstate == "playing" && self maps\_laststand::player_is_in_laststand() )
		{
			wait 0.1;
		}
		wait 0.5;
		if ( self HasWeapon( gun ) )
		{
			self TakeWeapon( gun );
			left = self GetWeaponsListPrimaries();
			if ( left.size > 0 )
			{
				self SwitchToWeapon( left[0] );
			}
		}
	}
	self.vd_wd_gun = undefined;
	self.vd_wd_spinning = false;
}

// ---------------------------------------------------------------------------
//  TIME FREEZE
// ---------------------------------------------------------------------------

vd_wd_freeze( seconds )
{
	level notify( "vd_wd_freeze" );
	level endon( "vd_wd_freeze" );
	level.vd_wd_freeze_end = GetTime() + seconds * 1000;
	while ( GetTime() < level.vd_wd_freeze_end )
	{
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			if ( IsAlive( zombies[i] ) && zombies[i] vd_wd_can_freeze() )
			{
				zombies[i] thread vd_wd_ice();
			}
		}
		wait 0.2;
	}
}

vd_wd_can_freeze()
{
	if ( is_true( self.vd_wd_frozen ) || is_true( self.isdog ) || !IsDefined( self.animname ) || self.animname != "zombie" )
	{
		return false;
	}
	if ( !is_true( self.completed_emerging_into_playable_area ) || is_true( self.is_traversing ) )
	{
		return false;
	}
	return !scripts\sp\zom\vd_classes::vd_cls_special( self );
}

// Pinned to a spot until the time is up or it dies.
vd_wd_ice()
{
	self.vd_wd_frozen = true;
	pin = Spawn( "script_origin", self.origin );
	pin.angles = self.angles;
	self LinkTo( pin );
	if ( IsDefined( level._effect["elec_torso"] ) )
	{
		PlayFXOnTag( level._effect["elec_torso"], self, "j_spinelower" );
	}
	while ( IsDefined( self ) && IsAlive( self ) && GetTime() < level.vd_wd_freeze_end )
	{
		wait 0.05;
	}
	if ( IsDefined( self ) )
	{
		self Unlink();
		self.vd_wd_frozen = false;
	}
	pin Delete();
}

vd_wd_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	wait 2;
	level.vd_wd_prev_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_wd_damage;
}

vd_wd_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_wd_prev_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );
	if ( is_true( self.vd_wd_frozen ) && IsDefined( attacker ) && IsPlayer( attacker ) && IsDefined( damage ) && damage > 0 )
	{
		scripts\sp\zom\vd_relics::vd_rl_fx( "tesla_head_light", self.origin + ( 0, 0, 50 ) );
		return self.health + 10;
	}
	return damage;
}

// ---------------------------------------------------------------------------
//  GROUND SLAM
// ---------------------------------------------------------------------------

vd_wd_slam( seconds )
{
	self endon( "disconnect" );
	self notify( "vd_wd_slam" );
	self endon( "vd_wd_slam" );
	end = GetTime() + seconds * 1000;
	air = 0;
	next = 0;
	while ( GetTime() < end && vd_wd_up( self ) )
	{
		wait 0.05;
		if ( !self IsOnGround() )
		{
			air += 0.05;
			continue;
		}
		if ( air >= 0.25 && GetTime() >= next )
		{
			next = GetTime() + 700;
			self thread vd_wd_shockwave();
		}
		air = 0;
	}
}

vd_wd_shockwave()
{
	at = self.origin;
	scripts\sp\zom\vd_relics::vd_rl_fx( "large_ceiling_dust", at + ( 0, 0, 10 ) );
	PlayFX( level._effect["powerup_grabbed_wave_caution"], at + ( 0, 0, 20 ) );
	PlaySoundAtPosition( "zmb_phdflop_explo", at );
	Earthquake( 0.35, 0.6, at, 500 );
	zombies = get_array_of_closest( at, GetAiSpeciesArray( "axis", "all" ), undefined, undefined, 230 );
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsDefined( z ) || !IsAlive( z ) )
		{
			continue;
		}
		away = VectorNormalize( z.origin - at + ( 0, 0, 1 ) );
		self scripts\sp\zom\vd_relics::vd_rl_hurt( z, int( level.zombie_health * 1.1 ) + 1 );
		if ( IsDefined( z ) && !IsAlive( z ) && !is_true( z.isdog ) )
		{
			z StartRagdoll();
			z LaunchRagdoll( away * 90 + ( 0, 0, 70 ) );
		}
	}
}

vd_wd_shortcut()
{
	for ( ;; )
	{
		wait 0.5;
		id = GetDvar( "vd_wild_give" );
		if ( id == "" )
		{
			continue;
		}
		SetDvar( "vd_wild_give", "" );
		if ( IsDefined( level.vd_wd_kinds[ id ] ) )
		{
			vd_wd_start( id );
		}
	}
}
