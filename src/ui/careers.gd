extends Screen
## Carreiras: escolher (abre a ficha com posto e medalhas), criar, ver o memorial e excluir.

var _list: VBoxContainer
var _new_panel: PanelContainer
var _name_edit: LineEdit
var _error: Label
var _level_desc: Label
var _level := Difficulty.Level.VETERANO
var _level_btns: Array[Button] = []
var _memorial := false
var _confirm: PanelContainer
var _to_delete: Career
var _title: Label
var _menu: HBoxContainer
var _card: CareerCard
var _hint: Label


func _build() -> void:
	_title = Tema.title("CARREIRAS", 28)
	_title.position = Vector2(24, 12)
	add_child(_title)
	var left := panel(Vector2(24, 52), Vector2(300, 288))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = vbox(scroll, 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# ficha do soldado escolhido
	_hint = Tema.label("Escolha um soldado para ver a ficha:\nposto, promoções e medalhas.", 16, Tema.C_APAGADO)
	_hint.position = Vector2(340, 60)
	add_child(_hint)
	_card = CareerCard.new()
	_card.name = "Ficha"
	_card.position = Vector2(334, 52)
	_card.custom_minimum_size = Vector2(290, 0)
	_card.visible = false
	_card.play_pressed.connect(func(): go(&"mission_select"))
	add_child(_card)
	_menu = HBoxContainer.new()
	_menu.position = Vector2(334, 316)
	_menu.add_theme_constant_override("separation", 6)
	add_child(_menu)
	_menu.add_child(Tema.button("Nova carreira", _open_new))
	_menu.add_child(Tema.button("Memorial", func(): _memorial = not _memorial; _refresh()))
	_menu.add_child(Tema.button("Voltar", _on_back))
	_build_new_panel()
	_build_confirm()
	_refresh()


func _revive(c: Career) -> void:
	c.revive()
	game().save()
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	_title.text = "MEMORIAL" if _memorial else "CARREIRAS"
	_card.visible = false
	_hint.visible = not _memorial
	var items: Array = game().fallen_careers() if _memorial else game().active_careers()
	_first_focus = null
	if items.is_empty():
		var l := Tema.label("Ninguém aqui ainda." if _memorial else "Nenhuma carreira. Crie uma nova.", 16, Tema.C_APAGADO)
		_list.add_child(l)
	for c in items:
		var row := hbox(_list, 4)
		var info := "%s — %s\n%s · %d pts · %d missões" % [c.name, c.rank(), Difficulty.display_name(c.level), c.points, c.missions_flown]
		if _memorial:
			info += "\n" + ("Morto em combate" if c.status == Career.Status.KIA else "Desaparecido em ação")
			if not c.medals.is_empty():
				info += " · " + ", ".join(c.medals.map(func(m): return Progression.MEDAL_NAMES.get(m, m)))
			var l := Tema.label(info, 16)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var rb := Tema.button("Reviver", _revive.bind(c))
			row.add_child(rb)
			if _first_focus == null:
				_first_focus = rb
			continue
		var b := Tema.button(info, _pick.bind(c))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		row.add_child(Tema.button("X", _ask_delete.bind(c)))
		if _first_focus == null:
			_first_focus = b
	if _first_focus == null:
		_first_focus = _right_first()
	if is_inside_tree():
		_first_focus.grab_focus.call_deferred()


func _right_first() -> Control:
	return _menu.get_child(0)


## Escolher um soldado abre a ficha; "Jogar com este soldado" segue para as missões.
func _pick(c: Career) -> void:
	game().current = c
	_card.show_career(c)
	_card.visible = true
	_hint.visible = false
	_card.play_button.grab_focus.call_deferred()


func _build_new_panel() -> void:
	_new_panel = panel(Vector2(120, 60), Vector2(400, 250))
	_new_panel.visible = false
	var v := vbox(_new_panel, 6)
	v.add_child(Tema.title("NOVO SOLDADO", 20))
	v.add_child(Tema.label("Nome:"))
	_name_edit = LineEdit.new()
	_name_edit.max_length = 24
	_name_edit.placeholder_text = "Ex.: Sgt. Moreira"
	_name_edit.text_submitted.connect(func(_t): _create())
	v.add_child(_name_edit)
	v.add_child(Tema.label("Dificuldade:"))
	var h := hbox(v, 4)
	for lv in [Difficulty.Level.RECRUTA, Difficulty.Level.SOLDADO, Difficulty.Level.VETERANO]:
		var b := Tema.button(Difficulty.display_name(lv), _set_level.bind(lv))
		b.toggle_mode = true
		h.add_child(b)
		_level_btns.append(b)
	_level_desc = Tema.label("", 16, Tema.C_APAGADO)
	_level_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_level_desc.custom_minimum_size = Vector2(380, 36)
	v.add_child(_level_desc)
	_error = Tema.label("", 16, Tema.C_PERIGO)
	v.add_child(_error)
	var h2 := hbox(v, 6)
	h2.add_child(Tema.button("Criar", _create))
	h2.add_child(Tema.button("Cancelar", func(): _new_panel.visible = false; _refresh()))
	_set_level(Difficulty.Level.VETERANO)


func _set_level(lv: int) -> void:
	_level = lv
	for i in _level_btns.size():
		_level_btns[i].button_pressed = i == lv
	_level_desc.text = Difficulty.description(lv)


func _open_new() -> void:
	_new_panel.visible = true
	_name_edit.text = ""
	_error.text = ""
	_name_edit.grab_focus()


func _create() -> void:
	var err := Career.validate_name(_name_edit.text, game().careers)
	if err != "":
		_error.text = err
		return
	game().current = game().create_career(_name_edit.text, _level)
	_new_panel.visible = false
	go(&"mission_select")


func _build_confirm() -> void:
	_confirm = panel(Vector2(170, 130), Vector2(300, 90))
	_confirm.visible = false
	var v := vbox(_confirm)
	v.add_child(Tema.label("Excluir esta carreira para sempre?"))
	var h := hbox(v)
	h.add_child(Tema.button("Excluir", func():
		game().delete_career(_to_delete)
		_confirm.visible = false
		_refresh()))
	h.add_child(Tema.button("Cancelar", func(): _confirm.visible = false; _refresh()))


func _ask_delete(c: Career) -> void:
	_to_delete = c
	_confirm.visible = true
	_confirm.get_child(0).get_child(1).get_child(1).grab_focus()


func _on_back() -> void:
	if _new_panel.visible or _confirm.visible:
		_new_panel.visible = false
		_confirm.visible = false
		_refresh()
	else:
		go(&"title")
