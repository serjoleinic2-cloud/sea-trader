extends "res://tests/test_base.gd"

var _system: Node

func before_each() -> void:
	GameState.reset_to_defaults()
	GameState.player_state["social_id"] = "captain_test"
	GameState.company_state["social"] = {"profiles":{"captain_test":{"clan_id":"clan_a"}},"clans":{"clan_a":{"id":"clan_a","claimed_projects":[]}}}
	_system = preload("res://systems/social/clan_project_system.gd").new()
	add_child(_system)

func after_each() -> void:
	_system.free()
	GameState.reset_to_defaults()

func test_board_reads_saved_points() -> void:
	GameState.world_state["clan_projects"] = {"safe_routes": 7}
	var board: Array = _system.get_board()
	assert_eq(int(board[0].progress), 7)

func test_completed_project_can_be_claimed_once() -> void:
	GameState.world_state["clan_projects"] = {"safe_routes": 20}
	assert_true(_system.claim("safe_routes").ok)
	assert_eq(int(GameState.company_state.social.clans.clan_a.bonuses.navigation), 1)
	assert_false(_system.claim("safe_routes").ok)
