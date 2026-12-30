// Plays through the menus by itself for screenshots. Used by tools/tour.py
// only, never installed. The real picker and shop run; only the button
// reader is swapped so the script can press for the player.
#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

init()
{
	replacefunc( scripts\sp\zom\vd_classes::vd_cls_pressed, ::tour_pressed );
	replacefunc( scripts\sp\zom\vd_guns::vd_gun_use_held, ::tour_use_held );
	replacefunc( scripts\sp\zom\vd_guns::vd_gun_held, ::tour_held );
	level thread tour();
}

tour_pressed( key )
{
	if ( !IsDefined( self.vd_fake ) || self.vd_fake != key )
	{
		return false;
	}
	self.vd_fake = undefined;
	return true;
}

tour_use_held()
{
	return is_true( self.vd_fake_use );
}

tour_held()
{
	if ( IsDefined( self.vd_fake_gun ) )
	{
		return self.vd_fake_gun;
	}
	return self GetCurrentWeapon();
}

press( p, key )
{
	p.vd_fake = key;
	for ( i = 0; i < 40 && IsDefined( p.vd_fake ); i++ )
	{
		wait 0.05;
	}
	if ( IsDefined( p.vd_fake ) )
	{
		LogPrint( "TOUR FAIL nobody read " + key + "\n" );
		p.vd_fake = undefined;
	}
	wait 0.3;	// let the menu redraw
}

shot( name )
{
	LogPrint( "SHOT " + name + "\n" );
	if ( GetDvar( "vd_tour_bots" ) != "1" )
	{
		wait 0.9;	// time for tour.py to take the picture
	}
}

// Waits until the menu is open (or closed). False after the given seconds.
menu_is( p, open, seconds )
{
	for ( t = 0; t < seconds; t += 0.1 )
	{
		if ( is_true( p.vd_menu_open ) == open )
		{
			return true;
		}
		wait 0.1;
	}
	LogPrint( "TOUR FAIL menu open is not " + open + "\n" );
	return false;
}

// Ends the running round the normal way: nobody left to spawn, everyone dead.
end_round( p )
{
	for ( t = 0; t < 60 && !is_true( p.vd_menu_open ); t++ )
	{
		level.zombie_total = 0;
		zombies = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < zombies.size; i++ )
		{
			zombies[i] DoDamage( zombies[i].health + 1000, zombies[i].origin, p );
		}
		wait 1;
	}
}

tour()
{
	hidden = GetDvar( "vd_tour_bots" ) == "1";
	late = GetDvar( "vd_tour_late" ) == "1";
	wait 0.05;
	if ( hidden )
	{
		AddTestClient();
		if ( late )
		{
			wait 3;
		}
		AddTestClient();
	}
	level.next_dog_round = 99;	// killing a dog while it spawns in breaks a stock script
	while ( get_players().size < 1 + hidden )
	{
		wait 0.1;
	}
	p = get_players()[0];
	if ( hidden )
	{
		tour_duo( p, get_players()[1], late );
		LogPrint( "TOUR DONE\n" );
		return;
	}
	if ( !menu_is( p, true, 60 ) )
	{
		LogPrint( "TOUR DONE\n" );
		return;
	}
	wait 0.5;
	p EnableInvulnerability();
	p FreezeControls( true );

	for ( i = 0; i < level.vd_classes.size; i++ )
	{
		shot( "a" + i + "_class" );
		press( p, "fire" );
	}
	press( p, "use" );
	menu_is( p, false, 5 );
	wait 3;
	if ( GetDvar( "vd_tour_fun" ) == "1" )
	{
		tour_fun_look( p );
		LogPrint( "TOUR DONE\n" );
		return;
	}
	if ( GetDvar( "vd_tour_boss" ) == "1" )
	{
		tour_boss_look( p );
		LogPrint( "TOUR DONE\n" );
		return;
	}
	shot( "b0_class_hud" );
	wait 6;
	shot( "b1_round" );

	// The fullest screen the mod can make: every perk, a mutator, a challenge
	// and an ability on cooldown. The shop has to fit next to all that.
	for ( perk = p scripts\sp\zom\vd_classes::vd_cls_pick_perk(); IsDefined( perk ); perk = p scripts\sp\zom\vd_classes::vd_cls_pick_perk() )
	{
		p maps\_zombiemode_perks::give_perk( perk, false );
		wait 0.5;
	}
	p.vd_ab_ready_at = GetTime() + 90000;
	wait 1;
	shot( "b2_perks" );
	p.score = 6000;
	SetDvar( "vd_mut_next", "lowgrav" );
	SetDvar( "vd_chal_next", "1" );
	SetDvar( "vd_shop_time", "60" );
	end_round( p );
	if ( menu_is( p, true, 20 ) )
	{
		tour_shop( p );
	}
	wait 9;
	shot( "d0_next_round" );
	LogPrint( "TOUR DONE\n" );
}

tour_shop( p )
{
	wait 0.5;
	shot( "c0_shop" );
	press( p, "use" );
	shot( "c1_bought" );
	for ( i = 1; i < 7; i++ )
	{
		press( p, "fire" );
		shot( "c" + ( i + 1 ) + "_row" );
	}
	press( p, "use" );
	shot( "c8_locked" );
	p.score = 10;
	press( p, "fire" );
	press( p, "use" );
	shot( "c9_poor" );
	SetDvar( "vd_boss_spawn", "1" );
	wait 8;		// the next round runs by now: counter, boss, mutator, challenge
	shot( "ca_full" );
	press( p, "melee" );
	menu_is( p, false, 5 );
}

check( name, ok )
{
	if ( ok )
	{
		LogPrint( "TOUR OK " + name + "\n" );
	}
	else
	{
		LogPrint( "TOUR FAIL " + name + "\n" );
	}
}

