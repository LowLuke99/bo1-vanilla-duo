// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_boss.gsc : Goal 4 - boss zombie after every dog round
//
//  When a dog round ends, the stock Max Ammo drop is skipped. At the start of
//  the next round one boss zombie spawns:
//    * stock zombie model, sprinting, green powerup glow on its body
//    * health = vd_boss_hp x a normal zombie's health for that round
//    * Thunder Gun: each blast does at most vd_boss_tgcap of its max health
//      and never flings it. Normal guns hurt it normally.
//    * immune to Insta-Kill and Nuke (they would skip the fight)
//    * nothing one-shots it: one hit from a player does at most vd_boss_hitcap
//      of its max health, and a trap (or any other non-player kill) does at
//      most vd_boss_trapcap, once every 2 seconds. Traps never fling it.
//    * more health when kits level up: + vd_boss_lvl_hp x per average kit
//      level above 1 (vd_classes.gsc)
//    * if it falls out of the map or gets stuck, it is respawned at a zombie
//      spawn point with the health it had left
//    * when it dies it drops a Max Ammo
//    * BOSS TYPES (vd_boss_types 1): which boss comes depends on the round.
//      The list and the powers of the newer ones are in vd_bosspower.gsc.
//        BRUTE     1.5x health, runs instead of sprinting, body shots do 50%
//                  (headshots and the knife do full damage)
//        STALKER   0.9x health, no glow until it has lost 25% of its health
//        SPLITTER  when it dies, 4 sprinting zombies with 2x health come for
//                  you; the Max Ammo drops when they are dead too
//    * BOSS STREAK: every boss killed this game gives the next one
//      +vd_boss_streak_hp x health (at most +5x), and from the 2nd kill on each boss also
//      drops a random Double Points / Insta-Kill / Carpenter
//    * ENRAGE: alive longer than vd_boss_enrage (90) seconds, it hits twice
//      as hard and takes 25% less damage. No kiting it forever.
//    * vd_hard (vd_elites.gsc): +25% health per step
//  Maps without dog rounds (Five, Ascension, Call of the Dead, Shangri-La,
//  Moon) are unchanged. Ascension monkeys are skipped on purpose: their Max
//  Ammo drop sits inside the map-only monkey script.
//
//  Dvars:
//    vd_boss 1|0         on / off (0 = stock dog round Max Ammo, no boss)
//    vd_boss_hp 10       boss health multiplier
//    vd_boss_tgcap 0.15  max share of boss max health per Thunder Gun blast
//    vd_boss_hitcap 0.2  max share of boss max health per hit from a player
//    vd_boss_trapcap 0.08  max share per trap hit (one every 2 s)
//    vd_boss_lvl_hp 0.5  extra health multiplier per average kit level above 1
//    vd_boss_types 1|0   Brute / Stalker / Splitter (0 = plain boss)
//    vd_boss_streak_hp 1 extra health multiplier per boss already killed
//    vd_boss_enrage 90   seconds before it enrages (0 = never)
//    vd_boss_late 15     from this round a boss also comes without dogs ...
//    vd_boss_every 3     ... when the last one was this many rounds ago
//    vd_debug 0|1        print boss spawn, health and Thunder Gun hits
//  Test shortcuts (host console):
//    vd_boss_dogs 1      next round is a dog round, and ends this round now
//    vd_boss_spawn 1     spawn a boss right now
//    vd_boss_status 1    print the current state once
//
//  Hooks: replacefunc on maps\_zombiemode_ai_dogs::dog_round_aftermath (stock
//  body, drop made conditional). Thunder Gun, Insta-Kill and Nuke use the
//  stock per-zombie override fields (thundergun_fling_func,
//  thundergun_knockdown_func, instakill_func, nuke_damage_func). Damage caps
//  use the per-entity overrideActorDamage, which runs in front of the stock
//  damage override for every hit, traps included. Common traps use
//  fire_damage_func / trap_reaction_func; Shi No Numa's flogger skips any
//  zombie with .flung set.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

