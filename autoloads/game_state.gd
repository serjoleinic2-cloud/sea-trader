extends Node

## Single source of truth for all runtime data.
## See DATA_SCHEMA.md for full schema definitions.
## Do not hold game logic here — only state.

# ============================================================================
# Player State
# ============================================================================
var player_state: Dictionary = {
	"origin_race_id": "",
	"origin_race_confirmed": false,
	"money": 0.0,
	"xp": 0,
	"level": 1,
	"reputation": 50.0,
	"discovered_port_ids": [],
	"visited_port_ids": [],
	"achievements": [],
	"stats": {
		"total_deliveries": 0,
		"total_distance": 0.0,
		"total_earned": 0.0,
		"total_sales": 0,
		"total_voyages": 0,
		"cargo_units_moved": 0,
		"safe_dockings": 0,
		"ports_discovered": 0
	}
}

# ============================================================================
# World State
# ============================================================================
var world_state: Dictionary = {
	"seed": 0,
	"world_gen_version": "",
	"current_position": Vector2.ZERO,
	"current_region": "",
	"explored_region_ids": [],
	"destination_port_id": null,
	"home_port_id": "",
	"last_session_timestamp": 0,
	"known_port_chunks": [],
	"explored_chunks": {},
	"chunk_generation_version": 1,
	"active_world_event": {},
	"world_event_history": [],
	"region_event_state": {},
	"clan_projects": {}
}

# ============================================================================
# Ship State — Phase 03: added fuel_max, cargo_capacity
# ============================================================================
var ship_state: Dictionary = {
	"reverse_gear": false,
	"ship_id": "",
	"position": Vector2.ZERO,
	"velocity": Vector2.ZERO,
	"heading": -PI / 2.0,
	"docked_port_id": "",
	"hull": 100.0,
	"engine": 100.0,
	"steering": 100.0,
	"cargo_hold": 100.0,
	"cargo": [],
	"fuel": 100.0,
	"fuel_max": 100.0,
	"cargo_capacity": 50
}

# ============================================================================
# Port State — Dictionary: port_id -> PortInstanceState
# ============================================================================
var port_state: Dictionary = {}

var known_routes_state: Dictionary = {}

var voyage_state: Dictionary = default_voyage_state()

var combat_state: Dictionary = default_combat_state()


func default_voyage_state() -> Dictionary:
	return {
		"active": false,
		"route": [],
		"current_leg": 0,
		"start_port_id": "",
		"destination_port_id": "",
		"elapsed_time_seconds": 0.0,
		"total_distance": 0.0,
		"cargo": [],
		"fuel_at_start": 0.0,
		"hull_at_start": 0.0,
		"contract_id": null,
		"status": "planning"
	}


func default_combat_state() -> Dictionary:
	return {
		"garrison_level": 1,
		"units": {"coast_guard": {"count": 8, "level": 1, "experience": 0}},
		"commander": {},
		"deputy_commander": {},
		"commander_reserve": [],
		"commander_reserve_capacity": 10,
		"towers": [],
		"crystals": {"crystal_power": 0, "crystal_guard": 0, "crystal_wind": 0},
		"magic_shards": 0,
		"envoys": 5,
		"mage_guild_starter_shards_awarded": false,
		"battle_victories": 0,
		"next_crystal_reward": 0,
		"fort_integrity": 100.0,
		"recruitment": {},
		"construction_job": {},
		"active_raid": {},
		"reports": [],
		"report_sequence": 0,
		"unread_reports": 0,
		"next_defense_at": 0
	}

# ============================================================================
# Economy State
# ============================================================================
var economy_state: Dictionary = {
	"market": {},
	"last_market_update": 0,
	"active_contracts": [],
	"completed_contract_ids": [],
	"transport_contract": {},
	"transport_completed": {}
}

# ============================================================================
# Company State
# ============================================================================
var company_state: Dictionary = {
	"founded": false,
	"name": "",
	"logo_config": {},
	"flag_config": {},
	"level": 0,
	"balance": 0.0,
	"expenses_per_day": 0.0
}

# ============================================================================
# Employee State — Array of hired employees
# ============================================================================
var employee_state: Array = []

