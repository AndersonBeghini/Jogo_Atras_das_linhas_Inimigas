extends Screen
## Briefing e planejamento: texto da missão, carga, conteúdo e ordem das cápsulas e rota do avião.

const ITEM_LABELS := {
	&"rifle_mag": "Carregador", &"grenades": "Granada", &"time_bombs": "Explosivo",
	&"rockets": "Foguete", &"medkits": "Kit médico",
}
const ITEM_TIPS := {
	&"rifle_mag": "Carregador de 30 balas", &"grenades": "Granada de mão", &"time_bombs": "Explosivo de tempo",
	&"rockets": "Foguete (lançador)", &"medkits": "Kit médico",
}
const ICONS := preload("res://assets/sprites/ui/itens_carga.png")

var _def: MissionDef
var _map: Control
## Terreno e marcadores da carta (lidos da fase fora da árvore).
var _data: MapData
var _world := Rect2()
var _insertion := Vector2.ZERO
var _extraction := Vector2.ZERO
var _pods: Array = []           # PodKit.Kit na ordem de lançamento
var _route: FlightPath
var _counts: Dictionary = {}
var _bag: BackpackView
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
	# títulos longos diminuem para não invadir o mapa (coluna esquerda de ~300 px)
	var fs := 22
	while fs > 12 and Tema.TITLE_FONT.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 296.0:
		fs -= 1
	t.add_theme_font_size_override("font_size", fs)
	t.position = Vector2(12, 6)
	add_child(t)
	var left := panel(Vector2(12, 36), Vector2(290, 100))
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
	il.position = Vector2(14, 140)
	add_child(il)
	# a mochila desenhada com os itens dentro, e a lista para tirar e pôr
	_bag = BackpackView.new()
	_bag.name = "Mochila"
	_bag.position = Vector2(13, 158)
	add_child(_bag)
	var lp := panel(Vector2(12, 236), Vector2(290, 118))
	var lvb := vbox(lp, 1)
	_counts = game().loadout.counts
	for item in Loadout.ORDER:
		var row := hbox(lvb, 4)
		row.tooltip_text = ITEM_TIPS[item]
		var icon := TextureRect.new()
		var at := AtlasTexture.new()
		at.atlas = ICONS
		at.region = Rect2(Loadout.ORDER.find(item) * 40, 0, BackpackView.ICON_W[item], 16)
		icon.texture = at
		icon.custom_minimum_size = Vector2(40, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var name_l := Tema.label("%s (%d)" % [ITEM_LABELS[item], Loadout.COST[item]], 16)
		name_l.custom_minimum_size = Vector2(128, 0)
		row.add_child(name_l)
		var minus := Tema.button("-", _change.bind(item, -1))
		row.add_child(minus)
		var cnt := Tema.label(str(_counts[item]), 16, Tema.C_DESTAQUE)
		cnt.name = "n_" + str(item)
		cnt.custom_minimum_size = Vector2(22, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(cnt)
		row.add_child(Tema.button("+", _change.bind(item, 1)))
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
	_data = MapData.from_level(lvl, false)
	_world = _data.world
	_insertion = lvl.get_node(^"Insercao").position
	_extraction = lvl.get_node(^"Extracao").position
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
	var w := lo.warnings(_def.objective_type, _def.bombs_needed)
	if not lo.fits(cap):
		w.append("Peso demais! Tire alguma coisa.")
	_bag.show_load(_counts, lo.used_capacity(), cap, w)
	_jump.disabled = not lo.fits(cap)
	for i in _pod_btns.size():
		_pod_btns[i].text = "Cápsula %d: %s" % [i + 1, PodKit.display_name(_pods[i])]
		_pod_btns[i].tooltip_text = PodKit.description(_pods[i])
	_map.queue_redraw()


const LEGEND_H := 30.0


func _draw_map() -> void:
	var area := Rect2(Vector2.ZERO, _map.size - Vector2(0, LEGEND_H))
	Carta.draw(_map, area, _data)
	# rota do avião: tracejado com o aviãozinho no meio
	var a := Carta.to_map(_route.start, area, _world)
	var b := Carta.to_map(_route.end, area, _world)
	_map.draw_dashed_line(a, b, Color("2e5a20"), 2.0, 6.0)
	var d := _route.dir
	_map.draw_colored_polygon(PackedVector2Array([b + d * 4.0, b - d * 6.0 + d.orthogonal() * 5.0, b - d * 6.0 - d.orthogonal() * 5.0]), Color("2e5a20"))
	Carta.icon(_map, &"aviao", a.lerp(b, 0.5), 6.0, d)
	Carta.draw_legend(_map, Rect2(Vector2(0, _map.size.y - LEGEND_H + 4.0), Vector2(_map.size.x, LEGEND_H - 4.0)), Carta.kinds_in(_data))


func _do_jump() -> void:
	game().loadout.counts = _counts
	_sync_pods()
	game().start_mission()


func _on_back() -> void:
	go(&"mission_select")
