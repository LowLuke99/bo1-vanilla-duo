// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_guns.gsc : weapon kits, late-game gun buff, Repack, 3rd gun slot
//
//  Goal: make normal guns worth carrying late, not just the Ray Gun and
//  Thunder Gun.
//
//  GUN KITS (picked in vd_classes.gsc; their bonuses live here)
//      MARKSMAN    semi-auto rifles and snipers +40%, full-auto -15%
//                    Steady +15% | Headhunter headshot kills +30 pts |
//                    Concussion headshot kills blast nearby zombies
//      BREACHER    shotguns +40%, other guns -10%
//                    Buckshot +15% | Shell Saver kills reload shells |
//                    Knockdown kills blast nearby zombies
//      HEAVY       machine guns +35%, -10% damage taken holding one
//                    Suppression +12% | Belt Fed reserve refills |
//                    Stand Firm -6% damage taken holding one
//      OPERATOR    SMGs +30%, faster while holding one
//                    Rapid +10% | Scavenge kills can refill the clip |
//                    Hustle faster holding an SMG
//      DEMOLITION  explosives +40%, your own blasts never hurt you, bullets -10%
//                    Blast +15% | Supply grenades + launcher ammo each round |
//                    Chain Reaction explosive kills can explode again
//      GUNSLINGER  pistols +60%, other guns -10%
//                    Quickdraw +20% | Trick Shot headshot kills hit another
//                    zombie | Last Stand more damage while downed
//
//  LATE-GAME GUN BUFF: from round vd_gun_buff_round every normal gun (not
//  wonder weapons) does vd_gun_buff % more per round, up to vd_gun_buff_max %.
//
//  REPACK: at the Pack-a-Punch machine, hold [USE] with a Pack-a-Punched gun
//  (not a wonder weapon) to pack it again: PaP II, III, IV, V. Each tier adds
//  vd_repack_bonus % damage and refills the gun. Tiers open at round 15, 20,
//  25, 30 and cost 4000, 6000, 8000, 10000. A tier belongs to that gun: drop
//  or swap the gun and the tier is gone.
//
//  3RD GUN SLOT: when your kit reaches level 10 you can carry 3 guns for the
//  rest of the game (the Mule Kick perk flag, without the machine). Going down
//  keeps the 3rd gun: it comes back when you are revived. Bleeding out loses
//  it like every other gun.
//
//  Hooks: one level.overrideActorDamage wrapper (in front of the others,
//  same pattern as vd_classes.gsc). Bosses, the bounty and elites cap or
//  halve damage after this runs, so they stay as tough as before.
//
//  Dvars:
//    vd_guns 1|0            all of this file on / off (read at map start)
//    vd_gun_buff 2          % gun damage per round past vd_gun_buff_round
//    vd_gun_buff_round 15   first round of the late buff
//    vd_gun_buff_max 50     late buff cap in %
//    vd_repack 1|0          Repack on / off
//    vd_repack_cost 4000    PaP II price
//    vd_repack_step 2000    each next tier costs this much more
//    vd_repack_round 15     PaP II opens at this round
//    vd_repack_gap 5        each next tier opens this many rounds later
//    vd_repack_bonus 50     % damage per tier above PaP
//    vd_gun_slot 1|0        3rd gun slot at kit level 10 on / off
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_gun_boot();
}

init()
{
	level thread vd_gun_boot();
}

