extends GutTest


func before_each():
	Game.current = Career.new()
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _load(id: String) -> MissionController:
	var def := MissionCatalog.get_def(id)
	var lvl: MissionController = load(def.scene_path).instantiate()
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func _count(lvl: Node, cls) -> int:
	return lvl.find_children("*", "", true, false).filter(func(n): return is_instance_of(n, cls)).size()


func test_levels_have_required_nodes():
	for id in ["treino", "deserto_1", "deserto_2", "deserto_3", "deserto_4"] + _artico() + _floresta():
		var lvl := _load(id)
		assert_true(lvl is MissionController, id)
		for n in ["Terreno", "Insercao", "Extracao"]:
			assert_true(lvl.has_node(n), id + "/" + n)
		if lvl.def.objective_type == MissionDef.Objective.DESTROY:
			assert_gt(_count(lvl, ObjectiveTarget) + _count(lvl, BridgeTarget), 0, id)


func test_desert_1_enemy_counts():
	var lvl := _load("deserto_1")
	assert_eq(_count(lvl, SoldierEnemy), 11)
	assert_eq(lvl.find_children("*", "", true, false).filter(
		func(n): return n is SoldierEnemy and n.mode == "tower").size(), 2)
	assert_eq(lvl.find_children("*", "", true, false).filter(
		func(n): return n is SoldierEnemy and n.mode == "patrol").size(), 3)
	assert_eq(_count(lvl, MgNest), 2)
	assert_eq(_count(lvl, Bunker), 1)
	assert_eq(_count(lvl, Mine), 8)
	assert_gt(_count(lvl, BarbedWire), 0)


func test_desert_1_size_and_layout():
	var lvl := _load("deserto_1")
	var r: Rect2i = lvl.terrain().get_used_rect()
	assert_eq(r.size, Vector2i(160, 100))
	var ins: Vector2 = lvl.get_node("Insercao").position
	var ext: Vector2 = lvl.get_node("Extracao").position
	assert_gt(ins.y, 1200.0, "inserção no sul")
	assert_lt(ext.y, 200.0, "extração no norte")
	var trench := 0
	for c in lvl.terrain().get_used_cells():
		if lvl.terrain().get_cell_atlas_coords(c) == Terreno.TRINCHEIRA:
			trench += 1
	assert_gt(trench, 60, "rota de trincheiras a oeste")


func test_desert_1_spawn_points_are_not_inside_walls():
	var lvl := _load("deserto_1")
	var t: TileMapLayer = lvl.terrain()
	var pts: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
	for e in lvl.find_children("*", "", true, false):
		if e is SoldierEnemy:
			pts.append(e.position)
			for p in e.patrol_points:
				pts.append(p)
	for p in pts:
		assert_false(t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS, "ponto %s em tile sólido" % p)


func test_training_has_no_time_limit_and_harmless_guard():
	var lvl := _load("treino")
	assert_false(lvl.clock.has_limit())
	var guards = lvl.find_children("*", "", true, false).filter(func(n): return n is SoldierEnemy)
	assert_gt(guards.size(), 0)
	for gd in guards:
		assert_true(gd.training)


# ------------------------------------------------------------ deserto 2 a 4
const NOVAS := ["deserto_2", "deserto_3", "deserto_4"]


func _all(lvl: Node) -> Array:
	return lvl.find_children("*", "", true, false)


## Onde o soldado precisa chegar para cumprir o objetivo.
func _goals(lvl: MissionController) -> Array:
	var out: Array = []
	for n in _all(lvl):
		if n is CollectItem or n is ObjectiveTarget or n is PhotoTarget or n is BridgeTarget:
			out.append(n.position)
		elif n is PrisonCell:
			out.append(n.position + Vector2(0, 10))
	return out


