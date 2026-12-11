extends "res://tests/test_base.gd"

var _events: Node

func before_each() -> void:
	GameState.reset_to_defaults()
	GameState.world_state.seed = 12345
	GameState.world_state.current_region = "eastern_archipelago"
	_events = preload("res://systems/events/world_event_system.gd").new()
	add_child(_events)

func after_each() -> void:
	_events.free()
	GameState.reset_to_defaults()

func test_same_seed_region_and_day_are_deterministic() -> void:
	var first: Dictionary = _events.refresh_for_day("2026-12-11")
	GameState.world_state.erase("active_world_event")
	var second: Dictionary = _events.refresh_for_day("2026-12-11")
	assert_eq(first, second)

func test_different_day_does_not_reuse_resolved_event() -> void:
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	assert_true(_events.choose(str(event.choices[0])).ok)
	var next: Dictionary = _events.refresh_for_day("2026-12-12")
	assert_eq(str(next.status), "offered")
	assert_true(_events.active().has("day_key"))

func test_invalid_choice_does_not_change_event() -> void:
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	var result: Dictionary = _events.choose("invalid")
	assert_false(result.ok)
	assert_eq(_events.active(), event)

func test_choice_applies_effect_and_records_history() -> void:
	GameState.player_state.money = 100.0
	var event: Dictionary = _events.refresh_for_day("2026-12-11")
	var choice: String = str(event.choices[0])
	var result: Dictionary = _events.choose(choice)
	assert_true(result.ok)
	assert_eq(str(_events.active().status), "resolved")
	assert_eq(GameState.world_state.world_event_history.size(), 1)
	assert_eq(str(GameState.world_state.world_event_history[0].choice), choice)

func test_all_event_project_rewards_exist_in_clan_catalog() -> void:
	var projects: Dictionary = {}
	for raw in GameData.read("res://data/social/clan_projects.json").get("projects", []):
		projects[str(raw.get("id", ""))] = true
	for event in GameData.read("res://data/world/world_event_catalog.json").get("events", []):
		for consequence in event.get("consequences", {}).values():
			var project_id := str(consequence.get("clan_project", ""))
			if not project_id.is_empty():
				assert_true(projects.has(project_id), "missing clan project: %s" % project_id)