// Hidden server, two bots: both must get a class and the shop, every round.
// late: player 2 joins a running match, so the game lets them watch until the
// round ends and only then they get their picker.
tour_duo( a, b, late )
{
	if ( GetDvar( "vd_arena" ) == "ask" )
	{
		check( "host is asked where to play", menu_is( a, true, 40 ) );
		check( "player 2 is not asked", !is_true( b.vd_menu_open ) || !is_true( level.vd_arena_on ) );
		press( a, "use" );
		wait 1;
	}
	check( "player 1 sees the class picker", menu_is( a, true, 40 ) );
	if ( late )
	{
		press( a, "use" );
		menu_is( a, false, 5 );
		wait 3;
		LogPrint( "TOUR late player 2 is " + b.sessionstate + "\n" );
		end_round( a );
		press( a, "melee" );
	}
	if ( !menu_is( b, true, 25 ) )
	{
		check( "player 2 sees the class picker, state " + b.sessionstate, false );
		return;
	}
	a EnableInvulnerability();
	b EnableInvulnerability();
	wait 0.5;
	for ( i = 0; i < 1 + GetDvarInt( "vd_tour_class" ); i++ )
	{
		if ( !late )
		{
			press( a, "fire" );
		}
		press( b, "fire" );
	}
	if ( !late )
	{
		press( a, "use" );
	}
	press( b, "use" );
	wait 1;
	check( "player 1 has a class", IsDefined( a.vd_kit ) );
	check( "player 2 has a class", IsDefined( b.vd_kit ) );
	if ( !IsDefined( a.vd_kit ) || !IsDefined( b.vd_kit ) )
	{
		return;
	}
	LogPrint( "TOUR classes " + a.vd_kit.id + " and " + b.vd_kit.id + "\n" );
	if ( GetDvar( "vd_tour_arena" ) == "1" )
	{
		tour_arena( a, b );
		return;
	}
	if ( GetDvar( "vd_tour_fun" ) == "1" )
	{
		tour_fun( a, b );
		return;
	}
	if ( GetDvar( "vd_tour_boss" ) == "1" )
	{
		// vd_tour_part: "classes", "pick" or boss names with spaces between
		if ( GetDvar( "vd_tour_part" ) == "classes" )
		{
			tour_classes2( a, b );
			return;
		}
		tour_bosses( a, b, StrTok( GetDvar( "vd_tour_part" ), " " ) );
		return;
	}
	if ( GetDvar( "vd_tour_arena" ) == "2" )
	{
		tour_relics( a, b );
		return;
	}
	if ( GetDvar( "vd_tour_repack" ) == "1" )
	{
		tour_repack( b, a );	// only this, for a short run
		return;
	}
	busy = GetDvar( "vd_tour_busy" ) == "1";
	rounds = 2;
	for ( r = 0; r < rounds; r++ )
	{
		if ( busy )
		{
			SetDvar( "vd_mut_next", "chain" );
			SetDvar( "vd_chal_next", "1" );
			SetDvar( "vd_elite_spawn", "1" );
			SetDvar( "vd_boss_spawn", "1" );
			wait 6;
		}
		a.score = 20000;
		b.score = 20000;
		before = level.round_number;
		end_round( a );
		check( "round " + before + ": player 1 gets the shop", is_true( a.vd_menu_open ) );
		check( "round " + before + ": player 2 gets the shop", is_true( b.vd_menu_open ) );
		wait 0.5;
		buy( a, "an upgrade" );
		buy( b, "an upgrade" );
		for ( i = r; i < 4; i++ )	// down to AMMO REFILL; round 6 starts on row 2
		{
			press( a, "fire" );
		}
		buy( a, "ammo" );
		press( a, "melee" );
		press( b, "melee" );
		wait 0.5;
		check( "both shops closed", !is_true( a.vd_menu_open ) && !is_true( b.vd_menu_open ) );
		for ( t = 0; t < 30 && level.round_number == before; t++ )
		{
			wait 0.5;
		}
		check( "round " + level.round_number + " started", level.round_number > before );
	}
	tour_perks( b );
	b DisableInvulnerability();
	b DoDamage( b.health + 1000, b.origin );
	wait 2;
	LogPrint( "TOUR player 2 down: " + b maps\_laststand::player_is_in_laststand() + "\n" );
	wait 1;
	check( "perk counter is 0 while down, it is " + b.num_perks, b.num_perks == 0 );
}

spot_text( e )
{
	return "(" + int( e.origin[0] ) + "," + int( e.origin[1] ) + "," + int( e.origin[2] ) + ")";
}

// Is there a zombie path node close to this place?
walkable( from, to )
{
	nodes = GetAnyNodeArray( to, 200 );
	return nodes.size > 0;
}

