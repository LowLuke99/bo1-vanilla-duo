// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_bounty.gsc : Goal 9 - bounty board at the Mystery Box
//
//  From round vd_bounty_round (25) a player standing at the Mystery Box can
//  pay vd_bounty_cost (3000) points for one bounty zombie:
//    * hold [MELEE] for vd_bounty_hold (1.5) seconds next to the active box.
//      One button, no combos. Not [USE]: that buys a box spin.
//    * during a round only. Not in the round break, not in dog rounds, not
//      while the vd_boss boss is alive. One bounty alive at a time, at most
//      vd_bounty_per_round (1) bought per round.
//    * stock zombie, sprinting, red powerup glow (green if the map has no red)
//    * health = vd_bounty_hp (20) x a normal zombie's health for that round,
//      + vd_bounty_lvl_hp (1) x per average upgrade level above 1. The boss is 10x
//      + 0.5x per level, so the bounty is about twice a fresh boss (a late
//      Brute on a 5-kill streak can match it).
//    * nothing one-shots it: one player hit does at most vd_bounty_hitcap
//      (10%) of its max health, a Thunder Gun blast vd_bounty_tgcap (8%), a
//      trap or any other non-player kill vd_bounty_trapcap (4%), once every
//      2 seconds. A trap that tries to kill it throws it back to a zombie spawn
//      point with the health it has left, so it cannot be parked in a trap.
//      Insta-Kill and Nuke skip it. Traps never fling or ragdoll it. The
//      Shrink Ray, Shangri-La's minecart, Call of the Dead's freezing water
//      and its humangun skip it.
//    * if it falls out of the map, gets stuck, or a map script deletes it
//      (Ascension lander, Five's teleporter clean-up), it is respawned with
//      the health it had left.
//  Reward when it dies, to the killer (nearest living player if no player
//  killed it):
//    * always: a random Pack-a-Punched weapon from this map's box (only
//      weapons whose upgraded version is loaded; not one the player holds;
//      limited weapons follow the stock limit and vd_thundergun.gsc). Given
//      with the stock PaP give path: a full hand swaps out the held gun.
//    * vd_bounty_perk_chance % (33): a random perk the killer does not have,
//      from the perk machines on this map
//    * vd_bounty_pay_chance % (33): every player gets vd_bounty_pay (800)
//
//  Dvars:
//    vd_bounty 1|0            on / off (read at map start)
//    vd_bounty_round 25       first round the board is open
//    vd_bounty_cost 3000      price
//    vd_bounty_per_round 1    purchases per round
//    vd_bounty_hold 1.5       seconds to hold the buttons
//    vd_bounty_hp 20          health multiplier (boss: vd_boss_hp 10)
//    vd_bounty_lvl_hp 1       extra multiplier per average kit level above 1
//    vd_bounty_hitcap 0.1     max share of max health per player hit
//    vd_bounty_tgcap 0.08     max share per Thunder Gun blast
//    vd_bounty_trapcap 0.04   max share per trap / non-player hit (one per 2 s)
//    vd_bounty_perk_chance 33 percent chance of a free perk for the killer
//    vd_bounty_pay_chance 33  percent chance everyone gets vd_bounty_pay
//    vd_bounty_pay 800        points per player for that roll
//    vd_debug 0|1             print spawn, health and capped hits
//  Test shortcuts (host console):
//    vd_bounty_spawn 1        spawn a bounty now (free, ignores the rules)
//    vd_bounty_status 1       print the current state once
//
//  HUD: 1 client element, only while at the box (label + cost via SetValue).
//  Both labels are plain "..." strings (custom &"..." text draws nothing). Announcements use fixed iprintlnbold strings.
//
//  Hooks: none. Protection uses the stock per-zombie fields: overrideActorDamage
//  (runs in front of the normal damage override for every hit, traps
//  included), fire_damage_func / trap_reaction_func (common traps), .flung
//  (Shi No Numa flogger), thundergun_fling_func / thundergun_knockdown_func,
//  instakill_func, nuke_damage_func, ignore_water_damage, humangun_hit_response,
//  .shrinked (Shrink Ray + minecart).
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	vd_bty_strings();
	level thread vd_bty_boot();
}

init()
{
	vd_bty_strings();
	level thread vd_bty_boot();
}

