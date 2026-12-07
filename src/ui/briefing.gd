extends Screen
## Briefing e planejamento: texto da missão, carga, ponto de salto e cápsulas no mapa.

const ITEM_LABELS := {
	&"rifle_mag": "Carregador (30 balas)", &"grenades": "Granada", &"time_bombs": "Explosivo de tempo",
	&"rockets": "Foguete", &"medkits": "Kit médico",
}

var _def: MissionDef
var _map: Control
var _cells: Array = []          # [Vector2i, atlas]
var _world := Rect2()
var _insertion := Vector2.ZERO
var _extraction := Vector2.ZERO
var _objectives: Array = []
var _intel: Array = []          # posições fixas conhecidas (torres, ninhos, bunker)
var _pods: Array = []           # 3 × {kit, pos}
var _mode := -1                 # -1 = ponto de salto; 0..2 = cápsula
var _cursor := Vector2.ZERO
var _counts: Dictionary = {}
var _cap_label: Label
var _warn: Label
var _jump: Button
var _mode_label: Label
var _pod_btns: Array[Button] = []


func _build() -> void:
	_def = game().mission
	_read_level()
	_pods = []
	for i in PodKit.PODS_PER_MISSION:
		_pods.append({"kit": [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO][i], "pos": Vector2.INF})
	_cursor = _insertion
	var lv: int = game().current.level if game().current else Difficulty.Level.VETERANO
	# coluna esquerda: briefing + carga
	var t := Tema.title(_def.title.to_upper(), 22)
	t.position = Vector2(12, 6)
	add_child(t)
	var left := panel(Vector2(12, 36), Vector2(290, 150))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var txt := Tema.label(_def.briefing, 16)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(270, 0)
	scroll.add_child(txt)
	var limit := Difficulty.time_limit(_def.time_limit_s, lv)
	var info := "Sem limite de tempo." if _def.time_limit_s <= 0.0 else "Tempo: %d:%02d · Dificuldade: %s" % [int(limit) / 60, int(limit) % 60, Difficulty.display_name(lv)]
	var il := Tema.label(info, 16, Tema.C_DESTAQUE)
	il.position = Vector2(14, 190)
	add_child(il)
	var lp := panel(Vector2(12, 210), Vector2(290, 114))
	var lvb := vbox(lp, 1)
	_counts = game().loadout.counts
	for item in Loadout.ORDER:
		var row := hbox(lvb, 4)
		var name_l := Tema.label("%s (%d)" % [ITEM_LABELS[item], Loadout.COST[item]], 16)
		name_l.custom_minimum_size = Vector2(170, 0)
		row.add_child(name_l)
		var minus := Tema.button("-", _change.bind(item, -1))
		row.add_child(minus)
		var cnt := Tema.label(str(_counts[item]), 16, Tema.C_DESTAQUE)
		cnt.name = "n_" + str(item)
		cnt.custom_minimum_size = Vector2(22, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(cnt)
		row.add_child(Tema.button("+", _change.bind(item, 1)))
	_cap_label = Tema.label("", 16)
	_cap_label.position = Vector2(14, 326)
	add_child(_cap_label)
	_warn = Tema.label("", 16, Tema.C_PERIGO)
	_warn.position = Vector2(14, 342)
	add_child(_warn)
	# coluna direita: mapa + cápsulas
	var mp := panel(Vector2(310, 6), Vector2(322, 212))
	_map = Control.new()
	_map.custom_minimum_size = Vector2(310, 200)
	_map.focus_mode = Control.FOCUS_ALL
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_map_input)
	mp.add_child(_map)
	_mode_label = Tema.label("", 16, Tema.C_DESTAQUE)
	_mode_label.position = Vector2(312, 222)
	add_child(_mode_label)
	var pv := VBoxContainer.new()
	pv.position = Vector2(312, 242)
	pv.add_theme_constant_override("separation", 2)
	add_child(pv)
	var hs := hbox(pv, 4)
	hs.add_child(Tema.button("Escolher ponto de salto", func(): _set_mode(-1)))
	for i in PodKit.PODS_PER_MISSION:
		var h := hbox(pv, 4)
		var kb := Tema.button("", _cycle_kit.bind(i))
		kb.custom_minimum_size = Vector2(190, 0)
		h.add_child(kb)
		_pod_btns.append(kb)
		h.add_child(Tema.button("Posicionar", _set_mode.bind(i)))
	var bottom := hbox(self, 8)
	bottom.position = Vector2(440, 336)
	_jump = Tema.button("SALTAR!", _do_jump)
	bottom.add_child(Tema.button("Voltar", _on_back))
	bottom.add_child(_jump)
	_first_focus = _jump
	_set_mode(-1)
	_refresh()


