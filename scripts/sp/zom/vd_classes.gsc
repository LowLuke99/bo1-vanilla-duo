// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_classes.gsc : 12 playstyle classes + the round-break upgrade shop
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
//      ENGINEER, PYROMANCER, GAMBLER, TIMEKEEPER: see vd_classes2.gsc
//
//  Controls (single buttons only, nothing held together):
//      class picker (first spawn):  [FIRE] next  [AIM] back  [USE] pick
//      shop (every round break):    [FIRE] next  [AIM] back  [USE] buy
//                                   [MELEE] close
//  Weapons are put away while a menu is open, so nothing fires by accident,
//  and zombies ignore you.
//
//  HUD TEXT: use plain "..." strings in SetText and .label. The game draws
//  nothing for custom &"..." text, precached or not, which is why the v1.1
//  menus were an empty black box. Numbers use SetValue with a .label in
//  front. tools/check_gsc.py rejects custom &"..." text.
//
//  Dvars:
//    vd_classes 1|0       on / off (read at map start)
//    vd_class_time 60     picker seconds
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
	vd_cls_strings();
	level thread vd_cls_boot();
}

init()
{
	vd_cls_strings();
	level thread vd_cls_boot();
}

// ---------------------------------------------------------------------------
//  Menu text and class data
// ---------------------------------------------------------------------------

vd_cls_strings()
{
	if ( is_true( level.vd_cls_strings_ready ) )
	{
		return;
	}
	level.vd_cls_strings_ready = true;

	level.vd_ui = vd_cls_ui_strings();
	level.vd_classes = vd_cls_build();
	level.vd_general = vd_cls_general_build();
}

vd_cls_ui_strings()
{
	ui = [];
	ui["pick_num"] = "PICK YOUR CLASS  -  class ";
	ui["pick_help"] = "[FIRE] next class   [AIM] back   [USE] pick this class";
	ui["pick_ups"] = "UPGRADES - buy them with points in the shop at every round break:";
	ui["pick_time"] = "zombies ignore you - seconds left: ";
	ui["shop_head"] = "UPGRADE SHOP   -   your points: ";
	ui["shop_cap"] = "CAPSTONE";
	ui["shop_next"] = "NEXT TIER COSTS ";
	ui["shop_cost"] = "COSTS ";
	ui["shop_deal"] = "DEAL OF THE ROUND - 30 off every 100 - COSTS ";
	ui["shop_lock"] = "LOCKED UNTIL ROUND ";
	ui["shop_help"] = "[FIRE] down   [AIM] up   [USE] buy   [MELEE] close   -   closes in ";
	ui["st_max"] = "MAXED OUT - all 3 tiers owned";
	ui["st_owned"] = "ALREADY OWNED";
	ui["st_poor"] = "NOT ENOUGH POINTS";
	ui["st_bought"] = "BOUGHT!";
	ui["st_locked"] = "LOCKED";
	ui["st_wonder"] = "Not for wonder weapons";
	ui["st_noperk"] = "No perks left on this map";
	ui["hud_cap"] = "+ CAPSTONE ACTIVE";
	ui["ab_cd"] = "recharging - seconds: ";
	return ui;
}

// ---------------------------------------------------------------------------
//  Class data
// ---------------------------------------------------------------------------

vd_cls_new( list, id, name, plain, role, good, bad )
{
	c = SpawnStruct();
	c.id = id;
	c.name = name;
	c.plain = plain;
	c.role = role;
	c.good = good;
	c.bad = bad;
	c.tracks = [];
	list[ list.size ] = c;
	return list;
}

vd_cls_track( c, id, plain, text, short )
{
	t = SpawnStruct();
	t.id = id;
	t.plain = plain;
	t.text = text;
	t.short = short;	// HUD label, the tier number follows it
	c.tracks[ c.tracks.size ] = t;
}

