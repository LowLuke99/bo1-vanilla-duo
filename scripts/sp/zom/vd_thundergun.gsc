// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_thundergun.gsc : Goal 1 - Thunder Gun box odds + pity (2 players only)
//
//  Only active when ALL of these are true:
//    * vd_tg is 1
//    * the map already has the Thunder Gun in the box (Kino, Ascension, Nacht)
//    * exactly 2 players are in the game (or vd_tg_solotest 1 for testing)
//
//  What it does:
//    * Thunder Gun gets vd_tg_mult times its stock box weight (default 2).
//    * Pity: box hit number vd_tg_pity (default 15), counted across both
//      players, gives the Thunder Gun if nobody has owned it yet. Once per game.
//      The teddy bear cannot appear on that one spin.
//    * Multi: with vd_tg_multi 1 the stock "only one Thunder Gun in the game"
//      limit is lifted, so every player can roll their own. Works with any
//      player count. Nobody can hold two.
//
//  Dvars (set in console before or during a game):
//    vd_tg 1|0            on / off (0 = stock box, needs a map restart to unhook)
//    vd_tg_mult 2         Thunder Gun weight multiplier
//    vd_tg_pity 15        pity box hit (0 = no pity)
//    vd_tg_multi 1|0      1 = each player can own a Thunder Gun (stock = 1 total)
//    vd_debug 0|1         print box odds + pity counter on every spin
//  Test shortcuts (host console):
//    vd_tg_solotest 1     treat a solo game as 2 players
//    vd_tg_hits 14        set the box hit counter (next spin = hit 15)
//    vd_tg_reset 1        re-arm the pity (counter 0, unused, never owned)
//    vd_tg_status 1       print the current state once
//    vd_points 50000      give every player points
//
//  Hook: replacefunc on maps\_zombiemode_weapons::
//  treasure_chest_ChooseWeightedRandomWeapon. The replacement is the stock body
//  unchanged, plus the weight multiplier and the pity check.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_tg_boot();
}

init()
{
	level thread vd_tg_boot();
}

vd_tg_boot()
{
	// Plutonium may call both main() and init(); run once.
	if ( is_true( level.vd_tg_booted ) )
	{
		return;
	}
	level.vd_tg_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_tg_dvar_default( "vd_tg", "1" );
	vd_tg_dvar_default( "vd_tg_mult", "2" );
	vd_tg_dvar_default( "vd_tg_pity", "15" );
	vd_tg_dvar_default( "vd_tg_multi", "1" );
	vd_tg_dvar_default( "vd_debug", "0" );
	vd_tg_dvar_default( "vd_tg_solotest", "0" );
	SetDvar( "vd_tg_hits", "" );
	SetDvar( "vd_tg_reset", "" );
	SetDvar( "vd_tg_status", "" );
	SetDvar( "vd_points", "" );

	level.vd_tg_hits = 0;
	level.vd_tg_pity_used = false;
	level.vd_tg_ever_owned = false;
	level.vd_tg_block_teddy = false;
	level.vd_tg_mutator_installed = false;

	if ( GetDvarInt( "vd_tg" ) != 1 )
	{
		return;
	}

	replacefunc( maps\_zombiemode_weapons::treasure_chest_ChooseWeightedRandomWeapon, ::vd_tg_choose_weapon );

	level thread vd_tg_owner_watch();
	level thread vd_tg_shortcut_watch();
	level thread vd_tg_announce();
}

vd_tg_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_tg_announce()
{
	// flag_wait errors if the flag does not exist yet, and custom scripts may
	// start before _zombiemode creates it.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["all_players_connected"] ) )
	{
		wait 0.5;
	}
	flag_wait( "all_players_connected" );
	wait 5;
	iprintln( "^3Vanilla+ Duo v1.3^7 loaded" );
	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		vd_tg_print_status();
	}
}

// ---------------------------------------------------------------------------
//  Rules
// ---------------------------------------------------------------------------

vd_tg_map_has_it()
{
	if ( !IsDefined( level.zombie_weapons ) || !IsDefined( level.zombie_weapons["thundergun_zm"] ) )
	{
		return false;
	}
	return is_true( level.zombie_weapons["thundergun_zm"].is_in_box );
}

vd_tg_active()
{
	if ( GetDvarInt( "vd_tg" ) != 1 || !vd_tg_map_has_it() )
	{
		return false;
	}

	count = get_players().size;
	if ( count == 2 )
	{
		return true;
	}
	return ( count == 1 && GetDvarInt( "vd_tg_solotest" ) == 1 );
}

vd_tg_mult()
{
	mult = GetDvarFloat( "vd_tg_mult" );
	if ( mult < 0 )
	{
		mult = 0;
	}
	if ( mult > 10 )
	{
		mult = 10;
	}
	return mult;
}

