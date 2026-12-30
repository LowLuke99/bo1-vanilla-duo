// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_buddy.gsc : GUN BUDDY - a floating gun that fights for you
//
//  Bought in the round-break shop (vd_classes.gsc), 4 levels:
//    1 MP5K      2 Commando      3 RPK      4 HK21 + a rocket every 6 seconds
//  It floats at your shoulder, turns to the closest zombie it can see and
//  shoots. It keeps shooting while you are down. If you bleed out it loses
//  one level.
//  Its damage is a share of zombie health, so it stays useful in late rounds,
//  and it ignores class, gun and relic bonuses. Bosses and elites keep their
//  own armor, so it only scratches them.
//
//  The GUN SWARM drop (vd_wild.gsc) borrows the same floating guns.
//
//  Dvars:
//    vd_buddy 1|0          on / off (read at map start)
//    vd_buddy_power 1      damage of all buddies
//  Test shortcut: vd_buddy_give 1-4 (host console)
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_bd_boot();
}

init()
{
	level thread vd_bd_boot();
}

vd_bd_boot()
{
	if ( is_true( level.vd_bd_booted ) )
	{
		return;
	}
	level.vd_bd_booted = true;
	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}
	vd_bd_dvar( "vd_buddy", "1" );
	vd_bd_dvar( "vd_buddy_power", "1" );
	SetDvar( "vd_buddy_give", "" );

	list = [];
	list[1] = vd_bd_level( "mp5k_zm", 0.15, 0.9, 0 );
	list[2] = vd_bd_level( "commando_zm", 0.2, 0.75, 0 );
	list[3] = vd_bd_level( "rpk_zm", 0.25, 0.65, 0 );
	list[4] = vd_bd_level( "hk21_zm", 0.3, 0.6, 6 );
	level.vd_bd_levels = list;
	level thread vd_bd_hook();

	if ( GetDvarInt( "vd_buddy" ) != 1 )
	{
		return;
	}
	level.vd_bd_ready = true;
	level thread vd_bd_connect();
	level thread vd_bd_shortcut();
}

vd_bd_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_bd_level( gun, share, gap, rocket )
{
	b = SpawnStruct();
	b.gun = gun;
	b.share = share;	// of a normal zombie's health per shot
	b.gap = int( gap * 1000 );
	b.rocket = rocket * 1000;
	return b;
}

vd_bd_connect()
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_bd_owner();
	}
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_bd_owner();
	}
}

// Keeps one buddy of the right level next to its owner.
vd_bd_owner()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_bd_started ) )
	{
		return;
	}
	self.vd_bd_started = true;
	self.vd_bd_rank = 0;
	was_playing = false;
	for ( ;; )
	{
		wait 0.5;
		playing = self.sessionstate == "playing";
		if ( was_playing && !playing && self.vd_bd_rank > 0 )
		{
			self.vd_bd_rank--;	// bled out
			if ( self.vd_bd_rank == 0 && self scripts\sp\zom\vd_classes::vd_cls_is( "engineer" ) )
			{
				self.vd_bd_rank = 1;
			}
		}
		was_playing = playing;
		if ( playing && self.vd_bd_rank > 0 && !IsDefined( self.vd_bd_gun ) )
		{
			self thread vd_bd_fly( self.vd_bd_rank, 38, 0, "main" );
		}
		if ( playing && self.vd_bd_rank > 0 && !IsDefined( self.vd_bd_gun2 ) && self scripts\sp\zom\vd_classes::vd_cls_is( "engineer" ) && self scripts\sp\zom\vd_classes::vd_cls_has_cap() )
		{
			self thread vd_bd_fly( self.vd_bd_rank, -50, 0, "twin" );
		}
	}
}

vd_bd_max()
{
	return 4;
}