vd_bty_strings()
{
	if ( is_true( level.vd_bty_strings_ready ) )
	{
		return;
	}
	level.vd_bty_strings_ready = true;
	level.vd_bty_ui = [];
	level.vd_bty_ui["hold"] = "HOLD... BOUNTY  cost ";
	level.vd_bty_ui["hint"] = "BOUNTY: hold [MELEE] here  cost ";
}

vd_bty_boot()
{
	if ( is_true( level.vd_bty_booted ) )
	{
		return;
	}
	level.vd_bty_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_bty_dvar_default( "vd_bounty", "1" );
	vd_bty_dvar_default( "vd_bounty_round", "25" );
	vd_bty_dvar_default( "vd_bounty_cost", "3000" );
	vd_bty_dvar_default( "vd_bounty_per_round", "1" );
	vd_bty_dvar_default( "vd_bounty_hold", "1.5" );
	vd_bty_dvar_default( "vd_bounty_hp", "20" );
	vd_bty_dvar_default( "vd_bounty_lvl_hp", "1" );
	vd_bty_dvar_default( "vd_bounty_hitcap", "0.1" );
	vd_bty_dvar_default( "vd_bounty_tgcap", "0.08" );
	vd_bty_dvar_default( "vd_bounty_trapcap", "0.04" );
	vd_bty_dvar_default( "vd_bounty_perk_chance", "33" );
	vd_bty_dvar_default( "vd_bounty_pay_chance", "33" );
	vd_bty_dvar_default( "vd_bounty_pay", "800" );
	vd_bty_dvar_default( "vd_debug", "0" );
	SetDvar( "vd_bounty_spawn", "" );
	SetDvar( "vd_bounty_status", "" );

	level.vd_bty = undefined;
	level.vd_bty_active = false;	// paid for and not dead yet (incl. respawns)
	level.vd_bty_in_round = false;
	level.vd_bty_round_buys = 0;
	level.vd_bty_announced = false;

	if ( GetDvarInt( "vd_bounty" ) != 1 )
	{
		return;
	}

	level thread vd_bty_round_watch();
	level thread vd_bty_shortcut_watch();
	level thread vd_bty_on_connect();

	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] thread vd_bty_player();
	}
}

vd_bty_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_bty_debug( msg )
{
	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		iprintln( "^1VD bounty^7 " + msg );
	}
}

// ---------------------------------------------------------------------------
//  Round state
// ---------------------------------------------------------------------------

vd_bty_round_watch()
{
	level endon( "end_game" );
	level thread vd_bty_round_end_watch();
	for ( ;; )
	{
		level waittill( "start_of_round" );
		level.vd_bty_in_round = true;
		level.vd_bty_round_buys = 0;

		if ( !level.vd_bty_announced && level.round_number >= GetDvarInt( "vd_bounty_round" ) && !vd_bty_dog_round() )
		{
			level.vd_bty_announced = true;
			iprintlnbold( "^1BOUNTY BOARD^7 open - hold [MELEE] at the Mystery Box" );
		}
	}
}

vd_bty_round_end_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "end_of_round" );
		level.vd_bty_in_round = false;
	}
}

vd_bty_dog_round()
{
	if ( IsDefined( level.flag ) && IsDefined( level.flag["dog_round"] ) && flag( "dog_round" ) )
	{
		return true;
	}
	return is_true( level.dog_intermission );
}

vd_bty_boss_alive()
{
	return IsDefined( level.vd_boss ) && IsAlive( level.vd_boss );
}

// True when the board takes a purchase right now (points not checked).
vd_bty_board_open()
{
	if ( GetDvarInt( "vd_bounty" ) != 1 || level.round_number < GetDvarInt( "vd_bounty_round" ) )
	{
		return false;
	}
	if ( !level.vd_bty_in_round || level.intermission || vd_bty_dog_round() || vd_bty_boss_alive() )
	{
		return false;
	}
	if ( level.vd_bty_active || level.vd_bty_round_buys >= GetDvarInt( "vd_bounty_per_round" ) )
	{
		return false;
	}
	return true;
}

// ---------------------------------------------------------------------------
//  Per-player hint and input. self = player
// ---------------------------------------------------------------------------

vd_bty_on_connect()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread vd_bty_player();
	}
}

vd_bty_player()
{
	self endon( "disconnect" );
	if ( is_true( self.vd_bty_started ) )
	{
		return;
	}
	self.vd_bty_started = true;

	// flag_wait errors if the flag does not exist yet.
	while ( !IsDefined( level.flag ) || !IsDefined( level.flag["begin_spawning"] ) )
	{
		wait 0.5;
	}
	flag_wait( "begin_spawning" );

	self thread vd_bty_input_loop();
}

