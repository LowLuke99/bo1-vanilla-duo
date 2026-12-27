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