vd_gun_boot()
{
	// Plutonium may call both main() and init(); run once.
	if ( is_true( level.vd_gun_booted ) )
	{
		return;
	}
	level.vd_gun_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_gun_dvar( "vd_guns", "1" );
	vd_gun_dvar( "vd_gun_buff", "2" );
	vd_gun_dvar( "vd_gun_buff_round", "15" );
	vd_gun_dvar( "vd_gun_buff_max", "50" );
	vd_gun_dvar( "vd_repack", "1" );
	vd_gun_dvar( "vd_repack_cost", "4000" );
	vd_gun_dvar( "vd_repack_step", "2000" );
	vd_gun_dvar( "vd_repack_round", "15" );
	vd_gun_dvar( "vd_repack_gap", "5" );
	vd_gun_dvar( "vd_repack_bonus", "50" );
	vd_gun_dvar( "vd_gun_slot", "1" );

	if ( GetDvarInt( "vd_guns" ) != 1 )
	{
		return;
	}

	level.vd_gun_types = [];
	level.vd_repack_max = 5;
	level.vd_pap_on = false;
	level.vd_pap_triggers = [];

	// Index = tier. Tier 1 is a normal Pack-a-Punch.
	level.vd_repack_names = array( "", "PaP", "PaP II", "PaP III", "PaP IV", "PaP V" );
	level.vd_repack_offer = [];
	for ( t = 1; t < level.vd_repack_max; t++ )
	{
		level.vd_repack_offer[t] = "Hold [USE]: REPACK to " + level.vd_repack_names[ t + 1 ] + "   cost";
	}

	level thread vd_gun_pap_power();
	level thread vd_gun_damage_hook();
	level thread vd_gun_round_watch();
	level thread vd_gun_on_connect();

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_gun_player_init();
	}
}

vd_gun_dvar( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_gun_on_connect()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_gun_player_init();
	}
}

vd_gun_player_init()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_gun_started ) )
	{
		return;
	}
	self.vd_gun_started = true;
	self.vd_pap_tier = [];
	self.vd_pap_miss = [];

	self thread vd_gun_slot_watch();
	self thread vd_gun_beltfed_watch();
	self thread vd_gun_repack_watch();
	self thread vd_gun_badge_watch();
	self thread vd_gun_tier_cleanup();
}

// ---------------------------------------------------------------------------
//  Small helpers. Kit ranks are owned by vd_classes.gsc (self.vd_rank).
// ---------------------------------------------------------------------------

vd_gun_rank( id )
{
	if ( !IsDefined( self.vd_rank ) || !IsDefined( self.vd_rank[ id ] ) )
	{
		return 0;
	}
	return self.vd_rank[ id ];
}

vd_gun_playing()
{
	return self.sessionstate == "playing" && !self maps\_laststand::player_is_in_laststand();
}

vd_gun_explosive_mod( mod )
{
	return mod == "MOD_GRENADE" || mod == "MOD_GRENADE_SPLASH" || mod == "MOD_PROJECTILE" || mod == "MOD_PROJECTILE_SPLASH" || mod == "MOD_EXPLOSIVE";
}

// ---------------------------------------------------------------------------
//  Weapon types: none, melee, wonder, sniper, shotgun, pistol, smg, lmg,
//  explosive, rifle. Cached per weapon name.
// ---------------------------------------------------------------------------

vd_gun_type( weapon )
{
	if ( !IsDefined( weapon ) || weapon == "" || weapon == "none" )
	{
		return "none";
	}
	if ( !IsDefined( level.vd_gun_types[ weapon ] ) )
	{
		level.vd_gun_types[ weapon ] = vd_gun_type_calc( weapon );
	}
	return level.vd_gun_types[ weapon ];
}

vd_gun_type_calc( w )
{
	if ( vd_gun_is_wonder( w ) )
	{
		return "wonder";
	}
	if ( IsSubStr( w, "knife" ) || IsSubStr( w, "bowie" ) || IsSubStr( w, "sickle" ) )
	{
		return "melee";
	}
	snipers = array( "l96a1", "psg1", "dragunov", "wa2000", "ptrs41", "_scoped" );
	for ( i = 0; i < snipers.size; i++ )
	{
		if ( IsSubStr( w, snipers[i] ) )
		{
			return "sniper";
		}
	}
	if ( IsSubStr( w, "china_lake" ) || IsSubStr( w, "m72_law" ) || IsSubStr( w, "_gl_" ) )
	{
		return "explosive";
	}
	switch ( WeaponClass( w ) )
	{
		case "spread":
			return "shotgun";
		case "pistol":
			return "pistol";
		case "smg":
			return "smg";
		case "mg":
			return "lmg";
		case "rocketlauncher":
		case "grenade":
			return "explosive";
	}
	return "rifle";
}