vd_bty_text( x, align, color )
{
	hud = NewClientHudElem( self );
	hud.alignX = align;
	hud.alignY = "middle";
	hud.horzAlign = "center";
	hud.vertAlign = "middle";
	hud.x = x;
	hud.y = 70;
	hud.font = "default";
	hud.fontScale = 1.5;
	hud.color = color;
	hud.alpha = 0;
	hud.foreground = true;
	hud.hidewheninmenu = true;
	hud.sort = 5;
	return hud;
}

vd_bty_input_loop()
{
	self endon( "disconnect" );

	held = 0;
	need_release = false;
	state = "";
	shown_cost = -1;
	hint = undefined;

	for ( ;; )
	{
		wait 0.05;

		// One HUD element, made only at the box (BO1 shows about 31 per player).
		if ( !vd_bty_board_open() || !self vd_bty_player_ready() || !self vd_bty_near_box() )
		{
			if ( IsDefined( hint ) )
			{
				hint Destroy();
				hint = undefined;
			}
			held = 0;
			continue;
		}
		if ( !IsDefined( hint ) )
		{
			hint = self vd_bty_text( 0, "center", ( 1, 0.3, 0.3 ) );
			hint.alpha = 1;
			state = "";
			shown_cost = -1;
		}

		price = GetDvarInt( "vd_bounty_cost" );
		if ( price != shown_cost )
		{
			hint SetValue( price );
			shown_cost = price;
		}

		pressing = self MeleeButtonPressed();
		if ( !pressing )
		{
			need_release = false;
			held = 0;
			state = vd_bty_hint_state( hint, state, "hint" );
			continue;
		}
		if ( need_release )
		{
			continue;
		}

		state = vd_bty_hint_state( hint, state, "hold" );
		held += 0.05;
		if ( held >= vd_bty_hold_time() )
		{
			need_release = true;
			held = 0;
			self vd_bty_try_buy();
		}
	}
}

// Only these two labels are ever used.
vd_bty_hint_state( hint, state, want )
{
	if ( state == want )
	{
		return state;
	}
	if ( want == "hold" )
	{
		hint.label = level.vd_bty_ui["hold"];
	}
	else
	{
		hint.label = level.vd_bty_ui["hint"];
	}
	return want;
}

vd_bty_hold_time()
{
	t = GetDvarFloat( "vd_bounty_hold" );
	if ( t < 0.5 )
	{
		t = 0.5;
	}
	return t;
}

vd_bty_player_ready()
{
	if ( !is_player_valid( self ) || is_true( self.vd_menu_open ) )
	{
		return false;
	}
	return !self is_drinking();
}

// Next to the active Mystery Box (not while it is moving or hidden).
vd_bty_near_box()
{
	if ( !IsDefined( level.chests ) || !IsDefined( level.chest_index ) )
	{
		return false;
	}
	if ( IsDefined( level.flag["moving_chest_now"] ) && flag( "moving_chest_now" ) )
	{
		return false;
	}
	chest = level.chests[ level.chest_index ];
	if ( !IsDefined( chest ) || is_true( chest.hidden ) )
	{
		return false;
	}
	if ( abs( self.origin[2] - chest.origin[2] ) > 80 )
	{
		return false;
	}
	return DistanceSquared( ( self.origin[0], self.origin[1], 0 ), ( chest.origin[0], chest.origin[1], 0 ) ) < 120 * 120;
}

vd_bty_try_buy()
{
	if ( !vd_bty_board_open() )
	{
		return;
	}
	price = GetDvarInt( "vd_bounty_cost" );
	if ( price < 0 )
	{
		price = 0;
	}
	if ( self.score < price )
	{
		self iPrintLnBold( "^1BOUNTY^7 - not enough points" );
		self playlocalsound( "zmb_no_cha_ching" );
		return;
	}

	level.vd_bty_active = true;
	level.vd_bty_round_buys++;
	self maps\_zombiemode_score::minus_to_player_score( price );
	self playlocalsound( "zmb_cha_ching" );
	level thread vd_bty_start( self, price );
}

// ---------------------------------------------------------------------------
//  Spawning
// ---------------------------------------------------------------------------