func test_new_desert_size_and_def():
	var exp_time := {"deserto_2": 480.0, "deserto_3": 540.0, "deserto_4": 600.0}
	var exp_pts := {"deserto_2": 600, "deserto_3": 750, "deserto_4": 900}
	for id in NOVAS:
		var lvl := _load(id)
		var r: Rect2i = lvl.terrain().get_used_rect()
		assert_between(r.size.x, 120, 170, id)
		assert_between(r.size.y, 80, 110, id)
		assert_eq(lvl.def.theater, "deserto")
		assert_eq(lvl.def.index, int(id.right(1)))
		assert_almost_eq(lvl.def.time_limit_s, exp_time[id], 0.1, id)
		assert_eq(lvl.def.base_points, exp_pts[id], id)
		assert_false(lvl.def.briefing.is_empty(), id)
		assert_gt(_goals(lvl).size(), 0, id)


func test_desert_2_layout():
	var lvl := _load("deserto_2")
	assert_eq(lvl.def.objective_type, MissionDef.Objective.COLLECT)
	assert_eq(_count(lvl, CollectItem), 1)
	assert_eq(_count(lvl, Bunker), 0)
	assert_between(_count(lvl, SoldierEnemy), 11, 13)  # 10 a 12 soldados + 1 torre
	assert_eq(_all(lvl).filter(func(n): return n is SoldierEnemy and n.mode == "tower").size(), 1)
	assert_almost_eq(lvl.def.vision_mult, 1.0, 0.001)


func test_desert_3_layout():
	var lvl := _load("deserto_3")
	assert_eq(lvl.def.objective_type, MissionDef.Objective.RESCUE)
	var cells: Array = _all(lvl).filter(func(n): return n is PrisonCell)
	assert_eq(cells.size(), 1)
	assert_eq(cells[0].prisoners.size(), 2)
	assert_eq(_count(lvl, Jeep), 1)
	assert_eq(_count(lvl, MgNest), 1)
	assert_eq(_all(lvl).filter(func(n): return n is SoldierEnemy and n.mode == "tower").size(), 2)
	var ruins := 0
	for c in lvl.terrain().get_used_cells():
		if lvl.terrain().get_cell_atlas_coords(c) == Terreno.RUINA:
			ruins += 1
	assert_gt(ruins, 40, "ruínas de pedra")


func test_desert_4_layout():
	var lvl := _load("deserto_4")
	assert_eq(lvl.def.objective_type, MissionDef.Objective.DESTROY)
	var tanks: Array = _all(lvl).filter(func(n): return n is ObjectiveTarget)
	assert_eq(tanks.size(), 3)
	for t in tanks:
		assert_eq(t.art, &"tanque")
	assert_eq(_count(lvl, Jeep), 2)
	assert_eq(_count(lvl, Bunker), 2)
	assert_eq(_count(lvl, MgNest), 2)
	assert_almost_eq(lvl.def.vision_mult, 0.7, 0.001)
	assert_gt(_count(lvl, Mine), 0)


func test_new_desert_points_not_inside_walls():
	for id in NOVAS:
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var pts: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
		pts.append_array(_goals(lvl))
		for e in _all(lvl):
			if e is SoldierEnemy:
				pts.append(e.position)
				for p in e.patrol_points:
					pts.append(p)
			elif e is Jeep:
				pts.append_array(Array(e.route))
			elif e is Prisoner:
				pts.append(e.position)
		for p in pts:
			assert_false(t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS, "%s: ponto %s em tile sólido" % [id, p])


func test_new_desert_mines_far_from_bushes():
	for id in NOVAS:
		var lvl := _load(id)
		var bushes: Array = _all(lvl).filter(func(n): return n is Bush)
		for mn in _all(lvl).filter(func(n): return n is Mine):
			for b in bushes:
				assert_gt(mn.position.distance_to(b.position), 24.0, "%s: mina %s perto de arbusto" % [id, mn.position])


## Busca em largura pelos tiles não sólidos.
func _reachable(t: TileMapLayer, from: Vector2, to: Vector2) -> bool:
	var start := t.local_to_map(from)
	var goal := t.local_to_map(to)
	var r := t.get_used_rect()
	var seen := {start: true}
	var q: Array[Vector2i] = [start]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if c == goal:
			return true
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if seen.has(n) or not r.has_point(n) or t.get_cell_atlas_coords(n) in Terreno.SOLIDOS:
				continue
			seen[n] = true
			q.append(n)
	return false


