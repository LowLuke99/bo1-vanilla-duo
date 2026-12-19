// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 8 playstyle classes + the round-break upgrade shop
//
//  v1.1 rebuild. Every class pushes one way of playing: a strength, a
//  drawback, 3 upgrade tracks (3 tiers each) and a late CAPSTONE. Upgrades
//  are bought with normal points in the UPGRADE SHOP, which opens by itself
//  at every round break. What you own is listed top right all game.
//
//      VANGUARD    tank: 175 HP, less damage with zombies close, slow,
//                  guns weak at long range
//      MARKSMAN    headshots 1.5x and +20 points, body shots 0.75x
//      BERSERKER   knife scales with the round, kills heal; guns 0.8x
//      GUNNER      automatic guns 1.3x + ammo trickle; pistols, shotguns,
//                  snipers 0.75x
//      DEMOLITION  explosives 1.5x, no self damage, grenades; bullets 0.8x
//      MEDIC       Quick Revive + heal aura, self revive; guns 0.85x
//      BANKER      +1000, 1.2x points; going down costs points; guns 0.9x
//      SKIRMISHER  1.15x speed, dodge; 90 HP, takes 1.15x damage
//
//  Controls (single buttons only, nothing held together):
//      class picker (first spawn):  [FIRE] next  [AIM] back  [USE] pick
//      shop (every round break):    [FIRE] next  [AIM] back  [USE] buy
//                                   [MELEE] close
//  Weapons are put away while a menu is open, so nothing fires by accident,
//  and zombies ignore you.
//
//  HUD TEXT: BO1 Zombies only draws HUD text that was precached as a
//  localized string (&"..."). Plain "..." strings in SetText draw nothing,
//  which is why the old menus were an empty black box. Every HUD string in
//  this file is a &"..." literal precached in main(). Numbers use SetValue
//  with a precached .label in front.
//
//  Dvars:
//    vd_classes 1|0       on / off (read at map start)
//    vd_class_time 45     picker seconds
//    vd_shop_time 20      shop seconds
//    vd_up_cost 1         upgrade price scale (2 = twice the price)
//    vd_kit_zhp 1.5       % zombie health per average upgrade level
//    vd_text_feed 1|0     also print menu text in the kill feed
//  Host console:
//    vd_kit_status 1      print every player's class and upgrades
//    vd_kit_pts 5000      give every player points (testing)
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_cls_precache();
	level thread vd_cls_boot();
}

init()
{
	vd_cls_precache();
	level thread vd_cls_boot();
}

// ---------------------------------------------------------------------------
//  Strings. Must run before the first wait of the level.
// ---------------------------------------------------------------------------

vd_cls_precache()
{
	if ( is_true( level.vd_cls_precached ) )
	{
		return;
	}
	level.vd_cls_precached = true;

	level.vd_ui = vd_cls_ui_strings();
	level.vd_classes = vd_cls_build();
	level.vd_general = vd_cls_general_build();

	keys = GetArrayKeys( level.vd_ui );
	for ( i = 0; i < keys.size; i++ )
	{
		PrecacheString( level.vd_ui[ keys[i] ] );
	}
	for ( i = 0; i < level.vd_classes.size; i++ )
	{
		c = level.vd_classes[i];
		PrecacheString( c.name );
		PrecacheString( c.good );
		PrecacheString( c.bad );
		for ( j = 0; j < c.tracks.size; j++ )
		{
			PrecacheString( c.tracks[j].text );
		}
		PrecacheString( c.cap.text );
	}
	for ( i = 0; i < level.vd_general.size; i++ )
	{
		PrecacheString( level.vd_general[i].text );
	}
}

vd_cls_ui_strings()
{
	ui = [];
	ui["pick_title"] = &"PICK YOUR CLASS";
	ui["pick_num"] = &"CLASS ";
	ui["pick_ups"] = &"UPGRADES - buy them in the shop at every round break:";
	ui["pick_help"] = &"[FIRE] next     [AIM] back     [USE] pick this class";
	ui["pick_time"] = &"zombies ignore you - seconds left: ";
	ui["shop_title"] = &"UPGRADE SHOP  -  round break";
	ui["shop_num"] = &"ITEM ";
	ui["shop_tier"] = &"YOU OWN TIER ";
	ui["shop_cost"] = &"COST ";
	ui["shop_lock"] = &"UNLOCKS AT ROUND ";
	ui["shop_help"] = &"[FIRE] next   [AIM] back   [USE] buy   [MELEE] close";
	ui["shop_time"] = &"closes in ";
	ui["st_max"] = &"MAXED OUT";
	ui["st_owned"] = &"OWNED";
	ui["st_poor"] = &"NOT ENOUGH POINTS";
	ui["st_bought"] = &"BOUGHT!";
	ui["st_locked"] = &"LOCKED";
	ui["st_wonder"] = &"Not for wonder weapons";
	ui["st_noperk"] = &"No perks left on this map";
	ui["hud_tier"] = &"TIER ";
	ui["hud_cap"] = &"+ CAPSTONE ACTIVE";
	ui["hud_shop"] = &"shop opens at every round break";
	return ui;
}

// ---------------------------------------------------------------------------
//  Class data
// ---------------------------------------------------------------------------

vd_cls_new( list, id, name, plain, good, bad )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.plain = plain;
	c.good = good;
	c.bad = bad;
	c.tracks = [];
	list[ list.size ] = c;
	return list;
}

vd_cls_track( c, id, plain, text )
{
	t = SpawnStruct();
	t.id = id;
	t.plain = plain;
	t.text = text;
	c.tracks[ c.tracks.size ] = t;
}

vd_cls_set_cap( c, id, plain, text )
{
	t = SpawnStruct();
	t.id = id;
	t.plain = plain;
	t.text = text;
	c.cap = t;
}