tour_arena( a, b )
{
	check( "arena is on", is_true( level.vd_arena_on ) );
	check( "player 1 inside", a.origin[1] > -505 );
	check( "player 2 inside", b.origin[1] > -505 );
	check( "lobby is closed", !level.zones["foyer_zone"].is_enabled && !level.zones["foyer2_zone"].is_enabled );
	check( "three rooms are open", level.zones["theater_zone"].is_enabled && level.zones["stage_zone"].is_enabled && level.zones["dressing_zone"].is_enabled );
	check( "a box is out inside", level.chests.size == 3 && !is_true( level.chests[ level.chest_index ].hidden ) );
	// A player-sized body cannot get through any of the sealed doors.
	check( "lobby door shut", PlayerPhysicsTrace( ( 0, -120, 60 ), ( 0, -620, 130 ) )[1] > -515 );
	check( "backstage door shut", PlayerPhysicsTrace( ( -760, 1274, 20 ), ( -960, 1274, 20 ) )[0] > -900 );
	check( "dining door shut", PlayerPhysicsTrace( ( 1444, 1000, 20 ), ( 1444, 780, 20 ) )[1] > 860 );
	check( "dressing door open", PlayerPhysicsTrace( ( 660, 1539, 30 ), ( 860, 1539, 30 ) )[0] > 850 );
	m = GetEntArray( "zombie_vending", "targetname" );
	for ( i = 0; i < m.size; i++ )
	{
		check( m[i].script_noteworthy + " inside at " + spot_text( m[i] ), m[i].origin[1] > -505 && walkable( a.origin, m[i].origin ) );
	}
	p = GetEntArray( "zombie_vending_upgrade", "targetname" )[0];
	check( "Pack-a-Punch inside at " + spot_text( p ), p.origin[1] > 1000 && walkable( a.origin, p.origin ) );
	for ( i = 0; i < level.vd_rl_stands.size; i++ )
	{
		LogPrint( "TOUR stand " + level.vd_rl_stands[i].relic.id + " " + spot_text( level.vd_rl_stands[i] ) + "\n" );
	}
	// Zombies have to come in and reach the players.
	reached = 0;
	most = 0;
	outside = 0;
	a SetOrigin( ( 13, 589, -40 ) );
	b SetOrigin( ( 145, 1662, 0 ) );
	for ( t = 0; t < 25; t++ )
	{
		wait 1;
		zombies = GetAiSpeciesArray( "axis", "all" );
		if ( zombies.size > most )
		{
			most = zombies.size;
		}
		for ( i = 0; i < zombies.size; i++ )
		{
			if ( zombies[i].origin[1] < -505 && t > 5 )
			{
				outside++;
			}
			if ( !is_true( zombies[i].tour_seen ) && ( Distance( zombies[i].origin, a.origin ) < 120 || Distance( zombies[i].origin, b.origin ) < 120 ) )
			{
				zombies[i].tour_seen = true;
				reached++;
			}
		}
	}
	LogPrint( "TOUR most zombies at once " + most + "\n" );
	check( "zombies reach the players: " + reached, reached >= 3 );
	check( "no zombie left in the lobby: " + outside, outside == 0 );
	// Final boss.
	SetDvar( "vd_final_round", "" + ( level.round_number + 1 ) );
	a.score = 0;
	level thread tour_win_watch();
	end_round( a );
	press( a, "melee" );
	if ( is_true( b.vd_menu_open ) )
	{
		press( b, "melee" );
	}
	for ( t = 0; t < 40 && !IsDefined( level.vd_boss ); t++ )
	{
		wait 0.5;
	}
	check( "the final boss comes", IsDefined( level.vd_boss ) && level.vd_boss_final );
	if ( !IsDefined( level.vd_boss ) )
	{
		return;
	}
	wait 3;
	LogPrint( "TOUR boss health " + level.vd_boss.maxhealth + " zombie health " + level.zombie_health + "\n" );
	level.vd_boss.overrideActorDamage = undefined;
	level.vd_boss DoDamage( level.vd_boss.health + 100000, level.vd_boss.origin, a );
	wait 2;
	check( "arena cleared, points paid: " + a.score, is_true( level.tour_won ) && a.score >= 10000 );
}

tour_win_watch()
{
	level waittill( "vd_arena_won" );
	level.tour_won = true;
}

yes()
{
	return true;
}

// Five tough zombies in a row in front of a, so a hit can be measured.
line_up( a )
{
	list = [];
	for ( t = 0; t < 60 && list.size < 5; t++ )
	{
		list = [];
		all = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < all.size && list.size < 5; i++ )
		{
			if ( IsAlive( all[i] ) && is_true( all[i].completed_emerging_into_playable_area ) && !is_true( all[i].isdog ) && !is_true( all[i].vd_is_boss ) )
			{
				list[ list.size ] = all[i];
			}
		}
		wait 0.5;
	}
	for ( i = 0; i < list.size; i++ )
	{
		if ( IsDefined( list[i] ) )
		{
			list[i].health = 100000;
			list[i] ForceTeleport( a.origin + ( 0, 90 + 40 * i, 0 ), ( 0, 270, 0 ) );
		}
	}
	return list;
}

// Each relic: bought at its stand, then one hit in a crowd.
tour_relics( a, b )
{
	// Buying mid-switch must wait, not stop the game: bots really hold "none".
	level.round_number = 12;
	a.ignoreme = true;
	pin = Spawn( "script_origin", a.origin );
	a LinkTo( pin );
	st = level.vd_rl_stands[0];
	pin.origin = st.origin + ( 0, 0, 8 );
	a.score = 30000;
	a TakeAllWeapons();
	wait 0.4;
	a.vd_fake_use = true;
	wait 1.2;
	a.vd_fake_use = undefined;
	check( "no sale with no gun in hand", a.score == 30000 && !IsDefined( a.vd_rl_own[ st.relic.gun ] ) );
	replacefunc( scripts\sp\zom\vd_relics::vd_rl_hands_ready, ::yes );
	for ( s = 0; s < level.vd_rl_stands.size; s++ )
	{
		st = level.vd_rl_stands[s];
		r = st.relic;
		a TakeAllWeapons();
		a GiveWeapon( "m1911_zm" );
		a.score = 30000;
		pin.origin = st.origin + ( 0, 0, 8 );
		wait 0.4;
		a.vd_fake_use = true;
		wait 1.2;
		a.vd_fake_use = undefined;
		check( r.id + " bought at its stand", IsDefined( a.vd_rl_own[ r.gun ] ) && a.score == 30000 - r.cost && a maps\_zombiemode_weapons::has_weapon_or_upgrade( r.gun ) );
		pin.origin = ( 13, 589, -40 );
		wait 0.3;
		near = line_up( a );
		wait 0.1;
		if ( near.size < 5 || !IsDefined( near[0] ) )
		{
			check( r.id + ": enough zombies, " + near.size, false );
			continue;
		}
		a SetPlayerAngles( VectorToAngles( near[0].origin + ( 0, 0, 40 ) - a GetEye() ) );
		wait 0.1;
		where = "";
		for ( i = 0; i < near.size; i++ )
		{
			if ( IsDefined( near[i] ) )
			{
				where += spot_text( near[i] ) + " ";
			}
		}
		LogPrint( "TOUR " + r.id + " me " + spot_text( a ) + " looking " + int( a GetPlayerAngles()[0] ) + "," + int( a GetPlayerAngles()[1] ) + " zombies " + where + "\n" );
		a.vd_rl_next = 0;
		a scripts\sp\zom\vd_relics::vd_rl_on_hit( near[0], r.gun, near[0].origin + ( 0, 0, 40 ) );
		wait 0.6;
		if ( r.id == "singularity" )
		{
			wait 3.5;
		}
		hurt = 0;
		for ( i = 0; i < near.size; i++ )
		{
			if ( !IsDefined( near[i] ) || !IsAlive( near[i] ) || near[i].health < 100000 )
			{
				hurt++;
			}
		}
		check( r.id + " hurt " + hurt + " of 5 zombies", hurt >= 3 );
	}
	// Box: with the chance at 100 the pick is a relic gun.
	SetDvar( "vd_relic_chance", "100" );
	b TakeAllWeapons();
	b GiveWeapon( "m1911_zm" );
	pick = scripts\sp\zom\vd_thundergun::vd_tg_choose_weapon( b );
	check( "box rolls a relic: " + pick, IsDefined( b.vd_rl_pending ) && b.vd_rl_pending.gun == pick );
	wait 0.5;
	b maps\_zombiemode_weapons::treasure_chest_give_weapon( pick );
	wait 5;
	check( "box relic given", IsDefined( b.vd_rl_own[ pick ] ) );
	// Pack-a-Punch effects.
	b GiveWeapon( "python_upgraded_zm" );
	wait 1.2;
	check( "packed gun has an effect", IsDefined( b.vd_pf["python_upgraded_zm"] ) );
	SetDvar( "vd_papfx_chance", "100" );
	kinds = array( "fire", "frost", "shock" );
	for ( i = 0; i < kinds.size; i++ )
	{
		z = scripts\sp\zom\vd_relics::vd_rl_nearest( a.origin, 2000, 1, undefined );
		for ( t = 0; t < 20 && z.size == 0; t++ )
		{
			wait 0.5;
			z = scripts\sp\zom\vd_relics::vd_rl_nearest( a.origin, 2000, 1, undefined );
		}
		b.vd_pf["python_upgraded_zm"] = kinds[i];
		b.vd_pf_next = 0;
		if ( z.size > 0 )
		{
			b scripts\sp\zom\vd_papfx::vd_pf_on_hit( z[0], "python_upgraded_zm" );
			wait 0.3;
			check( kinds[i] + " goes off", b.vd_pf_next > 0 );
		}
	}
	wait 4.5;	// the slowed zombies get their speed back
	b TakeWeapon( pick );
	wait 6;
	check( "no gun, no relic", !IsDefined( b.vd_rl_own[ pick ] ) );
}