main()
{
	level thread vd_boss_boot();
}

init()
{
	level thread vd_boss_boot();
}

vd_boss_boot()
{
	if ( is_true( level.vd_boss_booted ) )
	{
		return;
	}
	level.vd_boss_booted = true;

	if ( GetDvar( "zombiemode" ) != "1" )
	{
		return;
	}

	vd_boss_dvar_default( "vd_boss", "1" );
	vd_boss_dvar_default( "vd_boss_hp", "10" );
	vd_boss_dvar_default( "vd_boss_tgcap", "0.15" );
	vd_boss_dvar_default( "vd_boss_hitcap", "0.2" );
	vd_boss_dvar_default( "vd_boss_trapcap", "0.08" );
	vd_boss_dvar_default( "vd_boss_lvl_hp", "0.5" );
	vd_boss_dvar_default( "vd_boss_types", "1" );
	vd_boss_dvar_default( "vd_boss_streak_hp", "1" );
	vd_boss_dvar_default( "vd_boss_enrage", "90" );
	vd_boss_dvar_default( "vd_boss_every", "3" );
	vd_boss_dvar_default( "vd_boss_late", "15" );
	vd_boss_dvar_default( "vd_hard", "0" );
	vd_boss_dvar_default( "vd_debug", "0" );
	SetDvar( "vd_boss_dogs", "" );
	SetDvar( "vd_boss_spawn", "" );
	SetDvar( "vd_boss_status", "" );

	level.vd_boss_pending = false;
	level.vd_boss = undefined;
	level.vd_boss_kills = 0;
	level.vd_boss_round = 0;
	level.vd_boss_type = "plain";
	level.vd_boss_born = 0;
	level.vd_boss_enraged = false;

	if ( GetDvarInt( "vd_boss" ) != 1 )
	{
		return;
	}

	replacefunc( maps\_zombiemode_ai_dogs::dog_round_aftermath, ::vd_boss_dog_round_aftermath );

	level thread vd_boss_round_watch();
	level thread vd_boss_shortcut_watch();
}

vd_boss_dvar_default( name, value )
{
	if ( GetDvar( name ) == "" )
	{
		SetDvar( name, value );
	}
}

vd_boss_enabled()
{
	return GetDvarInt( "vd_boss" ) == 1;
}

vd_boss_debug( msg )
{
	if ( GetDvarInt( "vd_debug" ) == 1 )
	{
		iprintln( "^1VD boss^7 " + msg );
	}
}

// ---------------------------------------------------------------------------
//  Replacement for dog_round_aftermath: stock body, Max Ammo only when the
//  boss feature is off.
// ---------------------------------------------------------------------------

vd_boss_dog_round_aftermath()
{
	level waittill( "last_dog_down" );

	level thread maps\_zombiemode_audio::change_zombie_music( "dog_end" );

	power_up_origin = level.last_dog_origin;

	if ( vd_boss_enabled() )
	{
		level.vd_boss_pending = true;
		vd_boss_debug( "dog round over - no Max Ammo, boss next round" );
	}
	else if( IsDefined( power_up_origin ) )
	{
		level thread maps\_zombiemode_powerups::specific_powerup_drop( "full_ammo", power_up_origin );
	}

	wait(2);
	clientnotify( "dog_stop" );
	wait(6);
	level.dog_intermission = false;
}

// ---------------------------------------------------------------------------
//  Spawning
// ---------------------------------------------------------------------------

vd_boss_round_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		level waittill( "start_of_round" );

		if ( flag( "dog_round" ) )
		{
			continue;
		}
		if ( level.round_number >= GetDvarInt( "vd_boss_late" ) && level.round_number - level.vd_boss_round >= GetDvarInt( "vd_boss_every" ) )
		{
			level.vd_boss_pending = true;
		}
		if ( !level.vd_boss_pending )
		{
			continue;
		}
		level.vd_boss_pending = false;
		level.vd_boss_round = level.round_number;

		if ( !vd_boss_enabled() )
		{
			continue;
		}

		wait 3;
		level thread vd_boss_spawn( undefined );
	}
}