vd_gun_is_wonder( w )
{
	wonders = array( "ray_gun", "thundergun", "tesla", "freezegun", "microwavegun", "shrink_ray", "humangun", "sniper_explosive", "black_hole", "quantum_bomb", "nesting_doll", "cymbal_monkey" );
	for ( i = 0; i < wonders.size; i++ )
	{
		if ( IsSubStr( w, wonders[i] ) )
		{
			return true;
		}
	}
	if ( IsDefined( level.limited_weapons ) )
	{
		keys = GetArrayKeys( level.limited_weapons );
		for ( i = 0; i < keys.size; i++ )
		{
			if ( IsSubStr( w, keys[i] ) )
			{
				return true;
			}
		}
	}
	return false;
}

// Marksman guns: snipers and semi-auto rifles.
vd_gun_semi( type, weapon )
{
	if ( type == "sniper" )
	{
		return true;
	}
	return type == "rifle" && WeaponIsSemiAuto( weapon );
}

// ---------------------------------------------------------------------------
//  Damage dealt
// ---------------------------------------------------------------------------

vd_gun_damage_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	if ( is_true( level.vd_gun_damage_hooked ) )
	{
		return;
	}
	level.vd_gun_damage_hooked = true;
	level.vd_gun_prev_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_gun_actor_damage;
}

vd_gun_actor_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_gun_prev_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );

	if ( !IsDefined( damage ) || damage <= 0 || !IsDefined( attacker ) || !IsPlayer( attacker ) )
	{
		return damage;
	}
	// Knives are the melee kits' job; our own ability blasts are not boosted.
	if ( meansofdeath == "MOD_MELEE" || is_true( attacker.vd_blasting ) )
	{
		return damage;
	}

	type = vd_gun_type( weapon );
	mult = vd_gun_late_mult( type );
	mult *= attacker vd_gun_tier_mult( weapon );
	mult *= attacker vd_gun_kit_mult( type, weapon, meansofdeath );
	if ( mult != 1 )
	{
		damage = int( damage * mult );
		if ( damage < 1 )
		{
			damage = 1;
		}
	}

	if ( damage >= self.health && IsDefined( attacker.vd_class ) )
	{
		attacker thread vd_gun_on_kill( self, self.origin, type, weapon, meansofdeath, sHitLoc );
	}
	return damage;
}

// Normal guns get stronger in the late rounds.
vd_gun_late_mult( type )
{
	if ( type == "wonder" || type == "none" || type == "melee" )
	{
		return 1;
	}
	over = level.round_number - GetDvarInt( "vd_gun_buff_round" );
	if ( over <= 0 )
	{
		return 1;
	}
	pct = over * GetDvarFloat( "vd_gun_buff" );
	cap = GetDvarFloat( "vd_gun_buff_max" );
	if ( pct > cap )
	{
		pct = cap;
	}
	return 1 + pct / 100.0;
}

vd_gun_tier( weapon )
{
	if ( !IsDefined( weapon ) || !IsDefined( self.vd_pap_tier ) || !IsDefined( self.vd_pap_tier[ weapon ] ) )
	{
		return 1;
	}
	return self.vd_pap_tier[ weapon ];
}

vd_gun_tier_mult( weapon )
{
	tier = self vd_gun_tier( weapon );
	if ( tier <= 1 )
	{
		return 1;
	}
	return 1 + GetDvarFloat( "vd_repack_bonus" ) / 100.0 * ( tier - 1 );
}

