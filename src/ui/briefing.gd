extends Screen
## Briefing e planejamento: texto da missão, carga, conteúdo e ordem das cápsulas e rota do avião.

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
var _pods: Array = []           # PodKit.Kit na ordem de lançamento
var _route: FlightPath
var _counts: Dictionary = {}
var _cap_label: Label
var _warn: Label
var _jump: Button
var _route_label: Label
var _pod_btns: Array[Button] = []


func _build() -> void:
	_def = game().mission
	_read_level()
	_route = FlightPath.for_map(_world, _insertion)
	_pods = [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO].slice(0, PodKit.PODS_PER_MISSION)
	_sync_pods()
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
	_map.draw.connect(_draw_map)
	mp.add_child(_map)
	_route_label = Tema.label("Rota do avião: Tiro lança as cápsulas na ordem abaixo e depois salta.", 16, Tema.C_DESTAQUE)
	_route_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_label.custom_minimum_size = Vector2(320, 0)
	_route_label.position = Vector2(312, 220)
	add_child(_route_label)
	var pv := VBoxContainer.new()
	pv.position = Vector2(312, 258)
	pv.add_theme_constant_override("separation", 2)
	add_child(pv)
	for i in PodKit.PODS_PER_MISSION:
		var h := hbox(pv, 4)
		var kb := Tema.button("", _cycle_kit.bind(i))
		kb.custom_minimum_size = Vector2(190, 0)
		h.add_child(kb)
		_pod_btns.append(kb)
	var bottom := hbox(self, 8)
	bottom.position = Vector2(440, 336)
	_jump = Tema.button("SALTAR!", _do_jump)
	bottom.add_child(Tema.button("Voltar", _on_back))
	bottom.add_child(_jump)
	_first_focus = _jump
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
	_pods[i] = (int(_pods[i]) + 1) % PodKit.Kit.size()
	_sync_pods()
	_refresh()


func _sync_pods() -> void:
	game().pod_plan = _pods.duplicate()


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
	var w := lo.warnings(_def.objective_type, _def.bombs_needed)
	if not lo.fits(cap):
		w.append("Peso demais! Tire alguma coisa.")
	_warn.text = " ".join(w)
	_jump.disabled = not lo.fits(cap)
	for i in _pod_btns.size():
		_pod_btns[i].text = "Cápsula %d: %s" % [i + 1, PodKit.display_name(_pods[i])]
		_pod_btns[i].tooltip_text = PodKit.description(_pods[i])
	_map.queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var k := _scale()
	var off := (_map.size - _world.size * k) / 2.0
	return off + (p - _world.position) * k


func _scale() -> float:
	return minf(_map.size.x / _world.size.x, _map.size.y / _world.size.y)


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
	_map.draw_circle(_to_map(_insertion), 3, Tema.C_OK)
	var a := _to_map(_route.start)
	var b := _to_map(_route.end)
	_map.draw_line(a, b, Tema.C_OK, 2.0)
	var d := _route.dir
	_map.draw_colored_polygon(PackedVector2Array([b + d * 4.0, b - d * 6.0 + d.orthogonal() * 5.0, b - d * 6.0 - d.orthogonal() * 5.0]), Tema.C_OK)


func _do_jump() -> void:
	game().loadout.counts = _counts
	_sync_pods()
	game().start_mission()


func _on_back() -> void:
	go(&"mission_select")