// Spawns the boss. health_left is set when respawning a stuck boss.
vd_boss_spawn( health_left )
{
	level endon( "end_game" );

	if ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) )
	{
		vd_boss_debug( "a boss is already alive" );
		return undefined;
	}

	ai = undefined;
	for ( tries = 0; tries < 30 && !IsDefined( ai ); tries++ )
	{
		if ( IsDefined( level.enemy_spawns ) && level.enemy_spawns.size > 0 )
		{
			spawner = level.enemy_spawns[ RandomInt( level.enemy_spawns.size ) ];
			ai = spawn_zombie( spawner );
		}
		if ( !IsDefined( ai ) )
		{
			wait 1;
		}
	}

	if ( !IsDefined( ai ) )
	{
		vd_boss_debug( "^1spawn failed^7 after 30 tries" );
		return undefined;
	}

	level.vd_boss = ai;
	ai.vd_is_boss = true;
	ai.ignore_round_spawn_failsafe = true;	// our own stuck check replaces it

	// A new boss (not a stuck respawn) rolls its type and starts the enrage clock.
	fresh = !IsDefined( health_left );
	if ( fresh )
	{
		level.vd_boss_type = vd_boss_pick_type();
		level.vd_boss_born = GetTime();
		level.vd_boss_enraged = false;
	}

	if ( !is_true( ai.zombie_init_done ) )
	{
		ai waittill( "zombie_init_done" );
	}
	if ( !IsDefined( ai ) || !IsAlive( ai ) )
	{
		return undefined;
	}

	mult = GetDvarFloat( "vd_boss_hp" );
	if ( mult < 1 )
	{
		mult = 1;
	}
	// Balance for kit levels (vd_classes.gsc).
	if ( IsDefined( level.vd_kit_avg_level ) && level.vd_kit_avg_level > 1 )
	{
		mult += GetDvarFloat( "vd_boss_lvl_hp" ) * ( level.vd_kit_avg_level - 1 );
	}
	// Boss streak: every boss already killed makes this one tougher.
	streak = level.vd_boss_kills;
	if ( streak > 5 )
	{
		streak = 5;
	}
	mult += GetDvarFloat( "vd_boss_streak_hp" ) * streak;
	mult *= scripts\sp\zom\vd_bosspower::vd_bp_health( level.vd_boss_type );
	mult *= 1 + 0.25 * vd_boss_hard();
	if ( is_true( level.vd_boss_final ) )
	{
		mult *= 1.7;	// arena final boss, on top of the Overlord's 1.5 (vd_arena.gsc)
	}
	full = int( level.zombie_health * mult );
	ai.maxhealth = full;
	if ( IsDefined( health_left ) && health_left > 0 && health_left < ai.maxhealth )
	{
		ai.health = health_left;
	}
	else
	{
		ai.health = full;
	}
	ai.maxhealth = full;	// writing health changes maxhealth too

	ai.thundergun_fling_func = ::vd_boss_thundergun_hit;
	ai.thundergun_knockdown_func = ::vd_boss_thundergun_knockdown;
	ai.instakill_func = ::vd_boss_ignore;
	ai.nuke_damage_func = ::vd_boss_ignore;
	ai.no_gib = true;

	// Damage caps and traps.
	ai.overrideActorDamage = ::vd_boss_damage;
	ai.fire_damage_func = ::vd_boss_trap_hit;
	ai.trap_reaction_func = ::vd_boss_trap_spin;
	ai.flung = 1;
	ai.vd_trap_next = 0;

	ai.vd_boss_speed = scripts\sp\zom\vd_bosspower::vd_bp_speed( level.vd_boss_type );
	ai maps\_zombiemode_spawner::set_zombie_run_cycle( ai.vd_boss_speed );

	// The Stalker shows its glow only once a player hurts it.
	ai.vd_glowing = false;
	if ( level.vd_boss_type != "stalker" )
	{
		ai vd_boss_glow();
	}
	if ( level.vd_boss_enraged )
	{
		ai vd_boss_apply_enrage();
	}

	ai thread vd_boss_death_watch();
	ai thread vd_boss_enrage_watch();
	ai thread vd_boss_keep_sprint();
	ai thread vd_boss_stuck_watch();
	ai thread vd_boss_health_debug();
	ai thread vd_boss_unmark();
	ai scripts\sp\zom\vd_bosspower::vd_bp_start( level.vd_boss_type );

	if ( fresh && is_true( level.vd_boss_final ) )
	{
		iprintlnbold( "^1THE FINAL BOSS^7 - kill it to clear the arena" );
	}
	else if ( fresh )
	{
		scripts\sp\zom\vd_bosspower::vd_bp_announce( level.vd_boss_type );
	}
	vd_boss_debug( "spawned " + level.vd_boss_type + "  hp " + ai.health + "/" + ai.maxhealth + "  (" + mult + "x " + level.zombie_health + ")" );
	return ai;
}