vd_bty_start( buyer, price )
{
	level endon( "end_game" );

	level.vd_bty_max = undefined;
	ai = vd_bty_spawn( undefined );
	if ( !IsDefined( ai ) )
	{
		level.vd_bty_active = false;
		if ( IsDefined( buyer ) )
		{
			level.vd_bty_round_buys--;
		}
		if ( IsDefined( buyer ) && price > 0 )
		{
			buyer maps\_zombiemode_score::add_to_player_score( price );
			buyer iPrintLnBold( "^1BOUNTY^7 - no spawn point, points refunded" );
		}
		return;
	}

	iprintlnbold( "^1BOUNTY ZOMBIE^7 - kill it for a Pack-a-Punched weapon" );
	level thread vd_bty_watch( ai );
}

vd_bty_pick_spawner()
{
	if ( !IsDefined( level.enemy_spawns ) || level.enemy_spawns.size == 0 )
	{
		return undefined;
	}
	return level.enemy_spawns[ RandomInt( level.enemy_spawns.size ) ];
}

// Spawns the bounty. health_left is set when it is respawned.
vd_bty_spawn( health_left )
{
	level endon( "end_game" );

	if ( IsDefined( level.vd_bty ) && IsAlive( level.vd_bty ) )
	{
		vd_bty_debug( "a bounty is already alive" );
		return undefined;
	}

	ai = undefined;
	for ( tries = 0; tries < 30 && !IsDefined( ai ); tries++ )
	{
		spawner = vd_bty_pick_spawner();
		if ( IsDefined( spawner ) )
		{
			ai = spawn_zombie( spawner );
		}
		if ( !IsDefined( ai ) )
		{
			wait 1;
		}
	}
	if ( !IsDefined( ai ) )
	{
		vd_bty_debug( "^1spawn failed^7 after 30 tries" );
		return undefined;
	}

	level.vd_bty = ai;
	ai.vd_is_bounty = true;
	ai.ignore_round_spawn_failsafe = true;	// our own stuck check replaces it

	if ( !is_true( ai.zombie_init_done ) )
	{
		ai waittill( "zombie_init_done" );
	}
	if ( !IsDefined( ai ) || !IsAlive( ai ) )
	{
		return undefined;
	}

	ai vd_bty_set_health( health_left );
	ai vd_bty_protect();
	ai maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
	ai vd_bty_glow();

	ai thread vd_bty_keep_sprint();
	ai thread vd_bty_unmark();

	level.vd_bty_hp = ai.health;
	level.vd_bty_origin = ai.origin;
	vd_bty_debug( "spawned  hp " + ai.health + "/" + ai.maxhealth );
	return ai;
}

// self = bounty. Max health is fixed at the first spawn so respawns keep it.
vd_bty_set_health( health_left )
{
	if ( !IsDefined( level.vd_bty_max ) )
	{
		mult = GetDvarFloat( "vd_bounty_hp" );
		if ( mult < 1 )
		{
			mult = 1;
		}
		// Balance for kit levels (vd_classes.gsc), same idea as the boss.
		if ( IsDefined( level.vd_kit_avg_level ) && level.vd_kit_avg_level > 1 )
		{
			mult += GetDvarFloat( "vd_bounty_lvl_hp" ) * ( level.vd_kit_avg_level - 1 );
		}
		// Difficulty dial (vd_elites.gsc): +25% per step.
		hard = GetDvarInt( "vd_hard" );
		if ( hard > 3 )
		{
			hard = 3;
		}
		if ( hard > 0 )
		{
			mult *= 1 + 0.25 * hard;
		}
		level.vd_bty_max = int( level.zombie_health * mult );
		vd_bty_debug( "health " + mult + "x " + level.zombie_health );
	}

	self.maxhealth = level.vd_bty_max;
	if ( IsDefined( health_left ) && health_left > 0 && health_left < self.maxhealth )
	{
		self.health = health_left;
	}
	else
	{
		self.health = self.maxhealth;
	}
}

