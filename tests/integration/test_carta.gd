extends GutTest
## Mapa da missão como carta militar: dados (MapData) e desenho (Carta).


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _load(id: String) -> MissionController:
	var lvl: MissionController = load(MissionCatalog.get_def(id).scene_path).instantiate()
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	if lvl.pause_menu.visible:
		lvl.pause_menu.resume()  # skip_parachute abre a pausa no início
	get_tree().paused = false
	return lvl


func _kinds(d: MapData) -> Array:
	return d.markers.map(func(mk): return mk.kind)


func test_map_data_desert_2_has_folder_water_grass():
	var d := MapData.from_level(_load("deserto_2"), true)
	assert_true(_kinds(d).has(&"pasta"))
	assert_gt(d.terrain.get(&"agua", []).size(), 0)
	assert_gt(d.terrain.get(&"grama", []).size(), 0)


func test_map_data_desert_3_has_cell_and_ruins():
	var d := MapData.from_level(_load("deserto_3"), true)
	assert_true(_kinds(d).has(&"cela"))
	assert_gt(d.terrain.get(&"rocha", []).size(), 0)


func test_map_data_live_drops_taken_folder():
	var l2 := _load("deserto_2")
	var d2 := MapData.from_level(l2, true)
	var folder: CollectItem = l2.find_children("*", "CollectItem", true, false)[0]
	l2.player.global_position = folder.global_position
	await wait_physics_frames(3)
	d2.refresh_markers(l2, true)
	assert_false(_kinds(d2).has(&"pasta"))


func test_map_data_live_drops_open_cell():
	var l3 := _load("deserto_3")
	var d3 := MapData.from_level(l3, true)
	assert_true(_kinds(d3).has(&"cela"))
	var cell: PrisonCell = l3.get_node("Cela")
	l3.player.global_position = cell.global_position + Vector2(0, 8)
	await wait_physics_frames(4)
	d3.refresh_markers(l3, true)
	assert_false(_kinds(d3).has(&"cela"))


func test_map_data_rows_are_merged():
	var d := MapData.from_level(_load("deserto_1"), true)
	var total := 0
	for k in d.terrain:
		total += d.terrain[k].size()
	assert_gt(total, 0)
	assert_lt(total, 3000)


func test_map_data_briefing_has_intel_not_player():
	var lvl: MissionController = load(MissionCatalog.get_def("deserto_1").scene_path).instantiate()
	lvl._build_level()
	var d := MapData.from_level(lvl, false)
	var k := _kinds(d)
	assert_true(k.has(&"torre"))
	assert_true(k.has(&"posicao"))
	assert_true(k.has(&"insercao"))
	assert_true(k.has(&"resgate"))
	assert_true(k.has(&"alvo"))
	assert_false(k.has(&"jogador"))
	lvl.free()


# ------------------------------------------------------------ desenho
func test_carta_draws_every_level():
	for id in ["treino", "deserto_1", "deserto_2", "deserto_3", "deserto_4"]:
		var lvl := _load(id)
		lvl.map_overlay.open()
		await wait_process_frames(2)
		var d: MapData = lvl.map_overlay._map.data
		assert_not_null(d, id)
		var k := Carta.kinds_in(d)
		assert_true(k.has(&"resgate"), id)
		assert_true(k.has(&"jogador"), id)
		lvl.map_overlay.close()
		lvl.free()


func test_icon_scale_clamped():
	var world := Rect2(0, 0, 2560, 1600)
	for area in [Rect2(0, 0, 380, 290), Rect2(0, 0, 590, 280), Rect2(0, 0, 3000, 2000), Rect2(0, 0, 60, 40)]:
		var s := Carta.icon_size(Carta.scale_for(area, world))
		assert_between(s, 5.0, 9.0)


func test_legend_lists_folder_on_desert_2():
	var d := MapData.from_level(_load("deserto_2"), true)
	var k := Carta.kinds_in(d)
	assert_true(k.has(&"pasta"))
	assert_false(k.has(&"arame"), "arame é desenhado, não vai na legenda")
	assert_eq(Carta.NAMES[&"pasta"], "Documentos")


func test_compass_avoids_markers():
	var r := Rect2(0, 0, 400, 250)
	var c := Carta.compass_center(r, 10.0, [Vector2(390, 240), Vector2(10, 10)])
	# cantos ocupados: sobra o de cima à direita ou o de baixo à esquerda
	assert_true(c.distance_to(Vector2(390, 240)) > 100.0 and c.distance_to(Vector2(10, 10)) > 100.0)