// self = attacking player
vd_gun_kit_mult( type, weapon, mod )
{
	if ( !IsDefined( self.vd_class ) || type == "none" || type == "melee" )
	{
		return 1;
	}
	explosive = vd_gun_explosive_mod( mod );

	switch ( self.vd_class )
	{
		case "marksman":
			if ( vd_gun_semi( type, weapon ) )
			{
				return 1.40 + 0.15 * self vd_gun_rank( "steady" ) + 0.08 * self vd_gun_rank( "deadly" );
			}
			if ( type == "rifle" || type == "smg" || type == "lmg" )
			{
				return 0.85;
			}
			return 1;

		case "breacher":
			if ( type == "shotgun" )
			{
				return 1.40 + 0.15 * self vd_gun_rank( "buckshot" ) + 0.08 * self vd_gun_rank( "pointblank" );
			}
			return 0.90;

		case "heavy":
			if ( type == "lmg" )
			{
				return 1.35 + 0.12 * self vd_gun_rank( "suppression" ) + 0.06 * self vd_gun_rank( "hailstorm" );
			}
			return 1;

		case "operator":
			if ( type == "smg" )
			{
				return 1.30 + 0.10 * self vd_gun_rank( "rapid" ) + 0.06 * self vd_gun_rank( "tempo" );
			}
			return 1;

		case "demolition":
			if ( explosive && type != "wonder" )
			{
				return 1.40 + 0.15 * self vd_gun_rank( "blast" ) + 0.08 * self vd_gun_rank( "shockwave" );
			}
			if ( mod == "MOD_PISTOL_BULLET" || mod == "MOD_RIFLE_BULLET" )
			{
				return 0.90;
			}
			return 1;

		case "gunslinger":
			mult = 0.90;
			if ( type == "pistol" )
			{
				mult = 1.60 + 0.20 * self vd_gun_rank( "quickdraw" ) + 0.10 * self vd_gun_rank( "highnoon" );
			}
			if ( self maps\_laststand::player_is_in_laststand() )
			{
				mult *= 1 + 0.40 * self vd_gun_rank( "laststand" );
			}
			return mult;
	}
	return 1;
}

// ---------------------------------------------------------------------------
//  Kill abilities. Runs a frame later and only if the zombie really died
//  (elites and bosses cut damage after this hook).
// ---------------------------------------------------------------------------

vd_gun_on_kill( victim, origin, type, weapon, mod, hitloc )
{
	self endon( "disconnect" );
	head = IsDefined( hitloc ) && ( hitloc == "head" || hitloc == "helmet" );
	wait 0.05;
	if ( IsDefined( victim ) && IsAlive( victim ) )
	{
		return;
	}

	switch ( self.vd_class )
	{
		case "marksman":
			if ( head && vd_gun_semi( type, weapon ) )
			{
				rank = self vd_gun_rank( "headhunter" );
				if ( rank > 0 )
				{
					self maps\_zombiemode_score::add_to_player_score( 30 * rank );
				}
				rank = self vd_gun_rank( "concussion" );
				if ( rank > 0 )
				{
					self vd_gun_blast( origin, 140, 0.25 * rank );
				}
			}
			break;

		case "breacher":
			if ( type == "shotgun" )
			{
				rank = self vd_gun_rank( "shellsaver" );
				if ( rank > 0 )
				{
					self vd_gun_add_clip( weapon, rank );
				}
				rank = self vd_gun_rank( "knockdown" );
				if ( rank > 0 )
				{
					self vd_gun_blast( origin, 110, 0.20 * rank );
				}
			}
			break;

		case "operator":
			rank = self vd_gun_rank( "scavenge" );
			if ( type == "smg" && rank > 0 && RandomInt( 100 ) < 8 * rank )
			{
				self vd_gun_add_clip( weapon, 999 );
			}
			break;

		case "demolition":
			rank = self vd_gun_rank( "chain" );
			if ( vd_gun_explosive_mod( mod ) && type != "wonder" && rank > 0 && RandomInt( 100 ) < 10 * rank )
			{
				self vd_gun_blast( origin, 140, 0.30 );
			}
			break;

		case "gunslinger":
			rank = self vd_gun_rank( "trickshot" );
			if ( type == "pistol" && head && rank > 0 )
			{
				self vd_gun_trickshot( origin, 0.30 * rank );
			}
			break;
	}
}

// Blast around a dead zombie for frac of this round's zombie health.
// vd_blasting stops the blast hurting players, being boosted, or chaining.
vd_gun_blast( origin, radius, frac )
{
	damage = int( level.zombie_health * frac );
	if ( damage < 50 )
	{
		damage = 50;
	}
	if ( IsDefined( level._effect ) && IsDefined( level._effect["def_explosion"] ) )
	{
		PlayFX( level._effect["def_explosion"], origin );
	}
	self.vd_blasting = true;
	RadiusDamage( origin + ( 0, 0, 30 ), radius, damage, int( damage * 0.5 ), self, "MOD_GRENADE_SPLASH" );
	self.vd_blasting = false;
}

