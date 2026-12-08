class_name PauseMenu
extends CanvasLayer
## Pausa: mapa da missão, continuar, opções rápidas e abortar.

var controller: MissionController
var _panel: PanelContainer
var _map: MissionMap
var _confirm: PanelContainer
var _scheme_btn: Button
var _first: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Tema.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_panel = PanelContainer.new()
	_panel.position = Vector2(40, 24)
	_panel.size = Vector2(560, 312)
	root.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_panel.add_child(row)
	_map = MissionMap.new()
	_map.controller = controller
	_map.custom_minimum_size = Vector2(380, 290)
	row.add_child(_map)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	col.add_child(Tema.title("PAUSA", 24))
	_first = Tema.button("Continuar", resume)
	col.add_child(_first)
	_scheme_btn = Tema.button("", _toggle_scheme)
	col.add_child(_scheme_btn)
	col.add_child(Tema.button("Abortar missão", _ask_abort))
	var legenda := Tema.label(MissionMap.LEGENDA, 16, Tema.C_APAGADO)
	col.add_child(legenda)
	_confirm = PanelContainer.new()
	_confirm.position = Vector2(170, 130)
	_confirm.size = Vector2(300, 90)
	_confirm.visible = false
	root.add_child(_confirm)
	var cv := VBoxContainer.new()
	_confirm.add_child(cv)
	cv.add_child(Tema.label("Abortar conta como falha. Tem certeza?"))
	var ch := HBoxContainer.new()
	cv.add_child(ch)
	ch.add_child(Tema.button("Sim, abortar", func():
		resume()
		controller.abort()))
	ch.add_child(Tema.button("Não", func(): _confirm.visible = false; _first.grab_focus()))
	visible = false


func open() -> void:
	visible = true
	_confirm.visible = false
	_update_scheme_label()
	get_tree().paused = true
	_map.queue_redraw()
	_first.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if _confirm.visible:
			_confirm.visible = false
		else:
			resume()


func _toggle_scheme() -> void:
	var s := get_node_or_null(^"/root/Settings")
	if s:
		s.scheme = 1 - s.scheme
		s.save()
	_update_scheme_label()


func _update_scheme_label() -> void:
	var s := get_node_or_null(^"/root/Settings")
	var modern: bool = s != null and s.scheme == 1
	_scheme_btn.text = "Controle: " + ("Moderno" if modern else "Clássico")


func _ask_abort() -> void:
	_confirm.visible = true