vd_cls_build()
{
	list = [];

	list = vd_cls_new( list, "vanguard", &"VANGUARD", "VANGUARD - tank, fight up close",
		&"+ 175 HP, and every zombie near you cuts the damage you take",
		&"- slow (0.9x speed) and guns do 0.75x past 25 metres" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "plating", "PLATING", &"PLATING: +25 max HP per tier" );
	vd_cls_track( c, "bruiser", "BRUISER", &"BRUISER: +1x knife damage, knife kills heal 10 HP per tier" );
	vd_cls_track( c, "retaliate", "RETALIATE", &"RETALIATE: getting hit blasts zombies around you" );
	vd_cls_set_cap( c, "unbreakable", "UNBREAKABLE", &"CAPSTONE - UNBREAKABLE: once a round a killing hit leaves you at 1 HP" );

	list = vd_cls_new( list, "marksman", &"MARKSMAN", "MARKSMAN - aim for the head",
		&"+ headshots do 1.5x damage and headshot kills pay +20 points",
		&"- body shots only do 0.75x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "deadeye", "DEADEYE", &"DEADEYE: headshots +0.25x damage per tier" );
	vd_cls_track( c, "bounty", "BOUNTY", &"BOUNTY: headshot kills +20 more points per tier" );
	vd_cls_track( c, "collateral", "COLLATERAL", &"COLLATERAL: headshot kills blast the zombies around them" );
	vd_cls_set_cap( c, "executioner", "EXECUTIONER", &"CAPSTONE - EXECUTIONER: headshots can kill a normal zombie in one hit" );

	list = vd_cls_new( list, "berserker", &"BERSERKER", "BERSERKER - live on the knife",
		&"+ knife kills in 5 hits on any round, knife kills heal 15 HP",
		&"- guns do 0.8x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "butcher", "BUTCHER", &"BUTCHER: knife kills in 4, then 3, then 2 hits" );
	vd_cls_track( c, "bloodlust", "BLOODLUST", &"BLOODLUST: knife kills heal +10 HP and give a speed burst" );
	vd_cls_track( c, "frenzy", "FRENZY", &"FRENZY: knife kills pay +30 points per tier" );
	vd_cls_set_cap( c, "cleave", "CLEAVE", &"CAPSTONE - CLEAVE: knife hits also strike every zombie next to you" );

	list = vd_cls_new( list, "gunner", &"GUNNER", "GUNNER - hold the trigger",
		&"+ automatic guns do 1.3x damage, reserve ammo trickles back",
		&"- pistols, shotguns, snipers and semi-autos do 0.75x" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "firepower", "FIREPOWER", &"FIREPOWER: automatic guns +0.15x damage per tier" );
	vd_cls_track( c, "bandolier", "BANDOLIER", &"BANDOLIER: more reserve ammo back every 10 seconds" );
	vd_cls_track( c, "piercing", "PIERCING", &"PIERCING: +0.2x damage to bosses and elites per tier" );
	vd_cls_set_cap( c, "bottomless", "BOTTOMLESS", &"CAPSTONE - BOTTOMLESS: every 15th kill refills your magazine" );

	list = vd_cls_new( list, "demolition", &"DEMOLITION", "DEMOLITION - blow it all up",
		&"+ explosives do 1.5x, your blasts never hurt you, +1 grenade a round",
		&"- bullets do 0.8x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "blast", "BLAST", &"BLAST: explosives +0.25x damage per tier" );
	vd_cls_track( c, "supply", "SUPPLY", &"SUPPLY: +1 grenade and launcher ammo every round per tier" );
	vd_cls_track( c, "chain", "CHAIN", &"CHAIN: explosive kills can explode again" );
	vd_cls_set_cap( c, "overpressure", "OVERPRESSURE", &"CAPSTONE - OVERPRESSURE: explosives grow +0.03x stronger every round" );

	list = vd_cls_new( list, "medic", &"MEDIC", "MEDIC - keep your partner up",
		&"+ free Quick Revive and a heal aura around you",
		&"- your guns do 0.85x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "aura", "AURA", &"AURA: heal aura stronger and wider per tier" );
	vd_cls_track( c, "rescuer", "RESCUER", &"RESCUER: a revive gives you both points and safe time" );
	vd_cls_track( c, "secondwind", "SECOND WIND", &"SECOND WIND: self-revive charge every 9, 6, then 3 rounds" );
	vd_cls_set_cap( c, "lazarus", "LAZARUS", &"CAPSTONE - LAZARUS: once a round your downed partner gets up alone" );

	list = vd_cls_new( list, "banker", &"BANKER", "BANKER - farm the points",
		&"+ start with +1000 and earn 1.2x points",
		&"- going down costs a tenth of your points, guns do 0.9x" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "interest", "INTEREST", &"INTEREST: earn +0.1x more points per tier" );
	vd_cls_track( c, "payday", "PAYDAY", &"PAYDAY: paid 15 x round number per tier at round start" );
	vd_cls_track( c, "salvage", "SALVAGE", &"SALVAGE: your kills can drop power-ups (2 a round max)" );
	vd_cls_set_cap( c, "dividends", "DIVIDENDS", &"CAPSTONE - DIVIDENDS: your partner gets a fifth of what you earn" );

	list = vd_cls_new( list, "skirmisher", &"SKIRMISHER", "SKIRMISHER - never stop moving",
		&"+ 1.15x move speed and you can dodge hits once upgraded",
		&"- 90 max HP and you take 1.15x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "stride", "STRIDE", &"STRIDE: +0.05x move speed per tier" );
	vd_cls_track( c, "dodge", "DODGE", &"DODGE: 8 in 100 chance per tier to dodge a hit" );
	vd_cls_track( c, "adrenaline", "ADRENALINE", &"ADRENALINE: getting hit gives you a speed burst" );
	vd_cls_set_cap( c, "afterimage", "AFTERIMAGE", &"CAPSTONE - AFTERIMAGE: low on health, zombies lose you for 3 seconds" );

	return list;
}

vd_cls_general_build()
{
	g = [];
	g[0] = SpawnStruct();
	g[0].id = "ammo";
	g[0].plain = "AMMO REFILL";
	g[0].text = &"AMMO: refill the gun in your hands";
	g[1] = SpawnStruct();
	g[1].id = "perk";
	g[1].plain = "RANDOM PERK";
	g[1].text = &"PERK: a random perk you do not have yet";
	g[2] = SpawnStruct();
	g[2].id = "slot";
	g[2].plain = "3RD GUN SLOT";
	g[2].text = &"3RD GUN SLOT: carry 3 guns for the rest of the game";
	return g;
}

// ---------------------------------------------------------------------------
//  Boot
// ---------------------------------------------------------------------------

vd_cls_boot()
{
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
	vd_cls_dvar_default( "vd_class_time", "45" );
	vd_cls_dvar_default( "vd_shop_time", "20" );
	vd_cls_dvar_default( "vd_up_cost", "1" );
	vd_cls_dvar_default( "vd_kit_zhp", "1.5" );
	vd_cls_dvar_default( "vd_text_feed", "1" );
	SetDvar( "vd_kit_status", "" );
	SetDvar( "vd_kit_pts", "" );

	if ( GetDvarInt( "vd_classes" ) != 1 )
	{
		return;
	}

	level.vd_kit_avg_level = 1;	// read by vd_boss / vd_bounty for HP scaling
	level.vd_tier_costs = array( 1000, 2500, 5000 );
	level.vd_tier_rounds = array( 1, 8, 15 );
	level.vd_cap_cost = 9000;
	level.vd_cap_round = 20;
	level.vd_cls_types = [];
	level.vd_salvage_round = 0;
	level.vd_salvage_count = 0;

	level thread vd_cls_on_connect();
	level thread vd_cls_damage_hook();
	level thread vd_cls_round_watch();
	level thread vd_cls_shop_watch();
	level thread vd_cls_shortcut_watch();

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

	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );
	while ( self.sessionstate != "playing" )
	{
		wait 0.5;
	}
	wait 1;

	index = self vd_cls_picker();
	self vd_cls_apply( level.vd_classes[ index ] );
}

// ---------------------------------------------------------------------------
//  Small helpers
// ---------------------------------------------------------------------------

vd_cls_rank( id )
{
	if ( !IsDefined( self.vd_rank ) || !IsDefined( self.vd_rank[ id ] ) )
	{
		return 0;
	}
	return self.vd_rank[ id ];
}

vd_cls_is( id )
{
	return IsDefined( self.vd_class ) && self.vd_class == id;
}

vd_cls_has_cap()
{
	return is_true( self.vd_cap_owned );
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

vd_cls_playing()
{
	return self.sessionstate == "playing" && !self maps\_laststand::player_is_in_laststand();
}

vd_cls_feed( text )
{
	if ( GetDvarInt( "vd_text_feed" ) == 1 )
	{
		self iPrintLn( text );
	}
}

// Points paid by this script, kept out of the Banker's "earned" count.
vd_cls_give_points( amount )
{
	amount = int( amount / 10 ) * 10;
	if ( amount <= 0 )
	{
		return;
	}
	self maps\_zombiemode_score::add_to_player_score( amount );
	if ( IsDefined( self.vd_score_last ) )
	{
		self.vd_score_last += amount;
	}
}

vd_cls_heal( amount )
{
	if ( amount <= 0 || !self vd_cls_playing() )
	{
		return;
	}
	hp = self.health + amount;
	if ( hp > self.maxhealth )
	{
		hp = self.maxhealth;
	}
	if ( hp > self.health )
	{
		self.health = hp;
	}
}

vd_cls_ignore_for( seconds )
{
	self endon( "disconnect" );
	self notify( "vd_ignore_for" );
	self endon( "vd_ignore_for" );
	self.ignoreme = true;
	wait seconds;
	if ( !self maps\_laststand::player_is_in_laststand() && !is_true( self.vd_menu_open ) )
	{
		self.ignoreme = false;
	}
}

vd_cls_burst( mult, seconds )
{
	until = GetTime() + int( seconds * 1000 );
	if ( until > self.vd_burst_until )
	{
		self.vd_burst_until = until;
	}
	if ( mult > self.vd_burst_mult || GetTime() >= self.vd_burst_until )
	{
		self.vd_burst_mult = mult;
	}
}

// Another playing player near self, or undefined.
vd_cls_partner_near( range )
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( p != self && p vd_cls_playing() && DistanceSquared( p.origin, self.origin ) < range * range )
		{
			return p;
		}
	}
	return undefined;
}

vd_cls_zombies()
{
	return GetAiSpeciesArray( "axis", "all" );
}

// Bosses, bounty, elites, splitters, golden zombie.
vd_cls_special( z )
{
	return is_true( z.vd_is_boss ) || is_true( z.vd_is_bounty ) || is_true( z.vd_elite ) || is_true( z.vd_split ) || is_true( z.vd_gold );
}

vd_cls_explosive_mod( mod )
{
	return mod == "MOD_GRENADE" || mod == "MOD_GRENADE_SPLASH" || mod == "MOD_PROJECTILE" || mod == "MOD_PROJECTILE_SPLASH" || mod == "MOD_EXPLOSIVE";
}

vd_cls_bullet_mod( mod )
{
	return mod == "MOD_PISTOL_BULLET" || mod == "MOD_RIFLE_BULLET";
}

// Damages every live zombie within radius. Our own blasts skip every class
// and gun bonus (vd_blasting) and never hurt players.
vd_cls_blast( origin, radius, amount )
{
	amount = int( amount );
	if ( amount < 1 )
	{
		return;
	}
	zombies = vd_cls_zombies();
	self.vd_blasting = true;
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( IsDefined( z ) && IsAlive( z ) && DistanceSquared( z.origin, origin ) < radius * radius )
		{
			z DoDamage( amount, z.origin, self );
		}
	}
	self.vd_blasting = false;
}

// ---------------------------------------------------------------------------
//  Weapon types: none, melee, wonder, sniper, shotgun, pistol, smg, lmg,
//  explosive, rifle (same rules as vd_guns.gsc)
// ---------------------------------------------------------------------------

vd_cls_gun_type( w )
{
	if ( !IsDefined( w ) || w == "" || w == "none" )
	{
		return "none";
	}
	if ( !IsDefined( level.vd_cls_types[ w ] ) )
	{
		level.vd_cls_types[ w ] = vd_cls_gun_type_calc( w );
	}
	return level.vd_cls_types[ w ];
}

vd_cls_gun_type_calc( w )
{
	if ( vd_cls_is_wonder( w ) )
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

vd_cls_is_wonder( w )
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

vd_cls_is_auto( w, type )
{
	if ( type == "smg" || type == "lmg" )
	{
		return true;
	}
	return type == "rifle" && !WeaponIsSemiAuto( w );
}

// ---------------------------------------------------------------------------
//  Applying a class
// ---------------------------------------------------------------------------

vd_cls_apply( c )
{
	self endon( "disconnect" );
	while ( self.sessionstate != "playing" || self maps\_laststand::player_is_in_laststand() )
	{
		wait 0.5;
	}

	self.vd_kit = c;
	self.vd_class = c.id;
	self.vd_rank = [];
	for ( i = 0; i < c.tracks.size; i++ )
	{
		self.vd_rank[ c.tracks[i].id ] = 0;
	}
	self.vd_cap_owned = false;
	self.vd_burst_until = 0;
	self.vd_burst_mult = 1;
	self.vd_sw_charges = 0;
	self.vd_sw_rounds = 0;
	self.vd_kills = 0;
	self.vd_perk_buys = 0;
	self.vd_score_last = self.score;

	switch ( c.id )
	{
		case "medic":
			if ( self vd_cls_give_revive() )
			{
				self vd_cls_give_points( 500 );
			}
			else
			{
				self vd_cls_give_points( 1000 );
			}
			self thread vd_cls_aura_watch();
			self thread vd_cls_second_wind_watch();
			break;
		case "banker":
			self vd_cls_give_points( 1000 );
			self thread vd_cls_banker_watch();
			self thread vd_cls_banker_tax_watch();
			break;
		case "gunner":
			self thread vd_cls_bandolier_watch();
			break;
	}

	self.overridePlayerDamage = ::vd_cls_player_damage;
	self thread vd_cls_health_watch();
	self thread vd_cls_speed_watch();
	self thread vd_cls_revive_watch();
	self thread vd_cls_lazarus_watch();
	self thread vd_cls_bonus_watch();
	self thread vd_cls_hud();
	vd_cls_update_avg();

	self iPrintLnBold( "^3" + c.plain );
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

vd_cls_tiers_owned()
{
	total = 0;
	if ( !IsDefined( self.vd_kit ) )
	{
		return 0;
	}
	for ( i = 0; i < self.vd_kit.tracks.size; i++ )
	{
		total += self vd_cls_rank( self.vd_kit.tracks[i].id );
	}
	if ( self vd_cls_has_cap() )
	{
		total += 2;
	}
	return total;
}

// Boss / bounty HP scale with how upgraded the team is (1 = nothing bought).
vd_cls_update_avg()
{
	total = 0;
	count = 0;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( IsDefined( players[i].vd_kit ) )
		{
			total += players[i] vd_cls_tiers_owned();
			count++;
		}
	}
	if ( count > 0 )
	{
		level.vd_kit_avg_level = 1 + total / count / 2.0;
	}
}

// Bonus rewards from vd_elites / vd_challenges arrive as "vd_bonus_xp";
// with no XP any more they pay 10 points each.
vd_cls_bonus_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "vd_bonus_xp", amount );
		if ( IsDefined( amount ) && amount > 0 )
		{
			self vd_cls_give_points( amount * 10 );
		}
	}
}