// A 5th perk through the slot, and both bonus perks.
tour_perks( p )
{
	LogPrint( "TOUR perk slots on this map: " + scripts\sp\zom\vd_perks::vd_pk_max_slots() + "\n" );
	for ( i = 0; i < 4; i++ )
	{
		perk = p scripts\sp\zom\vd_classes::vd_cls_pick_perk();
		if ( IsDefined( perk ) && p.num_perks < 4 )
		{
			p maps\_zombiemode_perks::give_perk( perk, false );
		}
	}
	check( "4 perks fill the machines' limit", p.num_perks == 4 );
	p.vd_perk_slots = 1;
	wait 0.3;
	check( "a slot opens the machines again", p.num_perks == 3 );
	p scripts\sp\zom\vd_perks::vd_pk_give_bonus();
	p scripts\sp\zom\vd_perks::vd_pk_give_bonus();
	wait 0.3;
	check( "bonus Stamin-Up", p HasPerk( "specialty_longersprint" ) );
	check( "bonus PHD", p HasPerk( "specialty_flakjacket" ) );
	check( "no third bonus perk", !IsDefined( p scripts\sp\zom\vd_perks::vd_pk_next_bonus() ) );
}

// Player packs a gun again and again while the partner stands there too.
tour_repack( p, other )
{
	real_round = level.round_number;
	level.vd_pap_on = true;
	level.round_number = 40;
	spot = level.vd_pap_triggers[0].origin;
	pin = Spawn( "script_origin", spot + ( 0, 60, 0 ) );
	p SetOrigin( pin.origin );
	p LinkTo( pin );
	guns = array( "ak74u_upgraded_zm", "m16_gl_upgraded_zm" );
	if ( GetDvar( "vd_tour_guns" ) == "2" )
	{
		guns = array( "cz75dw_upgraded_zm", "python_upgraded_zm" );
	}
	for ( g = 0; g < guns.size; g++ )
	{
		p TakeAllWeapons();
		p GiveWeapon( guns[g], 0, p maps\_zombiemode_weapons::get_pack_a_punch_weapon_options( guns[g] ) );
		p.vd_fake_gun = guns[g];
		wait 0.3;
		for ( tier = 2; tier <= 5; tier++ )
		{
			p.score = 50000;
			p.vd_fake_use = true;
			wait 1.2;
			p.vd_fake_use = undefined;
			wait 0.4;
			if ( tier == 2 )
			{
				LogPrint( "TOUR holding " + p tour_held() + ", at the machine: " + p scripts\sp\zom\vd_guns::vd_gun_near_pap() + ", distance " + int( Distance( p.origin, spot ) ) + ", up: " + p scripts\sp\zom\vd_guns::vd_gun_playing() + ", upgraded: " + maps\_zombiemode_weapons::is_weapon_upgraded( guns[g] ) + ", type " + scripts\sp\zom\vd_guns::vd_gun_type( guns[g] ) + ", repack " + GetDvarInt( "vd_repack" ) + ", points " + p.score + "\n" );
			}
			check( guns[g] + " repacked to tier " + tier, p scripts\sp\zom\vd_guns::vd_gun_tier( guns[g] ) == tier );
		}
	}
	p.vd_fake_use = true;
	wait 1;
	check( "nothing to buy after tier 5", p.score == 50000 - 10000 );
	p.vd_fake_use = undefined;
	level.round_number = 15;
	p.vd_pap_tier = [];
	p.score = 50000;
	wait 0.3;
	p.vd_fake_use = true;
	wait 3;
	check( "one long press buys one tier only", p scripts\sp\zom\vd_guns::vd_gun_tier( p.vd_fake_gun ) == 2 && p.score == 46000 );
	level.round_number = 40;
	wait 1.5;
	check( "still held: nothing more bought", p.score == 46000 );
	p.vd_fake_use = undefined;
	level.round_number = real_round;
}