// Active ability: double-tap [JUMP], then cd seconds of cooldown.
vd_cls_set_ab( c, id, plain, cd, hud, text )
{
	a = SpawnStruct();
	a.id = id;
	a.plain = plain;
	a.cd = cd;
	a.hud = hud;
	a.text = text;
	c.ab = a;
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

	list = vd_cls_new( list, "vanguard", "VANGUARD", "VANGUARD - tank, fight up close",
		"HOW TO PLAY: stand in the horde - the more zombies close to you, the less they hurt",
		"+ 175 HP, and each zombie within 5 m cuts the damage you take (down to 0.7x)",
		"- you move at 0.9x speed, and guns do 0.75x damage past 25 metres" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "plating", "PLATING", "PLATING: more max HP - 200 / 225 / 250 HP", "PLATING  TIER " );
	vd_cls_track( c, "bruiser", "BRUISER", "BRUISER: knife does 2x / 3x / 4x damage, knife kills heal 10 / 20 / 30 HP", "BRUISER  TIER " );
	vd_cls_track( c, "retaliate", "RETALIATE", "RETALIATE: when a zombie hits you, a shockwave hurts every zombie within 4 m", "RETALIATE  TIER " );
	vd_cls_set_cap( c, "unbreakable", "UNBREAKABLE", "CAPSTONE - UNBREAKABLE: once a round, a hit that would down you leaves you at 1 HP" );
	vd_cls_set_ab( c, "bulwark", "BULWARK", 90, "BULWARK - double-tap [JUMP]", "ABILITY [JUMP x2] BULWARK: take only 0.3x damage for 10 s (every 90 s)" );

	list = vd_cls_new( list, "marksman", "MARKSMAN", "MARKSMAN - aim for the head",
		"HOW TO PLAY: aim for heads with any gun - every headshot kill pays extra points",
		"+ headshots do 1.5x damage, and headshot kills pay +20 points",
		"- body and leg shots only do 0.75x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "deadeye", "DEADEYE", "DEADEYE: headshots do 1.75x / 2x / 2.25x damage", "DEADEYE  TIER " );
	vd_cls_track( c, "bounty", "BOUNTY", "BOUNTY: headshot kills pay +40 / +60 / +80 points", "BOUNTY  TIER " );
	vd_cls_track( c, "collateral", "COLLATERAL", "COLLATERAL: headshot kills explode and hurt zombies within 3.5 m", "COLLATERAL  TIER " );
	vd_cls_set_cap( c, "executioner", "EXECUTIONER", "CAPSTONE - EXECUTIONER: headshots can one-shot a normal zombie (20 out of 100)" );
	vd_cls_set_ab( c, "deadshot", "DEAD SHOT", 90, "DEAD SHOT - double-tap [JUMP]", "ABILITY [JUMP x2] DEAD SHOT: every bullet counts as a headshot for 10 s (every 90 s)" );

	list = vd_cls_new( list, "berserker", "BERSERKER", "BERSERKER - live on the knife",
		"HOW TO PLAY: use your knife - it never gets weaker, even on high rounds",
		"+ knife kills a normal zombie in 5 hits on any round, knife kills heal 15 HP",
		"- guns do 0.8x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "butcher", "BUTCHER", "BUTCHER: knife kills in 4 / 3 / 2 hits instead of 5", "BUTCHER  TIER " );
	vd_cls_track( c, "bloodlust", "BLOODLUST", "BLOODLUST: knife kills heal 25 / 35 / 45 HP and give 1.2x speed for 2 / 3 / 4 s", "BLOODLUST  TIER " );
	vd_cls_track( c, "frenzy", "FRENZY", "FRENZY: knife kills pay +30 / +60 / +90 extra points", "FRENZY  TIER " );
	vd_cls_set_cap( c, "cleave", "CLEAVE", "CAPSTONE - CLEAVE: every knife hit also hits all zombies right next to you" );
	vd_cls_set_ab( c, "rampage", "RAMPAGE", 90, "RAMPAGE - double-tap [JUMP]", "ABILITY [JUMP x2] RAMPAGE: knife one-hits zombies + 1.3x speed for 10 s (every 90 s)" );

	list = vd_cls_new( list, "gunner", "GUNNER", "GUNNER - hold the trigger",
		"HOW TO PLAY: use automatic guns (SMGs, assault rifles, LMGs) and keep firing",
		"+ automatic guns do 1.3x damage, and you get reserve ammo back every 10 s",
		"- pistols, shotguns, snipers and semi-auto guns do 0.75x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "firepower", "FIREPOWER", "FIREPOWER: automatic guns do 1.45x / 1.6x / 1.75x damage", "FIREPOWER  TIER " );
	vd_cls_track( c, "bandolier", "BANDOLIER", "BANDOLIER: every 10 s get back 7 / 11 / 15 out of 100 of your max reserve ammo", "BANDOLIER  TIER " );
	vd_cls_track( c, "piercing", "PIERCING", "PIERCING: 1.2x / 1.4x / 1.6x damage to bosses, elites and bounties", "PIERCING  TIER " );
	vd_cls_set_cap( c, "bottomless", "BOTTOMLESS", "CAPSTONE - BOTTOMLESS: every 15th kill instantly refills your magazine" );
	vd_cls_set_ab( c, "lockdown", "LOCKDOWN", 90, "LOCKDOWN - double-tap [JUMP]", "ABILITY [JUMP x2] LOCKDOWN: endless magazine + 1.25x damage for 12 s (every 90 s)" );

	list = vd_cls_new( list, "demolition", "DEMOLITION", "DEMOLITION - blow it all up",
		"HOW TO PLAY: use grenades and launchers on big groups - you can't hurt yourself",
		"+ explosives do 1.5x damage, never hurt you, and you get +1 grenade every round",
		"- bullets do 0.8x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "blast", "BLAST", "BLAST: explosives do 1.75x / 2x / 2.25x damage", "BLAST  TIER " );
	vd_cls_track( c, "supply", "SUPPLY", "SUPPLY: +2 / +3 / +4 grenades a round (max 4) and launchers refill a bit", "SUPPLY  TIER " );
	vd_cls_track( c, "chain", "CHAIN", "CHAIN: explosive kills explode again 20 / 40 / 60 out of 100 times", "CHAIN  TIER " );
	vd_cls_set_cap( c, "overpressure", "OVERPRESSURE", "CAPSTONE - OVERPRESSURE: explosives get +0.03x stronger every round (max +0.9x)" );
	vd_cls_set_ab( c, "barrage", "BARRAGE", 100, "BARRAGE - double-tap [JUMP]", "ABILITY [JUMP x2] BARRAGE: 6 big explosions rain down where you aim (every 100 s)" );

	list = vd_cls_new( list, "medic", "MEDIC", "MEDIC - keep your partner up",
		"HOW TO PLAY: stay near your partner - your aura heals them and you revive fast",
		"+ free Quick Revive (+1000 points if the map has none), your partner heals near you",
		"- your guns do 0.85x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "aura", "AURA", "AURA: partner heals 5 / 8 / 11 HP a second within 11 / 13 / 15 m of you", "AURA  TIER " );
	vd_cls_track( c, "rescuer", "RESCUER", "RESCUER: reviving pays +150 / +300 / +450 and zombies ignore you both 2 / 4 / 6 s", "RESCUER  TIER " );
	vd_cls_track( c, "secondwind", "SECOND WIND", "SECOND WIND: get up by yourself once, recharges every 9 / 6 / 3 rounds", "SECOND WIND  TIER " );
	vd_cls_set_cap( c, "lazarus", "LAZARUS", "CAPSTONE - LAZARUS: once a round, your downed partner gets back up after 6 s" );
	vd_cls_set_ab( c, "sanctuary", "SANCTUARY", 150, "SANCTUARY - double-tap [JUMP]", "ABILITY [JUMP x2] SANCTUARY: revive your partner anywhere, full heal both (every 150 s)" );

	list = vd_cls_new( list, "banker", "BANKER", "BANKER - farm the points",
		"HOW TO PLAY: earn more points than anyone and buy the big upgrades first",
		"+ start with +1000 points and earn 1.2x points from everything",
		"- going down loses 10 out of 100 of your points, guns do 0.9x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "interest", "INTEREST", "INTEREST: earn 1.3x / 1.4x / 1.5x points", "INTEREST  TIER " );
	vd_cls_track( c, "payday", "PAYDAY", "PAYDAY: each round start, get 15 / 30 / 45 x the round number in points", "PAYDAY  TIER " );
	vd_cls_track( c, "salvage", "SALVAGE", "SALVAGE: kills drop power-ups 1.5 / 3 / 4.5 out of 100 times (max 3 a round)", "SALVAGE  TIER " );
	vd_cls_set_cap( c, "dividends", "DIVIDENDS", "CAPSTONE - DIVIDENDS: your partner also gets 0.2x of every point you earn" );
	vd_cls_set_ab( c, "buyout", "BUYOUT", 120, "BUYOUT - double-tap [JUMP]", "ABILITY [JUMP x2] BUYOUT: a random power-up drops in front of you (every 120 s)" );

	list = vd_cls_new( list, "skirmisher", "SKIRMISHER", "SKIRMISHER - never stop moving",
		"HOW TO PLAY: keep running and train them - you are fast but you can't take hits",
		"+ you move 1.15x faster, and upgrades let you dodge hits",
		"- only 90 max HP, and you take 1.15x damage" );
	c = list[ list.size - 1 ];
	vd_cls_track( c, "stride", "STRIDE", "STRIDE: move 1.2x / 1.25x / 1.3x faster", "STRIDE  TIER " );
	vd_cls_track( c, "dodge", "DODGE", "DODGE: a zombie hit does nothing 10 / 20 / 30 out of 100 times", "DODGE  TIER " );
	vd_cls_track( c, "adrenaline", "ADRENALINE", "ADRENALINE: when a zombie hits you, run 1.3x faster for 2 / 3 / 4 seconds", "ADRENALINE  TIER " );
	vd_cls_set_cap( c, "afterimage", "AFTERIMAGE", "CAPSTONE - AFTERIMAGE: when nearly dead, zombies lose you for 3 s (every 45 s)" );
	vd_cls_set_ab( c, "vanish", "VANISH", 75, "VANISH - double-tap [JUMP]", "ABILITY [JUMP x2] VANISH: zombies lose you + 1.5x speed for 5 s (every 75 s)" );

	list = scripts\sp\zom\vd_classes2::vd_c2_build( list );
	return list;
}

vd_cls_general_build()
{
	g = [];
	g[0] = SpawnStruct();
	g[0].id = "ammo";
	g[0].plain = "AMMO REFILL";
	g[0].text = "AMMO: refill the gun in your hands";
	g[0].short = "AMMO REFILL";
	g[1] = SpawnStruct();
	g[1].id = "perk";
	g[1].plain = "RANDOM PERK";
	g[1].text = "PERK: a random perk you do not have yet";
	g[1].short = "RANDOM PERK";
	g[2] = SpawnStruct();
	g[2].id = "slot";
	g[2].plain = "3RD GUN SLOT";
	g[2].text = "3RD GUN SLOT: carry 3 guns for the rest of the game";
	g[2].short = "3RD GUN SLOT";
	g[3] = SpawnStruct();
	g[3].id = "perkslot";
	g[3].plain = "PERK SLOT";
	g[3].text = "PERK SLOT: buy one more perk from the machines, past the limit of 4";
	g[3].short = "PERK SLOT";
	g[4] = SpawnStruct();
	g[4].id = "bonus";
	g[4].plain = "BONUS PERK";
	g[4].text = "BONUS PERK, you never lose it: 1st STAMIN-UP, 2nd PHD FLOPPER (no self damage)";
	g[4].short = "BONUS PERK";
	g[5] = SpawnStruct();
	g[5].id = "buddy";
	g[5].plain = "GUN BUDDY";
	g[5].text = "GUN BUDDY: a floating gun that shoots zombies for you. Buy again for a bigger gun (4 levels)";
	g[5].short = "GUN BUDDY";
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
	vd_cls_dvar_default( "vd_class_time", "60" );
	vd_cls_dvar_default( "vd_shop_time", "20" );
	vd_cls_dvar_default( "vd_ab_cd", "1" );
	vd_cls_dvar_default( "vd_ab_ready", "0" );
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
	level.vd_tier_costs = array( 750, 2000, 4500 );
	level.vd_tier_costs_strong = array( 1250, 3000, 6500 );
	level.vd_strong_tracks = array( "plating", "deadeye", "collateral", "butcher", "firepower", "blast", "chain", "secondwind", "interest", "dodge", "overclock", "heat", "loaded", "rewind" );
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

	self scripts\sp\zom\vd_arena::vd_ar_ask();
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
//  explosive, rifle (same rules as vd_guns.gsc, which calls the starting
//  pistol a wonder weapon)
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
			// 0 = never in the box. Every map lists the starting pistol that way.
			if ( level.limited_weapons[ keys[i] ] > 0 && IsSubStr( w, keys[i] ) )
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
	self.vd_perk_slots = 0;
	self.vd_bonus_perks = [];
	self thread scripts\sp\zom\vd_perks::vd_pk_watch();
	self.vd_ab_ready_at = 0;
	self.vd_ab_until = 0;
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

	self scripts\sp\zom\vd_classes2::vd_c2_apply();

	self.overridePlayerDamage = ::vd_cls_player_damage;
	self thread vd_cls_health_watch();
	self thread vd_cls_speed_watch();
	self thread vd_cls_revive_watch();
	self thread vd_cls_lazarus_watch();
	self thread vd_cls_bonus_watch();
	self thread vd_cls_hud();
	self thread vd_cls_ability_watch();
	self thread vd_cls_ability_hud();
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
	if ( IsDefined( self.vd_bd_rank ) )
	{
		total += self.vd_bd_rank;	// bosses get tougher with a gun buddy too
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
	if ( attacker vd_cls_ab_on( "marksman" ) && vd_cls_bullet_mod( meansofdeath ) )
	{
		head = true;	// DEAD SHOT
	}
	special = vd_cls_special( self );
	mult = attacker vd_cls_out_mult( self, meansofdeath, weapon, head, special );
	if ( attacker vd_cls_ab_on( "gunner" ) && meansofdeath != "MOD_MELEE" )
	{
		mult *= 1.25;	// LOCKDOWN
	}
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
		if ( attacker vd_cls_ab_on( "berserker" ) && !special )
		{
			damage = self.health + 10;	// RAMPAGE
		}
		if ( attacker vd_cls_has_cap() )
		{
			attacker thread vd_cls_cleave( self, damage );
		}
	}

	// Marksman capstone.
	if ( head && !special && vd_cls_bullet_mod( meansofdeath ) && attacker vd_cls_is( "marksman" ) && attacker vd_cls_has_cap() && RandomInt( 100 ) < 20 )
	{
		damage = self.health + 10;
	}

	attacker scripts\sp\zom\vd_classes2::vd_c2_on_hit( self, vd_cls_bullet_mod( meansofdeath ) );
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
	return self scripts\sp\zom\vd_classes2::vd_c2_out_mult( bullet, melee );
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
			if ( rank > 0 && vd_cls_explosive_mod( mod ) && RandomInt( 100 ) < 20 * rank )
			{
				wait 0.15;
				PlayFX( level._effect["def_explosion"], origin );
				self vd_cls_blast( origin, 160, level.zombie_health * 0.5 );
			}
			break;

		case "banker":
			self vd_cls_salvage( origin );
			break;

		default:
			self scripts\sp\zom\vd_classes2::vd_c2_on_kill();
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
	if ( level.vd_salvage_count >= 3 || RandomInt( 1000 ) >= 15 * rank )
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
	if ( zombie_hit && self vd_cls_is( "skirmisher" ) && RandomInt( 100 ) < 10 * self vd_cls_rank( "dodge" ) )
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
		result = self scripts\sp\zom\vd_classes2::vd_c2_paradox( result );
		if ( zombie_hit )
		{
			self thread scripts\sp\zom\vd_classes2::vd_c2_hurt();
			self thread vd_cls_on_hit();
			if ( IsDefined( eAttacker.vd_fiend ) && eAttacker.vd_fiend == "thief" )
			{
				self scripts\sp\zom\vd_fiends::vd_fd_steal( eAttacker );
			}
		}
	}
	return result;
}

vd_cls_in_mult()
{
	mult = self vd_cls_in_mult_base();
	if ( self vd_cls_ab_on( "vanguard" ) )
	{
		mult *= 0.3;
	}
	return mult;
}

vd_cls_in_mult_base()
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
				self.vd_retal_next = GetTime() + 1000;
				self vd_cls_blast( self.origin, 170, level.zombie_health * 0.2 * rank );
			}
			break;

		case "skirmisher":
			rank = self vd_cls_rank( "adrenaline" );
			if ( rank > 0 )
			{
				self vd_cls_burst( 1.3, 1 + rank );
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
//  Active ability: double-tap [JUMP] (two presses within 0.35 s)
// ---------------------------------------------------------------------------

vd_cls_ab_on( id )
{
	return IsDefined( self.vd_class ) && self.vd_class == id && IsDefined( self.vd_ab_until ) && GetTime() < self.vd_ab_until;
}

vd_cls_ability_watch()
{
	self endon( "disconnect" );
	last_press = -10000;
	was = false;
	for ( ;; )
	{
		wait 0.05;
		if ( GetDvarInt( "vd_ab_ready" ) == 1 )
		{
			SetDvar( "vd_ab_ready", "0" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				players[i].vd_ab_ready_at = 0;
			}
		}
		now = self JumpButtonPressed();
		if ( now && !was && !is_true( self.vd_menu_open ) && self vd_cls_playing() )
		{
			if ( GetTime() - last_press < 350 )
			{
				last_press = -10000;
				self vd_cls_ability_try();
			}
			else
			{
				last_press = GetTime();
			}
		}
		was = now;
	}
}

vd_cls_ability_try()
{
	a = self.vd_kit.ab;
	if ( GetTime() < self.vd_ab_ready_at )
	{
		left = int( ( self.vd_ab_ready_at - GetTime() ) / 1000 ) + 1;
		self iPrintLn( "^1" + a.plain + "^7 recharging: " + left + " s" );
		return;
	}
	scale = vd_cls_clamp( GetDvarFloat( "vd_ab_cd" ), 0.1, 10 );
	self.vd_ab_ready_at = GetTime() + int( a.cd * scale * self scripts\sp\zom\vd_classes2::vd_c2_cooldown() * 1000 );
	self playlocalsound( "zmb_cha_ching" );
	self iPrintLnBold( "^3" + a.plain + "!" );
	self thread vd_cls_ability_fire();
}

vd_cls_ability_fire()
{
	self endon( "disconnect" );
	switch ( self.vd_class )
	{
		case "vanguard":
		case "marksman":
			self.vd_ab_until = GetTime() + 10000;
			break;
		case "berserker":
			self.vd_ab_until = GetTime() + 10000;
			self vd_cls_burst( 1.3, 10 );
			break;
		case "gunner":
			self.vd_ab_until = GetTime() + 12000;
			while ( GetTime() < self.vd_ab_until )
			{
				w = self GetCurrentWeapon();
				type = vd_cls_gun_type( w );
				if ( type != "none" && type != "wonder" && type != "melee" )
				{
					self SetWeaponAmmoClip( w, WeaponClipSize( w ) );
				}
				wait 0.1;
			}
			break;
		case "demolition":
			self vd_cls_barrage();
			break;
		case "medic":
			self vd_cls_sanctuary();
			break;
		case "banker":
			self vd_cls_buyout();
			break;
		case "skirmisher":
			self.vd_ab_until = GetTime() + 5000;
			self vd_cls_burst( 1.5, 5 );
			self thread vd_cls_ignore_for( 5 );
			break;
		default:
			self scripts\sp\zom\vd_classes2::vd_c2_ability();
			break;
	}
}

// Demolition: 6 explosions around the spot you aim at. Never hurts players.
vd_cls_barrage()
{
	self endon( "disconnect" );
	eye = self GetEye();
	fwd = AnglesToForward( self GetPlayerAngles() );
	trace = BulletTrace( eye, eye + fwd * 3000, false, self );
	spot = trace["position"];
	for ( i = 0; i < 6; i++ )
	{
		p = spot + ( RandomIntRange( -150, 150 ), RandomIntRange( -150, 150 ), 0 );
		PlayFX( level._effect["def_explosion"], p );
		self vd_cls_blast( p, 220, level.zombie_health * 1.5 );
		wait 0.3;
	}
}

// Medic: revive the downed partner wherever they are, full heal everyone.
vd_cls_sanctuary()
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( p.sessionstate != "playing" )
		{
			continue;
		}
		if ( p maps\_laststand::player_is_in_laststand() )
		{
			p maps\_laststand::auto_revive( self );
		}
		else
		{
			p.health = p.maxhealth;
		}
		p thread vd_cls_ignore_for( 3 );
	}
}

// Banker: a random power-up in front of you.
vd_cls_buyout()
{
	if ( !IsDefined( level.zombie_include_powerups ) || level.zombie_include_powerups.size == 0 )
	{
		self.vd_ab_ready_at = 0;
		self iPrintLn( "No power-ups on this map" );
		return;
	}
	fwd = AnglesToForward( self GetPlayerAngles() );
	spot = self.origin + ( fwd[0] * 80, fwd[1] * 80, 0 );
	name = maps\_zombiemode_powerups::get_valid_powerup();
	level thread maps\_zombiemode_powerups::specific_powerup_drop( name, spot );
}

// Under the class HUD: ability name (green = ready) + cooldown while it runs.
vd_cls_ability_hud()
{
	self endon( "disconnect" );
	while ( !IsDefined( self.vd_hud ) )
	{
		wait 0.5;
	}
	name = undefined;
	cd = undefined;
	for ( ;; )
	{
		wait 0.25;
		left = 0;
		if ( GetTime() < self.vd_ab_ready_at )
		{
			left = int( ( self.vd_ab_ready_at - GetTime() ) / 1000 ) + 1;
		}
		open = is_true( self.vd_menu_open );

		// Destroyed, not hidden: invisible elements use up the 31 as well.
		if ( IsDefined( cd ) && ( open || left == 0 ) )
		{
			cd Destroy();
			cd = undefined;
		}
		if ( open )
		{
			if ( IsDefined( name ) )
			{
				name Destroy();
				name = undefined;
			}
			continue;
		}
		if ( !IsDefined( name ) )
		{
			name = self vd_cls_hud_text( -12, 104, 1.3, ( 0.4, 1, 0.4 ) );
			name SetText( self.vd_kit.ab.hud );
		}
		if ( left == 0 )
		{
			name.color = ( 0.4, 1, 0.4 );
			continue;
		}
		name.color = ( 0.6, 0.6, 0.6 );
		if ( !IsDefined( cd ) )
		{
			cd = self vd_cls_hud_text( -12, 122, 1.2, ( 0.7, 0.7, 0.7 ) );
			cd.label = level.vd_ui["ab_cd"];
		}
		cd SetValue( left );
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
	bg.alpha = 0.92;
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
	self notify( "vd_kit_hud" );	// the class HUD makes room for the menu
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
	// 14 elements. BO1 shows about 31 HUD elements per player in total.
	huds["bg"] = self vd_cls_box( 12, 720, 336 );
	huds["num"] = self vd_cls_text( -132, 1.4, ( 0.8, 0.8, 0.8 ) );
	huds["num"].label = level.vd_ui["pick_num"];
	huds["name"] = self vd_cls_text( -106, 2.4, ( 1, 0.8, 0.2 ) );
	huds["role"] = self vd_cls_text( -78, 1.35, ( 1, 1, 1 ) );
	huds["good"] = self vd_cls_text( -56, 1.35, ( 0.4, 1, 0.4 ) );
	huds["bad"] = self vd_cls_text( -36, 1.35, ( 1, 0.45, 0.45 ) );
	huds["ups"] = self vd_cls_text( -6, 1.2, ( 0.6, 0.6, 0.6 ) );
	huds["ups"] SetText( level.vd_ui["pick_ups"] );
	huds["t0"] = self vd_cls_text( 14, 1.3, ( 0.5, 0.8, 1 ) );
	huds["t1"] = self vd_cls_text( 32, 1.3, ( 0.5, 0.8, 1 ) );
	huds["t2"] = self vd_cls_text( 50, 1.3, ( 0.5, 0.8, 1 ) );
	huds["cap"] = self vd_cls_text( 72, 1.3, ( 1, 0.6, 1 ) );
	huds["ab"] = self vd_cls_text( 96, 1.3, ( 1, 0.6, 0.2 ) );
	huds["help"] = self vd_cls_text( 124, 1.4, ( 1, 1, 1 ) );
	huds["help"] SetText( level.vd_ui["pick_help"] );
	huds["time"] = self vd_cls_text( 148, 1.3, ( 1, 0.8, 0.2 ) );
	huds["time"].label = level.vd_ui["pick_time"];
	return huds;
}

vd_cls_picker_show( huds, c, index )
{
	huds["num"] SetValue( index + 1 );
	huds["name"] SetText( c.name );
	huds["role"] SetText( c.role );
	huds["good"] SetText( c.good );
	huds["bad"] SetText( c.bad );
	huds["t0"] SetText( c.tracks[0].text );
	huds["t1"] SetText( c.tracks[1].text );
	huds["t2"] SetText( c.tracks[2].text );
	huds["cap"] SetText( c.cap.text );
	huds["ab"] SetText( c.ab.text );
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

// Damage and survival tracks cost more than the others.
vd_cls_tier_cost( id, rank )
{
	for ( i = 0; i < level.vd_strong_tracks.size; i++ )
	{
		if ( level.vd_strong_tracks[i] == id )
		{
			return level.vd_tier_costs_strong[ rank ];
		}
	}
	return level.vd_tier_costs[ rank ];
}

// One random thing that is open to this player is 30% off in this break.
vd_cls_pick_deal( items )
{
	self.vd_deal = undefined;
	open = [];
	for ( i = 0; i < items.size; i++ )
	{
		self vd_cls_item_status( items[i] );
		if ( items[i].state == "ok" && items[i].kind != "ammo" )
		{
			open[ open.size ] = items[i].ref.plain;
		}
	}
	if ( open.size > 0 )
	{
		self.vd_deal = open[ RandomInt( open.size ) ];
	}
}

vd_cls_can_buy_any( items )
{
	for ( i = 0; i < items.size; i++ )
	{
		self vd_cls_item_status( items[i] );
		if ( items[i].state == "ok" && self.score >= items[i].cost )
		{
			return true;
		}
	}
	return false;
}

// Fills it.cost, it.round (unlock round), it.deal, it.state:
// "ok", "max", "owned", "locked", "wonder", "noperk"
vd_cls_item_status( it )
{
	it.cost = 0;
	it.round = 0;
	it.deal = false;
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
			it.cost = int( vd_cls_tier_cost( it.ref.id, rank ) * vd_cls_cost_scale() / 10 ) * 10;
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
			type = vd_cls_gun_type( self.vd_shop_gun );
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
		case "perkslot":
			if ( self.vd_perk_slots >= scripts\sp\zom\vd_perks::vd_pk_max_slots() )
			{
				it.state = "owned";
				return;
			}
			it.cost = 3000 + 2000 * self.vd_perk_slots;
			it.round = 5;
			break;
		case "bonus":
			if ( !IsDefined( self scripts\sp\zom\vd_perks::vd_pk_next_bonus() ) )
			{
				it.state = "owned";
				return;
			}
			it.cost = 5000 + 3000 * self.vd_bonus_perks.size;
			it.round = 10;
			break;
		case "buddy":
			if ( !is_true( level.vd_bd_ready ) || !IsDefined( self.vd_bd_rank ) || self.vd_bd_rank >= scripts\sp\zom\vd_buddy::vd_bd_max() )
			{
				it.state = "owned";
				return;
			}
			costs = array( 2500, 5000, 9000, 14000 );
			rounds = array( 3, 8, 14, 20 );
			it.cost = costs[ self.vd_bd_rank ];
			it.round = rounds[ self.vd_bd_rank ];
			break;
	}
	it.deal = IsDefined( self.vd_deal ) && self.vd_deal == it.ref.plain;
	if ( it.deal )
	{
		it.cost = int( it.cost * 0.7 / 10 ) * 10;
	}
	if ( it.state == "ok" && level.round_number < it.round )
	{
		it.state = "locked";
	}
}

// The round-break shop: a scrolling list, the selected row in big yellow
// between its neighbours. White = you can buy it now, red = not enough
// points, grey = locked or done. Details of the selected row show underneath.
vd_cls_shop()
{
	self endon( "disconnect" );
	timeout = vd_cls_clamp( GetDvarFloat( "vd_shop_time" ), 5, 120 );
	items = self vd_cls_shop_items();
	self.vd_shop_gun = self vd_cls_held_gun();	// before the menu puts it away
	self vd_cls_pick_deal( items );
	if ( !self vd_cls_can_buy_any( items ) )
	{
		self iPrintLn( "^3SHOP^7 stays closed: nothing you can afford yet" );
		return;
	}
	huds = self vd_cls_shop_create();
	self vd_cls_menu_enter();

	index = self vd_cls_shop_first( items );
	dirty = true;
	flash = undefined;
	flash_end = 0;
	elapsed = 0;
	shown_score = -1;
	while ( elapsed < timeout && self vd_cls_playing() )
	{
		if ( self.score != shown_score )
		{
			shown_score = self.score;
			huds["head"] SetValue( self.score );
			dirty = true;
		}
		if ( flash_end > 0 && elapsed >= flash_end )
		{
			dirty = true;	// "BOUGHT!" gives way to the next price
		}
		if ( dirty )
		{
			flash_end = 0;
			if ( IsDefined( flash ) )
			{
				flash_end = elapsed + 1.5;
			}
			huds = self vd_cls_shop_show( huds, items, index, flash );
			dirty = false;
			flash = undefined;
		}
		huds["help"] SetValue( int( timeout - elapsed + 0.99 ) );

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

// The gun in hand, or the first one carried in the middle of a weapon switch.
// Inside a menu this would be "none", because the weapons are put away.
vd_cls_held_gun()
{
	w = self GetCurrentWeapon();
	guns = self GetWeaponsListPrimaries();
	if ( w == "none" && guns.size > 0 )
	{
		return guns[0];
	}
	return w;
}

// Start the cursor on the first thing the player can buy right now.
vd_cls_shop_first( items )
{
	for ( i = 0; i < items.size; i++ )
	{
		self vd_cls_item_status( items[i] );
		if ( items[i].state == "ok" && self.score >= items[i].cost )
		{
			return i;
		}
	}
	return 0;
}

// 8 elements at most (4 here, 3 rows, 1 status line). BO1 shows 31 HUD
// elements per player and silently drops the rest. The stock HUD (12), 5
// perks, the zombie counter with a boss (3), a mutator (1) and a challenge
// (2) leave exactly 8 while the class HUD is hidden.
vd_cls_shop_create()
{
	huds = [];
	huds["bg"] = self vd_cls_box( -22, 560, 230 );
	huds["head"] = self vd_cls_text( -115, 1.6, ( 1, 0.85, 0.2 ) );
	huds["head"].label = level.vd_ui["shop_head"];
	huds["desc"] = self vd_cls_text( 12, 1.3, ( 0.5, 0.8, 1 ) );
	huds["help"] = self vd_cls_text( 74, 1.25, ( 1, 1, 1 ) );
	huds["help"].label = level.vd_ui["shop_help"];
	return huds;
}

// One list row: name, plus the owned tier for a class track.
vd_cls_shop_row( it, y, selected )
{
	scale = 1.4;
	color = ( 1, 1, 1 );
	if ( selected )
	{
		scale = 2;
		color = ( 1, 0.85, 0.2 );
	}
	else if ( it.state != "ok" )
	{
		color = ( 0.5, 0.5, 0.5 );
	}
	else if ( self.score < it.cost )
	{
		color = ( 1, 0.45, 0.45 );
	}

	row = self vd_cls_text( y, scale, color );
	if ( it.kind == "track" )
	{
		row.label = it.ref.short;	// "PLATING  TIER " + owned tier
		row SetValue( self vd_cls_rank( it.ref.id ) );
	}
	else if ( it.kind == "cap" )
	{
		row SetText( level.vd_ui["shop_cap"] );
	}
	else
	{
		row SetText( it.ref.short );
	}
	return row;
}

// The line under the description: the flash text, the price, or why not.
vd_cls_shop_status( it, flash )
{
	line = self vd_cls_text( 40, 1.5, ( 0.4, 1, 0.4 ) );
	if ( IsDefined( flash ) )
	{
		line SetText( flash );
		return line;
	}
	switch ( it.state )
	{
		case "ok":
			line.label = level.vd_ui["shop_cost"];
			if ( it.kind == "track" )
			{
				line.label = level.vd_ui["shop_next"];
			}
			if ( it.deal )
			{
				line.label = level.vd_ui["shop_deal"];
			}
			line.color = ( 1, 1, 1 );
			if ( self.score < it.cost )
			{
				line.color = ( 1, 0.45, 0.45 );
			}
			line SetValue( it.cost );
			break;
		case "locked":
			line.color = ( 1, 0.45, 0.45 );
			line.label = level.vd_ui["shop_lock"];
			line SetValue( it.round );
			break;
		case "max":
			line SetText( level.vd_ui["st_max"] );
			break;
		case "owned":
			line SetText( level.vd_ui["st_owned"] );
			break;
		case "wonder":
			line SetText( level.vd_ui["st_wonder"] );
			break;
		case "noperk":
			line SetText( level.vd_ui["st_noperk"] );
			break;
	}
	return line;
}

// Redraws rows and status line. They are made anew, because one element can
// hold text or a label with a number, not switch between them cleanly.
vd_cls_shop_show( huds, items, index, flash )
{
	for ( i = 0; i < items.size; i++ )
	{
		self vd_cls_item_status( items[i] );
	}
	old = [];
	for ( i = 0; i < 4; i++ )
	{
		if ( IsDefined( huds[ "line" + i ] ) )
		{
			old[ old.size ] = huds[ "line" + i ];
		}
	}
	vd_cls_destroy_all( old );

	it = items[ index ];
	above = items[ ( index + items.size - 1 ) % items.size ];
	below = items[ ( index + 1 ) % items.size ];
	huds["line0"] = self vd_cls_shop_row( above, -82, false );
	huds["line1"] = self vd_cls_shop_row( it, -54, true );
	huds["line2"] = self vd_cls_shop_row( below, -26, false );
	huds["line3"] = self vd_cls_shop_status( it, flash );
	huds["desc"] SetText( it.ref.text );

	if ( it.state == "ok" )
	{
		self vd_cls_feed( "^3" + it.ref.plain + "^7 - " + it.cost + " points" );
	}
	else
	{
		self vd_cls_feed( "^3" + it.ref.plain + "^7 - " + it.state );
	}
	return huds;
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
	if ( it.deal )
	{
		self.vd_deal = undefined;
	}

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
			w = self.vd_shop_gun;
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
		case "perkslot":
			self.vd_perk_slots++;	// vd_perks.gsc lets the machines sell it
			self iPrintLnBold( "^3PERK SLOT^7 - the perk machines sell you one more" );
			break;
		case "bonus":
			self scripts\sp\zom\vd_perks::vd_pk_give_bonus();
			break;
		case "buddy":
			self scripts\sp\zom\vd_buddy::vd_bd_upgrade();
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

// 4 elements (+1 once the capstone is owned): BO1 shows about 31 HUD
// elements per player in total, shared with the stock HUD. Gone while a
// menu is open, so that the menu fits.
vd_cls_hud()
{
	self endon( "disconnect" );
	if ( IsDefined( self.vd_hud ) )
	{
		return;
	}
	self.vd_hud = [];
	for ( ;; )
	{
		if ( is_true( self.vd_menu_open ) )
		{
			vd_cls_destroy_all( self.vd_hud );
			self.vd_hud = [];
		}
		else
		{
			self vd_cls_hud_update();
		}
		self waittill( "vd_kit_hud" );
	}
}

vd_cls_hud_update()
{
	c = self.vd_kit;
	if ( !IsDefined( self.vd_hud["name"] ) )
	{
		self.vd_hud["name"] = self vd_cls_hud_text( -12, 10, 1.6, ( 1, 0.8, 0.2 ) );
		self.vd_hud["name"] SetText( c.name );
		for ( i = 0; i < c.tracks.size; i++ )
		{
			self.vd_hud[ "t" + i ] = self vd_cls_hud_text( -12, 32 + 16 * i, 1.2, ( 0.5, 0.8, 1 ) );
			self.vd_hud[ "t" + i ].label = c.tracks[i].short;
		}
	}
	for ( i = 0; i < c.tracks.size; i++ )
	{
		rank = self vd_cls_rank( c.tracks[i].id );
		self.vd_hud[ "t" + i ] SetValue( rank );
		self.vd_hud[ "t" + i ].alpha = 1;
		if ( rank <= 0 )
		{
			self.vd_hud[ "t" + i ].alpha = 0.45;
		}
	}
	if ( self vd_cls_has_cap() && !IsDefined( self.vd_hud["cap"] ) )
	{
		self.vd_hud["cap"] = self vd_cls_hud_text( -12, 82, 1.2, ( 1, 0.6, 1 ) );
		self.vd_hud["cap"] SetText( level.vd_ui["hud_cap"] );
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