// Gunslinger: the bullet carries on to the nearest zombie within 600 units.
vd_gun_trickshot( origin, frac )
{
	zombies = GetAiSpeciesArray( "axis", "all" );
	best = undefined;
	best_d = 600 * 600;
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( !IsDefined( z ) || !IsAlive( z ) )
		{
			continue;
		}
		d = DistanceSquared( z.origin, origin );
		if ( d > 16 && d < best_d )
		{
			best = z;
			best_d = d;
		}
	}
	if ( !IsDefined( best ) )
	{
		return;
	}
	damage = int( level.zombie_health * frac );
	if ( damage < 50 )
	{
		damage = 50;
	}
	self.vd_blasting = true;
	best DoDamage( damage, best.origin + ( 0, 0, 40 ), self );
	self.vd_blasting = false;
}

vd_gun_add_clip( weapon, amount )
{
	if ( !IsDefined( weapon ) || !self HasWeapon( weapon ) )
	{
		return;
	}
	size = WeaponClipSize( weapon );
	clip = self GetWeaponAmmoClip( weapon ) + amount;
	if ( clip > size )
	{
		clip = size;
	}
	self SetWeaponAmmoClip( weapon, clip );
}

// Adds frac of a weapon's max reserve.
vd_gun_refill( weapon, frac )
{
	if ( !IsDefined( weapon ) || weapon == "none" || !self HasWeapon( weapon ) )
	{
		return;
	}
	max = WeaponMaxAmmo( weapon );
	if ( max <= 0 )
	{
		return;
	}
	stock = self GetWeaponAmmoStock( weapon );
	if ( stock >= max )
	{
		return;
	}
	add = int( max * frac );
	if ( add < 1 )
	{
		add = 1;
	}
	stock += add;
	if ( stock > max )
	{
		stock = max;
	}
	self SetWeaponAmmoStock( weapon, stock );
}

// Heavy: Belt Fed tops up the held machine gun every 10 seconds.
vd_gun_beltfed_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 10;
		rank = self vd_gun_rank( "beltfed" );
		if ( rank <= 0 || !IsDefined( self.vd_class ) || self.vd_class != "heavy" || !self vd_gun_playing() )
		{
			continue;
		}
		weapon = self GetCurrentWeapon();
		if ( vd_gun_type( weapon ) == "lmg" )
		{
			self vd_gun_refill( weapon, 0.05 * rank );
		}
	}
}

// Demolition: Supply refills grenades and adds launcher reserve each round.
vd_gun_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			rank = p vd_gun_rank( "supply" );
			if ( rank <= 0 || !IsDefined( p.vd_class ) || p.vd_class != "demolition" || p.sessionstate != "playing" )
			{
				continue;
			}
			lethal = p get_player_lethal_grenade();
			if ( IsDefined( lethal ) && p HasWeapon( lethal ) )
			{
				p GiveMaxAmmo( lethal );
			}
			guns = p GetWeaponsListPrimaries();
			for ( j = 0; j < guns.size; j++ )
			{
				if ( vd_gun_type( guns[j] ) == "explosive" )
				{
					p vd_gun_refill( guns[j], 0.10 * rank );
				}
			}
		}
	}
}

// ---------------------------------------------------------------------------
//  3rd gun slot at kit level 10
// ---------------------------------------------------------------------------

vd_gun_slot_earned()
{
	return IsDefined( self.vd_level ) && self.vd_level >= 10;
}

// Stock code allows 3 guns while the player has this perk flag, and takes
// the 3rd gun away when the player goes down. Keep the flag set and give
// that gun back after a revive.
vd_gun_slot_watch()
{
	self endon( "disconnect" );
	saved = [];
	was_down = false;
	announced = false;
	for ( ;; )
	{
		wait 0.5;
		if ( GetDvarInt( "vd_gun_slot" ) != 1 || !self vd_gun_slot_earned() )
		{
			continue;
		}
		if ( !announced )
		{
			announced = true;
			self iPrintLnBold( "^23RD GUN SLOT UNLOCKED^7 - you can carry 3 guns now" );
		}
		if ( self.sessionstate != "playing" )
		{
			// Bled out: the guns are gone for good.
			saved = [];
			was_down = false;
			continue;
		}
		if ( self maps\_laststand::player_is_in_laststand() )
		{
			was_down = true;
			continue;
		}
		if ( !self HasPerk( "specialty_additionalprimaryweapon" ) )
		{
			self SetPerk( "specialty_additionalprimaryweapon" );
		}
		if ( was_down )
		{
			was_down = false;
			wait 1;
			self vd_gun_slot_restore( saved );
		}
		saved = self vd_gun_slot_snapshot();
	}
}

