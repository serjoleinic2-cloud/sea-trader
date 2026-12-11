extends Node

## Timed world alerts plus deterministic encounters when the player enters a hazard.

const EVENT_DURATION: int = 180
const EVENT_DELAY: int = 300
const HAZARD_RULES_PATH: String = "res://data/world/hazard_rules.json"
const EVENT_CATALOG_PATH: String = "res://data/world/world_event_catalog.json"
const EVENT_HISTORY_LIMIT: int = 50

var _ship: Node2D
var _hazard_zones: Array = []
var _inside_zones: Dictionary = {}
var _hazard_rules: Dictionary = {}
var _previous_ship_position: Vector2 = Vector2.ZERO
var _catalog: Array = []
var _world_data: Dictionary = {}
var _last_event_day: String = ""


func _ready() -> void:
	add_to_group("world_event_system")
	_load_catalog()


func initialize(ship: Node2D, world_data: Dictionary) -> void:
	_ship = ship
	_world_data = world_data
	_hazard_zones = world_data.get("hazard_zones", [])
	_hazard_rules = GameData.read(HAZARD_RULES_PATH)
	_previous_ship_position = Vector2(GameState.ship_state.get("position", Vector2.ZERO))
	_load_catalog()


func _process(_delta: float) -> void:
	var current_position: Vector2 = Vector2(GameState.ship_state.get("position", Vector2.ZERO))
	var ship_moved: bool = _ship != null and current_position.distance_to(_previous_ship_position) > 1.0
	_tick_hazard_encounters()
	_tick_random_event()
	if ship_moved:
		_refresh_catalog_event_for_today()


func _load_catalog() -> void:
	var data: Dictionary = GameData.read(EVENT_CATALOG_PATH)
	var events: Variant = data.get("events", [])
	_catalog = events if events is Array else []


func set_world_data(world_data: Dictionary) -> void:
	_world_data = world_data


func refresh_for_day(day_key: String = "") -> Dictionary:
	_load_catalog()
	if _catalog.is_empty():
		return {}
	var key: String = day_key if day_key != "" else Time.get_date_string_from_system()
	var saved: Variant = GameState.world_state.get("active_world_event", {})
	if saved is Dictionary and not saved.is_empty():
		var saved_day: String = str(saved.get("day_key", ""))
		if saved_day == key and str(saved.get("status", "offered")) != "resolved":
			return saved
	var region_id: String = str(GameState.world_state.get("current_region", "open_sea"))
	var pending_id: String = str(GameState.world_state.get("pending_world_event_id", ""))
	var definition: Dictionary = {}
	if pending_id != "":
		for candidate in _catalog:
			if candidate is Dictionary and str(candidate.get("id", "")) == pending_id:
				definition = candidate
				break
		GameState.world_state.erase("pending_world_event_id")
	if definition.is_empty():
		var seed_key: String = "%s:%s:%s" % [str(GameState.world_state.get("seed", 0)), region_id, key]
		var index: int = posmod(hash(seed_key), _catalog.size())
		definition = _catalog[index] if _catalog[index] is Dictionary else {}
	var event: Dictionary = definition.duplicate(true)
	event["day_key"] = key
	event["region_id"] = region_id
	event["status"] = "offered"
	event["offered_at"] = int(Time.get_unix_time_from_system())
	GameState.world_state["active_world_event"] = event
	_last_event_day = key
	EventBus.world_event_offered.emit(str(event.get("id", "")))
	SaveSystem.save_game()
	return event


func active() -> Dictionary:
	var value: Variant = GameState.world_state.get("active_world_event", {})
	return value if value is Dictionary else {}


func choose(choice: String) -> Dictionary:
	var event: Dictionary = active()
	if event.is_empty() or str(event.get("status", "")) != "offered":
		return {"ok": false, "reason": "no_active_event"}
	var choices: Variant = event.get("choices", [])
	if not choices is Array or not choices.has(choice):
		return {"ok": false, "reason": "invalid_choice"}
	var before: Dictionary = GameState.world_state.duplicate(true)
	var before_player: Dictionary = GameState.player_state.duplicate(true)
	var before_ship: Dictionary = GameState.ship_state.duplicate(true)
	var before_company: Dictionary = GameState.company_state.duplicate(true)
	_apply_choice(event, choice)
	event["status"] = "resolved"
	event["choice"] = choice
	event["resolved_at"] = int(Time.get_unix_time_from_system())
	GameState.world_state["active_world_event"] = event
	var history: Array = GameState.world_state.get("world_event_history", []).duplicate(true)
	history.append({"event_id": str(event.get("id", "")), "choice": choice, "day_key": str(event.get("day_key", "")), "region_id": str(event.get("region_id", "")), "resolved_at": int(event.get("resolved_at", 0))})
	while history.size() > EVENT_HISTORY_LIMIT:
		history.pop_front()
	GameState.world_state["world_event_history"] = history
	EventBus.world_event_resolved.emit(str(event.get("id", "")), choice)
	if not SaveSystem.save_game():
		GameState.world_state = before
		GameState.player_state = before_player
		GameState.ship_state = before_ship
		GameState.company_state = before_company
		return {"ok": false, "reason": "save_failed"}
	return {"ok": true, "event": event}


