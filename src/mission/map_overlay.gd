class_name MapOverlay
extends CanvasLayer
## Mapa da área em tela cheia, na tecla própria (F2). Pausa o jogo enquanto aberto;
## a tecla do mapa ou a da pausa (Esc) fecha.

var controller: MissionController
var _map: MissionMap
var _hint: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Tema.get_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 8)
	panel.size = Vector2(608, 344)
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	top.add_child(Tema.title("MAPA", 24))
	var legenda := Tema.label("   " + MissionMap.LEGENDA.replace("\n", "   "), 16, Tema.C_APAGADO)
	legenda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(legenda)
	_map = MissionMap.new()
	_map.controller = controller
	_map.custom_minimum_size = Vector2(590, 280)
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_map)
	_hint = Tema.label("", 16, Tema.C_APAGADO)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_hint)
	visible = false


func open() -> void:
	visible = true
	get_tree().paused = true
	var s := get_node_or_null(^"/root/Settings")
	var key := "F2"
	if s:
		key = s.key_label(&"map")
	_hint.text = "%s ou Esc fecha o mapa" % key
	_map.queue_redraw()


func close() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"map") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		close()
