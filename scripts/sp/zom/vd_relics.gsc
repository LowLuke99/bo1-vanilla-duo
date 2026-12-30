// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_relics.gsc : RELIC GUNS - normal guns with a special power
//
//  STORMCALLER  Commando    hits jump to 4 zombies close by
//  WIDOWMAKER   L96A1       a shot kills the whole line of zombies
//  DRAGON       SPAS-12     burns everything in front of you
//  SINGULARITY  China Lake  a hit lures the horde to one spot, then blows up
//
//  Get one: vd_relic_chance (4) in 100 box spins, or buy it at its glowing
//  stand (Kino: theater, stage, dressing room) from round vd_relic_round (8).
//  Pack-a-Punch keeps the power. Lose the gun, lose the relic.
//  Powers scale with zombie health (x vd_relic_power), never with class or gun
//  bonuses. Bosses keep their own damage caps.
//
//  Test shortcut: vd_relic_give storm|widow|dragon|singularity
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_rl_boot();
}

init()
{
	level thread vd_rl_boot();
}

vd_rl_boot()
{
	if ( is_true( level.vd_rl_booted ) )
	{
		return;
	}
	level.vd_rl_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_rl_dvar( "vd_relics", "1" );
	vd_rl_dvar( "vd_relic_chance", "4" );
	vd_rl_dvar( "vd_relic_round", "8" );
	vd_rl_dvar( "vd_relic_power", "1" );
	SetDvar( "vd_relic_give", "" );
	if ( GetDvarInt( "vd_relics" ) != 1 )
	{
		return;
	}
	level.vd_rl_base = [];
	level.vd_rl_stands = [];
	list = [];
	list["storm"] = vd_rl_new( "storm", "commando_zm", "STORMCALLER", 9000, 0.4, "lightning jumps to 4 zombies close by" );
	list["widow"] = vd_rl_new( "widow", "l96a1_zm", "WIDOWMAKER", 8000, 0, "one shot kills the whole line" );
	list["dragon"] = vd_rl_new( "dragon", "spas_zm", "DRAGON", 8000, 0.3, "burns everything in front of you" );
	list["singularity"] = vd_rl_new( "singularity", "china_lake_zm", "SINGULARITY", 12000, 6, "lures the horde, then blows it up" );
	level.vd_relics = list;
	level thread vd_rl_hook();
	level thread vd_rl_connect();
	level thread vd_rl_shortcut();
	level thread vd_rl_place_stands();
}

vd_rl_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_rl_new( id, gun, name, cost, cooldown, text )
{
	r = SpawnStruct();
	r.id = id;
	r.gun = gun;
	r.name = name;
	r.cost = cost;
	r.cooldown = int( cooldown * 1000 );
	r.text = text;
	r.offer = "Hold [USE]: " + name + " - " + text + "   COSTS ";
	r.locked = name + " - " + text + "   OPENS AT ROUND ";
	r.hud = "RELIC: " + name;
	return r;
}

vd_rl_connect()
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_rl_player();
	}
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_rl_player();
	}
}

vd_rl_player()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_rl_started ) )
	{
		return;
	}
	self.vd_rl_started = true;
	self.vd_rl_own = [];
	self.vd_rl_next = 0;
	self thread vd_rl_stand_watch();
	self thread vd_rl_keep_watch();
	self thread vd_rl_badge_watch();
}

// "commando_upgraded_zm" -> "commando_zm"
vd_rl_base_name( weapon )
{
	if ( !IsDefined( weapon ) || weapon == "" || weapon == "none" )
	{
		return "none";
	}
	if ( IsDefined( level.vd_rl_base[ weapon ] ) )
	{
		return level.vd_rl_base[ weapon ];
	}
	base = weapon;
	keys = GetArrayKeys( level.zombie_weapons );
	for ( i = 0; i < keys.size; i++ )
	{
		up = level.zombie_weapons[ keys[i] ].upgrade_name;
		if ( IsDefined( up ) && up == weapon )
		{
			base = keys[i];
			break;
		}
	}
	level.vd_rl_base[ weapon ] = base;
	return base;
}