vd_bd_upgrade()
{
	if ( !IsDefined( self.vd_bd_rank ) || self.vd_bd_rank >= vd_bd_max() )
	{
		return;
	}
	self.vd_bd_rank++;
	if ( self.vd_bd_rank == 1 )
	{
		self iPrintLnBold( "^5GUN BUDDY^7 - it floats next to you and shoots zombies" );
	}
	else if ( self.vd_bd_rank == 4 )
	{
		self iPrintLnBold( "^5GUN BUDDY LEVEL 4^7 - now with rockets" );
	}
	else
	{
		self iPrintLnBold( "^5GUN BUDDY LEVEL " + self.vd_bd_rank + "^7 - bigger gun" );
	}
}

// ---------------------------------------------------------------------------
//  The floating gun. side = degrees left of the view, seconds 0 = forever.
//  how: "main" and "twin" float at a shoulder, "orbit" circles its owner,
//  "sentry" stays where it was put.
// ---------------------------------------------------------------------------

vd_bd_fly( rank, side, seconds, how )
{
	b = level.vd_bd_levels[ rank ];
	gun = Spawn( "script_model", self.origin + ( 0, 0, 70 ) );
	gun SetModel( GetWeaponModel( b.gun ) );
	gun useweaponhidetags( b.gun );
	gun NotSolid();
	if ( how == "main" )
	{
		self.vd_bd_gun = gun;
	}
	else if ( how == "twin" )
	{
		self.vd_bd_gun2 = gun;
	}
	gun thread vd_bd_owner_left( self );
	self vd_bd_loop( gun, b, rank, side, seconds, how );
	if ( IsDefined( gun ) )
	{
		PlayFX( level._effect["powerup_grabbed_solo"], gun.origin );
		gun Delete();
	}
	if ( how == "main" )
	{
		self.vd_bd_gun = undefined;
	}
	else if ( how == "twin" )
	{
		self.vd_bd_gun2 = undefined;
	}
}

// Engineer: a gun on this spot, shooting twice as fast as a buddy.
vd_bd_sentry( seconds )
{
	rank = 2;
	if ( IsDefined( self.vd_bd_rank ) && self.vd_bd_rank > rank )
	{
		rank = self.vd_bd_rank;
	}
	self vd_bd_fly( rank, 0, seconds, "sentry" );
}

vd_bd_owner_left( owner )
{
	self endon( "death" );
	owner waittill( "disconnect" );
	self Delete();
}

vd_bd_loop( gun, b, rank, side, seconds, how )
{
	self endon( "disconnect" );
	born = GetTime();
	next_shot = born + 500;
	next_rocket = born + 3000;
	target = undefined;
	next_look = 0;
	bob = RandomInt( 360 );
	home = self.origin + ( 0, 0, 52 );
	gap = b.gap;
	if ( how == "sentry" )
	{
		gap = int( gap / 2 );
		gun.origin = home;
	}
	for ( ;; )
	{
		now = GetTime();
		if ( self.sessionstate != "playing" )
		{
			return;
		}
		if ( seconds > 0 && now > born + seconds * 1000 )
		{
			return;
		}
		if ( seconds == 0 && self.vd_bd_rank != rank )
		{
			return;	// upgraded: vd_bd_owner brings the new gun
		}

		bob += 14;
		if ( how == "orbit" )
		{
			side += 11;
		}
		if ( how == "sentry" )
		{
			gun MoveTo( home + ( 0, 0, sin( bob ) * 2 ), 0.15 );
		}
		else
		{
			self vd_bd_move( gun, side, how == "orbit", sin( bob ) * 3 );
		}

		if ( now >= next_look || !IsDefined( target ) || !IsAlive( target ) )
		{
			target = vd_bd_target( gun.origin );
			next_look = now + 300;
		}
		if ( IsDefined( target ) )
		{
			gun RotateTo( VectorToAngles( vd_bd_chest( target ) - gun.origin ), 0.1 );
			if ( now >= next_shot )
			{
				next_shot = now + gap;
				self vd_bd_shoot( gun, b, target );
			}
			if ( b.rocket > 0 && now >= next_rocket )
			{
				next_rocket = now + b.rocket;
				self thread vd_bd_rocket( gun.origin, target );
			}
		}
		else
		{
			gun RotateTo( ( 0, self.angles[1], 0 ), 0.2 );
		}
		wait 0.1;
	}
}