vd_boss_hard()
{
	hard = GetDvarInt( "vd_hard" );
	if ( hard < 0 )
	{
		return 0;
	}
	if ( hard > 3 )
	{
		return 3;
	}
	return hard;
}

vd_boss_pick_type()
{
	if ( GetDvarInt( "vd_boss_types" ) != 1 )
	{
		return "plain";
	}
	return scripts\sp\zom\vd_bosspower::vd_bp_pick();
}

// self = boss
vd_boss_glow()
{
	if ( is_true( self.vd_glowing ) )
	{
		return;
	}
	self.vd_glowing = true;
	if ( IsDefined( level._effect["powerup_on"] ) )
	{
		PlayFxOnTag( level._effect["powerup_on"], self, "j_spine4" );
	}
}

vd_boss_enrage_watch()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 1;
		limit = GetDvarInt( "vd_boss_enrage" );
		if ( level.vd_boss_enraged || limit <= 0 )
		{
			continue;
		}
		if ( GetTime() - level.vd_boss_born >= limit * 1000 )
		{
			level.vd_boss_enraged = true;
			self vd_boss_apply_enrage();
			iprintln( "^1BOSS ENRAGED^7 - it hits twice as hard" );
		}
	}
}

// Stock zombies hit for 60 (meleeDamage).
vd_boss_apply_enrage()
{
	base = 60;
	if ( IsDefined( self.meleeDamage ) )
	{
		base = self.meleeDamage;
	}
	if ( !is_true( self.vd_enraged ) )
	{
		self.vd_enraged = true;
		self.meleeDamage = base * 2;
	}
}

// ---------------------------------------------------------------------------
//  Boss behaviour
// ---------------------------------------------------------------------------

vd_boss_ignore()
{
}

vd_boss_cap( dvar, fallback )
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

// Runs for every hit on the boss, in front of the normal damage override
// (stock, or the kit one from vd_classes.gsc). Caps the result so no single
// hit, trap or script kill can one-shot it.
vd_boss_damage( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, sHitLoc, modelIndex, psOffsetTime )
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
		if ( level.vd_boss_type == "brute" && meansofdeath != "MOD_MELEE" && !( IsDefined( sHitLoc ) && ( sHitLoc == "head" || sHitLoc == "helmet" ) ) )
		{
			damage = int( damage * 0.5 );
		}
		if ( is_true( self.vd_enraged ) )
		{
			damage = int( damage * 0.75 );
		}
		damage = self scripts\sp\zom\vd_bosspower::vd_bp_filter( damage, attacker, meansofdeath );
		if ( damage < 1 )
		{
			damage = 1;
		}
		cap = vd_boss_cap( "vd_boss_hitcap", 0.2 );
		if ( damage > cap )
		{
			vd_boss_debug( "hit capped " + damage + " -> " + cap );
			damage = cap;
		}
		// The Stalker shows itself once it has lost a quarter of its health.
		if ( level.vd_boss_type == "stalker" && !is_true( self.vd_glowing ) && self.health - damage < self.maxhealth * 0.75 )
		{
			self vd_boss_glow();
		}
		return damage;
	}

	// Trap, map script or world damage.
	if ( GetTime() < self.vd_trap_next )
	{
		return 0;
	}
	self.vd_trap_next = GetTime() + 2000;
	cap = vd_boss_cap( "vd_boss_trapcap", 0.08 );
	if ( damage > cap )
	{
		vd_boss_debug( "trap hit capped " + damage + " -> " + cap );
		damage = cap;
	}
	return damage;
}