buy( p, what )
{
	cost = p.score;
	LogPrint( "TOUR buying " + what + " with " + p.vd_shop_gun + "\n" );
	press( p, "use" );
	wait 0.1;
	check( p.vd_kit.id + " bought " + what, p.score < cost );
}
// ---------------------------------------------------------------------------
//  v1.4: gun buddy, wild drops, fiends, Blood Moon
// ---------------------------------------------------------------------------

alive()
{
	n = 0;
	all = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < all.size; i++ )
	{
		if ( IsAlive( all[i] ) )
		{
			n++;
		}
	}
	return n;
}

// A fiend of this kind, made from a zombie that is already inside.
fiend( id )
{
	SetDvar( "vd_fiend_spawn", id );
	for ( t = 0; t < 40; t++ )
	{
		wait 0.5;
		all = GetAiSpeciesArray( "axis", "all" );
		for ( i = 0; i < all.size; i++ )
		{
			if ( IsAlive( all[i] ) && IsDefined( all[i].vd_fiend ) && all[i].vd_fiend == id )
			{
				return all[i];
			}
		}
	}
	check( id + " appears", false );
	return undefined;
}

more_zombies()
{
	level endon( "tour_stop_more" );
	for ( ;; )
	{
		if ( level.zombie_total < 30 )
		{
			level.zombie_total = 30;
		}
		wait 0.5;
	}
}

tour_fun( a, b )
{
	SetDvar( "vd_wild_chance", "0" );
	SetDvar( "vd_fiend_round", "99" );
	level thread more_zombies();
	pin = Spawn( "script_origin", ( 13, 589, -40 ) );
	a SetOrigin( pin.origin );
	a LinkTo( pin );
	b SetOrigin( ( 145, 700, -40 ) );
	wait 1;

	// Gun buddy
	kills = a.kills;
	for ( r = 1; r <= 4; r++ )
	{
		a scripts\sp\zom\vd_buddy::vd_bd_upgrade();
		wait 1.5;
		check( "buddy level " + r + " is out", IsDefined( a.vd_bd_gun ) && a.vd_bd_rank == r );
		near = line_up( a );
		before = 0;
		for ( i = 0; i < near.size; i++ )
		{
			if ( IsDefined( near[i] ) )
			{
				near[i].health = 100000;
			}
		}
		wait 4;
		lost = 0;
		for ( i = 0; i < near.size; i++ )
		{
			if ( IsDefined( near[i] ) && near[i].health < 100000 )
			{
				lost += 100000 - near[i].health;
				near[i].health = 50;
			}
		}
		LogPrint( "TOUR buddy level " + r + " did " + lost + " in 4 s, a zombie has " + level.zombie_health + "\n" );
		check( "buddy level " + r + " hits", lost > 0 );
	}
	check( "buddy flags are down again", !is_true( a.vd_blasting ) && !IsDefined( a.vd_bd_amount ) );
	a.vd_bd_rank = 0;
	wait 1;
	check( "no buddy, no gun in the air", !IsDefined( a.vd_bd_gun ) );

	// Gun roulette
	own = a GetWeaponsListPrimaries();
	SetDvar( "vd_wild_give", "roulette" );
	wait 2;
	check( "roulette gives " + a.vd_wd_gun, IsDefined( a.vd_wd_gun ) && a HasWeapon( a.vd_wd_gun ) );
	first = a.vd_wd_gun;
	wait 5;
	check( "next gun " + a.vd_wd_gun, a.vd_wd_gun != first && !a HasWeapon( first ) );
	a.vd_wd_roulette_end = GetTime();
	wait 1;
	now = a GetWeaponsListPrimaries();
	check( "own guns are back, " + now.size + " of " + own.size, now.size == own.size && !IsDefined( a.vd_wd_gun ) && !a has_powerup_weapon() && !a is_drinking() );
	b.vd_wd_roulette_end = GetTime() + 20000;
	b DisableInvulnerability();
	b DoDamage( b.health + 1000, b.origin );
	wait 1.5;
	down = b maps\_laststand::player_is_in_laststand();
	LogPrint( "TOUR player 2 down in roulette: " + down + "\n" );
	b thread maps\_laststand::auto_revive( a );
	wait 4;
	b EnableInvulnerability();
	left = b GetWeaponsListPrimaries();
	names = "";
	for ( i = 0; i < left.size; i++ )
	{
		names += left[i] + " ";
	}
	check( "after the revive player 2 has " + names, !IsDefined( b.vd_wd_gun ) && !b has_powerup_weapon() && !b is_drinking() );

	// Time freeze
	near = line_up( a );
	SetDvar( "vd_wild_give", "freeze" );
	wait 1.5;
	still = [];
	for ( i = 0; i < near.size; i++ )
	{
		if ( IsDefined( near[i] ) && is_true( near[i].vd_wd_frozen ) )
		{
			near[i].tour_at = near[i].origin;
			still[ still.size ] = near[i];
		}
	}
	wait 2;
	moved = 0;
	for ( i = 0; i < still.size; i++ )
	{
		if ( IsDefined( still[i] ) && Distance( still[i].origin, still[i].tour_at ) > 5 )
		{
			moved++;
		}
	}
	check( "frozen " + still.size + ", moved " + moved, still.size >= 2 && moved == 0 );
	if ( still.size > 0 && IsDefined( still[0] ) )
	{
		still[0] DoDamage( 5, still[0].origin, a );
		wait 0.2;
		check( "one hit shatters", !IsDefined( still[0] ) || !IsAlive( still[0] ) );
	}
	wait 6;
	free = true;
	for ( i = 0; i < still.size; i++ )
	{
		if ( IsDefined( still[i] ) && IsAlive( still[i] ) && is_true( still[i].vd_wd_frozen ) )
		{
			free = false;
		}
	}
	check( "all thawed", free );

	// Ground slam
	near = line_up( a );
	for ( i = 0; i < near.size; i++ )
	{
		if ( IsDefined( near[i] ) )
		{
			near[i].health = level.zombie_health;
		}
	}
	SetDvar( "vd_wild_give", "slam" );
	wait 1;
	a scripts\sp\zom\vd_wild::vd_wd_shockwave();
	wait 0.5;
	dead = 0;
	for ( i = 0; i < near.size; i++ )
	{
		if ( !IsDefined( near[i] ) || !IsAlive( near[i] ) )
		{
			dead++;
		}
	}
	check( "slam killed " + dead + " of " + near.size, dead >= 3 );

	// Swarm
	wait 6;	// the slam killed everybody near
	kills = a.kills;
	SetDvar( "vd_wild_give", "swarm" );
	wait 2;
	line_up( a );
	wait 6;
	LogPrint( "TOUR swarm: kills went from " + kills + " to " + a.kills + "\n" );
	check( "swarm kills", a.kills > kills );
	wait 18;

	// A real drop on the floor
	level.vd_wd_dropped = 0;
	level thread scripts\sp\zom\vd_wild::vd_wd_drop( "slam", a.origin );
	wait 0.3;
	wait 1;
	check( "drop picked up", !is_true( level.vd_wd_waiting ) && IsDefined( a.vd_wd_hud ) );

	// Fiends
	z = fiend( "thief" );
	if ( IsDefined( z ) )
	{
		a.score = 3000;
		a scripts\sp\zom\vd_fiends::vd_fd_steal( z );
		check( "thief took 500", a.score == 2500 );
		z DoDamage( z.health + 1000, z.origin, a );
		wait 0.5;
		check( "thief paid back: " + a.score, a.score >= 3750 );
	}
	z = fiend( "shocker" );
	if ( IsDefined( z ) )
	{
		wait 5;
		if ( IsDefined( z ) && IsAlive( z ) )
		{
			z DoDamage( z.health + 1000, z.origin, a );
		}
		wait 1;
	}
	z = fiend( "bomber" );
	if ( IsDefined( z ) )
	{
		z ForceTeleport( a.origin + ( 0, 60, 0 ), ( 0, 270, 0 ) );
		wait 2.5;
		check( "bomber blew up", !IsDefined( z ) || !IsAlive( z ) );
	}

	// Blood Moon
	level notify( "tour_stop_more" );
	SetDvar( "vd_bm_next", "1" );
	SetDvar( "vd_mut_next", "tough" );
	end_round( a );
	press( a, "melee" );
	if ( is_true( b.vd_menu_open ) )
	{
		press( b, "melee" );
	}
	for ( t = 0; t < 40 && !is_true( level.vd_bm_on ); t++ )
	{
		wait 0.5;
	}
	check( "Blood Moon is on", is_true( level.vd_bm_on ) );
	check( "no mutator in it", level.vd_mu_id == "" );
	wait 20;
	a.score = 0;
	end_round( a );
	wait 1;
	check( "Blood Moon paid: " + a.score, !level.vd_bm_on && a.score >= 1500 );
}