func test_new_desert_reachable():
	for id in NOVAS:
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var ins: Vector2 = lvl.get_node("Insercao").position
		var ext: Vector2 = lvl.get_node("Extracao").position
		for g in _goals(lvl):
			assert_true(_reachable(t, ins, g), "%s: inserção → objetivo %s" % [id, g])
			assert_true(_reachable(t, g, ext), "%s: objetivo %s → extração" % [id, g])


## Rotas de patrulha e de jipe não podem cruzar tiles sólidos (o guarda trava).
func test_new_desert_routes_avoid_solids():
	for id in NOVAS:
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var routes: Array = []
		for e in _all(lvl):
			if e is SoldierEnemy and e.mode == "patrol":
				var r := Array(e.patrol_points)
				r.append(r[0])
				routes.append(r)
			elif e is Jeep:
				var r := Array(e.route)
				r.append(r[0])
				routes.append(r)
		for r in routes:
			for i in r.size() - 1:
				var a: Vector2 = r[i]
				var b: Vector2 = r[i + 1]
				var n := int(a.distance_to(b) / 2.0) + 1
				for k in n + 1:
					var p := a.lerp(b, float(k) / n)
					for off in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
						var c := t.local_to_map(p + off)
						assert_false(t.get_cell_atlas_coords(c) in Terreno.SOLIDOS, "%s: rota %s→%s cruza sólido em %s" % [id, a, b, c])


# ------------------------------------------------------------ ártico 1 a 4
const ARTICO := ["artico_1", "artico_2", "artico_3", "artico_4"]


## Fases do Ártico que já existem (test_artico_catalogo exige as quatro).
func _artico() -> Array:
	return ARTICO.filter(func(id): return MissionCatalog.get_def(id) != null)


func test_artico_catalogo():
	assert_eq(_artico(), ARTICO)


func test_artico_size_and_def():
	var exp_time := {"artico_1": 540.0, "artico_2": 600.0, "artico_3": 660.0, "artico_4": 720.0}
	var exp_pts := {"artico_1": 800, "artico_2": 950, "artico_3": 1100, "artico_4": 1250}
	for id in _artico():
		var lvl := _load(id)
		var r: Rect2i = lvl.terrain().get_used_rect()
		assert_between(r.size.x, 120, 170, id)
		assert_between(r.size.y, 80, 110, id)
		assert_eq(lvl.def.theater, "artico", id)
		assert_eq(lvl.def.index, int(id.right(1)), id)
		assert_almost_eq(lvl.def.time_limit_s, exp_time[id], 0.1, id)
		assert_eq(lvl.def.base_points, exp_pts[id], id)
		assert_false(lvl.def.briefing.is_empty(), id)
		assert_gt(_goals(lvl).size(), 0, id)
		var snow := 0
		for c in lvl.terrain().get_used_cells():
			if Terreno.marks_footprints(lvl.terrain().get_cell_atlas_coords(c)):
				snow += 1
		assert_gt(snow, r.get_area() / 2, "%s: mais da metade do mapa é neve" % id)