## Monta a fase fora da árvore só para ler o terreno e os marcadores.
func _read_level() -> void:
	var lvl: MissionController = load(_def.scene_path).instantiate()
	lvl._build_level()
	var t := lvl.terrain()
	var used := t.get_used_rect()
	_world = Rect2(Vector2(used.position) * 16.0, Vector2(used.size) * 16.0)
	for c in t.get_used_cells():
		var at := t.get_cell_atlas_coords(c)
		if at in Terreno.SOLIDOS or at in [Terreno.TRINCHEIRA, Terreno.ESTRADA, Terreno.PISO]:
			_cells.append([c, at])
	_insertion = lvl.get_node(^"Insercao").position
	_extraction = lvl.get_node(^"Extracao").position
	for n in lvl.find_children("*", "", true, false):
		if n is ObjectiveTarget:
			_objectives.append(n.position)
		elif n is TurretBase or (n is SoldierEnemy and n.mode == "tower"):
			_intel.append(n.position)
	lvl.free()


func _change(item: StringName, d: int) -> void:
	_counts[item] = maxi(int(_counts[item]) + d, 0)
	_refresh()


func _cycle_kit(i: int) -> void:
	_pods[i]["kit"] = (int(_pods[i]["kit"]) + 1) % PodKit.Kit.size()
	_sync_pods()
	_refresh()


func _set_mode(m: int) -> void:
	_mode = m
	_mode_label.text = "Clique no mapa: ponto de salto" if m < 0 else "Clique no mapa: cápsula %d" % (m + 1)
	_map.grab_focus()
	_map.queue_redraw()


## Usado pela tela e pelos testes.
func place_pod(i: int, kit: int, world_pos: Vector2) -> void:
	_pods[i]["kit"] = kit
	_pods[i]["pos"] = _clamp_world(world_pos)
	_sync_pods()
	_refresh()


func set_drop_point(world_pos: Vector2) -> void:
	game().drop_point = _clamp_world(world_pos)
	_refresh()


func _clamp_world(p: Vector2) -> Vector2:
	return p.clamp(_world.position + Vector2(24, 24), _world.end - Vector2(24, 24))


func _sync_pods() -> void:
	var plan: Array = []
	for p in _pods:
		if p["pos"] != Vector2.INF:
			plan.append({"kit": p["kit"], "pos": p["pos"]})
	game().pod_plan = plan


func _refresh() -> void:
	var lv: int = game().current.level if game().current else Difficulty.Level.VETERANO
	var cap := Difficulty.carry_capacity(lv)
	var lo: Loadout = game().loadout
	for item in Loadout.ORDER:
		var n := find_child("n_" + str(item), true, false)
		if n:
			n.text = str(_counts[item])
	_cap_label.text = "Carga: %d / %d" % [lo.used_capacity(), cap]
	_cap_label.add_theme_color_override("font_color", Tema.C_PERIGO if not lo.fits(cap) else Tema.C_TEXTO)
	var w := lo.warnings(_def.objective_type)
	if not lo.fits(cap):
		w.append("Peso demais! Tire alguma coisa.")
	_warn.text = " ".join(w)
	_jump.disabled = not lo.fits(cap)
	for i in _pod_btns.size():
		var placed: bool = _pods[i]["pos"] != Vector2.INF
		_pod_btns[i].text = "Cápsula %d: %s%s" % [i + 1, PodKit.display_name(_pods[i]["kit"]), "" if placed else " (sem lugar)"]
		_pod_btns[i].tooltip_text = PodKit.description(_pods[i]["kit"])
	_map.queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var k := _scale()
	var off := (_map.size - _world.size * k) / 2.0
	return off + (p - _world.position) * k