// self = bounty. Every stock per-zombie override that stops a one-shot.
vd_bty_protect()
{
	self.thundergun_fling_func = ::vd_bty_thundergun_hit;
	self.thundergun_knockdown_func = ::vd_bty_thundergun_knockdown;
	self.instakill_func = ::vd_bty_ignore;
	self.nuke_damage_func = ::vd_bty_ignore;
	self.no_gib = true;

	// Damage caps and traps.
	self.overrideActorDamage = ::vd_bty_damage;
	self.fire_damage_func = ::vd_bty_trap_hit;
	self.trap_reaction_func = ::vd_bty_trap_spin;
	self.flung = 1;
	self.vd_trap_next = 0;

	// Map specials.
	self.ignore_water_damage = true;			// Call of the Dead freezing water
	self.humangun_hit_response = ::vd_bty_ignore_arg;	// Call of the Dead humangun
	if ( IsDefined( level.shrink_models ) )
	{
		self.shrinked = true;				// Shrink Ray + minecart skip it
	}
}

vd_bty_glow()
{
	fx = level._effect["powerup_on_red"];
	if ( !IsDefined( fx ) )
	{
		fx = level._effect["powerup_on"];
	}
	if ( IsDefined( fx ) )
	{
		PlayFxOnTag( fx, self, "j_spine4" );
	}
}

// ---------------------------------------------------------------------------
//  Damage protection (same rules as vd_boss.gsc, own dvars)
// ---------------------------------------------------------------------------

vd_bty_ignore()
{
}

vd_bty_ignore_arg( arg )
{
}

vd_bty_cap( dvar, fallback )
{
	cap = GetDvarFloat( dvar );
	if ( cap <= 0 )
	{
		cap = fallback;
	}
	if ( cap > 1 )
	{
		cap = 1;
	}
	damage = int( self.maxhealth * cap );
	if ( damage < 1 )
	{
		damage = 1;
	}
	return damage;
}

// Runs for every hit on the bounty, in front of the normal damage override.
vd_bty_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
{
	if ( IsDefined( level.overrideActorDamage ) )
	{
		damage = self [[ level.overrideActorDamage ]]( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime );
	}
	if ( !IsDefined( damage ) || damage <= 0 )
	{
		return damage;
	}

	if ( IsDefined( attacker ) && IsPlayer( attacker ) )
	{
		cap = vd_bty_cap( "vd_bounty_hitcap", 0.1 );
		if ( damage > cap )
		{
			vd_bty_debug( "hit capped " + damage + " -> " + cap );
			damage = cap;
		}
		if ( damage >= self.health )
		{
			self.vd_bty_killer = attacker;
		}
		return damage;
	}

	return self vd_bty_world_damage( damage );
}

// Trap, map script or world damage: one capped hit per 2 s. A hit that was
// meant to kill (traps ragdoll first, then kill) sends the bounty back to a
// spawn point, so a ragdolled or parked bounty never stays in the trap.
vd_bty_world_damage( damage )
{
	if ( GetTime() < self.vd_trap_next )
	{
		return 0;
	}
	self.vd_trap_next = GetTime() + 2000;

	lethal = damage >= self.health;
	cap = vd_bty_cap( "vd_bounty_trapcap", 0.04 );
	if ( damage > cap )
	{
		vd_bty_debug( "trap hit capped " + damage + " -> " + cap );
		damage = cap;
	}
	if ( lethal && damage < self.health )
	{
		self.vd_bty_respawn = true;
	}
	return damage;
}

// Common electric / fire traps call this instead of their kill.
vd_bty_trap_hit( trap )
{
	self DoDamage( self.health + 666, self.origin, trap );
}

// Common spinning traps (and Ascension's centrifuge) call this before they
// ragdoll the zombie. Take the capped hit, then hold this trap thread until
// the bounty dies or is respawned, so the ragdoll never runs on it.
vd_bty_trap_spin( trap )
{
	self DoDamage( self.health + 666, self.origin, trap );
	self waittill( "death" );
}

// Traps mark a zombie for death and then skip it (Nuke skips it too). Clear
// the mark so the bounty can still attack and be hit again.
vd_bty_unmark()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 0.5;
		if ( is_true( self.marked_for_death ) )
		{
			wait 2;
			self.marked_for_death = undefined;
		}
	}
}

// Called instead of the fling: capped damage, no ragdoll, no launch.
vd_bty_thundergun_hit( player )
{
	self endon( "death" );
	damage = vd_bty_cap( "vd_bounty_tgcap", 0.08 );
	vd_bty_debug( "Thunder Gun blast -" + damage );
	self playsound( "fly_thundergun_forcehit" );
	self DoDamage( damage, player.origin, player );
	if ( self.health <= 0 )
	{
		player maps\_zombiemode_score::player_add_points( "thundergun_fling", 30 );
	}
}