// ---------------------------------------------------------------------------
//  Replacement for treasure_chest_ChooseWeightedRandomWeapon.
//  Everything between the two "stock" markers is the stock body; the only
//  change inside it is the Thunder Gun weight line.
// ---------------------------------------------------------------------------

vd_tg_choose_weapon( player )
{
	level.vd_tg_block_teddy = false;
	active = vd_tg_active();
	mult = vd_tg_mult();

	// ---- stock ----
	keys = GetArrayKeys( level.zombie_weapons );

	toggle_weapons_in_use = 0;
	filtered = [];
	for( i = 0; i < keys.size; i++ )
	{
		if( !maps\_zombiemode_weapons::get_is_in_box( keys[i] ) )
		{
			continue;
		}

		if( isdefined( player ) && is_player_valid(player) && player maps\_zombiemode_weapons::has_weapon_or_upgrade( keys[i] ) )
		{
			if ( maps\_zombiemode_weapons::is_weapon_toggle( keys[i] ) )
			{
				toggle_weapons_in_use++;
			}
			continue;
		}

		if( !IsDefined( keys[i] ) )
		{
			continue;
		}

		num_entries = [[ level.weapon_weighting_funcs[keys[i]] ]]();

		// VD: the only change to the stock loop
		if ( active && keys[i] == "thundergun_zm" && num_entries > 0 )
		{
			num_entries = int( num_entries * mult + 0.5 );
		}

		for( j = 0; j < num_entries; j++ )
		{
			filtered[filtered.size] = keys[i];
		}
	}

	if( IsDefined( level.limited_weapons ) )
	{
		keys2 = GetArrayKeys( level.limited_weapons );
		players = get_players();
		pap_triggers = GetEntArray("zombie_vending_upgrade", "targetname");
		for( q = 0; q < keys2.size; q++ )
		{
			count = 0;
			for( i = 0; i < players.size; i++ )
			{
				if( players[i] maps\_zombiemode_weapons::has_weapon_or_upgrade( keys2[q] ) )
				{
					count++;
				}
			}

			for ( k=0; k<pap_triggers.size; k++ )
			{
				if ( IsDefined(pap_triggers[k].current_weapon) && pap_triggers[k].current_weapon == keys2[q] )
				{
					count++;
				}
			}

			for ( chestIndex = 0; chestIndex < level.chests.size; chestIndex++ )
			{
				if ( IsDefined( level.chests[chestIndex].chest_origin.weapon_string ) && level.chests[chestIndex].chest_origin.weapon_string == keys2[q] )
				{
					count++;
				}
			}

			if ( isdefined( level.random_weapon_powerups ) )
			{
				for ( powerupIndex = 0; powerupIndex < level.random_weapon_powerups.size; powerupIndex++ )
				{
					if ( IsDefined( level.random_weapon_powerups[powerupIndex] ) && level.random_weapon_powerups[powerupIndex].base_weapon == keys2[q] )
					{
						count++;
					}
				}
			}

			if ( maps\_zombiemode_weapons::is_weapon_toggle( keys2[q] ) )
			{
				toggle_weapons_in_use += count;
			}

			// VD: lift the one-per-game Thunder Gun limit (one per player)
			limit = level.limited_weapons[keys2[q]];
			if ( keys2[q] == "thundergun_zm" && GetDvarInt( "vd_tg_multi" ) == 1 && players.size > limit )
			{
				limit = players.size;
			}

			if( count >= limit )
			{
				filtered = array_remove( filtered, keys2[q] );
			}
		}
	}

	if ( IsDefined( level.zombie_weapon_toggles ) )
	{
		keys2 = GetArrayKeys( level.zombie_weapon_toggles );
		for( q = 0; q < keys2.size; q++ )
		{
			if ( level.zombie_weapon_toggles[keys2[q]].active )
			{
				if ( toggle_weapons_in_use < level.zombie_weapon_toggle_max_active_count )
				{
					continue;
				}
			}

			filtered = array_remove( filtered, keys2[q] );
		}
	}

	filtered = array_randomize( filtered );
	pick = filtered[RandomInt( filtered.size )];
	// ---- end stock ----

	if ( active )
	{
		pick = vd_tg_after_spin( filtered, pick );
	}
	return scripts\sp\zom\vd_relics::vd_rl_box_pick( player, pick );
}