func test_artico_layouts():
	var lay := {
		"artico_1": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.PHOTO)
			assert_eq(_count(lvl, PhotoTarget), 1)
			assert_eq(_all(lvl).filter(func(n): return n is SoldierEnemy and n.mode == "tower").size(), 1)
			assert_eq(_count(lvl, Bunker), 0)
			assert_true("pegada" in lvl.def.briefing.to_lower() and "câmera" in lvl.def.briefing.to_lower()),
		"artico_2": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.DESTROY)
			var alvos: Array = _all(lvl).filter(func(n): return n is ObjectiveTarget)
			assert_eq(alvos.size(), 2)
			for a in alvos:
				assert_eq(a.art, &"aviao_pista")
			assert_eq(lvl.def.bombs_needed, 2)
			assert_eq(_count(lvl, Jeep), 2)
			assert_gte(_count(lvl, MgNest), 2),
		"artico_3": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.RESCUE)
			var cells: Array = _all(lvl).filter(func(n): return n is PrisonCell)
			assert_eq(cells.size(), 1)
			assert_eq(cells[0].prisoners.size(), 1)
			assert_eq(cells[0].prisoners[0].sheet, "res://assets/sprites/soldados/cientista.png")
			assert_eq(_count(lvl, Jeep), 1)
			var ice := 0
			for c in lvl.terrain().get_used_cells():
				if lvl.terrain().get_cell_atlas_coords(c) == Terreno.GELO:
					ice += 1
			assert_gt(ice, 150, "lago congelado")
			assert_gt(_all(lvl).filter(func(n): return n.is_in_group("bush")).size(), 80, "pinheiral"),
		"artico_4": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.DESTROY)
			var alvos: Array = _all(lvl).filter(func(n): return n is ObjectiveTarget)
			assert_eq(alvos.size(), 3)
			for a in alvos:
				assert_eq(a.art, &"gerador")
			assert_almost_eq(lvl.def.vision_mult, 0.7, 0.001)
			assert_almost_eq(lvl.def.footprint_life_s, 15.0, 0.001)
			assert_true(lvl.snowfall)
			assert_eq(_count(lvl, Jeep), 2)
			assert_eq(_count(lvl, Bunker), 2)
			assert_eq(_count(lvl, MgNest), 2)
			assert_gt(_count(lvl, Mine), 0),
	}
	for id in _artico():
		lay[id].call(_load(id))


func test_artico_points_not_inside_walls():
	for id in _artico():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var pts: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
		pts.append_array(_goals(lvl))
		for e in _all(lvl):
			if e is SoldierEnemy or e is TurretBase or e is Prisoner:
				pts.append(e.position)
				if e is SoldierEnemy:
					pts.append_array(Array(e.patrol_points))
			elif e is Jeep:
				pts.append_array(Array(e.route))
		for p in pts:
			assert_false(t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS, "%s: ponto %s em tile sólido" % [id, p])


func test_artico_mines_far_from_cover():
	for id in _artico():
		var lvl := _load(id)
		var cover: Array = _all(lvl).filter(func(n): return n.is_in_group("bush"))
		for mn in _all(lvl).filter(func(n): return n is Mine):
			for b in cover:
				assert_gt(mn.position.distance_to(b.position), 24.0, "%s: mina %s perto de cobertura" % [id, mn.position])


func test_artico_reachable():
	for id in _artico():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var ins: Vector2 = lvl.get_node("Insercao").position
		var ext: Vector2 = lvl.get_node("Extracao").position
		for g in _goals(lvl):
			assert_true(_reachable(t, ins, g), "%s: inserção → objetivo %s" % [id, g])
			assert_true(_reachable(t, g, ext), "%s: objetivo %s → extração" % [id, g])


## Pinheiros (troncos) não podem ficar no caminho de patrulhas, jipes e pontos-chave.
func test_artico_pines_clear_of_routes():
	for id in _artico():
		var lvl := _load(id)
		var keep: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
		keep.append_array(_goals(lvl))
		var segs: Array = []
		for e in _all(lvl):
			if e is SoldierEnemy or e is TurretBase:
				keep.append(e.position)
			if e is SoldierEnemy and e.mode == "patrol":
				var r := Array(e.patrol_points)
				r.append(r[0])
				for i in r.size() - 1:
					segs.append([r[i], r[i + 1]])
			elif e is Jeep:
				var r := Array(e.route)
				r.append(r[0])
				for i in r.size() - 1:
					segs.append([r[i], r[i + 1]])
		for pine in _all(lvl).filter(func(n): return n.is_in_group("bush") and n is StaticBody2D):
			for k in keep:
				assert_gt(pine.position.distance_to(k), 20.0, "%s: pinheiro %s perto de %s" % [id, pine.position, k])
			for sg in segs:
				var q := Geometry2D.get_closest_point_to_segment(pine.position, sg[0], sg[1])
				assert_gt(pine.position.distance_to(q), 14.0, "%s: pinheiro %s na rota" % [id, pine.position])