// Called instead of the knockdown damage. The stock knockdown then adds its
// small fixed damage and pain animation.
vd_bty_thundergun_knockdown( player, gib )
{
	self endon( "death" );
	damage = vd_bty_cap( "vd_bounty_tgcap", 0.08 );
	if ( IsDefined( level.zombie_vars["thundergun_knockdown_damage"] ) )
	{
		damage = damage - level.zombie_vars["thundergun_knockdown_damage"];
	}
	if ( damage < 1 )
	{
		damage = 1;
	}
	self DoDamage( damage, player.origin, player );
}

// Other stock code can reset the run speed; put the sprint back.
vd_bty_keep_sprint()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 2;
		if ( is_true( self.has_legs ) && IsDefined( self.zombie_move_speed ) && self.zombie_move_speed != "sprint" )
		{
			self maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
		}
	}
}

// ---------------------------------------------------------------------------
//  Watcher: death, deletion by a map script, trap throw, stuck, out of map
// ---------------------------------------------------------------------------

vd_bty_watch( ai )
{
	level endon( "end_game" );
	prev = ai.origin;
	still = 0;
	tick = 0;
	for ( ;; )
	{
		wait 0.25;

		if ( !IsDefined( ai ) )
		{
			vd_bty_respawn( undefined, "removed by a map script" );
			return;
		}
		if ( !IsAlive( ai ) )
		{
			vd_bty_died( ai );
			return;
		}

		level.vd_bty_hp = ai.health;
		if ( ai.origin[2] < level.zombie_vars["below_world_check"] )
		{
			vd_bty_respawn( ai, "fell out of the map" );
			return;
		}
		level.vd_bty_origin = ai.origin;

		if ( is_true( ai.vd_bty_respawn ) )
		{
			vd_bty_respawn( ai, "thrown out of a trap" );
			return;
		}

		tick++;
		if ( tick % 4 != 0 )
		{
			continue;
		}
		still = vd_bty_still_count( ai, prev, still );
		prev = ai.origin;
		if ( still >= 20 )
		{
			vd_bty_respawn( ai, "stuck" );
			return;
		}
	}
}

// Seconds without moving 24 units while no player is near and it is not
// tearing down a barrier.
vd_bty_still_count( ai, prev, still )
{
	if ( vd_bty_player_near( ai.origin, 150 ) )
	{
		return 0;
	}
	if ( IsDefined( ai.lastchunk_destroy_time ) && GetTime() - ai.lastchunk_destroy_time < 8000 )
	{
		return 0;
	}
	if ( DistanceSquared( ai.origin, prev ) < 576 )
	{
		return still + 1;
	}
	return 0;
}

vd_bty_player_near( origin, radius )
{
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( DistanceSquared( players[i].origin, origin ) < radius * radius )
		{
			return true;
		}
	}
	return false;
}

// Spawns a fresh bounty with the health left, then removes the old one. The
// old one stays (and keeps the round open) until the new one exists.
vd_bty_respawn( old, reason )
{
	level endon( "end_game" );
	health_left = level.vd_bty_hp;
	vd_bty_debug( reason + " - respawning with hp " + health_left );
	level.vd_bty = undefined;

	fresh = vd_bty_spawn( health_left );
	while ( !IsDefined( fresh ) )
	{
		if ( IsDefined( old ) && IsAlive( old ) )
		{
			// No spawn point worked: keep the old bounty and try again later.
			old.vd_bty_respawn = false;
			level.vd_bty = old;
			level thread vd_bty_watch( old );
			return;
		}
		// Paid for and gone: keep trying until it is back.
		wait 2;
		fresh = vd_bty_spawn( health_left );
	}

	level thread vd_bty_watch( fresh );
	if ( IsDefined( old ) )
	{
		old Delete();
	}
}

// ---------------------------------------------------------------------------
//  Reward
// ---------------------------------------------------------------------------

vd_bty_died( ai )
{
	killer = ai.vd_bty_killer;
	origin = level.vd_bty_origin;
	level.vd_bty = undefined;
	level.vd_bty_active = false;
	level.vd_bty_max = undefined;
	level notify( "vd_bounty_killed" );

	iprintlnbold( "^1BOUNTY^7 down! Pack-a-Punched weapon for the killer" );
	level thread vd_bty_reward( killer, origin );
}