// Counts the hit, applies the pity, prints debug. Returns the final pick.
vd_tg_after_spin( filtered, pick )
{
	level.vd_tg_hits++;

	tg_entries = 0;
	for ( i = 0; i < filtered.size; i++ )
	{
		if ( filtered[i] == "thundergun_zm" )
		{
			tg_entries++;
		}
	}

	pity_at = GetDvarInt( "vd_tg_pity" );
	pity_fired = false;
	if ( !level.vd_tg_pity_used && !level.vd_tg_ever_owned && pity_at > 0 && level.vd_tg_hits >= pity_at )
	{
		// tg_entries > 0 means the stock rules allow it right now: nobody holds
		// it, it is not in Pack-a-Punch, and no other box is offering it.
		// If it is blocked on this hit, the pity waits for the next spin.
		// Once anyone has held the Thunder Gun, the pity is cancelled.
		if ( tg_entries > 0 )
		{
			level.vd_tg_pity_used = true;
			pick = "thundergun_zm";
			pity_fired = true;
			vd_tg_install_teddy_block();
			level.vd_tg_block_teddy = true;
		}
	}

	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		pct = 0;
		if ( filtered.size > 0 )
		{
			pct = int( tg_entries * 1000.0 / filtered.size ) / 10.0;
		}
		iprintln( "^3VD box^7 hit " + level.vd_tg_hits + "/" + pity_at + "  TG " + tg_entries + "/" + filtered.size + " = " + pct + " in 100  x" + vd_tg_mult() );
		if ( pity_fired )
		{
			iprintln( "^3VD box^7 ^2PITY: Thunder Gun forced, no teddy" );
		}
		else if ( pick == "thundergun_zm" )
		{
			iprintln( "^3VD box^7 Thunder Gun rolled naturally" );
		}
	}
	return pick;
}

// ---------------------------------------------------------------------------
//  Teddy bear block for the pity spin. Chains any mutator the map set.
// ---------------------------------------------------------------------------

vd_tg_install_teddy_block()
{
	if ( level.vd_tg_mutator_installed )
	{
		return;
	}
	level.vd_tg_mutator_installed = true;
	level.vd_tg_prev_mutator = level._zombiemode_chest_joker_chance_mutator_func;
	level._zombiemode_chest_joker_chance_mutator_func = ::vd_tg_joker_mutator;
}

vd_tg_joker_mutator( chance_of_joker )
{
	if ( IsDefined( level.vd_tg_prev_mutator ) )
	{
		chance_of_joker = self [[ level.vd_tg_prev_mutator ]]( chance_of_joker );
	}
	if ( is_true( level.vd_tg_block_teddy ) )
	{
		level.vd_tg_block_teddy = false;
		return -1;
	}
	return chance_of_joker;
}

// ---------------------------------------------------------------------------
//  Background threads
// ---------------------------------------------------------------------------

// "Nobody owns it yet" = no player has ever held the Thunder Gun this game.
vd_tg_owner_watch()
{
	level endon( "end_game" );
	while ( !level.vd_tg_ever_owned )
	{
		wait 1;
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( players[i] maps\_zombiemode_weapons::has_weapon_or_upgrade( "thundergun_zm" ) )
			{
				level.vd_tg_ever_owned = true;
				if ( GetDvarInt( "vd_debug" ) == 1 )
				{
					iprintln( "^3VD box^7 Thunder Gun now owned - pity off" );
				}
				break;
			}
		}
	}
}

vd_tg_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_tg_hits" ) != "" )
		{
			level.vd_tg_hits = GetDvarInt( "vd_tg_hits" );
			SetDvar( "vd_tg_hits", "" );
			iprintln( "^3VD box^7 hit counter set to " + level.vd_tg_hits );
		}

		if ( GetDvar( "vd_tg_reset" ) != "" )
		{
			SetDvar( "vd_tg_reset", "" );
			level.vd_tg_hits = 0;
			level.vd_tg_pity_used = false;
			if ( level.vd_tg_ever_owned )
			{
				level.vd_tg_ever_owned = false;
				level thread vd_tg_owner_watch();
			}
			iprintln( "^3VD box^7 pity re-armed" );
		}

		if ( GetDvar( "vd_tg_status" ) != "" )
		{
			SetDvar( "vd_tg_status", "" );
			vd_tg_print_status();
		}

		if ( GetDvar( "vd_points" ) != "" )
		{
			points = GetDvarInt( "vd_points" );
			SetDvar( "vd_points", "" );
			players = get_players();
			for ( i = 0; i < players.size; i++ )
			{
				players[i] maps\_zombiemode_score::add_to_player_score( points );
			}
			iprintln( "^3VD^7 +" + points + " points each" );
		}
	}
}

vd_tg_print_status()
{
	state = "OFF";
	if ( vd_tg_active() )
	{
		state = "ON";
	}
	pity = "armed";
	if ( level.vd_tg_pity_used )
	{
		pity = "used";
	}
	else if ( level.vd_tg_ever_owned )
	{
		pity = "not needed (owned)";
	}
	iprintln( "^3VD box^7 boost " + state + "  players " + get_players().size + "  map has TG " + vd_tg_map_has_it() );
	iprintln( "^3VD box^7 hit " + level.vd_tg_hits + "/" + GetDvarInt( "vd_tg_pity" ) + "  pity " + pity + "  x" + vd_tg_mult() + "  multi " + GetDvarInt( "vd_tg_multi" ) );
}