// ---------------------------------------------------------------------------
//  Round hooks
// ---------------------------------------------------------------------------

vd_cls_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );

		if ( level.vd_kit_avg_level > 1 && !flag( "dog_round" ) )
		{
			pct = GetDvarFloat( "vd_kit_zhp" );
			if ( pct > 0 )
			{
				level.zombie_health = int( level.zombie_health * ( 1 + pct / 100.0 * ( level.vd_kit_avg_level - 1 ) ) );
			}
		}

		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( IsDefined( players[i].vd_kit ) )
			{
				players[i] thread vd_cls_round_start();
			}
		}
	}
}

vd_cls_round_start()
{
	self endon( "disconnect" );
	wait 1;	// after the stock grenade refill
	switch ( self.vd_class )
	{
		case "banker":
			rank = self vd_cls_rank( "payday" );
			if ( rank > 0 )
			{
				self vd_cls_give_points( 15 * level.round_number * rank );
			}
			break;
		case "demolition":
			self vd_cls_supply();
			break;
		case "medic":
			rank = self vd_cls_rank( "secondwind" );
			if ( rank > 0 && self.vd_sw_charges <= 0 )
			{
				self.vd_sw_rounds++;
				if ( self.vd_sw_rounds >= 12 - 3 * rank )
				{
					self.vd_sw_charges = 1;
					self.vd_sw_rounds = 0;
					self iPrintLnBold( "^2SECOND WIND^7 charge ready" );
				}
			}
			break;
	}
}