func _refresh_catalog_event_for_today() -> void:
	var current: Dictionary = active()
	if not current.is_empty() and str(current.get("status", "")) == "offered":
		return
	refresh_for_day(Time.get_date_string_from_system())


func _apply_choice(event: Dictionary, choice: String) -> void:
	var consequences: Dictionary = event.get("consequences", {}).get(choice, {})
	var hull_delta: float = float(consequences.get("hull", 0.0))
	var fuel_delta: float = float(consequences.get("fuel", 0.0))
	var money_delta: float = float(consequences.get("money", 0.0))
	var reputation_delta: float = float(consequences.get("reputation", 0.0))
	if hull_delta < 0.0:
		_apply_component_damage("hull", -hull_delta)
	else:
		GameState.ship_state["hull"] = minf(float(GameState.ship_state.get("hull", 100.0)) + hull_delta, 100.0)
	GameState.ship_state["fuel"] = clampf(float(GameState.ship_state.get("fuel", 0.0)) + fuel_delta, 0.0, float(GameState.ship_state.get("fuel_max", 100.0)))
	GameState.player_state["money"] = maxf(0.0, float(GameState.player_state.get("money", 0.0)) + money_delta)
	GameState.player_state["reputation"] = clampf(float(GameState.player_state.get("reputation", 50.0)) + reputation_delta, 0.0, 100.0)
	var xp_delta: int = int(consequences.get("xp", 0))
	GameState.player_state["xp"] = maxi(0, int(GameState.player_state.get("xp", 0)) + xp_delta)
	var region_id: String = str(event.get("region_id", "open_sea"))
	var regions: Dictionary = GameState.world_state.get("region_event_state", {}).duplicate(true)
	var region: Dictionary = regions.get(region_id, {})
	region["prosperity"] = int(region.get("prosperity", 0)) + int(consequences.get("prosperity", 0))
	region["danger"] = maxi(0, int(region.get("danger", 0)) + int(consequences.get("danger", 0)))
	region["last_event_id"] = str(event.get("id", ""))
	regions[region_id] = region
	GameState.world_state["region_event_state"] = regions
	var project: String = str(consequences.get("clan_project", ""))
	if project != "":
		var projects: Dictionary = GameState.world_state.get("clan_projects", {}).duplicate(true)
		projects[project] = int(projects.get(project, 0)) + int(consequences.get("project_points", 1))
		GameState.world_state["clan_projects"] = projects
	var chain: Dictionary = event.get("chain", {}) if event.get("chain", {}) is Dictionary else {}
	var next_event: String = str(chain.get(choice, ""))
	if next_event != "":
		GameState.world_state["pending_world_event_id"] = next_event


func _tick_random_event() -> void:
	var now: int = int(Time.get_unix_time_from_system())
	var raw_event: Variant = GameState.economy_state.get("world_event", {})
	var active: Dictionary = raw_event if raw_event is Dictionary else {}
	if not active.is_empty() and now >= int(active.get("expires_at", 0)):
		GameState.economy_state["world_event"] = {}
		GameState.economy_state["next_world_event_at"] = now + EVENT_DELAY
		SaveSystem.save_game()
		return
	if not active.is_empty():
		return
	var next_at: int = int(GameState.economy_state.get("next_world_event_at", now + EVENT_DELAY))
	if now < next_at:
		return
	var event_ids: Array[String] = ["local_fire", "storm_warning", "pirate_rumor", "supply_disruption"]
	var messages: Array[String] = [
		"Пожарная тревога: проверьте мастерскую и запас запчастей.",
		"Штормовое предупреждение: дальние рейсы будут рискованнее.",
		"Слухи о пиратах: ценный груз лучше не держать без защиты.",
		"Сбой поставок: некоторые товары временно ценнее обычного."
	]
	var index: int = randi_range(0, event_ids.size() - 1)
	GameState.economy_state["world_event"] = {
		"id": event_ids[index],
		"message": messages[index],
		"expires_at": now + EVENT_DURATION
	}
	SaveSystem.save_game()


