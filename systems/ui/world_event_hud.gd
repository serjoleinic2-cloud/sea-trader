extends CanvasLayer

## Compact interactive event card.

var _system: Node
var _panel: PanelContainer
var _title: Label
var _description: Label
var _timer: Label
var _choices: HBoxContainer

func _ready() -> void:
	layer = 46
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(470, 160)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.10, 0.15, 0.96)
	style.border_color = Color(0.93, 0.64, 0.25, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	column.add_child(_title)
	_description = Label.new()
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("font_size", 15)
	column.add_child(_description)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	column.add_child(_choices)
	_timer = Label.new()
	_timer.add_theme_font_size_override("font_size", 13)
	column.add_child(_timer)
	_panel.hide()

func initialize(system: Node) -> void:
	_system = system
	if _system != null and not EventBus.world_event_offered.is_connected(_on_event_signal):
		EventBus.world_event_offered.connect(_on_event_signal)
	if _system != null and not EventBus.world_event_resolved.is_connected(_on_event_resolved):
		EventBus.world_event_resolved.connect(_on_event_resolved)

func _on_event_signal(_event_id: String) -> void:
	_refresh()

func _on_event_resolved(_event_id: String, _choice: String) -> void:
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if _system == null or _panel == null:
		return
	var active: Dictionary = _system.get_active_event()
	var is_choice_event: bool = str(active.get("status", "")) == "offered" and active.has("choices")
	_panel.visible = not active.is_empty() and (is_choice_event or active.has("message"))
	if not _panel.visible:
		return
	var viewport: Vector2 = get_viewport().get_visible_rect().size
	_panel.position = Vector2(viewport.x - _panel.size.x - 12.0, 94.0)
	_title.text = ("СОБЫТИЕ: " + str(active.get("title", "Внимание"))) if is_choice_event else "⚠ СОБЫТИЕ"
	_description.text = str(active.get("description", active.get("message", "")))
	for child in _choices.get_children():
		child.queue_free()
	if is_choice_event:
		for choice in active.get("choices", []):
			var button := Button.new()
			button.text = _choice_label(str(choice))
			button.tooltip_text = "Выбрать: " + button.text
			button.pressed.connect(_choose.bind(str(choice)))
			_choices.add_child(button)
	var expires: int = int(active.get("expires_at", 0))
	if expires > 0:
		var left: int = maxi(0, expires - int(Time.get_unix_time_from_system()))
		_timer.text = "Осталось: %d:%02d" % [left / 60, left % 60]
	else:
		_timer.text = "Выбор изменит состояние корабля и региона"

func _choice_label(choice: String) -> String:
	var labels := {"detour": "Обойти", "risk": "Рискнуть", "escort": "Сопроводить", "ignore": "Отказаться", "salvage": "Поднять", "mark": "Отметить", "negotiate": "Договориться", "help": "Помочь", "leave": "Уйти"}
	return str(labels.get(choice, choice.capitalize()))

func _choose(choice: String) -> void:
	if _system != null and _system.has_method("choose"):
		_system.call("choose", choice)