// Common electric / fire traps call this instead of their kill.
vd_boss_trap_hit( trap )
{
	self DoDamage( self.health + 666, self.origin, trap );
}

// Common spinning traps call this before they ragdoll the zombie. Take the
// capped hit, then hold this trap thread until the boss dies so the ragdoll
// never runs on a live boss.
vd_boss_trap_spin( trap )
{
	self DoDamage( self.health + 666, self.origin, trap );
	self waittill( "death" );
}

// Traps mark a zombie for death and then skip it. Clear the mark so the boss
// can still attack, give points and be hit by the trap again.
vd_boss_unmark()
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

vd_boss_tg_damage()
{
	cap = GetDvarFloat( "vd_boss_tgcap" );
	if ( cap <= 0 )
	{
		cap = 0.15;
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

// Called instead of the fling: capped damage, no ragdoll, no launch.
vd_boss_thundergun_hit( player )
{
	self endon( "death" );
	damage = vd_boss_tg_damage();
	vd_boss_debug( "Thunder Gun blast -" + damage );
	self playsound( "fly_thundergun_forcehit" );
	self DoDamage( damage, player.origin, player );
	if ( self.health <= 0 )
	{
		player maps\_zombiemode_score::player_add_points( "thundergun_fling", 30 );
	}
}

// Called instead of the knockdown damage. The stock knockdown then adds its
// small fixed damage and pain animation.
vd_boss_thundergun_knockdown( player, gib )
{
	self endon( "death" );
	damage = vd_boss_tg_damage();
	if ( IsDefined( level.zombie_vars["thundergun_knockdown_damage"] ) )
	{
		damage = damage - level.zombie_vars["thundergun_knockdown_damage"];
	}
	if ( damage < 1 )
	{
		damage = 1;
	}
	vd_boss_debug( "Thunder Gun knockdown -" + damage + " (+ stock knockdown)" );
	self DoDamage( damage, player.origin, player );
}

vd_boss_death_watch()
{
	last_good = self.origin;
	self thread vd_boss_track_origin();

	self waittill( "death" );

	// "death" also fires when the entity is deleted (stuck respawn).
	if ( !IsDefined( self ) || is_true( self.vd_respawning ) )
	{
		return;
	}

	if ( IsDefined( self.vd_last_good_origin ) )
	{
		last_good = self.vd_last_good_origin;
	}
	level.vd_boss = undefined;
	streak = level.vd_boss_kills;
	level.vd_boss_kills++;
	type = level.vd_boss_type;

	iprintlnbold( "^1BOSS^7 down!" );
	level notify( "vd_boss_killed" );
	level thread vd_boss_loot( last_good, type, streak );
}

// Max Ammo (after the splits for a Splitter) + a streak power-up.
vd_boss_loot( origin, type, streak )
{
	level endon( "end_game" );
	if ( type == "splitter" )
	{
		vd_boss_splits( 4 );
	}
	level thread maps\_zombiemode_powerups::specific_powerup_drop( "full_ammo", origin );

	if ( streak >= 1 )
	{
		bonus = vd_boss_bonus_powerup();
		if ( IsDefined( bonus ) )
		{
			wait 0.5;
			level thread maps\_zombiemode_powerups::specific_powerup_drop( bonus, origin + ( 0, 0, 40 ) );
		}
	}
}

vd_boss_bonus_powerup()
{
	options = [];
	names = array( "double_points", "insta_kill", "carpenter" );
	for ( i = 0; i < names.size; i++ )
	{
		if ( IsDefined( level.zombie_powerups ) && IsDefined( level.zombie_powerups[ names[i] ] ) )
		{
			options[ options.size ] = names[i];
		}
	}
	if ( options.size == 0 )
	{
		return undefined;
	}
	return options[ RandomInt( options.size ) ];
}

// Spawns `count` sprinting zombies with 2x health and waits until they are
// dead (or 120 s pass).
vd_boss_splits( count )
{
	splits = [];
	for ( n = 0; n < count; n++ )
	{
		ai = undefined;
		for ( tries = 0; tries < 10 && !IsDefined( ai ); tries++ )
		{
			if ( IsDefined( level.enemy_spawns ) && level.enemy_spawns.size > 0 )
			{
				ai = spawn_zombie( level.enemy_spawns[ RandomInt( level.enemy_spawns.size ) ] );
			}
			if ( !IsDefined( ai ) )
			{
				wait 0.5;
			}
		}
		if ( IsDefined( ai ) )
		{
			ai.vd_split = true;
			splits[ splits.size ] = ai;
			level thread vd_boss_split_setup( ai );
		}
	}

	waited = 0;
	while ( waited < 120 )
	{
		alive = 0;
		for ( i = 0; i < splits.size; i++ )
		{
			if ( IsDefined( splits[i] ) && IsAlive( splits[i] ) )
			{
				alive++;
			}
		}
		if ( alive == 0 )
		{
			return;
		}
		wait 0.5;
		waited += 0.5;
	}
}

vd_boss_split_setup( ai )
{
	ai endon( "death" );
	if ( !is_true( ai.zombie_init_done ) )
	{
		ai waittill( "zombie_init_done" );
	}
	ai.maxhealth = level.zombie_health * 2;
	ai.health = ai.maxhealth;
	ai maps\_zombiemode_spawner::set_zombie_run_cycle( "sprint" );
}

// Remembers the last origin above the world floor, for the Max Ammo drop.
vd_boss_track_origin()
{
	self endon( "death" );
	for ( ;; )
	{
		if ( self.origin[2] > level.zombie_vars["below_world_check"] )
		{
			self.vd_last_good_origin = self.origin;
		}
		wait 0.5;
	}
}

// Fell out of the world, or has not moved 24 units in 20 s while no player
// is near it: respawn at a zombie spawn point with the health it has left.
vd_boss_stuck_watch()
{
	self endon( "death" );
	prev = self.origin;
	still = 0;
	for ( ;; )
	{
		wait 1;

		if ( self.origin[2] < level.zombie_vars["below_world_check"] )
		{
			self vd_boss_respawn( "fell out of the map" );
			return;
		}

		busy = vd_boss_player_near( self.origin, 150 );
		if ( IsDefined( self.lastchunk_destroy_time ) && GetTime() - self.lastchunk_destroy_time < 8000 )
		{
			busy = true;
		}

		if ( !busy && DistanceSquared( self.origin, prev ) < 576 )
		{
			still++;
		}
		else
		{
			still = 0;
		}
		prev = self.origin;

		if ( still >= 20 )
		{
			self vd_boss_respawn( "stuck" );
			return;
		}
	}
}

vd_boss_player_near( origin, radius )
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

vd_boss_respawn( reason )
{
	self.vd_respawning = true;
	vd_boss_debug( reason + " - respawning with hp " + self.health );
	level thread vd_boss_respawn_swap( self );
}

// The old boss stays alive (and keeps the round open) until the new one exists.
vd_boss_respawn_swap( old )
{
	health_left = old.health;
	level.vd_boss = undefined;
	fresh = vd_boss_spawn( health_left );

	if ( !IsDefined( old ) )
	{
		return;
	}
	if ( !IsDefined( fresh ) )
	{
		// No spawn point worked: keep the old boss and try again later.
		old.vd_respawning = false;
		level.vd_boss = old;
		old thread vd_boss_stuck_watch();
		return;
	}
	old Delete();
}

// Other stock code can reset the run speed; put the sprint back. Crawlers
// (legs blown off) keep their crawl.
vd_boss_keep_sprint()
{
	self endon( "death" );
	for ( ;; )
	{
		wait 2;
		want = "sprint";
		if ( IsDefined( self.vd_boss_speed ) )
		{
			want = self.vd_boss_speed;
		}
		if ( is_true( self.has_legs ) && IsDefined( self.zombie_move_speed ) && self.zombie_move_speed != want )
		{
			self maps\_zombiemode_spawner::set_zombie_run_cycle( want );
		}
	}
}

vd_boss_health_debug()
{
	self endon( "death" );
	last = self.health;
	for ( ;; )
	{
		wait 0.5;
		if ( self.health != last )
		{
			last = self.health;
			vd_boss_debug( "hp " + self.health + "/" + self.maxhealth );
		}
	}
}

// ---------------------------------------------------------------------------
//  Console shortcuts
// ---------------------------------------------------------------------------

vd_boss_shortcut_watch()
{
	level endon( "end_game" );
	for ( ;; )
	{
		wait 0.5;

		if ( GetDvar( "vd_boss_dogs" ) != "" )
		{
			SetDvar( "vd_boss_dogs", "" );
			vd_boss_jump_to_dogs();
		}

		if ( GetDvar( "vd_boss_spawn" ) != "" )
		{
			SetDvar( "vd_boss_spawn", "" );
			level thread vd_boss_spawn( undefined );
		}

		if ( GetDvar( "vd_boss_status" ) != "" )
		{
			SetDvar( "vd_boss_status", "" );
			vd_boss_print_status();
		}
	}
}

// Makes the next round a dog round and ends the current round now.
vd_boss_jump_to_dogs()
{
	if ( !is_true( level.dog_rounds_enabled ) )
	{
		iprintln( "^1VD boss^7 this map has no dog rounds" );
		return;
	}
	if ( flag( "dog_round" ) )
	{
		iprintln( "^1VD boss^7 already a dog round" );
		return;
	}
	if ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) )
	{
		iprintln( "^1VD boss^7 kill the boss first" );
		return;
	}

	level.next_dog_round = level.round_number + 1;
	level.zombie_total = 0;

	zombies = GetAiSpeciesArray( "axis", "all" );
	for ( i = 0; i < zombies.size; i++ )
	{
		if ( IsDefined( zombies[i] ) && IsAlive( zombies[i] ) && !is_true( zombies[i].vd_is_boss ) )
		{
			zombies[i] DoDamage( zombies[i].health + 666, zombies[i].origin );
		}
	}
	iprintln( "^1VD boss^7 round " + level.next_dog_round + " will be dogs" );
}

