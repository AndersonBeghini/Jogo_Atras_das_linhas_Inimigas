class_name Screen
extends Control
## Base das telas: fundo de deserto em pixel art, tema, foco inicial e navegação.

const BG_TILES := preload("res://assets/tiles/terreno.png")

var _first_focus: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Tema.get_theme()
	_background()
	_build()
	if _first_focus:
		_first_focus.grab_focus.call_deferred()


## Sobrescrever: monta a tela.
func _build() -> void:
	pass


func go(screen: StringName) -> void:
	var r := get_node_or_null(^"/root/Router")
	if r:
		r.go(screen)


func game() -> Node:
	return get_node(^"/root/Game")


func _background() -> void:
	var bg := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = BG_TILES
	at.region = Rect2(0, 0, 16, 16)
	bg.texture = at
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.48, 0.38)
	add_child(bg)
	var vignette := ColorRect.new()
	vignette.color = Color(0.05, 0.06, 0.04, 0.55)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)


func panel(pos: Vector2, size_: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = size_
	add_child(p)
	return p


func vbox(parent: Control, sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


func hbox(parent: Control, sep: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


## Sobrescrever: o que Esc/voltar faz.
func _on_back() -> void:
	pass
