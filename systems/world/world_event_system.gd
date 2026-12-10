extends Node

## Deterministic world-event foundation. Resolution effects are intentionally
## small until the first-voyage vertical slice connects this system to the HUD.

const CATALOG_PATH := "res://data/world/world_event_catalog.json"
var _catalog: Array = []

func _ready() -> void:
	_catalog = GameData.read(CATALOG_PATH).get("events", [])

func refresh_for_day(day_key: String = "") -> Dictionary:
	if _catalog.is_empty():
		return {}
	var key := day_key if day_key != "" else Time.get_date_string_from_system()
	var seed_text := "%s:%s:%s" % [str(GameState.world_state.get("seed", 0)), str(GameState.world_state.get("current_region", "")), key]
	var index := posmod(abs(hash(seed_text)), _catalog.size())
	var event: Dictionary = _catalog[index].duplicate(true)
	event["day_key"] = key
	event["status"] = "offered"
	GameState.world_state["active_world_event"] = event
	if EventBus.has_signal("world_event_offered"):
		EventBus.world_event_offered.emit(str(event.id))
	return event

func active() -> Dictionary:
	var event: Variant = GameState.world_state.get("active_world_event", {})
	return event.duplicate(true) if event is Dictionary else {}

func choose(choice: String) -> Dictionary:
	var event := active()
	if event.is_empty() or str(event.get("status", "")) != "offered":
		return {"ok": false, "message": "Нет активного события."}
	if not event.get("choices", []).has(choice):
		return {"ok": false, "message": "Такой выбор недоступен."}
	event["choice"] = choice
	event["status"] = "resolved"
	GameState.world_state["active_world_event"] = event
	if EventBus.has_signal("world_event_resolved"):
		EventBus.world_event_resolved.emit(str(event.id), choice)
	return {"ok": true, "event": event}