// Demolition: +1 grenade (+1 per SUPPLY tier, max 4) and launcher ammo.
vd_cls_supply()
{
	if ( !self vd_cls_playing() )
	{
		return;
	}
	rank = self vd_cls_rank( "supply" );
	nade = self get_player_lethal_grenade();
	if ( IsDefined( nade ) && self HasWeapon( nade ) )
	{
		clip = self GetWeaponAmmoClip( nade ) + 1 + rank;
		if ( clip > 4 )
		{
			clip = 4;
		}
		self SetWeaponAmmoClip( nade, clip );
	}
	if ( rank <= 0 )
	{
		return;
	}
	guns = self GetWeaponsListPrimaries();
	for ( i = 0; i < guns.size; i++ )
	{
		if ( vd_cls_gun_type( guns[i] ) == "explosive" )
		{
			self vd_cls_add_reserve( guns[i], 0.15 * rank );
		}
	}
}

vd_cls_add_reserve( weapon, frac )
{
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

// ---------------------------------------------------------------------------
//  Damage dealt
// ---------------------------------------------------------------------------

vd_cls_damage_hook()
{
	while ( !IsDefined( level.overrideActorDamage ) )
	{
		wait 0.5;
	}
	if ( is_true( level.vd_cls_damage_hooked ) )
	{
		return;
	}
	level.vd_cls_damage_hooked = true;
	level.vd_cls_prev_actor_damage = level.overrideActorDamage;
	level.overrideActorDamage = ::vd_cls_actor_damage;
}

vd_cls_actor_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	damage = self [[ level.vd_cls_prev_actor_damage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );

	if ( !IsDefined( damage ) || damage <= 0 || !IsDefined( attacker ) || !IsPlayer( attacker ) || !IsDefined( attacker.vd_class ) || is_true( attacker.vd_blasting ) )
	{
		return damage;
	}

	head = IsDefined( sHitLoc ) && ( sHitLoc == "head" || sHitLoc == "helmet" );
	special = vd_cls_special( self );
	mult = attacker vd_cls_out_mult( self, meansofdeath, weapon, head, special );
	if ( mult != 1 )
	{
		damage = int( damage * mult );
		if ( damage < 1 )
		{
			damage = 1;
		}
	}

	// Berserker: the knife always kills a normal zombie in 5 / 4 / 3 / 2 hits.
	if ( meansofdeath == "MOD_MELEE" && attacker vd_cls_is( "berserker" ) )
	{
		floor = int( level.zombie_health * attacker vd_cls_knife_frac() );
		if ( damage < floor )
		{
			damage = floor;
		}
		if ( attacker vd_cls_has_cap() )
		{
			attacker thread vd_cls_cleave( self, damage );
		}
	}

	// Marksman capstone.
	if ( head && !special && vd_cls_bullet_mod( meansofdeath ) && attacker vd_cls_is( "marksman" ) && attacker vd_cls_has_cap() && RandomInt( 100 ) < 15 )
	{
		damage = self.health + 10;
	}

	if ( damage >= self.health )
	{
		attacker thread vd_cls_on_kill( self.origin, meansofdeath, weapon, head );
	}
	return damage;
}

vd_cls_knife_frac()
{
	fracs = array( 0.2, 0.25, 0.34, 0.5 );
	return fracs[ vd_cls_clamp( self vd_cls_rank( "butcher" ), 0, 3 ) ];
}

// self = attacking player, z = zombie hit
vd_cls_out_mult( z, mod, weapon, head, special )
{
	melee = ( mod == "MOD_MELEE" );
	bullet = vd_cls_bullet_mod( mod );
	explosive = vd_cls_explosive_mod( mod );

	switch ( self.vd_class )
	{
		case "vanguard":
			if ( melee )
			{
				return 1 + self vd_cls_rank( "bruiser" );
			}
			if ( DistanceSquared( self.origin, z.origin ) > 985 * 985 )
			{
				return 0.75;
			}
			return 1;

		case "marksman":
			if ( !bullet )
			{
				return 1;
			}
			if ( head )
			{
				return 1.5 + 0.25 * self vd_cls_rank( "deadeye" );
			}
			return 0.75;

		case "berserker":
			if ( melee )
			{
				return 1.5;
			}
			return 0.8;

		case "gunner":
			return self vd_cls_gunner_mult( weapon, melee, special );

		case "demolition":
			if ( explosive )
			{
				mult = 1.5 + 0.25 * self vd_cls_rank( "blast" );
				if ( self vd_cls_has_cap() )
				{
					mult += vd_cls_clamp( 0.03 * level.round_number, 0, 0.9 );
				}
				return mult;
			}
			if ( bullet )
			{
				return 0.8;
			}
			return 1;

		case "medic":
			if ( melee )
			{
				return 1;
			}
			return 0.85;

		case "banker":
			if ( melee )
			{
				return 1;
			}
			return 0.9;
	}
	return 1;
}

vd_cls_gunner_mult( weapon, melee, special )
{
	if ( melee )
	{
		return 1;
	}
	type = vd_cls_gun_type( weapon );
	mult = 1;
	if ( vd_cls_is_auto( weapon, type ) )
	{
		mult = 1.3 + 0.15 * self vd_cls_rank( "firepower" );
	}
	else if ( type == "pistol" || type == "shotgun" || type == "sniper" || type == "rifle" )
	{
		mult = 0.75;
	}
	if ( special )
	{
		mult *= 1 + 0.2 * self vd_cls_rank( "piercing" );
	}
	return mult;
}

vd_cls_on_kill( origin, mod, weapon, head )
{
	self endon( "disconnect" );
	self.vd_kills++;
	melee = ( mod == "MOD_MELEE" );

	switch ( self.vd_class )
	{
		case "vanguard":
			if ( melee )
			{
				self vd_cls_heal( 10 * self vd_cls_rank( "bruiser" ) );
			}
			break;

		case "marksman":
			if ( head && vd_cls_bullet_mod( mod ) )
			{
				self vd_cls_give_points( 20 + 20 * self vd_cls_rank( "bounty" ) );
				rank = self vd_cls_rank( "collateral" );
				if ( rank > 0 )
				{
					wait 0.05;
					self vd_cls_blast( origin, 140, level.zombie_health * 0.25 * rank );
				}
			}
			break;

		case "berserker":
			if ( melee )
			{
				rank = self vd_cls_rank( "bloodlust" );
				self vd_cls_heal( 15 + 10 * rank );
				if ( rank > 0 )
				{
					self vd_cls_burst( 1.2, 1 + rank );
				}
				self vd_cls_give_points( 30 * self vd_cls_rank( "frenzy" ) );
			}
			break;

		case "gunner":
			if ( self vd_cls_has_cap() && self.vd_kills % 15 == 0 )
			{
				w = self GetCurrentWeapon();
				if ( vd_cls_gun_type( w ) != "wonder" && vd_cls_gun_type( w ) != "none" )
				{
					self SetWeaponAmmoClip( w, WeaponClipSize( w ) );
				}
			}
			break;

		case "demolition":
			rank = self vd_cls_rank( "chain" );
			if ( rank > 0 && vd_cls_explosive_mod( mod ) && RandomInt( 100 ) < 15 * rank )
			{
				wait 0.15;
				PlayFX( level._effect["def_explosion"], origin );
				self vd_cls_blast( origin, 160, level.zombie_health * 0.5 );
			}
			break;

		case "banker":
			self vd_cls_salvage( origin );
			break;
	}
}

// Berserker capstone: the same hit lands on every zombie next to you.
vd_cls_cleave( target, amount )
{
	if ( is_true( self.vd_cleaving ) )
	{
		return;
	}
	self.vd_cleaving = true;
	zombies = vd_cls_zombies();
	self.vd_blasting = true;
	for ( i = 0; i < zombies.size; i++ )
	{
		z = zombies[i];
		if ( IsDefined( z ) && z != target && IsAlive( z ) && DistanceSquared( z.origin, self.origin ) < 110 * 110 )
		{
			z DoDamage( amount, z.origin, self );
		}
	}
	self.vd_blasting = false;
	self.vd_cleaving = false;
}

vd_cls_salvage( origin )
{
	rank = self vd_cls_rank( "salvage" );
	if ( rank <= 0 )
	{
		return;
	}
	if ( level.vd_salvage_round != level.round_number )
	{
		level.vd_salvage_round = level.round_number;
		level.vd_salvage_count = 0;
	}
	if ( level.vd_salvage_count >= 2 || RandomInt( 1000 ) >= 5 * rank )
	{
		return;
	}
	if ( !IsDefined( level.zombie_include_powerups ) || level.zombie_include_powerups.size == 0 )
	{
		return;
	}
	level.vd_salvage_count++;
	name = maps\_zombiemode_powerups::get_valid_powerup();
	level thread maps\_zombiemode_powerups::specific_powerup_drop( name, origin );
}

// ---------------------------------------------------------------------------
//  Damage taken
// ---------------------------------------------------------------------------

vd_cls_player_damage( eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, modelIndex, psOffsetTime )
{
	zombie_hit = IsDefined( eAttacker ) && is_true( eAttacker.is_zombie );

	if ( IsDefined( eAttacker ) && IsPlayer( eAttacker ) && is_true( eAttacker.vd_blasting ) )
	{
		return 0;
	}
	if ( self vd_cls_is( "demolition" ) && IsDefined( eAttacker ) && eAttacker == self && vd_cls_explosive_mod( sMeansOfDeath ) )
	{
		return 0;
	}

	mult = self vd_cls_in_mult();
	if ( zombie_hit && self vd_cls_is( "skirmisher" ) && RandomInt( 100 ) < 8 * self vd_cls_rank( "dodge" ) )
	{
		return 0;
	}

	// Stock replaces a zombie hit with the zombie's meleeDamage, so scale that
	// for this one call and put it back.
	scaled_melee = false;
	old_melee = undefined;
	if ( zombie_hit && mult != 1 && !IsDefined( eAttacker.custom_damage_func ) )
	{
		old_melee = eAttacker.meleeDamage;
		base = 50;
		if ( IsDefined( old_melee ) )
		{
			base = old_melee;
		}
		eAttacker.meleeDamage = vd_cls_scale_damage( base, mult );
		scaled_melee = true;
	}
	else if ( !zombie_hit && mult != 1 )
	{
		iDamage = vd_cls_scale_damage( iDamage, mult );
	}

	result = self maps\_zombiemode::player_damage_override( eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, modelIndex, psOffsetTime );

	if ( scaled_melee && IsDefined( eAttacker ) )
	{
		eAttacker.meleeDamage = old_melee;
	}

	if ( IsDefined( result ) && result > 0 )
	{
		result = self vd_cls_unbreakable( result );
		if ( zombie_hit )
		{
			self thread vd_cls_on_hit();
		}
	}
	return result;
}

vd_cls_in_mult()
{
	switch ( self.vd_class )
	{
		case "vanguard":
			near = 0;
			zombies = vd_cls_zombies();
			for ( i = 0; i < zombies.size; i++ )
			{
				if ( IsDefined( zombies[i] ) && IsAlive( zombies[i] ) && DistanceSquared( zombies[i].origin, self.origin ) < 220 * 220 )
				{
					near++;
				}
			}
			return 1 - vd_cls_clamp( 0.06 * near, 0, 0.3 );
		case "skirmisher":
			return 1.15;
	}
	return 1;
}

vd_cls_scale_damage( damage, mult )
{
	damage = int( damage * mult + 0.5 );
	if ( damage < 1 )
	{
		damage = 1;
	}
	return damage;
}

// Vanguard capstone: once a round a killing hit leaves you at 1 HP.
vd_cls_unbreakable( result )
{
	if ( result < self.health || !self vd_cls_is( "vanguard" ) || !self vd_cls_has_cap() || self.health <= 1 )
	{
		return result;
	}
	if ( IsDefined( self.vd_unbreak_round ) && self.vd_unbreak_round == level.round_number )
	{
		return result;
	}
	self.vd_unbreak_round = level.round_number;
	self thread vd_cls_ignore_for( 2 );
	self iPrintLnBold( "^1UNBREAKABLE^7 - you held on" );
	return self.health - 1;
}

vd_cls_on_hit()
{
	self endon( "disconnect" );
	switch ( self.vd_class )
	{
		case "vanguard":
			rank = self vd_cls_rank( "retaliate" );
			if ( rank > 0 && ( !IsDefined( self.vd_retal_next ) || GetTime() >= self.vd_retal_next ) )
			{
				self.vd_retal_next = GetTime() + 1500;
				self vd_cls_blast( self.origin, 170, level.zombie_health * 0.2 * rank );
			}
			break;

		case "skirmisher":
			rank = self vd_cls_rank( "adrenaline" );
			if ( rank > 0 )
			{
				self vd_cls_burst( 1.3, rank );
			}
			if ( self vd_cls_has_cap() && self.health * 10 < self.maxhealth * 3 && ( !IsDefined( self.vd_after_next ) || GetTime() >= self.vd_after_next ) )
			{
				self.vd_after_next = GetTime() + 45000;
				self thread vd_cls_ignore_for( 3 );
				self iPrintLnBold( "^5AFTERIMAGE^7 - they lost you" );
			}
			break;
	}
}

// ---------------------------------------------------------------------------
//  Health and speed
// ---------------------------------------------------------------------------

vd_cls_base_health()
{
	switch ( self.vd_class )
	{
		case "vanguard":
			return 175 + 25 * self vd_cls_rank( "plating" );
		case "skirmisher":
			return 90;
	}
	return 100;
}

// Stock code resets max health on respawn, revive and when Juggernog is lost,
// so keep putting it back. With Juggernog: Juggernog health + the class bonus.
vd_cls_health_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		bonus = self vd_cls_base_health() - 100;
		if ( bonus != 0 && self vd_cls_playing() )
		{
			target = 100 + bonus;
			if ( self HasPerk( "specialty_armorvest" ) )
			{
				target = level.zombie_vars["zombie_perk_juggernaut_health"] + bonus;
			}
			if ( self.maxhealth != target )
			{
				self SetMaxHealth( target );
				if ( self.health > target )
				{
					self.health = target;
				}
			}
		}
		wait 1;
	}
}

