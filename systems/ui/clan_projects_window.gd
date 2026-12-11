extends CanvasLayer

var _panel: PanelContainer
var _body: VBoxContainer
var _system: Node
var _open := false

func _ready() -> void:
	layer = 62
	_panel = PanelContainer.new()
	_panel.theme = preload("res://systems/ui/game_ui_theme.gd").new().get_theme()
	add_child(_panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	_panel.add_child(_body)
	_panel.hide()

func initialize(system: Node) -> void:
	_system = system

func open() -> void:
	_open = true
	_refresh()

func close() -> void:
	_open = false

func _process(_delta: float) -> void:
	_panel.visible = _open
	if _open:
		var size := get_viewport().get_visible_rect().size
		_panel.position = Vector2(32, 80)
		_panel.size = Vector2(minf(560, size.x - 64), minf(620, size.y - 120))

func _refresh() -> void:
	for child in _body.get_children():
		child.queue_free()
	_label("КЛАНОВЫЕ ПРОЕКТЫ", 24)
	_label("Общий результат клана. Вклад дают решения мировых событий; награда забирается один раз.", 14)
	var close_button := Button.new()
	close_button.text = "Закрыть"
	close_button.pressed.connect(close)
	_body.add_child(close_button)
	if _system == null:
		_label("Система проектов недоступна.", 16)
		return
	for project in _system.get_board():
		_label(str(project.name), 19)
		_label("%s\nПрогресс: %d / %d\nНаграда: %s" % [str(project.description), int(project.progress), int(project.target), str(project.reward)], 14)
		var button := Button.new()
		button.text = "Награда получена" if bool(project.claimed) else "Забрать награду"
		button.disabled = bool(project.claimed) or int(project.progress) < int(project.target)
		button.pressed.connect(_claim.bind(str(project.id)))
		_body.add_child(button)

func _claim(id: String) -> void:
	_system.claim(id)
	_refresh()

func _label(text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	_body.add_child(label)