// The relic for this gun if self owns it, else undefined.
vd_rl_of( weapon )
{
	if ( !IsDefined( self.vd_rl_own ) || self.vd_rl_own.size == 0 )
	{
		return undefined;
	}
	base = vd_rl_base_name( weapon );
	if ( !IsDefined( self.vd_rl_own[ base ] ) )
	{
		return undefined;
	}
	return self.vd_rl_own[ base ];
}

vd_rl_grant( r )
{
	self.vd_rl_own[ r.gun ] = r;
	self iPrintLnBold( "^6RELIC: " + r.name + "^7 - " + r.text );
	self playlocalsound( "zmb_cha_ching" );
}

vd_rl_give( r )
{
	if ( !self maps\_zombiemode_weapons::has_weapon_or_upgrade( r.gun ) )
	{
		self maps\_zombiemode_weapons::weapon_give( r.gun );
	}
	self vd_rl_grant( r );
}

// ---------------------------------------------------------------------------
//  Box: called by the box code in vd_thundergun.gsc with its pick
// ---------------------------------------------------------------------------

vd_rl_box_pick( player, pick )
{
	if ( !IsDefined( level.vd_relics ) || !IsDefined( player ) || !IsDefined( player.vd_rl_own ) || pick == "thundergun_zm" )
	{
		return pick;
	}
	player.vd_rl_pending = undefined;
	if ( RandomFloat( 100 ) >= GetDvarFloat( "vd_relic_chance" ) )
	{
		return pick;
	}
	options = [];
	keys = GetArrayKeys( level.vd_relics );
	for ( i = 0; i < keys.size; i++ )
	{
		r = level.vd_relics[ keys[i] ];
		if ( IsDefined( level.zombie_include_weapons[ r.gun ] ) && !player maps\_zombiemode_weapons::has_weapon_or_upgrade( r.gun ) )
		{
			options[ options.size ] = r;
		}
	}
	if ( options.size == 0 )
	{
		return pick;
	}
	r = options[ RandomInt( options.size ) ];
	player.vd_rl_pending = r;
	player thread vd_rl_box_wait( r );
	return r.gun;
}

vd_rl_box_wait( r )
{
	self endon( "disconnect" );
	self notify( "vd_rl_box_wait" );
	self endon( "vd_rl_box_wait" );
	from = GetTime();
	wait 4;	// the box is still spinning
	self iPrintLnBold( "^6RELIC IN THE BOX^7 - take it: " + r.name );
	for ( t = 0; t < 16; t += 0.1 )
	{
		if ( IsDefined( self.last_box_weapon ) && self.last_box_weapon >= from && self HasWeapon( r.gun ) )
		{
			self vd_rl_grant( r );
			break;
		}
		wait 0.1;
	}
	self.vd_rl_pending = undefined;
}

// ---------------------------------------------------------------------------
//  Stands
// ---------------------------------------------------------------------------

vd_rl_place_stands()
{
	if ( GetDvar( "mapname" ) != "zombie_theater" )
	{
		return;
	}
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.1;
	}
	flag_wait( "begin_spawning" );
	wait 1;
	vd_rl_stand( "storm", 420, -200, 30, 270 );
	vd_rl_stand( "widow", -440, 1770, 10, 180 );
	vd_rl_stand( "dragon", 900, 950, 10, 270 );
	vd_rl_stand( "singularity", 1080, 950, 10, 270 );
}