vd_cls_base_speed()
{
	switch ( self.vd_class )
	{
		case "vanguard":
			return 0.9;
		case "skirmisher":
			return 1.15 + 0.05 * self vd_cls_rank( "stride" );
	}
	return 1.0;
}

// Only touches move speed when the class changes it, so map effects (like
// Shangri-La water) keep working for the other classes.
vd_cls_speed_watch()
{
	self endon( "disconnect" );
	self thread vd_cls_speed_respawn();
	applied = 1.0;
	for ( ;; )
	{
		want = self vd_cls_base_speed();
		if ( GetTime() < self.vd_burst_until )
		{
			want *= self.vd_burst_mult;
		}
		else
		{
			self.vd_burst_mult = 1;
		}
		if ( want != applied || is_true( self.vd_speed_dirty ) )
		{
			self.vd_speed_dirty = false;
			self.moveSpeedScale = want;
			self SetMoveSpeedScale( want );
			applied = want;
		}
		wait 0.25;
	}
}

vd_cls_speed_respawn()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "spawned_player" );
		wait 0.5;
		self.vd_speed_dirty = true;
	}
}

// ---------------------------------------------------------------------------
//  Medic
// ---------------------------------------------------------------------------

// Every second: partner within 350 (+75 per AURA tier) heals 2 (+3 per tier),
// the Medic heals 1 per tier.
vd_cls_aura_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 1;
		if ( !self vd_cls_playing() )
		{
			continue;
		}
		rank = self vd_cls_rank( "aura" );
		range = 350 + 75 * rank;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( p != self && DistanceSquared( p.origin, self.origin ) < range * range )
			{
				p vd_cls_heal( 2 + 3 * rank );
			}
		}
		self vd_cls_heal( rank );
	}
}