vd_boss_print_status()
{
	alive = "none";
	if ( IsDefined( level.vd_boss ) && IsAlive( level.vd_boss ) )
	{
		alive = "hp " + level.vd_boss.health + "/" + level.vd_boss.maxhealth;
	}
	next_dogs = "no dogs on this map";
	if ( is_true( level.dog_rounds_enabled ) && IsDefined( level.next_dog_round ) )
	{
		next_dogs = "next dogs round " + level.next_dog_round;
	}
	iprintln( "^1VD boss^7 on " + vd_boss_enabled() + "  pending " + level.vd_boss_pending + "  boss " + alive + "  type " + level.vd_boss_type + "  kills " + level.vd_boss_kills + "  enraged " + level.vd_boss_enraged );
	iprintln( "^1VD boss^7 round " + level.round_number + "  " + next_dogs + "  x" + GetDvarFloat( "vd_boss_hp" ) + "  TG cap " + GetDvarFloat( "vd_boss_tgcap" ) );
	iprintln( "^1VD boss^7 hit cap " + GetDvarFloat( "vd_boss_hitcap" ) + "  trap cap " + GetDvarFloat( "vd_boss_trapcap" ) + "  +" + GetDvarFloat( "vd_boss_lvl_hp" ) + "x per kit level" );
}