# ------------------------------------------------------------ Ártico
const FaseObj := preload("res://tests/integration/missao_objetivos.gd")


func _snow_level() -> MissionController:
	var lvl := FaseObj.new()
	lvl.objective = MissionDef.Objective.PHOTO
	lvl.fill = Terreno.NEVE
	lvl.build = func(l: MissionController) -> void:
		l.paint_rect(Rect2i(20, 10, 8, 5), Terreno.GELO)
		l.add_photo_target("Estacao", Vector2(500, 300))
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func test_map_data_snow_ice_and_photo():
	var lvl := _snow_level()
	var d := MapData.from_level(lvl, true)
	assert_true(d.snow_base)
	assert_false(d.grass_base)
	assert_gt(d.terrain.get(&"gelo", []).size(), 0)
	assert_true(_kinds(d).has(&"foto"))
	(lvl.get_node(^"Estacao") as PhotoTarget).photograph()
	d.refresh_markers(lvl, true)
	assert_false(_kinds(d).has(&"foto"), "fotografada, sai do mapa")


func test_carta_photo_name_and_legend():
	assert_eq(Carta.NAMES[&"foto"], "Fotografar")
	assert_eq(Carta.LEGEND_ORDER.find(&"foto"), Carta.LEGEND_ORDER.find(&"alvo") + 1)


func test_map_data_snow_categories():
	assert_eq(MapData.CATEGORY[Terreno.NEVE], &"neve")
	assert_eq(MapData.CATEGORY[Terreno.NEVE2], &"neve")
	assert_eq(MapData.CATEGORY[Terreno.NEVE_PISADA], &"estrada")
	assert_eq(MapData.CATEGORY[Terreno.ROCHA_NEVE], &"rocha")


func _forest_level() -> MissionController:
	var lvl := preload("res://tests/integration/missao_objetivos.gd").new()
	lvl.objective = MissionDef.Objective.DESTROY
	lvl.fill = Terreno.GRAMA
	lvl.build = func(l: MissionController) -> void:
		l.paint_rect(Rect2i(20, 0, 6, 40), Terreno.RIO)
		l.paint_rect(Rect2i(20, 30, 6, 2), Terreno.VAU)
		l.add_bridge(Rect2i(20, 18, 6, 2))
		l.paint_rect(Rect2i(30, 5, 10, 10), Terreno.MATA)
		l.add_house(Vector2(600, 500), 1)
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func test_map_data_floresta():
	var lvl := _forest_level()
	var d := MapData.from_level(lvl, true)
	for cat in [&"mata", &"agua", &"vau", &"ponte"]:
		assert_gt(d.terrain.get(cat, []).size(), 0, str(cat))
	assert_true(_kinds(d).has(&"casa"))
	assert_true(_kinds(d).has(&"alvo"), "a ponte é alvo")
	(lvl.get_node(^"Ponte") as BridgeTarget).take_damage(&"time_bomb")
	var d2 := MapData.from_level(lvl, true)
	assert_eq(d2.terrain.get(&"ponte", []).size(), 0, "a ponte caiu")
	assert_false(_kinds(d2).has(&"alvo"))


func test_mapa_aberto_rele_o_terreno_quando_a_ponte_cai():
	var lvl := _forest_level()
	var mm := MissionMap.new()
	mm.controller = lvl
	mm.size = Vector2(320, 200)
	add_child_autofree(mm)
	await wait_process_frames(2)
	assert_gt(mm.data.terrain.get(&"ponte", []).size(), 0)
	(lvl.get_node(^"Ponte") as BridgeTarget).take_damage(&"time_bomb")
	mm.queue_redraw()
	await wait_process_frames(2)
	assert_eq(mm.data.terrain.get(&"ponte", []).size(), 0)


func test_carta_nomes_da_floresta():
	assert_eq(Carta.NAMES[&"casa"], "Casa")
	assert_eq(Carta.NAMES[&"mata"], "Mata")
	assert_eq(Carta.NAMES[&"vau"], "Vau")
	assert_eq(Carta.NAMES[&"ponte"], "Ponte")
	assert_true(Carta.LEGEND_ORDER.has(&"casa"))
	assert_eq(MapData.CATEGORY[Terreno.RIO], &"agua")
	assert_eq(MapData.CATEGORY[Terreno.MATA2], &"mata")