func test_artico_routes_avoid_solids():
	for id in _artico():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		for e in _all(lvl):
			var r: Array = []
			if e is SoldierEnemy and e.mode == "patrol":
				r = Array(e.patrol_points)
			elif e is Jeep:
				r = Array(e.route)
			if r.is_empty():
				continue
			r.append(r[0])
			for i in r.size() - 1:
				var a: Vector2 = r[i]
				var b: Vector2 = r[i + 1]
				var n := int(a.distance_to(b) / 2.0) + 1
				for k in n + 1:
					var p := a.lerp(b, float(k) / n)
					for off in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
						var c := t.local_to_map(p + off)
						assert_false(t.get_cell_atlas_coords(c) in Terreno.SOLIDOS, "%s: rota %s→%s cruza sólido em %s" % [id, a, b, c])


## Perto da inserção e de cada objetivo há chão que não marca pegadas (quebra o rastro).
func test_artico_quebra_rastro():
	for id in _artico():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var pts: Array = [lvl.get_node("Insercao").position]
		pts.append_array(_goals(lvl))
		for p in pts:
			var c0 := t.local_to_map(p)
			var found := false
			for dy in range(-20, 21):
				for dx in range(-20, 21):
					var a := t.get_cell_atlas_coords(c0 + Vector2i(dx, dy))
					if a != Vector2i(-1, -1) and not Terreno.marks_footprints(a) and not a in Terreno.SOLIDOS:
						found = true
						break
				if found:
					break
			assert_true(found, "%s: sem chão que quebre o rastro perto de %s" % [id, p])


# ------------------------------------------------------------ floresta 1 a 4
const FLORESTA := ["floresta_1", "floresta_2", "floresta_3", "floresta_4"]


## Fases da Floresta que já existem (test_floresta_catalogo exige as quatro).
func _floresta() -> Array:
	return FLORESTA.filter(func(id): return MissionCatalog.get_def(id) != null)


func _cells_of(lvl: MissionController, pred: Callable) -> int:
	var t := lvl.terrain()
	return t.get_used_cells().filter(func(c): return pred.call(t.get_cell_atlas_coords(c))).size()


## Rotas fechadas de patrulha, de jipe e de civis, como listas de pontos (com o 1º no fim).
func _routes(lvl: MissionController, civis := true) -> Array:
	var out: Array = []
	for e in _all(lvl):
		var r: Array = []
		if e is SoldierEnemy and e.mode == "patrol":
			r = Array(e.patrol_points)
		elif e is Jeep:
			r = Array(e.route)
		elif civis and e is Civilian:
			r = Array(e.route)
		if r.size() < 2:
			continue
		r.append(r[0])
		out.append(r)
	return out


func _samples(r: Array) -> Array:
	var out: Array = []
	for i in r.size() - 1:
		var a: Vector2 = r[i]
		var b: Vector2 = r[i + 1]
		var n := int(a.distance_to(b) / 2.0) + 1
		for k in n + 1:
			out.append(a.lerp(b, float(k) / n))
	return out


## Retângulos (px) ocupados pelas casas, com 4 px de folga.
func _house_rects(lvl: MissionController) -> Array:
	return _all(lvl).filter(func(n): return n is StaticBody2D and n.is_in_group("casa")) \
		.map(func(h): return Rect2(h.position + Vector2(-26, -28), Vector2(52, 28)).grow(4.0))


func test_floresta_catalogo():
	assert_eq(_floresta(), FLORESTA)