vd_bty_reward( killer, origin )
{
	level endon( "end_game" );

	player = vd_bty_wait_for_winner( killer, origin );
	if ( !IsDefined( player ) )
	{
		return;
	}

	weapon = vd_bty_pick_weapon( player );
	if ( IsDefined( weapon ) )
	{
		vd_bty_debug( "reward " + weapon );
		// Mid-switch the held gun is "none" and the stock code stops the game.
		for ( t = 0; t < 40 && IsDefined( player ) && player GetCurrentWeapon() == "none"; t++ )
		{
			wait 0.25;
		}
		if ( !IsDefined( player ) )
		{
			return;
		}
		if ( player GetCurrentWeapon() == "none" )
		{
			player GiveWeapon( weapon );
			player SwitchToWeapon( weapon );
			return;
		}
		player maps\_zombiemode_weapons::weapon_give( weapon );
	}
	else
	{
		player iPrintLnBold( "^1BOUNTY^7 - no Pack-a-Punch weapon left to give" );
	}

	if ( RandomInt( 100 ) < GetDvarInt( "vd_bounty_perk_chance" ) )
	{
		perk = player vd_bty_pick_perk();
		if ( IsDefined( perk ) )
		{
			player maps\_zombiemode_perks::give_perk( perk );
			iprintlnbold( "^2BOUNTY BONUS^7 - free perk for the killer" );
		}
	}

	if ( RandomInt( 100 ) < GetDvarInt( "vd_bounty_pay_chance" ) )
	{
		vd_bty_pay_everyone();
	}
}

vd_bty_pay_everyone()
{
	pay = int( GetDvarInt( "vd_bounty_pay" ) / 10 ) * 10;
	if ( pay <= 0 )
	{
		return;
	}
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		players[i] maps\_zombiemode_score::add_to_player_score( pay );
	}
	iprintlnbold( "^3BOUNTY BONUS^7 - points for everyone" );
}

// The killer, or the nearest living player. Waits (up to 60 s) until that
// player can safely take a weapon: not downed, not drinking a perk, not
// holding a perk bottle / PaP knuckle crack / revive syrette.
vd_bty_wait_for_winner( killer, origin )
{
	player = killer;
	for ( waited = 0; waited < 60; waited += 0.5 )
	{
		if ( !IsDefined( player ) || !IsPlayer( player ) || player.sessionstate != "playing" )
		{
			player = vd_bty_nearest_player( origin );
		}
		if ( IsDefined( player ) && player vd_bty_can_take() )
		{
			return player;
		}
		wait 0.5;
	}
	if ( IsDefined( player ) && is_player_valid( player ) )
	{
		return player;
	}
	return vd_bty_nearest_player( origin );
}

vd_bty_nearest_player( origin )
{
	best = undefined;
	best_d = 0;
	players = get_players();
	for ( i = 0; i < players.size; i++ )
	{
		if ( !is_player_valid( players[i] ) )
		{
			continue;
		}
		d = DistanceSquared( players[i].origin, origin );
		if ( !IsDefined( best ) || d < best_d )
		{
			best = players[i];
			best_d = d;
		}
	}
	return best;
}

vd_bty_can_take()
{
	if ( !is_player_valid( self ) || self is_drinking() )
	{
		return false;
	}
	current = self GetCurrentWeapon();
	if ( current == "none" || IsSubStr( current, "zombie_perk_bottle" ) || IsSubStr( current, "knuckle_crack" ) || IsSubStr( current, "syrette" ) )
	{
		return false;
	}
	return true;
}

// Random upgraded weapon: base weapon is in this map's box, its upgraded
// version is loaded (included) on this map, the player holds neither, and
// limited / toggle weapons follow the stock box rules.
vd_bty_pick_weapon( player )
{
	options = [];
	keys = GetArrayKeys( level.zombie_weapons );
	for ( i = 0; i < keys.size; i++ )
	{
		if ( vd_bty_weapon_ok( keys[i], player ) )
		{
			options[ options.size ] = level.zombie_weapons[ keys[i] ].upgrade_name;
		}
	}
	if ( options.size == 0 )
	{
		return undefined;
	}
	options = array_randomize( options );
	return options[ RandomInt( options.size ) ];
}