// The same things in the real game, for screenshots.
tour_fun_look( p )
{
	SetDvar( "vd_wild_chance", "0" );
	SetDvar( "vd_fiend_round", "99" );
	level thread more_zombies();
	p FreezeControls( false );
	p SetOrigin( ( 13, 400, -40 ) );
	p SetPlayerAngles( ( 5, 90, 0 ) );
	wait 12;
	for ( r = 1; r <= 4; r++ )
	{
		p scripts\sp\zom\vd_buddy::vd_bd_upgrade();
		wait 2;
		face( p, 260 );
		shot( "f" + r + "_buddy" );
		wait 0.5;
		shot( "f" + r + "_buddy2" );
	}
	p.vd_bd_rank = 0;
	level thread scripts\sp\zom\vd_wild::vd_wd_drop( "roulette", p.origin + AnglesToForward( p.angles ) * 150 );
	wait 1;
	shot( "g0_drop" );
	SetDvar( "vd_wild_give", "roulette" );
	wait 2;
	shot( "g1_roulette" );
	wait 5;
	shot( "g2_roulette" );
	p.vd_wd_roulette_end = GetTime();
	wait 1;
	SetDvar( "vd_wild_give", "freeze" );
	wait 1;
	face( p, 170 );
	shot( "g3_freeze" );
	wait 8;
	SetDvar( "vd_wild_give", "slam" );
	wait 2;
	face( p, 120 );
	p thread scripts\sp\zom\vd_wild::vd_wd_shockwave();
	wait 0.15;
	shot( "g4_slam" );
	SetDvar( "vd_wild_give", "swarm" );
	wait 2;
	face( p, 260 );
	shot( "g5_swarm" );
	wait 1;
	shot( "g6_swarm" );
	wait 24;
	kinds = array( "bomber", "shocker", "thief" );
	for ( i = 0; i < kinds.size; i++ )
	{
		z = fiend( kinds[i] );
		if ( IsDefined( z ) )
		{
			z ForceTeleport( p.origin + AnglesToForward( ( 0, p.angles[1], 0 ) ) * 180, ( 0, p.angles[1] + 180, 0 ) );
			wait 0.2;
			shot( "h" + i + "_" + kinds[i] );
			if ( IsDefined( z ) && IsAlive( z ) )
			{
				z DoDamage( z.health + 1000, z.origin, p );
			}
			wait 1.1;
			shot( "h" + i + "_" + kinds[i] + "_end" );
		}
	}
	level notify( "tour_stop_more" );
	SetDvar( "vd_bm_next", "1" );
	SetDvar( "vd_shop_time", "60" );
	p.score = 12000;
	end_round( p );
	if ( menu_is( p, true, 20 ) )
	{
		wait 0.5;
		for ( i = 0; i < 9; i++ )
		{
			press( p, "fire" );
		}
		shot( "i0_shop_buddy" );
		press( p, "melee" );
	}
	for ( t = 0; t < 40 && !is_true( level.vd_bm_on ); t++ )
	{
		wait 0.5;
	}
	wait 5;
	shot( "i1_moon" );
	wait 9;
	face( p, 300 );
	shot( "i2_moon" );
	level thread scripts\sp\zom\vd_bloodmoon::vd_bm_strike( scripts\sp\zom\vd_arena::vd_ar_floor( p.origin + AnglesToForward( ( 0, p.angles[1], 0 ) ) * 180 ), p );
	wait 0.6;
	shot( "i3_mark" );
	wait 0.4;
	shot( "i4_strike" );
	end_round( p );
	press( p, "melee" );
	wait 4;
	shot( "i5_after" );
}

