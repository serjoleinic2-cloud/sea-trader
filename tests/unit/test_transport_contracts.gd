extends "res://tests/test_base.gd"

var _ship: Node2D
var _ports: Node
var _contracts: Node

func before_each() -> void:
	GameState.reset_to_defaults()
	SaveSystem.delete_save()
	_ship = load("res://scenes/game/ship/ship.tscn").instantiate()
	add_child(_ship)
	_ports = load("res://systems/ports/port_system.gd").new()
	add_child(_ports)
	_ports.initialize(_ship, {
		"home": {"name": "База", "position": Vector2(100, 100)},
		"remote": {"name": "Порт", "position": Vector2(500, 100)}
	})
	_ship.global_position = Vector2(100, 100)
	GameState.ship_state["position"] = _ship.global_position
	GameState.ship_state["docked_port_id"] = "home"
	GameState.ship_state["cargo"] = []
	GameState.world_state["home_port_id"] = "home"
	GameState.player_state["money"] = 100.0
	GameState.player_state["discovered_port_ids"] = ["home", "remote"]
	GameState.port_state = {"home": {"inventory": {}, "buildings": {}}, "remote": {"market_stock": {}, "buildings": {}}}
	_contracts = load("res://systems/contracts/transport_contract_system.gd").new()
	add_child(_contracts)
	_contracts.initialize(_ports)

func after_each() -> void:
	_contracts.free()
	_ports.free()
	_ship.free()
	SaveSystem.delete_save()
	GameState.reset_to_defaults()

func test_accept_load_and_complete_manual_order() -> void:
	var offer: Dictionary = _contracts.offer()
	assert_true(bool(offer.get("ok", false)))
	assert_true(_contracts.accept().ok)
	assert_eq(str(GameState.world_state.destination_port_id), str(_contracts.get_active().origin_port_id))
	assert_true(_contracts.load().ok)
	var active: Dictionary = _contracts.get_active()
	assert_true(bool(active.loaded))
	assert_eq(str(GameState.world_state.destination_port_id), str(active.destination_port_id))
	assert_eq(GameState.ship_state.cargo.size(), 1)
	assert_eq(str(GameState.ship_state.cargo[0].contract_id), str(active.id))
	GameState.ship_state["docked_port_id"] = str(active.destination_port_id)
	var money_before: float = float(GameState.player_state.money)
	assert_true(_contracts.complete().ok)
	assert_true(_contracts.get_active().is_empty())
	assert_true(GameState.ship_state.cargo.is_empty())
	assert_gt(GameState.player_state.money, money_before)
	assert_eq(GameState.player_state.stats.total_deliveries, 1)

func test_order_requires_known_second_port_and_honors_daily_limit() -> void:
	GameState.player_state["discovered_port_ids"] = ["home"]
	assert_false(_contracts.offer().ok)
	GameState.player_state["discovered_port_ids"] = ["home", "remote"]
	GameState.economy_state["transport_completed"] = {Time.get_date_string_from_system(): 3}
	assert_false(_contracts.offer().ok)

func test_disk_failure_does_not_spend_contract_or_duplicate_reward() -> void:
	assert_true(SaveSystem.save_game())
	var dir := DirAccess.open(SaveSystem.SAVE_DIR)
	assert_eq(dir.make_dir("save_main.json.tmp"), OK)
	assert_false(_contracts.accept().ok)
	assert_true(_contracts.get_active().is_empty())
	dir.remove("save_main.json.tmp")
	assert_true(_contracts.accept().ok)
	assert_eq(dir.make_dir("save_main.json.tmp"), OK)
	assert_false(_contracts.load().ok)
	assert_false(_contracts.get_active().loaded)
	assert_true(GameState.ship_state.cargo.is_empty())
	dir.remove("save_main.json.tmp")
	assert_true(_contracts.load().ok)
	GameState.ship_state.docked_port_id = "remote"
	var before := GameState.player_state.duplicate(true)
	var economy := GameState.economy_state.duplicate(true)
	var cargo: Array = GameState.ship_state.cargo.duplicate(true)
	assert_eq(dir.make_dir("save_main.json.tmp"), OK)
	assert_false(_contracts.complete().ok)
	assert_eq(GameState.player_state, before)
	assert_eq(GameState.economy_state, economy)
	assert_eq(GameState.ship_state.cargo, cargo)
	dir.remove("save_main.json.tmp")
	assert_true(_contracts.complete().ok)
	assert_false(_contracts.complete().ok)

func test_multiple_orders_are_offered_and_selected_offer_is_accepted() -> void:
	var offers: Array[Dictionary] = _contracts.get_offers()
	assert_eq(offers.size(), 10)
	var chosen: Dictionary = offers[offers.size() - 1]
	assert_true(bool(_contracts.accept_offer(str(chosen.id)).ok))
	assert_eq(str(_contracts.get_active().id), str(chosen.id))
	assert_false(_contracts.accept_offer(str(offers[0].id)).ok)
	assert_eq(_contracts.get_offers(true).size(), 10)
	assert_true(_contracts.get_offers().is_empty())

func test_sealed_cargo_cannot_be_sent_by_autopilot() -> void:
	assert_true(_contracts.accept().ok)
	assert_true(_contracts.load().ok)
	var pilot: Node = load("res://systems/navigation/active_route_autopilot.gd").new()
	add_child(pilot)
	GameState.known_routes_state = {"route": {"port_a_id": "home", "port_b_id": "remote"}}
	pilot.initialize(_ship, _ports)
	var result: Dictionary = pilot.validate_start("remote")
	assert_false(bool(result.ok))
	assert_true(str(result.message).contains("вручную"))
	pilot.free()

func test_active_legacy_order_routes_to_pickup_until_loaded() -> void:
	GameState.economy_state["transport_contract"] = {
		"origin_port_id": "home", "destination_port_id": "remote", "loaded": false
	}
	GameState.world_state["destination_port_id"] = "remote"
	_contracts.initialize(_ports)
	assert_eq(str(GameState.world_state.destination_port_id), "home")
	GameState.economy_state.transport_contract["loaded"] = true
	_contracts.initialize(_ports)
	assert_eq(str(GameState.world_state.destination_port_id), "remote")
