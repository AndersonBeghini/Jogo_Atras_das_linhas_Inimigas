extends Screen
## Opções: esquema de controle, teclas, volumes e tela cheia.

const ACTION_NAMES := {
	&"move_up": "Mover cima", &"move_down": "Mover baixo", &"move_left": "Mover esquerda", &"move_right": "Mover direita",
	&"fire": "Atirar", &"posture_cycle": "Trocar postura", &"use_item": "Usar item", &"item_next": "Próximo item",
	&"item_prev": "Item anterior", &"knife": "Faca", &"pause": "Pausa", &"map": "Mapa",
}

var _settings: Node
var _scheme_btn: Button
var _waiting: StringName = &""
var _key_btns: Dictionary = {}


func _build() -> void:
	_settings = get_node_or_null(^"/root/Settings")
	var t := Tema.title("OPÇÕES", 28)
	t.position = Vector2(24, 10)
	add_child(t)
	var left := panel(Vector2(24, 50), Vector2(270, 270))
	var lv := vbox(left, 6)
	_scheme_btn = Tema.button("", _toggle_scheme)
	lv.add_child(_scheme_btn)
	var desc := Tema.label("Clássico: o tiro sai para onde o soldado\nestá virado (8 direções).\nModerno: WASD move e o mouse mira.", 16, Tema.C_APAGADO)
	lv.add_child(desc)
	lv.add_child(Tema.label("Música"))
	lv.add_child(_slider(_settings.music_volume if _settings else 0.8, func(v): _set_option(&"music_volume", v)))
	lv.add_child(Tema.label("Efeitos"))
	lv.add_child(_slider(_settings.sfx_volume if _settings else 1.0, func(v): _set_option(&"sfx_volume", v)))
	var fs := CheckButton.new()
	fs.text = "Tela cheia"
	fs.button_pressed = _settings.fullscreen if _settings else true
	fs.toggled.connect(func(on): _set_option(&"fullscreen", on))
	lv.add_child(fs)
	var right := panel(Vector2(304, 50), Vector2(312, 270))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	right.add_child(grid)
	for a in ACTION_NAMES:
		var l := Tema.label(ACTION_NAMES[a], 16)
		l.custom_minimum_size = Vector2(150, 0)
		grid.add_child(l)
		var b := Tema.button("", _start_rebind.bind(a))
		b.custom_minimum_size = Vector2(130, 0)
		grid.add_child(b)
		_key_btns[a] = b
	var back := Tema.button("Voltar", _on_back)
	back.position = Vector2(24, 328)
	add_child(back)
	_first_focus = _scheme_btn
	_update_labels()


func _slider(value: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(220, 16)
	s.value_changed.connect(cb)
	return s


func _set_option(prop: StringName, v) -> void:
	if _settings == null:
		return
	_settings.set(prop, v)
	_settings.apply()
	_settings.save()


func _toggle_scheme() -> void:
	if _settings:
		_settings.scheme = 1 - _settings.scheme
		_settings.save()
	_update_labels()


func _start_rebind(a: StringName) -> void:
	_waiting = a
	_key_btns[a].text = "Aperte uma tecla..."


func _input(event: InputEvent) -> void:
	if _waiting == &"" or not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE and _settings:
		_settings.rebind(_waiting, event)
	_waiting = &""
	_update_labels()


func _update_labels() -> void:
	var modern: bool = _settings != null and _settings.scheme == 1
	_scheme_btn.text = "Controle: " + ("Moderno (mouse)" if modern else "Clássico")
	for a in _key_btns:
		_key_btns[a].text = _settings.key_label(a) if _settings else "—"


func _on_back() -> void:
	if _waiting != &"":
		return
	var r := get_node_or_null(^"/root/Router")
	if r:
		r.back()
