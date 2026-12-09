class_name Hud
extends CanvasLayer
## Painel da missão: tempo, munição, itens, ferimentos, postura e bússola.

const ITEM_NAMES := {&"grenades": "Granada", &"time_bombs": "Explosivo", &"rockets": "Foguete", &"medkits": "Kit médico"}
const POSTURE_NAMES := {Vision.Posture.WALK: "Andando", Vision.Posture.RUN: "Correndo", Vision.Posture.CRAWL: "Rastejando"}

var controller: MissionController
var _time: Label
var _ammo: Label
var _items: HBoxContainer
var _item_labels := {}
var _wounds: Label
var _posture: Label
var _message: Label
var _compass: Control
var _msg_t := 0.0
var _extract_bar: ProgressBar
static var _SELECTED_BOX := _item_box(Tema.C_PERIGO)
static var _PLAIN_BOX := _item_box(Color(0, 0, 0, 0))


static func _item_box(bg: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.content_margin_left = 3
	b.content_margin_right = 3
	return b


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Tema.get_theme()
	add_child(root)
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -24
	root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)
	_time = Tema.label("08:00", 16, Tema.C_DESTAQUE)
	_ammo = Tema.label("")
	_items = HBoxContainer.new()
	_items.add_theme_constant_override("separation", 10)
	for item in Player.ITEM_CYCLE:
		var l := Tema.label("")
		_item_labels[item] = l
		_items.add_child(l)
	_wounds = Tema.label("")
	_posture = Tema.label("")
	for l in [_time, _ammo, _items, _wounds, _posture]:
		row.add_child(l)
	_compass = Control.new()
	_compass.custom_minimum_size = Vector2(28, 28)
	_compass.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_compass.position = Vector2(640 - 36, 6)
	_compass.draw.connect(_draw_compass)
	root.add_child(_compass)
	_message = Tema.label("", 16, Tema.C_DESTAQUE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# faixa da largura da tela, texto centralizado
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 40
	_message.offset_bottom = 60
	root.add_child(_message)
	_extract_bar = ProgressBar.new()
	_extract_bar.show_percentage = false
	_extract_bar.size = Vector2(80, 6)
	_extract_bar.position = Vector2(280, 300)
	_extract_bar.max_value = 1.0
	_extract_bar.visible = false
	root.add_child(_extract_bar)


func show_message(text: String, seconds: float = 3.0) -> void:
	_message.text = text
	_msg_t = seconds


func _process(delta: float) -> void:
	if controller == null or controller.player == null:
		return
	var p := controller.player
	var c := controller.clock
	if c.has_limit():
		var r := c.remaining()
		_time.text = "%02d:%02d" % [int(r) / 60, int(r) % 60]
		_time.visible = r >= 60.0 or fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.4
		_time.add_theme_color_override("font_color", Tema.C_PERIGO if r < 60.0 else Tema.C_DESTAQUE)
	else:
		_time.text = "Treino"
	_ammo.text = "Balas %d" % p.inventory.rifle_ammo
	for item in Player.ITEM_CYCLE:
		_show_item(_item_labels[item], item, p.inventory.count(item), item == p.selected_item)
	var w := ""
	for i in p.wounds.hits_to_die:
		w += "+" if i < p.wounds.wounds else "o"
	_wounds.text = "Ferimentos " + w
	_wounds.add_theme_color_override("font_color", Tema.C_PERIGO if p.wounds.is_wounded() else Tema.C_TEXTO)
	_posture.text = POSTURE_NAMES[p.posture]
	_msg_t -= delta
	_message.visible = _msg_t > 0.0
	var prog := controller.extraction_progress()
	_extract_bar.visible = prog > 0.0
	_extract_bar.value = prog
	_compass.queue_redraw()


## Item marcado para uso: etiqueta vermelha com texto claro. A fonte pixel tem traço
## de 1 px; negrito falso (contorno ou cópia deslocada) borra as letras.
func _show_item(l: Label, item: StringName, n: int, selected: bool) -> void:
	l.text = "%s %d" % [ITEM_NAMES[item], n]
	l.add_theme_stylebox_override("normal", _SELECTED_BOX if selected else _PLAIN_BOX)


func _draw_compass() -> void:
	if controller == null or controller.player == null:
		return
	var center := Vector2(14, 14)
	_compass.draw_circle(center, 13, Color(0, 0, 0, 0.5))
	_compass.draw_arc(center, 13, 0, TAU, 24, Tema.C_BORDA, 1.0)
	var goal := controller.compass_target()
	var dir := (goal - controller.player.global_position)
	if dir.length() < 1.0:
		return
	var a := dir.normalized()
	var col := Tema.C_OK if controller.objective_done or controller.def.objective_type == MissionDef.Objective.NONE else Tema.C_PERIGO
	_compass.draw_line(center, center + a * 10.0, col, 2.0)
	_compass.draw_circle(center + a * 10.0, 2.0, col)