vd_rl_stand( id, x, y, z, back )
{
	r = level.vd_relics[ id ];
	spot = scripts\sp\zom\vd_arena::vd_ar_spot( x, y, z, back );
	gun = Spawn( "script_model", spot.origin + ( 0, 0, 48 ) );
	gun.angles = ( 0, spot.front, 0 );
	gun SetModel( GetWeaponModel( r.gun ) );
	gun useweaponhidetags( r.gun );
	gun thread vd_rl_turn();
	glow = Spawn( "script_model", spot.origin + ( 0, 0, 48 ) );
	glow SetModel( "tag_origin" );
	if ( IsDefined( level._effect["powerup_on"] ) )
	{
		PlayFXOnTag( level._effect["powerup_on"], glow, "tag_origin" );
	}
	st = SpawnStruct();
	st.origin = spot.origin;
	st.relic = r;
	level.vd_rl_stands[ level.vd_rl_stands.size ] = st;
}

vd_rl_turn()
{
	for ( ;; )
	{
		self RotateYaw( 360, 6 );
		wait 6;
	}
}

vd_rl_near_stand()
{
	for ( i = 0; i < level.vd_rl_stands.size; i++ )
	{
		if ( DistanceSquared( self.origin, level.vd_rl_stands[i].origin ) < 80 * 80 )
		{
			return level.vd_rl_stands[i];
		}
	}
	return undefined;
}

vd_rl_stand_watch()
{
	self endon( "disconnect" );
	hud = undefined;
	state = "";
	held = 0;
	for ( ;; )
	{
		wait 0.1;
		want = "";
		st = undefined;
		if ( self scripts\sp\zom\vd_guns::vd_gun_playing() && !is_true( self.vd_menu_open ) )
		{
			st = self vd_rl_near_stand();
		}
		if ( IsDefined( st ) )
		{
			want = "buy " + st.relic.id;
			if ( IsDefined( self.vd_rl_own[ st.relic.gun ] ) )
			{
				want = "own";
			}
			else if ( level.round_number < GetDvarInt( "vd_relic_round" ) )
			{
				want = "lock " + st.relic.id;
			}
		}
		if ( want != state )
		{
			state = want;
			if ( IsDefined( hud ) )
			{
				hud Destroy();
				hud = undefined;
			}
			if ( want != "" )
			{
				hud = self vd_rl_hud( want, st );
			}
		}
		if ( !self scripts\sp\zom\vd_guns::vd_gun_use_held() )
		{
			held = 0;
			continue;
		}
		if ( !IsSubStr( want, "buy" ) )
		{
			held = 6;
			continue;
		}
		held++;
		if ( held != 6 )
		{
			continue;
		}
		if ( !self vd_rl_hands_ready() )
		{
			held = 5;	// try again as soon as a gun is up
			continue;
		}
		if ( self.score < st.relic.cost )
		{
			self playlocalsound( "zmb_no_cha_ching" );
			self iPrintLn( "^1Not enough points^7 for the relic" );
			continue;
		}
		self maps\_zombiemode_score::minus_to_player_score( st.relic.cost );
		self vd_rl_give( st.relic );
	}
}

// Only with a normal gun in hand. Mid-switch the held gun is "none", and the
// stock weapon_give() stops the whole game on that; a perk bottle, mine or
// syringe must not be swapped away either.
vd_rl_hands_ready()
{
	if ( self has_powerup_weapon() )
	{
		return false;	// Death Machine or GUN ROULETTE
	}
	held = self GetCurrentWeapon();
	guns = self GetWeaponsListPrimaries();
	for ( i = 0; i < guns.size; i++ )
	{
		if ( guns[i] == held )
		{
			return true;
		}
	}
	return false;
}

vd_rl_hud( want, st )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.y = 90;
	hud.font = "default";
	hud.fontScale = 1.5;
	hud.color = ( 1, 0.6, 1 );
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	if ( want == "own" )
	{
		hud SetText( "You have this relic" );
	}
	else if ( IsSubStr( want, "lock" ) )
	{
		hud.label = st.relic.locked;
		hud SetValue( GetDvarInt( "vd_relic_round" ) );
	}
	else
	{
		hud.label = st.relic.offer;
		hud SetValue( st.relic.cost );
	}
	return hud;
}