vd_cls_revive_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_revived", reviver );
		if ( !IsDefined( reviver ) || !IsPlayer( reviver ) || reviver == self || !reviver vd_cls_is( "medic" ) )
		{
			continue;
		}
		rank = reviver vd_cls_rank( "rescuer" );
		if ( rank <= 0 )
		{
			continue;
		}
		reviver vd_cls_give_points( 150 * rank );
		self thread vd_cls_ignore_for( 2 * rank );
		reviver thread vd_cls_ignore_for( 2 * rank );
	}
}

vd_cls_second_wind_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		if ( is_true( self.vd_sw_busy ) || self.vd_sw_charges <= 0 )
		{
			continue;
		}
		self.vd_sw_busy = true;
		self iPrintLnBold( "^2SECOND WIND^7 - up in 4 seconds" );
		wait 4;
		if ( self maps\_laststand::player_is_in_laststand() && self.vd_sw_charges > 0 )
		{
			self.vd_sw_charges--;
			self.vd_sw_rounds = 0;
			self maps\_laststand::auto_revive( self );
		}
		self.vd_sw_busy = false;
	}
}

// Medic capstone, watched on every player: a Medic within 1500 units gets
// this downed player up after 6 seconds, once a round.
vd_cls_lazarus_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		medic = undefined;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( p != self && p vd_cls_is( "medic" ) && p vd_cls_has_cap() && p vd_cls_playing() && ( !IsDefined( p.vd_laz_round ) || p.vd_laz_round != level.round_number ) && DistanceSquared( p.origin, self.origin ) < 1500 * 1500 )
			{
				medic = p;
			}
		}
		if ( !IsDefined( medic ) )
		{
			continue;
		}
		medic.vd_laz_round = level.round_number;
		self iPrintLnBold( "^2LAZARUS^7 - up in 6 seconds" );
		wait 6;
		if ( self maps\_laststand::player_is_in_laststand() && IsDefined( medic ) )
		{
			self maps\_laststand::auto_revive( medic );
		}
	}
}

// ---------------------------------------------------------------------------
//  Banker
// ---------------------------------------------------------------------------

// Points earned pay 0.2x (+0.1x per INTEREST tier) extra; DIVIDENDS gives the
// partner 0.2x of what the Banker earns. Spending is ignored.
vd_cls_banker_watch()
{
	self endon( "disconnect" );
	carry = 0;
	gift_carry = 0;
	for ( ;; )
	{
		wait 0.1;
		delta = self.score - self.vd_score_last;
		self.vd_score_last = self.score;
		if ( delta <= 0 )
		{
			continue;
		}
		carry += delta * ( 0.2 + 0.1 * self vd_cls_rank( "interest" ) );
		bonus = int( carry / 10 ) * 10;
		if ( bonus > 0 )
		{
			carry -= bonus;
			self vd_cls_give_points( bonus );
		}
		if ( self vd_cls_has_cap() )
		{
			gift_carry += delta * 0.2;
			gift = int( gift_carry / 10 ) * 10;
			if ( gift > 0 )
			{
				gift_carry -= gift;
				players = get_players();
				for ( i = 0; i < players.size; i++ )
				{
					if ( players[i] != self )
					{
						players[i] vd_cls_give_points( gift );
					}
				}
			}
		}
	}
}

vd_cls_banker_tax_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		self waittill( "player_downed" );
		tax = int( self.score / 100 ) * 10;
		if ( tax > 0 )
		{
			self maps\_zombiemode_score::minus_to_player_score( tax );
			self.vd_score_last = self.score;
			self iPrintLn( "^3BANKER^7 tax -" + tax );
		}
		self waittill_any( "player_revived", "spawned_player" );
	}
}

// ---------------------------------------------------------------------------
//  Gunner
// ---------------------------------------------------------------------------

// Every 10 s: 3% (+4% per BANDOLIER tier) of the held gun's max reserve.
vd_cls_bandolier_watch()
{
	self endon( "disconnect" );
	for ( ;; )
	{
		wait 10;
		if ( !self vd_cls_playing() )
		{
			continue;
		}
		w = self GetCurrentWeapon();
		type = vd_cls_gun_type( w );
		if ( type == "none" || type == "wonder" || type == "melee" )
		{
			continue;
		}
		self vd_cls_add_reserve( w, 0.03 + 0.04 * self vd_cls_rank( "bandolier" ) );
	}
}

// ---------------------------------------------------------------------------
//  Menu text helpers (centre of the screen)
// ---------------------------------------------------------------------------

vd_cls_text( y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "center";
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = 0;
	hud.y = y;
	hud.font = "default";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = false;
	hud.sort = 20;
	return hud;
}

vd_cls_box( y, w, h )
{
	bg = NewClientHudElem( self );
	bg.alignX = "center";
	bg.alignY = "middle";
	bg.horzAlign = "center";
	bg.vertAlign = "middle";
	bg.x = 0;
	bg.y = y;
	bg SetShader( "black", w, h );
	bg.alpha = 0.8;
	bg.sort = 10;
	bg.foreground = true;
	return bg;
}

vd_cls_destroy_all( huds )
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

// Rising-edge button reads. Call vd_cls_input_reset first.
vd_cls_input_reset()
{
	self.vd_in = [];
	self.vd_in["fire"] = self AttackButtonPressed();
	self.vd_in["ads"] = self AdsButtonPressed();
	self.vd_in["use"] = self UseButtonPressed();
	self.vd_in["melee"] = self MeleeButtonPressed();
}

vd_cls_pressed( key )
{
	now = false;
	switch ( key )
	{
		case "fire":
			now = self AttackButtonPressed();
			break;
		case "ads":
			now = self AdsButtonPressed();
			break;
		case "use":
			now = self UseButtonPressed();
			break;
		case "melee":
			now = self MeleeButtonPressed();
			break;
	}
	was = self.vd_in[ key ];
	self.vd_in[ key ] = now;
	return now && !was;
}

vd_cls_menu_enter()
{
	self.vd_menu_open = true;
	self.ignoreme = true;
	self DisableWeapons();
	self vd_cls_input_reset();
}

vd_cls_menu_leave( huds )
{
	vd_cls_destroy_all( huds );
	self.vd_menu_open = false;
	self EnableWeapons();
	if ( !self maps\_laststand::player_is_in_laststand() )
	{
		self.ignoreme = false;
	}
	self notify( "vd_kit_hud" );
}

// ---------------------------------------------------------------------------
//  Class picker. Returns an index into level.vd_classes.
// ---------------------------------------------------------------------------

vd_cls_picker()
{
	self endon( "disconnect" );
	timeout = vd_cls_clamp( GetDvarFloat( "vd_class_time" ), 5, 300 );
	count = level.vd_classes.size;
	index = self GetEntityNumber() % count;
	huds = self vd_cls_picker_create();
	self vd_cls_menu_enter();

	shown = -1;
	elapsed = 0;
	while ( elapsed < timeout )
	{
		if ( index != shown )
		{
			self vd_cls_picker_show( huds, level.vd_classes[ index ], index );
			shown = index;
		}
		huds["time"] SetValue( int( timeout - elapsed + 0.99 ) );

		if ( self vd_cls_pressed( "use" ) )
		{
			break;
		}
		if ( self vd_cls_pressed( "fire" ) )
		{
			index = ( index + 1 ) % count;
		}
		if ( self vd_cls_pressed( "ads" ) )
		{
			index = ( index + count - 1 ) % count;
		}
		wait 0.05;
		elapsed += 0.05;
	}

	self vd_cls_menu_leave( huds );
	return index;
}