func test_floresta_size_and_def():
	var exp_time := {"floresta_1": 600.0, "floresta_2": 660.0, "floresta_3": 660.0, "floresta_4": 780.0}
	var exp_pts := {"floresta_1": 1300, "floresta_2": 1450, "floresta_3": 1600, "floresta_4": 1800}
	for id in _floresta():
		var lvl := _load(id)
		var r: Rect2i = lvl.terrain().get_used_rect()
		assert_between(r.size.x, 120, 170, id)
		assert_between(r.size.y, 80, 110, id)
		assert_eq(lvl.def.theater, "floresta", id)
		assert_eq(lvl.def.index, int(id.right(1)), id)
		assert_almost_eq(lvl.def.time_limit_s, exp_time[id], 0.1, id)
		assert_eq(lvl.def.base_points, exp_pts[id], id)
		assert_false(lvl.def.briefing.is_empty(), id)
		assert_gt(_goals(lvl).size(), 0, id)


func test_floresta_layouts():
	var lay := {
		"floresta_1": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.DESTROY)
			assert_eq(_count(lvl, BridgeTarget), 1)
			assert_eq(_count(lvl, ObjectiveTarget), 0)
			assert_eq(lvl.def.bombs_needed, 1)
			assert_gte(_count(lvl, MgNest), 2)
			assert_eq(_count(lvl, Jeep), 1)
			assert_gt(_cells_of(lvl, func(a): return a == Terreno.VAU), 10, "tem vau")
			assert_gt(_cells_of(lvl, Terreno.is_river), 300, "tem rio")
			var b: BridgeTarget = _all(lvl).filter(func(n): return n is BridgeTarget)[0]
			# inserção e extração em margens opostas da ponte
			var ins: Vector2 = lvl.get_node("Insercao").position
			var ext: Vector2 = lvl.get_node("Extracao").position
			assert_true(signf(ins.x - b.position.x) != signf(ext.x - b.position.x), "margens opostas")
			var lb := lvl.def.briefing.to_lower()
			assert_true("nadar" in lb and "ponte" in lb),
		"floresta_2": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.RESCUE)
			var cells: Array = _all(lvl).filter(func(n): return n is PrisonCell)
			assert_eq(cells.size(), 1)
			assert_eq(cells[0].prisoners.size(), 1)
			assert_eq(cells[0].prisoners[0].sheet, "res://assets/sprites/soldados/piloto.png")
			var area: int = lvl.terrain().get_used_rect().get_area()
			assert_gt(_cells_of(lvl, Terreno.is_canopy), area / 2, "mais da metade é mata")
			assert_eq(_all(lvl).filter(func(n): return n is SoldierEnemy and n.mode == "tower").size(), 1)
			assert_gt(_cells_of(lvl, Terreno.is_river), 50, "riacho")
			assert_not_null(lvl.get_node_or_null(^"Copa"))
			assert_true("mata" in lvl.def.briefing.to_lower()),
		"floresta_3": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.COLLECT)
			assert_eq(_count(lvl, CollectItem), 1)
			assert_gte(_count(lvl, Civilian), 6)
			assert_gte(_house_rects(lvl).size(), 6)
			assert_eq(_count(lvl, Jeep), 1)
			assert_true("civis" in lvl.def.briefing.to_lower()),
		"floresta_4": func(lvl: MissionController) -> void:
			assert_eq(lvl.def.objective_type, MissionDef.Objective.DESTROY)
			var alvos: Array = _all(lvl).filter(func(n): return n is ObjectiveTarget)
			assert_eq(alvos.size(), 3)
			for a in alvos:
				assert_eq(a.art, &"tanque_combustivel")
			assert_eq(lvl.def.bombs_needed, 3)
			assert_eq(_count(lvl, BridgeTarget), 0, "a ponte da final não é alvo")
			assert_almost_eq(lvl.def.vision_mult, 0.7, 0.001)
			assert_gte(_count(lvl, Civilian), 4)
			assert_gt(_cells_of(lvl, Terreno.is_canopy), 500, "mata")
			assert_gt(_cells_of(lvl, Terreno.is_river), 300, "rio")
			assert_gt(_cells_of(lvl, func(a): return a == Terreno.PONTE), 6, "ponte comum")
			assert_gt(_cells_of(lvl, func(a): return a == Terreno.VAU), 6, "vau")
			assert_eq(_count(lvl, Jeep), 2)
			assert_gte(_count(lvl, Bunker), 1)
			assert_gte(_count(lvl, MgNest), 2),
	}
	for id in _floresta():
		lay[id].call(_load(id))