// The relic is gone 3 seconds after the gun is.
vd_rl_keep_watch()
{
	self endon( "disconnect" );
	miss = [];
	for ( ;; )
	{
		wait 1;
		if ( self maps\_laststand::player_is_in_laststand() )
		{
			continue;
		}
		keys = GetArrayKeys( self.vd_rl_own );
		for ( i = 0; i < keys.size; i++ )
		{
			k = keys[i];
			if ( !IsDefined( miss[k] ) || ( self.sessionstate == "playing" && self maps\_zombiemode_weapons::has_weapon_or_upgrade( k ) ) )
			{
				miss[k] = 0;
				continue;
			}
			miss[k]++;
			if ( miss[k] >= 3 && !self vd_rl_in_machine( k ) )
			{
				self.vd_rl_own[k] = undefined;
				miss[k] = undefined;
			}
		}
	}
}

// The gun is being Pack-a-Punched right now.
vd_rl_in_machine( gun )
{
	paps = GetEntArray( "zombie_vending_upgrade", "targetname" );
	for ( i = 0; i < paps.size; i++ )
	{
		if ( IsDefined( paps[i].current_weapon ) && paps[i].current_weapon == gun )
		{
			return true;
		}
	}
	return false;
}

vd_rl_badge_watch()
{
	self endon( "disconnect" );
	badge = undefined;
	shown = "";
	for ( ;; )
	{
		wait 0.25;
		text = "";
		if ( self scripts\sp\zom\vd_guns::vd_gun_playing() )
		{
			r = self vd_rl_of( self scripts\sp\zom\vd_guns::vd_gun_held() );
			if ( IsDefined( r ) )
			{
				text = r.hud;
			}
		}
		if ( text == shown )
		{
			continue;
		}
		shown = text;
		if ( IsDefined( badge ) )
		{
			badge Destroy();
			badge = undefined;
		}
		if ( text != "" )
		{
			badge = self scripts\sp\zom\vd_guns::vd_gun_badge( text );
			badge.y = -128;
			badge.color = ( 1, 0.6, 1 );
		}
	}
}

// ---------------------------------------------------------------------------
//  Powers
// ---------------------------------------------------------------------------

vd_rl_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	wait 1;
	level.vd_rl_prev_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_rl_damage;
}

vd_rl_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_rl_prev_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );
	if ( IsDefined( attacker ) && IsPlayer( attacker ) && !is_true( attacker.vd_blasting ) && meansofdeath != "MOD_MELEE" )
	{
		attacker vd_rl_on_hit( self, weapon, vpoint );
		attacker scripts\sp\zom\vd_papfx::vd_pf_on_hit( self, weapon );
	}
	return damage;
}

vd_rl_on_hit( target, weapon, vpoint )
{
	r = self vd_rl_of( weapon );
	if ( !IsDefined( r ) || GetTime() < self.vd_rl_next || !IsDefined( vpoint ) )
	{
		return;
	}
	self.vd_rl_next = GetTime() + r.cooldown + 50;	// pellets of one shot count once
	at = target.origin;
	switch ( r.id )
	{
		case "storm":
			self thread vd_rl_storm( target, at );
			break;
		case "widow":
			self thread vd_rl_widow( vpoint );
			break;
		case "dragon":
			self thread vd_rl_dragon( vpoint );
			break;
		case "singularity":
			self thread vd_rl_singularity( at );
			break;
	}
}

vd_rl_amount( share )
{
	return int( level.zombie_health * share * GetDvarFloat( "vd_relic_power" ) ) + 1;
}

// Our own damage: no class, gun or relic bonus on top.
vd_rl_hurt( z, amount )
{
	if ( !IsDefined( z ) || !IsAlive( z ) )
	{
		return;
	}
	self.vd_blasting = true;
	z DoDamage( amount, z.origin, self );
	self.vd_blasting = false;
}

vd_rl_fx( name, at )
{
	if ( IsDefined( level._effect[ name ] ) )
	{
		PlayFX( level._effect[ name ], at );
	}
}

