// Plays through the menus by itself for screenshots. Used by tools/tour.py
// only, never installed. The real picker and shop run; only the button
// reader is swapped so the script can press for the player.
#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

init()
{
	replacefunc( scripts\sp\zom\vd_classes::vd_cls_pressed, ::tour_pressed );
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
	b DisableInvulnerability();
	b DoDamage( b.health + 1000, b.origin );
	wait 2;
	LogPrint( "TOUR player 2 down: " + b maps\_laststand::player_is_in_laststand() + "\n" );
}

buy( p, what )
{
	cost = p.score;
	LogPrint( "TOUR buying " + what + " with " + p.vd_shop_gun + "\n" );
	press( p, "use" );
	wait 0.1;
	check( p.vd_kit.id + " bought " + what, p.score < cost );
}