func test_floresta_points_not_inside_walls_or_river():
	for id in _floresta():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var dry: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
		var pts: Array = dry.duplicate()
		pts.append_array(_goals(lvl))
		for e in _all(lvl):
			if e is SoldierEnemy or e is TurretBase or e is Prisoner or e is Civilian:
				pts.append(e.position)
				dry.append(e.position)
		for p in pts:
			assert_false(t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS, "%s: ponto %s em tile sólido" % [id, p])
		for p in dry:
			assert_false(Terreno.is_river(t.get_cell_atlas_coords(t.local_to_map(p))), "%s: ponto %s no rio" % [id, p])
			for hr in _house_rects(lvl):
				assert_false(hr.has_point(p), "%s: ponto %s dentro de casa" % [id, p])


## Rotas (patrulha, jipe, civis) não cruzam sólidos, rio nem casas.
func test_floresta_routes_clear():
	for id in _floresta():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var houses := _house_rects(lvl)
		for r in _routes(lvl):
			for p in _samples(r):
				for off in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
					var a := t.get_cell_atlas_coords(t.local_to_map(p + off))
					assert_false(a in Terreno.SOLIDOS or Terreno.is_river(a), "%s: rota cruza sólido/rio em %s" % [id, p + off])
				for hr in houses:
					assert_false(hr.has_point(p), "%s: rota atravessa casa em %s" % [id, p])


func test_floresta_minas():
	for id in _floresta():
		var lvl := _load(id)
		var cover: Array = _all(lvl).filter(func(n): return n.is_in_group("bush"))
		var civ_routes: Array = []
		for c in _all(lvl).filter(func(n): return n is Civilian):
			civ_routes.append_array(_samples(Array(c.route) + [c.route[0]]) if c.route.size() > 1 else [c.position])
		for mn in _all(lvl).filter(func(n): return n is Mine):
			for b in cover:
				assert_gt(mn.position.distance_to(b.position), 24.0, "%s: mina %s perto de arbusto" % [id, mn.position])
			for p in civ_routes:
				assert_gte(mn.position.distance_to(p), 64.0, "%s: mina %s perto de rota de civil" % [id, mn.position])


func test_floresta_reachable():
	for id in _floresta():
		var lvl := _load(id)
		var t: TileMapLayer = lvl.terrain()
		var ins: Vector2 = lvl.get_node("Insercao").position
		var ext: Vector2 = lvl.get_node("Extracao").position
		for g in _goals(lvl):
			assert_true(_reachable(t, ins, g), "%s: inserção → objetivo %s" % [id, g])
			assert_true(_reachable(t, g, ext), "%s: objetivo %s → extração" % [id, g])


func test_floresta_troncos_fora_das_rotas():
	for id in _floresta():
		var lvl := _load(id)
		var keep: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
		keep.append_array(_goals(lvl))
		for e in _all(lvl):
			if e is SoldierEnemy or e is TurretBase:
				keep.append(e.position)
		var trunks: Array = _all(lvl).filter(func(n): return n is StaticBody2D and String(n.name).begins_with("Tronco"))
		for tr in trunks:
			for k in keep:
				assert_gt(tr.position.distance_to(k), 20.0, "%s: tronco %s perto de %s" % [id, tr.position, k])
			for r in _routes(lvl):
				for i in r.size() - 1:
					var q := Geometry2D.get_closest_point_to_segment(tr.position, r[i], r[i + 1])
					assert_gt(tr.position.distance_to(q), 14.0, "%s: tronco %s na rota" % [id, tr.position])