// Up to `count` live zombies near `at`, the closest first.
vd_rl_nearest( at, range, count, skip )
{
	zombies = get_array_of_closest( at, GetAiSpeciesArray( "axis", "all" ), undefined, undefined, range );
	out = [];
	for ( i = 0; i < zombies.size && out.size < count; i++ )
	{
		if ( IsAlive( zombies[i] ) && ( !IsDefined( skip ) || zombies[i] != skip ) )
		{
			out[ out.size ] = zombies[i];
		}
	}
	return out;
}

vd_rl_storm( target, at )
{
	self endon( "disconnect" );
	wait 0.05;
	list = vd_rl_nearest( at, 320, 4, target );
	for ( i = 0; i < list.size; i++ )
	{
		if ( !IsDefined( list[i] ) )
		{
			continue;
		}
		vd_rl_fx( "tesla_head_light", list[i].origin + ( 0, 0, 55 ) );
		self vd_rl_hurt( list[i], vd_rl_amount( 0.5 ) );
		wait 0.05;
	}
}

vd_rl_widow( vpoint )
{
	self endon( "disconnect" );
	eye = self GetEye();
	dir = VectorNormalize( vpoint - eye );
	wait 0.05;
	zombies = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsDefined( z ) || !IsAlive( z ) )
		{
			continue;
		}
		mid = z.origin + ( 0, 0, 40 );
		along = VectorDot( mid - eye, dir );
		if ( along < 0 || along > 2500 || Distance( mid, eye + dir * along ) > 45 )
		{
			continue;
		}
		if ( SightTracePassed( eye, mid, false, undefined ) )
		{
			self vd_rl_hurt( z, vd_rl_amount( 1.5 ) );
		}
	}
}

vd_rl_dragon( vpoint )
{
	self endon( "disconnect" );
	eye = self GetEye();
	dir = VectorNormalize( vpoint - eye );
	wait 0.05;
	zombies = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsDefined( z ) || !IsAlive( z ) || Distance( z.origin, eye ) > 380 )
		{
			continue;
		}
		if ( VectorDot( VectorNormalize( z.origin + ( 0, 0, 40 ) - eye ), dir ) < 0.8 )
		{
			continue;
		}
		if ( SightTracePassed( eye, z.origin + ( 0, 0, 40 ), false, undefined ) )
		{
			vd_rl_fx( "character_fire_death_sm", z.origin + ( 0, 0, 30 ) );
			self vd_rl_hurt( z, vd_rl_amount( 0.6 ) );
		}
	}
}

// Same lure as the monkey bomb, then a blast.
vd_rl_singularity( at )
{
	lure = Spawn( "script_model", at );
	lure SetModel( "tag_origin" );
	if ( IsDefined( level._effect["powerup_on"] ) )
	{
		PlayFXOnTag( level._effect["powerup_on"], lure, "tag_origin" );
	}
	lure create_zombie_point_of_interest( 900, 40, 10000 );
	lure thread create_zombie_point_of_interest_attractor_positions( 4, 45 );
	wait 3.5;
	at = lure.origin;
	vd_rl_fx( "def_explosion", at + ( 0, 0, 20 ) );
	PlaySoundAtPosition( "zmb_phdflop_explo", at );
	lure deactivate_zombie_point_of_interest();
	lure Delete();
	if ( IsDefined( self ) )
	{
		self scripts\sp\zom\vd_classes::vd_cls_blast( at, 330, vd_rl_amount( 2 ) );
	}
}

vd_rl_shortcut()
{
	for ( ;; )
	{
		wait 0.5;
		id = GetDvar( "vd_relic_give" );
		if ( id == "" )
		{
			continue;
		}
		SetDvar( "vd_relic_give", "" );
		if ( IsDefined( level.vd_relics[ id ] ) )
		{
			host = get_players()[0];
			if ( host vd_rl_hands_ready() )
			{
				host vd_rl_give( level.vd_relics[ id ] );
			}
		}
	}
}