vd_bd_move( gun, side, circling, up )
{
	reach = 46;
	if ( circling )
	{
		reach = 62;
	}
	dir = AnglesToForward( ( 0, self.angles[1] + side, 0 ) );
	want = self.origin + dir * reach + ( 0, 0, 68 + up );
	if ( self GetStance() == "crouch" )
	{
		want = want - ( 0, 0, 14 );
	}
	if ( DistanceSquared( gun.origin, want ) > 300 * 300 )
	{
		gun.origin = want;	// teleported
		return;
	}
	gun MoveTo( want, 0.15 );
}

vd_bd_chest( z )
{
	return z.origin + ( 0, 0, 42 );
}

// The closest live zombie in sight that is inside the map.
vd_bd_target( from )
{
	list = get_array_of_closest( from, GetAiSpeciesArray( "axis", "all" ), undefined, 6, 750 );
	for ( i = 0; i < list.size; i++ )
	{
		z = list[i];
		if ( !IsAlive( z ) || ( !is_true( z.completed_emerging_into_playable_area ) && !is_true( z.isdog ) ) )
		{
			continue;
		}
		if ( SightTracePassed( from, vd_bd_chest( z ), false, undefined ) )
		{
			return z;
		}
	}
	return undefined;
}

vd_bd_shoot( gun, b, target )
{
	from = gun GetTagOrigin( "tag_flash" );
	if ( !IsDefined( from ) )
	{
		from = gun.origin;
	}
	// The damage callback runs inside MagicBullet, so these flags are only up
	// for this one bullet.
	self.vd_blasting = true;
	self.vd_bd_amount = int( level.zombie_health * b.share * GetDvarFloat( "vd_buddy_power" ) * self scripts\sp\zom\vd_classes2::vd_c2_buddy_power() ) + 1;
	target thread vd_bd_no_points();
	MagicBullet( b.gun, from, vd_bd_chest( target ), self );
	self.vd_bd_amount = undefined;
	self.vd_blasting = false;
}

// A buddy hit pays nothing, a buddy kill pays as normal.
vd_bd_no_points()
{
	self.no_damage_points = true;
	wait 0.05;
	if ( IsDefined( self ) )
	{
		self.no_damage_points = undefined;
	}
}

vd_bd_rocket( from, target )
{
	self endon( "disconnect" );
	at = target.origin;
	r = Spawn( "script_model", from );
	r SetModel( "tag_origin" );
	if ( IsDefined( level._effect["character_fire_death_sm"] ) )
	{
		PlayFXOnTag( level._effect["character_fire_death_sm"], r, "tag_origin" );
	}
	time = Distance( from, at ) / 900;
	if ( time < 0.1 )
	{
		time = 0.1;
	}
	r MoveTo( at + ( 0, 0, 20 ), time );
	wait time;
	at = r.origin;
	r Delete();
	scripts\sp\zom\vd_relics::vd_rl_fx( "def_explosion", at );
	PlaySoundAtPosition( "zmb_phdflop_explo", at );
	self scripts\sp\zom\vd_classes::vd_cls_blast( at, 150, level.zombie_health * 0.6 * GetDvarFloat( "vd_buddy_power" ) );
}

// ---------------------------------------------------------------------------
//  Damage: a buddy bullet does its own amount, whatever the gun.
// ---------------------------------------------------------------------------

vd_bd_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	wait 1.5;
	level.vd_bd_prev_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_bd_damage;
}

vd_bd_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	if ( IsDefined( attacker ) && IsPlayer( attacker ) && IsDefined( attacker.vd_bd_amount ) )
	{
		damage = attacker.vd_bd_amount;
		if ( damage >= self.health )
		{
			attacker scripts\sp\zom\vd_classes2::vd_c2_buddy_kill();
		}
	}
	return self [[ level.vd_bd_prev_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );
}

vd_bd_shortcut()
{
	for ( ;; )
	{
		wait 0.5;
		want = GetDvarInt( "vd_buddy_give" );
		if ( want < 1 || want > vd_bd_max() )
		{
			continue;
		}
		SetDvar( "vd_buddy_give", "" );
		get_players()[0].vd_bd_rank = want;
	}
}