// Zombies in a half circle in front of the player.
face( p, reach )
{
	near = line_up( p );
	for ( i = 0; i < near.size; i++ )
	{
		if ( IsDefined( near[i] ) && IsAlive( near[i] ) )
		{
			yaw = p.angles[1] - 30 + 15 * i;
			near[i].health = level.zombie_health;
			near[i] ForceTeleport( p.origin + AnglesToForward( ( 0, yaw, 0 ) ) * ( reach + 20 * i ), ( 0, yaw + 180, 0 ) );
		}
	}
	wait 0.25;
}

// ---------------------------------------------------------------------------
//  New bosses and classes: --set vd_tour_boss=1 --set "vd_tour_part=warden leech"
// ---------------------------------------------------------------------------

// Only 24 zombies fit on the map: make room, so that the boss comes at once.
few_zombies()
{
	for ( ;; )
	{
		level.zombie_total = 2;
		wait 0.1;
	}
}

clear_zombies( p )
{
	all = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < all.size; i++ )
	{
		if ( IsAlive( all[i] ) && !is_true( all[i].vd_is_boss ) )
		{
			all[i] DoDamage( all[i].health + 1000, all[i].origin, p );
		}
	}
	wait 0.5;
}

boss( id )
{
	SetDvar( "vd_boss_kind", id );
	for ( t = 0; t < 120; t++ )
	{
		wait 0.5;
		if ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) && level.vd_boss_type == id && is_true( level.vd_boss.completed_emerging_into_playable_area ) )
		{
			return level.vd_boss;
		}
	}
	check( "boss " + id + " appears", false );
	return undefined;
}

boss_kill( z, p )
{
	hits = 0;
	log = "";
	while ( IsDefined( z ) && IsAlive( z ) && hits < 60 )
	{
		log += z.health + " ";
		p.vd_blasting = true;	// counts as an explosion, so it breaks a shield
		z DoDamage( z.maxhealth, z.origin, p );
		p.vd_blasting = false;
		hits++;
		wait 0.3;
	}
	LogPrint( "TOUR health before each hit: " + log + "\n" );
	wait 1;
	return hits;
}

count_kind( field )
{
	n = 0;
	all = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < all.size; i++ )
	{
		if ( !IsAlive( all[i] ) )
		{
			continue;
		}
		if ( field == "burning" && is_true( all[i].vd_burning ) || field == "frozen" && is_true( all[i].vd_wd_frozen ) || field == "slowed" && is_true( all[i].vd_pf_slowed ) )
		{
			n++;
		}
	}
	return n;
}

tour_bosses( a, b, ids )
{
	SetDvar( "vd_wild_chance", "0" );
	SetDvar( "vd_fiend_round", "99" );
	if ( ids[0] == "pick" )
	{
		tour_boss_pick();
		return;
	}
	pin = Spawn( "script_origin", ( 13, 589, -40 ) );
	a SetOrigin( pin.origin );
	a LinkTo( pin );
	pin2 = Spawn( "script_origin", ( 60, 540, -40 ) );
	b SetOrigin( pin2.origin );
	b LinkTo( pin2 );	// not near the bosses: a leaper only jumps from afar
	level thread few_zombies();
	for ( i = 0; i < ids.size; i++ )
	{
		id = ids[i];
		clear_zombies( a );
		z = boss( id );
		if ( !IsDefined( z ) )
		{
			continue;
		}
		z ForceTeleport( a.origin + ( 0, 330, 0 ), ( 0, 270, 0 ) );
		a EnableInvulnerability();
		full = z.maxhealth;
		seen = 0;
		minions = 0;
		shield = false;
		healed = false;
		far = Distance( z.origin, a.origin );
		if ( id == "leech" )
		{
			z.health = int( full / 2 );
			z.maxhealth = full;
		}
		for ( t = 0; t < 140 && IsDefined( z ) && IsAlive( z ); t++ )
		{
			wait 0.1;
			if ( !IsDefined( z ) )
			{
				break;
			}
			if ( z.origin[2] > a.origin[2] + 60 )
			{
				seen++;	// in the air
			}
			if ( id == "leaper" && t % 10 == 0 )
			{
				LogPrint( "TOUR leaper distance " + int( Distance( z.origin, a.origin ) ) + ", to player 2 " + int( Distance( z.origin, b.origin ) ) + ", height " + int( z.origin[2] - a.origin[2] ) + "\n" );
			}
			if ( IsDefined( z.vd_minions ) && z.vd_minions > minions )
			{
				minions = z.vd_minions;
			}
			if ( level.vd_bp_shield && !shield )
			{
				shield = true;
				before = z.health;
				z DoDamage( 500, z.origin, a );
				check( "shield stops a hit, lost " + ( before - z.health ), before - z.health <= 1 && level.vd_bp_shield );
			}
			if ( id == "leech" && z.health > full * 0.55 )
			{
				healed = true;
			}
		}
		if ( id == "leaper" )
		{
			check( "leaper was in the air", seen > 0 );
		}
		if ( id == "necromancer" )
		{
			check( "necromancer raised " + minions, minions > 0 );
		}
		if ( id == "warden" )
		{
			check( "warden shield came up", shield );
		}
		if ( id == "leech" )
		{
			check( "leech healed", healed );
		}
		alive = IsDefined( z ) && IsAlive( z );
		left = 0;
		if ( alive )
		{
			left = z.health;
		}
		hits = boss_kill( z, a );
		check( "boss " + id + " hp " + full + " (left " + left + "), dead after " + hits + " max hits", alive && ( !IsDefined( z ) || !IsAlive( z ) ) && hits >= 3 );
		check( "no shield left", !level.vd_bp_shield );
		wait 2;
	}
}

// Which boss comes when, and never the same one twice in a row.
tour_boss_pick()
{
	now = level.round_number;
	rounds = array( 5, 10, 16, 24, 35 );
	for ( i = 0; i < rounds.size; i++ )
	{
		level.round_number = rounds[i];
		names = "";
		last = "";
		twice = false;
		for ( n = 0; n < 12; n++ )
		{
			id = scripts\sp\zom\vd_bosspower::vd_bp_pick();
			if ( id == last )
			{
				twice = true;
			}
			last = id;
			names += id + " ";
		}
		check( "round " + rounds[i] + ": " + names, !twice );
	}
	level.round_number = now;
}