vd_cls_picker_create()
{
	huds = [];
	huds["bg"] = self vd_cls_box( 40, 640, 300 );
	huds["title"] = self vd_cls_text( -100, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["title"].alignX = "right";
	huds["title"].x = -8;
	huds["title"] SetText( level.vd_ui["pick_title"] );
	huds["num"] = self vd_cls_text( -100, 1.5, ( 1, 1, 1 ) );
	huds["num"].alignX = "left";
	huds["num"].x = 8;
	huds["num"].label = level.vd_ui["pick_num"];
	huds["name"] = self vd_cls_text( -74, 2.6, ( 1, 0.8, 0.2 ) );
	huds["good"] = self vd_cls_text( -44, 1.5, ( 0.4, 1, 0.4 ) );
	huds["bad"] = self vd_cls_text( -22, 1.5, ( 1, 0.45, 0.45 ) );
	huds["ups"] = self vd_cls_text( 6, 1.3, ( 0.6, 0.6, 0.6 ) );
	huds["ups"] SetText( level.vd_ui["pick_ups"] );
	huds["t0"] = self vd_cls_text( 28, 1.4, ( 0.5, 0.8, 1 ) );
	huds["t1"] = self vd_cls_text( 48, 1.4, ( 0.5, 0.8, 1 ) );
	huds["t2"] = self vd_cls_text( 68, 1.4, ( 0.5, 0.8, 1 ) );
	huds["cap"] = self vd_cls_text( 92, 1.4, ( 1, 0.6, 1 ) );
	huds["help"] = self vd_cls_text( 130, 1.5, ( 1, 1, 1 ) );
	huds["help"] SetText( level.vd_ui["pick_help"] );
	huds["time"] = self vd_cls_text( 160, 1.3, ( 1, 0.8, 0.2 ) );
	huds["time"].label = level.vd_ui["pick_time"];
	return huds;
}

vd_cls_picker_show( huds, c, index )
{
	huds["num"] SetValue( index + 1 );
	huds["name"] SetText( c.name );
	huds["good"] SetText( c.good );
	huds["bad"] SetText( c.bad );
	huds["t0"] SetText( c.tracks[0].text );
	huds["t1"] SetText( c.tracks[1].text );
	huds["t2"] SetText( c.tracks[2].text );
	huds["cap"] SetText( c.cap.text );
	self vd_cls_feed( "^3Class " + ( index + 1 ) + ": " + c.plain );
}

// ---------------------------------------------------------------------------
//  Upgrade shop: opens for every player at each round break
// ---------------------------------------------------------------------------

vd_cls_shop_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "end_of_round" );
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			p = players[i];
			if ( IsDefined( p.vd_kit ) && p vd_cls_playing() && !is_true( p.vd_menu_open ) )
			{
				p thread vd_cls_shop();
			}
		}
	}
}

// Everything this player can buy, in menu order.
vd_cls_shop_items()
{
	items = [];
	c = self.vd_kit;
	for ( i = 0; i < c.tracks.size; i++ )
	{
		items[ items.size ] = vd_cls_item( "track", c.tracks[i] );
	}
	items[ items.size ] = vd_cls_item( "cap", c.cap );
	for ( i = 0; i < level.vd_general.size; i++ )
	{
		items[ items.size ] = vd_cls_item( level.vd_general[i].id, level.vd_general[i] );
	}
	return items;
}

vd_cls_item( kind, ref )
{
	it = SpawnStruct();
	it.kind = kind;
	it.ref = ref;
	return it;
}

vd_cls_cost_scale()
{
	return vd_cls_clamp( GetDvarFloat( "vd_up_cost" ), 0.1, 10 );
}

// Fills it.cost, it.round (unlock round), it.state:
// "ok", "max", "owned", "locked", "wonder", "noperk"
vd_cls_item_status( it )
{
	it.cost = 0;
	it.round = 0;
	it.state = "ok";
	switch ( it.kind )
	{
		case "track":
			rank = self vd_cls_rank( it.ref.id );
			if ( rank >= 3 )
			{
				it.state = "max";
				return;
			}
			it.cost = int( level.vd_tier_costs[ rank ] * vd_cls_cost_scale() / 10 ) * 10;
			it.round = level.vd_tier_rounds[ rank ];
			break;
		case "cap":
			if ( self vd_cls_has_cap() )
			{
				it.state = "owned";
				return;
			}
			it.cost = int( level.vd_cap_cost * vd_cls_cost_scale() / 10 ) * 10;
			it.round = level.vd_cap_round;
			break;
		case "ammo":
			it.cost = 750 + 50 * level.round_number;
			type = vd_cls_gun_type( self GetCurrentWeapon() );
			if ( type == "wonder" || type == "none" || type == "melee" )
			{
				it.state = "wonder";
			}
			break;
		case "perk":
			it.cost = 4000 + 1500 * self.vd_perk_buys;
			it.round = 10;
			if ( !IsDefined( self vd_cls_pick_perk() ) )
			{
				it.state = "noperk";
			}
			break;
		case "slot":
			if ( is_true( self.vd_third_slot ) )
			{
				it.state = "owned";
				return;
			}
			it.cost = 8000;
			it.round = 15;
			break;
	}
	if ( it.state == "ok" && level.round_number < it.round )
	{
		it.state = "locked";
	}
}

vd_cls_shop()
{
	self endon( "disconnect" );
	timeout = vd_cls_clamp( GetDvarFloat( "vd_shop_time" ), 5, 120 );
	items = self vd_cls_shop_items();
	huds = self vd_cls_shop_create();
	self vd_cls_menu_enter();

	index = 0;
	dirty = true;
	flash = undefined;
	elapsed = 0;
	while ( elapsed < timeout && self vd_cls_playing() )
	{
		if ( dirty )
		{
			self vd_cls_item_status( items[ index ] );
			self vd_cls_shop_show( huds, items[ index ], index, flash );
			dirty = false;
			flash = undefined;
		}
		huds["time"] SetValue( int( timeout - elapsed + 0.99 ) );

		if ( self vd_cls_pressed( "melee" ) )
		{
			break;
		}
		if ( self vd_cls_pressed( "fire" ) )
		{
			index = ( index + 1 ) % items.size;
			dirty = true;
		}
		if ( self vd_cls_pressed( "ads" ) )
		{
			index = ( index + items.size - 1 ) % items.size;
			dirty = true;
		}
		if ( self vd_cls_pressed( "use" ) )
		{
			flash = self vd_cls_shop_buy( items[ index ] );
			dirty = true;
		}
		wait 0.05;
		elapsed += 0.05;
	}
	self vd_cls_menu_leave( huds );
}

vd_cls_shop_create()
{
	huds = [];
	huds["bg"] = self vd_cls_box( 60, 620, 230 );
	huds["title"] = self vd_cls_text( -38, 1.5, ( 0.7, 0.7, 0.7 ) );
	huds["title"] SetText( level.vd_ui["shop_title"] );
	huds["num"] = self vd_cls_text( -16, 1.3, ( 1, 1, 1 ) );
	huds["num"].label = level.vd_ui["shop_num"];
	huds["item"] = self vd_cls_text( 10, 1.7, ( 1, 0.8, 0.2 ) );
	huds["tier"] = self vd_cls_text( 38, 1.4, ( 0.5, 0.8, 1 ) );
	huds["tier"].label = level.vd_ui["shop_tier"];
	huds["cost"] = self vd_cls_text( 62, 1.6, ( 1, 1, 1 ) );
	huds["cost"].label = level.vd_ui["shop_cost"];
	huds["lock"] = self vd_cls_text( 62, 1.6, ( 1, 0.45, 0.45 ) );
	huds["lock"].label = level.vd_ui["shop_lock"];
	huds["state"] = self vd_cls_text( 88, 1.5, ( 0.4, 1, 0.4 ) );
	huds["help"] = self vd_cls_text( 122, 1.4, ( 1, 1, 1 ) );
	huds["help"] SetText( level.vd_ui["shop_help"] );
	huds["time"] = self vd_cls_text( 150, 1.3, ( 1, 0.8, 0.2 ) );
	huds["time"].label = level.vd_ui["shop_time"];
	return huds;
}