vd_bty_weapon_ok( name, player )
{
	w = level.zombie_weapons[ name ];
	if ( !is_true( w.is_in_box ) || !IsDefined( w.upgrade_name ) )
	{
		return false;
	}
	if ( !IsDefined( level.zombie_include_weapons ) || !IsDefined( level.zombie_include_weapons[ w.upgrade_name ] ) )
	{
		return false;
	}
	if ( IsSubStr( name, "knife_ballistic" ) )
	{
		return false;	// bowie / sickle variants are given by special code
	}
	if ( player maps\_zombiemode_weapons::has_weapon_or_upgrade( name ) )
	{
		return false;
	}
	if ( IsDefined( level.zombie_weapon_toggles ) && IsDefined( level.zombie_weapon_toggles[ name ] ) && !level.zombie_weapon_toggles[ name ].active )
	{
		return false;
	}
	return !vd_bty_limited_full( name );
}

// Stock limited-weapon count (players, PaP machine, box, random-weapon
// powerups), with vd_thundergun.gsc's one-Thunder-Gun-per-player rule.
vd_bty_limited_full( name )
{
	if ( !IsDefined( level.limited_weapons ) || !IsDefined( level.limited_weapons[ name ] ) )
	{
		return false;
	}

	players = get_players();
	count = 0;
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] maps\_zombiemode_weapons::has_weapon_or_upgrade( name ) )
		{
			count++;
		}
	}
	count += vd_bty_limited_elsewhere( name );

	limit = level.limited_weapons[ name ];
	if ( name == "thundergun_zm" && GetDvarInt( "vd_tg" ) == 1 && GetDvarInt( "vd_tg_multi" ) == 1 && players.size > limit )
	{
		limit = players.size;
	}
	return count >= limit;
}

vd_bty_limited_elsewhere( name )
{
	count = 0;
	pap_triggers = GetEntArray( "zombie_vending_upgrade", "targetname" );
	for ( k = 0; k < pap_triggers.size; k++ )
	{
		if ( IsDefined( pap_triggers[k].current_weapon ) && pap_triggers[k].current_weapon == name )
		{
			count++;
		}
	}
	if ( IsDefined( level.chests ) )
	{
		for ( c = 0; c < level.chests.size; c++ )
		{
			if ( IsDefined( level.chests[c].chest_origin ) && IsDefined( level.chests[c].chest_origin.weapon_string ) && level.chests[c].chest_origin.weapon_string == name )
			{
				count++;
			}
		}
	}
	if ( IsDefined( level.random_weapon_powerups ) )
	{
		for ( p = 0; p < level.random_weapon_powerups.size; p++ )
		{
			if ( IsDefined( level.random_weapon_powerups[p] ) && level.random_weapon_powerups[p].base_weapon == name )
			{
				count++;
			}
		}
	}
	return count;
}

// self = player. A perk from a machine on this map that the player lacks
// (same list as the stock random-perk code).
vd_bty_pick_perk()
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
		if ( IsDefined( self.perk_purchased ) && self.perk_purchased == perk )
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
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_bty_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_bounty_spawn" ) != "" )
		{
			SetDvar( "vd_bounty_spawn", "" );
			if ( level.vd_bty_active )
			{
				iprintln( "^1VD bounty^7 a bounty is already out" );
			}
			else
			{
				level.vd_bty_active = true;
				level thread vd_bty_start( undefined, 0 );
			}
		}

		if ( GetDvar( "vd_bounty_status" ) != "" )
		{
			SetDvar( "vd_bounty_status", "" );
			vd_bty_print_status();
		}
	}
}

vd_bty_print_status()
{
	alive = "none";
	if ( IsDefined( level.vd_bty ) && IsAlive( level.vd_bty ) )
	{
		alive = "hp " + level.vd_bty.health + "/" + level.vd_bty.maxhealth;
	}
	iprintln( "^1VD bounty^7 open " + vd_bty_board_open() + "  active " + level.vd_bty_active + "  bounty " + alive );
	iprintln( "^1VD bounty^7 round " + level.round_number + "/" + GetDvarInt( "vd_bounty_round" ) + "  bought " + level.vd_bty_round_buys + "/" + GetDvarInt( "vd_bounty_per_round" ) + "  cost " + GetDvarInt( "vd_bounty_cost" ) + "  x" + GetDvarFloat( "vd_bounty_hp" ) );
	iprintln( "^1VD bounty^7 caps hit " + GetDvarFloat( "vd_bounty_hitcap" ) + "  TG " + GetDvarFloat( "vd_bounty_tgcap" ) + "  trap " + GetDvarFloat( "vd_bounty_trapcap" ) );
}
