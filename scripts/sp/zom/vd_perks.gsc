// ============================================================================
//  VANILLA+ DUO  -  Black Ops 1 Zombies tweaks for Plutonium T5
//  vd_perks.gsc : more than 4 perks (sold in the round-break shop)
//
//  PERK SLOT    the machines refuse a 5th perk when self.num_perks is 4 or
//               more. Each slot takes 1 off that counter while the player is
//               up, so the machines sell one more.
//  BONUS PERK   Stamin-Up, then PHD Flopper, on maps without those machines
//               too. No icon: the map may not have the picture loaded. Kept
//               for the rest of the game.
// ============================================================================

#include maps\_utility;
#include common_scripts\utility;
#include maps\_zombiemode_utility;

vd_pk_bonus_list()
{
	return array( "specialty_longersprint", "specialty_flakjacket" );
}

vd_pk_bonus_name( perk )
{
	if ( perk == "specialty_longersprint" )
	{
		return "STAMIN-UP^7 - sprint longer";
	}
	return "PHD FLOPPER^7 - explosives never hurt you";
}

// Slots worth selling: the different perks this map's machines have, minus 4.
vd_pk_max_slots()
{
	if ( IsDefined( level.vd_pk_slots ) )
	{
		return level.vd_pk_slots;
	}
	seen = [];
	machines = GetEntArray( "zombie_vending", "targetname" );
	for ( i = 0; i < machines.size; i++ )
	{
		if ( IsDefined( machines[i].script_noteworthy ) )
		{
			seen[ machines[i].script_noteworthy ] = true;
		}
	}
	level.vd_pk_slots = seen.size - 4;
	if ( level.vd_pk_slots < 0 )
	{
		level.vd_pk_slots = 0;
	}
	return level.vd_pk_slots;
}

vd_pk_next_bonus()
{
	list = vd_pk_bonus_list();
	for ( i = 0; i < list.size; i++ )
	{
		if ( !IsDefined( self.vd_bonus_perks[ list[i] ] ) && !self HasPerk( list[i] ) )
		{
			return list[i];
		}
	}
	return undefined;
}

vd_pk_give_bonus()
{
	perk = self vd_pk_next_bonus();
	if ( !IsDefined( perk ) )
	{
		return;
	}
	self.vd_bonus_perks[ perk ] = true;
	self SetPerk( perk );
	self iPrintLnBold( "^3" + vd_pk_bonus_name( perk ) );
}

vd_pk_watch()
{
	self endon( "disconnect" );
	taken = 0;
	for ( ;; )
	{
		wait 0.1;
		up = self.sessionstate == "playing" && !self maps\_laststand::player_is_in_laststand();
		// Stock code repeats "player_downed" while the counter is not 0, so the
		// slots only count while the player is up.
		want = 0;
		if ( up )
		{
			want = self.vd_perk_slots;
		}
		if ( want != taken && IsDefined( self.num_perks ) )
		{
			self.num_perks += taken - want;
			taken = want;
		}
		if ( !up )
		{
			continue;
		}
		perks = GetArrayKeys( self.vd_bonus_perks );
		for ( i = 0; i < perks.size; i++ )
		{
			if ( !self HasPerk( perks[i] ) )
			{
				self SetPerk( perks[i] );
			}
		}
	}
}