vd_gun_slot_snapshot()
{
	list = [];
	guns = self GetWeaponsListPrimaries();
	for ( i = 0; i < guns.size; i++ )
	{
		s = SpawnStruct();
		s.weapon = guns[i];
		s.clip = self GetWeaponAmmoClip( guns[i] );
		s.stock = self GetWeaponAmmoStock( guns[i] );
		list[ list.size ] = s;
	}
	return list;
}

vd_gun_slot_restore( saved )
{
	if ( !self vd_gun_playing() )
	{
		return;
	}
	have = self GetWeaponsListPrimaries();
	for ( i = 0; i < saved.size && have.size < 3; i++ )
	{
		weapon = saved[i].weapon;
		if ( self HasWeapon( weapon ) )
		{
			continue;
		}
		self GiveWeapon( weapon, 0, self maps\_zombiemode_weapons::get_pack_a_punch_weapon_options( weapon ) );
		self SetWeaponAmmoClip( weapon, saved[i].clip );
		self SetWeaponAmmoStock( weapon, saved[i].stock );
		have = self GetWeaponsListPrimaries();
	}
}

// ---------------------------------------------------------------------------
//  Repack at the Pack-a-Punch machine
// ---------------------------------------------------------------------------

vd_gun_pap_power()
{
	level.vd_pap_triggers = GetEntArray( "zombie_vending_upgrade", "targetname" );
	if ( level.vd_pap_triggers.size == 0 )
	{
		return;
	}
	level waittill( "Pack_A_Punch_on" );
	level.vd_pap_on = true;
}

vd_gun_near_pap()
{
	for ( i = 0; i < level.vd_pap_triggers.size; i++ )
	{
		t = level.vd_pap_triggers[i];
		if ( IsDefined( t ) && DistanceSquared( self.origin, t.origin ) < 100 * 100 )
		{
			return true;
		}
	}
	return false;
}

// What the machine offers for the gun in your hands, or undefined.
vd_gun_repack_offer()
{
	if ( GetDvarInt( "vd_repack" ) != 1 || !level.vd_pap_on || !self vd_gun_playing() || !self vd_gun_near_pap() )
	{
		return undefined;
	}
	weapon = self GetCurrentWeapon();
	if ( !IsDefined( weapon ) || weapon == "none" || vd_gun_type( weapon ) == "wonder" )
	{
		return undefined;
	}
	if ( !maps\_zombiemode_weapons::is_weapon_upgraded( weapon ) )
	{
		return undefined;
	}
	o = SpawnStruct();
	o.weapon = weapon;
	o.tier = self vd_gun_tier( weapon );
	o.cost = GetDvarInt( "vd_repack_cost" ) + GetDvarInt( "vd_repack_step" ) * ( o.tier - 1 );
	o.round = GetDvarInt( "vd_repack_round" ) + GetDvarInt( "vd_repack_gap" ) * ( o.tier - 1 );
	return o;
}

vd_gun_repack_watch()
{
	self endon( "disconnect" );
	huds = undefined;
	held = 0;
	state = "";
	for ( ;; )
	{
		wait 0.1;
		o = self vd_gun_repack_offer();
		if ( !IsDefined( o ) )
		{
			if ( IsDefined( huds ) )
			{
				vd_gun_hud_destroy( huds );
				huds = undefined;
				state = "";
			}
			held = 0;
			continue;
		}
		if ( !IsDefined( huds ) )
		{
			huds = self vd_gun_repack_hud();
		}

		// Only fixed strings go through SetText; numbers use SetValue.
		if ( o.tier >= level.vd_repack_max )
		{
			want = "max";
		}
		else if ( level.round_number < o.round )
		{
			want = "locked" + o.tier;
		}
		else
		{
			want = "offer" + o.tier;
		}
		if ( want != state )
		{
			state = want;
			if ( want == "max" )
			{
				huds["label"] SetText( "PaP V - fully repacked" );
				huds["num"].alpha = 0;
			}
			else if ( level.round_number < o.round )
			{
				huds["label"] SetText( "REPACK opens at round" );
				huds["num"].alpha = 1;
			}
			else
			{
				huds["label"] SetText( level.vd_repack_offer[ o.tier ] );
				huds["num"].alpha = 1;
			}
		}
		if ( want == "max" )
		{
			continue;
		}
		if ( level.round_number < o.round )
		{
			huds["num"] SetValue( o.round );
			held = 0;
			continue;
		}
		huds["num"] SetValue( o.cost );

		if ( !self UseButtonPressed() )
		{
			held = 0;
			continue;
		}
		held++;
		if ( held < 6 )
		{
			continue;
		}
		held = -1000;	// one buy per press
		if ( self.score < o.cost )
		{
			self playlocalsound( "zmb_no_cha_ching" );
			self iPrintLn( "^1Not enough points^7 for the Repack" );
			continue;
		}
		self vd_gun_repack_buy( o );
		state = "";
	}
}