func _tick_hazard_encounters() -> void:
	if _ship == null or _hazard_zones.is_empty():
		return
	var current_position: Vector2 = Vector2(GameState.ship_state.get("position", _ship.global_position))
	for raw_zone in _hazard_zones:
		var zone: Dictionary = raw_zone
		if not bool(zone.get("active", false)):
			continue
		var zone_id: String = str(zone.get("id", ""))
		if zone_id == "":
			continue
		var center: Vector2 = Vector2(zone.get("position", Vector2.ZERO))
		var radius: float = maxf(0.0, float(zone.get("radius", 0.0)))
		var touches_zone: bool = _segment_touches_circle(_previous_ship_position, current_position, center, radius)
		var inside_now: bool = current_position.distance_to(center) <= radius
		var already_inside: bool = bool(_inside_zones.get(zone_id, false))
		if touches_zone and not already_inside:
			_inside_zones[zone_id] = true
			_resolve_hazard_entry(zone)
		elif inside_now:
			_inside_zones[zone_id] = true
		elif already_inside:
			_inside_zones.erase(zone_id)
	_previous_ship_position = current_position


func _segment_touches_circle(start: Vector2, finish: Vector2, center: Vector2, radius: float) -> bool:
	var segment: Vector2 = finish - start
	var denominator: float = segment.length_squared()
	var factor: float = 0.0
	if denominator > 0.0001:
		factor = clampf((center - start).dot(segment) / denominator, 0.0, 1.0)
	return start.lerp(finish, factor).distance_to(center) <= radius


func _resolve_hazard_entry(zone: Dictionary) -> void:
	var zone_type: String = str(zone.get("type", "storm"))
	var types: Dictionary = _hazard_rules.get("types", {})
	var effect: Dictionary = types.get(zone_type, types.get("storm", {}))
	var zone_name: String = str(effect.get("name", "Опасная зона"))
	var now: int = int(Time.get_unix_time_from_system())
	var cooldowns: Dictionary = GameState.economy_state.get("hazard_cooldowns", {})
	var cooldown_seconds: int = int(_hazard_rules.get("reentry_cooldown_seconds", 300))
	var previous_hit: int = int(cooldowns.get(str(zone.get("id", "")), 0))
	if now - previous_hit < cooldown_seconds:
		_show_hazard_notice("Вы вошли в %s. Обплывайте отмеченную зону." % zone_name, now)
		return

	if zone_type == "pirate":
		# These zones predate real naval combat. Never apply their old instant loot.
		var navy: Node = get_tree().get_first_node_in_group("naval_combat_system")
		if navy != null:
			navy.encounter_pirates()
		cooldowns[str(zone.get("id", ""))] = now
		GameState.economy_state["hazard_cooldowns"] = cooldowns
		_show_hazard_notice("Пиратские воды: следите за чёрными кораблями. Военное сопровождение вступит в бой; до поражения груз защищён.", now)
		SaveSystem.save_game()
		return

	var consequences: Array[String] = []
	var region_id: String = str(GameState.world_state.get("current_region", "open_sea"))
	var region_state: Dictionary = GameState.world_state.get("region_event_state", {}).get(region_id, {})
	var danger_factor: float = clampf(1.0 + float(region_state.get("danger", 0)) * 0.02, 1.0, 1.5)
	var hull_loss: float = _apply_component_damage("hull", float(effect.get("hull_damage", 0.0)) * danger_factor)
	var engine_loss: float = _apply_component_damage("engine", float(effect.get("engine_damage", 0.0)) * danger_factor)
	var steering_loss: float = _apply_component_damage("steering", float(effect.get("steering_damage", 0.0)) * danger_factor)
	if hull_loss > 0.0:
		consequences.append("корпус −%.0f" % hull_loss)
	if engine_loss > 0.0:
		consequences.append("двигатель −%.0f" % engine_loss)
	if steering_loss > 0.0:
		consequences.append("руль −%.0f" % steering_loss)
	if consequences.is_empty():
		consequences.append("потерь нет, обплывайте её дальше")

	cooldowns[str(zone.get("id", ""))] = now
	GameState.economy_state["hazard_cooldowns"] = cooldowns
	var message: String = "%s: %s. Обплывайте опасные зоны." % [zone_name, ", ".join(consequences)]
	GameState.world_state["autopilot_notice"] = message
	_show_hazard_notice(message, now)
	SaveSystem.save_game()


func _apply_component_damage(component: String, amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var current: float = float(GameState.ship_state.get(component, 100.0))
	# Weather and encounters must not strand the player below emergency-service range.
	var next_value: float = maxf(10.0, current - amount)
	var actual_loss: float = maxf(0.0, current - next_value)
	if actual_loss > 0.0:
		GameState.ship_state[component] = next_value
		EventBus.ship_damaged.emit(component, actual_loss)
	return actual_loss


func _show_hazard_notice(message: String, now: int) -> void:
	GameState.economy_state["hazard_notice"] = {
		"id": "hazard_encounter",
		"message": message,
		"expires_at": now + int(_hazard_rules.get("notice_seconds", 15))
	}


func get_active_event() -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	var hazard: Variant = GameState.economy_state.get("hazard_notice", {})
	if hazard is Dictionary and not hazard.is_empty() and now < int(hazard.get("expires_at", 0)):
		return hazard
	var raw_event: Variant = GameState.economy_state.get("world_event", {})
	return raw_event if raw_event is Dictionary else {}