func _to_world(m: Vector2) -> Vector2:
	var k := _scale()
	var off := (_map.size - _world.size * k) / 2.0
	return (m - off) / k + _world.position


func _scale() -> float:
	return minf(_map.size.x / _world.size.x, _map.size.y / _world.size.y)


func _map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_place_at(_to_world(event.position))
	elif event is InputEventMouseMotion:
		_cursor = _to_world(event.position)
		_map.queue_redraw()
	else:
		var step := 32.0
		var d := Vector2.ZERO
		if event.is_action_pressed(&"ui_left", true): d.x -= step
		if event.is_action_pressed(&"ui_right", true): d.x += step
		if event.is_action_pressed(&"ui_up", true): d.y -= step
		if event.is_action_pressed(&"ui_down", true): d.y += step
		if d != Vector2.ZERO:
			_cursor = _clamp_world(_cursor + d)
			_map.accept_event()
			_map.queue_redraw()
		elif event.is_action_pressed(&"ui_accept"):
			_place_at(_cursor)
			_map.accept_event()


func _place_at(world: Vector2) -> void:
	_cursor = _clamp_world(world)
	if _mode < 0:
		set_drop_point(_cursor)
	else:
		place_pod(_mode, _pods[_mode]["kit"], _cursor)
		_set_mode(-1) if _mode == PodKit.PODS_PER_MISSION - 1 else _set_mode(_mode + 1)


func _draw_map() -> void:
	var k := _scale()
	_map.draw_rect(Rect2(_to_map(_world.position), _world.size * k), Color("c9a86e") if _def.theater != "treino" else Color("6f9446"))
	for cell in _cells:
		var at: Vector2i = cell[1]
		var col := Color("6e6258")
		if at == Terreno.TRINCHEIRA:
			col = Color("5a4128")
		elif at == Terreno.ESTRADA:
			col = Color("9c8668")
		elif at == Terreno.PISO:
			col = Color("9a9a90")
		_map.draw_rect(Rect2(_to_map(Vector2(cell[0]) * 16.0), Vector2.ONE * maxf(16.0 * k, 1.0)), col)
	for p in _intel:
		_map.draw_rect(Rect2(_to_map(p) - Vector2(2, 2), Vector2(4, 4)), Tema.C_PERIGO)
	for p in _objectives:
		_map.draw_circle(_to_map(p), 4, Tema.C_DESTAQUE)
	_map.draw_circle(_to_map(_extraction), 5, Color("5aa0e6"))
	var drop: Vector2 = game().drop_point if game().drop_point != Vector2.INF else _insertion
	_map.draw_arc(_to_map(drop), 5, 0, TAU, 16, Tema.C_OK, 2.0)
	for i in _pods.size():
		if _pods[i]["pos"] != Vector2.INF:
			var mp := _to_map(_pods[i]["pos"])
			_map.draw_rect(Rect2(mp - Vector2(3, 3), Vector2(6, 6)), Color.WHITE)
			_map.draw_string(Tema.FONT, mp + Vector2(4, -2), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if _map.has_focus() or _map.get_rect().has_point(_map.get_local_mouse_position()):
		var c := _to_map(_cursor)
		_map.draw_line(c - Vector2(5, 0), c + Vector2(5, 0), Color.WHITE)
		_map.draw_line(c - Vector2(0, 5), c + Vector2(0, 5), Color.WHITE)


func _do_jump() -> void:
	game().loadout.counts = _counts
	_sync_pods()
	game().start_mission()


func _on_back() -> void:
	go(&"mission_select")
