extends Node

## TestRunner — runs all unit tests without GUT.
## Attach to a Node in tests/test_runner.tscn and run that scene.

const TEST_FILES: Array = [
	"res://tests/unit/test_ship_heel.gd",
	"res://tests/unit/test_company_progression.gd",
	"res://tests/unit/test_clans.gd",
	"res://tests/unit/test_ship_wake.gd",
	"res://tests/unit/test_ship_loadout.gd",
	"res://tests/unit/test_render_visibility.gd",
	"res://tests/unit/test_naval_combat.gd",
	"res://tests/unit/test_garrison_commanders.gd",
	"res://tests/unit/test_construction_materials.gd",
	"res://tests/unit/test_military_transport.gd",
	"res://tests/unit/test_combat_story_ui.gd",
	"res://tests/unit/test_hybrid_harbors.gd",
	"res://tests/unit/test_harbor_navigation.gd",
	"res://tests/unit/test_home_base_visuals.gd",
	"res://tests/unit/test_game_state.gd",
	"res://tests/unit/test_event_bus.gd",
	"res://tests/unit/test_save_system.gd",
	"res://tests/unit/test_world_generation.gd",
	"res://tests/unit/test_career_progression.gd",
	"res://tests/unit/test_hazard_encounters.gd",
	"res://tests/unit/test_world_event_system.gd",
	"res://tests/unit/test_ship_physics.gd",
	"res://tests/unit/test_sensor_input.gd",
	"res://tests/unit/test_phase05_ports.gd",
	"res://tests/unit/test_persistence.gd",
	"res://tests/unit/test_logistics_regression.gd",
	"res://tests/unit/test_transport_contracts.gd",
	"res://tests/unit/test_first_voyage_guide.gd",
	"res://tests/unit/test_project_structure.gd",
	"res://tests/unit/test_challenges.gd",
	"res://tests/unit/test_crew_progression.gd",
	"res://tests/unit/test_home_market.gd",
	"res://tests/unit/test_economy_balance.gd",
	"res://tests/unit/test_combat.gd",
]

var _total_pass: int = 0
var _total_fail: int = 0

func _ready() -> void:
	if OS.get_environment("SEA_TRADER_ISOLATED_TESTS") != "1":
		push_error("Run tests/run_tests.sh to protect player saves with an isolated user directory.")
		get_tree().quit(2)
		return
	print("\n========== SEA TRADER TEST SUITE ==========")
	for path in TEST_FILES:
		_run_file(path)
	print("-------------------------------------------")
	print("TOTAL  pass=%d  fail=%d" % [_total_pass, _total_fail])
	print("===========================================\n")
	get_tree().quit(0 if _total_fail == 0 else 1)

func _run_file(path: String) -> void:
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		push_error("TestRunner: cannot load " + path)
		_total_fail += 1
		return
	var instance: Node = script.new()
	if not instance.has_method("run_all"):
		push_error("TestRunner: no run_all() in " + path)
		instance.free()
		_total_fail += 1
		return
	add_child(instance)
	instance.run_all()
	_total_pass += instance.passed
	_total_fail += instance.failed
	# Tests run synchronously; release their nodes/resources before quitting.
	instance.free()