vd_gun_repack_buy( o )
{
	self maps\_zombiemode_score::minus_to_player_score( o.cost );
	self.vd_pap_tier[ o.weapon ] = o.tier + 1;
	self.vd_pap_miss[ o.weapon ] = 0;
	self GiveMaxAmmo( o.weapon );
	self playlocalsound( "zmb_cha_ching" );
	pct = int( GetDvarFloat( "vd_repack_bonus" ) * o.tier );
	self iPrintLnBold( "^5REPACKED^7 to " + level.vd_repack_names[ o.tier + 1 ] + "  (+" + pct + "% damage)" );
}

// A tier belongs to the gun. Drop it for 3 seconds (not just while downed,
// the 3rd gun slot gives it back) and the tier is gone.
vd_gun_tier_cleanup()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 1;
		if ( self maps\_laststand::player_is_in_laststand() )
		{
			continue;
		}
		keys = GetArrayKeys( self.vd_pap_tier );
		for ( i = 0; i < keys.size; i++ )
		{
			k = keys[i];
			if ( self.sessionstate == "playing" && self HasWeapon( k ) )
			{
				self.vd_pap_miss[k] = 0;
				continue;
			}
			if ( !IsDefined( self.vd_pap_miss[k] ) )
			{
				self.vd_pap_miss[k] = 0;
			}
			self.vd_pap_miss[k]++;
			if ( self.vd_pap_miss[k] >= 3 )
			{
				self.vd_pap_tier[k] = undefined;
				self.vd_pap_miss[k] = undefined;
			}
		}
	}
}

// Small "PaP III" badge above the ammo counter while holding a repacked gun.
vd_gun_badge_watch()
{
	self endon( "disconnect" );
	badge = NewClientHudElem( self );
	badge.alignX = "right";
	badge.alignY = "bottom";
	badge.horzAlign = "right";
	badge.vertAlign = "bottom";
	badge.x = -12;
	badge.y = -110;
	badge.font = "default";
	badge.fontScale = 1.5;
	badge.color = ( 0.5, 0.8, 1 );
	badge.alpha = 0;
	badge.foreground = true;
	badge.hidewheninmenu = true;
	badge.sort = 5;
	shown = 0;
	for ( ;; )
	{
		wait 0.25;
		tier = 0;
		if ( self vd_gun_playing() )
		{
			tier = self vd_gun_tier( self GetCurrentWeapon() );
			if ( tier < 2 )
			{
				tier = 0;
			}
		}
		if ( tier == shown )
		{
			continue;
		}
		shown = tier;
		if ( tier == 0 )
		{
			badge.alpha = 0;
		}
		else
		{
			badge SetText( level.vd_repack_names[ tier ] );
			badge.alpha = 1;
		}
	}
}

vd_gun_repack_hud()
{
	huds = [];
	huds["label"] = self vd_gun_hud_text( -4, "right", ( 0.5, 0.8, 1 ) );
	huds["num"] = self vd_gun_hud_text( 4, "left", ( 1, 0.8, 0.2 ) );
	return huds;
}

vd_gun_hud_text( x, align, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = align;
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = x;
	hud.y = 90;
	hud.font = "default";
	hud.fontScale = 1.5;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_gun_hud_destroy( huds )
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
