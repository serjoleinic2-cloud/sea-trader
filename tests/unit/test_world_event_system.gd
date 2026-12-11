extends "res://tests/test_base.gd"

var _events: Node

func before_each() -> void:
	GameState.reset_to_defaults()
	GameState.world_state.seed = 12345
	GameState.world_state.current_region = "eastern_archipelago"
	GameState.player_state.money = 1000.0
	_events = preload("res://systems/events/world_event_system.gd").new()
	add_child(_events)

func after_each() -> void:
	_events.free()
	GameState.reset_to_defaults()

func test_same_seed_region_and_day_are_deterministic() -> void:
	var first: Dictionary = _events.refresh_for_day("2026-12-11")
	GameState.world_state.erase("active_world_event")
	var second: Dictionary = _events.refresh_for_day("2026-12-11")
	assert_eq(first.get("id"), second.get("id"))
	assert_eq(first.get("choices"), second.get("choices"))

func test_choice_changes_state_and_is_saved_to_history() -> void:
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	var choice: String = str(event.get("choices", [""])[0])
	var result: Dictionary = _events.choose(choice)
	assert_true(bool(result.get("ok", false)))
	assert_eq(str(_events.active().get("status", "")), "resolved")
	assert_eq(GameState.world_state.get("world_event_history", []).size(), 1)
	assert_true(GameState.world_state.get("region_event_state", {}).has("eastern_archipelago"))
	assert_false(GameState.world_state.get("clan_projects", {}).is_empty())

func test_invalid_choice_does_not_change_event() -> void:
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	var result: Dictionary = _events.choose("invalid")
	assert_false(bool(result.get("ok", true)))
	assert_eq(_events.active().get("status"), event.get("status"))

func test_chain_offers_next_event_on_following_day() -> void:
	var event: Dictionary = {"id": "lost_convoy", "day_key": "2026-12-11", "region_id": "eastern_archipelago", "status": "offered", "choices": ["escort", "ignore"], "chain": {"escort": "port_blockade"}, "consequences": {"escort": {"project_points": 1}}}
	GameState.world_state["active_world_event"] = event
	assert_true(bool(_events.choose("escort").get("ok", false)))
	var next: Dictionary = _events.refresh_for_day("2026-12-12")
	assert_eq(next.get("id"), "port_blockade")

func test_event_history_survives_save_and_load() -> void:
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	var choice: String = str(event.get("choices", [""])[0])
	assert_true(bool(_events.choose(choice).get("ok", false)))
	var saved_history: Array = GameState.world_state.get("world_event_history", []).duplicate(true)
	assert_true(SaveSystem.save_game())
	GameState.reset_to_defaults()
	assert_true(SaveSystem.load_game())
	assert_eq(GameState.world_state.get("world_event_history", []), saved_history)
	SaveSystem.delete_save()