vd_cls_shop_show( huds, it, index, flash )
{
	huds["num"] SetValue( index + 1 );
	huds["item"] SetText( it.ref.text );

	huds["tier"].alpha = 0;
	if ( it.kind == "track" )
	{
		huds["tier"].alpha = 1;
		huds["tier"] SetValue( self vd_cls_rank( it.ref.id ) );
	}

	huds["cost"].alpha = 0;
	huds["lock"].alpha = 0;
	state = undefined;
	switch ( it.state )
	{
		case "ok":
			huds["cost"].alpha = 1;
			huds["cost"] SetValue( it.cost );
			break;
		case "locked":
			huds["lock"].alpha = 1;
			huds["lock"] SetValue( it.round );
			break;
		case "max":
			state = level.vd_ui["st_max"];
			break;
		case "owned":
			state = level.vd_ui["st_owned"];
			break;
		case "wonder":
			state = level.vd_ui["st_wonder"];
			break;
		case "noperk":
			state = level.vd_ui["st_noperk"];
			break;
	}
	if ( IsDefined( flash ) )
	{
		state = flash;
	}
	huds["state"].alpha = 0;
	if ( IsDefined( state ) )
	{
		huds["state"].alpha = 1;
		huds["state"] SetText( state );
	}

	if ( it.state == "ok" )
	{
		self vd_cls_feed( "^3" + it.ref.plain + "^7 - " + it.cost + " points" );
	}
	else
	{
		self vd_cls_feed( "^3" + it.ref.plain + "^7 - " + it.state );
	}
}

// Returns a status string to flash, or undefined.
vd_cls_shop_buy( it )
{
	self vd_cls_item_status( it );
	if ( it.state == "locked" )
	{
		return level.vd_ui["st_locked"];
	}
	if ( it.state != "ok" )
	{
		return undefined;
	}
	if ( self.score < it.cost )
	{
		self playlocalsound( "zmb_no_cha_ching" );
		return level.vd_ui["st_poor"];
	}

	self maps\_zombiemode_score::minus_to_player_score( it.cost );
	self.vd_score_last = self.score;
	self playlocalsound( "zmb_cha_ching" );

	switch ( it.kind )
	{
		case "track":
			self.vd_rank[ it.ref.id ] = self.vd_rank[ it.ref.id ] + 1;
			self iPrintLnBold( "^3" + it.ref.plain + "^7 tier " + self.vd_rank[ it.ref.id ] );
			break;
		case "cap":
			self.vd_cap_owned = true;
			self iPrintLnBold( "^5CAPSTONE^7 " + it.ref.plain );
			break;
		case "ammo":
			w = self GetCurrentWeapon();
			self GiveMaxAmmo( w );
			self SetWeaponAmmoClip( w, WeaponClipSize( w ) );
			break;
		case "perk":
			perk = self vd_cls_pick_perk();
			self.vd_perk_buys++;
			if ( IsDefined( perk ) )
			{
				self maps\_zombiemode_perks::give_perk( perk, false );
			}
			break;
		case "slot":
			self.vd_third_slot = true;	// vd_guns.gsc gives the slot
			break;
	}
	vd_cls_update_avg();
	self notify( "vd_kit_hud" );
	return level.vd_ui["st_bought"];
}

// A perk from this map's machines that this player does not have.
vd_cls_pick_perk()
{
	machines = GetEntArray( "zombie_vending", "targetname" );
	perks = [];
	for ( i = 0; i < machines.size; i++ )
	{
		perk = machines[i].script_noteworthy;
		if ( !IsDefined( perk ) || self HasPerk( perk ) )
		{
			continue;
		}
		perks[ perks.size ] = perk;
	}
	if ( perks.size == 0 )
	{
		return undefined;
	}
	return perks[ RandomInt( perks.size ) ];
}

// ---------------------------------------------------------------------------
//  Class HUD (top right): class name, the 3 tracks with their tier, capstone
// ---------------------------------------------------------------------------

vd_cls_hud_text( x, y, scale, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = "right";
	hud.alignY = "top";
	hud.horzAlign = "right";
	hud.vertAlign = "top";
	hud.x = x;
	hud.y = y;
	hud.font = "default";
	hud.fontScale = scale;
	hud.color = color;
	hud.alpha = 1;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_cls_hud()
{
	self endon( "disconnect" );
	if ( IsDefined( self.vd_hud ) )
	{
		return;
	}
	c = self.vd_kit;
	self.vd_hud = [];
	self.vd_hud["name"] = self vd_cls_hud_text( -12, 10, 1.6, ( 1, 0.8, 0.2 ) );
	self.vd_hud["name"] SetText( c.name );
	for ( i = 0; i < c.tracks.size; i++ )
	{
		y = 32 + 16 * i;
		self.vd_hud[ "t" + i ] = self vd_cls_hud_text( -64, y, 1.15, ( 0.85, 0.85, 0.85 ) );
		self.vd_hud[ "t" + i ] SetText( c.tracks[i].text );
		self.vd_hud[ "v" + i ] = self vd_cls_hud_text( -12, y, 1.15, ( 0.5, 0.8, 1 ) );
		self.vd_hud[ "v" + i ].label = level.vd_ui["hud_tier"];
	}
	self.vd_hud["cap"] = self vd_cls_hud_text( -12, 82, 1.15, ( 1, 0.6, 1 ) );
	self.vd_hud["cap"] SetText( level.vd_ui["hud_cap"] );
	self.vd_hud["shop"] = self vd_cls_hud_text( -12, 82, 1.1, ( 0.6, 0.6, 0.6 ) );
	self.vd_hud["shop"] SetText( level.vd_ui["hud_shop"] );

	for ( ;; )
	{
		for ( i = 0; i < c.tracks.size; i++ )
		{
			rank = self vd_cls_rank( c.tracks[i].id );
			self.vd_hud[ "v" + i ] SetValue( rank );
			alpha = 1;
			if ( rank <= 0 )
			{
				alpha = 0.45;
			}
			self.vd_hud[ "t" + i ].alpha = alpha;
			self.vd_hud[ "v" + i ].alpha = alpha;
		}
		if ( self vd_cls_has_cap() )
		{
			self.vd_hud["cap"].alpha = 1;
			self.vd_hud["shop"].alpha = 0;
		}
		else
		{
			self.vd_hud["cap"].alpha = 0;
			self.vd_hud["shop"].alpha = 1;
		}
		self waittill( "vd_kit_hud" );
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_cls_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;
		if ( GetDvar( "vd_kit_pts" ) != "" )
		{
			pts = GetDvarInt( "vd_kit_pts" );
			SetDvar( "vd_kit_pts", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				players[i] vd_cls_give_points( pts );
			}
			iprintln( "^3VD^7 +" + pts + " points each" );
		}
		if ( GetDvar( "vd_kit_status" ) != "" )
		{
			SetDvar( "vd_kit_status", "" );
			vd_cls_print_status();
		}
	}
}

vd_cls_print_status()
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( !IsDefined( p.vd_kit ) )
		{
			iprintln( "^3VD class^7 " + p.playername + ": no class yet" );
			continue;
		}
		line = p.playername + ": " + p.vd_kit.plain + " |";
		for ( j = 0; j < p.vd_kit.tracks.size; j++ )
		{
			line = line + " " + p.vd_kit.tracks[j].plain + " " + p vd_cls_rank( p.vd_kit.tracks[j].id );
		}
		if ( p vd_cls_has_cap() )
		{
			line = line + " + " + p.vd_kit.cap.plain;
		}
		iprintln( "^3VD class^7 " + line );
	}
	iprintln( "^3VD class^7 avg level " + level.vd_kit_avg_level + "  zombie hp " + level.zombie_health );
}