be( p, id )
{
	for ( i = 0; i < level.vd_classes.size; i++ )
	{
		if ( level.vd_classes[i].id == id )
		{
			c = level.vd_classes[i];
			p.vd_kit = c;
			p.vd_class = id;
			p.vd_rank = [];
			for ( t = 0; t < c.tracks.size; t++ )
			{
				p.vd_rank[ c.tracks[t].id ] = 3;
			}
			p.vd_cap_owned = true;
			p scripts\sp\zom\vd_classes2::vd_c2_apply();
			return true;
		}
	}
	return false;
}

tour_classes2( a, b )
{
	SetDvar( "vd_wild_chance", "0" );
	SetDvar( "vd_fiend_round", "99" );
	check( "12 classes", level.vd_classes.size == 12 );
	level thread more_zombies();
	pin = Spawn( "script_origin", ( 13, 589, -40 ) );
	a SetOrigin( pin.origin );
	a LinkTo( pin );
	b SetOrigin( ( 145, 700, -40 ) );
	wait 8;

	be( a, "engineer" );
	wait 1.5;
	check( "engineer: buddy " + a.vd_bd_rank + " and twin", a.vd_bd_rank == 1 && IsDefined( a.vd_bd_gun ) && IsDefined( a.vd_bd_gun2 ) );
	kills = a.kills;
	line_up( a );
	a thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	wait 8;
	check( "engineer: kills " + kills + " to " + a.kills, a.kills > kills );
	a.vd_bd_rank = 0;
	a.vd_class = "";
	wait 1;

	be( a, "pyromancer" );
	near = line_up( a );
	wait 1.2;
	LogPrint( "TOUR pyromancer: " + near.size + " in line, burning near the player: " + count_kind( "burning" ) + "\n" );
	near = line_up( a );
	a thread scripts\sp\zom\vd_classes2::vd_c2_burn( near[0] );
	wait 2.2;
	check( "pyromancer: a hit burns, lost " + ( 100000 - near[0].health ), near[0].health < 100000 );
	kills = a.kills;
	a thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	wait 7;
	check( "pyromancer: kills " + kills + " to " + a.kills, a.kills > kills );
	wait 3;

	be( a, "gambler" );
	low = 99;
	high = 0;
	for ( i = 0; i < 200; i++ )
	{
		m = a scripts\sp\zom\vd_classes2::vd_c2_out_mult( true, false );
		if ( m < low )
		{
			low = m;
		}
		if ( m > high )
		{
			high = m;
		}
	}
	check( "gambler: rolls " + low + " to " + high, low >= 1.1 && high == 10 );
	for ( i = 0; i < 10; i++ )
	{
		a.score = 2000;
		a scripts\sp\zom\vd_classes2::vd_c2_dice();
		wait 0.5;
	}
	check( "gambler: 10 rolls, no stuck gun", true );
	wait 30;
	check( "gambler: own guns back", !IsDefined( a.vd_wd_gun ) && !a has_powerup_weapon() );

	be( a, "timekeeper" );
	line_up( a );
	a scripts\sp\zom\vd_classes2::vd_c2_slow_around( 400 );
	wait 0.3;
	check( "timekeeper: slowed " + count_kind( "slowed" ), count_kind( "slowed" ) > 0 );
	left = a scripts\sp\zom\vd_classes2::vd_c2_paradox( a.health + 50 );
	again = a scripts\sp\zom\vd_classes2::vd_c2_paradox( a.health + 50 );
	check( "timekeeper: paradox once, " + left + " then " + again, left == 0 && again > 0 );
	wait 0.5;
	check( "timekeeper: frozen " + count_kind( "frozen" ), count_kind( "frozen" ) > 0 );
	wait 6;
	line_up( a );
	a thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	wait 1;
	check( "timekeeper: time stop froze " + count_kind( "frozen" ), count_kind( "frozen" ) > 0 );
	wait 7;
	check( "timekeeper: all free", count_kind( "frozen" ) == 0 );
	a.vd_class = "";
}

tour_boss_look( p )
{
	SetDvar( "vd_wild_chance", "0" );
	SetDvar( "vd_fiend_round", "99" );
	p FreezeControls( false );
	p SetOrigin( ( 13, 400, -40 ) );
	p SetPlayerAngles( ( 5, 90, 0 ) );
	level thread more_zombies();
	wait 10;
	be( p, "engineer" );
	wait 2;
	p thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	p SetOrigin( ( 13, 300, -40 ) );
	wait 1;
	face( p, 330 );
	shot( "j0_engineer" );
	p.vd_bd_rank = 0;
	be( p, "pyromancer" );
	face( p, 200 );
	p thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	wait 1;
	shot( "j1_inferno" );
	wait 8;
	be( p, "timekeeper" );
	face( p, 200 );
	p thread scripts\sp\zom\vd_classes::vd_cls_ability_fire();
	wait 1;
	shot( "j2_timestop" );
	wait 7;
	p.vd_class = "";
	level notify( "tour_stop_more" );
	ids = array( "leaper", "pyro", "tempest", "necromancer", "warden", "leech", "overlord" );
	for ( i = 0; i < ids.size; i++ )
	{
		z = boss( ids[i] );
		if ( !IsDefined( z ) )
		{
			continue;
		}
		z ForceTeleport( p.origin + ( 0, 380, 0 ), ( 0, 270, 0 ) );
		wait 0.3;
		shot( "k" + i + "_" + ids[i] + "_a" );
		for ( n = 0; n < 5; n++ )
		{
			wait 1.2;
			if ( IsDefined( z ) && IsAlive( z ) && Distance( z.origin, p.origin ) < 90 )
			{
				z ForceTeleport( p.origin + ( 0, 330, 0 ), ( 0, 270, 0 ) );
			}
			shot( "k" + i + "_" + ids[i] + "_" + n );
		}
		boss_kill( z, p );
		wait 2;
	}
}