# ============================================================================
# Fleet State — Array of fleet ships
# ============================================================================
var fleet_state: Array = []

# ============================================================================
# Progression State
# ============================================================================
var progression_state: Dictionary = {
	"player_level": 1,
	"player_xp": 0,
	"port_levels": {},
	"company_level": 0,
	"training_scrolls": 0,
	"training_scroll_inventory": {},
	"unlocked_ship_ids": [],
	"unlocked_upgrade_ids": [],
	"unlocked_region_ids": []
}

# ============================================================================
# Achievement State
# ============================================================================
var achievement_state: Dictionary = {
	"unlocked": [],
	"progress": {}
}

# ============================================================================
# Settings State
# ============================================================================
var settings_state: Dictionary = {
	"music_volume": 0.8,
	"sfx_volume": 0.8,
	"control_sensitivity": 1.0,
	"control_inversion": false,
	"language": "ru",
	"ui_scale": 1.25
}

# ============================================================================
# Monetization State
# ============================================================================
var monetization_state: Dictionary = {
	"no_ads_purchased": false,
	"premium_expiry": 0,
	"starter_pack_purchased": false
}

# ============================================================================
# Reset
# ============================================================================
func reset_to_defaults() -> void:
	player_state = {
		"origin_race_id": "",
		"origin_race_confirmed": false,
		"money": 0.0,
		"xp": 0,
		"level": 1,
		"reputation": 50.0,
		"discovered_port_ids": [],
		"visited_port_ids": [],
		"achievements": [],
		"stats": {
			"total_deliveries": 0,
			"total_distance": 0.0,
			"total_earned": 0.0,
			"total_sales": 0,
			"total_voyages": 0,
			"cargo_units_moved": 0,
			"safe_dockings": 0,
			"ports_discovered": 0
		}
	}
	world_state = {
		"seed": 0,
		"world_gen_version": "",
		"current_position": Vector2.ZERO,
		"current_region": "",
		"explored_region_ids": [],
		"destination_port_id": null,
		"home_port_id": "",
		"last_session_timestamp": 0,
		"known_port_chunks": [],
		"explored_chunks": {},
		"chunk_generation_version": 1,
		"active_world_event": {},
		"world_event_history": [],
		"region_event_state": {},
		"clan_projects": {}
	}
	ship_state = {
		"reverse_gear": false,
		"ship_id": "",
		"position": Vector2.ZERO,
		"velocity": Vector2.ZERO,
		"heading": -PI / 2.0,
		"docked_port_id": "",
		"hull": 100.0,
		"engine": 100.0,
		"steering": 100.0,
		"cargo_hold": 100.0,
		"cargo": [],
		"fuel": 100.0,
		"fuel_max": 100.0,
		"cargo_capacity": 50
	}
	port_state = {}
	known_routes_state = {}
	voyage_state = default_voyage_state()
	combat_state = default_combat_state()
	economy_state = {
		"market": {},
		"last_market_update": 0,
		"active_contracts": [],
		"completed_contract_ids": [],
		"transport_contract": {},
		"transport_completed": {}
	}
	company_state = {
		"founded": false,
		"name": "",
		"logo_config": {},
		"flag_config": {},
		"level": 0,
		"balance": 0.0,
		"expenses_per_day": 0.0
	}
	employee_state = []
	fleet_state = []
	progression_state = {
		"player_level": 1,
		"player_xp": 0,
		"port_levels": {},
		"company_level": 0,
		"training_scrolls": 0,
		"training_scroll_inventory": {},
		"unlocked_ship_ids": [],
		"unlocked_upgrade_ids": [],
		"unlocked_region_ids": []
	}
	achievement_state = {
		"unlocked": [],
		"progress": {}
	}
	settings_state = {
		"music_volume": 0.8,
		"sfx_volume": 0.8,
		"control_sensitivity": 1.0,
		"control_inversion": false,
		"language": "ru",
		"ui_scale": 1.25
	}
	monetization_state = {
		"no_ads_purchased": false,
		"premium_expiry": 0,
		"starter_pack_purchased": false
	}

